// SPDX-License-Identifier: GPL-2.0-or-later
// Villain factions (ported from Joyomon Windows villains.py): four factions,
// each with a leader, grunts, a hideout, a three-beat quest chain, distinct
// battle behaviour and a status effect. Story rules, as on Windows:
// - Nullwave Syndicate: device/network trouble and recovery. No hacking
//   instructions, attackers never glamorised, recovery always possible.
// - Quiet Choir: resisted with encouragement, kindness and protected
//   people. No graphic coercion; people always come back to themselves.
// - Gorse Gang: nature poachers who snare wild Joyomon; freed, never harmed.
// - The Silencers: sound thieves who steal town sounds; sounds are restored.
// Pure data and rules; battles and menus live in the app layer.
import Foundation

/// Windows faction keys, in story order.
public enum VillainFactionID: String, Codable, CaseIterable, Equatable {
    case cyber   // The Nullwave Syndicate
    case mind    // The Quiet Choir
    case gorse   // The Gorse Gang
    case silence // The Silencers
}

/// One beat of a faction's three-quest chain.
public struct VillainQuest: Equatable {
    public let title: String
    public let detail: String
    public init(title: String, detail: String) {
        self.title = title; self.detail = detail
    }
}

/// The status effect a faction inflicts in battle, and how it is resisted.
public enum VillainStatus: String, Codable, CaseIterable, Equatable {
    case glitch
    case mindFog = "mind fog"
    case snare
    case silenced

    public var displayName: String { rawValue }
    /// Spoken when the effect lands (Windows status_text).
    public var description: String {
        switch self {
        case .glitch:
            return "Your phone screen flickers and your apps stutter. "
                + "Disconnect, restart, restore from backup: you know the drill."
        case .mindFog:
            return "A soft humming fog tugs at your thoughts. Encouragement, "
                + "kindness and your protected people clear it."
        case .snare:
            return "A gorse snare tangles your lead Joyomon. It is freed "
                + "gently; nobody is hurt."
        case .silenced:
            return "Your sonar and beacons go quiet. Your pet's nose and "
                + "your memory of the town still work."
        }
    }
    /// Spoken when Resist and recover clears it (Windows resist text).
    public var resistText: String {
        switch self {
        case .glitch:
            return "You disconnect, restart and restore from backup. The glitch dies."
        case .mindFog:
            return "You say your own name, your people's names, and sing "
                + "your own song. The fog lifts."
        case .snare:
            return "You free the snare gently and check every paw and wing."
        case .silenced:
            return "You clap, laugh and name every sound you love. Sonar returns."
        }
    }
    /// Resist actions that work especially well against this effect.
    public var bestResistedBy: [VillainBattleAction] {
        switch self {
        case .glitch: return [.resistAndRecover, .kindness, .petHelp]
        case .mindFog: return [.encourage, .kindness, .protectedPeople, .petHelp]
        case .snare: return [.resistAndRecover, .petHelp, .kindness]
        case .silenced: return [.petHelp, .kindness, .protectedPeople]
        }
    }
}

/// Battle menu against a villain (Windows: Attack, Resist and recover,
/// Encourage, Kindness, Pet help, Flee — plus calling on protected people).
public enum VillainBattleAction: String, Codable, CaseIterable, Equatable {
    case attack
    case resistAndRecover = "resist"
    case encourage
    case kindness
    case protectedPeople = "protected"
    case petHelp = "pet"
    case flee

    public var displayName: String {
        switch self {
        case .attack: return "Attack"
        case .resistAndRecover: return "Resist and recover"
        case .encourage: return "Encourage"
        case .kindness: return "Kindness"
        case .protectedPeople: return "Protected people"
        case .petHelp: return "Pet help"
        case .flee: return "Flee"
        }
    }
    /// Everything except Attack and Flee pushes back with heart, not force.
    public var isResistAction: Bool {
        switch self {
        case .attack, .flee: return false
        default: return true
        }
    }
    public var menuDetail: String {
        switch self {
        case .attack: return "Your Joyomon attacks as usual."
        case .resistAndRecover: return "Clear the status effect and recover."
        case .encourage: return "Encourage your Joyomon and everyone watching."
        case .kindness: return "Kindness Detector chimes; altruists nearby join in."
        case .protectedPeople: return "Your To be protected people stand with you."
        case .petHelp: return "Your pet warns, sniffs and lends courage."
        case .flee: return "Slip away. No shame; kindness regroups and returns."
        }
    }
}

