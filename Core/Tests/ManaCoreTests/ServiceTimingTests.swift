// SPDX-License-Identifier: GPL-2.0-or-later
// Full real time services: 1 real minute per game minute, services only.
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

    func testQuickInstantAndOtherActivitiesUnchanged() {
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "quick"), 15)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 15, timing: "quick"), 4)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "instant"), 0)
        // Eating/showering/travel plans keep the gentler realistic scale.
        XCTAssertEqual(DailyLife.eating(name: "pie", minutes: 15).seconds(timing: "realistic"), 15)
        XCTAssertEqual(DailyLife.showerPlan.seconds(timing: "realistic"), 15)
        XCTAssertEqual(DailyLife.drinking(name: "tea", minutes: 10).seconds(timing: "realistic"), 10)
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
