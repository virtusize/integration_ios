//
//  JSON+Exensions.swift
//  Virtusize
//
//  Copyright (c) 2025 Virtusize KK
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

internal extension JSONObject {
	mutating func deepMerge(source: JSONObject) {
		for (key, value) in source {
			if let newJson = value as? JSONObject, let existingJson = self[key] as? JSONObject {
				// update
				var mergedDict = existingJson
				mergedDict.deepMerge(source: newJson)
				self[key] = mergedDict
			} else if let newArray = value as? [Any], let existingArray = self[key] as? [Any] {
				// attach
				self[key] = existingArray + newArray
			} else {
				// set
				self[key] = value
			}
		}
	}
}

internal extension Array where Element == String {
	/// Orders the strings the way JavaScript iterates the keys of an object keyed by them:
	/// integer-like keys (e.g. "110", "120") first in ascending numeric order, then the
	/// other keys in their original order.
	///
	/// Used to send size names in the same order as the web widget, since the
	/// size recommendation API result depends on it.
	func sortedLikeJavaScriptObjectKeys() -> [String] {
		func integerKey(_ key: String) -> UInt32? {
			// JavaScript treats only canonical non-negative integers below 2^32 - 1 as index keys
			guard let value = UInt32(key), String(value) == key, value < UInt32.max else {
				return nil
			}
			return value
		}
		let integerKeys = self
			.compactMap { key in integerKey(key).map { (key: key, index: $0) } }
			.sorted { $0.index < $1.index }
			.map { $0.key }
		let otherKeys = filter { integerKey($0) == nil }
		return integerKeys + otherKeys
	}
}

/// A minimal JSON value whose object keys are serialized in insertion order.
/// `JSONEncoder` and `JSONSerialization` do not preserve key order on iOS 15/16.
internal indirect enum OrderedJSONValue {
	case object([(String, OrderedJSONValue)])
	case array([OrderedJSONValue])
	case string(String)
	case int(Int)
	case double(Double)
	case bool(Bool)
	case null

	/// The JSON text of this value
	var serialized: String {
		switch self {
		case .object(let pairs):
			let members = pairs.map { "\"\(OrderedJSONValue.escape($0.0))\":\($0.1.serialized)" }
			return "{\(members.joined(separator: ","))}"
		case .array(let values):
			return "[\(values.map { $0.serialized }.joined(separator: ","))]"
		case .string(let string):
			return "\"\(OrderedJSONValue.escape(string))\""
		case .int(let int):
			return String(int)
		case .double(let double):
			return String(double)
		case .bool(let bool):
			return bool ? "true" : "false"
		case .null:
			return "null"
		}
	}

	/// Escapes a string for use inside JSON quotes
	static func escape(_ string: String) -> String {
		var escaped = ""
		for scalar in string.unicodeScalars {
			switch scalar {
			case "\"":
				escaped += "\\\""
			case "\\":
				escaped += "\\\\"
			case "\n":
				escaped += "\\n"
			case "\r":
				escaped += "\\r"
			case "\t":
				escaped += "\\t"
			case _ where scalar.value < 0x20:
				escaped += String(format: "\\u%04x", scalar.value)
			default:
				escaped.unicodeScalars.append(scalar)
			}
		}
		return escaped
	}
}

/// Reads ordered object keys from an already-validated response. Foundation's keyed decoders
/// discard source order, which matters for size charts and PDC size names.
internal func jsonObjectKeys(in json: String, at path: [String]) -> [String]? {
	guard let jsonStructurePattern else { return nil }
	let range = NSRange(json.startIndex..<json.endIndex, in: json)
	let tokens = jsonStructurePattern.matches(in: json, range: range).compactMap {
		Range($0.range, in: json).map { json[$0] }
	}

	func members(at start: Int) -> [(String, Int)]? {
		guard start < tokens.count, tokens[start] == "{" else { return nil }
		var depth = 1
		var members: [(String, Int)] = []
		for index in (start + 1)..<tokens.count {
			switch tokens[index] {
			case "{", "[": depth += 1
			case "}", "]": depth -= 1
			default:
				if depth == 1, tokens[index].first == "\"", index + 2 < tokens.count, tokens[index + 1] == ":",
				   let key = try? JSONDecoder().decode(String.self, from: Data(tokens[index].utf8)) {
					members.append((key, index + 2))
				}
			}
			if depth == 0 { return members }
		}
		return nil
	}

	var start = 0
	for name in path {
		guard let index = members(at: start)?.last(where: { $0.0 == name })?.1 else { return nil }
		start = index
	}
	return members(at: start)?.map { $0.0 }
}

