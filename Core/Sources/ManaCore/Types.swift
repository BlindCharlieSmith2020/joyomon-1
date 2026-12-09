// SPDX-License-Identifier: GPL-2.0-or-later
// The 14 Joyomon 1 types and the type chart. The chart is our own design for this game.
import Foundation

public enum PType: String, Codable, CaseIterable {
    case plain, bush, water, volcanic, stone, earth, sky, song, night, frost, critter, storm, ancient, steam, encouraging
    public var name: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
}

public enum TypeChart {
    /// attacking type -> (super effective against, not very effective against, no effect on)
    public static let table: [PType: (strong: [PType], weak: [PType], none: [PType])] = [
        .plain: ([], [.stone, .ancient], []),
        .bush: ([.water, .earth, .stone], [.volcanic, .sky, .critter, .bush, .frost], []),
        .water: ([.volcanic, .earth, .stone], [.water, .bush, .steam], []),
        .volcanic: ([.bush, .frost, .critter], [.water, .stone, .volcanic, .ancient], []),
        .stone: ([.volcanic, .sky, .frost, .critter], [.earth, .stone, .steam], []),
        .earth: ([.volcanic, .stone, .storm, .steam], [.bush, .critter], [.sky]),
        .sky: ([.bush, .critter, .earth], [.stone, .storm, .frost], []),
        .song: ([.night, .ancient, .sky], [.stone, .song, .storm], []),
        .night: ([.song, .critter, .ancient], [.night, .plain, .volcanic], []),
        .frost: ([.bush, .sky, .earth, .ancient], [.volcanic, .frost, .steam, .water], []),
        .critter: ([.bush, .night, .song], [.volcanic, .sky, .stone], []),
        .storm: ([.water, .sky, .steam], [.storm, .stone, .bush], [.earth]),
        .ancient: ([.ancient, .stone, .plain], [.song, .frost], []),
        .steam: ([.frost, .stone, .bush, .ancient], [.water, .steam, .volcanic], []),
        // 1.2.0: kind words cut through gloom, old grudges and bad moods, but can't shift a stubborn rock or another cheerleader.
        .encouraging: ([.night, .ancient, .storm], [.stone, .encouraging], []),
    ]

    public static func single(_ atk: PType, _ def: PType) -> Double {
        guard let row = table[atk] else { return 1 }
        if row.none.contains(def) { return 0 }
        if row.strong.contains(def) { return 2 }
        if row.weak.contains(def) { return 0.5 }
        return 1
    }

    public static func multiplier(_ atk: PType, _ defs: [PType]) -> Double {
        defs.reduce(1.0) { $0 * single(atk, $1) }
    }

    public static func phrase(_ m: Double) -> String? {
        if m == 0 { return "It has no effect." }
        if m >= 4 { return "It's extremely effective!" }
        if m > 1 { return "It's super effective!" }
        if m <= 0.25 { return "It barely has any effect." }
        if m < 1 { return "It's not very effective." }
        return nil
    }

    /// Spoken summary of one attacking type, for the type chart screen.
    public static func describeAttack(_ t: PType) -> String {
        let r = table[t]!
        var s = "\(t.name) moves."
        s += r.strong.isEmpty ? " Super effective against nothing." : " Super effective against " + joinAnd(r.strong.map { $0.name }) + "."
        if !r.weak.isEmpty { s += " Not very effective against " + joinAnd(r.weak.map { $0.name }) + "." }
        if !r.none.isEmpty { s += " No effect on " + joinAnd(r.none.map { $0.name }) + "." }
        return s
    }

    /// Spoken summary of what hurts a creature of these types.
    public static func describeDefence(_ defs: [PType]) -> String {
        var weak = [String](), resist = [String](), immune = [String]()
        for a in PType.allCases {
            let m = multiplier(a, defs)
            if m == 0 { immune.append(a.name) } else if m >= 4 { weak.append(a.name + " times 4") } else if m > 1 { weak.append(a.name) } else if m < 1 { resist.append(a.name) }
        }
        var s = "Weak to " + (weak.isEmpty ? "nothing" : joinAnd(weak)) + "."
        if !resist.isEmpty { s += " Resists " + joinAnd(resist) + "." }
        if !immune.isEmpty { s += " Not affected by " + joinAnd(immune) + "." }
        return s
    }
}
