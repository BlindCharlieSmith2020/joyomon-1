// SPDX-License-Identifier: GPL-2.0-or-later
// Voice chat: deterministic character replies, context use, suggested
// prompts, transcript coding, and permission/error wording. Pure Core —
// no Speech or AVFoundation anywhere near these tests.
import XCTest
@testable import ManaCore

final class VoiceChatTests: XCTestCase {
    private var context: VoiceChatContext {
        VoiceChatContext(characterName: "Charlie",
                         location: "the kitchen at home in Whangārei",
                         partyNames: ["Pīwakawaka", "Tui"],
                         petNames: ["Akira", "Nala"],
                         protectedCount: 3,
                         villainSummary: "The Gorse Syndicate was last seen bothering the seals at Kaikōura.",
                         kindness: "Warning, altruism detected: warm-hearted people everywhere.")
    }

    // MARK: Topics

    func testEncouragementSadAndWorry() {
        for input in ["I need some encouragement", "cheer me up", "I've had a hard day"] {
            XCTAssertEqual(VoiceChat.topic(for: input, context: context), .encouragement, input)
        }
        let sad = VoiceChat.reply(to: "I'm feeling sad and lonely", context: context)
        XCTAssertTrue(sad.contains("not alone"), sad)
        XCTAssertTrue(sad.contains("Charlie"), sad)
        let worried = VoiceChat.reply(to: "I'm worried and anxious", context: context)
        XCTAssertTrue(worried.contains("one small step") || worried.contains("One small step"), worried)
        // Feelings beat greeting: "hi, I'm sad" is comforted, not just greeted.
        XCTAssertEqual(VoiceChat.topic(for: "Hi, I'm sad", context: context), .encouragement)
    }

