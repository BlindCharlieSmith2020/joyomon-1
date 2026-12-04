// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class DexTests: XCTestCase {
    func testKeysUnique() {
        XCTAssertEqual(Set(Dex.all.map { $0.key }).count, Dex.all.count)
        XCTAssertEqual(Set(Dex.all.map { $0.name }).count, Dex.all.count)
    }
    func testLearnsetsUseRealMoves() {
        for sp in Dex.all { for (_, m) in sp.learn { XCTAssertNotNil(Moves.byId[m], "\(sp.key) learns unknown move \(m)") } }
    }
    func testEvolutionTargetsExistAndItemsExist() {
        for sp in Dex.all {
            for e in sp.evo {
                XCTAssertNotNil(Dex.byKey[Dex.evoTarget(e)], "\(sp.key) evolves into unknown \(Dex.evoTarget(e))")
                if case .item(let i, _) = e { XCTAssertNotNil(Items.byId[i], "missing item \(i)") }
                if case .location(_, let p, _) = e { XCTAssertNotNil(EvoPlaces.places[p]) }
            }
        }
    }
    /// Every species is part of an evolution line: it evolves, something evolves into it, or (legendaries) it has an ascended form.
    func testEverySpeciesHasALine() {
        let targets = Set(Dex.all.flatMap { sp in sp.evo.map(Dex.evoTarget).filter { $0 != sp.key } })
        for sp in Dex.all {
            let evolves = sp.evo.contains { Dex.evoTarget($0) != sp.key }
            if sp.legendary { XCTAssertTrue(sp.forms.count >= 2, "\(sp.key) needs an ascended form"); continue }
            XCTAssertTrue(evolves || targets.contains(sp.key), "\(sp.key) has no evolution line")
        }
    }
    func testVariedEvolutionMethods() {
        var kinds = Set<String>()
        for sp in Dex.all { for e in sp.evo {
            switch e { case .level: kinds.insert("level"); case .bond: kinds.insert("bond"); case .item: kinds.insert("item")
            case .night: kinds.insert("night"); case .day: kinds.insert("day"); case .location: kinds.insert("location") }
        } }
        XCTAssertEqual(kinds, ["level", "bond", "item", "night", "day", "location"])
    }
    func testOrderedPutsYoungFirst() {
        XCTAssertEqual(Dex.ordered.count, Dex.all.count)
        XCTAssertLessThan(Dex.number("ruruowlet"), Dex.number("ruru"))
    }
    func testTimeAndPlaceEvolution() {
        let c = Creature(species: "ruruowlet", level: 20, rng: &TestRNG.r)
        XCTAssertNil(c.evolutionReady(map: "r1", night: false))
        XCTAssertEqual(c.evolutionReady(map: "r1", night: true), "ruru")
        let f = Creature(species: "karereaeyas", level: 26, rng: &TestRNG.r)
        XCTAssertNil(f.evolutionReady(map: "auckland"))
        XCTAssertEqual(f.evolutionReady(map: "tongariro"), "karearea")
        let w = Creature(species: "whioduckling", level: 5, rng: &TestRNG.r)
        XCTAssertEqual(w.itemEvolution("storm_feather"), "whio")
        XCTAssertNil(w.itemEvolution("frost_crystal"))
    }
}
enum TestRNG { static var r = RNG(seed: 7) }
