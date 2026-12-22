// SPDX-License-Identifier: GPL-2.0-or-later
// Voice chat with your character: pure, deterministic reply logic.
// No Speech or AVFoundation here — the app layer owns the microphone and
// recogniser, hands this code the recognised (or typed) text, and speaks
// the reply back. That keeps every reply Linux-testable and identical on
// every device: same words in, same words out, no cloud, no voice cloning.
import Foundation

/// Everything a reply is allowed to know about the current game.
/// The app builds this from the save: `characterName` is `SaveData.name`
/// (which itself defaults to "Charlie"), `location` is the current map's
/// name, `partyNames` the team's names, `petNames` the household pets,
/// `protectedCount` the size of the "To be protected people" list,
/// `villainSummary` where the story stands with the villains, and
/// `kindness` the latest Kindness Detector flavour text, if any.
public struct VoiceChatContext: Codable, Equatable {
    public var characterName: String
    public var location: String
    public var partyNames: [String]
    public var petNames: [String]
    public var protectedCount: Int
    public var villainSummary: String
    public var kindness: String

    public init(characterName: String = "Charlie",
                location: String = "home in Whangārei",
                partyNames: [String] = [],
                petNames: [String] = ["Akira", "Nala"],
                protectedCount: Int = 0,
                villainSummary: String = "The Gorse Syndicate is still out there making trouble, and we are the ones who keep stopping them.",
                kindness: String = "") {
        self.characterName = characterName.trimmingCharacters(in: .whitespacesAndNewlines)
        self.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        self.partyNames = partyNames.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        self.petNames = petNames.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        self.protectedCount = max(0, protectedCount)
        self.villainSummary = villainSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        self.kindness = kindness.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The name replies use, even if a save somehow has it blank.
    public var displayName: String { characterName.isEmpty ? "Charlie" : characterName }
    public var displayLocation: String { location.isEmpty ? "somewhere in Aotearoa" : location }
}

public enum VoiceChatTopic: String, Codable, Equatable, CaseIterable {
    case encouragement
    case kindness
    case pets
    case partyBattle
    case location
    case villains
    case optislim
    case music
    case greeting
    case fallback
}

/// A reply plus the topic it matched and prompts worth offering next,
/// for a UI that wants more than the spoken text.
public struct VoiceChatReply: Codable, Equatable {
    public var text: String
    public var topic: VoiceChatTopic
    public var suggestedPrompts: [String]
    public init(text: String, topic: VoiceChatTopic, suggestedPrompts: [String]) {
        self.text = text; self.topic = topic; self.suggestedPrompts = suggestedPrompts
    }
}

/// One line of a saved voice-chat transcript. `timeText` is display text
/// supplied by the app (for example the in-game clock), never a raw date,
/// so transcripts stay deterministic and easy to read aloud.
public struct VoiceChatTranscriptEntry: Codable, Equatable, Identifiable {
    public enum Speaker: String, Codable, Equatable, CaseIterable {
        case player
        case character
        case system
    }
    public var id: String
    public var speaker: Speaker
    public var text: String
    public var topic: VoiceChatTopic?
    public var timeText: String
    public init(id: String = "", speaker: Speaker, text: String,
                topic: VoiceChatTopic? = nil, timeText: String = "") {
        self.id = id; self.speaker = speaker; self.text = text
        self.topic = topic; self.timeText = timeText
    }
}

/// Why voice input could not start or continue. The app maps its
/// Speech/AVFoundation authorisation states onto these; Core owns the
/// exact words spoken to the player.
public enum VoiceChatPermissionIssue: String, Codable, Equatable, CaseIterable {
    case microphoneDenied
    case microphoneUnavailable
    case speechRecognitionDenied
    case speechRecognitionUnavailable
}

public enum VoiceChat {
    // MARK: - Privacy and permission wording

    /// Shown/spoken before the first listen, and whenever asked.
    public static let onDeviceNote =
        "Voice chat listens on this device. Your words are recognised on the device, " +
        "your reply is worked out right here in the game, and nothing you say is sent to the cloud. " +
        "There is no voice cloning: your character answers in the voice you already chose in Settings."
    public static let noCloudOrCloningNote =
        "No cloud, no accounts, no voice cloning. If on-device speech recognition is not available, " +
        "Joyomon will not send your voice anywhere to make up for it — you can type, or tap a suggested prompt instead."