/// The result of one resist action: words to speak, whether the status
/// effect clears, how much mind fog lifts, and the power it lands with
/// (Windows damage formulas, so battle tuning matches).
public struct VillainResistOutcome: Equatable {
    public let action: VillainBattleAction
    public let text: String
    public let clearsStatus: Bool
    public let fogCleared: Int
    public let power: Int
    /// False when the action cannot work yet (no pet, nobody protected).
    public let available: Bool
}

/// One villain faction: everything the menus, battles and quests need.
public struct VillainFaction: Equatable, Identifiable {
    public let id: VillainFactionID
    public let name: String
    public let kind: String
    public let leader: String
    public let leaderTitle: String
    public let grunts: [String]
    public let hideout: String
    public let motto: String
    public let quests: [VillainQuest]   // always three
    public let badge: String
    public let reward: String
    public let status: VillainStatus
    /// How this faction fights, spoken in the Villains menu.
    public let ai: String
    public let weakness: String
    public let lore: String
    public let musicKey: String
    public let soundKey: String

    public var label: String { "\(name), \(kind)" }
}

/// Who you are about to face.
public struct VillainOpponent: Equatable {
    public let name: String
    public let isLeader: Bool
    /// Added to your lead Joyomon's level for the enemy (Windows tuning).
    public let levelBonus: Int
    /// True for friendly rematches after the faction is defeated.
    public let isRematch: Bool
    public var roleText: String { isLeader ? "leader" : "grunt" }
}

/// What a progression step just did, for narration and quest updates.
public enum VillainProgressEvent: Equatable {
    case encounterRecorded(total: Int)
    case questHelpDone(stage: Int)
    case gruntDefeated(total: Int)
    case questAdvanced(stage: Int)
    case leaderDefeated(badge: String)
    case alreadyDefeated
}

/// Saved progress against one faction. One per faction, in Villains order.
public struct VillainState: Codable, Equatable, Identifiable {
    public var id: VillainFactionID { faction }
    public var faction: VillainFactionID
    /// 0, 1, 2 = current quest; 3 = chain complete.
    public var stage: Int { didSet { stage = clampInt(stage, 0, 3) } }
    public var gruntsDefeated: Int { didSet { gruntsDefeated = max(0, gruntsDefeated) } }
    public var leaderDefeated: Bool
    /// How stirred-up the faction is, 0...5.
    public var alert: Int { didSet { alert = clampInt(alert, 0, 5) } }
    public var encounters: Int { didSet { encounters = max(0, encounters) } }

    public init(faction: VillainFactionID, stage: Int = 0, gruntsDefeated: Int = 0,
                leaderDefeated: Bool = false, alert: Int = 0, encounters: Int = 0) {
        self.faction = faction
        self.stage = clampInt(stage, 0, 3)
        self.gruntsDefeated = max(0, gruntsDefeated)
        self.leaderDefeated = leaderDefeated
        self.alert = clampInt(alert, 0, 5)
        self.encounters = max(0, encounters)
    }

    private enum CodingKeys: String, CodingKey {
        case faction, stage, gruntsDefeated, leaderDefeated, alert, encounters
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(faction: try c.decode(VillainFactionID.self, forKey: .faction),
                  stage: try c.decodeIfPresent(Int.self, forKey: .stage) ?? 0,
                  gruntsDefeated: try c.decodeIfPresent(Int.self, forKey: .gruntsDefeated) ?? 0,
                  leaderDefeated: try c.decodeIfPresent(Bool.self, forKey: .leaderDefeated) ?? false,
                  alert: try c.decodeIfPresent(Int.self, forKey: .alert) ?? 0,
                  encounters: try c.decodeIfPresent(Int.self, forKey: .encounters) ?? 0)
    }

