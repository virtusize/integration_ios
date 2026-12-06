//
//  VirtusizeServerProductAdditionalInfo.swift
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

/// This class represents the additional info of a store product
internal class VirtusizeServerProductAdditionalInfo: Codable {
	/// The brand of the store product
	let brand: String
	/// The gender for the store product
	let gender: String?
	/// The list of the product sizes
	let sizes: [String: [String: Int?]]
	/// The model info
	let modelInfo: [String: VirtusizeAnyCodable]?
	/// The general fit key
	let fit: String?
	/// The store product style
	let style: String?
	/// The brand sizing info
	let brandSizing: VirtusizeBrandSizing?
	/// An explicit JSON null is distinct from a missing flag for kids.
	let itemMeasurements: VirtusizeAnyCodable?
	let sizetable: VirtusizeAnyCodable?
	let sizingRegion: VirtusizeAnyCodable?
	let noVisor: VirtusizeAnyCodable?
	let clientSizeOrder: VirtusizeAnyCodable?
	let fitAdjust: VirtusizeAnyCodable?
	/// Shoe category, such as `sneakers`
	let category: VirtusizeAnyCodable?
	/// Shoe last width, such as `wide`. The store API may send `widthType` or `width_type`
	let widthType: VirtusizeAnyCodable?
	/// Shoe toe shape, such as `round`. The store API may send `frontShape` or `front_shape`
	let frontShape: VirtusizeAnyCodable?

	private enum CodingKeys: String, CodingKey {
		case brand, gender, sizes, modelInfo, fit, style, brandSizing, itemMeasurements
		case category, widthType, frontShape, sizetable, sizingRegion, noVisor, clientSizeOrder, fitAdjust
	}

	private enum AlternateKeys: String, CodingKey {
		case modelInfo = "model_info"
		case itemMeasurements = "item_measurements"
		case sizingRegion = "sizing_region"
		case noVisor = "no_visor"
		case clientSizeOrder = "client_size_order"
		case fitAdjust = "fit_adjust"
		case widthType = "width_type"
		case frontShape = "front_shape"
	}

	required init(from decoder: Decoder) throws {
		let values = try decoder.container(keyedBy: CodingKeys.self)
		let alternate = try decoder.container(keyedBy: AlternateKeys.self)
		guard !values.allKeys.isEmpty || !alternate.allKeys.isEmpty else {
			throw DecodingError.keyNotFound(CodingKeys.brand, .init(
				codingPath: decoder.codingPath,
				debugDescription: "No product additional info fields"
			))
		}
		brand = (try? values.decode(String.self, forKey: .brand)) ?? ""
		gender = try? values.decode(String.self, forKey: .gender)
		if let productSizes = try? values.decode([String: [String: Int?]].self, forKey: .sizes) {
			sizes = productSizes
		} else {
			sizes = [:]
		}
		modelInfo = (try? values.decode([String: VirtusizeAnyCodable].self, forKey: .modelInfo))
			?? (try? alternate.decode([String: VirtusizeAnyCodable].self, forKey: .modelInfo))
		fit = try? values.decode(String.self, forKey: .fit)
		style = try? values.decode(String.self, forKey: .style)
		brandSizing = try? values.decode(VirtusizeBrandSizing.self, forKey: .brandSizing)
		func raw(_ key: CodingKeys, alternateKey: AlternateKeys) -> VirtusizeAnyCodable? {
			(try? values.decode(VirtusizeAnyCodable.self, forKey: key))
				?? (try? alternate.decode(VirtusizeAnyCodable.self, forKey: alternateKey))
		}
		itemMeasurements = raw(.itemMeasurements, alternateKey: .itemMeasurements)
		sizetable = try? values.decode(VirtusizeAnyCodable.self, forKey: .sizetable)
		sizingRegion = raw(.sizingRegion, alternateKey: .sizingRegion)
		noVisor = raw(.noVisor, alternateKey: .noVisor)
		clientSizeOrder = raw(.clientSizeOrder, alternateKey: .clientSizeOrder)
		fitAdjust = raw(.fitAdjust, alternateKey: .fitAdjust)
		category = try? values.decode(VirtusizeAnyCodable.self, forKey: .category)
		widthType = raw(.widthType, alternateKey: .widthType)
		frontShape = raw(.frontShape, alternateKey: .frontShape)
	}
}
