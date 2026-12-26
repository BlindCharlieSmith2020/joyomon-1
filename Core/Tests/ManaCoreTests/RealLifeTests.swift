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
        // Concrete body detail, no intensity label narrated.
        XCTAssertTrue(Sicknesses.description(cold, intensity: "ultra").contains("nose runs"))
        XCTAssertFalse(Sicknesses.description(cold, intensity: "ultra").contains("Ultra graphic"))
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
        // Charlie 2026-12-25: narration must not repeat the intensity
        // label on every stage; sensory detail stays, labels do not.
        XCTAssertTrue(plan.stages.allSatisfy { !$0.narration.contains("Ultra graphic") })
        XCTAssertTrue(plan.stages.allSatisfy { !$0.narration.lowercased().contains("realistic") })
        XCTAssertEqual(Set(plan.stages.map(\.narration)).count, plan.stages.count,
                       "no narration line repeats within a service")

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
        let ultraShower = DailyLife.actionStages(plan: DailyLife.showerPlan, intensity: "ultra")
        XCTAssertTrue(ultraShower.allSatisfy { !$0.narration.contains("Ultra graphic") })
        XCTAssertEqual(Set(ultraShower.map(\.narration)).count, ultraShower.count,
                       "no narration line repeats within a scene")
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

    /// Charlie 2026-12-25: ultra had "no real descriptions, just
    /// repetitives". Every ultra stage must now describe the actual
    /// action — hands, water, food, tools, body — with no generic
    /// sensory tail and no repeated line or label.
    func testUltraNarrationIsConcreteAndUnique() throws {
        let generic = ["come through clearly", "easy to notice", "register as you go",
                       "Rich sensory detail", "sounds and textures stand out",
                       "Ultra graphic", "realistic", "all come through"]
        func check(_ lines: [String], _ what: String) {
            XCTAssertEqual(Set(lines).count, lines.count, "\(what): line repeats")
            for line in lines {
                for phrase in generic {
                    XCTAssertFalse(line.lowercased().contains(phrase.lowercased()),
                                   "\(what): generic tail '\(phrase)' in: \(line)")
                }
                XCTAssertGreaterThan(line.count, 60, "\(what): too thin: \(line)")
            }
        }
        // Services: massage, hair, dental, cafe.
        let massage = try XCTUnwrap(ServiceCatalogue.service("tai_massage_60"))
        let mPlan = BuildingSounds.servicePlan(massage, kind: .massage, timing: "realistic",
                                               intensity: "ultra", verbosity: "every_action")
        check(mPlan.stages.map(\.narration), "massage")
        XCTAssertTrue(mPlan.stages.contains { $0.narration.contains("lavender") })
        XCTAssertTrue(mPlan.stages.contains { $0.narration.contains("knot") })
        XCTAssertTrue(mPlan.stages.contains { $0.narration.contains("arch of your foot") })
        // Summaries are concrete too, and fewer than every-action.
        let mSummary = BuildingSounds.servicePlan(massage, kind: .massage, timing: "realistic",
                                                  intensity: "ultra", verbosity: "stage_summaries")
        check(mSummary.stages.map(\.narration), "massage summaries")
        XCTAssertLessThan(mSummary.stages.count, mPlan.stages.count)

        for kind in [BuildingKind.hair, .dental, .cafe, .doctor, .pharmacy, .sports, .vet] {
            let seq = BuildingSounds.actionSequence(massage, kind: kind, intensity: "ultra")
            check(seq.map(\.narration), "\(kind)")
        }
        let hair = BuildingSounds.actionSequence(massage, kind: .hair, intensity: "ultra")
        XCTAssertTrue(hair.contains { $0.narration.contains("snip") })
        let dental = BuildingSounds.actionSequence(massage, kind: .dental, intensity: "ultra")
        XCTAssertTrue(dental.contains { $0.narration.contains("suction") })

        // Daily life: shower, eating, drinking.
        let shower = DailyLife.actionStages(plan: DailyLife.showerPlan, intensity: "ultra")
        check(shower.map(\.narration), "shower")
        XCTAssertTrue(shower.contains { $0.narration.contains("steam") })
        XCTAssertTrue(shower.contains { $0.narration.contains("mānuka") })
        let showerSummary = DailyLife.actionStages(plan: DailyLife.showerPlan,
                                                   intensity: "ultra", verbosity: "stage_summaries")
        check(showerSummary.map(\.narration), "shower summaries")

        let eat = DailyLife.actionStages(plan: DailyLife.eating(name: "a pie", minutes: 15),
                                         intensity: "ultra")
        check(eat.map(\.narration), "eating")
        XCTAssertTrue(eat.contains { $0.narration.contains("jaw") })
        let drink = DailyLife.actionStages(plan: DailyLife.drinking(name: "a flat white", minutes: 15, hot: true),
                                           intensity: "ultra")
        check(drink.map(\.narration), "drinking")

        // Gentle adds nothing; vivid is shorter than ultra.
        let gentle = DailyLife.actionStages(plan: DailyLife.showerPlan, intensity: "gentle")
        XCTAssertTrue(gentle.allSatisfy { !$0.narration.contains("steam thickens") })
        let vivid = DailyLife.actionStages(plan: DailyLife.showerPlan, intensity: "vivid")
        XCTAssertLessThan(vivid.map(\.narration.count).reduce(0, +),
                          shower.map(\.narration.count).reduce(0, +))
    }
}