    public var definition: VillainFaction { Villains.faction(faction) }
    public var isDefeated: Bool { leaderDefeated }
    public var badgeEarned: Bool { leaderDefeated }
    /// The quest you are on, or nil once the faction is defeated.
    public var currentQuest: VillainQuest? {
        guard !leaderDefeated else { return nil }
        return definition.quests[min(stage, definition.quests.count - 1)]
    }
    /// Windows rule: the leader steps out at the final quest, or once
    /// four grunts have fallen.
    public var leaderIsNext: Bool {
        !leaderDefeated && (stage >= 2 || gruntsDefeated >= 4)
    }

    public var progressText: String {
        let f = definition
        if leaderDefeated {
            return "Defeated. Reward earned: \(f.reward)."
        }
        let quest = currentQuest!
        return "Quest \(min(stage, 2) + 1) of \(f.quests.count): \(quest.title). "
            + "\(quest.detail) Grunts defeated: \(gruntsDefeated)."
    }

    public var summary: String {
        let f = definition
        return "\(f.name), \(f.kind). Leader \(f.leader), \(f.leaderTitle). "
            + "Motto: \(f.motto) Hideout: \(f.hideout). Weakness: \(f.weakness). "
            + "\(progressText) \(f.lore)"
    }

    /// Grunt until the leader is due, then the leader; after victory,
    /// grunts offer rematches (Windows next_opponent).
    public func nextOpponent(rng: inout RNG) -> VillainOpponent {
        let f = definition
        if leaderDefeated {
            return VillainOpponent(name: rng.pick(f.grunts), isLeader: false,
                                   levelBonus: 2, isRematch: true)
        }
        if leaderIsNext {
            return VillainOpponent(name: f.leader, isLeader: true,
                                   levelBonus: 5, isRematch: false)
        }
        return VillainOpponent(name: rng.pick(f.grunts), isLeader: false,
                               levelBonus: 1 + stage, isRematch: false)
    }

    @discardableResult
    public mutating func recordEncounter() -> VillainProgressEvent {
        encounters += 1
        alert += 1
        return .encounterRecorded(total: encounters)
    }

    /// The non-battle quest beat: helping people, recovery, freeing,
    /// restoring. Completing the first beat advances to quest two.
    @discardableResult
    public mutating func recordQuestHelp() -> VillainProgressEvent {
        if leaderDefeated { return .alreadyDefeated }
        if stage == 0 {
            stage = 1
            return .questAdvanced(stage: stage)
        }
        return .questHelpDone(stage: stage)
    }

    /// Windows pacing: two grunts open quest two, four open the finale.
    @discardableResult
    public mutating func recordGruntDefeated() -> VillainProgressEvent {
        if leaderDefeated { return .alreadyDefeated }
        gruntsDefeated += 1
        alert = max(0, alert - 1)
        if gruntsDefeated >= 2 && stage < 1 {
            stage = 1
            return .questAdvanced(stage: stage)
        }
        if gruntsDefeated >= 4 && stage < 2 {
            stage = 2
            return .questAdvanced(stage: stage)
        }
        return .gruntDefeated(total: gruntsDefeated)
    }

    @discardableResult
    public mutating func recordLeaderDefeated() -> VillainProgressEvent {
        if leaderDefeated { return .alreadyDefeated }
        leaderDefeated = true
        stage = definition.quests.count
        alert = 0
        return .leaderDefeated(badge: definition.badge)
    }
}

