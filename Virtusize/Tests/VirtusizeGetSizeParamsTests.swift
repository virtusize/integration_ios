//
//  VirtusizeGetSizeParamsTests.swift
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

import XCTest
@testable import Virtusize

class VirtusizeGetSizeParamsTests: XCTestCase {

	// swiftlint:disable:next function_body_length
    func testEncoding_hasFullGetSizeParamsData_shouldHaveExpectedDictionary() throws {
        let actualGetSizeParams = VirtusizeGetSizeParams(
            productTypes: TestFixtures.getProductTypes(),
            storeProduct: TestFixtures.getStoreProduct(gender: "female")!,
            userBodyProfile: TestFixtures.getUserBodyProfile()
        )

        let expectedGetSizeParamsData = Data(
            """
            {
                "appOrigin": 2,
                "userGender": "female",
                "userHeight": 1630,
                "userWeight": 50,
                "userAge": 32,
                "items": [
                    {
                        "additionalInfo": {
                            "brand": "virtusize",
                            "fit": "regular",
                            "sizes": {
                                "35": {
                                    "sleeve": 805,
                                    "bust": 630,
                                    "height": 740
                                },
                                "36": {
                                    "sleeve": 825,
                                    "bust": 645,
                                    "height": 750
                                },
                                "37": {
                                    "sleeve": 845,
                                    "bust": 660,
                                    "height": 760
                                }
                            },
                            "gender": "female",
                            "model_info": {
                                "hip": 85,
                                "size": "38",
                                "bust": 78,
                                "waist": 56,
                                "height": 165
                            },
                            "style": "fashionable",
                            "item_measurements": null
                        },
                        "itemSizesOrig": {
                            "35": {
                                "sleeve": 805,
                                "bust": 630,
                                "height": 740
                            },
                            "36": {
                                "sleeve": 825,
                                "bust": 645,
                                "height": 750
                            },
                            "37": {
                                "sleeve": 845,
                                "bust": 660,
                                "height": 760
                            }
                        },
                        "productType": "jacket",
                        "extProductId": "694",
                        "fitAdjust": null
                    }
                ],
                "bodyData": {
                    "neck": {
                        "value": 300,
                        "predicted": true
                    },
                    "bust_width": {
                        "value": 245,
                        "predicted": true
                    },
                    "sleeve_length": {
                        "value": 520,
                        "predicted": true
                    },
                    "shoulder_width": {
                        "value": 340,
                        "predicted": true
                    },
                    "waist": {
                        "value": 630,
                        "predicted": true
                    },
                    "waist_height": {
                        "value": 920,
                        "predicted": true
                    },
                    "shoulder": {
                        "value": 370,
                        "predicted": true
                    },
                    "bicep": {
                        "value": 220,
                        "predicted": true
                    },
                    "chest": {
                        "value": 760,
                        "predicted": true
                    },
                    "shoulder_height": {
                        "value": 1240,
                        "predicted": true
                    },
                    "waist_width": {
                        "value": 225,
                        "predicted": true
                    },
                    "hip_height": {
                        "value": 750,
                        "predicted": true
                    },
                    "sleeve": {
                        "value": 720,
                        "predicted": true
                    },
                    "thigh": {
                        "value": 480,
                        "predicted": true
                    },
                    "rise": {
                        "value": 215,
                        "predicted": true
                    },
                    "head_height": {
                        "value": 215,
                        "predicted": true
                    },
                    "knee_height": {
                        "value": 395,
                        "predicted": true
                    },
                    "armpit_height": {
                        "value": 1130,
                        "predicted": true
                    },
                    "hip_width": {
                        "value": 300,
                        "predicted": true
                    },
                    "bust": {
                        "value": 755,
                        "predicted": true
                    },
                    "inseam": {
                        "value": 700,
                        "predicted": true
                    },
                    "hip": {
                        "value": 830,
                        "predicted": true
                    },
                    "ankle_height": {
                        "value": 0,
                        "predicted": true
                    },
                    "underbust": {
                        "value": 0,
                        "predicted": true
                    },
                    "bra_country": {
                        "value": "",
                        "predicted": false
                    },
                    "bra_cup": {
                        "value": "",
                        "predicted": false
                    },
                    "bra_band": {
                        "value": 0,
                        "predicted": false
                    }
                }
            }
            """.utf8)

        guard let expectedJsonObject = try? JSONSerialization.jsonObject(
                with: expectedGetSizeParamsData, options: []
        ) else {
            XCTFail("Failed constructing an expected JsonObject from \(expectedGetSizeParamsData)")
            return
        }

        guard let actualJsonObject = try? JSONSerialization.jsonObject(
                with: JSONEncoder().encode(actualGetSizeParams), options: []
        ) else {
            XCTFail("Failed constructing an expected JsonObject from \(expectedGetSizeParamsData)")
            return
        }

        guard let expectedDict = expectedJsonObject as? NSDictionary else {
            XCTFail("Failed casting expected JSON object (i.e. \(expectedJsonObject)) to an NSDictionary")
            return
        }

        guard let actualDict = actualJsonObject as? NSDictionary else {
            XCTFail("Failed casting actual object (i.e. \(actualJsonObject)) to an NSDictionary")
            return
        }
        XCTAssertEqual(expectedDict, actualDict)
    }

