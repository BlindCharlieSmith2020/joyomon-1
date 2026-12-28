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
    /// 1.3.0: come out onto this square (the street in front of a building) instead of a door square.
    public var at: P?
    public init(_ to: String, _ idx: Int, _ name: String, need: String? = nil, blocked: String = "", at: P? = nil) {
        self.to = to; self.toIndex = idx; self.name = name; self.need = need; self.blocked = blocked; self.at = at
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
    case stamp(String)                    // stamp the Tour Card for a town
    case trade                            // open the Trading Centre's trade list
    case need(String, Double)             // 1.3.0: change one of your needs (hunger, thirst, energy, hygiene, bladder, mood)
    case haptic(String)                   // 1.3.0: play a named haptic pattern
    case cue(String)                      // 1.3.0: show the lines so far, then start a sound and the haptic pattern of the same name (rides, zoo animals)
    case custom(String)                   // 1.2.0: a named scene in Version12.swift (gift centre, nurses, sleep clinic...)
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
    public var name: String
    public let rows: [[Character]]
    public var ground: String
    public let indoor: Bool
    public var music: String
    public var ambience: String
    public let town: String?
    public var warps: [Warp] = []
    public var npcs: [Character: NPC] = [:]
    public var signs: [String] = []
    public var encounters: [Enc] = []
    public var waterEnc: [Enc] = []
    public var warmth: Double = 0.5
    public var triggers: [Trigger] = []
    public var region: String
    /// Real streets, landmarks and spoken notes for maps built from data/towns/*.json.
    public var streetTown: StreetTown?
    public lazy var placeAt: [P: StreetPlace] = Dictionary((streetTown?.places ?? []).map { ($0.p, $0) }, uniquingKeysWith: { a, _ in a })
    public lazy var noteAt: [P: StreetNote] = Dictionary(((streetTown?.notes ?? []) + notes).map { ($0.p, $0) }, uniquingKeysWith: { a, _ in a })
    /// 1.3.0: interiors and buildings (data/interiors/*.json).
    public var notes: [StreetNote] = []
    public var intro: String?
    public var echo = false
    public var entrances: [P: Entrance] = [:]
    public var fixtures: [Character: (name: String, text: String)] = [:]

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

    public static let solid: Set<Character> = ["#", "T", "^", "~", "g", "f", "S", "L", "H", "K", "B", "F", "C", "$", "Q", "P", "W", "A", "h", "Y", "G", "O", "R", "J", "Z", "U", "X"]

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
        case "r": return "asphalt"
        case "p": return "footpath"
        case "k": return "kerb"
        case "^": return "rock"
        case "u": return "concrete"
        case "v": return "driveway"
        case "x": return "metal"
        case "z": return "ramp"
        case "c": return "concrete"
        case "b": return "metal"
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
        case "P": return "the Joyomon storage terminal"
        case "W": return "a wardrobe"
        case "X": return "the Reality Portal"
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
        case "p": return "footpath"
        case "k": return "a kerb crossing"
        case "h": return "houses and buildings"
        case "Y": return "a building"
        case "u": return "a speed bump"
        case "v": return "a driveway"
        case "x": return "a metal step"
        case "z": return "a ramp"
        case "c": return "the garage floor"
        case "b": return "a bridge"
        case "G": return "shelves"
        case "O": return "a row of chairs"
        case "R": return "a desk"
        case "J": return "a bookcase"
        case "Z": return "the counter"
        case "U": return "the stage"
        default: return indoor ? "floor" : "open ground"
        }
    }
}


// MARK: - street towns

public struct StreetPlace {
    public let p: P
    public let name: String
    public let what: String
    public let walk: Bool
    public init(_ x: Int, _ y: Int, _ name: String, _ what: String, walk: Bool = false) { p = P(x, y); self.name = name; self.what = what; self.walk = walk }
}

public struct StreetDoor {
    public let p: P
    public let to: String
    public let name: String
    public init(_ x: Int, _ y: Int, _ to: String, _ name: String) { p = P(x, y); self.to = to; self.name = name }
}