    public static func message(for issue: VoiceChatPermissionIssue) -> String {
        switch issue {
        case .microphoneDenied:
            return "I can't hear you yet, because microphone access is turned off for Joyomon. " +
                "To allow it, open Settings, then Joyomon, then Microphone, and turn it on. " +
                "Nothing was recorded. You can also type to me, or choose a suggested prompt."
        case .microphoneUnavailable:
            return "The microphone is not available right now, so I can't listen. " +
                "Another app may be using it, or a headset may have taken over. " +
                "Nothing was recorded. You can type to me, or choose a suggested prompt, and try voice again in a moment."
        case .speechRecognitionDenied:
            return "I can reach the microphone, but speech recognition is turned off for Joyomon, so I can't turn your voice into words. " +
                "To allow it, open Settings, then Joyomon, then Speech Recognition, and turn it on. " +
                "Nothing was sent anywhere. You can also type to me, or choose a suggested prompt."
        case .speechRecognitionUnavailable:
            return "Speech recognition is not available on this device right now, so I can't turn your voice into words. " +
                "Joyomon will not send your voice to the cloud instead. " +
                "You can type to me, or choose a suggested prompt, and try voice again later."
        }
    }

    public static let microphoneDeniedMessage = message(for: .microphoneDenied)
    public static let microphoneUnavailableMessage = message(for: .microphoneUnavailable)
    public static let speechRecognitionDeniedMessage = message(for: .speechRecognitionDenied)
    public static let speechRecognitionUnavailableMessage = message(for: .speechRecognitionUnavailable)

    // MARK: - Prompts and greeting

    public static func suggestedPrompts(context: VoiceChatContext = VoiceChatContext()) -> [String] {
        let pets = context.petNames.isEmpty
            ? "Tell me about the pets"
            : "How are \(list(context.petNames))?"
        return [
            "I need some encouragement",
            "Where are we?",
            "How is my party doing?",
            pets,
            "Who is protected?",
            "Tell me about the villains",
            "Tell me about Optislim",
            "Talk about music and soundfonts",
        ]
    }

    public static func greeting(context: VoiceChatContext = VoiceChatContext()) -> String {
        "Kia ora! It's \(context.displayName). We're at \(context.displayLocation). " +
        "Talk to me about encouragement, where we are, the party, the pets, kindness, the villains, Optislim, or music and soundfonts."
    }

    // MARK: - Replies

    /// The spoken reply text for recognised or typed input.
    public static func reply(to input: String, context: VoiceChatContext = VoiceChatContext()) -> String {
        response(to: input, context: context).text
    }

    /// The reply with its matched topic and follow-up prompts.
    public static func response(to input: String, context: VoiceChatContext = VoiceChatContext()) -> VoiceChatReply {
        let topic = topic(for: input, context: context)
        return VoiceChatReply(text: text(for: topic, input: input, context: context),
                              topic: topic,
                              suggestedPrompts: suggestedPrompts(context: context))
    }

    /// A player line and the character's answer, ready to save or read back.
    public static func exchange(for input: String, context: VoiceChatContext = VoiceChatContext(),
                                idPrefix: String = "", timeText: String = "") -> [VoiceChatTranscriptEntry] {
        let r = response(to: input, context: context)
        return [
            VoiceChatTranscriptEntry(id: idPrefix.isEmpty ? "" : idPrefix + "-player",
                                     speaker: .player, text: input, topic: r.topic, timeText: timeText),
            VoiceChatTranscriptEntry(id: idPrefix.isEmpty ? "" : idPrefix + "-character",
                                     speaker: .character, text: r.text, topic: r.topic, timeText: timeText),
        ]
    }

