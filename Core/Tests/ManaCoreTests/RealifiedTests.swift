// SPDX-License-Identifier: GPL-2.0-or-later
// 1.4.8: everything realified — travel by coach, car, train, ferry and
// flight with bumps, speedbumps and stops; walking pace, wardrobe,
// sleep, Joyomon care, bathroom activities and clinic healing staged
// in realistic time. Realistic is the default; quick and instant and
// Enter-to-skip always remain.
import XCTest
@testable import ManaCore

final class RealifiedTests: XCTestCase {
    func testTravelModesDurationsAndStages() {
        XCTAssertEqual(Realified.carMinutes(coachMinutes: 180), 150)
        XCTAssertEqual(Realified.trainMinutes(coachMinutes: 180), 195)
        XCTAssertEqual(Realified.durationText(minutes: 45), "about 45 minutes")
        XCTAssertEqual(Realified.durationText(minutes: 60), "about 1 hour")
        XCTAssertEqual(Realified.durationText(minutes: 150), "about 2 hours 30 minutes")

        for mode in ["bus", "car", "train", "ferry", "flight"] {
            let plan = Realified.travelPlan(mode: mode, destination: "Taupō", minutes: 180)
            XCTAssertEqual(plan.minutes, 180, mode)
            XCTAssertEqual(plan.seconds(timing: "realistic"), 180 * 60, mode)
            XCTAssertEqual(plan.seconds(timing: "quick"), 30, mode)
            XCTAssertEqual(plan.seconds(timing: "instant"), 0, mode)
            XCTAssertGreaterThanOrEqual(plan.stages.count, 7, mode)
            XCTAssertEqual(plan.stages.map(\.fraction), plan.stages.map(\.fraction).sorted(), mode)
            XCTAssertTrue(plan.stages.allSatisfy { !$0.narration.isEmpty && !$0.sound.isEmpty && !$0.haptic.isEmpty }, mode)
            XCTAssertNotNil(plan.ambience, mode)
            XCTAssertFalse(plan.repeatSounds.isEmpty, mode)
            XCTAssertFalse(plan.repeatHaptics.isEmpty, mode)
            // Every stage/repeat sound is a catalogue slot Charlie can
            // replace, and every haptic is a real pattern.
            let keys = Set(SoundCatalog.keys)
            for stage in plan.stages {
                XCTAssertTrue(keys.contains(stage.sound), "\(mode) \(stage.sound)")
                XCTAssertFalse(HapticPatterns.named(stage.haptic).isEmpty, "\(mode) \(stage.haptic)")
            }
            for sound in plan.repeatSounds { XCTAssertTrue(keys.contains(sound), "\(mode) \(sound)") }
            for hap in plan.repeatHaptics { XCTAssertFalse(HapticPatterns.named(hap).isEmpty, "\(mode) \(hap)") }
            XCTAssertTrue(keys.contains(plan.ambience!), "\(mode) ambience")
        }
        // Bumps and speedbumps are felt on the road modes; rails click;
        // the ferry rolls; the plane gets turbulence.
        let bus = Realified.travelPlan(mode: "bus", destination: "Bulls", minutes: 240)
        XCTAssertTrue(bus.repeatHaptics.contains("travel_bump"))
        XCTAssertTrue(bus.repeatHaptics.contains("travel_speedbump"))
        XCTAssertTrue(bus.stages.contains { $0.title == "Rest stop" })
        let car = Realified.travelPlan(mode: "car", destination: "Bulls", minutes: 195)
        XCTAssertTrue(car.stages.contains { $0.narration.contains("speedbumps") })
        let train = Realified.travelPlan(mode: "train", destination: "Bulls", minutes: 270)
        XCTAssertTrue(train.repeatHaptics.contains("travel_rails"))
        XCTAssertTrue(train.stages.contains { $0.title == "Station stop" })
        let ferry = Realified.travelPlan(mode: "ferry", destination: "Kaikōura", minutes: 240)
        XCTAssertEqual(ferry.seconds(timing: "realistic"), 240 * 60)
        XCTAssertTrue(ferry.repeatHaptics.contains("travel_waves"))
        let flight = Realified.travelPlan(mode: "flight", destination: "Christchurch", minutes: 90)
        XCTAssertTrue(flight.stages.contains { $0.haptic == "travel_turbulence" })
        // Even the longest crossing runs its true duration (1.4.15).
        XCTAssertEqual(Realified.travelPlan(mode: "ferry", destination: "X", minutes: 900)
            .seconds(timing: "realistic"), 900 * 60)
    }

