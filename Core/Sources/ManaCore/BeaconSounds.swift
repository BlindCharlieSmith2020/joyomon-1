// SPDX-License-Identifier: GPL-2.0-or-later
// Manamon-style looped beacon sounds (1.4.10): people, doors, chests and
// hidden treasures, healing places, shops and useful objects each sing
// continuously from where they stand. Pan follows east/west offset and
// volume swells as the player approaches and fades as they leave, exactly
// the behaviour Charlie demonstrated in Manamon's Learn Sounds submenu.
// Every kind is a ship-empty import slot (loop_npc.wav and friends); with
// no file supplied the host generates a distinct seamless loop.
import Foundation

public enum BeaconKind: String, CaseIterable, Equatable {
    case npc, door, chest, healing, shop, object

    public var key: String { "loop_\(rawValue)" }
    public var title: String {
        switch self {
        case .npc: return "Person or NPC"
        case .door: return "Door or exit"
        case .chest: return "Chest or hidden treasure"
        case .healing: return "Healing place"
        case .shop: return "Shop or counter"
        case .object: return "Useful object"
        }
    }
    public var learnText: String {
        switch self {
        case .npc: return "A soft human murmur with a gentle two-note hum. It pans towards the person and grows louder as you approach them."
        case .door: return "A soft wooden-door chime with a latch tick. It pans towards the door or exit and grows louder as you approach it."
        case .chest: return "A sparkling treasure shimmer with tiny coin ticks. It pans towards the chest or hidden treasure and grows louder as you approach it."
        case .healing: return "A warm healing bell with a slow breathing swell. It pans towards the clinic counter or healing place and grows louder as you approach it."
        case .shop: return "A friendly shop bell with till and coin ticks. It pans towards the shop counter and grows louder as you approach it."
        case .object: return "A quiet wooden-and-metal object tick. It pans towards a useful object such as a bed, basin, terminal, sign or wardrobe and grows louder as you approach it."
        }
    }
    public var catalogueDesc: String {
        "\(title) beacon loop, continuous and spatial: pans left or right towards it, louder approaching and quieter leaving. Generated unless you supply \(key).wav"
    }
}

public struct BeaconSource: Equatable {
    public let kind: BeaconKind
    public let name: String
    public let at: P
    /// Per-building door beacon slot (loop_door_cafe etc.); nil uses the kind key.
    public let soundKey: String?
    /// True for a building entrance/exit (including clinic and shop
    /// entrances, whose kind stays healing/shop for selection meaning).
    /// Entrances always sing their per-building loop_door_<kind> slot,
    /// never generic loop_healing/loop_shop/loop_door (1.4.20 fix).
    public let isBuildingEntrance: Bool
    public init(kind: BeaconKind, name: String, at: P, soundKey: String? = nil,
                isBuildingEntrance: Bool = false) {
        self.kind = kind; self.name = name; self.at = at; self.soundKey = soundKey
        self.isBuildingEntrance = isBuildingEntrance
    }
    public var id: String { "\(kind.rawValue):\(at.x):\(at.y):\(name)" }
}

