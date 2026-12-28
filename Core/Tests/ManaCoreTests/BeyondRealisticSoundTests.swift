// SPDX-License-Identifier: GPL-2.0-or-later
// Beyond-realistic walking layer (1.4.18): new surface slots, place-true
// puddle/leaves/ice squares, cane audibility and sparse environment cues.
import XCTest
@testable import ManaCore

final class BeyondRealisticSoundTests: XCTestCase {
    func testCatalogueSlots() {
        XCTAssertEqual(BeyondRealisticSounds.keys.count, 48)
        XCTAssertEqual(Set(BeyondRealisticSounds.keys).count, 48)
        for key in BeyondRealisticSounds.keys {
            XCTAssertTrue(SoundCatalog.keys.contains(key), key)
            XCTAssertNotNil(SoundCatalog.byKey[key], key)
        }
        for surface in ["footpath", "kerb", "asphalt", "puddle", "leaves", "ice"] {
            for i in 0..<5 { XCTAssertTrue(SoundCatalog.keys.contains("step_\(surface)_\(i)")) }
            XCTAssertTrue(HapticPatterns.surfaces.contains(surface), surface)
            XCTAssertFalse(HapticPatterns.footstep(surface, foot: 0, n: 1).isEmpty)
        }
        XCTAssertEqual(SoundCatalog.folder(for: "step_puddle_0"), "footsteps")
        XCTAssertEqual(SoundCatalog.folder(for: "env_bird_chirp"), "ambience")
        let list = SoundCatalog.soundListText(version: APP_VERSION, build: APP_BUILD)
        XCTAssertTrue(list.contains("step_kerb_0"))
        XCTAssertTrue(list.contains("env_cicadas"))
    }

    func testRoadIsAsphaltAndFootpathKerbKeepOwnStrides() {
        let map = GameMap(id: "t", name: "T", rows: ["rpk"], ground: "grass",
                          indoor: false, music: "mus_title", ambience: "amb_town", town: nil, region: "test")
        XCTAssertEqual(map.surface("r"), "asphalt")
        XCTAssertEqual(map.surface("p"), "footpath")
        XCTAssertEqual(map.surface("k"), "kerb")
    }

    func testPlaceSquaresAreDeterministicAndIndoorUnchanged() {
        var puddles = 0, leaves = 0, ice = 0
        for x in 0..<40 {
            for y in 0..<40 {
                let a = BeyondRealisticSounds.effectiveSurface("footpath", x: x, y: y, indoor: false, warmth: 0.5, nearTree: false)
                let b = BeyondRealisticSounds.effectiveSurface("footpath", x: x, y: y, indoor: false, warmth: 0.5, nearTree: false)
                XCTAssertEqual(a, b)
                if a == "puddle" { puddles += 1 }
                if BeyondRealisticSounds.effectiveSurface("grass", x: x, y: y, indoor: false, warmth: 0.5, nearTree: true) == "leaves" { leaves += 1 }
                if BeyondRealisticSounds.effectiveSurface("snow", x: x, y: y, indoor: false, warmth: 0.1, nearTree: false) == "ice" { ice += 1 }
                XCTAssertEqual(BeyondRealisticSounds.effectiveSurface("footpath", x: x, y: y, indoor: true, warmth: 0.5, nearTree: false), "footpath")
                XCTAssertEqual(BeyondRealisticSounds.effectiveSurface("snow", x: x, y: y, indoor: false, warmth: 0.6, nearTree: false), "snow")
            }
        }
        XCTAssertGreaterThan(puddles, 50)
        XCTAssertLessThan(puddles, 400)
        XCTAssertGreaterThan(leaves, 400)
        XCTAssertGreaterThan(ice, 100)
    }

    func testCaneOnlyOnHardGround() {
        XCTAssertTrue(BeyondRealisticSounds.caneAudible(on: "footpath"))
        XCTAssertTrue(BeyondRealisticSounds.caneAudible(on: "kerb"))
        XCTAssertTrue(BeyondRealisticSounds.caneAudible(on: "tile"))
        XCTAssertFalse(BeyondRealisticSounds.caneAudible(on: "grass"))
        XCTAssertFalse(BeyondRealisticSounds.caneAudible(on: "carpet"))
        XCTAssertFalse(BeyondRealisticSounds.caneAudible(on: "puddle"))
    }

