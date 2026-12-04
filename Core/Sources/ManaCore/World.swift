// SPDX-License-Identifier: GPL-2.0-or-later
// The overworld: grid maps, tiles, doors and exits, people, signs, tall grass encounters and the script actions
// that drive the story. Maps are small text grids; digits are people, D and E are doors and exits in reading order.
import Foundation

public struct Enc {
    public let species: String
    public let minL: Int
    public let maxL: Int
    public let weight: Double
    public let time: Int      // 0 any time, 1 day only, 2 night only
    public let form: Int
    public init(_ s: String, _ a: Int, _ b: Int, _ w: Double = 10, time: Int = 0, form: Int = 0) {
        species = s; minL = a; maxL = b; weight = w; self.time = time; self.form = form
    }
}

public struct Warp {
    public var to: String
    public var toIndex: Int
    public var name: String
    public var need: String?
    public var blocked: String
    public init(_ to: String, _ idx: Int, _ name: String, need: String? = nil, blocked: String = "") {
        self.to = to; self.toIndex = idx; self.name = name; self.need = need; self.blocked = blocked
    }
}

/// One step of a script.
public indirect enum Act {
    case say(String)                      // the person you are talking to says this
    case line(String, String)             // a named speaker says this
    case narrate(String)
    case set(String)
    case give(String, Int)
    case money(Int)
    case battle(String)                   // a trainer battle; the rest of the script runs only if you win
    case heal
    case starter
    case badge(Int)
    case unlock(String)                   // bus, ferry, flight
    case sound(String)
    case jingle(String)
    case warp(String, Int)
    case giveCreature(String, Int)
    case legend(String, Int, String)      // species, level, flag set once it is caught or beaten
    case shop(String)
    case activity(String)
    case chapter(Int, String)
    case credits
    case travel
    case ifFlag(String, [Act], [Act])
    case choice(String, [(String, [Act])])
}

public struct Talk {
    public let need: [String]
    public let not: [String]
    public let acts: [Act]
    public init(need: [String] = [], not: [String] = [], _ acts: [Act]) { self.need = need; self.not = not; self.acts = acts }
}

public struct NPC {
    public let name: String
    public let what: String               // how the scanner describes them
    public let talks: [Talk]
    public let showIf: String?
    public let hideIf: String?
    public let sound: String?
    public let trainer: String?
    public init(_ name: String, _ what: String, _ talks: [Talk], showIf: String? = nil, hideIf: String? = nil, sound: String? = nil, trainer: String? = nil) {
        self.name = name; self.what = what; self.talks = talks; self.showIf = showIf; self.hideIf = hideIf; self.sound = sound; self.trainer = trainer
    }
}

public struct Trigger {
    public let at: [P]
    public let need: [String]
    public let not: [String]
    public let acts: [Act]
}

public final class GameMap {
    public let id: String
    public let name: String
    public let rows: [[Character]]
    public let ground: String
    public let indoor: Bool
    public let music: String
    public let ambience: String
    public let town: String?
    public var warps: [Warp] = []
    public var npcs: [Character: NPC] = [:]
    public var signs: [String] = []
    public var encounters: [Enc] = []
    public var waterEnc: [Enc] = []
    public var warmth: Double = 0.5
    public var triggers: [Trigger] = []
    public var region: String

    public init(id: String, name: String, rows: [String], ground: String, indoor: Bool, music: String, ambience: String, town: String?, region: String) {
        self.id = id; self.name = name; self.rows = rows.map { Array($0) }; self.ground = ground; self.indoor = indoor
        self.music = music; self.ambience = ambience; self.town = town; self.region = region
    }

    public var width: Int { rows.first?.count ?? 0 }
    public var height: Int { rows.count }

    public func tile(_ p: P) -> Character {
        guard p.y >= 0, p.y < height, p.x >= 0, p.x < rows[p.y].count else { return "#" }
        return rows[p.y][p.x]
    }

    public func positions(of chars: Set<Character>) -> [P] {
        var out = [P]()
        for (y, r) in rows.enumerated() { for (x, c) in r.enumerated() where chars.contains(c) { out.append(P(x, y)) } }
        return out
    }
    public lazy var warpPositions: [P] = positions(of: ["D", "E"])
    public lazy var signPositions: [P] = positions(of: ["S"])
    public lazy var npcPositions: [Character: P] = {
        var d = [Character: P]()
        for p in positions(of: Set("0123456789")) { d[tile(p)] = p }
        return d
    }()

    public func warpIndex(_ p: P) -> Int? { warpPositions.firstIndex(of: p) }
    public func signIndex(_ p: P) -> Int? { signPositions.firstIndex(of: p) }

    public static let solid: Set<Character> = ["#", "T", "^", "~", "g", "f", "S", "L", "H", "K", "B", "F", "C", "$", "Q", "P", "W", "A"]

    public func surface(_ c: Character) -> String {
        switch c {
        case ",": return "grass"
        case "\"": return "tallgrass"
        case ":": return "gravel"
        case "=": return "sand"
        case "_": return "wood"
        case "t": return "tile"
        case "m": return "carpet"
        case "*": return "snow"
        case "o": return "mud"
        case "w": return "water"
        case "r": return "concrete"
        case "^": return "rock"
        default: return ground
        }
    }

    public static func tileName(_ c: Character, indoor: Bool) -> String {
        switch c {
        case "#": return indoor ? "wall" : "building wall"
        case "T": return "trees"
        case "^": return "rocky cliff"
        case "~": return "deep water"
        case "g": return "a steaming geyser vent"
        case "f": return "a waterfall"
        case "S": return "a sign"
        case "L": return "a toilet"
        case "H": return "a shower"
        case "K": return "a basin"
        case "B": return "a bed"
        case "F": return "the kitchen bench and fridge"
        case "C": return "the clinic counter"
        case "$": return "the shop counter"
        case "Q": return "the café counter"
        case "P": return "the ManaMon storage terminal"
        case "W": return "a wardrobe"
        case "A": return "a table"
        case "D": return "a door"
        case "E": return "the way out"
        case "\"": return "tall grass"
        case ",": return "grass"
        case ":": return "a gravel path"
        case "=": return "sand"
        case "_": return "boardwalk"
        case "t": return "tiled floor"
        case "m": return "carpet"
        case "*": return "snow"
        case "o": return "mud"
        case "w": return "shallow water"
        case "r": return "road"
        default: return indoor ? "floor" : "open ground"
        }
    }
}

