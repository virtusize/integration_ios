//
//  VirtusizeGetSizeParamsShoe.swift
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
internal struct VirtusizeGetSizeParamsShoe: Codable {
    /// The payload region is fixed by the web widget, independently of the endpoint.
    var region = "jp"
    /// The additional information about the product
    var additionalInfo: [String: VirtusizeAnyCodable] = [:]
    /// The user body data, without predicted foot length and width
    var bodyData: [String: [String: VirtusizeAnyCodable]] = [:]
    /// The five web widget footwear fields.
    var footwearData: [String: VirtusizeAnyCodable] = [:]
    /// The item sizes
    var itemSizesOrig: [String: [String: Int?]] = [:]
    /// The user's gender
    var userGender: String = ""
    /// The product name
    var productName: String = ""

    /// Initializes the VirtusizeGetSizeParamsShoe structure
    ///
    /// - Parameters:
    ///   - productTypes: The list of available `VirtusizeProductType`
    ///   - storeProduct: The store product info in the type of `VirtusizeInternalProduct`
    ///   - userBodyProfile: The user body profile
    init(
        productTypes _: [VirtusizeProductType],
        storeProduct: VirtusizeServerProduct,
        userBodyProfile: VirtusizeUserBodyProfile?
    ) {
        let info = storeProduct.storeProductMeta?.additionalInfo
        itemSizesOrig = getItemSizesDict(storeProduct: storeProduct, sizeLabel: shoeSizeLabel)
        additionalInfo = [
            "brand": VirtusizeAnyCodable(info?.brand.lowercased() ?? ""),
            "fit": VirtusizeAnyCodable(info?.fit?.nonEmpty ?? "regular"),
            "sizes": VirtusizeAnyCodable(snakeCaseSizeMeasurements(info?.sizes ?? [:], sizeLabel: shoeSizeLabel)),
            "style": VirtusizeAnyCodable(info?.style ?? ""),
            "gender": VirtusizeAnyCodable(info?.gender?.nonEmpty),
            "item_measurements": info?.itemMeasurements?.snakeCasedRecommendationMetadata ?? VirtusizeAnyCodable(())
        ]
        additionalInfo["category"] = info?.category?.snakeCasedRecommendationMetadata
        additionalInfo["width_type"] = info?.widthType?.snakeCasedRecommendationMetadata
        additionalInfo["front_shape"] = info?.frontShape?.snakeCasedRecommendationMetadata
        additionalInfo["sizing_region"] = info?.sizingRegion?.snakeCasedRecommendationMetadata
        additionalInfo["model_info"] = recommendationModelInfo(info)
        bodyData = getBodyDataDict(userBodyProfile: userBodyProfile)
        footwearData = footwearPayload(userBodyProfile?.footwearData ?? [:])
        userGender = userBodyProfile?.gender ?? ""
    }
}

private func footwearPayload(_ data: [String: VirtusizeAnyCodable]) -> [String: VirtusizeAnyCodable] {
    func field(_ keys: String...) -> VirtusizeAnyCodable {
        keys.lazy.compactMap { data[$0]?.ifJavaScriptTruthy }.first ?? VirtusizeAnyCodable("")
    }

    let style = ["shoeStyle", "shoe_style", "type"]
        .compactMap { (data[$0]?.value as? String)?.nonEmpty }
        .first ?? "sneakers"
    return [
        "brand": field("brand"),
        "size": field("size", "shoeSize", "shoe_size"),
        "foot_width": field("footWidth", "foot_width"),
        "toe_shape": field("toeShape", "toe_shape"),
        "type": VirtusizeAnyCodable(style)
    ]
}

internal func shoeSizeLabel(_ label: String) -> String {
    label.replacingOccurrences(of: "&#46;", with: ".")
}