    /// Which topic an input belongs to. Order matters: feelings first, so
    /// "hi, I'm sad" is comforted rather than just greeted, and specific
    /// subjects before "where", so "where are the villains?" is about
    /// villains, not geography.
    public static func topic(for input: String, context: VoiceChatContext = VoiceChatContext()) -> VoiceChatTopic {
        let words = tokenSet(input)
        let phrase = " " + normalised(input) + " "
        func has(_ candidates: [String]) -> Bool {
            candidates.contains { $0.contains(" ") ? phrase.contains(" " + $0 + " ") : words.contains($0) }
        }
        func mentions(_ names: [String]) -> Bool {
            names.contains { phrase.contains(" " + normalised($0) + " ") }
        }

        if has(["sad", "unhappy", "feeling down", "cry", "crying", "lonely", "alone", "worried", "worry",
                "anxious", "anxiety", "scared", "afraid", "frightened", "nervous", "stressed",
                "encouragement", "encourage", "cheer me up", "give up", "giving up", "hard day",
                "bad day", "tough day", "i can t do this", "i cant do this", "overwhelmed",
                "hopeless", "miserable", "upset", "feeling low", "need a hug", "hug"]) {
            return .encouragement
        }
        if has(["kindness", "protected", "protect", "protecting", "altruism", "altruist",
                "detector", "scan myself", "to be protected", "selfless"]) {
            return .kindness
        }
        if has(["villain", "villains", "gorse", "syndicate", "grant marsh", "victor thorne",
                "stacey vane", "grunt", "grunts", "poacher", "poachers", "poaching", "bad guys"]) {
            return .villains
        }
        if has(["optislim", "shake", "shakes", "chemist warehouse", "teleporter"]) {
            return .optislim
        }
        if has(["music", "soundfont", "soundfonts", "midi", "song", "songs", "soundtrack",
                "sing", "singing", "tune", "tunes", "melody"]) {
            return .music
        }
        if has(["pet", "pets", "dog", "dogs", "cat", "cats", "pat", "pats", "puppy", "kitten"])
            || mentions(context.petNames) {
            return .pets
        }
        if has(["party", "team", "battle", "battles", "fight", "fighting", "joyomon", "trainer",
                "gym", "badge", "badges", "tama", "rival", "champion cup", "level up", "training"])
            || mentions(context.partyNames) {
            return .partyBattle
        }
        if has(["where", "location", "lost", "directions", "which town", "what town",
                "where are we", "where am i", "map"]) {
            return .location
        }
        if has(["hello", "hi", "hey", "kia ora", "morning", "afternoon", "evening", "greetings", "yo"]) {
            return .greeting
        }
        return .fallback
    }

    // MARK: - Reply text per topic

