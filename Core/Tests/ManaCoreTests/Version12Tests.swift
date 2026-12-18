// SPDX-License-Identifier: GPL-2.0-or-later
// 1.2.0: Gift Centre, Encouraging type, iPad Air 3 setup, ASB, updates and detectors, health services, adverts, old saves.
import XCTest
@testable import ManaCore

final class Version12Tests: XCTestCase {
    func newGame() -> Driver {
        let d = Driver()
        d.app.d.started = true
        d.app.d.name = "Charlie"
        var r = RNG(seed: 3)
        d.app.d.team = [Creature(species: "tui", level: 20, rng: &r)]
        d.host.useFallbackText = false
        return d
    }

    func testOldSavesAndSettingsStillLoad() throws {
        // A 1.1.0 save has none of the 1.2.0 fields.
        let json = #"{"name":"Aroha","money":512,"map":"rakiura","flags":["badge1"],"settings":{"speech":"voice"}}"#
        let s = try JSONDecoder().decode(SaveData.self, from: Data(json.utf8))
        XCTAssertEqual(s.name, "Aroha"); XCTAssertEqual(s.money, 512)
        XCTAssertEqual(s.savings, 0); XCTAssertEqual(s.ipadOS, 0); XCTAssertEqual(s.settings.voice, "auto"); XCTAssertEqual(s.settings.speech, "voice")
        let back = try JSONDecoder().decode(SaveData.self, from: try JSONEncoder().encode(s))
        XCTAssertEqual(back.name, "Aroha")
    }

    func testEncouragingTypeAndSpecies() {
        XCTAssertEqual(TypeChart.single(.encouraging, .night), 2)
        XCTAssertEqual(TypeChart.single(.encouraging, .stone), 0.5)
        for k in ExtrasData.giftManaMon { XCTAssertTrue(Dex.get(k).forms[0].types.contains(.encouraging), k) }
        XCTAssertEqual(Dex.get("pipipichick").evo.count, 1)
    }

    func testEncouragingManaMonCheersAFaintedFoeAndMayRecruit() {
        var r = RNG(seed: 5)
        let mine = Creature(species: "pipipi", level: 60, rng: &r)
        var recruited = 0, cheered = 0
        for seed in 1...40 {
            var rr = RNG(seed: UInt64(seed))
            let foe = Creature(species: "weka", level: 3, rng: &rr)
            let b = Battle(trainer: nil, mine: [mine], foes: [foe], rng: RNG(seed: UInt64(seed)))
            fightToTheEnd(b, mine)
            if b.events.contains(where: { $0.text.contains("cheers on the fainted") }) { cheered += 1 }
            if b.recruited { recruited += 1; XCTAssertEqual(b.result, .caught); XCTAssertNotNil(b.caught) }
            mine.healFully()
        }
        XCTAssertGreaterThan(cheered, 20)
        XCTAssertGreaterThan(recruited, 0)
        // A trainer's Joyomon is cheered but never recruited.
        var rr = RNG(seed: 8)
        let b = Battle(trainer: Trainers.all[0], mine: [mine], foes: [Creature(species: "weka", level: 3, rng: &rr)], rng: RNG(seed: 8))
        fightToTheEnd(b, mine)
        XCTAssertFalse(b.recruited)
    }

    func fightToTheEnd(_ b: Battle, _ c: Creature) {
        b.start()
        let i = c.moves.firstIndex { $0.move.cat != .status } ?? 0
        var n = 0
        while b.result == nil && n < 30 { b.act(.move(i)); n += 1 }
    }

    func testGiftCentreIsReachableAndGivesGiftsWithoutLimit() {
        let tc = World.map("trading_centre")
        XCTAssertTrue(tc.warps.contains { $0.to == "gift_hallway" })
        XCTAssertEqual(World.map("gift_hallway").warps.first?.to, "trading_centre")
        let d = newGame()
        let before = d.app.d.money
        for _ in 0..<3 { d.app.giveGift("money") {} }
        XCTAssertEqual(d.app.d.money, before + 15000)
        d.app.giveGift("tonics") {}; d.app.giveGift("tonics") {}
        XCTAssertEqual(d.app.d.count("growth_tonic"), 6)
        d.app.giveGift("ipad") {}; d.app.giveGift("ipad") {}
        XCTAssertEqual(d.app.d.count(Extras.ipadID), 1)
    }