public enum Villains {
    public static let all: [VillainFaction] = [
        VillainFaction(
            id: .cyber,
            name: "The Nullwave Syndicate",
            kind: "cyber attackers",
            leader: "Vex Null",
            leaderTitle: "self-styled King of the Glitch",
            grunts: ["Packet Pete", "Glitch Greta", "Buffering Baz", "Spammy Sam"],
            hideout: "an abandoned server shed behind the Noel Leeming loading dock",
            motto: "Your signal belongs to us.",
            quests: [
                VillainQuest(title: "Strange behaviour",
                             detail: "Phones around town act strangely. Help three neighbours disconnect, restart and check their backups."),
                VillainQuest(title: "The loading dock signal",
                             detail: "Trace the glitchy signal to the server shed and defeat two Nullwave grunts."),
                VillainQuest(title: "King of the Glitch",
                             detail: "Face Vex Null. Recover the town network and everyone's photos, messages and sanity."),
            ],
            badge: "the Offline Sanity Badge",
            reward: "the Offline Sanity Badge and a town that backs up its photos",
            status: .glitch,
            ai: "erratic: strong attacks, sometimes crashes their own Joyomon's move",
            weakness: "calm recovery: disconnecting, restarting and backups undo them",
            lore: "The Nullwave Syndicate loves other people's devices more than their own. Charlie's offline sanity list is their worst nightmare.",
            musicKey: "mus_villain_cyber",
            soundKey: "cyber_attack"),
        VillainFaction(
            id: .mind,
            name: "The Quiet Choir",
            kind: "mind controllers",
            leader: "Mother Hush",
            leaderTitle: "conductor of the Quiet Choir",
            grunts: ["Brother Murmur", "Sister Static", "Deacon Drone", "Auntie Echo"],
            hideout: "a soundproofed hall where nobody is allowed to sing",
            motto: "Stop thinking. Start humming.",
            quests: [
                VillainQuest(title: "People humming",
                             detail: "Townsfolk hum one flat note and forget their shopping lists. Encourage three of them back to themselves."),
                VillainQuest(title: "The soundproofed hall",
                             detail: "Find the hall where singing is banned and defeat two Choir grunts with kindness."),
                VillainQuest(title: "Mother Hush",
                             detail: "Face Mother Hush. Your protected people sing with you, and the Choir remembers its own songs."),
            ],
            badge: "the Own Song Badge",
            reward: "the Own Song Badge; the hall becomes a community choir",
            status: .mindFog,
            ai: "patient: builds mind fog each turn, weak if you encourage",
            weakness: "encouragement, kindness, protected people, pets, singing back",
            lore: "The Quiet Choir wants everyone humming the same note. Charlie's Kindness Detector hears the altruists they cannot fog.",
            musicKey: "mus_villain_mind",
            soundKey: "mind_motif"),
        VillainFaction(
            id: .gorse,
            name: "The Gorse Gang",
            kind: "nature poachers",
            leader: "Captain Gorse",
            leaderTitle: "poacher of rare Joyomon",
            grunts: ["Snare Shane", "Trapdoor Trev", "Netty Nettles", "Cagey Kyle"],
            hideout: "a gorse-choked gully full of empty cages",
            motto: "Rare ones fetch rare prices.",
            quests: [
                VillainQuest(title: "Empty cages",
                             detail: "Find snares on the route and free the wild Joyomon."),
                VillainQuest(title: "The gully",
                             detail: "Follow the gorse trail and defeat two poacher grunts."),
                VillainQuest(title: "Captain Gorse",
                             detail: "Face Captain Gorse. Every cage opens, every Joyomon goes home."),
            ],
            badge: "the Open Cage Badge",
            reward: "the Open Cage Badge; the gully becomes a sanctuary",
            status: .snare,
            ai: "ambush: snares first, then steady attacks",
            weakness: "pets warn you of snares; freed Joyomon fight beside you",
            lore: "The Gorse Gang snares rare Joyomon for collectors. The wild ones remember who set them free.",
            musicKey: "mus_gorse",
            soundKey: "gorse_alarm"),
        VillainFaction(
            id: .silence,
            name: "The Silencers",
            kind: "sound thieves",
            leader: "Madame Mute",
            leaderTitle: "collector of stolen sounds",
            grunts: ["Hush Harry", "Quiet Quinn", "Mute Mavis", "Deafening Deb"],
            hideout: "a vault of labelled jars: doorbells, birdsong, laughter",
            motto: "Silence is golden. Yours, specifically.",
            quests: [
                VillainQuest(title: "A quiet street",
                             detail: "A whole street loses its sounds. List what is missing with the neighbours: doorbells, tui, laughter."),
                VillainQuest(title: "Jars of sound",
                             detail: "Find the vault trail and defeat two Silencer grunts."),
                VillainQuest(title: "Madame Mute",
                             detail: "Face Madame Mute. Open every jar and give the town its sounds back."),
            ],
            badge: "the Full Volume Badge",
            reward: "the Full Volume Badge; the town sounds like itself again",
            status: .silenced,
            ai: "sneaky: silences your sonar, then chips away",
            weakness: "pets, memory, and making joyful noise together",
            lore: "The Silencers bottle sounds and sell silence. Charlie, who collects soundfonts, is their natural enemy.",
            musicKey: "mus_silence",
            soundKey: "silence_stolen"),
    ]

