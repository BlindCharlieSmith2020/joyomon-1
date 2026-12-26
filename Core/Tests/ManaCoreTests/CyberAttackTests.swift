import XCTest
@testable import ManaCore

final class CyberAttackTests: XCTestCase {
    func testTriggerOnlyPerSettingOrDrill() {
        var rng = RNG(seed: 5)
        for _ in 0..<200 { XCTAssertFalse(CyberAttack.shouldTrigger(setting: "off", rng: &rng, drill: false)) }
        XCTAssertTrue(CyberAttack.shouldTrigger(setting: "off", rng: &rng, drill: true))
        XCTAssertTrue(CyberAttack.opening(intensity: "ultra").contains("Hot phone"))
        XCTAssertFalse(CyberAttack.opening(intensity: "ultra").contains("Ultra detail"))
        XCTAssertTrue(CyberAttack.opening(intensity: "gentle").contains("not helpless"))
    }

    func testRecoveryNoPermanentLossesAndPersistence() throws {
        let choices = CyberAttack.choices.map(\.0).joined(separator: " ")
        for expected in ["Disconnect Wi-Fi", "Restart", "backups", "One NZ", "Michael", "offline sanity list", "neighbours", "Pray"] {
            XCTAssertTrue(choices.contains(expected), expected)
        }
        XCTAssertTrue(CyberAttack.recoveryText.contains("No money lost"))
        XCTAssertTrue(CyberAttack.recoveryText.contains("no saves lost"))

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-cyber-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: MockHost())
        app.instant = true; app.d.started = true; app.d.money = 42; app.d.add("pie", 2); app.enterWorld()
        XCTAssertEqual(app.set.cyber_attack_events, "rare")
        app.set.cyber_attack_events = "off"
        let data = try JSONEncoder().encode(app.set)
        XCTAssertEqual(try JSONDecoder().decode(Settings.self, from: data).cyber_attack_events, "off")
        XCTAssertEqual(try JSONDecoder().decode(Settings.self, from: Data("{}".utf8)).cyber_attack_events, "rare")
        app.cyberAttackDrill()
        XCTAssertEqual(app.d.money, 42)
        XCTAssertEqual(app.d.count("pie"), 2)
    }
}