    func testGiftCentreQuantityDialogGivesManyAtOnce() {
        let d = newGame()
        // Choosing a gift opens the number dialog; entering 3 gives three lots at once.
        let before = d.app.d.money
        d.host.textAnswers = ["3"]
        d.app.giftCentre {}
        XCTAssertEqual(d.app.topTitle, "Charlie's Gift Centre")
        d.press(.enter)   // Spending money, first item
        XCTAssertEqual(d.host.numberPrompts.count, 1)
        XCTAssertTrue(d.host.numberPrompts[0].contains("How many gifts?"))
        XCTAssertTrue(d.host.numberPrompts[0].contains("1 to 999"))
        XCTAssertEqual(d.app.d.money, before + 15000)
        XCTAssertEqual(d.app.topTitle, "Charlie's Gift Centre", "back at the menu for more")
        XCTAssertTrue(d.host.spoken.contains { $0.contains("3 presents") })

        // Bulk quantities multiply every part of a gift.
        d.app.giveGift("pods", quantity: 2) {}
        XCTAssertEqual(d.app.d.count("great_pod"), 20)
        XCTAssertEqual(d.app.d.count("ultra_pod"), 10)
        d.app.giveGift("tonics", quantity: 4) {}
        XCTAssertEqual(d.app.d.count("growth_tonic"), 12)
        XCTAssertEqual(d.app.d.count("big_growth_tonic"), 4)

        // Invalid answers are explained and asked again; commas are fine.
        var asked: Int?? = nil
        d.host.textAnswers = ["0", "lots", "1,2"]
        d.app.askGiftQuantity(ExtrasData.gifts[0]) { asked = $0 }
        XCTAssertEqual(asked ?? nil, 12)
        XCTAssertEqual(d.host.numberPrompts.count, 4)
        XCTAssertTrue(d.host.spoken.contains { $0.contains("Please enter a whole number from 1 to 999") })

        // Cancelling gives nothing and returns nil.
        var cancelled: Int?? = nil
        d.host.textAnswers = ["<cancel>"]
        d.app.askGiftQuantity(ExtrasData.gifts[0]) { cancelled = $0 }
        XCTAssertNil(cancelled ?? nil)

        // Several Joyomon at once, with no nickname prompt for each.
        let teamBefore = d.app.d.team.count
        d.app.giveGift("manamon", quantity: 3) {}
        XCTAssertEqual(d.app.topTitle, "Choose a new Joyomon")
        d.press(.enter)
        XCTAssertEqual(d.app.d.team.count, teamBefore + 3)
        XCTAssertTrue(d.host.spoken.contains { $0.contains("3 woven pods") })
    }

    func testGrowthTonicRaisesLevels() {
        let d = newGame()
        d.app.d.add("big_growth_tonic", 1)
        let c = d.app.d.team[0]
        let lvl = c.level
        d.app.growCreature(c, 5) {}
        XCTAssertEqual(c.level, lvl + 5)
    }

    func testIPadSetupAsbAndUpdates() {
        let d = newGame()
        let a = d.app
        a.d.add(Extras.ipadID, 1)
        d.host.textAnswers = ["000000", "Wrong"]   // unused until typed prompts
        a.openIPad()
        XCTAssertFalse(a.d.flags.contains("ipad_setup"))
        // Walk through the setup screens by pressing the first button, answering typed prompts in order.
        d.host.textAnswers = [ExtrasData.wifiPassword, "123456", "123456", "charlie@example.nz", "password1", "123456", "Charlie's iPad"]
        var guardN = 0
        while !a.d.flags.contains("ipad_setup") && guardN < 200 {
            guardN += 1
            if let m = a.stack.last as? MenuScreen {
                if m.title() == "Choose a Wi-Fi Network" { m.i = 0 } else { m.i = 0 }
                d.press(.enter)
            } else { d.press(.enter) }
        }
        XCTAssertTrue(a.d.flags.contains("ipad_setup"), "setup did not finish; top \(a.topTitle)")
        XCTAssertEqual(a.d.ipadPasscode, "123456")
        XCTAssertEqual(a.d.ipadName, "Charlie's iPad")
        XCTAssertTrue(d.host.sounds.contains("ipad_welcome"))
        // ASB: money moves between accounts.
        a.d.money = 1000
        d.host.textAnswers = ["400"]
        a.asbTransfer(toSavings: true)
        XCTAssertEqual(a.d.money, 600); XCTAssertEqual(a.d.savings, 400)
        d.host.textAnswers = ["999"]
        a.asbTransfer(toSavings: false)   // more than the savings: refused
        XCTAssertEqual(a.d.savings, 400)
        d.host.textAnswers = ["100"]
        a.asbTransfer(toSavings: false)
        XCTAssertEqual(a.d.money, 700); XCTAssertEqual(a.d.savings, 300)
        // Updates arrive every couple of days and add the detectors.
        XCTAssertFalse(a.updateAvailable)
        XCTAssertFalse(a.ipadHas("manamon_detector"))
        for _ in ExtrasData.ipadOS.dropFirst() {
            a.d.day += ExtrasData.updateEveryDays
            XCTAssertTrue(a.updateAvailable)
            a.installUpdate()
        }
        XCTAssertEqual(a.d.ipadOS, Extras.latestOS)
        XCTAssertTrue(a.ipadHas("manamon_detector")); XCTAssertTrue(a.ipadHas("item_detector")); XCTAssertTrue(a.ipadHas("detector_pro"))
        XCTAssertFalse(a.updateAvailable)
    }

