import XCTest
@testable import ManaCore

final class MassiveUpdateTests: XCTestCase {
    func testVersion() {
        XCTAssertEqual(APP_VERSION, "1.4.17")
        XCTAssertEqual(APP_BUILD, 36)
    }

    func testOldSaveDecodesWithMassiveDefaults() throws {
        let json = #"{"name":"Charlie","team":[],"protectedPeople":[]}"#
        let d = try JSONDecoder().decode(SaveData.self, from: Data(json.utf8))
        XCTAssertTrue(d.pets.isEmpty)
        XCTAssertEqual(d.villainStates.count, 4)
        XCTAssertTrue(d.voiceChatTranscript.isEmpty)
    }

    func testNZSpeciesBattlesThroughDex() {
        let sp = Dex.get("nz0")
        XCTAssertEqual(sp.key, "nz0")
        var rng = RNG(seed: 7)
        let c = Creature(species: "nz53999", level: 50, rng: &rng)
        XCTAssertEqual(c.sp.key, "nz53999")
        XCTAssertGreaterThan(c.maxHP, 0)
        XCTAssertFalse(c.moves.isEmpty)
    }

    func testMassiveSoundsCatalogued() {
        let keys = Set(SoundCatalog.keys)
        for key in ["mus_villain_cyber", "mus_villain_mind", "mus_silence", "mus_kindness",
                    "cyber_attack", "mind_motif", "gorse_alarm", "silence_stolen",
                    "pet_feed", "pet_warn", "svc_pet_adopt", "svc_voice_chat"] {
            XCTAssertTrue(keys.contains(key), key)
        }
        XCTAssertFalse(Settings().duck_speech)
    }

    func testSaveRoundTripPetsVillainsChat() throws {
        var d = SaveData()
        d.pets = [PetShelter.catalogue[0].adopt(id: "p1", name: "Buddy", adoptedDay: 1)]
        d.villainStates[0].recordGruntDefeated()
        d.voiceChatTranscript = VoiceChat.exchange(for: "hello", context: VoiceChatContext())
        let back = try JSONDecoder().decode(SaveData.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.pets.first?.name, "Buddy")
        XCTAssertEqual(back.villainStates[0].gruntsDefeated, 1)
        XCTAssertEqual(back.voiceChatTranscript.count, 2)
    }
}
