// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class BuildingSoundTests: XCTestCase {
    func testEveryBuildingKindHasAmbienceActionDoneAndCatalogueSlots() {
        let keys = Set(SoundCatalog.keys)
        for kind in BuildingKind.allCasesForSounds {
            XCTAssertTrue(BuildingSounds.ambience(kind).hasPrefix("amb_"), kind.rawValue)
            XCTAssertFalse(BuildingSounds.action(kind).isEmpty, kind.rawValue)
            XCTAssertTrue(keys.contains(BuildingSounds.ambience(kind)), BuildingSounds.ambience(kind))
            XCTAssertTrue(keys.contains(BuildingSounds.action(kind)), BuildingSounds.action(kind))
            XCTAssertTrue(keys.contains(BuildingSounds.done(kind)), BuildingSounds.done(kind))
            XCTAssertTrue(keys.contains(BuildingSounds.checkIn(kind)), BuildingSounds.checkIn(kind))
            XCTAssertTrue(keys.contains(BuildingSounds.detail(kind)), BuildingSounds.detail(kind))
        }
        XCTAssertEqual(BuildingSounds.action(.cafe), "svc_cafe_steam")
        XCTAssertEqual(BuildingSounds.ambience(.sports), "amb_gym")
        XCTAssertEqual(BuildingSounds.action(.sports), "svc_gym_whistle")
        XCTAssertEqual(BuildingSounds.action(.shop), "shop_till")
        XCTAssertEqual(BuildingSounds.ambience(.health), "amb_clinic")
    }
    func testServiceKindRouting() {
        func svc(_ id: String, _ name: String, _ place: String) -> GameService {
            GameService(id: id, name: name, place: place, category: "Test", cents: 0, minutes: 10,
                        desc: "", outcome: "", access: "", mood: 0, energy: 0, hygiene: 0)
        }
        XCTAssertEqual(BuildingSounds.kind(forService: svc("chemist_bp", "Blood pressure", "Chemist Warehouse")), .pharmacy)
        XCTAssertEqual(BuildingSounds.kind(forService: svc("cafe_catering", "Café table", "the café")), .cafe)
        XCTAssertEqual(BuildingSounds.kind(forService: svc("clinic_groom_care", "Team check", "the Joyomon Clinic")), .health)
        XCTAssertEqual(BuildingSounds.kind(forService: svc("tai", "Massage", "Tai Massage")), .massage)
    }

    func testRealisticServiceTimingAndStages() throws {
        // Charlie's real-world durations: haircut 15, massage an hour,
        // dental work nearly an hour, in catalogue and building services.
        XCTAssertEqual(ServiceCatalogue.service("haircut")?.minutes, 15)
        XCTAssertEqual(ServiceCatalogue.service("tai_massage_60")?.minutes, 60)
        XCTAssertEqual(ServiceCatalogue.service("dentist_check")?.minutes, 55)
        XCTAssertEqual(ServiceCatalogue.service("hosp_dental")?.minutes, 55)
        XCTAssertEqual(Buildings.services(kind: .hair, place: "Test salon").first?.minutes, 15)
        XCTAssertEqual(Buildings.services(kind: .massage, place: "Test massage")[1].minutes, 60)
        XCTAssertEqual(Buildings.services(kind: .dental, place: "Test dental").map(\.minutes), [55, 55, 45])
        // Full real time services: 1 real minute per game minute, no cap.
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 2, timing: "realistic"), 120)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 15, timing: "realistic"), 900)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 55, timing: "realistic"), 3300)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "realistic"), 3600)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 240, timing: "realistic"), 14400)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "quick"), 15)
        XCTAssertEqual(BuildingSounds.serviceSeconds(gameMinutes: 60, timing: "instant"), 0)
        let svc = ServiceCatalogue.service("tai_massage_60")!
        let plan = BuildingSounds.servicePlan(svc, kind: .massage, timing: "realistic")
        XCTAssertEqual(plan.seconds, 3600)
        XCTAssertEqual(plan.stages.count, 17)
        XCTAssertEqual(plan.stages.first?.sound, "svc_massage_checkin")
        XCTAssertTrue(plan.stages.contains { $0.sound == "svc_massage_calm" })
        XCTAssertTrue(plan.stages.allSatisfy { !$0.narration.isEmpty })
        XCTAssertEqual(plan.stages.map(\.fraction), plan.stages.map(\.fraction).sorted())
        // Old saves get realistic timing; a chosen timing round-trips.
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertEqual(old.service_timing, "realistic")
        var chosen = Settings(); chosen.service_timing = "quick"
        let back = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(chosen))
        XCTAssertEqual(back.service_timing, "quick")
    }

    func testServiceScreenProgressSoundsAndSkip() {
        let host = MockHost()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-svc-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.launch()
        app.d.money = 500
        let svc = ServiceCatalogue.service("tai_massage_60")!
        app.attendService(svc, appointment: nil)
        let screen = app.stack.last as? ServiceScreen
        XCTAssertNotNil(screen)
        XCTAssertTrue(host.ambienceKeys.contains("amb_massage"))
        XCTAssertTrue(host.sounds.contains("svc_massage_checkin"))
        screen?.update(1800)
        XCTAssertEqual(screen?.percent, 50)
        XCTAssertTrue(host.spoken.contains { $0.contains("percent") })
        XCTAssertTrue(host.sounds.contains { $0.hasPrefix("svc_massage") })
        let before = app.d.totalMoneyCents
        screen?.key(KeyEvent(.enter))
        XCTAssertFalse(app.stack.last is ServiceScreen)
        XCTAssertEqual(app.d.totalMoneyCents, before - svc.cents)
        XCTAssertTrue(host.spoken.contains { $0.contains("Skipping ahead") })
        XCTAssertTrue(host.sounds.contains("svc_done_massage"))
    }
}