    func testItemDetectorHiddenItemIsFoundOnceADay() {
        let d = newGame()
        let a = d.app
        a.d.add(Extras.ipadID, 1); a.d.flags.insert("ipad_setup"); a.d.ipadOS = Extras.latestOS
        a.d.map = "whangarei_city"
        guard let spot = a.hiddenSpot(a.currentMap) else { return XCTFail("no hidden spot") }
        a.pos = spot
        let before = a.d.bag.values.reduce(0, +)
        a.checkHiddenItem()
        XCTAssertEqual(a.d.bag.values.reduce(0, +), before + 1)
        a.checkHiddenItem()
        XCTAssertEqual(a.d.bag.values.reduce(0, +), before + 1)
        a.d.day += 1
        XCTAssertNotNil(a.hiddenSpot(a.currentMap))
    }

    func testManaMonDetectorListsWildManaMon() {
        let d = newGame()
        let a = d.app
        a.d.add(Extras.ipadID, 1); a.d.flags.insert("ipad_setup"); a.d.ipadOS = Extras.latestOS
        a.d.map = "whau_valley"
        a.manamonDetector()
        let spoken = d.host.spoken.joined(separator: " ") + " " + a.topTitle
        XCTAssertTrue(spoken.contains("Joyomon Detector") || !d.host.sounds.isEmpty)
        XCTAssertTrue(d.host.sounds.contains("detector_ping"))
    }

    func testCommerceStreetPercyStreetAndShopAdverts() {
        let city = World.map("whangarei_city")
        XCTAssertTrue(city.streetTown!.streets.contains("Commerce Street"))
        XCTAssertTrue(city.warps.contains { $0.to == "whangarei_city_nurses" })
        XCTAssertTrue(city.warps.contains { $0.to == "whau_valley" })
        let wv = World.map("whau_valley")
        XCTAssertTrue(wv.streetTown!.streets.contains("Percy Street"))
        XCTAssertTrue(wv.warps.contains { $0.to == "whau_valley_urology" })
        XCTAssertEqual(World.map("whau_valley_urology").warps.first?.to, "whau_valley")
        let d = newGame()
        d.app.d.map = "whangarei_city_nurses"
        d.app.districtNurse {}
        d.app.sleepClinic {}
        d.app.d.map = "whau_valley_urology"
        d.app.urology {}
        XCTAssertTrue(d.host.sounds.contains("bp_cuff"))
        XCTAssertFalse(d.app.shopAdvert().isEmpty)
        d.app.openShop("dairy")
        XCTAssertTrue(d.host.sounds.contains("advert_jingle"))
    }

    func testNewSoundsAndHapticsExist() {
        for k in ["encourage", "gift_open", "gift_rustle", "ipad_boot", "asb_transfer", "detector_ping", "item_found", "bp_cuff", "sensor_stick", "bladder_scan", "advert_jingle", "update_done"] {
            XCTAssertNotNil(SoundCatalog.byKey[k], k)
        }
        for h in ["encourage", "gift_open", "touch_id", "asb_transfer", "detector_ping", "item_found", "bp_cuff", "bladder_scan"] { XCTAssertFalse(HapticPatterns.named(h).isEmpty, h) }
        XCTAssertEqual(Settings().voice, "auto")
    }

    func testSevenStartersAndTheRival() {
        XCTAssertEqual(STARTERS.count, 7)
        XCTAssertEqual(Set(STARTERS).count, 7)
        XCTAssertEqual(Array(STARTERS.prefix(3)), ["kiwipi", "tuataraegg", "hoihochick"])
        for k in STARTERS {
            let sp = Dex.get(k)
            XCTAssertFalse(sp.evo.isEmpty, "\(k) should grow up")
            XCTAssertNotNil(SoundCatalog.byKey[sp.callKey])
            // The rival never takes the player's own starter, and always has a real, evolving partner.
            for lvl in [5, 16, 34] {
                let r = Trainers.rivalSpecies(playerStarter: k, level: lvl)
                XCTAssertNotEqual(r, k); XCTAssertNotNil(Dex.all.first { $0.key == r }, r)
            }
            XCTAssertEqual(ExtrasData.starters.first { $0.key == k }.map { !$0.blurb.isEmpty }, true)
        }
        // The original three rival lines are unchanged.
        XCTAssertEqual(Trainers.rivalSpecies(playerStarter: "kiwipi", level: 40), "eldertuatara")
        XCTAssertEqual(Trainers.rivalSpecies(playerStarter: "tuataraegg", level: 20), "hoiho")
        XCTAssertEqual(Trainers.rivalSpecies(playerStarter: "hoihochick", level: 5), "kiwipi")
        XCTAssertEqual(Trainers.rivalSpecies(playerStarter: "pipipichick", level: 20), "piwakawaka")
        // The choice scene lists all seven and a new starter can be taken.
        let d = Driver()
        d.app.d.started = true
        d.app.stack = []
        d.app.chooseStarter {}
        let m = d.app.stack.last as! MenuScreen
        XCTAssertEqual(m.items.count, 7)
        XCTAssertTrue(m.items[4].label().contains("Encouraging"))
        m.i = 4
        d.press(.enter)           // choose
        d.press(.enter)           // Yes
        d.settle()
        XCTAssertEqual(d.app.d.starter, "pipipichick")
        XCTAssertEqual(d.app.d.team.first?.species, "pipipichick")
        XCTAssertTrue(d.app.d.flags.contains("got_starter"))
    }
}