    public static func faction(_ id: VillainFactionID) -> VillainFaction {
        all.first { $0.id == id }!
    }

    /// Fresh progress for all four factions, in story order.
    public static func defaultStates() -> [VillainState] {
        VillainFactionID.allCases.map { VillainState(faction: $0) }
    }

    public static func summaries(_ states: [VillainState]) -> [String] {
        VillainFactionID.allCases.map { id in
            (states.first { $0.faction == id } ?? VillainState(faction: id)).summary
        }
    }

    public static func badgesEarned(_ states: [VillainState]) -> [String] {
        states.filter { $0.badgeEarned }.map { $0.definition.badge }
    }

    /// Your pet senses trouble first (Windows pet_warning). Empty with no pet.
    public static func petWarning(faction id: VillainFactionID, pet: Pet?) -> String {
        guard let pet else { return "" }
        switch id {
        case .cyber:
            return "\(pet.name) the \(pet.species.displayName) growls at the flickering phone. Disconnect first, Charlie."
        case .mind:
            return "\(pet.name) the \(pet.species.displayName) nuzzles you. The humming fog cannot hold while you are loved."
        case .gorse:
            return "\(pet.name) the \(pet.species.displayName) sniffs and stops: snare ahead, step around it."
        case .silence:
            return "\(pet.name) the \(pet.species.displayName) hears what the Silencers missed and leads by nose."
        }
    }

    /// Spoken as the encounter begins, pet warning included.
    public static func encounterText(faction id: VillainFactionID,
                                     opponent: VillainOpponent,
                                     pet: Pet? = nil) -> String {
        let f = faction(id)
        var text = "\(f.name) encounter! \(opponent.name), \(opponent.roleText) of the \(f.kind), "
            + "steps forward. \"\(f.motto)\" \(f.status.description)"
        let warning = petWarning(faction: id, pet: pet)
        if !warning.isEmpty { text += " \(warning)" }
        text += " Battle menu: Attack, Resist and recover, Encourage, Kindness, "
            + "Protected people, Pet help, Flee."
        return text
    }

    /// The non-battle quest beat, spoken (Windows villain_quest_action).
    public static func questHelpText(faction id: VillainFactionID, pet: Pet? = nil) -> String {
        let help: String
        switch id {
        case .cyber:
            help = "You help neighbours disconnect, restart, update and check backups. No panic, no paying anyone, photos safe."
        case .mind:
            help = "You encourage people by name, share eeffoc, and sing together. One by one, they remember their own songs."
        case .gorse:
            help = "You find and open snares, free wild Joyomon gently, and leave the gully safer than you found it."
        case .silence:
            help = "You list the missing sounds with neighbours and make joyful noise: doorbells, tui song, laughter returning."
        }
        let warning = petWarning(faction: id, pet: pet)
        return warning.isEmpty ? help : "\(help) \(warning)"
    }

