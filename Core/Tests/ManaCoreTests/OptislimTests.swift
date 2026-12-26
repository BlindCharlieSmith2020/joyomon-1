// SPDX-License-Identifier: GPL-2.0-or-later
// Optislim: Chemist Warehouse stock, kitchen replacement, teleporter maker
// choice, Michael's random disgusting shakes vs everyone else's lovely
// ones, and pause-like navigation silence.
import XCTest
@testable import ManaCore

final class OptislimTests: XCTestCase {
    private func makeApp(team: Bool = true) -> (GameApp, MockHost) {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-optislim-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.instant = true
        app.d.started = true
        app.d.name = "Charlie"
        app.d.map = "whangarei_home"
        app.d.x = 2; app.d.y = 2; app.d.facing = .south
        app.d.money = 100; app.d.moneyCents = 0
        if team {
            var r = RNG(seed: 7)
            let c = Creature(species: "tui", level: 20, rng: &r)
            c.nickname = "Pīwakawaka"
            c.hunger = 20; c.thirst = 20; c.happy = 50; c.bond = 30
            app.d.team = [c]
        }
        app.d.needs.hunger = 20; app.d.needs.thirst = 20; app.d.needs.mood = 50
        app.enterWorld()
        return (app, host)
    }

    func testChemistWarehouseOptislimPurchaseAddsServings() throws {
        let (app, host) = makeApp()
        let category = try XCTUnwrap(RetailCatalogue.chemist.first { $0.name == "Optislim" })
        XCTAssertGreaterThanOrEqual(category.products.count, 8)
        XCTAssertEqual(RetailCatalogue.product("cw_optislim_chocolate_7")?.servings, 7)
        XCTAssertEqual(RetailCatalogue.product("cw_optislim_chocolate_7")?.flavour, "chocolate")
        XCTAssertEqual(RetailCatalogue.product("cw_optislim_chocolate_7")?.cents, 2499)

        app.openChemistWarehouse()
        let chemist = try XCTUnwrap(app.stack.last as? MenuScreen)
        XCTAssertTrue(chemist.items.contains { $0.label().contains("Optislim teleporter") })
        XCTAssertTrue(chemist.items.contains { $0.label().contains("Optislim,") })

        app.openRetailCategory(title: "Chemist Warehouse", cat: category)
        let menu = try XCTUnwrap(app.stack.last as? MenuScreen)
        let box = try XCTUnwrap(menu.items.first { $0.label().contains("box of 7") && $0.label().contains("chocolate") })
        box.action?()
        XCTAssertEqual(app.d.count("optislim_chocolate_serving"), 7)
        XCTAssertEqual(app.optislimServings, 7)
        XCTAssertTrue(host.spoken.contains { $0.contains("Added 7 chocolate Optislim servings") })
        XCTAssertFalse(app.navigationAudioActive)
        XCTAssertEqual(host.loopHistory.last?.count, 0)
        XCTAssertEqual(host.sonarHistory.last?.count, 0)
    }

    func testKitchenOptislimReplacesGenericFoodAndConsumesStock() throws {
        let (app, host) = makeApp()
        app.d.add("optislim_vanilla_serving", 2)
        app.kitchenMenu()
        let menu = try XCTUnwrap(app.stack.last as? MenuScreen)
        let labels = menu.items.map { $0.label() }.joined(separator: " | ")
        XCTAssertTrue(labels.contains("Make Optislim for yourself"))
        XCTAssertTrue(labels.contains("Optislim teleporter"))
        XCTAssertTrue(labels.contains("glass of water"))
        XCTAssertTrue(labels.contains("cup of tea"))
        XCTAssertFalse(labels.contains("Weet-Bix"))
        XCTAssertFalse(labels.contains("Toast"))
        XCTAssertFalse(labels.contains("banana"))
        XCTAssertFalse(app.navigationAudioActive)

        let both = try XCTUnwrap(menu.items.first { $0.label().contains("for you and") })
        both.action?()
        XCTAssertEqual(app.optislimServings, 0)
        XCTAssertEqual(app.d.needs.hunger, 65, accuracy: 0.001)
        XCTAssertEqual(app.d.needs.mood, 62, accuracy: 0.001)
        XCTAssertEqual(app.d.team[0].hunger, 65, accuracy: 0.001)
        XCTAssertEqual(app.d.team[0].happy, 62, accuracy: 0.001)
        XCTAssertTrue(host.spoken.contains { $0.contains("pack says vanilla") && $0.contains("nicer than a McDonald's shake") })
    }

