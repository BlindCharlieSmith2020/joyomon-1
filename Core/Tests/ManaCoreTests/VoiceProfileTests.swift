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
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Aunty Huia", playerName: "Charlie"), "aunty")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Busker Manaia", playerName: "Charlie"), "busker")
    }
    func testAutomaticCharacterVoiceNeverInheritsNarrator() {
        let ids = ["ivy", "voice-a", "voice-b", "voice-c", "voice-d", "voice-e", "voice-f", "voice-g", "voice-h"]
        for group in VoiceGroups.all.map(\.id) where group != "narrator" {
            let p = VoiceProfile.automatic(group: group, installedIdentifiers: ids, narratorIdentifier: "ivy")
            XCTAssertTrue(p.isExplicit, group)
            XCTAssertNotEqual(p.identifier, "ivy", group)
        }
    }
    func testDialogueRoutesCharacterLineAndNarratorSeparately() {
        let host = MockHost()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("joyomon-voice-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.d.name = "Charlie"
        app.say("Menu description", true)
        let dialog = DialogScreen(app, [(nil, "Rain falls."), ("Professor Kingi", "Welcome!"), ("Mum", "Have you eaten?")], done: {})
        dialog.onShow()
        dialog.key(KeyEvent(.enter))
        dialog.key(KeyEvent(.enter))
        XCTAssertEqual(host.spokenAs.map(\.group), ["narrator", "professor", "mum"])
        XCTAssertEqual(host.spokenAs.map(\.text), ["Rain falls.", "Welcome!", "Have you eaten?"])
        XCTAssertEqual(app.caption, "Mum: Have you eaten?")
    }
    func testProfileClampsAndSettingsRoundTrip() throws {
        let wild = VoiceProfile(identifier: "x", pitch: 9, rateOffset: 99, volume: 4)
        XCTAssertEqual(wild.pitch, 2); XCTAssertEqual(wild.rateOffset, 10); XCTAssertEqual(wild.volume, 1)
        var s = Settings()
        s.character_voices["nurse"] = VoiceProfile(identifier: "com.example.voice", pitch: 1.2, rateOffset: 2, volume: 0.8)
        let back = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back.character_voices["nurse"]?.identifier, "com.example.voice")
        let fx = VoiceProfile(identifier: "x", effect: "cave", effectAmount: 2)
        XCTAssertEqual(fx.effect, "cave"); XCTAssertEqual(fx.effectAmount, 1)
        XCTAssertEqual(VoiceProfile(effect: "bogus").effect, "none")
        s.character_voices["villain"] = fx
        let fxBack = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(fxBack.character_voices["villain"]?.effect, "cave")
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertTrue(old.character_voices.isEmpty)
    }

    func testMoreThanSixtySlotsIncludingChildren() {
        XCTAssertGreaterThan(VoiceGroups.count, 60)
        let ids = VoiceGroups.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "slot ids must be unique")
        XCTAssertGreaterThanOrEqual(VoiceGroups.childIDs.count, 10)
        for id in VoiceGroups.childIDs {
            XCTAssertTrue(ids.contains(id), id)
            XCTAssertGreaterThan(VoiceGroups.defaultPitch(id), 1.05, "\(id) should start young")
        }
        // The original fifteen keep their ids, so old casting carries over.
        for id in ["narrator", "player", "mum", "nikau", "professor", "tama", "nurse",
                   "shopkeeper", "trainer", "leader", "villain", "child", "elder", "family", "npc"] {
            XCTAssertTrue(ids.contains(id), id)
        }
        for slot in VoiceGroups.all {
            XCTAssertFalse(slot.title.isEmpty, slot.id)
            XCTAssertFalse(slot.sample.isEmpty, slot.id)
        }
    }
    func testChildrenRouteToTheirOwnSlots() {
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Toddler", playerName: "Charlie"), "toddler")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Little girl", playerName: "Charlie"), "young_child")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Girl", playerName: "Charlie"), "child_girl")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Boy", playerName: "Charlie"), "child_boy")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "School pupil", playerName: "Charlie"), "school_child")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Teenage girl", playerName: "Charlie"), "teen_girl")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Teenager", playerName: "Charlie"), "teen_boy")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Aunty Treena", playerName: "Charlie"), "treena")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Uncle Basil", playerName: "Charlie"), "basil")
        XCTAssertEqual(VoiceGroups.group(forSpeaker: "Michael", playerName: "Charlie"), "michael")
    }
    func testAutomaticChildVoiceIsYoungAndNotNarrator() {
        let ids = (0..<70).map { "voice-\($0)" }
        for id in VoiceGroups.childIDs {
            let p = VoiceProfile.automatic(group: id, installedIdentifiers: ids, narratorIdentifier: "voice-0")
            XCTAssertNotEqual(p.identifier, "voice-0", id)
            XCTAssertGreaterThan(p.pitch, 1.05, id)
        }
        // With 60+ installed voices the slots spread across them.
        let chosen = Set(VoiceGroups.all.map {
            VoiceProfile.automatic(group: $0.id, installedIdentifiers: ids, narratorIdentifier: "voice-0").identifier
        })
        XCTAssertGreaterThan(chosen.count, 40)
    }
}