    /// One resist action against a faction. Power follows the Windows
    /// formulas: protected people add up to 30, a pet adds 10, kindness
    /// grows with altruists nearby, pet help grows with pet happiness.
    public static func resist(_ action: VillainBattleAction,
                              faction id: VillainFactionID,
                              protectedCount: Int = 0,
                              altruistsNearby: Int = 0,
                              pet: Pet? = nil) -> VillainResistOutcome {
        let f = faction(id)
        let protectedBonus = min(30, max(0, protectedCount) * 6)
        let petBonus = pet == nil ? 0 : 10
        switch action {
        case .attack:
            return VillainResistOutcome(
                action: action,
                text: "Your Joyomon attacks as usual. \(f.name) respects force least of all; kindness lands harder.",
                clearsStatus: false, fogCleared: 0, power: 0, available: true)
        case .resistAndRecover:
            return VillainResistOutcome(
                action: action, text: f.status.resistText,
                clearsStatus: true, fogCleared: 99, power: 8, available: true)
        case .encourage:
            let power = 6 + protectedBonus / 3 + petBonus / 2
            return VillainResistOutcome(
                action: action,
                text: "You encourage your Joyomon and everyone watching. "
                    + "\(plural(max(0, protectedCount), "protected person", "protected people")) cheer you on. "
                    + "The enemy wavers.",
                clearsStatus: id == .mind, fogCleared: 2, power: power, available: true)
        case .kindness:
            let power = 5 + max(0, altruistsNearby) * 2 + protectedBonus / 2
            return VillainResistOutcome(
                action: action,
                text: "Kindness Detector chimes: altruists nearby join in. "
                    + "\(f.name) cannot fog, glitch, snare or silence kindness.",
                clearsStatus: true, fogCleared: 2, power: power, available: true)
        case .protectedPeople:
            guard protectedCount > 0 else {
                return VillainResistOutcome(
                    action: action,
                    text: "Nobody on your To be protected people list yet. Scan somewhere busy with the Kindness Detector, then bring them with you in spirit.",
                    clearsStatus: false, fogCleared: 0, power: 0, available: false)
            }
            return VillainResistOutcome(
                action: action,
                text: "Your \(plural(protectedCount, "protected person", "protected people")) stand with you, names spoken aloud, songs remembered. "
                    + "\(f.name) cannot hold against people who look after each other.",
                clearsStatus: true, fogCleared: 3,
                power: 6 + protectedBonus / 2 + petBonus / 2, available: true)
        case .petHelp:
            guard let pet else {
                return VillainResistOutcome(
                    action: action,
                    text: "No pet with you. Adopt one at the Pet Shelter; pets warn and help against every faction.",
                    clearsStatus: false, fogCleared: 0, power: 0, available: false)
            }
            return VillainResistOutcome(
                action: action,
                text: "\(pet.name) the \(pet.species.displayName) helps: warning, nose, courage. "
                    + petWarning(faction: id, pet: pet),
                clearsStatus: true, fogCleared: 2,
                power: 7 + pet.happiness / 10, available: true)
        case .flee:
            return VillainResistOutcome(
                action: action,
                text: "You slip away. No shame; kindness regroups and returns.",
                clearsStatus: true, fogCleared: 99, power: 0, available: true)
        }
    }

    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "mus_villain_cyber", desc: "Nullwave Syndicate battle music, glitchy synth. Generated unless you supply mus_villain_cyber.wav", loops: true, ext: "wav"),
        SoundRow(key: "cyber_attack", desc: "Nullwave glitch sting, screen flicker and stutter. Generated unless you supply cyber_attack.wav", loops: false, ext: "wav"),
        SoundRow(key: "mus_villain_mind", desc: "Quiet Choir battle music, one flat humming note resisted by song. Generated unless you supply mus_villain_mind.wav", loops: true, ext: "wav"),
        SoundRow(key: "mind_motif", desc: "Quiet Choir humming motif. Generated unless you supply mind_motif.wav", loops: false, ext: "wav"),
        SoundRow(key: "mus_gorse", desc: "Gorse Gang battle music, thorny and sneaky. Generated unless you supply mus_gorse.wav", loops: true, ext: "wav"),
        SoundRow(key: "gorse_alarm", desc: "Gorse snare alarm, a twang and a rustle. Generated unless you supply gorse_alarm.wav", loops: false, ext: "wav"),
        SoundRow(key: "mus_silence", desc: "Silencers battle music, sounds dropping out one by one. Generated unless you supply mus_silence.wav", loops: true, ext: "wav"),
        SoundRow(key: "silence_stolen", desc: "A sound being bottled by the Silencers. Generated unless you supply silence_stolen.wav", loops: false, ext: "wav"),
    ]
}