    func testEnvironmentCuesSparseAndPlaceTrue() {
        var cues = 0
        for step in 1...190 {
            if BeyondRealisticSounds.environmentCue(step: step, ambience: "amb_town", indoor: false, night: false, warmth: 0.5) != nil { cues += 1 }
        }
        XCTAssertEqual(cues, 10)
        XCTAssertNil(BeyondRealisticSounds.environmentCue(step: 0, ambience: "amb_town", indoor: false, night: false, warmth: 0.5))
        XCTAssertNil(BeyondRealisticSounds.environmentCue(step: 8, ambience: "amb_town", indoor: false, night: false, warmth: 0.5))
        let town = (0..<8).compactMap { BeyondRealisticSounds.environmentCue(step: 7 + $0 * 19, ambience: "amb_city", indoor: false, night: false, warmth: 0.5) }
        XCTAssertTrue(town.contains("env_distant_traffic"))
        let bush = (0..<8).compactMap { BeyondRealisticSounds.environmentCue(step: 7 + $0 * 19, ambience: "amb_bush", indoor: false, night: false, warmth: 0.8) }
        XCTAssertTrue(bush.contains("env_cicadas"))
        XCTAssertTrue(bush.contains("env_bird_chirp"))
        XCTAssertEqual(BeyondRealisticSounds.environmentCue(step: 23, ambience: "amb_home", indoor: true, night: false, warmth: 0.5), "env_indoor_clock")
        XCTAssertNil(BeyondRealisticSounds.environmentCue(step: 7, ambience: "amb_home", indoor: true, night: false, warmth: 0.5))
    }
}

extension BeyondRealisticSoundTests {
    func testBuildingDoorSlotsPerKind() {
        XCTAssertEqual(BuildingDoorSounds.keys.count, BuildingKind.allCasesForSounds.count * 3)
        XCTAssertEqual(Set(BuildingDoorSounds.keys).count, BuildingDoorSounds.keys.count)
        for key in BuildingDoorSounds.keys {
            XCTAssertTrue(SoundCatalog.keys.contains(key), key)
        }
        XCTAssertEqual(BuildingDoorSounds.openKey(.cafe), "door_cafe_open")
        XCTAssertEqual(BuildingDoorSounds.closeKey(.hospital), "door_hospital_close")
        XCTAssertEqual(BuildingDoorSounds.beaconKey(.library), "loop_door_library")
        XCTAssertNotEqual(BuildingDoorSounds.openKey(.cafe), BuildingDoorSounds.openKey(.hospital))
        XCTAssertEqual(BuildingDoorSounds.kind(indoorName: "Whangarei Hospital", via: nil, intro: nil), .hospital)
        XCTAssertEqual(BuildingDoorSounds.kind(indoorName: "Building", via: "the dairy counter", intro: nil),
                       Buildings.kind(name: "Building", what: "the dairy counter"))
        let list = SoundCatalog.soundListText(version: APP_VERSION, build: APP_BUILD)
        XCTAssertTrue(list.contains("door_cafe_open"))
        XCTAssertTrue(list.contains("loop_door_hospital"))
    }

    func testDoorBeaconSourceUsesBuildingSlot() {
        let cafe = BeaconSource(kind: .door, name: "cafe door", at: P(3, 3),
                                soundKey: BuildingDoorSounds.beaconKey(.cafe))
        let voices = BeaconSounds.voices([cafe], from: P(3, 5), range: 10, volume: 0.55)
        XCTAssertEqual(voices.first?.key, "loop_door_cafe")
        let plain = BeaconSource(kind: .npc, name: "person", at: P(3, 4))
        XCTAssertEqual(BeaconSounds.voices([plain], from: P(3, 5), range: 10, volume: 0.55).first?.key, "loop_npc")
    }

    func testWideBeaconPatternsAndEntranceRouting1420() {
        // Wide pitch: full two-octave spread, adjacent kinds far apart.
        let semis = BuildingKind.allCasesForSounds.map { BuildingDoorSounds.beaconSemitones($0) }
        XCTAssertEqual(semis.min(), -12); XCTAssertEqual(semis.max(), 12)
        for (a, b) in zip(semis, semis.dropFirst()) { XCTAssertGreaterThanOrEqual(abs(a - b), 5) }
        XCTAssertEqual(Set(BuildingKind.allCasesForSounds.map { BuildingDoorSounds.beaconPatternText($0) }).count,
                       BuildingKind.allCasesForSounds.count)
        // Clinic/shop entrances keep healing/shop kind but sing per-building.
        let clinic = BeaconSource(kind: .healing, name: "Joyomon Clinic", at: P(3, 3),
                                  soundKey: BuildingDoorSounds.beaconKey(.health), isBuildingEntrance: true)
        let dairy = BeaconSource(kind: .shop, name: "dairy", at: P(4, 3),
                                 soundKey: BuildingDoorSounds.beaconKey(.dairy), isBuildingEntrance: true)
        let voices = BeaconSounds.voices([clinic, dairy], from: P(3, 5), range: 10, volume: 0.55)
        XCTAssertTrue(voices.contains { $0.key == "loop_door_health" })
        XCTAssertTrue(voices.contains { $0.key == "loop_door_dairy" })
        XCTAssertFalse(voices.contains { $0.key == "loop_healing" || $0.key == "loop_shop" })
    }
}
