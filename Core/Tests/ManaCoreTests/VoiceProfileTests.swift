// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class VoiceProfileTests: XCTestCase {
    func testSpeakerRouting() {
        XCTAssertEqual(VoiceGroups.group(forSpeaker: nil, playerName: "Charlie"), "narrator")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Charlie", playerName: "Charlie"), "player")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Mum", playerName: "Charlie"), "mum")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Nikau", playerName: "Charlie"), "nikau")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Professor Kingi", playerName: "Charlie"), "professor")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Nurse Ana", playerName: "Charlie"), "nurse")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "District nurse Mere", playerName: "Charlie"), "nurse")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Shopkeeper", playerName: "Charlie"), "shopkeeper")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Ranger Kiri", playerName: "Charlie"), "trainer")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Gym Leader Hēmi", playerName: "Charlie"), "leader")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Victor Thorne", playerName: "Charlie"), "villain")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Kid", playerName: "Charlie"), "child")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Aunty Huia", playerName: "Charlie"), "elder")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Busker Manaia", playerName: "Charlie"), "npc")
    }
    func testProfileClampsAndSettingsRoundTrip() throws {
        let wild = VoiceProfile(identifier: "x", pitch: 9, rateOffset: 99, volume: 4)
        XCTAssertEqual(wild.pitch, 2); XCTAssertEqual(wild.rateOffset, 10); XCTAssertEqual(wild.volume, 1)
        var s = Settings()
        s.character_voices["nurse"] = VoiceProfile(identifier: "com.example.voice", pitch: 1.2, rateOffset: 2, volume: 0.8)
        let back = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back.character_voices["nurse"]?.identifier, "com.example.voice")
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertTrue(old.character_voices.isEmpty)
    }
}
