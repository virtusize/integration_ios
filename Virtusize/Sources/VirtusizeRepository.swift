//
//  VirtusizeRepository.swift
//
//  Copyright (c) 2018-present Virtusize KK
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

import Foundation
import VirtusizeCore

/// This class is used to handle the logic required to access remote and local data sources
internal class VirtusizeRepository: NSObject { // swiftlint:disable:this type_body_length

	static let shared = VirtusizeRepository()

	/// The session API response as a string
	var userSessionResponse: String = ""
	/// The array of `VirtusizeView` that clients use on their mobile application
	var productTypes: [VirtusizeProductType]?
	// This variable holds the i18n localization texts
	var i18nLocalization: VirtusizeI18nLocalization?
	/// The last visited store product on the Virtusize webview
	var lastProductOnVirtusizeWebView: VirtusizeServerProduct?

	private var userProducts: [VirtusizeServerProduct]?
	private var userBodyProfile: VirtusizeUserBodyProfile?
	private var sizeComparisonRecommendedSize: SizeComparisonRecommendedSize?
    private var bodyProfileRecommendedSize: BodyProfileRecommendedSize?
	private var hasSessionBodyMeasurement: Bool = false

	private var store: VirtusizeStore?
	private var shouldReloadStoreI18n: Bool = true

	/// A set to cache the store product information of all the visited products
	/// Note: No lock needed - protected by task cancellation in Virtusize.load()
	internal var serverStoreProductSet: Set<VirtusizeServerProduct> = []

	private let eventQueueLock = NSLock()
	private var lastEventTask: Task<Void, Never>?

	/// Runs webview event handling one at a time, in arrival order.
	/// The handlers mutate shared repository state (`sizeComparisonRecommendedSize`,
	/// `bodyProfileRecommendedSize`) across `await` points, so letting them run
	/// concurrently makes the final InPage recommendation depend on network timing.
	internal func enqueueEventHandling(_ operation: @escaping () async -> Void) {
		eventQueueLock.lock()
		defer { eventQueueLock.unlock() }
		let previousTask = lastEventTask
		lastEventTask = Task {
			await previousTask?.value
			await operation()
		}
	}

	/// The external product ID of the last product for which userSawProduct was sent
	private var lastUserSawProductExternalId: String?

	/// Insert into serverStoreProductSet
	private func insertIntoProductSet(_ product: VirtusizeServerProduct) {
		let cachedProduct = serverStoreProductSet.insert(product).memberAfterInsert
		cachedProduct.recommendationChartOrder = product.recommendationChartOrder
		cachedProduct.kidRecommendationProductCheck = product.kidRecommendationProductCheck
	}