    func testKindnessAndProtected() {
        let reply = VoiceChat.reply(to: "Who is protected?", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "Who is protected?", context: context), .kindness)
        XCTAssertTrue(reply.contains("3 people"), reply)
        XCTAssertTrue(reply.contains("To be protected people"), reply)
        XCTAssertTrue(reply.contains("altruism detected"), reply)   // context kindness flavour
        let empty = VoiceChat.reply(to: "Tell me about kindness",
                                    context: VoiceChatContext(protectedCount: 0))
        XCTAssertTrue(empty.contains("Nobody is on the To be protected people list yet"), empty)
        XCTAssertTrue(empty.contains("nobody is ever labelled unkind"), empty)
        let one = VoiceChat.reply(to: "kindness detector",
                                  context: VoiceChatContext(protectedCount: 1))
        XCTAssertTrue(one.contains("1 person"), one)
    }

    func testPets() {
        let reply = VoiceChat.reply(to: "How are Akira and Nala?", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "How are the pets?", context: context), .pets)
        XCTAssertTrue(reply.contains("Akira and Nala"), reply)
        // A pet named in the context matches even without the word "pet".
        let custom = VoiceChatContext(petNames: ["Biscuit"])
        XCTAssertEqual(VoiceChat.topic(for: "Where is Biscuit?", context: custom), .pets)
        XCTAssertTrue(VoiceChat.reply(to: "Where is Biscuit?", context: custom).contains("Biscuit"))
        let none = VoiceChat.reply(to: "Tell me about the pets",
                                   context: VoiceChatContext(petNames: []))
        XCTAssertTrue(none.contains("No pets"), none)
    }

    func testPartyAndBattle() {
        let party = VoiceChat.reply(to: "How is my party doing?", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "How is my party doing?", context: context), .partyBattle)
        XCTAssertTrue(party.contains("Pīwakawaka and Tui"), party)
        // A party member named in the context matches by name.
        XCTAssertEqual(VoiceChat.topic(for: "Is Pīwakawaka okay?", context: context), .partyBattle)
        let battle = VoiceChat.reply(to: "Are we ready for a gym battle?", context: context)
        XCTAssertTrue(battle.contains("Badges"), battle)
        let tama = VoiceChat.reply(to: "What about Tama?", context: context)
        XCTAssertTrue(tama.contains("rival"), tama)
        let empty = VoiceChat.reply(to: "How is the team?",
                                    context: VoiceChatContext(partyNames: []))
        XCTAssertTrue(empty.contains("first Joyomon"), empty)
    }

    func testWhereAndLocation() {
        let reply = VoiceChat.reply(to: "Where are we?", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "Where are we?", context: context), .location)
        XCTAssertTrue(reply.contains("the kitchen at home in Whangārei"), reply)
        XCTAssertEqual(VoiceChat.topic(for: "I'm lost", context: context), .location)
        // Specific subjects beat geography.
        XCTAssertEqual(VoiceChat.topic(for: "Where are the villains?", context: context), .villains)
    }

    func testVillainsEachNamedAndFaction() {
        let faction = VoiceChat.reply(to: "Tell me about the villains", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "Tell me about the villains", context: context), .villains)
        XCTAssertTrue(faction.contains("bothering the seals at Kaikōura"), faction)  // villainSummary
        XCTAssertTrue(faction.contains("Victor Thorne"), faction)
        XCTAssertTrue(VoiceChat.reply(to: "Who is Victor Thorne?", context: context)
            .contains("boss of the Gorse Syndicate"))
        XCTAssertTrue(VoiceChat.reply(to: "What about Grant Marsh?", context: context)
            .contains("Grant Marsh"))
        XCTAssertTrue(VoiceChat.reply(to: "And Stacey Vane?", context: context)
            .contains("Stacey Vane"))
        XCTAssertTrue(VoiceChat.reply(to: "Tell me about the Gorse grunts", context: context)
            .contains("grunts"))
        // No summary supplied: the built-in faction description is used.
        let bare = VoiceChat.reply(to: "villains", context: VoiceChatContext(villainSummary: ""))
        XCTAssertTrue(bare.contains("Gorse Syndicate is the villain faction"), bare)
    }

    func testOptislim() {
        let reply = VoiceChat.reply(to: "Tell me about Optislim", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "Tell me about Optislim", context: context), .optislim)
        XCTAssertTrue(reply.contains("Chemist Warehouse"), reply)
        XCTAssertTrue(reply.contains("Michael"), reply)
        XCTAssertTrue(reply.contains("nicer than a McDonald's shake"), reply)
        XCTAssertEqual(VoiceChat.topic(for: "I want a shake", context: context), .optislim)
    }

    func testMusicAndSoundfonts() {
        let reply = VoiceChat.reply(to: "Talk about music and soundfonts", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "Talk about music and soundfonts", context: context), .music)
        XCTAssertTrue(reply.contains("Soundfonts are the best"), reply)
        XCTAssertTrue(reply.contains("MIDI"), reply)
        XCTAssertTrue(reply.contains("No ducking"), reply)
    }

    func testHelloAndFallback() {
        let hello = VoiceChat.reply(to: "Hello!", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "Kia ora", context: context), .greeting)
        XCTAssertTrue(hello.contains("Charlie"), hello)
        XCTAssertTrue(hello.contains("Whangārei"), hello)
        // Word boundaries: "hi" inside another word is not a greeting.
        XCTAssertEqual(VoiceChat.topic(for: "This chimichanga is puzzling", context: context), .fallback)
        let fallback = VoiceChat.reply(to: "Explain quantum turnips", context: context)
        XCTAssertEqual(VoiceChat.topic(for: "Explain quantum turnips", context: context), .fallback)
        XCTAssertFalse(fallback.isEmpty)
        let empty = VoiceChat.reply(to: "   ", context: context)
        XCTAssertTrue(empty.contains("I'm listening"), empty)
    }

    // MARK: Context, determinism, prompts

    func testCharacterNameParameterAndDefaults() {
        // Default matches SaveData.name's default.
        XCTAssertEqual(VoiceChatContext().characterName, "Charlie")
        XCTAssertEqual(SaveData().name, VoiceChatContext().characterName)
        let renamed = VoiceChatContext(characterName: "Aroha", location: "Rotorua")
        XCTAssertTrue(VoiceChat.reply(to: "Hello", context: renamed).contains("Aroha"))
        XCTAssertTrue(VoiceChat.greeting(context: renamed).contains("Rotorua"))
        // Blank names/locations and negative counts are made safe.
        let blank = VoiceChatContext(characterName: "  ", location: "",
                                     partyNames: ["", " Tui "], petNames: [],
                                     protectedCount: -2)
        XCTAssertEqual(blank.displayName, "Charlie")
        XCTAssertEqual(blank.protectedCount, 0)
        XCTAssertEqual(blank.partyNames, ["Tui"])
        XCTAssertFalse(VoiceChat.reply(to: "Where are we?", context: blank).isEmpty)
    }

    func testDeterministicReplies() {
        for input in ["I need some encouragement", "Explain quantum turnips", "Hello",
                      "Who is protected?", "Tell me about the villains"] {
            XCTAssertEqual(VoiceChat.reply(to: input, context: context),
                           VoiceChat.reply(to: input, context: context), input)
            XCTAssertEqual(VoiceChat.response(to: input, context: context),
                           VoiceChat.response(to: input, context: context), input)
        }
    }

    func testSuggestedPromptsAreContextAwareAndAnswerable() {
        let prompts = VoiceChat.suggestedPrompts(context: context)
        XCTAssertEqual(prompts.count, 8)
        XCTAssertTrue(prompts.contains("How are Akira and Nala?"), "\(prompts)")
        // Every suggested prompt lands on a real topic, never the fallback.
        for prompt in prompts {
            XCTAssertNotEqual(VoiceChat.topic(for: prompt, context: context), .fallback, prompt)
        }
        let noPets = VoiceChat.suggestedPrompts(context: VoiceChatContext(petNames: []))
        XCTAssertTrue(noPets.contains("Tell me about the pets"))
        let response = VoiceChat.response(to: "Hello", context: context)
        XCTAssertEqual(response.topic, .greeting)
        XCTAssertEqual(response.suggestedPrompts, prompts)
    }

    func testContextAndTranscriptCodableRoundTrip() throws {
        let encoder = JSONEncoder(), decoder = JSONDecoder()
        let decodedContext = try decoder.decode(VoiceChatContext.self,
                                                from: encoder.encode(context))
        XCTAssertEqual(decodedContext, context)

        let exchange = VoiceChat.exchange(for: "Where are we?", context: context,
                                          idPrefix: "chat1", timeText: "Day 3, 9:15 am")
        XCTAssertEqual(exchange.count, 2)
        XCTAssertEqual(exchange[0].speaker, .player)
        XCTAssertEqual(exchange[0].id, "chat1-player")
        XCTAssertEqual(exchange[1].speaker, .character)
        XCTAssertEqual(exchange[1].topic, .location)
        XCTAssertTrue(exchange[1].text.contains("Whangārei"))
        let decoded = try decoder.decode([VoiceChatTranscriptEntry].self,
                                         from: encoder.encode(exchange))
        XCTAssertEqual(decoded, exchange)
    }

    // MARK: Permission and error wording

    func testPermissionMessages() {
        XCTAssertTrue(VoiceChat.microphoneDeniedMessage.contains("Settings"))
        XCTAssertTrue(VoiceChat.microphoneDeniedMessage.contains("Microphone"))
        XCTAssertTrue(VoiceChat.microphoneDeniedMessage.contains("Nothing was recorded"))
        XCTAssertTrue(VoiceChat.microphoneUnavailableMessage.contains("not available"))
        XCTAssertTrue(VoiceChat.microphoneUnavailableMessage.contains("type"))
        XCTAssertTrue(VoiceChat.speechRecognitionDeniedMessage.contains("Speech Recognition"))
        XCTAssertTrue(VoiceChat.speechRecognitionDeniedMessage.contains("Nothing was sent anywhere"))
        XCTAssertTrue(VoiceChat.speechRecognitionUnavailableMessage.contains("not available"))
        XCTAssertTrue(VoiceChat.speechRecognitionUnavailableMessage.contains("will not send your voice to the cloud"))
        // Every issue has a distinct, non-empty message, and the constants match.
        let messages = VoiceChatPermissionIssue.allCases.map { VoiceChat.message(for: $0) }
        XCTAssertEqual(Set(messages).count, VoiceChatPermissionIssue.allCases.count)
        XCTAssertTrue(messages.allSatisfy { !$0.isEmpty })
        XCTAssertEqual(VoiceChat.message(for: .microphoneDenied), VoiceChat.microphoneDeniedMessage)
        XCTAssertEqual(VoiceChat.message(for: .speechRecognitionUnavailable),
                       VoiceChat.speechRecognitionUnavailableMessage)
    }

    func testOnDeviceNoCloudNoCloningNotes() {
        XCTAssertTrue(VoiceChat.onDeviceNote.contains("on this device"))
        XCTAssertTrue(VoiceChat.onDeviceNote.contains("nothing you say is sent to the cloud"))
        XCTAssertTrue(VoiceChat.onDeviceNote.contains("no voice cloning"))
        XCTAssertTrue(VoiceChat.noCloudOrCloningNote.contains("No cloud"))
        XCTAssertTrue(VoiceChat.noCloudOrCloningNote.contains("no voice cloning"))
        XCTAssertTrue(VoiceChat.noCloudOrCloningNote.contains("type"))
    }
}