    private static func text(for topic: VoiceChatTopic, input: String, context: VoiceChatContext) -> String {
        let name = context.displayName
        let place = context.displayLocation
        let words = tokenSet(input)
        switch topic {
        case .encouragement:
            if !words.isDisjoint(with: ["worried", "worry", "anxious", "anxiety", "scared",
                                        "afraid", "frightened", "nervous", "stressed", "overwhelmed"]) {
                return "Hey, it's \(name). I hear you, and worried is allowed. We do not have to solve the whole journey from \(place) in one go. " +
                    "One small step, then the next. I'm right here with you, and so is everyone who loves you. " +
                    "You've come through hard days before, and we'll come through this one together."
            }
            if !words.isDisjoint(with: ["sad", "unhappy", "cry", "crying", "lonely", "alone",
                                        "hopeless", "miserable", "upset"]) {
                return "Hey, it's \(name). I'm sorry it's a sad one. You matter, exactly as you are, and you are not alone in this. " +
                    "Rest if you need to, have something nice to drink, and let the people and pets who love you be close. " +
                    "I'll keep you company here at \(place) for as long as you like."
            }
            let pool = [
                "You've got this. It's \(name), and I'm proud of how far we've come. One step at a time, and every step counts.",
                "Listen to me: you are capable, you are loved, and today does not get the final say. We'll take it one small, brave step at a time.",
                "Encouragement incoming, straight from \(name): keep going. Rest when you need to, but do not count yourself out. I never do.",
            ]
            return pool[stableHash(normalised(input)) % pool.count]

        case .kindness:
            let count = max(0, context.protectedCount)
            let listText = count == 0
                ? "Nobody is on the To be protected people list yet. Scan somewhere busy and the Kindness Detector will find the selfless ones."
                : "\(plural(count, "person", "people")) on the To be protected people list, every one of them looked after."
            let flavour = context.kindness.isEmpty
                ? "Warning, altruism detected: the detector only ever finds kindness, and nobody is ever labelled unkind."
                : context.kindness
            return "\(flavour) \(listText) And remember, you count too — scan yourself sometime and hear it."

        case .pets:
            guard !context.petNames.isEmpty else {
                return "No pets travelling with us in this save yet, but give it time. " +
                    "A good dog or cat has a way of finding the people who need them."
            }
            return "\(list(context.petNames)) \(context.petNames.count == 1 ? "is" : "are") doing beautifully — " +
                "fed, watered, and absolutely convinced every lap and every patch of sun belongs to them. " +
                "A pat from you would make their whole day. It usually makes ours too."

        case .partyBattle:
            let party = context.partyNames.isEmpty
                ? "Our party is still waiting for its first Joyomon, and that's fine — every great team starts with one friend."
                : "Our party is \(list(context.partyNames)), and they trust us completely."
            if words.contains("tama") || words.contains("rival") {
                return "\(party) As for Tama, our rival: not late, everyone else is early, or so he says. " +
                    "We'll battle him fair and square and shake hands after."
            }
            if !words.isDisjoint(with: ["battle", "battles", "fight", "fighting", "gym", "badge", "badges", "champion"]) {
                return "\(party) For battles, we listen first, choose carefully, and look after each other. " +
                    "Badges are lovely, but coming home together matters more."
            }
            return "\(party) They're rested, fed, and ready for whatever \(place) throws at us. " +
                "Care first, battles second — that's how this team works."

        case .location:
            return "We're at \(place). Take your time getting your bearings — listen to the sounds around us, " +
                "and ask me again whenever you want. We're in no hurry, and I'm not going anywhere."

        case .villains:
            let phrase = " " + normalised(input) + " "
            if phrase.contains(" victor thorne ") || words.contains("victor") {
                return "Victor Thorne, boss of the Gorse Syndicate. Tall coat, taller opinions of himself. " +
                    "He wants Joyomon and legends for profit; we keep standing in his way, and we'll keep doing it together."
            }
            if phrase.contains(" grant marsh ") || words.contains("grant") {
                return "Grant Marsh, of the Gorse Syndicate — drills by the geysers, schemes everywhere. " +
                    "There's a person under all that Syndicate talk, and part of me hopes he finds his way out."
            }
            if phrase.contains(" stacey vane ") || words.contains("stacey") {
                return "Stacey Vane, yellow Gorse Syndicate jacket, harbour schemes, shipping rare Joyomon overseas. " +
                    "Not on our watch."
            }
            if words.contains("grunt") || words.contains("grunts") {
                return "The Gorse grunts do the Syndicate's running around, yellow jackets and all. " +
                    "We beat them fair, we don't mock them, and we send them home to think about their choices."
            }
            let summary = context.villainSummary.isEmpty
                ? "The Gorse Syndicate is the villain faction around here: poaching Joyomon, drilling where they shouldn't, and bothering seals, harbours and legends alike."
                : context.villainSummary
            return "\(summary) Victor Thorne leads them, Grant Marsh schemes for them, and the grunts run their errands. We stop them kindly and firmly."

        case .optislim:
            return "Optislim! From Chemist Warehouse, made in the kitchen or by whoever we choose through the teleporter. " +
                "Everyone else makes it smooth, exactly the flavour on the pack, nicer than a McDonald's shake. " +
                "Michael makes his with love and total chaos — random texture, random flavour, whatever the pack says. " +
                "Chocolate, vanilla, strawberry, banana, coffee or caramel: pick one and I'll get the teleporter humming."

        case .music:
            return "Music and soundfonts — now you're talking. Soundfonts are the best. " +
                "Our soundtrack plays through your own MIDIs and your own soundfont, every instrument exactly how you chose it. " +
                "No ducking, no shortcuts: the music gets to be music."

        case .greeting:
            return "Kia ora! It's \(name), here at \(place). Lovely to hear your voice. " +
                "Ask me for encouragement, where we are, how the party or the pets are, about kindness, the villains, Optislim, or music and soundfonts."

        case .fallback:
            if normalised(input).isEmpty {
                return "I'm listening. Say hello, ask where we are, ask how the party or the pets are, " +
                    "or ask me for some encouragement. Or choose one of the suggested prompts."
            }
            let pool = [
                "I heard you. I don't have a clever answer for that one yet, but I'm \(name) and I'm right here at \(place). Try me on encouragement, the party, the pets, kindness, the villains, Optislim, or music and soundfonts.",
                "That's a new one for me. While I think about it, want some encouragement, a where-are-we, or news of the party and pets?",
                "Hmm, my little on-device brain doesn't know that yet — no cloud to ask, and that's by design. Ask me about where we are, kindness, the villains, Optislim, or soundfonts instead.",
            ]
            return pool[stableHash(normalised(input)) % pool.count]
        }
    }

    // MARK: - Helpers

    /// Lowercased, punctuation turned to spaces, whitespace collapsed.
    static func normalised(_ text: String) -> String {
        let scalars = text.lowercased().unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : " "
        }
        return String(scalars).split(separator: " ").joined(separator: " ")
    }

    static func tokenSet(_ text: String) -> Set<String> {
        Set(normalised(text).split(separator: " ").map(String.init))
    }

    /// "Akira", "Akira and Nala", "A, B and C".
    static func list(_ names: [String]) -> String {
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        case 2: return names[0] + " and " + names[1]
        default: return names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
        }
    }

    /// Stable across runs and devices (never Swift's randomised hashValue).
    static func stableHash(_ text: String) -> Int {
        var h = 5381
        for scalar in text.unicodeScalars {
            h = ((h &* 33) &+ Int(scalar.value)) & 0x3fffffff
        }
        return h
    }
}
