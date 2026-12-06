//
//  VirtusizeGetSizeParams.swift
//
//  Copyright (c) 2020 Virtusize KK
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

// swiftlint:disable:next line_length
/// The structure that wraps the parameters for the API request to get the recommended size based on a user's body profile
internal struct VirtusizeGetSizeParams: Codable {
    var appOrigin: Int = 2
    /// The user body data
    var bodyData: [String: [String: VirtusizeAnyCodable]] = [:]
    /// The user's gender
    var userGender: String = ""
    /// The user's height
    var userHeight: Int
    /// The widget parses the integer prefix of the cached weight.
    var userWeight: Int
    /// The user's age
    var userAge: Int
    /// The user's items
    var items: [VirtusizeGetSizeItemsParam]

    /// Initializes the VirtusizeGetSizeParams structure
    ///
    /// - Parameters:
    ///   - productTypes: The list of available `VirtusizeProductType`
    ///   - storeProduct: The store product info in the type of `VirtusizeInternalProduct`
    ///   - userBodyProfile: The user body profile
    init(
        productTypes: [VirtusizeProductType],
        storeProduct: VirtusizeServerProduct,
        userBodyProfile: VirtusizeUserBodyProfile?

    ) {
        let meta = storeProduct.storeProductMeta
        let info = meta?.additionalInfo
        var additionalInfo: [String: VirtusizeAnyCodable] = [
            "brand": VirtusizeAnyCodable(
                (info?.brand.nonEmpty ?? meta?.brand ?? "").lowercased()
            ),
            "fit": VirtusizeAnyCodable(info?.fit?.nonEmpty ?? "regular"),
            "sizes": VirtusizeAnyCodable(snakeCaseSizeMeasurements(info?.sizes ?? [:])),
            "gender": VirtusizeAnyCodable(info?.gender?.nonEmpty ?? meta?.gender?.nonEmpty),
            "style": VirtusizeAnyCodable(info?.style ?? ""),
            "item_measurements": info?.itemMeasurements?.snakeCasedRecommendationMetadata ?? VirtusizeAnyCodable(())
        ]
        additionalInfo["model_info"] = recommendationModelInfo(info)
        additionalInfo["sizetable"] = info?.sizetable?.ifJavaScriptTruthy?.snakeCasedRecommendationMetadata
        additionalInfo["sizing_region"] = info?.sizingRegion?.ifJavaScriptTruthy?.snakeCasedRecommendationMetadata
        additionalInfo["no_visor"] = info?.noVisor?.ifJavaScriptTruthy?.snakeCasedRecommendationMetadata
        additionalInfo["client_size_order"] = info?.clientSizeOrder?.ifJavaScriptTruthy?.snakeCasedRecommendationMetadata

        bodyData = getBodyDataDict(userBodyProfile: userBodyProfile)
        var productType = ""
        if let index = productTypes.firstIndex(where: { $0.id == storeProduct.productType }) {
            // The API returns camelCase names (e.g. "tShirt") while the web widget sends "t_shirt"
            productType = camelCaseToSnakeCase(productTypes[index].name)
        }
        userGender = userBodyProfile?.gender ?? ""
        userHeight = userBodyProfile?.height ?? 0
        userWeight = integerPrefix(userBodyProfile?.weight) ?? 0
        userAge = userBodyProfile?.age ?? 0

        items = [
            VirtusizeGetSizeItemsParam(
                additionalInfo: additionalInfo,
                itemSizesOrig: getItemSizesDict(storeProduct: storeProduct),
                productType: productType,
                extProductId: storeProduct.externalId,
                fitAdjust: info?.fitAdjust?.ifJavaScriptTruthy?.snakeCasedRecommendationMetadata
            )
        ]

    }
}

// -- Helper functions

internal extension String {
	var nonEmpty: String? { isEmpty ? nil : self }
}

internal extension VirtusizeAnyCodable {
	/// Aoyama recurses through objects and arrays in metadata. Keep this out of the
	/// general encoder and the size-chart builders so labels and other requests are unchanged.
	var snakeCasedRecommendationMetadata: VirtusizeAnyCodable {
		func convert(_ value: Any) -> Any {
			if let object = value as? [String: Any] {
				return Dictionary(
					object.map { (camelCaseToSnakeCase($0.key), convert($0.value)) },
					uniquingKeysWith: { first, _ in first }
				)
			}
			if let array = value as? [Any] {
				return array.map(convert)
			}
			return value
		}
		return VirtusizeAnyCodable(convert(value))
	}
}

internal func recommendationModelInfo(_ info: VirtusizeServerProductAdditionalInfo?) -> VirtusizeAnyCodable? {
	guard let modelInfo = info?.modelInfo, modelInfo["height"]?.isJavaScriptTruthy == true,
	      modelInfo["size"]?.isJavaScriptTruthy == true else { return nil }
	return VirtusizeAnyCodable(modelInfo.mapValues(\.value)).snakeCasedRecommendationMetadata
}

