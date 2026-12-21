// SPDX-License-Identifier: GPL-2.0-or-later
// Character voice casting: one saved profile per character/NPC group. The
// identifier is an installed system voice identifier, so provider voices
// (Sapple, Classic TTS, ToBe Said and friends) appear beside Apple voices.
import Foundation

public struct VoiceProfile: Codable, Equatable {
    /// "" inherits the narrator (or the legacy built-in choice for narrator);
    /// "system" is the device default; anything else is a voice identifier.
    public var identifier = ""
    public var pitch = 1.0       // 0.5 ... 2.0
    public var rateOffset = 0    // -10 ... 10, added to the global speed
    public var volume = 1.0      // 0 ... 1
    public init(identifier: String = "", pitch: Double = 1.0, rateOffset: Int = 0, volume: Double = 1.0) {
        self.identifier = identifier
        self.pitch = min(2.0, max(0.5, pitch))
        self.rateOffset = clampInt(rateOffset, -10, 10)
        self.volume = min(1.0, max(0.0, volume))
    }
    enum CodingKeys: String, CodingKey { case identifier, pitch, rateOffset, volume }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        identifier = try c.decodeIfPresent(String.self, forKey: .identifier) ?? ""
        pitch = min(2.0, max(0.5, try c.decodeIfPresent(Double.self, forKey: .pitch) ?? 1.0))
        rateOffset = clampInt(try c.decodeIfPresent(Int.self, forKey: .rateOffset) ?? 0, -10, 10)
        volume = min(1.0, max(0.0, try c.decodeIfPresent(Double.self, forKey: .volume) ?? 1.0))
    }
    public var isExplicit: Bool { !identifier.isEmpty }
    /// A character group with no explicit casting must not silently inherit
    /// the narrator. Pick a stable, distinct installed voice instead, so
    /// setting only the narrator (for example Ivy) does not make Ivy read
    /// every character's lines.
    public static func automatic(group: String, installedIdentifiers: [String], narratorIdentifier: String) -> VoiceProfile {
        let candidates = installedIdentifiers.filter { !$0.isEmpty && $0 != narratorIdentifier }
        guard !candidates.isEmpty else { return VoiceProfile(identifier: "system") }
        let groupIndex = VoiceGroups.all.firstIndex { $0.id == group } ?? VoiceGroups.all.count - 1
        // A stride keeps neighbouring groups apart when many voices exist.
        let chosen = candidates[(groupIndex * 7 + 3) % candidates.count]
        let pitches = [1.0, 0.9, 1.1, 0.8, 1.2, 0.95, 1.05, 0.85, 1.15, 0.75, 1.25, 1.3, 0.7, 1.0, 0.92]
        return VoiceProfile(identifier: chosen, pitch: pitches[min(groupIndex, pitches.count - 1)])
    }
}

public struct InstalledVoice: Equatable {
    public let identifier: String
    public let name: String
    public let language: String
    public let quality: String
    public init(identifier: String, name: String, language: String, quality: String) {
        self.identifier = identifier; self.name = name; self.language = language; self.quality = quality
    }
    public var label: String { "\(name), \(language), \(quality)" }
}

public enum VoiceGroups {
    public static let all: [(id: String, title: String, sample: String)] = [
        ("narrator", "Narrator and menus", "Kia ora, I'm the narrator. Your adventure begins in Whangārei."),
        ("player", "You, the player", "Kia ora, I'm ready for an adventure!"),
        ("mum", "Mum Mere", "Kia ora love, have you eaten? Come home any time."),
        ("nikau", "Nikau, your brother", "Race you to the dairy! Last one there is a rotten kūmara!"),
        ("professor", "Professor Kingi", "Kia ora, and welcome to Aotearoa! I'm Professor Kingi."),
        ("tama", "Tama, your rival", "I'm not late, everyone else is early!"),
        ("nurse", "Nurses and clinic staff", "Kia ora! Welcome to the Joyomon Clinic. I'll look after your team."),
        ("shopkeeper", "Shopkeepers and café staff", "Kia ora! Pies are hot, drinks are cold. What can I get you?"),
        ("trainer", "Trainers", "I challenge you to a battle!"),
        ("leader", "Gym leaders and champions", "You've come a long way. Show me what you've learned!"),
        ("villain", "Gorse Syndicate villains", "The South Island will be ours!"),
        ("child", "Children", "My pīwakawaka follows me everywhere!"),
        ("elder", "Elders and aunties and uncles", "Come in, love, the kettle's on."),
        ("family", "Family and close friends", "We're proud of you. Kia kaha!"),
        ("npc", "Everyone else", "Kia ora! Lovely day for exploring."),
    ]
    public static func title(_ id: String) -> String { all.first { $0.id == id }?.title ?? id }
    public static func sample(_ id: String) -> String { all.first { $0.id == id }?.sample ?? "Kia ora!" }

    /// Route a dialogue speaker name to its casting group.
    public static func group(forSpeaker speaker: String?, playerName: String) -> String {
        guard let raw = speaker, !raw.isEmpty else { return "narrator" }
        let s = raw.lowercased()
        if s == playerName.lowercased() || s == "you" { return "player" }
        if s.contains("professor") || s.contains("kingi") { return "professor" }
        if s == "mum" || s.contains("mere") && !s.contains("nurse") { return "mum" }
        if s.contains("michael") || s.contains("treena") { return "family" }
        if s.contains("nikau") { return "nikau" }
        if s.contains("tama") { return "tama" }
        if s.contains("nurse") || s.contains("clinic") || s.contains("doctor") || s.contains("dr ") || s.contains("urolog") || s.contains("radiograph") || s.contains("therapist") || s.contains("hospital") { return "nurse" }
        if s.contains("gorse") || s.contains("grant marsh") || s.contains("victor thorne") || s.contains("grunt") || s.contains("syndicate") { return "villain" }
        if s.contains("leader") || s.contains("champion") || s.contains("hēmi") || s.contains("hemi") { return "leader" }
        if s.contains("trainer") || s.contains("ranger") || s.contains("tramper") || s.contains("angler") || s.contains("birdwatcher") || s.contains("kayaker") || s.contains("hiker") || s.contains("skier") || s.contains("surfer") || s.contains("farmer") || s.contains("photographer") || s.contains("botanist") || s.contains("guide") { return "trainer" }
        if s.contains("shopkeeper") || s.contains("barista") || s.contains("checkout") || s.contains("cashier") || s.contains("travel desk") || s.contains("tech desk") || s.contains("receptionist") || s.contains("wrapper") { return "shopkeeper" }
        if s.contains("kid") || s.contains("child") || s.contains("pupil") || s.contains("school") || s.contains("boy") || s.contains("girl") { return "child" }
        if s.contains("aunty") || s.contains("uncle") || s.contains("elder") || s.contains("kaumātua") || s.contains("nana") || s.contains("grand") { return "elder" }
        if s.contains("michael") || s.contains("treena") || s.contains("charlie") || s.contains("cousin") || s.contains("friend") || s.contains("whānau") { return "family" }
        return "npc"
    }
}