    func testTravelOptionsOfferEveryMode() {
        let dr = Driver()
        let app = dr.app
        app.d.started = true
        app.d.unlocked = ["bus", "ferry", "flight"]
        app.d.visited = ["whangarei", "auckland", "rotorua", "taupo", "christchurch", "kaikoura"]
        app.d.map = "rotorua_clinic"
        let opts = app.travelOptions()
        for mode in ["bus", "car", "train", "flight"] {
            XCTAssertTrue(opts.contains { $0.town == "taupo" && $0.mode == mode }, mode)
        }
        let coach = opts.first { $0.town == "taupo" && $0.mode == "bus" }!.minutes
        let car = opts.first { $0.town == "taupo" && $0.mode == "car" }!.minutes
        let train = opts.first { $0.town == "taupo" && $0.mode == "train" }!.minutes
        XCTAssertLessThan(car, coach)
        XCTAssertGreaterThan(train, coach)
        // Instant test mode still arrives straight away in the clinic.
        app.enterWorld()
        app.travel(GameApp.TravelOption(town: "taupo", mode: "train", minutes: train))
        dr.settle()
        XCTAssertEqual(app.d.map, "taupo_clinic")
        XCTAssertTrue(dr.host.spoken.contains { $0.contains("arrived in Taupō by train") })
    }

    func testJourneySceneProgressBumpsAndSkip() {
        let host = MockHost()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-travel-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.launch()
        app.d.started = true
        app.d.map = "rotorua_clinic"
        app.enterWorld()
        let before = app.d.minutes
        app.travel(GameApp.TravelOption(town: "taupo", mode: "bus", minutes: 180))
        let screen = app.stack.last as? DailyLifeScreen
        XCTAssertNotNil(screen)
        XCTAssertEqual(screen?.seconds, 180 * 60)
        XCTAssertTrue(host.ambienceKeys.contains("amb_bus"))
        XCTAssertTrue(host.sounds.contains("travel_bus_start"))
        screen?.update(90 * 60)
        XCTAssertEqual(screen?.percent, 50)
        XCTAssertTrue(host.sounds.contains { $0.hasPrefix("travel_") })
        screen?.key(KeyEvent(.char("p")))
        XCTAssertTrue(host.spoken.contains { $0.contains("percent done") })
        screen?.key(KeyEvent(.enter))
        XCTAssertFalse(app.stack.last is DailyLifeScreen)
        XCTAssertEqual(app.d.map, "taupo_clinic")
        XCTAssertEqual(app.d.minutes, before + 180)
        XCTAssertTrue(host.spoken.contains { $0.contains("Skipping ahead") })
    }

    func testWalkingPaceAndDailyPlans() throws {
        XCTAssertEqual(Realified.stepInterval(timing: "realistic", slow: false), 0.46, accuracy: 0.001)
        XCTAssertEqual(Realified.stepInterval(timing: "quick", slow: false), 0.27, accuracy: 0.001)
        XCTAssertEqual(Realified.stepInterval(timing: "instant", slow: false), 0.16, accuracy: 0.001)
        XCTAssertGreaterThan(Realified.stepInterval(timing: "realistic", slow: true),
                             Realified.stepInterval(timing: "realistic", slow: false))
        // Realistic remains the default for old saves.
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertEqual(old.service_timing, "realistic")

        let keys = Set(SoundCatalog.keys)
        let plans = [Realified.wardrobePlan(outfit: "a hoodie and jeans"),
                     Realified.sleepPlan(full: true, minutes: 480),
                     Realified.sleepPlan(full: false, minutes: 60),
                     Realified.carePlan(action: "feed", name: "Pī"),
                     Realified.carePlan(action: "water", name: "Pī"),
                     Realified.carePlan(action: "groom", name: "Pī"),
                     Realified.carePlan(action: "bathe", name: "Pī"),
                     Realified.carePlan(action: "play", name: "Pī"),
                     Realified.carePlan(action: "pat", name: "Pī"),
                     Realified.carePlan(action: "rest", name: "Pī"),
                     Realified.activityPlan(id: "toilet"),
                     Realified.activityPlan(id: "teeth"),
                     Realified.activityPlan(id: "face"),
                     Realified.activityPlan(id: "hands"),
                     Realified.clinicHealPlan(teamCount: 3)]
        for plan in plans {
            XCTAssertGreaterThan(plan.minutes, 0, plan.kind)
            XCTAssertEqual(plan.seconds(timing: "instant"), 0, plan.kind)
            XCTAssertEqual(plan.seconds(timing: "realistic"), Double(plan.minutes) * 60, plan.kind)
            XCTAssertTrue(plan.stages.allSatisfy { !$0.narration.isEmpty }, plan.kind)
            for stage in plan.stages {
                XCTAssertTrue(keys.contains(stage.sound), "\(plan.kind) \(stage.sound)")
                XCTAssertFalse(HapticPatterns.named(stage.haptic).isEmpty, "\(plan.kind) \(stage.haptic)")
            }
        }
        XCTAssertEqual(Realified.carePlan(action: "rest", name: "Pī").minutes, 30)
        XCTAssertEqual(Realified.activityPlan(id: "toilet").minutes, 3)
        XCTAssertEqual(Realified.clinicHealPlan(teamCount: 1).minutes, 10)
        // Travel catalogue slots ship empty and say so.
        for row in Realified.catalogueRows {
            XCTAssertTrue(keys.contains(row.key), row.key)
            XCTAssertTrue(row.desc.contains("Generated unless you supply"), row.key)
        }
    }

