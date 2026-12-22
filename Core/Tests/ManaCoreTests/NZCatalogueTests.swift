// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class NZCatalogueTests: XCTestCase {
    func testCountsTypesHabitats() {
        XCTAssertEqual(NZCatalogue.count, 54_000)
        XCTAssertEqual(NZCatalogue.familyCount, 18_000)
        XCTAssertEqual(NZCatalogue.count, NZCatalogue.familyCount * 3)
        XCTAssertEqual(NZCatalogue.types.count, 20)
        XCTAssertEqual(Set(NZCatalogue.types).count, 20)
        XCTAssertEqual(NZCatalogue.habitats.count, 14)
        XCTAssertEqual(Set(NZCatalogue.habitats).count, 14)
        XCTAssertTrue(NZCatalogue.sourceNote.contains("54,000"))
        XCTAssertTrue(NZCatalogue.sourceNote.contains("Department of Conservation"))
    }

    func testBounds() {
        XCTAssertNil(NZCatalogue.species(at: -1))
        XCTAssertNil(NZCatalogue.species(at: NZCatalogue.count))
        XCTAssertNil(NZCatalogue.species(at: Int.max))
        XCTAssertNotNil(NZCatalogue.species(at: 0))
        XCTAssertNotNil(NZCatalogue.species(at: NZCatalogue.count - 1))
    }

    /// Parity anchors: same values the Windows nz_creatures.py produces.
    func testWindowsParityAnchors() {
        let first = NZCatalogue.species(at: 0)!
        XCTAssertEqual(first.name, "Lesser Misty Kiwi Song")
        XCTAssertEqual(first.types, ["Night"])
        XCTAssertEqual(first.habitat, "podocarp forest")
        XCTAssertEqual(first.rarity, "uncommon")
        XCTAssertEqual(first.baseStats, [52, 90, 42, 48, 45, 51])
        XCTAssertEqual(first.evolvesTo, 1)
        XCTAssertEqual(first.evolutionLevel, 15)
        XCTAssertEqual(first.origin, "kiwi")
        XCTAssertEqual(NZCatalogue.species(at: 1)?.name, "Misty Kiwi Song")
        XCTAssertEqual(NZCatalogue.species(at: 1)?.types, ["Night", "Earth"])
        XCTAssertEqual(NZCatalogue.species(at: 2)?.name, "Greater Misty Kiwi Song")
        let last = NZCatalogue.species(at: 53_999)!
        XCTAssertEqual(last.name, "Greater Singing Paua Shade")
        XCTAssertEqual(last.types, ["Crystal", "Coastal"])
        XCTAssertEqual(last.rarity, "rare")
        XCTAssertEqual(last.baseStats, [132, 86, 118, 86, 135, 32])
        XCTAssertNil(last.evolvesTo)
    }

    func testAllNamesUniqueAndWellFormed() {
        var names = Set<String>()
        names.reserveCapacity(NZCatalogue.count)
        for id in 0..<NZCatalogue.count {
            let sp = NZCatalogue.species(at: id)!
            XCTAssertEqual(sp.id, id)
            XCTAssertEqual(sp.family, id / 3)
            XCTAssertEqual(sp.stage, id % 3)
            XCTAssertTrue(names.insert(sp.name).inserted, "duplicate name \(sp.name)")
            XCTAssertTrue(NZCatalogue.habitats.contains(sp.habitat), sp.habitat)
            XCTAssertTrue(NZCatalogue.rarities.contains(sp.rarity), sp.rarity)
            XCTAssertTrue(sp.types.allSatisfy { NZCatalogue.types.contains($0) }, "\(sp.types)")
            XCTAssertEqual(sp.types.count, sp.stage == 0 ? 1 : 2)
            XCTAssertEqual(sp.baseStats.count, 6)
            XCTAssertTrue(sp.baseStats.allSatisfy { $0 >= 20 })
            XCTAssertTrue((3...190).contains(sp.catchRate), "\(sp.catchRate)")
            XCTAssertTrue((62...296).contains(sp.xp), "\(sp.xp)")
            XCTAssertFalse(sp.description.isEmpty)
        }
        XCTAssertEqual(names.count, 54_000)
    }

    func testDeterministic() {
        XCTAssertEqual(NZCatalogue.species(at: 12_345), NZCatalogue.species(at: 12_345))
        XCTAssertEqual(NZCatalogue.random(seed: 42), NZCatalogue.random(seed: 42))
        XCTAssertNotEqual(NZCatalogue.random(seed: 42), NZCatalogue.random(seed: 43))
    }

    func testStageEvolutionChains() {
        for family in [0, 1, 78, 9_999, 17_999] {
            let young = NZCatalogue.species(at: family * 3)!
            let adult = NZCatalogue.species(at: family * 3 + 1)!
            let elder = NZCatalogue.species(at: family * 3 + 2)!
            XCTAssertEqual([young.stage, adult.stage, elder.stage], [0, 1, 2])
            XCTAssertEqual(young.evolvesTo, adult.id)
            XCTAssertEqual(adult.evolvesTo, elder.id)
            XCTAssertNil(elder.evolvesTo)
            XCTAssertNil(elder.evolutionLevel)
            XCTAssertTrue((13...19).contains(young.evolutionLevel!))
            XCTAssertTrue((31...37).contains(adult.evolutionLevel!))
            // Same family: shared rarity/habitat/origin, growing stat totals.
            XCTAssertEqual(young.rarity, elder.rarity)
            XCTAssertEqual(young.habitat, elder.habitat)
            XCTAssertEqual(young.origin, elder.origin)
            XCTAssertLessThan(young.baseStatTotal, adult.baseStatTotal)
            XCTAssertLessThan(adult.baseStatTotal, elder.baseStatTotal)
            XCTAssertTrue(young.name.hasPrefix("Lesser "))
            XCTAssertTrue(elder.name.hasPrefix("Greater "))
        }
    }

    func testSearchKiwiAndMacrons() {
        let kiwi = NZCatalogue.search(query: "kiwi", limit: 5)
        XCTAssertEqual(kiwi.map(\.name), [
            "Lesser Misty Kiwi Song", "Misty Kiwi Song", "Greater Misty Kiwi Song",
            "Lesser Golden Kiwi Song", "Golden Kiwi Song",
        ])
        // Macron-insensitive both ways: "tui" and "tūī" find the same families.
        let plain = NZCatalogue.search(query: "tui", limit: 6)
        let macron = NZCatalogue.search(query: "tūī", limit: 6)
        XCTAssertEqual(plain, macron)
        XCTAssertEqual(plain.first?.name, "Lesser Misty Tui Song")
        XCTAssertEqual(plain.first?.origin, "tūī")
        XCTAssertEqual(NZCatalogue.search(query: "KĀKĀPŌ", limit: 3).first?.origin, "kākāpō")
        XCTAssertEqual(NZCatalogue.search(query: "kakapo", limit: 3).first?.origin, "kākāpō")
        // Habitat, type, rarity and stage-prefix searches.
        XCTAssertTrue(NZCatalogue.search(query: "cave", limit: 10).allSatisfy { $0.habitat == "cave" })
        XCTAssertTrue(NZCatalogue.search(query: "mythic", limit: 10).allSatisfy { $0.rarity == "mythic" })
        XCTAssertTrue(NZCatalogue.search(query: "greater", limit: 10).allSatisfy { $0.stage == 2 })
    }

    func testSearchNumericLimitAndEmpty() {
        XCTAssertEqual(NZCatalogue.search(query: "0").map(\.id), [0])
        XCTAssertEqual(NZCatalogue.search(query: "53999").map(\.id), [53_999])
        XCTAssertTrue(NZCatalogue.search(query: "54000").isEmpty)
        XCTAssertEqual(NZCatalogue.search(query: "", limit: 4).map(\.id), [0, 1, 2, 3])
        XCTAssertEqual(NZCatalogue.search(query: "kiwi", limit: 2).count, 2)
        XCTAssertTrue(NZCatalogue.search(query: "kiwi", limit: 0).isEmpty)
        XCTAssertTrue(NZCatalogue.search(query: "zzzznotacreature").isEmpty)
    }

    func testRandomHabitat() {
        let cave = NZCatalogue.random(seed: 7, habitat: "cave")
        XCTAssertEqual(cave?.habitat, "cave")
        XCTAssertEqual(cave, NZCatalogue.random(seed: 7, habitat: "Cave"))
        XCTAssertNil(NZCatalogue.random(seed: 7, habitat: "the moon"))
        let sample = NZCatalogue.speciesForHabitat("ocean", seed: 99, count: 25)
        XCTAssertEqual(sample.count, 25)
        XCTAssertEqual(Set(sample.map(\.id)).count, 25, "no duplicates")
        XCTAssertTrue(sample.allSatisfy { $0.habitat == "ocean" })
        XCTAssertEqual(sample, NZCatalogue.speciesForHabitat("ocean", seed: 99, count: 25))
        XCTAssertTrue(NZCatalogue.speciesForHabitat("the moon", seed: 1, count: 5).isEmpty)
        XCTAssertTrue(NZCatalogue.speciesForHabitat("ocean", seed: 1, count: 0).isEmpty)
    }

    func testConversionToSpecies() {
        let nz = NZCatalogue.species(at: 0)!
        let sp = nz.toSpecies()
        XCTAssertEqual(sp.key, "nz0")
        XCTAssertEqual(nz.key, "nz0")
        XCTAssertEqual(sp.name, nz.name)
        XCTAssertEqual(sp.english, "kiwi")
        XCTAssertEqual(sp.base, nz.baseStats)
        XCTAssertEqual(sp.catchRate, nz.catchRate)
        XCTAssertEqual(sp.xp, nz.xp)
        XCTAssertEqual(sp.types, [.night])  // young: Night only
        XCTAssertEqual(sp.evo, [.level(15, "nz1")])
        XCTAssertFalse(sp.legendary)
        // Elder has no evolution; dual NZ types map and de-duplicate.
        let elder = NZCatalogue.species(at: 2)!.toSpecies()
        XCTAssertEqual(elder.key, "nz2")
        XCTAssertTrue(elder.evo.isEmpty)
        XCTAssertEqual(elder.types, [.night, .earth])
        // Conversion must not disturb the Dex.
        XCTAssertNil(Dex.byKey["nz0"])
    }

    func testConversionMovesAreRealAcrossCatalogue() {
        // Every NZ type maps to a PType, and every ladder move exists.
        for type in NZCatalogue.types {
            XCTAssertNotNil(NZSpecies.pTypeByNZType[type], "unmapped NZ type \(type)")
        }
        for (pType, ladder) in NZSpecies.moveLadder {
            XCTAssertEqual(ladder.count, 4, "\(pType)")
            for move in ladder {
                XCTAssertNotNil(Moves.byId[move], "\(pType) ladder uses unknown move \(move)")
                XCTAssertEqual(Moves.byId[move]?.type, pType, "\(move) is not \(pType)")
            }
        }
        XCTAssertEqual(Set(NZSpecies.moveLadder.keys), Set(PType.allCases))
        // Sampled conversions across the whole catalogue: real moves only,
        // sane types, nz keys, evolution targets in nz-key form.
        for id in stride(from: 0, to: NZCatalogue.count, by: 97) {
            let nz = NZCatalogue.species(at: id)!
            let sp = nz.toSpecies()
            XCTAssertEqual(sp.key, "nz\(id)")
            XCTAssertEqual(sp.base.count, 6)
            XCTAssertFalse(sp.types.isEmpty)
            XCTAssertEqual(Set(sp.types).count, sp.types.count, "duplicate types for \(sp.key)")
            XCTAssertFalse(sp.learn.isEmpty)
            for (_, move) in sp.learn {
                XCTAssertNotNil(Moves.byId[move], "\(sp.key) learns unknown move \(move)")
            }
            if let evolvesTo = nz.evolvesTo {
                XCTAssertEqual(sp.evo, [.level(nz.evolutionLevel!, "nz\(evolvesTo)")])
            } else {
                XCTAssertTrue(sp.evo.isEmpty)
            }
        }
    }
}
