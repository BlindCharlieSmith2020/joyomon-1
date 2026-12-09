// SPDX-License-Identifier: GPL-2.0-or-later
// Joyomon 1: New Zealand and the Pleasures of Life Itself 1.3.0: regional forms. Each region (RegionalData, written by tools/regional.py) has three
// Joyomon that look and behave differently there. Wild Joyomon met in a region come in its form; a regional
// Joyomon keeps its region when it evolves, if what it grows into has a form for that region. All original.
import Foundation

public enum Regional {
    /// Adds each species' regional forms after its other forms.
    static func extend(_ base: [Species]) -> [Species] {
        base.map { sp in
            let extra = RegionalData.forms.filter { $0.1 == sp.key }.map { Form(name: $0.2, types: $0.3, region: $0.0) }
            if extra.isEmpty { return sp }
            return Species(num: sp.num, key: sp.key, name: sp.name, english: sp.english, forms: sp.forms + extra, base: sp.base, gender: sp.gender,
                           catchRate: sp.catchRate, xp: sp.xp, learn: sp.learn, evo: sp.evo, diet: sp.diet, note: sp.note, legendary: sp.legendary)
        }
    }

    /// The region id a map belongs to, from its town.
    public static func region(of m: GameMap) -> String? { region(ofTown: m.town ?? m.region) }

    public static func region(ofTown town: String) -> String? {
        RegionalData.regions.first { $0.3.contains(town) }?.0
    }

    public static func formIndex(_ species: String, region: String?) -> Int? {
        guard let r = region, let sp = Dex.byKey[species] else { return nil }
        return sp.forms.firstIndex { $0.region == r }
    }

    public static func regionName(_ id: String) -> String { RegionalData.regions.first { $0.0 == id }?.2 ?? id }

    static let waterSpecies: Set<String> = ["tuna", "tupoupou", "koura", "hoiho", "tawaki", "korora", "kekeno", "whio"]

    /// Makes sure every regional form can be met: each one joins the wild Joyomon of the region's routes and towns
    /// that already have tall grass (or water, for water Joyomon), at the levels found there.
    static func addEncounters(_ m: inout [String: GameMap]) {
        for (region, species, _, _) in RegionalData.forms {
            guard let idx = formIndex(species, region: region) else { continue }
            let hosts = m.values.filter { self.region(of: $0) == region && !($0.encounters.isEmpty && $0.waterEnc.isEmpty) }.sorted { a, b in
                (a.id.hasPrefix("r") && a.id.count == 2 ? 0 : 1, a.id) < (b.id.hasPrefix("r") && b.id.count == 2 ? 0 : 1, b.id)
            }
            guard let host = hosts.first(where: { h in !(h.encounters + h.waterEnc).contains { $0.species == species } }) ?? hosts.first else { continue }
            if (host.encounters + host.waterEnc).contains(where: { $0.species == species }) { continue }
            let levels = (host.encounters + host.waterEnc).flatMap { [$0.minL, $0.maxL] }
            let lo = levels.min() ?? 5, hi = max(lo + 2, levels.max() ?? 8)
            let e = Enc(species, lo, hi, 6, form: idx)
            if waterSpecies.contains(species) && !host.waterEnc.isEmpty { host.waterEnc.append(e) } else { host.encounters.append(e) }
        }
    }

    /// Every regional form as (region, species, form name).
    public static var all: [(String, String, String)] { RegionalData.forms.map { ($0.0, $0.1, $0.2) } }
}
