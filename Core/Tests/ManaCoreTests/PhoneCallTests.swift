import XCTest
@testable import ManaCore

final class PhoneCallTests: XCTestCase {
    func testDialKnownContactAndExtensionHandling() {
        // Fictional in-game contact number from PhoneContacts.
        let mum = PhoneContacts.get("mum")
        XCTAssertEqual(PhoneDial.outcome(dialled: mum.number), .contact(mum))
        XCTAssertEqual(PhoneDial.outcome(dialled: PhoneDial.digitsOnly(mum.number)), .contact(mum))
        // Named supplied-number contacts exist by name, whatever the values.
        XCTAssertTrue(PhoneDial.allContacts.contains { $0.name == "Raumanga Medical Centre" })
        XCTAssertTrue(PhoneDial.allContacts.contains { $0.name == "District Nurses" })
        XCTAssertTrue(PhoneDial.allContacts.contains { $0.name == "My own mobile" })
        // Own number gives own voicemail (test value only, not a supplied number).
        XCTAssertEqual(PhoneDial.outcome(dialled: "021 555 9999", ownNumber: "0215559999"), .ownVoicemail)
    }

    func testUnknownNumberOutcomesAreRealistic() {
        var outcomes: Set<String> = []
        for n in 0..<40 {
            switch PhoneDial.outcome(dialled: "09 555 02\(n)") {
            case .voicemail: outcomes.insert("voicemail")
            case .wrongNumber: outcomes.insert("wrong")
            case .busy: outcomes.insert("busy")
            case .disconnected: outcomes.insert("disconnected")
            case .ringingNoAnswer: outcomes.insert("ringing")
            default: XCTFail("unknown number connected")
            }
        }
        XCTAssertGreaterThanOrEqual(outcomes.count, 4)
        XCTAssertEqual(PhoneDial.outcome(dialled: ""), .disconnected)
    }

    func testIncomingCallFromAnyoneAndFrequencySetting() throws {
        XCTAssertGreaterThanOrEqual(PhoneDial.callerPool.count, 15)
        for name in ["Michael", "Chemist Warehouse", "Whangārei Hospital", "District Nurses", "Kingdom Hall brothers and sisters", "NorthAble Lynkz", "One NZ"] {
            XCTAssertTrue(PhoneDial.callerPool.contains(name), name)
        }
        var rng = RNG(seed: 11)
        XCTAssertTrue(PhoneDial.callerPool.contains(PhoneDial.caller(rng: &rng)))

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-phone-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: MockHost())
        app.instant = true; app.d.started = true; app.enterWorld()
        XCTAssertEqual(app.set.incoming_call_frequency, "normal")
        app.set.incoming_call_frequency = "chatty"
        let data = try JSONEncoder().encode(app.set)
        XCTAssertEqual(try JSONDecoder().decode(Settings.self, from: data).incoming_call_frequency, "chatty")
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertEqual(old.incoming_call_frequency, "normal")
        app.incomingCall(from: "a friendly neighbour")
        app.d.missedCalls.append("Day 1: missed call from a friendly neighbour")
        app.d.voicemails.append("Day 1, a friendly neighbour: Kia ora Charlie.")
        XCTAssertTrue(app.recentCallsText().contains("friendly neighbour"))
        XCTAssertTrue(app.voicemailText().contains("Kia ora"))
    }
}