	/// Checks if the product in `VirtusizeProduct` is valid and post notifications
	///
	/// - Parameters:
	///   - product: `VirtusizeProduct`
	/// - Returns: a valid`VirtusizeProduct` with the PDC data or nil if check failed
	internal func checkProductValidity(product: VirtusizeProduct) async -> VirtusizeProduct? {
        let imageURL = product.imageURL
		let productResponse = await VirtusizeAPIService.productCheckAsync(product: product)
		guard let product = productResponse.success else {
            let errorMessage = productResponse.string ?? VirtusizeError.unknownError.debugDescription
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: Virtusize.productCheckDidFail,
                    object: Virtusize.self,
                    userInfo: ["message": errorMessage]
                )
            }
			return nil
		}

		let mutableProduct = product
		mutableProduct.name = product.name
		mutableProduct.externalId = product.externalId
		mutableProduct.productCheckData = product.productCheckData
		mutableProduct.kidRecommendationProductCheck = VirtusizeKidRecommendationProductCheck(
			json: productResponse.string,
			productTypeName: product.productCheckData?.productTypeName
		)
        mutableProduct.imageURL = imageURL

		let isNewProduct = mutableProduct.externalId != lastUserSawProductExternalId

		guard mutableProduct.productCheckData?.productDataId != nil else {
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: Virtusize.productCheckDidFail,
                    object: Virtusize.self,
                    userInfo: ["message": mutableProduct.dictionary]
                )
            }
			return nil
		}

		if isNewProduct && mutableProduct.productCheckData?.validProduct == true {
			lastUserSawProductExternalId = mutableProduct.externalId
			// Send the API event where the user saw the product
			Task { // should NOT be awaited, to not block the main flow
				await VirtusizeAPIService.sendEvent(
					VirtusizeEvent(name: .userSawProduct),
					withContext: mutableProduct.jsonObject
				)
			}
		}

		if let sendImageToBackend = mutableProduct.productCheckData?.fetchMetaData,
		   sendImageToBackend,
           imageURL != nil,
		   let storeId = mutableProduct.productCheckData?.storeId {
			Task { // should NOT be awaited, to not block the main flow
				await VirtusizeAPIService.sendProductImage(of: mutableProduct, forStore: storeId)
			}
		}

		// Send the API event where the user saw the widget button
		if isNewProduct && mutableProduct.productCheckData?.validProduct == true {
			Task { // should NOT be awaited, to not block the main flow
				await VirtusizeAPIService.sendEvent(
					VirtusizeEvent(name: .userSawWidgetButton),
					withContext: mutableProduct.jsonObject
				)
			}
		}
		
		// Post notification on main thread
		DispatchQueue.main.async {
			NotificationCenter.default.post(
				name: Virtusize.productCheckDidSucceed,
				object: Virtusize.self,
				userInfo: ["message": mutableProduct.dictionary]
			)
		}

		return mutableProduct
	}

	/// Fetches the initial data such as store product info, product type lists and i18 localization
	///
	/// - Parameters:
	///   - externalProductId: the external product ID provided by the client
	///   - productId: the product ID from the Virtusize server
	/// - Returns: `VirtusizeServerProduct` object loaded from the server, or nil in case of error
	@MainActor
	internal func fetchInitialData(
        externalProductId: String,
        productId: Int?,
        kidRecommendationProductCheck: VirtusizeKidRecommendationProductCheck? = nil
    ) async -> VirtusizeServerProduct? {
		guard let productId = productId else {
            return nil
		}

		async let serverStoreProductTask = VirtusizeAPIService.getStoreProductInfoAsync(productId: productId)
        
		async let i18nTask = fetchLocalization()

		let response = await serverStoreProductTask
		productTypes = await VirtusizeAPIService.getProductTypesLocalAsync()
		i18nLocalization = await i18nTask

		guard let storeProduct = response.success else {
			Virtusize.inPageError = (true, externalProductId)
            return nil
		}

		storeProduct.recommendationChartOrder = response.string.flatMap {
			jsonObjectKeys(in: $0, at: ["storeProductMeta", "additionalInfo", "sizes"])
		}
		storeProduct.kidRecommendationProductCheck = kidRecommendationProductCheck
		self.insertIntoProductSet(storeProduct)

		guard productTypes != nil && i18nLocalization != nil else {
			Virtusize.inPageError = (true, externalProductId)
			return nil
		}

		return storeProduct
	}

	/// Fetches data for InPage recommendation
	///
	/// - Parameters:
	///   - selectedUserProductId: the selected product Id from the web view
	///   to decide a specific user product to compare with the store product
	/// - Returns: `false` when the fetch failed and an InPage error was posted, so callers
	///   must not publish a recommendation on top of the error screen
	@discardableResult
	internal func fetchDataForInPageRecommendation(
		storeProduct: VirtusizeServerProduct? = nil,
		selectedUserProductId: Int? = nil,
		shouldUpdateUserProducts: Bool = true,
		shouldUpdateBodyProfile: Bool = true
	) async -> Bool {
		guard var storeProduct = storeProduct ?? lastProductOnVirtusizeWebView else {
			return true
		}

		let productId = storeProduct.id
		// Cache externalId early to avoid potential deallocation issues with malformed Unicode
		let externalId = storeProduct.externalId
		if let product = serverStoreProductSet.filter({ product in
			product.id == productId
		}).first {
			storeProduct = product
		}

		// Kids predict from the kids cache. Adult and shoe reuse the cached
		// `getUserBodyProfileAsync` response when present.
		let isKidProduct = storeProduct.isKid()
		let hasBodyMeasurement = isKidProduct
			? (VirtusizeKidBodyProfile.cached?.hasKidPredictInputs == true)
			: hasSessionBodyMeasurement

		async let userProductsTask = shouldUpdateUserProducts ? VirtusizeAPIService.getUserProductsAsync() : nil
		async let userBodyProfileTask = shouldUpdateBodyProfile && hasBodyMeasurement
			? (isKidProduct ? fetchKidsBodyProfile() : fetchUserBodyProfile())
			: nil

		let userProductsResponse = await userProductsTask
		let userBodyProfileResponse = await userBodyProfileTask

		if let userProductsResponse = userProductsResponse {
			if userProductsResponse.isSuccessful {
				userProducts = userProductsResponse.success
			} else if userProductsResponse.errorCode != 404 {
				Virtusize.inPageError = (true, externalId)
				return false
			}
		}

		if let userBodyProfileResponse = userBodyProfileResponse {
			if userBodyProfileResponse.isSuccessful {
				userBodyProfile = userBodyProfileResponse.success
			} else if userBodyProfileResponse.errorCode != 404 {
				Virtusize.inPageError = (true, externalId)
				return false
			}
		} else if !hasBodyMeasurement {
			userBodyProfile = nil // reset body measurements if the user-session (or the kids cache) defines so
		}

		if let userBodyProfile = userBodyProfile {
			if storeProduct.isShoe() {
				bodyProfileRecommendedSize = await VirtusizeAPIService.getBodyProfileRecommendedShoeSizeAsync(
					productTypes: productTypes!,
					storeProduct: storeProduct,
					userBodyProfile: userBodyProfile
            	).success
			} else if storeProduct.isKid() {
				bodyProfileRecommendedSize = await VirtusizeAPIService.getBodyProfileRecommendedKidSizeAsync(
					productTypes: productTypes!,
					storeProduct: storeProduct,
					userBodyProfile: userBodyProfile
				).success
			} else {
				bodyProfileRecommendedSize = await VirtusizeAPIService.getBodyProfileRecommendedItemSizesAsync(
					productTypes: productTypes!,
					storeProduct: storeProduct,
					userBodyProfile: userBodyProfile
            	).success?.first
			}
		}

		var userProducts = self.userProducts ?? []
		userProducts = selectedUserProductId != nil ?
			userProducts.filter({ product in return product.id == selectedUserProductId }) : userProducts
		sizeComparisonRecommendedSize = FindBestFitHelper.findBestFitProductSize(
			userProducts: userProducts,
			storeProduct: storeProduct,
			productTypes: productTypes!
		)
		return true
	}

	/// Adult and shoe: return the cached `getUserBodyProfileAsync` response, or fetch and store it.
	private func fetchUserBodyProfile() async -> APIResult<VirtusizeUserBodyProfile> {
		if let cached = VirtusizeUserBodyProfile.cached {
			return .success(cached, nil)
		}
		let result = await VirtusizeAPIService.getUserBodyProfileAsync()
		if let profile = result.success {
			VirtusizeUserBodyProfile.cache(profile)
		}
		return result
	}

	/// Kids: return the cached predicted measurements, or predict from the widget inputs and store them.
	private func fetchKidsBodyProfile() async -> APIResult<VirtusizeUserBodyProfile> {
		if let cached = VirtusizeUserBodyProfile.cachedKidPrediction {
			return .success(cached, nil)
		}
		guard let inputs = VirtusizeKidBodyProfile.cached, inputs.hasKidPredictInputs else {
			return .failure(nil)
		}
		let result = await VirtusizeAPIService.predictUserBodyProfileAsync(kidBodyProfile: inputs)
		if let profile = result.success {
			VirtusizeUserBodyProfile.cacheKidPrediction(profile)
		}
		return result
	}

	/// Pending removal of the cached user session after a store change.
	/// `updateUserSession` waits for it, so it never reads the previous store's session.
	private var storeResetTask: Task<Void, Never>?

	/// Drops everything that was fetched for the previous store: store products, the user session,
	/// user products, recommendations, the store info used for store specific i18n texts, and the
	/// cached body profile responses.
	/// Called when the API key or the environment changes. Tokens and the kids inputs stay.
	internal func clearStoreData() {
		serverStoreProductSet = []
		lastProductOnVirtusizeWebView = nil
		lastUserSawProductExternalId = nil

		userSessionResponse = ""
		hasSessionBodyMeasurement = false
		userProducts = nil
		userBodyProfile = nil
		sizeComparisonRecommendedSize = nil
		bodyProfileRecommendedSize = nil
		invalidateApiBodyProfileCache()

		store = nil
		shouldReloadStoreI18n = true

		storeResetTask = Task {
			await ExpiringCache.shared.clear(UserSessionInfo.self)
		}
	}

	/// Clear user session and the data related to size recommendations
	internal func clearUserData() async {
		UserDefaultsHelper.current.authToken = ""
		clearUserBodyProfileCache()
		VirtusizeKidBodyProfile.clearCache()
		VirtusizeUserBodyProfile.clearKidPrediction()

		userSessionResponse = ""
		userProducts = nil
		sizeComparisonRecommendedSize = nil
		userBodyProfile = nil
        bodyProfileRecommendedSize = nil

		await ExpiringCache.shared.clear(UserSessionInfo.self)
		_ = await VirtusizeAPIService.deleteUserDataAsync()
	}

	/// Updates the user session by calling the session API
	internal func updateUserSession(forceUpdate: Bool) async {
		await storeResetTask?.value
		let ttl: TimeInterval = forceUpdate ? .zero : .short
		let userSessionInfoResponse = try? await ExpiringCache.shared.getOrFetch(UserSessionInfo.self, ttl: ttl) {
			await VirtusizeAPIService.getUserSessionInfoAsync()
		}
		hasSessionBodyMeasurement = userSessionInfoResponse?.success?.status.hasBodyMeasurement ?? false

		// A failed call must not be kept: `string` is then the error text, which would be injected
		// into the web app as `sessionData`, and the cache would replay the failure for 30 minutes.
		// Keep the last good session and let the next call ask again.
		guard case let .success(sessionInfo, sessionResponse)? = userSessionInfoResponse,
			  let userSessionInfo = sessionInfo else {
			await ExpiringCache.shared.clear(UserSessionInfo.self)
			return
		}

		if let sessionResponse = sessionResponse, !sessionResponse.isEmpty {
			userSessionResponse = sessionResponse
		}

		UserDefaultsHelper.current.accessToken = userSessionInfo.accessToken
		if !userSessionInfo.authToken.isEmpty {
			UserDefaultsHelper.current.authToken = userSessionInfo.authToken
		}

		hasSessionBodyMeasurement = userSessionInfo.status.hasBodyMeasurement
	}

	/// Updates the browser ID and the auth token from the data of the event user-auth-data
	///
	/// - Parameters:
	///   - bid: a browser identifier
	///   - auth: the auth token for the session API
	internal func updateUserAuthData(bid: String?, auth: String?) {
        if let bid = bid, !bid.isEmpty, bid != UserDefaultsHelper.current.undefinedValue {
			UserDefaultsHelper.current.identifier = bid
		}
		if let auth = auth, !auth.isEmpty {
			UserDefaultsHelper.current.authToken = auth
		}
	}

	/// Caches kids widget inputs (`user-selected-gender` and `user-updated-body-measurements`
	/// whose `source` is `kids`) on `VirtusizeKidBodyProfile`.
	/// Every value present overrides the cached one; absent values are kept.
	internal func updateKidBodyData(gender: String? = nil, age: Int? = nil, height: Int? = nil, weight: Int? = nil) {
		VirtusizeKidBodyProfile.cacheKidsEvent(gender: gender, age: age, height: height, weight: weight)
	}

	/// Clears the size recommendations computed for the previously loaded product, so they are
	/// not shown for a newly loaded one (e.g. a kids recommendation on an adult item)
	internal func clearRecommendations() {
		sizeComparisonRecommendedSize = nil
		bodyProfileRecommendedSize = nil
	}

	/// Clears the kids inputs, the predicted kids measurements, and the body-profile recommendation.
	/// The adult/shoe profile cache is left in place.
	internal func clearKidBodyData() {
		VirtusizeKidBodyProfile.clearCache()
		VirtusizeUserBodyProfile.clearKidPrediction()
		userBodyProfile = nil
		bodyProfileRecommendedSize = nil
	}

	internal func clearUserBodyProfileCache() {
		VirtusizeUserBodyProfile.clearCache()
		userBodyProfile = nil
		bodyProfileRecommendedSize = nil
	}

	/// Drops the cached adult/shoe profile and the cached kids prediction
	/// so the next fetch loads them again. Kids age, weight, gender and height stay.
	internal func invalidateApiBodyProfileCache() {
		VirtusizeUserBodyProfile.clearCache()
		VirtusizeUserBodyProfile.clearKidPrediction()
	}

	/// Updates the recommendation for InPage based on the recommendation type
	///
	/// - Parameters:
	///   - product: the designated store product to update
	///   - type: the selected recommendation compare view type
	internal func updateInPageRecommendation(
		product: VirtusizeServerProduct? = nil,
		type: SizeRecommendationType? = nil
	) {
		guard let product = product ?? lastProductOnVirtusizeWebView else {
			return
		}
		switch type {
		case .compareProduct:
			Virtusize.sizeRecData = (product, sizeComparisonRecommendedSize, nil)
		case .body:
			Virtusize.sizeRecData = (product, nil, bodyProfileRecommendedSize)
		default:
			Virtusize.sizeRecData = (product, sizeComparisonRecommendedSize, bodyProfileRecommendedSize)
		}
	}

	/// Updates the user body recommended size
	///
	/// - Parameter recommendedSize the recommended size got from the web view
	internal func updateUserBodyRecommendedSize(_ recommendedSize: String?) {
		guard let recommendedSize = recommendedSize else {
			return
		}
        bodyProfileRecommendedSize = BodyProfileRecommendedSize(sizeName: recommendedSize)
	}

	/// Removes the deleted user product by the product ID from the user product list
	///
	/// - Parameter userProductID the user product ID
	internal func deleteUserProduct(_ userProductID: Int?) {
		guard let userProductID = userProductID else {
			return
		}
		userProducts = userProducts?.filter { userProduct in userProduct.id != userProductID }
	}

	/// The API request for sending an order to the server
	///
	/// - Parameters:
	///   - order: An order to be send to the server
	/// - Throws:`VirtusizeError` back when the request to send an order is unsuccessful
	internal func sendOrder(_ order: VirtusizeOrder) async throws {
		guard let externalUserId = Virtusize.userID else {
			fatalError("Please set Virtusize.userID")
		}
		var mutualOrder = order
		mutualOrder.externalUserId = externalUserId

		if let store = store {
			mutualOrder.region = store.region ?? "JP"
		} else {
			let retrieveStoreInfoResponse = await VirtusizeAPIService.retrieveStoreInfoAsync()
			if let storeInfo = retrieveStoreInfoResponse.success {
				mutualOrder.region = storeInfo.region ?? "JP"
				store = storeInfo
			} else {
				throw retrieveStoreInfoResponse.failure ?? .unknownError
			}
		}

		let sendOrderWithRegionResponse = await VirtusizeAPIService.sendOrderWithRegionAsync(mutualOrder)
		if !sendOrderWithRegionResponse.isSuccessful {
			throw sendOrderWithRegionResponse.failure ?? .unknownError
		}
	}

	/// Fetch i18n Localization as a merge of shared i18n texts and the store specific texts
	///
	/// - Returns: `VirtusizeI18nLocalization` if loaded successfully
	internal func fetchLocalization(language: VirtusizeLanguage? = nil) async -> VirtusizeI18nLocalization? {
		async let i18nTask = VirtusizeAPIService.getI18nAsync(language: language)

		// Capture store value early to avoid concurrent access issues
		let currentStore = store
		let shouldReload = shouldReloadStoreI18n

		async let storeI18nTask: Task<APIResult<JSONObject>?, Error> = Task {
			var storeToUse = currentStore
			if storeToUse == nil {
				let storeInfo = await VirtusizeAPIService.retrieveStoreInfoAsync().success
				storeToUse = storeInfo
				// Update instance property in a thread-safe manner
				self.store = storeInfo
			}

			guard shouldReload else {
				return nil
			}

			guard let storeValue = storeToUse else {
				VirtusizeLogger.warn("Failed to load Store Info")
				return nil
			}

			return await VirtusizeAPIService.getStoreI18nAsync(storeName: storeValue.shortName)
		}

		let i18nResponse = await i18nTask
		guard var i18nJson = i18nResponse.success else {
			VirtusizeLogger.warn("Failed to load i18n: \(i18nResponse.failure?.debugDescription ?? "???")")
			return nil
		}

		guard let storeI18nResponse = try? await storeI18nTask.value else {
			// there is no i18n texts for the current store, simply return default i18n
			return Deserializer.i18n(json: i18nJson)
		}

		if storeI18nResponse.errorCode == 403 {
			shouldReloadStoreI18n = false
			VirtusizeLogger.debug("There is no i18n for current store. Skip trying.")
			return Deserializer.i18n(json: i18nJson)
		}

		guard storeI18nResponse.isSuccessful else {
			VirtusizeLogger.warn("Failed to load store specific texts: \(storeI18nResponse.failure?.debugDescription ?? "???")")
			return nil
		}

		let storeI18n = storeI18nResponse.success?["mobile"] as? JSONObject
		if let lang = language ?? Virtusize.params?.language,
		   let langJson = storeI18n?[lang.rawValue] as? JSONObject,
		   var i18nMergeRoot = i18nJson["keys"] as? JSONObject {

			i18nMergeRoot.deepMerge(source: langJson)
			i18nJson["keys"] = i18nMergeRoot
		}

		return Deserializer.i18n(json: i18nJson)
	}

	internal func setVsWidgetLanguage(language: VirtusizeLanguage) async {
		async let i18nTask = fetchLocalization(language: language)
		i18nLocalization = await i18nTask
	}
} // swiftlint:disable:this file_length