private func integerPrefix(_ weight: String?) -> Int? {
	guard let weight = weight?.trimmingCharacters(in: .whitespacesAndNewlines),
	      let prefix = weight.range(of: "^[+-]?(?:0[xX][0-9a-fA-F]+|[0-9]+)", options: .regularExpression)
	else { return nil }
	let number = weight[prefix]
	let sign = number.first == "-" ? "-" : ""
	let digits = number.dropFirst(number.first == "-" || number.first == "+" ? 1 : 0)
	if digits.lowercased().hasPrefix("0x") {
		return Int(sign + digits.dropFirst(2), radix: 16)
	}
	return Int(number)
}

/// The 27 recommendation keys come from Aoyama's BODY_DATA_KEYS, not the profile's key set.
internal func getBodyDataDict(
	userBodyProfile: VirtusizeUserBodyProfile?
) -> [String: [String: VirtusizeAnyCodable]] {
	let bodyData = userBodyProfile?.bodyData ?? [:]
	var result: [String: [String: VirtusizeAnyCodable]] = [:]
	for name in aoyamaBodyMeasurements {
		let key = camelCaseToSnakeCase(name)
		let source = name == "chest" ? "bust" : name
		let measurement = (bodyData[source] ?? nil) ?? (bodyData[camelCaseToSnakeCase(source)] ?? nil) ?? 0
		result[key] = measurementEntry(aoyamaMillimeters(measurement, key: key))
	}
	let bra = userBodyProfile?.braSize
	let country = (bra?["country"] ?? nil)?.value as? String ?? ""
	let cup = (bra?["cup"] ?? nil)?.value as? String ?? ""
	let band = (bra?["band"] ?? nil)?.value
	let bandValue: Any
	if let bandText = (band as? String)?.nonEmpty {
		bandValue = bandText
	} else {
		bandValue = ((band as? Double) ?? (band as? Int).map(Double.init) ?? 0) * 10
	}
	result["bra_country"] = measurementEntry(country, predicted: false)
	result["bra_cup"] = measurementEntry(cup, predicted: false)
	result["bra_band"] = measurementEntry(bandValue, predicted: false)
	return result
}

private let aoyamaBodyMeasurements = [
	"shoulder", "bicep", "chest", "waist", "hip", "thigh", "inseam", "bust", "neck", "rise", "sleeve",
	"hipWidth", "bustWidth", "hipHeight", "headHeight", "kneeHeight", "waistWidth", "waistHeight",
	"armpitHeight", "sleeveLength", "shoulderWidth", "shoulderHeight", "ankleHeight", "underbust"
]

/// Aoyama rounds these measurements to centimeters, then sends millimeters.
private let aoyamaRoundedBodyMeasurements: Set<String> = [
	"shoulder", "bicep", "chest", "waist", "hip", "thigh", "inseam"
]

private func aoyamaMillimeters(_ millimeters: Int, key: String) -> Int {
	guard aoyamaRoundedBodyMeasurements.contains(key) else { return millimeters }
	return Int(exactly: floor(Double(millimeters) / 10 + 0.5) * 10) ?? millimeters
}

private func measurementEntry(_ value: Any, predicted: Bool = true) -> [String: VirtusizeAnyCodable] {
	[
		"value": VirtusizeAnyCodable(value),
		"predicted": VirtusizeAnyCodable(predicted)
	]
}

/// `additionalInfo.sizes` arrives with camelCase measurement names (`frontRise`).
/// The web widget sends those names in snake_case (`front_rise`).
/// Returned as `[String: Any?]` so `VirtusizeAnyCodable` encodes the nested maps.
internal func snakeCaseSizeMeasurements(
	_ sizes: [String: [String: Int?]],
	sizeLabel: (String) -> String = { $0 }
) -> [String: Any?] {
	var result: [String: Any?] = [:]
	for (sizeName, measurements) in sizes {
		var measurementPayload: [String: Any?] = [:]
		for (key, value) in measurements {
			measurementPayload[camelCaseToSnakeCase(key)] = .some(value)
		}
		result[sizeLabel(sizeName)] = measurementPayload
	}
	return result
}

/// Gets the dictionary of the store product size info
/// Measurement names arrive camelCase from the store-products API (e.g. "bustRound"),
/// but the get-size API expects the web widget's snake_case names ("bust_round")
internal func getItemSizesDict(
	storeProduct: VirtusizeServerProduct,
	sizeLabel: (String) -> String = { $0 }
) -> [String: [String: Int?]] {
	var itemSizesDict: [String: [String: Int?]] = [:]
	for productSize in storeProduct.sizes {
		itemSizesDict[sizeLabel(productSize.name ?? "undefined")] = Dictionary(
			productSize.measurements.map { (camelCaseToSnakeCase($0.key), $0.value) },
			uniquingKeysWith: { first, _ in first }
		)
	}
	return itemSizesDict
}

internal func camelCaseToSnakeCase(_ string: String) -> String {
	string.replacingOccurrences(of: "[A-Z]", with: "_$0", options: .regularExpression).lowercased()
}