    func testMichaelRandomMismatchSeedableAndIndependent() {
        let michael = Optislim.maker("michael")!
        var rng1 = RNG(seed: 12345)
        var rng2 = RNG(seed: 12345)
        let a = Optislim.roll(maker: michael, packFlavour: "chocolate", rng: &rng1)
        let b = Optislim.roll(maker: michael, packFlavour: "chocolate", rng: &rng2)
        XCTAssertEqual(a, b, "same seed, same disgusting shake")
        XCTAssertTrue(a.disgusting)
        XCTAssertEqual(a.packFlavour, "chocolate")
        XCTAssertFalse(a.actualFlavour.lowercased().contains("chocolate"))
        XCTAssertTrue(Optislim.michaelTextures.contains(a.texture))
        XCTAssertGreaterThanOrEqual(Optislim.michaelTextures.count, 20)
        XCTAssertGreaterThanOrEqual(Optislim.michaelFlavours.count, 20)

        // Charlie's and his Joyomon's servings roll independently.
        var rng = RNG(seed: 999)
        let rolls = (0..<20).map { _ in Optislim.roll(maker: michael, packFlavour: "vanilla", rng: &rng) }
        XCTAssertGreaterThan(Set(rolls.map { $0.texture }).count, 5)
        XCTAssertGreaterThan(Set(rolls.map { $0.actualFlavour }).count, 5)
        XCTAssertTrue(rolls.allSatisfy { !$0.actualFlavour.lowercased().contains("vanilla") })
    }

    func testTeleporterMichaelDisgustingVsOthersNice() throws {
        // Michael: disgusting, random mismatch, lower mood/happy, still fills.
        let (app, host) = makeApp()
        app.rng = RNG(seed: 4242)
        app.d.add("optislim_chocolate_serving", 2)
        app.openOptislimTeleporter(source: "kitchen")
        XCTAssertFalse(app.navigationAudioActive)
        XCTAssertEqual(host.loopHistory.last?.count, 0)
        XCTAssertEqual(host.sonarHistory.last?.count, 0)
        let menu = try XCTUnwrap(app.stack.last as? MenuScreen)
        XCTAssertTrue(menu.items.contains { $0.label().contains("Michael makes them, disgusting") })
        XCTAssertTrue(menu.items.contains { $0.label().contains("Cancel") })
        let michael = try XCTUnwrap(menu.items.first { $0.label().hasPrefix("Michael makes") })
        michael.action?()
        XCTAssertEqual(app.optislimServings, 0)
        XCTAssertEqual(app.d.needs.hunger, 65, accuracy: 0.001)
        XCTAssertEqual(app.d.needs.mood, 46, accuracy: 0.001)
        XCTAssertEqual(app.d.team[0].hunger, 65, accuracy: 0.001)
        XCTAssertEqual(app.d.team[0].happy, 45, accuracy: 0.001)
        XCTAssertTrue(host.spoken.contains { $0.contains("pack says chocolate, but it tastes like") })
        XCTAssertTrue(host.spokenAs.contains { $0.group == "michael" && $0.text.contains("Michael:") })
        XCTAssertTrue(host.sounds.contains("optislim_grimace") || host.haptics.contains("optislim_grimace"))

        // Everyone else: smooth, matches pack, nicer than McDonald's, happier.
        let (app2, host2) = makeApp()
        app2.rng = RNG(seed: 4242)
        app2.d.add("optislim_strawberry_serving", 2)
        app2.openOptislimTeleporter(source: "chemist")
        let menu2 = try XCTUnwrap(app2.stack.last as? MenuScreen)
        let mere = try XCTUnwrap(menu2.items.first { $0.label().hasPrefix("Mum Mere makes") })
        mere.action?()
        XCTAssertEqual(app2.optislimServings, 0)
        XCTAssertEqual(app2.d.needs.mood, 62, accuracy: 0.001)
        XCTAssertEqual(app2.d.team[0].happy, 62, accuracy: 0.001)
        XCTAssertTrue(host2.spoken.contains {
            $0.contains("pack says strawberry, and it tastes exactly like strawberry")
                && $0.contains("nicer than a McDonald's shake")
        })
        XCTAssertTrue(host2.spokenAs.contains { $0.group == "mum" })
    }

    func testNoStockMessageAndSoundSlots() throws {
        let (app, host) = makeApp()
        app.openOptislimTeleporter(source: "kitchen")
        XCTAssertTrue(host.spoken.contains {
            $0.contains("No Optislim to make that with") && $0.contains("Chemist Warehouse")
        })
        let menu = try XCTUnwrap(app.stack.last as? MenuScreen)
        menu.items[0].action?()
        XCTAssertEqual(app.optislimServings, 0)
        XCTAssertEqual(app.d.needs.hunger, 20, accuracy: 0.001)

        for row in Optislim.catalogueRows {
            XCTAssertNotNil(SoundCatalog.byKey[row.key], row.key)
        }
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Michael", playerName: "Charlie"), "michael")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Aunty Treena", playerName: "Charlie"), "treena")
    }

    func testOldSaveWithoutOptislimDecodesAndStockPersists() throws {
        let old = #"{"started":true,"name":"Charlie","bag":{"nest_pod":2}}"#
        let decoded = try JSONDecoder().decode(SaveData.self, from: Data(old.utf8))
        XCTAssertEqual(decoded.count("optislim_chocolate_serving"), 0)

        var d = SaveData()
        d.add("optislim_caramel_serving", 3)
        let back = try JSONDecoder().decode(SaveData.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.count("optislim_caramel_serving"), 3)
    }
}
