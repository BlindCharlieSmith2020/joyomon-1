// SPDX-License-Identifier: GPL-2.0-or-later
// 1.4.19: random day sensations and the clinic Reality Portal.
import XCTest
@testable import ManaCore

final class DaySensationsPortalTests: XCTestCase {
    func testCatalogueCoversConditionsAndEveryday() {
        let ids = Set(DaySensations.all.map(\.id))
        for id in ["dystonia_leg_spasm", "dystonia_hip_vice", "dystonia_hand_curl",
                   "dystonia_neck_shoulder", "uti_urgency", "uti_burning",
                   "hay_fever_burst", "fatigue_wave", "hunger_pang", "thirst_dry",
                   "headache_pressure", "back_scapula_ache", "warm_glow"] {
            XCTAssertTrue(ids.contains(id), id)
        }
        XCTAssertEqual(ids.count, DaySensations.all.count)
        for item in DaySensations.all {
            XCTAssertEqual(item.graphic.count, 3, item.id)
            XCTAssertEqual(item.ultraLayers.count, 3, item.id)
            XCTAssertEqual(item.extremeLayers.count, 3, item.id)
            XCTAssertFalse(item.careIDs.isEmpty, item.id)
            for careID in item.careIDs { XCTAssertNotNil(DaySensations.care(careID), careID) }
            XCTAssertTrue(SoundCatalog.keys.contains(item.sound), item.sound)
        }
        XCTAssertTrue(DaySensations.all.filter(\.condition).allSatisfy {
            $0.id.hasPrefix("dystonia") || $0.id.hasPrefix("uti")
        })
    }

    func testNarrationConcreteAndNotRepetitive() {
        for item in DaySensations.all {
            let extreme = (0..<3).map { DaySensations.text(item, intensity: "extreme", occurrence: $0) }
            XCTAssertEqual(Set(extreme).count, 3, item.id)
            for text in extreme {
                XCTAssertFalse(text.lowercased().contains("extreme graphic"), item.id)
                XCTAssertGreaterThan(text.count, 180, item.id)
            }
            let ultra = DaySensations.text(item, intensity: "ultra", occurrence: 0)
            let graphic = DaySensations.text(item, intensity: "graphic", occurrence: 0)
            XCTAssertTrue(ultra.hasPrefix(graphic), item.id)
            XCTAssertGreaterThan(ultra.count, graphic.count, item.id)
            XCTAssertFalse(DaySensations.text(item, intensity: "gentle", occurrence: 0).isEmpty)
        }
    }