/// 1.3.0: a building square on a map and where walking into it takes you.
public struct Entrance {
    public let p: P
    public let to: String
    public let index: Int
    public let front: P
    public let name: String
}

public struct StreetNote {
    public let p: P
    public let text: String
    public let sound: String
    public let haptic: String
    public init(_ x: Int, _ y: Int, _ text: String, _ sound: String, _ haptic: String) { p = P(x, y); self.text = text; self.sound = sound; self.haptic = haptic }
}

/// A map built from real street data (tools/osm_towns.py and tools/handmade_towns.py write data/towns/*.json).
public struct StreetTown {
    public let id: String
    public let name: String
    public let metres: Double
    public let streets: [String]
    public let roadKinds: [String]
    let streetRows: [[Character]]
    let corners: [P: (Int, Int)]
    public let places: [StreetPlace]
    public let doors: [StreetDoor]
    public let notes: [StreetNote]
    static let chars = Array("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!$%&()*+,-/:;<=>?@[]^_`{|}~")
    static let index: [Character: Int] = Dictionary(uniqueKeysWithValues: chars.enumerated().map { ($1, $0) })

    init(id: String, name: String, metres: Double, streets: [String], roadKinds: [String] = [], streetRows: [String], corners: [[Int]], places: [StreetPlace], doors: [StreetDoor], notes: [StreetNote]) {
        self.id = id; self.name = name; self.metres = metres; self.streets = streets; self.roadKinds = roadKinds
        self.streetRows = streetRows.map { Array($0) }
        var c = [P: (Int, Int)]()
        for k in corners where k.count == 4 { c[P(k[0], k[1])] = (k[2], k[3]) }
        self.corners = c
        self.places = places; self.doors = doors; self.notes = notes
    }

    public func street(at p: P) -> String? {
        guard p.y >= 0, p.y < streetRows.count, p.x >= 0, p.x < streetRows[p.y].count, let i = StreetTown.index[streetRows[p.y][p.x]], i < streets.count else { return nil }
        return streets[i]
    }
    /// What sort of street this is: "a main road", "a quiet street", and so on.
    public func kind(at p: P) -> String? {
        guard let name = street(at: p), let i = streets.firstIndex(of: name), i < roadKinds.count else { return nil }
        return roadKinds[i]
    }
    public func corner(at p: P) -> (String, String)? {
        guard let (a, b) = corners[p], a < streets.count, b < streets.count else { return nil }
        return (streets[a], streets[b])
    }
    /// How a square is announced when you step onto it: "Bank Street", or "the corner of Bank Street and Rathbone Street".
    public func label(at p: P) -> String? {
        if let (a, b) = corner(at: p) { return "Corner of \(a) and \(b)" }
        return street(at: p)
    }
    public var intersectionPoints: [(at: P, streets: [String])] {
        corners.compactMap { p, pair in
            guard pair.0 < streets.count, pair.1 < streets.count else { return nil }
            return (p, [streets[pair.0], streets[pair.1]])
        }
    }
    public func streetTiles(_ street: String) -> [P] {
        guard let i = streets.firstIndex(of: street) else { return [] }
        let ch = StreetTown.chars[i]
        var out: [P] = []
        for (y, row) in streetRows.enumerated() {
            for (x, c) in row.enumerated() where c == ch { out.append(P(x, y)) }
        }
        return out
    }
    /// The square of a street nearest to p.
    public func nearest(_ street: String, to p: P) -> P? {
        guard let i = streets.firstIndex(of: street) else { return nil }
        let ch = StreetTown.chars[i]
        var best: P?, bd = Int.max
        for (y, row) in streetRows.enumerated() {
            for (x, c) in row.enumerated() where c == ch {
                let d = abs(x - p.x) + abs(y - p.y)
                if d < bd { bd = d; best = P(x, y) }
            }
        }
        return best
    }
}