public enum BeaconSounds {
    public static let defaultRange = 10
    public static let minRange = 4
    public static let maxRange = 16
    /// Enough simultaneous singers to hear a room, without a wall of noise.
    public static let maxVoices = 12

    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "loop_npc", desc: "Person or NPC beacon loop, continuous and spatial, pans towards them and swells approaching. Generated unless you supply loop_npc.wav", loops: true, ext: "wav"),
        SoundRow(key: "loop_door", desc: "Door or exit beacon loop, continuous and spatial, pans towards it and swells approaching. Generated unless you supply loop_door.wav", loops: true, ext: "wav"),
        SoundRow(key: "loop_chest", desc: "Chest or hidden treasure beacon loop, continuous and spatial, pans towards it and swells approaching. Generated unless you supply loop_chest.wav", loops: true, ext: "wav"),
        SoundRow(key: "loop_healing", desc: "Healing place beacon loop, continuous and spatial, pans towards it and swells approaching. Generated unless you supply loop_healing.wav", loops: true, ext: "wav"),
        SoundRow(key: "loop_shop", desc: "Shop or counter beacon loop, continuous and spatial, pans towards it and swells approaching. Generated unless you supply loop_shop.wav", loops: true, ext: "wav"),
        SoundRow(key: "loop_object", desc: "Useful object beacon loop, continuous and spatial, pans towards it and swells approaching. Generated unless you supply loop_object.wav", loops: true, ext: "wav"),
    ]

    /// Classify a named thing. Explicit fixture tiles win in Game; this
    /// name-based route catches street places, interiors and fixtures whose
    /// names say what they are (Gift Centre, clinic, dairy, counter...).
    public static func kind(forName name: String) -> BeaconKind {
        let n = name.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { n.contains($0) } }
        if has(["chest", "treasure", "hidden item", "gift centre", "gift center", "present", "parcel"]) { return .chest }
        if has(["clinic", "hospital", "healing", "doctor", "nurse", "health centre", "health center", "medical"]) { return .healing }
        if has(["shop", "dairy", "store", "counter", "chemist", "pharmacy", "supermarket", "cafe", "café", "bakery", "butcher", "market", "till", "checkout"]) { return .shop }
        if has(["door", "exit", "entrance", "way out", "gate", "portal"]) { return .door }
        return .object
    }

    /// Spatial mix for one source. Distance is Manhattan steps. Pan is the
    /// east/west share of the offset, so due north/south stays centred, a
    /// north-east source sits right-of-centre, and due east is hard right.
    /// Volume falls smoothly and reaches silence beyond range.
    public static func spatial(from pos: P, to at: P, range: Int, volume: Double)
        -> (distance: Int, pan: Double, vol: Double) {
        let dx = at.x - pos.x
        let dy = at.y - pos.y
        let distance = abs(dx) + abs(dy)
        let r = max(1, range)
        guard distance <= r else { return (distance, 0, 0) }
        // True-bearing pan (sine of the angle), not dx/Manhattan: a
        // north-east beacon at (3,-3) pans 0.71 right like Manamon, not a
        // diluted 0.5. Volume uses a gentle 1.5-power falloff measured
        // against Charlie's recording; squared made beacons vanish by
        // mid-range.
        let euclid = (Double(dx * dx + dy * dy)).squareRoot()
        let pan = euclid == 0 ? 0.0 : max(-1.0, min(1.0, Double(dx) / euclid))
        let t = 1.0 - Double(distance) / Double(r + 1)
        let vol = max(0.0, min(1.0, volume)) * pow(t, 1.5)
        return (distance, pan, vol)
    }

    /// Nearest sources first, at most maxVoices, duplicates removed. The
    /// nearest of every kind present is kept even in a crowded room, so a
    /// healing bell is never crowded out by twelve nearby people.
    public static func selected(_ sources: [BeaconSource], from pos: P, range: Int) -> [BeaconSource] {
        var seen = Set<String>()
        let unique = sources.filter { seen.insert($0.id).inserted }
        let inRange = unique.filter { abs($0.at.x - pos.x) + abs($0.at.y - pos.y) <= range }
        let sorted = inRange.sorted {
            let da = abs($0.at.x - pos.x) + abs($0.at.y - pos.y)
            let db = abs($1.at.x - pos.x) + abs($1.at.y - pos.y)
            return da != db ? da < db : $0.name < $1.name
        }
        var out: [BeaconSource] = []
        for kind in BeaconKind.allCases {
            if let first = sorted.first(where: { $0.kind == kind }) { out.append(first) }
        }
        for source in sorted where out.count < maxVoices && !out.contains(source) {
            out.append(source)
        }
        return out.sorted {
            let da = abs($0.at.x - pos.x) + abs($0.at.y - pos.y)
            let db = abs($1.at.x - pos.x) + abs($1.at.y - pos.y)
            return da != db ? da < db : $0.name < $1.name
        }
    }

    public static func voices(_ sources: [BeaconSource], from pos: P, range: Int, volume: Double) -> [LoopVoice] {
        selected(sources, from: pos, range: range).compactMap { source in
            let mix = spatial(from: pos, to: source.at, range: range, volume: volume)
            guard mix.vol > 0.001 else { return nil }
            return LoopVoice(id: source.id, key: source.soundKey ?? source.kind.key, pan: mix.pan, vol: mix.vol)
        }
    }
}
