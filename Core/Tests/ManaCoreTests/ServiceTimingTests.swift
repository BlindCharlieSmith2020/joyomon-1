// SPDX-License-Identifier: GPL-2.0-or-later
// Full real time everywhere: 1 real minute per game minute for
// services, showering, care, eating, drinking, travel and sleep.
import XCTest
@testable import ManaCore

final class ServiceTimingTests: XCTestCase {
    func testRealisticServiceConversionExamples() {
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 2, timing: "realistic"), 120)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 15, timing: "realistic"), 900)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 55, timing: "realistic"), 3300)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "realistic"), 3600)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 240, timing: "realistic"), 14400)
        XCTAssertEqual(BuildingSounds.realDurationText(seconds: 120), "2 real minutes")
        XCTAssertEqual(BuildingSounds.realDurationText(seconds: 900), "15 real minutes")
        XCTAssertEqual(BuildingSounds.realDurationText(seconds: 3300), "55 real minutes")
        XCTAssertEqual(BuildingSounds.realDurationText(seconds: 3600), "1 real hour")
        XCTAssertEqual(BuildingSounds.realDurationText(seconds: 14400), "4 real hours")
        XCTAssertEqual(BuildingSounds.realDurationText(seconds: 6600), "1 real hour 50 real minutes")
    }

    func testQuickInstantAndShorterScale() {
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "quick"), 15)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 15, timing: "quick"), 4)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "instant"), 0)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 15, timing: "shorter"), 15)
    }

    /// 1.4.15 audit: every non-service staged scene runs full realistic
    /// time by default (real seconds = game minutes x 60), with the
    /// shorten options scaling the same way as services.
    func testAllDailyScenesFullRealTimeByDefault() {
        let plans: [(String, DailyLife.Plan, Double)] = [
            ("shower", DailyLife.showerPlan, 900),
            ("eat fish and chips", DailyLife.eating(name: "fish and chips", minutes: 25), 1500),
            ("eat pie", DailyLife.eating(name: "pie", minutes: 15), 900),
            ("drink tea", DailyLife.drinking(name: "tea", minutes: 10), 600),
            ("drink flat white", DailyLife.drinking(name: "flat white", minutes: 15), 900),
            ("care feed", Realified.carePlan(action: "feed", name: "Pī"), 600),
            ("care water", Realified.carePlan(action: "water", name: "Pī"), 180),
            ("care groom", Realified.carePlan(action: "groom", name: "Pī"), 900),
            ("care bathe", Realified.carePlan(action: "bathe", name: "Pī"), 1200),
            ("care play", Realified.carePlan(action: "play", name: "Pī"), 900),
            ("care pat", Realified.carePlan(action: "pat", name: "Pī"), 180),
            ("care rest", Realified.carePlan(action: "rest", name: "Pī"), 1800),
            ("toilet", Realified.activityPlan(id: "toilet"), 180),
            ("teeth", Realified.activityPlan(id: "teeth"), 180),
            ("face", Realified.activityPlan(id: "face"), 120),
            ("hands", Realified.activityPlan(id: "hands"), 60),
            ("wardrobe", Realified.wardrobePlan(outfit: "a hoodie and jeans"), 300),
            ("clinic heal", Realified.clinicHealPlan(teamCount: 3), 1200),
            ("nap", Realified.sleepPlan(full: false, minutes: 60), 3600),
            ("sleep", Realified.sleepPlan(full: true, minutes: 480), 28800),
            ("coach", Realified.travelPlan(mode: "bus", destination: "Taupō", minutes: 180), 10800),
            ("ferry", Realified.travelPlan(mode: "ferry", destination: "Kaikōura", minutes: 240), 14400),
            ("flight", Realified.travelPlan(mode: "flight", destination: "Christchurch", minutes: 90), 5400),
        ]
        for (name, plan, realistic) in plans {
            XCTAssertEqual(plan.seconds(timing: "realistic"), realistic, name)
            XCTAssertEqual(plan.seconds(timing: "realistic"), Double(plan.minutes) * 60, name)
            XCTAssertEqual(plan.seconds(timing: "shorter"), Double(plan.minutes), name)
            XCTAssertEqual(plan.seconds(timing: "quick"),
                           BuildingSounds.serviceSeconds(gameMinutes: plan.minutes, timing: "quick"), name)
            XCTAssertEqual(plan.seconds(timing: "instant"), 0, name)
            // Every action described, spread across the whole span.
            let stages = DailyLife.actionStages(plan: plan)
            XCTAssertGreaterThan(stages.count, plan.stages.count, name)
            XCTAssertEqual(stages.map(\.fraction), stages.map(\.fraction).sorted(), name)
            XCTAssertTrue(stages.allSatisfy { !$0.narration.isEmpty && !$0.sound.isEmpty && !$0.haptic.isEmpty }, name)
        }
        // Repeat sounds/haptics scale so long scenes stay alive gently.
        XCTAssertEqual(DailyLife.showerPlan.effectiveRepeatInterval(timing: "realistic"), 30)
        XCTAssertEqual(Realified.carePlan(action: "rest", name: "Pī").effectiveRepeatInterval(timing: "realistic"), 30)
        XCTAssertEqual(Realified.travelPlan(mode: "bus", destination: "X", minutes: 180)
            .effectiveRepeatInterval(timing: "realistic"), 60)
        XCTAssertEqual(DailyLife.showerPlan.effectiveRepeatInterval(timing: "shorter"), 3.0)
        // Existing saves default to realistic; a chosen shorten is kept.
        XCTAssertEqual(Settings().service_timing, "realistic")
        // Walking never takes hours.
        XCTAssertEqual(Realified.stepInterval(timing: "realistic", slow: false), 0.46, accuracy: 0.001)
    }

    func testShowerWallClockProgressSkipAndEffects() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-showertime-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.d.started = true
        app.d.map = "whangarei_home"; app.d.x = 2; app.d.y = 2
        app.d.needs.hygiene = 20
        app.enterWorld()
        app.now = 2000
        app.startActivity(Activities.shower)
        let screen = try XCTUnwrap(app.stack.last as? DailyLifeScreen)
        XCTAssertEqual(screen.seconds, 900)
        XCTAssertTrue(host.spoken.contains { $0.contains("15 real minutes for you") })
        XCTAssertFalse(app.navigationAudioActive)
        // Halfway by wall clock (backgrounded): progress is truthful,
        // effects not applied yet.
        app.now = 2000 + 450
        screen.update(0.016)
        XCTAssertEqual(screen.percent, 50)
        screen.key(KeyEvent(.char("p")))
        XCTAssertTrue(host.spoken.contains {
            $0.contains("50 percent done") && $0.contains("8 real minutes left")
        })
        XCTAssertEqual(app.d.needs.hygiene, 20)
        // Skip applies needs/time exactly once.
        let minutesBefore = app.d.minutes
        screen.key(KeyEvent(.escape))
        XCTAssertFalse(app.stack.last is DailyLifeScreen)
        XCTAssertEqual(app.d.needs.hygiene, 100)
        XCTAssertEqual(app.d.minutes, minutesBefore + 15)
    }

    func testLongServiceStagesAndRepeatSpacing() throws {
        let svc = try XCTUnwrap(ServiceCatalogue.service("tai_massage_60"))
        let plan = BuildingSounds.servicePlan(svc, kind: .massage, timing: "realistic")
        XCTAssertEqual(plan.seconds, 3600)
        XCTAssertEqual(plan.stages.count, 17)
        XCTAssertEqual(plan.repeatInterval, 60)
        XCTAssertEqual(plan.stages.map(\.fraction), plan.stages.map(\.fraction).sorted())
        let hair = BuildingSounds.servicePlan(
            try XCTUnwrap(ServiceCatalogue.service("haircut")), kind: .hair, timing: "realistic")
        XCTAssertEqual(hair.seconds, 900)
        XCTAssertEqual(hair.repeatInterval, 30)
    }

    func testLongServiceProgressSkipSonarGateAndWallClock() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-svctime-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.d.started = true
        app.d.map = "whangarei_home"; app.d.x = 2; app.d.y = 2
        app.d.money = 500
        app.enterWorld()
        let svc = try XCTUnwrap(ServiceCatalogue.service("tai_massage_60"))
        app.now = 1000
        app.attendService(svc, appointment: nil)
        let screen = try XCTUnwrap(app.stack.last as? ServiceScreen)
        XCTAssertTrue(host.spoken.contains { $0.contains("about 1 real hour for you") })
        XCTAssertFalse(app.navigationAudioActive)
        XCTAssertEqual(host.loopHistory.last?.count, 0)
        XCTAssertEqual(host.sonarHistory.last?.count, 0)

        // Half an hour in: progress says percent and real time left.
        app.now = 1000 + 1800
        screen.update(0.016)
        XCTAssertEqual(screen.percent, 50)
        screen.key(KeyEvent(.char("p")))
        XCTAssertTrue(host.spoken.contains {
            $0.contains("50 percent done") && $0.contains("30 real minutes left")
        })
        // Payment/effects only on completion or skip.
        let before = app.d.totalMoneyCents
        screen.key(KeyEvent(.f1))
        XCTAssertTrue(host.spoken.contains { $0.contains("1 real minute per game minute") })
        screen.key(KeyEvent(.escape))
        XCTAssertFalse(app.stack.last is ServiceScreen)
        XCTAssertEqual(app.d.totalMoneyCents, before - svc.cents)
        XCTAssertTrue(host.spoken.contains { $0.contains("Skipping ahead") })
    }

    func testBackgroundCatchUpCompletesService() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-svcbg-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.d.started = true
        app.d.map = "whangarei_home"; app.d.x = 2; app.d.y = 2
        app.d.money = 500
        app.enterWorld()
        let svc = try XCTUnwrap(ServiceCatalogue.service("haircut"))
        app.now = 5000
        app.attendService(svc, appointment: nil)
        XCTAssertTrue(app.stack.last is ServiceScreen)
        // Screen locked for longer than the haircut: on return the
        // wall-clock elapsed completes it instead of corrupting it.
        app.now = 5000 + 901
        app.update(dt: 0.016, now: app.now)
        XCTAssertFalse(app.stack.last is ServiceScreen)
        XCTAssertTrue(host.spoken.contains { $0.contains("Haircut") || $0.contains("haircut") })
    }
}
