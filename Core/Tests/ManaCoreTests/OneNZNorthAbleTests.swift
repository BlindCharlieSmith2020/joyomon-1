// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class OneNZNorthAbleTests: XCTestCase {
    func testIPhonePricingAndPlans() {
        XCTAssertEqual(OneNZ.storage.first?.price, 2549)
        XCTAssertEqual(OneNZ.monthlyPhone(price: 2549, saving: 500, term: 24), 81)
        XCTAssertEqual(Items.get(OneNZ.phoneID).name, "iPhone 18 Pro")
    }

    func testEveryShopHasRealisticStock() {
        for kind in ["dairy", "cafe", "trading", "clinic"] {
            let stock = Shops.stock(kind, badges: 8, town: "whangarei", cleared: true)
            XCTAssertGreaterThan(stock.count, 10, kind)
            for id in stock { XCTAssertNotNil(Items.byId[id], id) }
        }
        XCTAssertTrue(Shops.stock("dairy", badges: 0).contains("bread_loaf"))
        XCTAssertTrue(Shops.stock("trading", badges: 0).contains("usb_cable"))
    }

    func testSaveRoundTripNewFields() throws {
        var d = SaveData()
        d.appleIDEmail = "charlie@example.nz"
        d.iphoneColour = "Burgundy"; d.iphoneBalance = 1950; d.outfitColour = "teal"
        let data = try JSONEncoder().encode(d)
        let back = try JSONDecoder().decode(SaveData.self, from: data)
        XCTAssertEqual(back.appleIDEmail, "charlie@example.nz")
        XCTAssertEqual(back.iphoneBalance, 1950)
        XCTAssertEqual(back.outfitColour, "teal")
    }

    func testRealisticSoundRows() {
        let keys = Set(SoundData.rows.map { $0[0] })
        for k in ["door_close", "shop_till", "shop_bag", "amb_shop", "step_grass_3", "step_concrete_4"] {
            XCTAssertTrue(keys.contains(k), k)
        }
    }
}
