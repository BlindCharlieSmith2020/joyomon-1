// SPDX-License-Identifier: GPL-2.0-or-later
// Maunu Kingdom Hall Armstrong Avenue gate/door/foyer alarm (1.4.11).
import XCTest
@testable import ManaCore

final class MaunuGateTests: XCTestCase {
    func testOnlyArmstrongAvenueHallIsGated() {
        XCTAssertTrue(MaunuGate.isArmstrongAvenue(
            name: "Kingdom Hall, 1 Armstrong Avenue",
            what: "the Kingdom Hall of Jehovah's Witnesses at 1 Armstrong Avenue, shared by the Maunu and Onerahi congregations"))
        XCTAssertFalse(MaunuGate.isArmstrongAvenue(name: "Kingdom Hall of Jehovah's Witnesses",
                                                   what: "a Kingdom Hall on another street"))
        XCTAssertFalse(MaunuGate.isArmstrongAvenue(name: "1 Armstrong Avenue",
                                                   what: "a house at 1 Armstrong Avenue"))
        XCTAssertEqual(MaunuGate.code, "1998")
        XCTAssertEqual(MaunuGate.Stage.allCases.count, 3)
    }

    func testCatalogueHapticsAndAliases() {
        for row in MaunuGate.catalogueRows {
            XCTAssertTrue(SoundCatalog.keys.contains(row.key), row.key)
        }
        for name in ["keypad_prompt", "keypad_key", "keypad_clear", "keypad_cancel", "keypad_wrong",
                     "maunu_gate_open", "maunu_door_unlock", "maunu_alarm_disarm"] {
            XCTAssertFalse(HapticPatterns.named(name).isEmpty, name)
            XCTAssertTrue(HapticPatterns.patternNames.contains(name), name)
        }
        XCTAssertEqual(EnhancementKitAliases.byStem["keypad"], "svc_keypad_prompt")
        XCTAssertEqual(EnhancementKitAliases.byStem["kingdom hall combination lock passcode entry requested"],
                       "svc_keypad_prompt")
        XCTAssertEqual(EnhancementKitAliases.byStem["kingdom hall foyer door opened"], "svc_maunu_door_unlock")
    }

    func testKeypadWrongClearBackspaceCancelAndCorrect() {
        let host = MockHost()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-maunu-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.launch()

        var result: Bool?
        let screen = KeypadScreen(app, stage: .gate) { result = $0 }
        app.push(screen)
        XCTAssertTrue(host.sounds.contains("svc_keypad_prompt"))
        XCTAssertTrue(host.spoken.contains { $0.contains("1 Armstrong Avenue") })

        // Wrong code clears itself and stays on the keypad.
        for c in "1234" { screen.key(KeyEvent(.char(c))) }
        XCTAssertNil(result)
        XCTAssertEqual(screen.entered, "")
        XCTAssertTrue(host.sounds.contains("svc_keypad_wrong"))
        XCTAssertTrue(host.haptics.contains("keypad_wrong"))

        // Backspace and clear are spoken.
        screen.key(KeyEvent(.char("1")))
        screen.key(KeyEvent(.backspace))
        XCTAssertEqual(screen.entered, "")
        screen.key(KeyEvent(.char("9")))
        screen.key(KeyEvent(.char("c")))
        XCTAssertEqual(screen.entered, "")
        XCTAssertTrue(host.sounds.contains("svc_keypad_clear"))

        // Correct code by typing: digit sounds, gate sound, success.
        for c in MaunuGate.code { screen.key(KeyEvent(.char(c))) }
        XCTAssertEqual(result, true)
        XCTAssertTrue(host.sounds.contains("svc_keypad_1"))
        XCTAssertTrue(host.sounds.contains("svc_keypad_9"))
        XCTAssertTrue(host.sounds.contains("svc_keypad_8"))
        XCTAssertTrue(host.sounds.contains("svc_maunu_gate_open"))
        XCTAssertTrue(host.haptics.contains("maunu_gate_open"))

        // Cancel steps back without success.
        result = nil
        let door = KeypadScreen(app, stage: .door) { result = $0 }
        app.push(door)
        door.key(KeyEvent(.escape))
        XCTAssertEqual(result, false)
        XCTAssertTrue(host.sounds.contains("svc_keypad_cancel"))
    }
}
