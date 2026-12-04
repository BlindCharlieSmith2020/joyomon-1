// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class EvolutionTests: XCTestCase {
    func testCompleteKeepsNicknameAndChangesType() {
        var r = RNG(seed: 3)
        let c = Creature(species: "ruruowlet", level: 20, rng: &r)
        c.nickname = "Pōtiki"
        let scene = EvolutionScene(creature: c, to: "ruru")
        XCTAssertFalse(scene.opening.isEmpty)
        let beats = scene.complete()
        XCTAssertEqual(c.species, "ruru")
        XCTAssertEqual(c.name, "Pōtiki")
        XCTAssertTrue(beats.first!.text.contains("still called Pōtiki"))
        XCTAssertTrue(beats.contains { $0.sound == "type_change" })
        XCTAssertTrue(beats.contains { $0.sound == "jin_evolve" })
    }
    func testCancelWaitsForNextLevel() {
        var r = RNG(seed: 4)
        let c = Creature(species: "wekachick", level: 15, rng: &r)
        let scene = EvolutionScene(creature: c, to: "weka")
        _ = scene.cancel()
        XCTAssertEqual(c.species, "wekachick")
        XCTAssertTrue(EvolutionScene.candidates([c], leveled: [c], map: "r1", night: false).isEmpty)
        c.level = 16
        XCTAssertEqual(EvolutionScene.candidates([c], leveled: [c], map: "r1", night: false).first?.1, "weka")
    }
    func testBondEvolution() {
        var r = RNG(seed: 5)
        let c = Creature(species: "kakapochick", level: 10, rng: &r)
        XCTAssertNil(c.evolutionReady())
        c.bond = 80
        XCTAssertEqual(c.evolutionReady(), "kakapo")
    }
    func testSeaEvolution() {
        var r = RNG(seed: 6)
        let c = Creature(species: "toroachick", level: 32, rng: &r)
        XCTAssertNil(c.evolutionReady(map: "rotorua"))
        XCTAssertEqual(c.evolutionReady(map: "kaikoura"), "toroa")
    }
    func testBattleTracksLevelUps() {
        var r = RNG(seed: 8)
        let mine = Creature(species: "wekachick", level: 14, rng: &r)
        mine.xp = Creature.xpFor(15) - 1
        let foe = Creature(species: "weka", level: 30, rng: &r)
        foe.hp = 1
        let b = Battle(trainer: nil, mine: [mine], foes: [foe], rng: RNG(seed: 9))
        b.start()
        var guardN = 0
        while b.result == nil && guardN < 30 { b.act(.move(0)); guardN += 1 }
        if b.result == .won { XCTAssertTrue(b.leveledUp.contains { $0 === mine }) }
    }
}

final class ShopTests: XCTestCase {
    func testStockIsRealAndEvoItemsUnlock() {
        for k in ["dairy", "cafe", "clinic"] { for i in Shops.stock(k, badges: 8, town: "rakiura", cleared: true) { XCTAssertNotNil(Items.byId[i], i) } }
        XCTAssertFalse(Shops.stock("clinic", badges: 0).contains("storm_feather"))
        XCTAssertTrue(Shops.stock("clinic", badges: 5).contains("frost_crystal"))
        XCTAssertTrue(Shops.stock("clinic", badges: 8, town: "rakiura", cleared: true).contains("aurora_shard"))
    }
    func testEveryEncounterSpeciesExists() {
        for (_, m) in World.maps { for e in m.encounters + m.waterEnc { XCTAssertNotNil(Dex.byKey[e.species], e.species) } }
    }
}
