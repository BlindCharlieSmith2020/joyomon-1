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

final class RetailShopsTests: XCTestCase {
    func testChemistWarehouseDepartmentsAndPrices() {
        XCTAssertGreaterThanOrEqual(RetailCatalogue.chemist.count, 9)
        XCTAssertGreaterThan(RetailCatalogue.chemist.flatMap { $0.products }.count, 70)
        XCTAssertEqual(RetailCatalogue.product("cw_panadol16")?.cents, 399)
        XCTAssertEqual(Items.get("cw_panadol16").priceText, "$3.99")
        XCTAssertTrue(Shops.stock("chemist", badges: 0).contains("cw_sunscreen_neutrogena"))
    }
    func testNoelLeemingWindowsLaptops() {
        let laptops = RetailCatalogue.noelLeeming.first { $0.name == "Windows laptops" }!.products
        XCTAssertGreaterThanOrEqual(laptops.count, 10)
        XCTAssertTrue(laptops.allSatisfy { $0.name.contains("Windows 11") })
        XCTAssertEqual(RetailCatalogue.product("nl_dell15")?.cents, 89900)
    }
    func testExactCentsAndFictionalNumbers() throws {
        var d = SaveData(); d.money = 10; d.moneyCents = 50
        XCTAssertTrue(d.spendCents(661)); XCTAssertEqual(d.moneyText, "$3.89")
        d.characterMobile = OneNZ.characterMobile; d.motherMobile = OneNZ.motherMobile
        let back = try JSONDecoder().decode(SaveData.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.characterMobile, "021 555 0147")
        XCTAssertEqual(back.motherMobile, "027 555 0192")
        XCTAssertEqual(Items.get("pie").priceCents, 661)
        XCTAssertEqual(Items.get("flat_white").priceText, "$6.50")
    }
}