    func testSettingsDefaultsAndOldSave() throws {
        XCTAssertEqual(Settings().random_sensations, "normal")
        XCTAssertTrue(Settings().dystonia_uti_sensations)
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertEqual(old.random_sensations, "normal")
        XCTAssertTrue(old.dystonia_uti_sensations)
        var s = Settings(); s.random_sensations = "off"; s.dystonia_uti_sensations = false
        let back = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back.random_sensations, "off")
        XCTAssertFalse(back.dystonia_uti_sensations)
        let oldSave = try JSONDecoder().decode(SaveData.self, from: Data("{}".utf8))
        XCTAssertEqual(oldSave.sensationID, "")
        XCTAssertEqual(oldSave.portalReturnClinic, "")
    }

    func testChooseRespectsOptOutAndRecent() {
        var rng = RNG(seed: 7)
        for _ in 0..<200 {
            let item = DaySensations.choose(rng: &rng, recent: [], includeConditions: false,
                                            indoor: false, night: false, warmth: 0.6, needs: Needs())
            XCTAssertFalse(item.condition, item.id)
        }
        var rng2 = RNG(seed: 11)
        let recent = Array(DaySensations.all.prefix(6).map(\.id))
        for _ in 0..<100 {
            let item = DaySensations.choose(rng: &rng2, recent: recent, includeConditions: true,
                                            indoor: true, night: true, warmth: 0.4, needs: Needs())
            XCTAssertFalse(recent.contains(item.id), item.id)
        }
        var rng3 = RNG(seed: 3)
        XCTAssertTrue((240...420).contains(DaySensations.interval(frequency: "low", rng: &rng3)))
        XCTAssertTrue((90...210).contains(DaySensations.interval(frequency: "normal", rng: &rng3)))
        XCTAssertTrue((35...90).contains(DaySensations.interval(frequency: "frequent", rng: &rng3)))
    }

    func testSensationLifecycleAndCare() {
        let dr = Driver(); let app = dr.app
        app.d.map = "whangarei"; app.d.x = 5; app.d.y = 5
        app.d.sensationNextAt = app.absoluteMinutes
        app.checkDaySensations()
        XCTAssertNotNil(app.currentSensation)
        XCTAssertTrue(app.feelingText().contains("Right now:"))
        // Care shortens, three cares end it, next is scheduled.
        let care = DaySensations.care(app.currentSensation!.careIDs[0])!
        app.sensationCare(care)
        app.sensationCare(care)
        app.sensationCare(care)
        XCTAssertNil(app.currentSensation)
        XCTAssertGreaterThan(app.d.sensationNextAt, app.absoluteMinutes)
        // Expiry eases with narration.
        app.startSensation(DaySensations.get("uti_urgency")!)
        app.d.sensationEndsAt = app.absoluteMinutes
        let before = dr.host.spoken.count
        app.checkDaySensations()
        XCTAssertNil(app.currentSensation)
        XCTAssertGreaterThan(dr.host.spoken.count, before)
        // Off means off.
        app.set.random_sensations = "off"
        app.d.sensationNextAt = app.absoluteMinutes
        app.checkDaySensations()
        XCTAssertNil(app.currentSensation)
    }

    func testPortalInEveryClinicAndBedroom() {
        let clinics = World.maps.values.filter { $0.id.hasSuffix("_clinic") }
        XCTAssertGreaterThanOrEqual(clinics.count, 18)
        for clinic in clinics {
            XCTAssertEqual(RealityPortal.portalAt(mapID: clinic.id), RealityPortal.clinicPortalAt, clinic.id)
            XCTAssertEqual(clinic.tile(RealityPortal.clinicPortalAt), ".", clinic.id)
        }
        let bedroom = World.maps[RealityPortal.bedroomID]
        XCTAssertNotNil(bedroom)
        XCTAssertEqual(bedroom?.name, "Charlie's bedroom, through the Reality Portal")
        XCTAssertEqual(bedroom?.tile(RealityPortal.bedroomPortalAt), "X")
        XCTAssertTrue(bedroom!.rows.joined().contains("B"))
        for row in RealityPortal.catalogueRows {
            XCTAssertTrue(SoundCatalog.keys.contains(row.key), row.key)
        }
    }

    func testPortalTravelAndReturnSameClinic() {
        let dr = Driver(); let app = dr.app
        app.enterWorld()
        app.d.map = "auckland_clinic"; app.d.x = 3; app.d.y = 4; app.d.facing = .south
        XCTAssertTrue(app.blocked(RealityPortal.clinicPortalAt))
        XCTAssertTrue(app.aheadText().contains("Reality Portal"))
        XCTAssertTrue(app.whereText(short: false).contains("Reality Portal"))
        let sources = app.beaconSources()
        XCTAssertTrue(sources.contains { $0.soundKey == "loop_reality_portal" && $0.name.contains("Reality Portal") })
        app.travelThroughPortal()
        XCTAssertEqual(app.d.map, RealityPortal.bedroomID)
        XCTAssertEqual(app.pos, RealityPortal.bedroomArrival)
        XCTAssertTrue(dr.host.spoken.last!.contains("bedroom"))
        XCTAssertTrue(app.beaconSources().contains { $0.soundKey == "loop_reality_portal" })
        app.travelThroughPortal()
        XCTAssertEqual(app.d.map, "auckland_clinic")
        XCTAssertEqual(app.pos, P(3, 4))
        XCTAssertTrue(dr.host.spoken.last!.contains("Auckland"))
    }

    func testPortalBeaconOnlyWhileWalking() {
        let dr = Driver(); let app = dr.app
        app.enterWorld()
        app.d.map = "whangarei_clinic"; app.d.x = 6; app.d.y = 5
        app.updateLoops()
        XCTAssertTrue(dr.host.loopHistory.last!.contains { $0.key == "loop_reality_portal" })
        app.openRealityPortal()
        // Menu is pause-like: navigation audio silenced, no portal beacon.
        XCTAssertFalse(dr.host.loopHistory.last!.contains { $0.key == "loop_reality_portal" })
        XCTAssertTrue(dr.host.loopHistory.last!.isEmpty)
    }
}
