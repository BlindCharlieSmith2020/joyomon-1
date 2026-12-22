// SPDX-License-Identifier: GPL-2.0-or-later
// Shorten-time options, Ultra graphic, punishing sickness, every-action
// narration: real life, as real life.
import XCTest
@testable import ManaCore

final class RealLifeTests: XCTestCase {
    func testShorterTimingScale() {
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 15, timing: "shorter"), 15)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "shorter"), 60)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "realistic"), 3600)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "quick"), 15)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "instant"), 0)
    }

    func testUltraGraphicPersistenceAndOldSaves() throws {
        var s = Settings(); s.description_intensity = "ultra"
        s.sickness_intensity = "punishing"; s.service_timing = "shorter"
        s.narration_verbosity = "stage_summaries"
        let back = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back.description_intensity, "ultra")
        XCTAssertEqual(back.sickness_intensity, "punishing")
        XCTAssertEqual(back.service_timing, "shorter")
        XCTAssertEqual(back.narration_verbosity, "stage_summaries")

        // Old saves keep current behaviour until Charlie chooses.
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertEqual(old.description_intensity, "graphic")
        XCTAssertEqual(old.sickness_intensity, "gentle")
        XCTAssertEqual(old.service_timing, "realistic")
        XCTAssertEqual(old.narration_verbosity, "every_action")

        let cold = Sicknesses.get("cold")!
        XCTAssertNotEqual(Sicknesses.description(cold, intensity: "ultra"),
                          Sicknesses.description(cold, intensity: "graphic"))
        XCTAssertTrue(Sicknesses.description(cold, intensity: "ultra").contains("Ultra graphic"))
        let shake = Optislim.Shake(packFlavour: "chocolate", actualFlavour: "warm banana custard",
                                   texture: "lumpy porridge texture", disgusting: true)
        XCTAssertTrue(shake.summary(for: "Yours", intensity: "ultra").contains("stomach churns"))
        XCTAssertFalse(shake.summary(for: "Yours", intensity: "graphic").contains("Ultra graphic"))
    }

    func testPunishingSicknessEffectsRecoveryRelapse() throws {
        XCTAssertEqual(Sicknesses.days(Sicknesses.get("flu")!, intensity: "gentle"), 4)
        XCTAssertEqual(Sicknesses.days(Sicknesses.get("flu")!, intensity: "punishing"), 8)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-punish-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.d.started = true
        app.set.sickness_intensity = "punishing"
        app.d.sicknessID = "flu"; app.d.sicknessDaysLeft = 8
        app.d.needs.energy = 80; app.d.needs.thirst = 80; app.d.needs.mood = 80
        var r = RNG(seed: 3)
        let c = Creature(species: "tui", level: 10, rng: &r)
        c.happy = 80; c.energy = 80
        app.d.team = [c]
        XCTAssertTrue(app.sicknessText().contains("Punishing sickness"))
        XCTAssertTrue(app.sicknessText().contains("relapse"))
        let intervalWell = Realified.stepInterval(timing: "realistic", slow: false)
        XCTAssertGreaterThan(app.stepInterval, intervalWell)

        app.d.steps = 24
        app.applySicknessStep()
        XCTAssertLessThan(app.d.needs.energy, 80)
        XCTAssertLessThan(c.happy, 80)

        // Pushing through three times relapses: +1 day.
        _ = app.sicknessStrain(1, reason: "A long service")
        _ = app.sicknessStrain(1, reason: "Another long service")
        let relapse = app.sicknessStrain(1, reason: "Yet another")
        XCTAssertTrue(relapse.contains("Relapse"))
        XCTAssertEqual(app.d.sicknessDaysLeft, 9)

        // Recovery needs more care actions when punishing.
        XCTAssertEqual(app.sicknessCareNeeded, 5)
        for _ in 0..<5 { app.recoveryProgress() }
        XCTAssertEqual(app.d.sicknessDaysLeft, 8)
    }

    func testEveryActionServiceNarration() throws {
        let svc = try XCTUnwrap(ServiceCatalogue.service("tai_massage_60"))
        let plan = BuildingSounds.servicePlan(svc, kind: .massage, timing: "realistic",
                                              intensity: "ultra", verbosity: "every_action")
        let titles = plan.stages.map(\.title)
        XCTAssertEqual(titles.first, "Arriving")
        XCTAssertTrue(titles.contains("Checking in"))
        XCTAssertTrue(titles.contains("Shoulders"))
        XCTAssertTrue(titles.contains("Feet"))
        XCTAssertTrue(titles.contains("Payment"))
        XCTAssertEqual(titles.last, "Thanking and leaving")
        for i in 1..<plan.stages.count {
            XCTAssertNotEqual(plan.stages[i].narration, plan.stages[i - 1].narration)
            XCTAssertGreaterThan(plan.stages[i].fraction, plan.stages[i - 1].fraction)
        }
        XCTAssertTrue(plan.stages.allSatisfy { $0.narration.contains("Ultra graphic") })

        let gentle = BuildingSounds.servicePlan(svc, kind: .massage, timing: "shorter",
                                                intensity: "gentle", verbosity: "every_action")
        XCTAssertEqual(gentle.seconds, 60)
        XCTAssertEqual(gentle.stages.count, plan.stages.count, "shorter compresses, does not drop actions")
        XCTAssertFalse(gentle.stages[3].narration.contains("Ultra"))

        let summaries = BuildingSounds.servicePlan(svc, kind: .massage, timing: "realistic",
                                                   verbosity: "stage_summaries")
        XCTAssertLessThan(summaries.stages.count, plan.stages.count)
    }

    func testEveryActionDailyLifeAndProgress() {
        let shower = DailyLife.actionStages(plan: DailyLife.showerPlan, intensity: "graphic")
        XCTAssertGreaterThan(shower.count, DailyLife.showerPlan.stages.count)
        XCTAssertTrue(shower.contains { $0.title == "Shampoo" })
        XCTAssertTrue(shower.contains { $0.title == "Towelling" })
        for i in 1..<shower.count {
            XCTAssertNotEqual(shower[i].narration, shower[i - 1].narration)
        }
        let summaries = DailyLife.actionStages(plan: DailyLife.showerPlan, verbosity: "stage_summaries")
        XCTAssertEqual(summaries.count, DailyLife.showerPlan.stages.count)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-actions-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.d.started = true
        app.startDailyLife(DailyLife.showerPlan) {}
        let screen = app.stack.last as? DailyLifeScreen
        XCTAssertNotNil(screen)
        screen?.key(KeyEvent(.char("p")))
        XCTAssertTrue(host.spoken.contains { $0.contains("current action") && $0.contains("percent done") })
    }
}
