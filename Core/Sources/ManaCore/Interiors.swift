// SPDX-License-Identifier: GPL-2.0-or-later
// Joyomon 1: New Zealand and the Pleasures of Life Itself 1.3.0: every shop and building. tools/buildings.py and tools/specials.py write the interiors
// and entrances to data/interiors/*.json (shared with the Android port); tools/maps.py copies them into InteriorFiles (bundled resources).
// Building names and positions: (c) OpenStreetMap contributors, ODbL 1.0. Layouts, people and lines are invented.
import Foundation

enum Interiors {
    static func acts(_ any: Any?) -> [Act] {
        guard let list = any as? [Any] else { return [] }
        return list.compactMap { act($0) }
    }

    static func act(_ any: Any) -> Act? {
        guard let a = any as? [Any], let kind = a.first as? String else { return nil }
        func s(_ i: Int) -> String { i < a.count ? (a[i] as? String ?? "") : "" }
        func n(_ i: Int) -> Double { i < a.count ? ((a[i] as? NSNumber)?.doubleValue ?? 0) : 0 }
        switch kind {
        case "say": return .say(s(1))
        case "line": return .line(s(1), s(2))
        case "narrate": return .narrate(s(1))
        case "set": return .set(s(1))
        case "give": return .give(s(1), Int(n(2)))
        case "money": return .money(Int(n(1)))
        case "heal": return .heal
        case "shop": return .shop(s(1))
        case "sound": return .sound(s(1))
        case "haptic": return .haptic(s(1))
        case "cue": return .cue(s(1))
        case "need": return .need(s(1), n(2))
        case "custom": return .custom(s(1))
        case "activity": return .activity(s(1))
        case "travel": return .travel
        case "warp": return .warp(s(1), Int(n(2)))
        case "if": return .ifFlag(s(1), acts(a.count > 2 ? a[2] : nil), acts(a.count > 3 ? a[3] : nil))
        case "choice":
            let opts = (a.count > 2 ? a[2] as? [Any] : nil) ?? []
            return .choice(s(1), opts.compactMap { o in
                guard let pair = o as? [Any], let label = pair.first as? String else { return nil }
                return (label, acts(pair.count > 1 ? pair[1] : nil))
            })
        default: return nil
        }
    }

    static func point(_ any: Any?) -> P? {
        guard let a = any as? [Any], a.count == 2, let x = (a[0] as? NSNumber)?.intValue, let y = (a[1] as? NSNumber)?.intValue else { return nil }
        return P(x, y)
    }

    /// Adds every interior map and every building entrance to the world.
    static func build(_ m: inout [String: GameMap]) {
        var entrances: [[String: Any]] = []
        for text in InteriorData.files() {
            guard let data = text.data(using: .utf8), let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            for mo in (o["maps"] as? [[String: Any]]) ?? [] {
                guard let id = mo["id"] as? String, let rows = mo["rows"] as? [String] else { continue }
                let town = mo["town"] as? String
                let g = GameMap(id: id, name: mo["name"] as? String ?? id, rows: rows, ground: mo["ground"] as? String ?? "wood",
                                indoor: mo["indoor"] as? Bool ?? true, music: mo["music"] as? String ?? "mus_whangarei_city",
                                ambience: mo["amb"] as? String ?? "amb_indoor", town: town, region: town ?? id)
                g.intro = mo["intro"] as? String
                g.echo = mo["echo"] as? Bool ?? false
                if let w = (mo["warmth"] as? NSNumber)?.doubleValue { g.warmth = w }
                g.warps = ((mo["warps"] as? [[String: Any]]) ?? []).map { w in
                    Warp(w["to"] as? String ?? "", (w["index"] as? NSNumber)?.intValue ?? 0, w["name"] as? String ?? "a door", at: point(w["at"]))
                }
                for (k, v) in (mo["npcs"] as? [String: [String: Any]]) ?? [:] {
                    guard let c = k.first else { continue }
                    var talks = ((v["talks"] as? [[String: Any]]) ?? []).map { t in
                        Talk(need: t["need"] as? [String] ?? [], not: t["not"] as? [String] ?? [], acts(t["acts"]))
                    }
                    // Staff offer the real services of this place, not just a chat:
                    // a hairdresser cuts hair, a massage clinic gives massages, a
                    // library lends audiobooks. Story/custom scripts are left alone.
                    if c == "1", let first = talks.first,
                       talks.allSatisfy({ talk in talk.acts.allSatisfy { act in
                           switch act { case .say, .line, .narrate, .shop, .sound, .haptic, .cue, .need: return true; default: return false }
                       } }) {
                        var acts = first.acts
                        var shopActs: [Act] = []
                        acts.removeAll { act in
                            if case .shop = act { shopActs.append(act); return true }
                            return false
                        }
                        var options: [(String, [Act])] = [("Use the services here", [.custom("building_services")])]
                        if !shopActs.isEmpty { options.append(("Browse and buy", shopActs)) }
                        options.append(("Just looking around, thanks", [.say("Of course. Take your time, and sing out if you need anything.")]))
                        acts.append(.choice("What would you like to do here?", options))
                        talks[0] = Talk(need: first.need, not: first.not, acts)
                        if let intro = g.intro, !intro.contains("services here") {
                            g.intro = intro + " Talk to the staff to use the services here."
                        }
                    }
                    g.npcs[c] = NPC(v["name"] as? String ?? "Someone", v["what"] as? String ?? "someone", talks, sound: v["sound"] as? String)
                }
                for (k, v) in (mo["fixtures"] as? [String: [String]]) ?? [:] where v.count == 2 {
                    if let c = k.first { g.fixtures[c] = (v[0], v[1]) }
                }
                g.notes = ((mo["notes"] as? [[String: Any]]) ?? []).map { n in
                    StreetNote((n["x"] as? NSNumber)?.intValue ?? 0, (n["y"] as? NSNumber)?.intValue ?? 0, n["text"] as? String ?? "", n["sound"] as? String ?? "", n["haptic"] as? String ?? "")
                }
                m[id] = g
            }
            entrances += (o["entrances"] as? [[String: Any]]) ?? []
        }
        for e in entrances {
            guard let mid = e["map"] as? String, let map = m[mid], let to = e["to"] as? String, let front = point(e["front"]),
                  let x = (e["x"] as? NSNumber)?.intValue, let y = (e["y"] as? NSNumber)?.intValue else { continue }
            map.entrances[P(x, y)] = Entrance(p: P(x, y), to: to, index: (e["index"] as? NSNumber)?.intValue ?? 0, front: front,
                                              name: (e["what"] as? String) ?? (e["name"] as? String ?? "a building"))
        }
    }
}


/// The interiors JSON files bundled with ManaCore (Core/Sources/ManaCore/InteriorFiles, written by tools/maps.py).
enum InteriorData {
    static func files() -> [String] {
        let fm = FileManager.default
        var urls: [URL] = []
        if let dir = Bundle.module.url(forResource: "InteriorFiles", withExtension: nil),
           let list = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            urls = list.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
        }
        return urls.compactMap { try? String(contentsOf: $0, encoding: .utf8) }
    }
}
