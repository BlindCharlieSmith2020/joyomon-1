// SPDX-License-Identifier: GPL-2.0-or-later
// Realistic streets and buildings: footpaths and kerb crossings beside the roads, road kinds,
// varied building interiors whose entrance faces the street, and PS5-style DualSense trigger profiles.
import XCTest
@testable import ManaCore

final class RealisticLayoutsTests: XCTestCase {
    func testStreetTownsHaveFootpathsAndKerbCrossings() {
        var footpaths = 0, crossings = 0
        for (id, m) in World.maps where m.streetTown != nil && !m.indoor {
            footpaths += m.positions(of: ["p"]).count
            crossings += m.positions(of: ["k"]).count
            // every footpath and crossing belongs to a named street
            for p in m.positions(of: ["p", "k"]) {
                XCTAssertNotNil(m.streetTown!.street(at: p), "\(id) footpath at \(p) has no street")
            }
            // buildings front a footpath, a crossing, or the road itself
            for (p, e) in m.entrances {
                XCTAssertTrue(["p", "k", "r", "u", "b", "v"].contains(m.tile(e.front)),
                              "\(id): \(e.name) fronts \(m.tile(e.front))")
                _ = p
            }
        }
        XCTAssertGreaterThan(footpaths, 1000)
        XCTAssertGreaterThan(crossings, 100)
    }

    func testRoadKindsAreKnown() {
        let city = World.map("whangarei_city").streetTown!
        XCTAssertEqual(city.roadKinds.count, city.streets.count)
        XCTAssertTrue(city.roadKinds.contains("a main road") || city.roadKinds.contains("a quiet street"))
        let raumanga = World.map("raumanga").streetTown!
        XCTAssertTrue(raumanga.roadKinds.contains("a state highway"))
    }

    func testBuildingInteriorsAreVaried() {
        var patterns = Set<String>()
        var units = 0
        for (id, m) in World.maps where id.contains("_b") && m.streetTown == nil && m.warpPositions.count == 1 {
            patterns.insert(m.rows.map { String($0) }.joined(separator: "/"))
            units += 1
        }
        XCTAssertGreaterThan(units, 1000)
        XCTAssertGreaterThan(patterns.count, 60, "interiors should not all be the same few rooms")
    }

    func testEntranceFacesTheStreet() {
        // For a solo building, the exit warp sits on the wall facing the footpath square outside:
        // front south of the building means the exit is on the south wall, and so on.
        var checked = 0
        for (id, m) in World.maps where !m.entrances.isEmpty {
            for (p, e) in m.entrances {
                guard let inside = World.maps[e.to], inside.warpPositions.count == 1,
                      e.index == 0,
                      // hand-built specials keep their authored entrances
                      !e.name.contains("Kingdom Hall"), !e.name.contains("Blind Low Vision"),
                      !e.name.contains("Rātana") else { continue }
                let exit = inside.warpPositions[0]
                let dx = e.front.x - p.x, dy = e.front.y - p.y
                if dy == 1 { XCTAssertEqual(exit.y, inside.height - 1, "\(id) \(e.name)") }
                if dy == -1 { XCTAssertEqual(exit.y, 0, "\(id) \(e.name)") }
                if dx == -1 { XCTAssertEqual(exit.x, 0, "\(id) \(e.name)") }
                if dx == 1 { XCTAssertEqual(exit.x, inside.width - 1, "\(id) \(e.name)") }
                checked += 1
            }
        }
        XCTAssertGreaterThan(checked, 100)
    }

    func testDualSenseTriggerProfiles() {
        let (_, pod) = TriggerProfile.profile("pod", strength: 0.75)
        guard case .weapon = pod else { return XCTFail("pod throw should be a weapon wall, got \(pod)") }
        let (rampL, _) = TriggerProfile.profile("ramp", strength: 0.75)
        guard case .slope = rampL else { return XCTFail("ramp should be a slope, got \(rampL)") }
        let (_, struggle) = TriggerProfile.profile("struggle", strength: 0.75)
        guard case .vibration = struggle else { return XCTFail("struggle should buzz, got \(struggle)") }
        let (exploreL, exploreR) = TriggerProfile.profile(nil, strength: 1.0)
        XCTAssertEqual(exploreL, .resistance(0.35)); XCTAssertEqual(exploreR, .resistance(0.35))
        XCTAssertNotEqual(TriggerProfile.light("battle").red, TriggerProfile.light(nil).red)
        // fine textures: gravel is sharp, carpet is soft, footpath slabs tick
        XCTAssertTrue(HapticPatterns.footstep("gravel", foot: 0, n: 0).allSatisfy { ($0.sharp ?? 0) > 0.8 })
        XCTAssertTrue(HapticPatterns.footstep("carpet", foot: 0, n: 0).allSatisfy { ($0.sharp ?? 1) < 0.2 })
        XCTAssertFalse(HapticPatterns.named("kerb").isEmpty)
    }

