// SPDX-License-Identifier: GPL-2.0-or-later
// One ManaMon: stats, levels, moves, gender, form, nickname and care needs.
import Foundation

public struct MoveSlot: Codable, Equatable {
    public var id: String
    public var pp: Int
    public init(_ id: String) { self.id = id; self.pp = Moves.get(id).pp }
    public var move: Move { Moves.get(id) }
}

public final class Creature: Codable {
    public var uid: String
    public var species: String
    public var nickname: String?
    public var level: Int
    public var xp: Int
    public var hp: Int
    public var gender: String          // female, male, none
    public var form: Int
    public var ivs: [Int]
    public var moves: [MoveSlot]
    public var status: Status?
    // Care, 0 (needs attention) ... 100 (fully looked after)
    public var hunger: Double = 80
    public var thirst: Double = 80
    public var clean: Double = 80
    public var energy: Double = 90
    public var happy: Double = 70
    public var bond: Double = 30
    public var metAt: String = ""
    public var shiny: Bool = false
    /// The level at which the player last stopped this creature evolving; it asks again at the next level up.
    public var declinedEvoLevel: Int?

    public init(species: String, level: Int, rng: inout RNG, form: Int = 0, warmth: Double = 0.5) {
        let sp = Dex.get(species)
        self.uid = String(rng.next(), radix: 36)
        self.species = species
        self.level = max(1, min(100, level))
        self.xp = Creature.xpFor(self.level)
        self.form = min(form, sp.forms.count - 1)
        self.ivs = (0..<6).map { _ in rng.int(0, 15) }
        switch sp.gender {
        case .ratio(let f): gender = rng.chance(f) ? "female" : "male"
        case .none: gender = "none"
        case .temperature: gender = rng.chance(0.25 + 0.5 * warmth) ? "male" : "female"
        }
        self.moves = []
        self.hp = 1
        self.shiny = rng.int(0, 511) == 0
        resetMoves()
        hp = maxHP
    }

    public var sp: Species { Dex.get(species) }
    public var name: String { (nickname?.isEmpty == false) ? nickname! : sp.name }
    public var types: [PType] { sp.forms[min(form, sp.forms.count - 1)].types }
    public var formName: String { sp.forms[min(form, sp.forms.count - 1)].name }
    public var fainted: Bool { hp <= 0 }

    public var they: String { gender == "female" ? "she" : gender == "male" ? "he" : "it" }
    public var their: String { gender == "female" ? "her" : gender == "male" ? "his" : "its" }
    public var genderWord: String {
        switch gender { case "female": return "female"; case "male": return "male"; default: return "no gender" }
    }

    public static func xpFor(_ level: Int) -> Int { level <= 1 ? 0 : level * level * level }

    public func stat(_ i: Int) -> Int {
        let b = sp.base[i], iv = ivs[i]
        if i == 0 { return (2 * b + iv) * level / 100 + level + 10 }
        return (2 * b + iv) * level / 100 + 5
    }
    public var maxHP: Int { stat(0) }

    public func resetMoves() {
        let known = sp.learn.filter { $0.0 <= level }.map { $0.1 }
        var ids = [String]()
        for m in known.reversed() where !ids.contains(m) { ids.append(m); if ids.count == 4 { break } }
        moves = ids.reversed().map { MoveSlot($0) }
    }

    public func healFully() {
        hp = maxHP
        status = nil
        for i in moves.indices { moves[i].pp = moves[i].move.pp }
    }

    /// Average of the care needs, 0...100.
    public var careAverage: Double { (hunger + thirst + clean + energy + happy) / 5 }

    /// The need that most wants attention, if any is low.
    public var lowestNeed: (String, Double) {
        [("hungry", hunger), ("thirsty", thirst), ("grubby", clean), ("tired", energy), ("unhappy", happy)].min { $0.1 < $1.1 }!
    }

    public func careWord(_ v: Double) -> String {
        v >= 80 ? "great" : v >= 55 ? "good" : v >= 30 ? "okay" : v >= 15 ? "low" : "very low"
    }

    public func careSummary() -> String {
        "\(name): food \(careWord(hunger)), water \(careWord(thirst)), cleanliness \(careWord(clean)), energy \(careWord(energy)), happiness \(careWord(happy)), bond \(bondWord)."
    }

    public var bondWord: String {
        bond >= 90 ? "best friends" : bond >= 70 ? "very close" : bond >= 45 ? "friendly" : bond >= 20 ? "getting to know you" : "wary"
    }

    public func displayTypes() -> String { types.map { $0.name }.joined(separator: " and ") }

    public func summary() -> String {
        var s = "\(name)"
        if nickname != nil && nickname != "" { s += ", a \(sp.name)" }
        if !formName.isEmpty { s += ", \(formName) form" }
        s += ". Level \(level), \(genderWord). \(displayTypes()) type. Health \(hp) of \(maxHP)."
        if let st = status { s += " \(st.adjective.capitalized)." }
        if fainted { s += " Fainted." }
        return s
    }

    public func fullSummary() -> String {
        var s = summary()
        s += " Attack \(stat(1)), defence \(stat(2)), song power \(stat(3)), spirit \(stat(4)), speed \(stat(5))."
        if level < 100 { s += " \(Creature.xpFor(level + 1) - xp) experience to the next level." }
        s += " Moves: " + moves.map { "\($0.move.name), \($0.move.type.name), \($0.pp) of \($0.move.pp) uses" }.joined(separator: "; ") + "."
        s += " " + careSummary()
        if shiny { s += " It has unusually bright colours." }
        if !metAt.isEmpty { s += " Met at \(metAt)." }
        return s
    }

    /// Moves newly learned at this level that the creature does not already know.
    public func movesLearnedAt(_ lv: Int) -> [String] {
        sp.learn.filter { $0.0 == lv }.map { $0.1 }.filter { id in !moves.contains { $0.id == id } }
    }

    /// The species this creature evolves into now, if any (checked after a level up).
    public func evolutionReady(map: String = "", night: Bool = false) -> String? {
        for e in sp.evo {
            switch e {
            case .level(let lv, let to): if level >= lv { return to }
            case .bond(let b, let to): if Double(b) <= bond { return to }
            case .item: break
            case .night(let lv, let to): if night && level >= lv { return to }
            case .day(let lv, let to): if !night && level >= lv { return to }
            case .location(let lv, let place, let to): if level >= lv && (EvoPlaces.places[place]?.contains(map) ?? false) { return to }
            }
        }
        return nil
    }

    /// The species an evolution item turns this creature into, if any.
    public func itemEvolution(_ item: String) -> String? {
        for e in sp.evo { if case .item(let i, let to) = e, i == item, to != species { return to } }
        return nil
    }

    public func evolve(into key: String) {
        let oldMax = maxHP
        let region = sp.forms[min(form, sp.forms.count - 1)].region
        species = key
        form = Regional.formIndex(key, region: region) ?? 0   // 1.3.0: a regional ManaMon grows into the same region's form
        hp = max(1, hp + (maxHP - oldMax))
    }
}