private let jsonStructurePattern = try? NSRegularExpression(pattern: #""(?:\\.|[^"\\])*"|[{}\[\]:,]|[^{}\[\]:,"\s]+"#)

/// Re-serializes the recommendation charts in JavaScript key order. Known source orders
/// are supplied separately from payload metadata so no synthetic `client_size_order` is needed.
internal func jsonWithOrderedSizeMaps(
	_ data: Data,
	itemSizeOrder: [String]? = nil,
	additionalSizeOrder: [String]? = nil
) -> Data? {
	guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }

	func chart(_ value: Any, order: [String], matchSuffix: Bool = false) -> OrderedJSONValue {
		guard let map = value as? [String: Any] else { return .fromJSONObject(value) }
		let keys = orderSizeKeys(Array(map.keys), preferredOrder: order, matchSuffix: matchSuffix)
		return .object(keys.map { ($0, .fromJSONObject(map[$0]!)) })
	}

	func recommendation(_ item: [String: Any]) -> OrderedJSONValue {
		let info = item["additional_info"] as? [String: Any] ?? [:]
		let clientOrder = info["client_size_order"] as? [String] ?? []
		return .object(item.map { key, value in
			switch key {
			case "item_sizes_orig":
				return (key, chart(value, order: itemSizeOrder ?? clientOrder))
			case "additional_info":
				return (key, .object(info.map { infoKey, child in
					guard infoKey == "sizes" else { return (infoKey, .fromJSONObject(child)) }
					let order = additionalSizeOrder ?? (clientOrder + (itemSizeOrder ?? []))
					return (infoKey, chart(child, order: order, matchSuffix: additionalSizeOrder == nil))
				}))
			default:
				return (key, .fromJSONObject(value))
			}
		})
	}

	let result: OrderedJSONValue
	if object["items"] is [[String: Any]] {
		result = .object(object.map { key, value in
			if key == "items", let items = value as? [[String: Any]] {
				return (key, .array(items.map(recommendation)))
			}
			return (key, .fromJSONObject(value))
		})
	} else {
		result = recommendation(object)
	}
	return Data(result.serialized.utf8)
}

extension OrderedJSONValue {
	static func fromJSONObject(_ value: Any) -> OrderedJSONValue {
		if value is NSNull {
			return .null
		}
		if let dictionary = value as? [String: Any] {
			return .object(dictionary.map { ($0.key, fromJSONObject($0.value)) })
		}
		if let array = value as? [Any] {
			return .array(array.map { fromJSONObject($0) })
		}
		if let string = value as? String {
			return .string(string)
		}
		if let number = value as? NSNumber {
			if CFGetTypeID(number) == CFBooleanGetTypeID() {
				return .bool(number.boolValue)
			}
			if let integer = Int(number.stringValue) {
				return .int(integer)
			}
			return .double(number.doubleValue)
		}
		return .null
	}
}

/// Exact names win; when inferring metadata order, `XS` can follow the catalog's `J/XS`.
internal func orderSizeKeys(_ keys: [String], preferredOrder: [String], matchSuffix: Bool = false) -> [String] {
	var remaining = Set(keys)
	var ordered: [String] = []
	for name in preferredOrder {
		let key = matchSuffix ? bestSizeKey(in: remaining, for: name) : name
		guard let match = key, remaining.remove(match) != nil else { continue }
		ordered.append(match)
	}
	return (ordered + remaining.sorted()).sortedLikeJavaScriptObjectKeys()
}

private func bestSizeKey(in keys: Set<String>, for clientName: String) -> String? {
	if keys.contains(clientName) {
		return clientName
	}
	return keys
		.filter { clientName.hasSuffix("/\($0)") }
		.max { $0.count < $1.count }
}