    func testEncoding_hasEmptyGetSizeParamsData_shouldHaveExpectedDictionary() throws {
        let actualGetSizeParams = VirtusizeGetSizeParams(
            productTypes: [],
            storeProduct: try recommendationProduct(meta: #""additionalInfo": {}"#),
            userBodyProfile: nil
        )
        let json = try jsonObject(JSONEncoder().encode(actualGetSizeParams))
        let item = try XCTUnwrap((json["items"] as? [[String: Any]])?.first)
        let info = try XCTUnwrap(item["additionalInfo"] as? [String: Any])
        XCTAssertEqual(info["brand"] as? String, "")
        XCTAssertEqual(info["fit"] as? String, "regular")
        XCTAssertEqual(info["style"] as? String, "")
        XCTAssertEqual(info["sizes"] as? [String: Int], [:])
        XCTAssertTrue(info["gender"] is NSNull)
        XCTAssertTrue(info["item_measurements"] is NSNull)
        XCTAssertNil(info["client_size_order"])
        XCTAssertNil(info["model_info"])
        XCTAssertTrue(item["fitAdjust"] is NSNull)
        XCTAssertEqual(json["userGender"] as? String, "")
        XCTAssertEqual(json["userHeight"] as? Int, 0)
        XCTAssertEqual(json["userWeight"] as? Int, 0)
        XCTAssertEqual(json["userAge"] as? Int, 0)
        let body = try XCTUnwrap(json["bodyData"] as? [String: [String: Any]])
        XCTAssertEqual(body.count, 27)
        XCTAssertEqual(body["chest"]?["value"] as? Int, 0)
        XCTAssertEqual(body["bra_band"]?["value"] as? Int, 0)
        XCTAssertEqual(body["bra_country"]?["value"] as? String, "")
    }

    func testItemForwardsMetadataAndUsesIndependentChartOrders() throws {
        let product = try recommendationProduct(
            sizes: """
            {"name":"M","measurements":{"frontRise":220}},
            {"name":"10","measurements":{}},{"name":"S","measurements":{}},{"name":"2","measurements":{}}
            """,
            meta: """
            "brand":"Catalog BRAND","gender":"female",
            "additionalInfo":{
              "gender":"","fit":"","style":"","itemMeasurements":false,
              "modelInfo":{"height":0,"size":"M","footLength":260},
              "sizetable":{"available":true,"ratio":1.25,"empty":null},
              "sizing_region":["JP",2],"noVisor":true,"clientSizeOrder":["S","M",10],
              "fit_adjust":-0.25,
              "sizes":{"S":{"frontRise":null},"M":{"frontRise":220},"10":{},"2":{}}
            }
            """
        )
        let profile = VirtusizeUserBodyProfile(
            gender: "female", age: nil, height: nil, weight: " 56.9 kg",
            bodyData: ["chest": 999, "bust": 755, "footWidth": 90, "ankleHeight": 75, "custom": 123],
            braSize: ["country": VirtusizeAnyCodable("JP"), "cup": VirtusizeAnyCodable("C"),
                      "band": VirtusizeAnyCodable(70), "other": VirtusizeAnyCodable("ignored")]
        )
        let request = try XCTUnwrap(APIRequest.getBodyProfileRecommendedSize(
            productTypes: [], storeProduct: product, userBodyProfile: profile
        ))
        let body = try XCTUnwrap(request.httpBody)
        let payload = try jsonObject(body)
        let item = try XCTUnwrap((payload["items"] as? [[String: Any]])?.first)
        let info = try XCTUnwrap(item["additional_info"] as? [String: Any])
        XCTAssertEqual(payload["user_weight"] as? Int, 56)
        XCTAssertEqual(info["brand"] as? String, "catalog brand")
        XCTAssertEqual(info["gender"] as? String, "female")
        XCTAssertEqual(info["fit"] as? String, "regular")
        XCTAssertEqual(info["style"] as? String, "")
        XCTAssertEqual(info["item_measurements"] as? Bool, false)
        XCTAssertEqual(info["no_visor"] as? Bool, true)
        XCTAssertEqual(info["sizing_region"] as? NSArray, ["JP", 2])
        XCTAssertEqual(info["client_size_order"] as? NSArray, ["S", "M", 10])
        let sizetable = try XCTUnwrap(info["sizetable"] as? [String: Any])
        XCTAssertEqual(sizetable["ratio"] as? Double, 1.25)
        XCTAssertEqual(sizetable["available"] as? Bool, true)
        XCTAssertTrue(sizetable["empty"] is NSNull)
        XCTAssertNil(info["model_info"])
        XCTAssertEqual(item["fit_adjust"] as? Double, -0.25)
        XCTAssertNil(info["fit_adjust"])
        let chart = info["sizes"] as? [String: [String: Any]]
        XCTAssertTrue(chart?["S"]?["front_rise"] is NSNull)
        let text = try XCTUnwrap(String(data: body, encoding: .utf8))
        XCTAssertTrue(text.contains(#""item_sizes_orig":{"2":{},"10":{},"M":{"front_rise":220},"S":{}}"#))
        XCTAssertTrue(text.contains(#""sizes":{"2":{},"10":{},"S":{"front_rise":null},"M":{"front_rise":220}}"#))

        let measurements = try XCTUnwrap(payload["body_data"] as? [String: [String: Any]])
        XCTAssertEqual(measurements.count, 27)
        XCTAssertEqual(measurements["chest"]?["value"] as? Int, 760)
        XCTAssertEqual(measurements["bust"]?["value"] as? Int, 755)
        XCTAssertEqual(measurements["ankle_height"]?["value"] as? Int, 75)
        XCTAssertEqual(measurements["bra_band"]?["value"] as? Int, 700)
        XCTAssertEqual(measurements["bra_country"]?["value"] as? String, "JP")
        XCTAssertEqual(measurements["bra_cup"]?["value"] as? String, "C")
        XCTAssertEqual(measurements["bra_cup"]?["predicted"] as? Bool, false)
        XCTAssertNil(measurements["custom"])
        XCTAssertNil(measurements["foot_width"])
        XCTAssertNil(measurements["bra_other"])
    }

    func testItemOmitsFalsyMetadataAndIgnoresStandaloneChest() throws {
        let product = try recommendationProduct(meta: """
        "additionalInfo":{"sizetable":false,"sizingRegion":"","noVisor":0,"clientSizeOrder":null,"fitAdjust":0,
                          "modelInfo":{"height":172,"size":""}}
        """)
        let profile = VirtusizeUserBodyProfile(
            gender: "", age: nil, height: nil, weight: "not 30", bodyData: ["chest": 999]
        )
        let params = VirtusizeGetSizeParams(productTypes: [], storeProduct: product, userBodyProfile: profile)
        let json = try jsonObject(JSONEncoder().encode(params))
        let item = try XCTUnwrap((json["items"] as? [[String: Any]])?.first)
        let info = try XCTUnwrap(item["additionalInfo"] as? [String: Any])
        for key in ["sizetable", "sizing_region", "no_visor", "client_size_order", "model_info"] {
            XCTAssertNil(info[key], key)
        }
        XCTAssertTrue(item["fitAdjust"] is NSNull)
        XCTAssertEqual(json["userWeight"] as? Int, 0)
        XCTAssertEqual(params.bodyData["chest"]?["value"]?.value as? Int, 0)
    }
}

class VirtusizeRecommendationMetadataTests: XCTestCase {
    func testItemSnakeCasesNestedMetadataOnTheWire() throws {
        let product = try recommendationProduct(
            sizes: #"{"name":"SizeSmall","measurements":{"frontRise":220}}"#,
            meta: """
            "additionalInfo":{
              "sizes":{"SizeSmall":{"frontRise":220}},
              "sizetable":{"tableRows":[[{"firstSize":"SizeSmall"}],null,false]},
              "sizingRegion":{"regionCode":"JP"},"noVisor":{"hideVisor":true},
              "clientSizeOrder":["SizeSmall",{"displaySize":"Small"}],
              "itemMeasurements":{"useMeasurements":false},
              "fitAdjust":[{"frontFit":-0.25}],
              "modelInfo":{"height":172,"size":"SizeSmall","modelShape":{"frontWidth":25}}
            }
            """
        )
        let profile = VirtusizeUserBodyProfile(
            gender: "female", age: 38, height: 1610, weight: nil, bodyData: nil,
            braSize: ["band": VirtusizeAnyCodable("70.5")]
        )
        let request = try XCTUnwrap(APIRequest.getBodyProfileRecommendedSize(
            productTypes: [], storeProduct: product, userBodyProfile: profile
        ))
        let payload = try jsonObject(XCTUnwrap(request.httpBody))
        let item = try XCTUnwrap((payload["items"] as? [[String: Any]])?.first)
        let info = try XCTUnwrap(item["additional_info"] as? [String: Any])
        XCTAssertEqual(item["fit_adjust"] as? [[String: Double]], [["front_fit": -0.25]])
        let chart = ["SizeSmall": ["front_rise": 220]]
        XCTAssertEqual(item["item_sizes_orig"] as? [String: [String: Int]], chart)
        XCTAssertEqual(info["sizes"] as? [String: [String: Int]], chart)
        XCTAssertEqual(info["sizing_region"] as? [String: String], ["region_code": "JP"])
        XCTAssertEqual(info["no_visor"] as? [String: Bool], ["hide_visor": true])
        XCTAssertEqual(info["item_measurements"] as? [String: Bool], ["use_measurements": false])
        XCTAssertEqual(info["client_size_order"] as? NSArray, ["SizeSmall", ["display_size": "Small"]])
        let rows = [["first_size": "SizeSmall"]]
        XCTAssertEqual(info["sizetable"] as? NSDictionary, ["table_rows": [rows, NSNull(), false]])
        let model = info["model_info"] as? [String: Any]
        XCTAssertEqual(model?["model_shape"] as? [String: Int], ["front_width": 25])
        let measurements = payload["body_data"] as? [String: [String: Any]]
        XCTAssertEqual(measurements?["bra_band"]?["value"] as? String, "70.5")
        XCTAssertEqual(measurements?["bra_band"]?["predicted"] as? Bool, false)
    }
}

private func jsonObject(_ data: Data) throws -> [String: Any] {
    try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
}

private func recommendationProduct(
    sizes: String = "", meta: String, productType: Int = 8
) throws -> VirtusizeServerProduct {
    let json = """
    {"id":1,"sizes":[\(sizes)],"name":"Catalog","externalId":"OQZ28","productType":\(productType),
     "storeProductMeta":{"id":1,\(meta)}}
    """
    let product = try JSONDecoder().decode(VirtusizeServerProduct.self, from: Data(json.utf8))
    product.recommendationChartOrder = jsonObjectKeys(in: json, at: ["storeProductMeta", "additionalInfo", "sizes"])
    return product
}

class VirtusizeGetSizeParamsKidTests: XCTestCase {

    func testEncoding_kidGetSizeParams_shouldUseKidPayloadKeys() throws {
        let actualGetSizeParams = VirtusizeGetSizeParamsKid(
            productTypes: TestFixtures.getProductTypes(),
            storeProduct: TestFixtures.getStoreProduct(gender: "girl")!,
            userBodyProfile: TestFixtures.getUserBodyProfile()
        )
        let json = try JSONSerialization.jsonObject(
            with: actualGetSizeParams.jsonData()!
        ) as? [String: Any]

        XCTAssertEqual(json?["ext_product_id"] as? String, TestFixtures.externalProductId)
        let product = json?["product"] as? [String: Any]
        XCTAssertEqual(product?["gender"] as? String, "girl")
        XCTAssertEqual(product?["productType"] as? String, "jacket")
        let user = json?["user"] as? [String: Any]
        XCTAssertEqual((user?["weight"] as? NSNumber)?.intValue, 50)
        XCTAssertEqual((user?["height"] as? NSNumber)?.intValue, 1630)
    }

    func testEncoding_kidGetSizeParamsFromPredictedProfile_shouldMatchWidgetPayload() throws {
        let userBodyProfile = VirtusizeKidBodyProfile(
            gender: "boy",
            age: 5,
            height: 1070,
            weight: "17"
        ).applyingPredictedMeasurements([
            "ankleHeight": VirtusizeAnyCodable(50),
            "hipWidth": VirtusizeAnyCodable(195),
            "bust": VirtusizeAnyCodable(535),
            "sleeveLength": VirtusizeAnyCodable(345.0),
            "unknown": VirtusizeAnyCodable(nil as Int?)
        ])

        let actualGetSizeParams = VirtusizeGetSizeParamsKid(
            productTypes: TestFixtures.getProductTypes(),
            storeProduct: TestFixtures.getStoreProduct(gender: "kids")!,
            userBodyProfile: userBodyProfile
        )
        let json = try JSONSerialization.jsonObject(
            with: actualGetSizeParams.jsonData()!
        ) as? [String: Any]

        let product = json?["product"] as? [String: Any]
        XCTAssertEqual(product?["gender"] as? String, "kids")
        // size_measurements is additionalInfo.sizes as-is, like the web widget sends it
        let sizeMeasurements = product?["size_measurements"] as? [String: [String: Any]]
        XCTAssertEqual(Set(sizeMeasurements?.keys.map { $0 } ?? []), ["35", "36", "37"])
        XCTAssertEqual(
            sizeMeasurements?["35"] as? [String: Int],
            ["height": 740, "bust": 630, "sleeve": 805]
        )
        let user = json?["user"] as? [String: Any]
        XCTAssertEqual(user?["gender"] as? String, "boy")
        XCTAssertEqual((user?["height"] as? NSNumber)?.intValue, 1070)
        XCTAssertEqual((user?["weight"] as? NSNumber)?.intValue, 17)
        XCTAssertEqual((user?["age"] as? NSNumber)?.intValue, 5)

        // The /kid payload keeps the camelCase names returned by the predict API and adds no "chest" alias
        let bodyData = user?["bodyData"] as? [String: [String: Any]]
        XCTAssertEqual(Set(bodyData?.keys.map { $0 } ?? []), ["ankleHeight", "hipWidth", "bust", "sleeveLength"])
        XCTAssertEqual((bodyData?["hipWidth"]?["value"] as? NSNumber)?.intValue, 195)
        XCTAssertEqual((bodyData?["sleeveLength"]?["value"] as? NSNumber)?.intValue, 345)
        XCTAssertEqual(bodyData?["hipWidth"]?["predicted"] as? Bool, true)
        XCTAssertNil(bodyData?["hip_width"])
        XCTAssertNil(bodyData?["chest"])
    }

    func testKidGetSizeParams_serializesSizesInWidgetOrder() throws {
        let actualGetSizeParams = VirtusizeGetSizeParamsKid(
            productTypes: TestFixtures.getProductTypes(),
            storeProduct: TestFixtures.getStoreProduct(gender: "kids")!,
            userBodyProfile: TestFixtures.getUserBodyProfile()
        )
        let json = String(data: actualGetSizeParams.jsonData()!, encoding: .utf8)!

        // The /kid API result depends on the order of sizeNames and size_measurements keys
        XCTAssertTrue(json.contains("\"sizeNames\":[\"35\",\"36\",\"37\"]"), json)
        let sizeMeasurementsStart = json.range(of: "\"size_measurements\":")!.upperBound
        let sizeMeasurements = json[sizeMeasurementsStart...]
        let index35 = sizeMeasurements.range(of: "\"35\":")!.lowerBound
        let index36 = sizeMeasurements.range(of: "\"36\":")!.lowerBound
        let index37 = sizeMeasurements.range(of: "\"37\":")!.lowerBound
        XCTAssertTrue(index35 < index36 && index36 < index37, json)
        XCTAssertTrue(json.hasPrefix("{\"product\":{\"brand\":"), json)
        XCTAssertTrue(json.hasSuffix("\"ext_product_id\":\"\(TestFixtures.externalProductId)\"}"), json)
    }

    func testKidUsesPDCAndKeepsChartCasingAndOrder() throws {
        let product = try recommendationProduct(meta: """
        "brand":"Catalog","gender":"kids",
        "additionalInfo":{"sizes":{"M":{"frontRise":220},"S":{"frontRise":190}}}
        """)
        product.kidRecommendationProductCheck = VirtusizeKidRecommendationProductCheck(
            json: #"""
            {"data":{"brand":"PDC Brand","gender":"girl",
              "sizeNames":{"S\"":"Small","10":"Ten","M":"Medium","2":"Two"}}}
            """#,
            productTypeName: "pdcProductType"
        )
        let profile = VirtusizeUserBodyProfile(
            gender: "girl", age: 8, height: 1260, weight: "23.5", bodyData: ["hipWidth": 200]
        )
        let params = VirtusizeGetSizeParamsKid(productTypes: [], storeProduct: product, userBodyProfile: profile)
        let body = try XCTUnwrap(params.jsonData())
        let json = try jsonObject(body)
        let productJSON = try XCTUnwrap(json["product"] as? [String: Any])
        XCTAssertEqual(productJSON["brand"] as? String, "PDC Brand")
        XCTAssertEqual(productJSON["gender"] as? String, "girl")
        XCTAssertEqual(productJSON["productType"] as? String, "pdcProductType")
        XCTAssertEqual(productJSON["sizeNames"] as? [String], ["2", "10", "S\"", "M"])
        let text = try XCTUnwrap(String(data: body, encoding: .utf8))
        XCTAssertTrue(text.contains(#""size_measurements":{"M":{"frontRise":220},"S":{"frontRise":190}}"#))
        XCTAssertEqual((json["user"] as? [String: Any])?["weight"] as? Int, 24)
    }

    func testKidOmitsChartWhenItemMeasurementsIsExplicitNull() throws {
        let product = try recommendationProduct(meta: """
        "additionalInfo":{"itemMeasurements":null,"sizes":{"M":{"height":740}}}
        """)
        let params = VirtusizeGetSizeParamsKid(productTypes: [], storeProduct: product, userBodyProfile: nil)
        let json = try jsonObject(XCTUnwrap(params.jsonData()))
        XCTAssertNil((json["product"] as? [String: Any])?["size_measurements"])
    }

    func testKidBodyData_intValue_parsesWidgetEventValues() {
        XCTAssertEqual(VirtusizeKidBodyProfile.intValue("107"), 107)
        XCTAssertEqual(VirtusizeKidBodyProfile.intValue(" 17 "), 17)
        XCTAssertEqual(VirtusizeKidBodyProfile.intValue("17.6"), 18)
        XCTAssertEqual(VirtusizeKidBodyProfile.intValue(5), 5)
        XCTAssertEqual(VirtusizeKidBodyProfile.intValue(5.0), 5)
        XCTAssertNil(VirtusizeKidBodyProfile.intValue("3'6\""))
        XCTAssertNil(VirtusizeKidBodyProfile.intValue(""))
        XCTAssertNil(VirtusizeKidBodyProfile.intValue(nil))
    }

    func testKidBodyProfile_cache_overridesOnlyReceivedValuesAndDefaultsToGirl() {
        VirtusizeKidBodyProfile.clearCache()
        VirtusizeUserBodyProfile.clearCache()
        XCTAssertNil(VirtusizeKidBodyProfile.cached)

        VirtusizeKidBodyProfile.cacheKidsEvent(age: 5, height: 107)
        XCTAssertFalse(VirtusizeKidBodyProfile.cached?.hasKidPredictInputs == true, "weight is still missing")
        XCTAssertNil(VirtusizeUserBodyProfile.cached)

        VirtusizeKidBodyProfile.cacheKidsEvent(weight: 17)
        XCTAssertEqual(VirtusizeKidBodyProfile.cached?.gender, "girl")
        XCTAssertEqual(VirtusizeKidBodyProfile.cached?.height, 1070)
        XCTAssertEqual(VirtusizeKidBodyProfile.cached?.weight, "17")
        XCTAssertEqual(VirtusizeKidBodyProfile.cached?.age, 5)
        XCTAssertTrue(VirtusizeKidBodyProfile.cached?.hasKidPredictInputs == true)

        VirtusizeKidBodyProfile.cacheKidsEvent(gender: "boy")
        VirtusizeKidBodyProfile.cacheKidsEvent(height: 110)
        XCTAssertEqual(VirtusizeKidBodyProfile.cached?.gender, "boy")
        XCTAssertEqual(VirtusizeKidBodyProfile.cached?.height, 1100)
        XCTAssertEqual(VirtusizeKidBodyProfile.cached?.weight, "17")
        XCTAssertEqual(VirtusizeKidBodyProfile.cached?.age, 5)
        XCTAssertNil(VirtusizeUserBodyProfile.cached)

        VirtusizeKidBodyProfile.clearCache()
        XCTAssertNil(VirtusizeKidBodyProfile.cached)
    }

    func testUserBodyProfile_apiCache_roundTripsWholeObject() {
        VirtusizeUserBodyProfile.clearCache()
        let profile = VirtusizeUserBodyProfile(
            gender: "female",
            age: 32,
            height: 1630,
            weight: "50.00",
            bodyData: ["bust": 755, "waist": 630]
        )
        VirtusizeUserBodyProfile.cache(profile)

        XCTAssertEqual(VirtusizeUserBodyProfile.cached?.gender, "female")
        XCTAssertEqual(VirtusizeUserBodyProfile.cached?.height, 1630)
        XCTAssertEqual(VirtusizeUserBodyProfile.cached?.bodyData?["bust"] ?? nil, 755)

        VirtusizeUserBodyProfile.clearCache()
        XCTAssertNil(VirtusizeUserBodyProfile.cached)
    }

	func testKidBodyDataClearCache_removesTheCachedInputs() {
		VirtusizeKidBodyProfile.cacheKidsEvent(gender: "girl", age: 7, height: 118, weight: 22)
		XCTAssertNotNil(VirtusizeKidBodyProfile.cached)
		VirtusizeKidBodyProfile.clearCache()
		XCTAssertNil(VirtusizeKidBodyProfile.cached)
	}

	func testRepositoryClearKidBodyData_keepsTheUserBodyProfileCache() async {
		VirtusizeKidBodyProfile.cacheKidsEvent(gender: "girl", age: 7, height: 118, weight: 22)
		let userProfile = VirtusizeUserBodyProfile(
			gender: "female",
			age: 32,
			height: 1630,
			weight: "50.00",
			bodyData: ["bust": 755]
		)
		VirtusizeUserBodyProfile.cache(userProfile)
		VirtusizeUserBodyProfile.cacheKidPrediction(userProfile)
		await MainActor.run { VirtusizeRepository.shared.clearKidBodyData() }
		let kidCached = await Task.detached { VirtusizeKidBodyProfile.cached }.value
		let predicted = await Task.detached { VirtusizeUserBodyProfile.cachedKidPrediction }.value
		let userCached = await Task.detached { VirtusizeUserBodyProfile.cached }.value
		XCTAssertNil(kidCached)
		XCTAssertNil(predicted)
		XCTAssertEqual(userCached?.gender, "female")
		VirtusizeUserBodyProfile.clearCache()
	}

	func testShoePayload_matchesWebWidget() throws {
		let product = try recommendationProduct(
			sizes: #"{"name":"26&#46;5","measurements":{"heelHeight":265,"width":106}}"#,
			meta: """
			"brand":"adidas performance","gender":"male",
			"additionalInfo":{
			  "brand":"Adidas Performance","gender":"male","sizes":{"26&#46;5":{"heelHeight":265,"width":106}},
			  "fit":"regular","style":"regular","category":"boots","widthType":"wide","frontShape":"round",
			  "sizingRegion":[{"regionCode":"JP"}],
			  "modelInfo":{"height":165.5,"size":"26.5","footLength":265,"measureDetails":[{"archLength":100}]},
			  "fitAdjust":1,"noVisor":true,"clientSizeOrder":["26&#46;5"],"sizetable":"NOT_FOR_SHOES"
			}
			""",
			productType: 17
		)
		let profile = VirtusizeUserBodyProfile(
			gender: "female",
			age: 38,
			height: 1610,
			weight: "56.00",
			bodyData: ["waist": 715, "footLength": 235, "footWidth": 95],
			footwearData: [
				"type": VirtusizeAnyCodable(nil as String?),
				"shoe_size": VirtusizeAnyCodable("26.5"),
				"toeShape": VirtusizeAnyCodable("greek"),
				"footWidth": VirtusizeAnyCodable("wide"),
				"brand": VirtusizeAnyCodable("adidas"),
				"unrelated": VirtusizeAnyCodable(true)
			],
			braSize: ["band": VirtusizeAnyCodable("32")]
		)
		let request = try XCTUnwrap(APIRequest.getBodyProfileRecommendedShoeSize(
			productTypes: [],
			storeProduct: product,
			userBodyProfile: profile
		))
		let json = try JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any]

		XCTAssertEqual(json?["region"] as? String, "jp")
		XCTAssertEqual(json?["user_gender"] as? String, "female")
		XCTAssertEqual(json?["product_name"] as? String, "")
		XCTAssertNil(json?["user_height"])
		XCTAssertNil(json?["user_weight"])
		XCTAssertNil(json?["user_age"])
		XCTAssertNil(json?["product_type"])
		XCTAssertNil(json?["ext_product_id"])

		let info = json?["additional_info"] as? [String: Any]
		XCTAssertEqual(info?["brand"] as? String, "adidas performance")
		XCTAssertEqual(info?["category"] as? String, "boots")
		XCTAssertEqual(info?["width_type"] as? String, "wide")
		XCTAssertEqual(info?["front_shape"] as? String, "round")
		XCTAssertNil(info?["modelInfo"])
		let model = info?["model_info"] as? [String: Any]
		XCTAssertEqual(model?["height"] as? Double, 165.5)
		XCTAssertEqual(model?["foot_length"] as? Int, 265)
		XCTAssertEqual(model?["measure_details"] as? [[String: Int]], [["arch_length": 100]])
		XCTAssertEqual(info?["sizing_region"] as? [[String: String]], [["region_code": "JP"]])
		XCTAssertTrue(info?["item_measurements"] is NSNull)
		XCTAssertNil(info?["fit_adjust"])
		XCTAssertNil(info?["no_visor"])
		XCTAssertNil(info?["client_size_order"])
		XCTAssertNil(info?["sizetable"])
		let metadataSizes = info?["sizes"] as? [String: [String: Int]]
		let catalogSizes = json?["item_sizes_orig"] as? [String: [String: Int]]
		XCTAssertEqual(metadataSizes, ["26.5": ["heel_height": 265, "width": 106]])
		XCTAssertEqual(catalogSizes, metadataSizes)

		let body = json?["body_data"] as? [String: Any]
		XCTAssertEqual(body?.count, 27)
		XCTAssertNil(body?["foot_length"])
		XCTAssertNil(body?["foot_width"])
		let waist = body?["waist"] as? [String: Any]
		XCTAssertEqual(waist?["value"] as? Int, 720)
		let braBand = body?["bra_band"] as? [String: Any]
		XCTAssertEqual(braBand?["value"] as? String, "32")

		let footwear = json?["footwear_data"] as? [String: Any]
		XCTAssertEqual(footwear?.count, 5)
		XCTAssertEqual(footwear?["brand"] as? String, "adidas")
		XCTAssertEqual(footwear?["size"] as? String, "26.5")
		XCTAssertEqual(footwear?["type"] as? String, "sneakers")
		XCTAssertEqual(footwear?["foot_width"] as? String, "wide")
		XCTAssertEqual(footwear?["toe_shape"] as? String, "greek")
	}

	func testShoeUsesStoredStyleAndDoesNotFallbackToCatalogMetadata() throws {
		let product = try recommendationProduct(meta: """
		"brand":"Catalog","gender":"female",
		"additionalInfo":{"width_type":null,"category":"boots","front_shape":"","sizingRegion":false}
		""")
		let profile = VirtusizeUserBodyProfile(
			gender: "", age: nil, height: nil, weight: nil, bodyData: nil,
			footwearData: ["shoeStyle": VirtusizeAnyCodable("sandals"), "type": VirtusizeAnyCodable("loafers")]
		)
		let params = VirtusizeGetSizeParamsShoe(productTypes: [], storeProduct: product, userBodyProfile: profile)
		let json = try jsonObject(JSONEncoder().encode(params))
		let info = try XCTUnwrap(json["additionalInfo"] as? [String: Any])
		XCTAssertEqual(info["brand"] as? String, "")
		XCTAssertTrue(info["gender"] is NSNull)
		XCTAssertEqual(info["fit"] as? String, "regular")
		XCTAssertEqual(info["style"] as? String, "")
		XCTAssertTrue(info["width_type"] is NSNull)
		XCTAssertEqual(info["front_shape"] as? String, "")
		XCTAssertEqual(info["sizing_region"] as? Bool, false)
		XCTAssertEqual(json["footwearData"] as? [String: String], [
			"brand": "", "size": "", "foot_width": "", "toe_shape": "", "type": "sandals"
		])
	}
}