extension BuildingSoundTests {
    func testDailyLifeDurationsStagesAndSkip() {
        XCTAssertEqual(DailyLife.foodMinutes(id: "fish_chips", hunger: 65), 25)
        XCTAssertEqual(DailyLife.foodMinutes(id: "pie", hunger: 45), 15)
        XCTAssertEqual(DailyLife.foodMinutes(id: "afghan", hunger: 15), 5)
        XCTAssertEqual(DailyLife.drinkMinutes(id: "water_bottle"), 5)
        XCTAssertEqual(DailyLife.drinkMinutes(id: "flat_white"), 15)
        XCTAssertEqual(DailyLife.drinkMinutes(id: "lp"), 10)
        XCTAssertEqual(DailyLife.showerPlan.minutes, 15)
        XCTAssertEqual(DailyLife.showerPlan.seconds(timing: "realistic"), 900)
        XCTAssertEqual(DailyLife.showerPlan.seconds(timing: "quick"), 4)
        XCTAssertEqual(DailyLife.showerPlan.seconds(timing: "instant"), 0)
        XCTAssertEqual(DailyLife.showerPlan.stages.map(\.sound),
                       ["shower_on", "water_temp", "shampoo", "scrub", "rinse", "towel"])
        let eat = DailyLife.eating(name: "pie", minutes: 15)
        XCTAssertEqual(eat.stages.map(\.fraction), eat.stages.map(\.fraction).sorted())
        XCTAssertTrue(eat.stages.allSatisfy { !$0.narration.isEmpty && !$0.sound.isEmpty && !$0.haptic.isEmpty })

        // The shower scene runs staged, reports progress, and Enter skips
        // to the outcome: clean, 15 game minutes passed.
        let host = MockHost()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-life-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.launch()
        app.d.needs.hygiene = 20
        let before = app.d.minutes
        app.startActivity(Activities.shower)
        let screen = app.stack.last as? DailyLifeScreen
        XCTAssertNotNil(screen)
        XCTAssertTrue(host.sounds.contains("shower_on"))
        screen?.update(7.5 * 60)  // halfway through the 15-real-minute shower
        XCTAssertEqual(screen?.percent, 50)
        XCTAssertTrue(host.sounds.contains("scrub"))
        screen?.key(KeyEvent(.enter))
        XCTAssertFalse(app.stack.last is DailyLifeScreen)
        XCTAssertEqual(app.d.needs.hygiene, 100)
        XCTAssertEqual(app.d.minutes, before + 15)
        XCTAssertTrue(host.spoken.contains { $0.contains("Skipping ahead") })
        XCTAssertTrue(host.spoken.contains { $0.contains("squeaky clean") })
    }
}
