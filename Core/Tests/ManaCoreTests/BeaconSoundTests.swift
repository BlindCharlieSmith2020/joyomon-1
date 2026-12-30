// SPDX-License-Identifier: GPL-2.0-or-later
// Manamon-style looped beacon sounds (1.4.10): distinct kinds, spatial
// pan/volume, crowded-room selection, catalogue slots, settings defaults.
import XCTest
@testable import ManaCore

final class BeaconSoundTests: XCTestCase {
    func testKindsKeysAndClassification() {
        XCTAssertEqual(BeaconKind.allCases.map(\.key),
                       ["loop_npc", "loop_door", "loop_chest", "loop_healing", "loop_shop", "loop_object"])
        XCTAssertEqual(BeaconSounds.kind(forName: "the Gift Centre"), .chest)
        XCTAssertEqual(BeaconSounds.kind(forName: "hidden treasure"), .chest)
        XCTAssertEqual(BeaconSounds.kind(forName: "Whangarei Clinic"), .healing)
        XCTAssertEqual(BeaconSounds.kind(forName: "the dairy counter"), .shop)
        XCTAssertEqual(BeaconSounds.kind(forName: "the door out"), .door)
        XCTAssertEqual(BeaconSounds.kind(forName: "a wardrobe"), .object)
        for kind in BeaconKind.allCases {
            XCTAssertFalse(kind.learnText.isEmpty)
            XCTAssertTrue(SoundCatalog.keys.contains(kind.key), kind.key)
        }
        XCTAssertTrue(SoundCatalog.soundListText(version: APP_VERSION, build: APP_BUILD).contains("loop_npc"))
        XCTAssertTrue(SoundCatalog.soundListText(version: APP_VERSION, build: APP_BUILD).contains("Learn sounds"))
    }

    func testSpatialPanAndDistanceVolume() {
        let pos = P(10, 10)
        let east = BeaconSounds.spatial(from: pos, to: P(12, 10), range: 10, volume: 0.55)
        XCTAssertEqual(east.distance, 2)
        XCTAssertEqual(east.pan, 1)
        let northEast = BeaconSounds.spatial(from: pos, to: P(12, 8), range: 10, volume: 0.55)
        XCTAssertEqual(northEast.pan, 0.7071, accuracy: 0.001)
        let north = BeaconSounds.spatial(from: pos, to: P(10, 5), range: 10, volume: 0.55)
        XCTAssertEqual(north.pan, 0)
        let westNear = BeaconSounds.spatial(from: pos, to: P(9, 10), range: 10, volume: 0.55)
        let westFar = BeaconSounds.spatial(from: pos, to: P(2, 10), range: 10, volume: 0.55)
        XCTAssertEqual(westNear.pan, -1)
        XCTAssertGreaterThan(westNear.vol, westFar.vol)
        XCTAssertGreaterThan(westFar.vol, 0)
        XCTAssertEqual(BeaconSounds.spatial(from: pos, to: P(30, 10), range: 10, volume: 0.55).vol, 0)
    }

    func testSelectionKeepsNearestOfEveryKindAndCapsVoices() {
        var sources: [BeaconSource] = (0..<20).map {
            BeaconSource(kind: .npc, name: "person \($0)", at: P(10 + $0 % 3, 10 + $0 / 3))
        }
        sources.append(BeaconSource(kind: .healing, name: "clinic", at: P(18, 10)))
        sources.append(BeaconSource(kind: .chest, name: "chest", at: P(10, 18)))
        sources.append(BeaconSource(kind: .door, name: "door", at: P(2, 10)))
        let picked = BeaconSounds.selected(sources, from: P(10, 10), range: 10)
        XCTAssertLessThanOrEqual(picked.count, BeaconSounds.maxVoices)
        XCTAssertTrue(picked.contains { $0.kind == .healing })
        XCTAssertTrue(picked.contains { $0.kind == .chest })
        XCTAssertTrue(picked.contains { $0.kind == .door })
        let voices = BeaconSounds.voices(sources, from: P(10, 10), range: 10, volume: 0.55)
        XCTAssertEqual(Set(voices.map(\.id)).count, voices.count)
        XCTAssertTrue(voices.allSatisfy { $0.vol > 0 && $0.pan >= -1 && $0.pan <= 1 })
    }

    func testSettingsDefaultsAndOldSave() throws {
        let s = Settings()
        XCTAssertTrue(s.beacon_sounds)
        XCTAssertEqual(s.beacon_volume, 0.55, accuracy: 0.001)
        XCTAssertEqual(s.beacon_range, 10)
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertTrue(old.beacon_sounds)
        XCTAssertEqual(old.beacon_range, 10)
        let wild = try JSONDecoder().decode(Settings.self,
            from: Data(#"{"beacon_range":99,"beacon_volume":4}"#.utf8))
        XCTAssertEqual(wild.beacon_range, BeaconSounds.maxRange)
        XCTAssertEqual(wild.beacon_volume, 1)
    }
}