    /// Charlie, 2026-12-27: urination three minutes maximum,
    /// defecation ten to fifteen depending on body behaviour, and
    /// announcements that say what the body is actually doing.
    func testToiletBodyBehaviourTimingsAndAllInDescriptions() {
        XCTAssertEqual(Realified.urinationMinutes(bladder: 90), 2)
        XCTAssertEqual(Realified.urinationMinutes(bladder: 10), 3)
        XCTAssertEqual(Realified.defecationMinutes(thirst: 90, hunger: 90), 10)
        XCTAssertEqual(Realified.defecationMinutes(thirst: 40, hunger: 90), 12)
        XCTAssertEqual(Realified.defecationMinutes(thirst: 10, hunger: 90), 14)
        XCTAssertEqual(Realified.defecationMinutes(thirst: 90, hunger: 90,
                                                   sicknessID: "gastro"), 15)
        let wee = Realified.toiletPlan(kind: "urination", bladder: 5)
        XCTAssertLessThanOrEqual(wee.minutes, 3)
        let poo = Realified.toiletPlan(kind: "defecation", thirst: 10)
        XCTAssertTrue((10...15).contains(poo.minutes))
        let both = Realified.toiletPlan(kind: "both", bladder: 5, thirst: 90)
        XCTAssertEqual(both.minutes, 10, "urinating happens inside the defecation sitting")
        for plan in [wee, poo, both] {
            for intensity in ["ultra", "extreme"] {
                let stages = DailyLife.actionStages(plan: plan, intensity: intensity)
                let lines = stages.map(\.narration)
                XCTAssertEqual(Set(lines).count, lines.count, "\(plan.kind) \(intensity) repeats")
                XCTAssertFalse(lines.joined(separator: " ").contains("Getting ready"))
                XCTAssertFalse(lines.joined(separator: " ").contains("The main part"))
                XCTAssertFalse(lines.joined(separator: " ").contains("Ultra detail"))
            }
        }
        let extremePoo = DailyLife.actionStages(plan: poo, intensity: "extreme")
            .map(\.narration).joined(separator: " ")
        XCTAssertTrue(extremePoo.contains("stool"))
        XCTAssertTrue(extremePoo.contains("paper"))
        XCTAssertTrue(extremePoo.contains("soap"))
        let extremeWee = DailyLife.actionStages(plan: wee, intensity: "extreme")
            .map(\.narration).joined(separator: " ")
        XCTAssertTrue(extremeWee.contains("stream"))
        XCTAssertTrue(extremeWee.contains("bladder"))
        // Joyomon and pet defecation follow the same 10-15 rule.
        XCTAssertEqual(Realified.carePlan(action: "toilet", name: "Kiwi",
                                          hunger: 80, thirst: 10).minutes, 14)
        var sickPet = Pet(id: "s", species: .dog, name: "Biscuit", health: 20)
        XCTAssertEqual(sickPet.care(.toilet).minutes, 15)
        // Audited neighbours: clinic scales with team, water is quick.
        XCTAssertEqual(Realified.clinicHealPlan(teamCount: 6).minutes, 35)
        XCTAssertEqual(DailyLife.drinkMinutes(id: "water_bottle"), 3)
        XCTAssertEqual(DailyLife.drinkMinutes(id: "lp"), 5)
    }
}