    func testPS5DefaultsAndMigration() throws {
        let fresh = Settings()
        XCTAssertTrue(fresh.haptic_triggers)
        XCTAssertEqual(fresh.haptic_strength, "high")
        // Old save: triggers off, medium, no migration marker -> turned up once.
        let old = try JSONDecoder().decode(Settings.self, from: Data(#"{"haptic_triggers":false,"haptic_strength":"medium"}"#.utf8))
        XCTAssertTrue(old.haptic_triggers)
        XCTAssertEqual(old.haptic_strength, "high")
        // After migration the player's own choice is kept.
        let chosen = try JSONDecoder().decode(Settings.self, from: Data(#"{"haptic_triggers":false,"haptic_strength":"low","ps5_haptics_defaults_applied":true}"#.utf8))
        XCTAssertFalse(chosen.haptic_triggers)
        XCTAssertEqual(chosen.haptic_strength, "low")
    }

    func testFootstepTexturesAreObvious() {
        func peak(_ s: String) -> Double { HapticPatterns.footstep(s, foot: 0, n: 0).map { max($0.lo, $0.hi) }.max() ?? 0 }
        func sharp(_ s: String) -> Double { let st = HapticPatterns.footstep(s, foot: 0, n: 0); return st.map { $0.sharp ?? 0.5 }.reduce(0, +) / Double(max(1, st.count)) }
        func length(_ s: String) -> Int { HapticPatterns.footstep(s, foot: 0, n: 0).map { $0.t + $0.d }.max() ?? 0 }
        for s in HapticPatterns.surfaces { XCTAssertGreaterThan(peak(s), 0.45, s) }
        XCTAssertGreaterThan(HapticPatterns.footstep("gravel", foot: 0, n: 0).count, 7)   // many ticks
        XCTAssertEqual(HapticPatterns.footstep("carpet", foot: 0, n: 0).count, 1)        // one pad
        XCTAssertGreaterThan(sharp("tile"), sharp("carpet") + 0.6)
        XCTAssertGreaterThan(sharp("metal"), sharp("mud") + 0.35)
        XCTAssertGreaterThan(length("mud"), length("tile") + 120)                          // suck-pop vs click
        XCTAssertGreaterThan(length("tallgrass"), length("concrete") + 150)
        // Left and right feet lean on opposite handles.
        let left = HapticPatterns.footstep("wood", foot: 0, n: 0), right = HapticPatterns.footstep("wood", foot: 1, n: 0)
        XCTAssertGreaterThan(left[0].lo, right[0].lo)
    }

    func testAdvancedHapticPatterns() {
        // Transient rain sweeps left handle to right handle, all sharp.
        let rain = HapticPatterns.named("advanced_rain")
        XCTAssertGreaterThan(rain.count, 12)
        XCTAssertGreaterThan(rain.first!.lo, rain.first!.hi)
        XCTAssertGreaterThan(rain.last!.hi, rain.last!.lo)
        XCTAssertTrue(rain.allSatisfy { ($0.sharp ?? 0) > 0.9 && $0.d <= 25 })
        // Wave and heartbeat are long shaped bodies, not flat buzzes.
        XCTAssertGreaterThan(HapticPatterns.named("advanced_wave").map { $0.t + $0.d }.max() ?? 0, 900)
        XCTAssertTrue(HapticPatterns.named("advanced_heart").contains { $0.lo >= 0.99 })
        for n in ["advanced_rain", "advanced_wave", "advanced_heart"] {
            XCTAssertTrue(HapticPatterns.patternNames.contains(n), n)
        }
    }
}
