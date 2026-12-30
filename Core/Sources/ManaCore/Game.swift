// SPDX-License-Identifier: GPL-2.0-or-later
// Playing the game: walking the overworld, talking, story scripts, encounters, travel, the clock, needs and
// world sounds. Battles are in GameBattle.swift and the menus in GameMenus.swift.
import Foundation

public let BADGE_NAMES = ["Kauri", "Cone", "Geyser", "Summit", "Gale", "Tide", "Fiord", "Aurora"]
public let STARTERS = ExtrasData.starters.map { $0.key }   // seven choices since 1.2.0, listed in data/extras_1_2.json

// MARK: - the overworld screen

public final class ExploreScreen: Screen {
    var held: Dir?
    var heldShift = false
    var stepWait = 0.0
    var path: [P] = []
    var pathGoal: String?
    var lastBump = ""
    var poiIndex = -1
    var footN = 0
    var lastTrigger: String?
    var reminderBand: [String: Int] = [:]
    var careBand: [String: Int] = [:]
    public var busy = false

    public override var context: InputContext { .explore }
    public override func title() -> String { app.currentMap.name }

    public override func onShow() {
        app.enterMapAudio()
        app.updateLoops()
        app.say(app.whereText(short: true), true)
        app.checkChapter()
    }

    public func releaseHeld() { held = nil; path = [] }

    public override func key(_ ev: KeyEvent) {
        if !path.isEmpty && ev.k != .speakCurrent { path = []; app.say("Stopped.", true) }
        switch ev.k {
        case .up, .down, .left, .right:
            let dir: Dir = ev.k == .up ? .north : ev.k == .down ? .south : ev.k == .left ? .west : .east
            if ev.shift {
                app.d.facing = dir
                app.say("Facing \(dir.rawValue). \(app.aheadText())", true)
                return
            }
            held = dir
            stepWait = 0
            app.tryStep(dir)
            stepWait = app.stepInterval
        case .enter, .space: app.interact()
        case .escape: app.openPauseMenu()
        case .f1: app.showHelp()
        case .ctrl: app.host?.stopSpeech()
        case .speakCurrent: app.say(app.lastExploreText.isEmpty ? app.whereText(short: false) : app.lastExploreText, true)
        case .char("l"): app.say(app.lookAround(), true)
        case .char("c"): app.say(app.whereText(short: false), true)
        case .char("o"): app.say(app.objectiveText(), true)
        case .char("t"): app.say("It's \(app.d.timeText). " + (app.d.night ? "It's night." : "It's daytime.") + " Money: $\(app.d.money).", true)
        case .char("n"): app.say(app.d.needs.statusText(), true)
        case .char("k"): app.say(app.teamQuickText(), true)
        case .char("v"): app.say(app.scanText(), true)
        case .char(","): app.turnInPlace(left: true)
        case .char("."): app.turnInPlace(left: false)
        case .char("["), .char("]"): cyclePoi(ev.k == .char("]") ? 1 : -1)
        case .char("g"): walkToPoi()
        case .char("r"):
            if ev.shift { app.push(Reader(app, "Recent messages", Array(app.history.suffix(30).reversed()))) }
            else { app.say(app.caption, true) }
        case .char("m"): app.openPauseMenu()
        case .char("b"): app.openBag()
        case .char("p"): app.openTeam()
        case .char("s"): app.saveGame()
        default: break
        }
    }

    public override func keyUp(_ ev: KeyEvent) {
        switch ev.k {
        case .up, .down, .left, .right:
            let dir: Dir = ev.k == .up ? .north : ev.k == .down ? .south : ev.k == .left ? .west : .east
            if held == dir { held = nil }
        default: break
        }
    }

    public override func update(_ dt: Double) {
        guard app.stack.last === self else { held = nil; return }
        stepWait -= dt
        if stepWait > 0 { return }
        if !path.isEmpty {
            let next = path.removeFirst()
            let delta = next - app.pos
            let dir = Dir.allCases.first { $0.delta == delta } ?? .north
            if !app.tryStep(dir) { path = [] }
            stepWait = app.stepInterval
            if path.isEmpty, let g = pathGoal { pathGoal = nil; app.say("You've reached \(g). \(app.aheadText())", false) }
            return
        }
        if let h = held {
            app.tryStep(h)
            stepWait = app.stepInterval
        }
    }

    func cyclePoi(_ d: Int) {
        let list = app.pointsOfInterest()
        guard !list.isEmpty else { app.say("Nothing nearby.", true); return }
        poiIndex = ((poiIndex + d) % list.count + list.count) % list.count
        let p = list[poiIndex]
        app.sfx("poi_ping", pan: app.panFor(p.at))
        app.say("\(p.name), \(describeOffset(p.at - app.pos)). \(poiIndex + 1) of \(list.count). Press G to walk there.", true)
    }

    func walkToPoi() {
        let list = app.pointsOfInterest()
        guard !list.isEmpty else { app.say("Nothing nearby to walk to. Use left and right brackets to pick something first.", true); return }
        if poiIndex < 0 || poiIndex >= list.count { poiIndex = 0 }
        let target = list[poiIndex]
        guard let route = app.findPath(to: target.at, enterIt: target.walkInto) else {
            app.say("You can't find a way to \(target.name) from here.", true); return
        }
        if route.isEmpty { app.say("You're already at \(target.name). \(app.aheadText())", true); return }
        path = route
        pathGoal = target.name
        app.say("Walking to \(target.name). Press any key to stop.", true)
        stepWait = 0
    }
}

public struct Poi {
    public let name: String
    public let at: P
    public let walkInto: Bool
    public var street = false
    public init(name: String, at: P, walkInto: Bool, street: Bool = false) { self.name = name; self.at = at; self.walkInto = walkInto; self.street = street }
}

// MARK: - the world

extension GameApp {
    public var currentMap: GameMap { World.maps[d.map] ?? World.map("whangarei_home") }
    public var pos: P {
        get { P(d.x, d.y) }
        set { d.x = newValue.x; d.y = newValue.y }
    }
    public var stepInterval: Double {
        let base = Realified.stepInterval(timing: set.service_timing, slow: set.needs != "off" && d.needs.slow)
        var interval = base
        if let sensation = currentSensation, sensation.condition { interval *= 1.25 }
        guard currentSickness != nil else { return interval }
        return interval * (set.sickness_intensity == "punishing" ? 1.8 : set.sickness_intensity == "realistic" ? 1.35 : 1.0)
    }

    var lastExploreText: String { caption }

    public func npcVisible(_ n: NPC) -> Bool {
        if let s = n.showIf, !d.flags.contains(s) { return false }
        if let h = n.hideIf, d.flags.contains(h) { return false }
        return true
    }

    public func npcAt(_ p: P) -> (Character, NPC)? {
        let m = currentMap
        let t = m.tile(p)
        guard t.isNumber, let n = m.npcs[t], npcVisible(n) else { return nil }
        return (t, n)
    }

    public func blocked(_ p: P) -> Bool {
        // The Reality Portal stands in every clinic waiting area and in
        // Charlie's bedroom; it is a fixture you interact with, not floor.
        if RealityPortal.portalAt(mapID: d.map) == p { return true }
        let t = currentMap.tile(p)
        if t.isNumber { return npcAt(p) != nil }
        if t == "Y" && currentMap.entrances[p] != nil { return false }
        return GameMap.solid.contains(t)
    }

    func fixtureName(_ t: Character, at p: P? = nil) -> String {
        if let p, RealityPortal.portalAt(mapID: d.map) == p { return RealityPortal.label(mapID: d.map) }
        if let f = currentMap.fixtures[t] { return f.name }
        if t == "Y", let p = p, let e = currentMap.entrances[p] {
            let what = currentMap.placeAt[p]?.what ?? e.name
            return what + ". Walk in to go inside"
        }
        if t == "Y", let p = p, let pl = currentMap.placeAt[p] {
            if MaunuGate.isArmstrongAvenue(name: pl.name, what: pl.what) {
                return pl.what + ". The gate is locked with a keypad. Walk in to enter the code"
            }
            return pl.what
        }
        if t == "h" { return currentMap.indoor ? "a wall" : "a house or building. Walk in to explore inside" }
        if t == "Y", let p = p, let pl = currentMap.placeAt[p], Buildings.enterable(name: pl.name, what: pl.what) {
            return pl.what + ". Walk in to go inside"
        }
        if t == "Q" && d.map.hasSuffix("_clinic") { return "the clinic shop counter" }
        if t == "F" && d.map.hasSuffix("_dairy") { return "the drinks fridge" }
        return GameMap.tileName(t, indoor: currentMap.indoor)
    }

    public func panFor(_ p: P) -> Double { max(-1, min(1, Double(p.x - pos.x) / 5)) }

    // MARK: entering maps

    public func enterWorld() {
        restoreBuildingVisit()
        stack = []
        let e = ExploreScreen(self)
        push(e)
    }

    func enterMapAudio() {
        let m = currentMap
        music(m.music)
        if m.indoor && m.ambience == "amb_indoor" {
            ambience(BuildingSounds.ambience(Buildings.kind(name: m.name, what: m.npcs["1"]?.what ?? "", intro: m.intro ?? "")))
        } else {
            ambience(m.ambience)
        }
    }

    public func whereText(short: Bool) -> String {
        let m = currentMap
        var s = "\(m.name)."
        if !short {
            s += " Column \(d.x + 1) of \(m.width), row \(d.y + 1) of \(m.height), facing \(d.facing.rawValue)."
            if let st = m.streetTown?.label(at: pos) { s += " On \(st)." }
            s += " " + mapRealText()
            if let town = m.town, !m.indoor || true { s += " " + regionText(town) }
        }
        s += " " + aheadText()
        s += portalWhereText()
        return s
    }

    func regionText(_ town: String) -> String {
        let island = Story.towns.first { $0.id == town }?.island ?? ""
        return island == "south" ? "Te Waipounamu, the South Island." : island == "rakiura" ? "Rakiura, Stewart Island." : "Te Ika-a-Māui, the North Island."
    }

    public func aheadText() -> String {
        let p = pos + d.facing.delta
        if let (_, n) = npcAt(p) { return "Ahead: \(n.what)." }
        let t = currentMap.tile(p)
        if t == "D" || t == "E", let wi = currentMap.warpIndex(p), wi < currentMap.warps.count { return "Ahead: \(currentMap.warps[wi].name)." }
        if t.isNumber { return "Ahead: \(GameMap.tileName(currentMap.indoor ? "." : ",", indoor: currentMap.indoor))." }
        if t == "r" || t == "u", let st = currentMap.streetTown?.label(at: p) { return "Ahead: \(st)\(t == "u" ? ", a speed bump" : "")." }
        if t == "p", let st = currentMap.streetTown?.street(at: p) { return "Ahead: the footpath, \(st)." }
        if t == "k", let st = currentMap.streetTown?.street(at: p) { return "Ahead: a kerb crossing, \(st)." }
        return "Ahead: \(fixtureName(t, at: p))."
    }

    public func lookAround() -> String {
        var parts = [String]()
        for dir in [Dir.north, .east, .south, .west] {
            var desc = ""
            for k in 1...6 {
                let p = pos + P(dir.delta.x * k, dir.delta.y * k)
                if let (_, n) = npcAt(p) { desc = "\(n.what), \(plural(k, "step"))"; break }
                let t = currentMap.tile(p)
                if t == "D" || t == "E", let wi = currentMap.warpIndex(p), wi < currentMap.warps.count { desc = "\(currentMap.warps[wi].name), \(plural(k, "step"))"; break }
                if RealityPortal.portalAt(mapID: d.map) == p { desc = k == 1 ? "\(fixtureName(t, at: p)) right beside you" : "\(fixtureName(t, at: p)) after \(plural(k - 1, "step"))"; break }
                if GameMap.solid.contains(t) && !t.isNumber { desc = k == 1 ? "\(fixtureName(t, at: p)) right beside you" : "\(fixtureName(t, at: p)) after \(plural(k - 1, "step"))"; break }
                if t == "\"" && k <= 2 { desc = "tall grass, \(plural(k, "step"))"; break }
            }
            if desc.isEmpty { desc = "open for at least 6 steps" }
            if let st = currentMap.streetTown?.street(at: pos + dir.delta), currentMap.tile(pos + dir.delta) != "h" { desc = "\(st), " + desc }
            parts.append("\(dir.rawValue.capitalized): \(desc)")
        }
        let here = currentMap.streetTown?.label(at: pos) ?? GameMap.tileName(currentMap.tile(pos), indoor: currentMap.indoor)
        return parts.joined(separator: ". ") + ". Under your feet: \(here)."
    }

    public func pointsOfInterest() -> [Poi] {
        let m = currentMap
        var out = [Poi]()
        for (c, p) in m.npcPositions { if let n = m.npcs[c], npcVisible(n) { out.append(Poi(name: n.what, at: p, walkInto: false)) } }
        for (i, p) in m.warpPositions.enumerated() where i < m.warps.count { out.append(Poi(name: m.warps[i].name, at: p, walkInto: true)) }
        for (i, p) in m.signPositions.enumerated() { out.append(Poi(name: "sign \(i + 1)", at: p, walkInto: false)) }
        let fixtures: [Character] = ["L", "H", "K", "B", "F", "C", "$", "Q", "P", "W"]
        var seen = Set<Character>()
        for (y, row) in m.rows.enumerated() {
            for (x, t) in row.enumerated() where fixtures.contains(t) && !seen.contains(t) {
                seen.insert(t)
                out.append(Poi(name: fixtureName(t), at: P(x, y), walkInto: false))
            }
        }
        for pl in m.streetTown?.places ?? [] { out.append(Poi(name: pl.what, at: pl.p, walkInto: pl.walk || m.entrances[pl.p] != nil || Buildings.enterable(name: pl.name, what: pl.what))) }
        if !m.indoor, let h = nearest(Set(["h"]), radius: 30) { out.append(Poi(name: "the nearest house or building, walk in to explore", at: h, walkInto: true)) }
        for (p, e) in m.entrances where m.placeAt[p] == nil { out.append(Poi(name: e.name, at: p, walkInto: true)) }
        if let st = m.streetTown {
            let here = st.street(at: pos)
            for name in st.streets where name != here {
                if let p = st.nearest(name, to: pos) { out.append(Poi(name: name, at: p, walkInto: true, street: true)) }
            }
        }
        if let g = nearest(Set(["\""]), radius: 30) { out.append(Poi(name: "tall grass", at: g, walkInto: true)) }
        if let w = nearest(Set(["w"]), radius: 30) { out.append(Poi(name: "shallow water", at: w, walkInto: true)) }
        func dist(_ p: P) -> Int { abs(p.x - pos.x) + abs(p.y - pos.y) }
        return out.sorted { dist($0.at) != dist($1.at) ? dist($0.at) < dist($1.at) : $0.name < $1.name }
    }

    /// Beacon scan (V): people, doors and exits, and objects, nearest first,
    /// each with its distance in steps and its compass bearing from you.
    public func scanText() -> String {
        let hits = Beacon.sorted(pointsOfInterest().filter { !$0.street }
            .map { Beacon.hit(name: $0.name, at: $0.at, from: pos) })
        if hits.isEmpty { return mapRealText() + " Nothing else nearby." }
        return mapRealText() + " Nearby, nearest first: " + hits.prefix(8).map { $0.text }.joined(separator: ". ") + "."
    }

    /// Turn on the spot without stepping (comma turns left, full stop turns
    /// right; Shift and an arrow still faces that way directly). The wall
    /// sonar is cardinal, so it does not change as you turn: north stays
    /// north, which is how you keep your bearings.
    public func turnInPlace(left: Bool) {
        d.facing = left ? d.facing.left : d.facing.right
        sfx("menu_move", pan: left ? -0.6 : 0.6, vol: 0.5)
        say("Facing \(d.facing.rawValue). \(aheadText())", true)
    }

    func nearest(_ chars: Set<Character>, radius: Int) -> P? {
        var best: P?, bd = Int.max
        let m = currentMap
        for y in max(0, pos.y - radius)...min(m.height - 1, pos.y + radius) {
            for x in max(0, pos.x - radius)...min(m.width - 1, pos.x + radius) where chars.contains(m.rows[y][x]) {
                let dd = abs(x - pos.x) + abs(y - pos.y)
                if dd < bd { bd = dd; best = P(x, y) }
            }
        }
        return best
    }

    /// Steps to reach a target: onto it (doors, grass) or next to it, facing it.
    public func findPath(to target: P, enterIt: Bool) -> [P]? {
        let m = currentMap
        var goals = Set<P>()
        if enterIt { goals.insert(target) } else {
            for dir in Dir.allCases { let q = target + dir.delta; if !blocked(q) && !isDoor(q) || q == pos { goals.insert(q) } }
        }
        if goals.contains(pos) { if !enterIt { face(target) }; return [] }
        var prev = [P: P]()
        var queue = [pos]
        var seen: Set<P> = [pos]
        var found: P?
        while !queue.isEmpty && found == nil {
            let cur = queue.removeFirst()
            for dir in Dir.allCases {
                let n = cur + dir.delta
                guard n.x >= 0, n.y >= 0, n.x < m.width, n.y < m.height, !seen.contains(n), !blocked(n) || (enterIt && n == target) else { continue }
                if isDoor(n) && !(enterIt && n == target) { continue }
                seen.insert(n); prev[n] = cur
                if goals.contains(n) { found = n; break }
                queue.append(n)
            }
        }
        guard var at = found else { return nil }
        var route = [at]
        while let p = prev[at], p != pos { route.append(p); at = p }
        route.reverse()
        if !enterIt { pendingFace = target }
        return route
    }

    func isDoor(_ p: P) -> Bool {
        let t = currentMap.tile(p)
        if t == "D" || t == "E" { return true }
        if t == "Y" && currentMap.entrances[p] != nil { return true }
        if !currentMap.indoor && t == "h" { return true }
        if t == "Y", let pl = currentMap.placeAt[p] { return Buildings.enterable(name: pl.name, what: pl.what) }
        return false
    }
    func face(_ target: P) {
        let dlt = target - pos
        if let dir = Dir.allCases.first(where: { $0.delta == dlt }) { d.facing = dir }
    }

    // MARK: walking

    @discardableResult
    public func tryStep(_ dir: Dir) -> Bool {
        d.facing = dir
        let m = currentMap
        let np = pos + dir.delta
        let t = m.tile(np)
        if let (_, n) = npcAt(np) {
            bump("\(n.what) is in the way. Press Enter to talk.", "bump_person")
            return false
        }
        if t == "Y", let e = m.entrances[np] {
            warp(to: e.to, index: e.index, via: e.name)
            return true
        }
        if !m.indoor && (t == "h" || t == "Y") {
            // Houses and landmark buildings without their own interior: go in and explore.
            // Outdoor landmarks (memorials, statues, views) explain themselves instead.
            if enterBuilding(at: np) { return true }
            if t == "Y" { bump(fixtureName(t, at: np).capitalizedFirst + ".", "bump"); return false }
        }
        if GameMap.solid.contains(t) && !t.isNumber {
            let name = fixtureName(t, at: np)
            bump(name.capitalizedFirst + ".", Self.bumpSound(tile: t, name: name))
            return false
        }
        if t == "D" || t == "E", let wi = m.warpIndex(np), wi < m.warps.count {
            let w = m.warps[wi]
            if let need = w.need, !d.flags.contains(need) {
                bump(fill(w.blocked.isEmpty ? "You can't go that way yet." : w.blocked), "bump")
                return false
            }
            warp(to: w.to, index: w.toIndex, via: w.name, at: w.at)
            return true
        }
        lastBumpText = ""
        pos = np
        footstep(m.surface(t))
        streetStep(t)
        afterStep(t)
        if let f = pendingFace, explore?.path.isEmpty ?? true { pendingFace = nil; face(f) }
        return true
    }

    /// Spoken notes (speed bumps, the ramp, corners) and street names as you walk.
    func streetStep(_ t: Character) {
        let m = currentMap
        if let note = m.noteAt[pos] {
            if !note.sound.isEmpty { sfx(note.sound) }
            if !note.haptic.isEmpty { haptic(note.haptic) }
            say(note.text, true)
            lastStreet = m.streetTown?.label(at: pos) ?? lastStreet
            return
        }
        guard let st = m.streetTown, let label = st.label(at: pos) else { return }
        let street = st.street(at: pos)
        if label != lastStreet && (st.corner(at: pos) != nil || street != lastStreetName) {
            sfx("street_name", vol: 0.5)
            haptic(t == "k" ? "kerb" : "street")
            var text = label
            if t == "p" { text = "Footpath, " + label }
            if t == "k" { text = "Kerb crossing, " + label }
            if street != lastStreetName, let kind = st.kind(at: pos), st.corner(at: pos) == nil { text += ", " + kind }
            say(text + ".", true)
            if let light = RealisticLayout.trafficLights(map: m).first(where: { $0.at == pos }) {
                let phase = light.phase(atSeconds: Double(d.minutes * 60) + now)
                sfx(phase.pedestrianWalk ? "svc_traffic_walk_beeps" : "svc_traffic_locator_tick", vol: 0.8)
                haptic("kerb")
                var traffic = light.status(atSeconds: Double(d.minutes * 60) + now)
                if !phase.pedestrianWalk {
                    traffic += " Crossing against the red is possible in-game, but it feels risky: cars brake and horns blare."
                }
                say(traffic, true)
            }
        } else if t == "k" && lastTile != "k" {
            haptic("kerb")
            say("Kerb crossing.", true)
        }
        lastTile = t
        lastStreet = label
        lastStreetName = street
    }

    /// Manamon-style material bump: the earcon says what you walked into.
    static func bumpSound(tile t: Character, name: String) -> String {
        if t == "T" { return "bump_tree" }
        if t == "~" { return "bump_water" }
        let n = name.lowercased()
        if n.contains("stone") || n.contains("rock") || n.contains("concrete") || n.contains("brick") || n.contains("statue") { return "bump_stone" }
        if n.contains("metal") || n.contains("gate") || n.contains("fence") || n.contains("fridge") || n.contains("car") { return "bump_metal" }
        if n.contains("glass") || n.contains("window") { return "bump_glass" }
        if n.contains("wood") || n.contains("table") || n.contains("counter") || n.contains("door") || n.contains("shelf") || n.contains("bed") { return "bump_wood" }
        return "bump"
    }

    func bump(_ text: String, _ sound: String) {
        sfx(sound)
        haptic("bump")
        if text != lastBumpText || now - lastBumpTime > 1.5 { say(text, true) }
        lastBumpText = text
        lastBumpTime = now
    }

    func footstep(_ surface: String) {
        let base = HapticPatterns.surfaces.contains(surface) ? surface : "grass"
        let n = d.steps
        // Beyond-realistic place layer (1.4.18): footpath and kerb have their
        // own strides now, roads are asphalt, and learned squares of hard
        // ground hold puddles, grass near trees drifts with leaves, and
        // deep-cold snow glazes into ice. Same square, same sound, every time.
        let nearTree = [P(1, 0), P(-1, 0), P(0, 1), P(0, -1)].contains { currentMap.tile(pos + $0) == "T" }
        let s = BeyondRealisticSounds.effectiveSurface(base, x: pos.x, y: pos.y,
                                                       indoor: currentMap.indoor,
                                                       warmth: currentMap.warmth, nearTree: nearTree)
        // One stride, placed under the matching foot: five heel-toe variants
        // rotate, with a whisper of left/right placement and weight variation
        // so walking never becomes a metronome of identical taps. A quiet
        // clothing rustle rides under every stride, and a cane tap answers
        // on hard ground on the opposite beat. All three are import slots,
        // so a personal pack replaces any of them.
        // Real gait is not a metronome (measured 2026-12-30: pack strides
        // ran 0.4-2.0 s and overlapped; variant/pan/volume rotated in
        // lockstep every 5 steps). Deterministic hash picks the variant so
        // repeats are irregular, weight varies stride to stride, feet sit
        // a little wider, cloth is a whisper, and the cane taps between
        // steps (opposite beat) instead of glued to the heel strike.
        var hash = UInt64(bitPattern: Int64(n)) &* 0x9E3779B97F4A7C15
        hash ^= hash >> 29; hash &*= 0xBF58476D1CE4E5B9; hash ^= hash >> 32
        let variant = Int(hash % 5)
        let weight = 0.72 + Double((hash >> 8) % 21) / 100.0   // 0.72...0.92
        let stridePan = n % 2 == 0 ? -0.13 : 0.13
        sfx("step_\(s)_\(variant)", pan: stridePan, vol: weight)
        sfx("step_layer_cloth_\(Int((hash >> 16) % 5))", pan: -stridePan, vol: 0.10)
        if BeyondRealisticSounds.caneAudible(on: s) {
            echoes.append((now + 0.19, "step_layer_cane_\(Int((hash >> 24) % 5))", 0.16))
        }
        if let cue = BeyondRealisticSounds.environmentCue(step: n, ambience: currentMap.ambience,
                                                          indoor: currentMap.indoor, night: d.night,
                                                          warmth: currentMap.warmth) {
            sfx(cue, pan: [ -0.45, 0.35, -0.2, 0.5 ][(n / 19) % 4], vol: 0.30)
        }
        if currentMap.echo { echoes.append((now + 0.16, "step_\(s)_\(variant)", 0.18)); echoes.append((now + 0.34, "step_\(s)_\((variant + 1) % 5)", 0.07)) }
        if set.haptics || set.device_haptics {
            hapticSteps("step", HapticPatterns.footstep(s, foot: n % 2, n: n))
        }
        let prof: String? = ["mud", "snow", "tallgrass", "ramp", "gravel", "sand", "water", "kerb"].contains(s) ? s : nil
        if set.haptic_triggers && prof != lastTriggerProfile { host?.triggerProfile(prof); lastTriggerProfile = prof }
    }

    func afterStep(_ t: Character) {
        d.steps += 1
        if d.steps % 2 == 0 { passTime(1, quiet: false) }
        d.needs.step(rate: set.needsRate, cold: currentMap.warmth < 0.35)
        applySicknessStep()
        checkDaySensations()
        for c in d.team { Care.step(c, rate: set.careRate) }
        updateLoops()
        if set.wall_sounds {
            let ahead = pos + d.facing.delta
            if GameMap.solid.contains(currentMap.tile(ahead)) && !currentMap.tile(ahead).isNumber { sfx("wall_near", pan: 0, vol: 0.35) }
        }
        // People sing continuously through the Manamon-style NPC beacon
        // loop (updateLoops above), panned and swelling as you approach.
        if t == "\"" { sfx("step_tallgrass_\(d.steps % 5)", vol: 0.4) }
        checkHiddenItem()
        if runTriggers() { return }
        if trainerSpots() { return }
        if checkEncounter(t) { return }
        needReminders()
    }

    public func passTime(_ minutes: Int, quiet: Bool = true) {
        let wasNight = d.night
        d.minutes += minutes
        while d.minutes >= 1440 { d.minutes -= 1440; d.day += 1; oneNZBillIfDue() }
        if !quiet && wasNight != d.night && explore != nil {
            say(d.night ? "The sun has set. Night-time Joyomon are out now." : "The sun is up. Mōrena, it's morning.", false)
        }
    }

    func needReminders() {
        guard set.needs != "off" else { return }
        for n in Needs.names where n != "mood" {
            let v = d.needs.value(n)
            let band = v < 10 ? 2 : v < 25 ? 1 : 0
            let old = explore?.reminderBand[n] ?? 0
            explore?.reminderBand[n] = band
            if band > old {
                let feel: [String: String] = ["hunger": "Your tummy rumbles.", "thirst": "Your mouth feels dry.", "energy": "You yawn. You're getting tired.",
                                              "hygiene": "You feel a bit sticky and grubby.", "bladder": "You could really use a toilet."]
                say((feel[n] ?? "") + " " + Needs.tip(n) + (d.needs.slow ? " You're walking a little slower until you take care of it." : ""), false)
                return
            }
        }
        guard set.care != "off" else { return }
        for c in d.team {
            let (need, v) = c.lowestNeed
            let band = v < 15 ? 2 : v < 30 ? 1 : 0
            let old = explore?.careBand[c.uid] ?? 0
            explore?.careBand[c.uid] = band
            if band > old {
                sfx(c.sp.callKey, vol: 0.6)
                say("\(c.name) nudges you. \(c.they.capitalized) \(c.careWord(v)) about \(need). Open your team and choose Care.", false)
                return
            }
        }
    }

    // MARK: world sounds

    /// Silence the whole navigation loop layer without touching music,
    /// ambience, speech, earcons or an explicit sonar preview.
    public func silenceNavigationAudio() {
        host?.loops([])
        if navigationAudioPreviewDepth == 0 { silenceSonar() }
    }

    /// Explicit preview exception for Settings, Test wall sonar: play the
    /// requested tone, then return to pause-like silence if still in a
    /// menu/dialogue. Learn sounds uses one-shot previews instead.
    public func previewSonar(_ voices: [WallSonarVoice], seconds: Double = 1.6) {
        navigationAudioPreviewDepth += 1
        host?.wallSonar(voices)
        after(seconds) { [weak self] in
            guard let self else { return }
            self.navigationAudioPreviewDepth = max(0, self.navigationAudioPreviewDepth - 1)
            if self.navigationAudioActive {
                self.updateLoops()
            } else {
                self.silenceNavigationAudio()
            }
        }
    }

    public func updateLoops() {
        guard navigationAudioActive else {
            silenceNavigationAudio()
            return
        }
        let m = currentMap
        var voices = [LoopVoice]()
        let kinds: [(Set<Character>, String, Int)] = [(["~"], "loop_water", 7), (["g"], "loop_geyser", 8), (["f"], "loop_waterfall", 9)]
        for (chars, key, radius) in kinds {
            if m.indoor { continue }
            if let p = nearest(chars, radius: radius) {
                let dist = Double(abs(p.x - pos.x) + abs(p.y - pos.y))
                voices.append(LoopVoice(id: key, key: key, pan: panFor(p), vol: (1 / (1 + 0.45 * dist)) * 0.9))
            }
        }
        // Manamon-style beacon loops: people, doors, chests, healing
        // places, shops and useful objects sing continuously from where
        // they stand, panned towards them, swelling as you approach and
        // fading as you leave. The old door-beacon toggle still silences
        // doors alone; beacon_sounds is the master switch.
        if set.beacon_sounds {
            var sources = beaconSources()
            if !set.door_beacon { sources.removeAll { $0.kind == .door || $0.isBuildingEntrance } }
            voices += BeaconSounds.voices(sources, from: pos,
                                          range: clampInt(set.beacon_range, BeaconSounds.minRange, BeaconSounds.maxRange),
                                          volume: set.beacon_volume)
        }
        host?.loops(voices)
        updateSonar()
    }


    /// Every continuously singing thing on this map, classified Manamon-
    /// style. Clinic/shop counters inside sing healing/shop, but every
    /// building entrance (clinic and shop included) sings its own
    /// per-building loop_door_<kind> beacon (1.4.20). The Item Detector's hidden spot
    /// sings as a chest once the detector is installed and unfound today.
    public func beaconSources() -> [BeaconSource] {
        let m = currentMap
        var out: [BeaconSource] = []
        var seen = Set<String>()
        func add(_ kind: BeaconKind, _ name: String, _ at: P, soundKey: String? = nil,
                 entrance: Bool = false) {
            let slot = "\(kind.rawValue):\(at.x):\(at.y)"
            guard seen.insert(slot).inserted else { return }
            // Every building entrance sings its own building's beacon,
            // Manamon-style, even when kind is healing/shop (that kind is
            // kept only so selection/toggles preserve the meaning).
            let isEntrance = entrance || kind == .door
            let key = soundKey ?? (isEntrance ? BuildingDoorSounds.beaconKey(Buildings.kind(name: name)) : nil)
            out.append(BeaconSource(kind: kind, name: name, at: at, soundKey: key,
                                    isBuildingEntrance: isEntrance))
        }
        // Reality Portal beacon: sings while walking in any clinic and in
        // Charlie's bedroom; updateLoops' navigation gate silences it in
        // menus, dialogue and services like every other beacon.
        if let at = RealityPortal.portalAt(mapID: d.map) {
            add(.door, RealityPortal.label(mapID: d.map), at, soundKey: "loop_reality_portal")
        }
        for (c, p) in m.npcPositions {
            if let n = m.npcs[c], npcVisible(n) { add(.npc, n.what, p) }
        }
        for (i, p) in m.warpPositions.enumerated() where i < m.warps.count {
            let name = m.warps[i].name
            let kind = BeaconSounds.kind(forName: name)
            add(kind == .object ? .door : kind, name, p, entrance: true)
        }
        for (p, e) in m.entrances {
            let name = m.placeAt[p]?.what ?? e.name
            let kind = BeaconSounds.kind(forName: name)
            add(kind == .object ? .door : kind, name, p, entrance: true)
        }
        for pl in m.streetTown?.places ?? [] where m.entrances[pl.p] == nil {
            let kind = BeaconSounds.kind(forName: pl.what)
            add(kind == .object ? .door : kind, pl.what, pl.p, entrance: true)
        }
        let fixtureKinds: [Character: BeaconKind] = [
            "C": .healing, "$": .shop, "Q": .shop,
            "L": .object, "H": .object, "K": .object, "B": .object,
            "F": .object, "P": .object, "W": .object, "S": .object, "X": .door,
            "R": .object, "J": .object,
        ]
        for (y, row) in m.rows.enumerated() {
            for (x, t) in row.enumerated() {
                let at = P(x, y)
                if t == "Z" {
                    let name = fixtureName(t, at: at)
                    let kind = BeaconSounds.kind(forName: name + " " + m.name)
                    add(kind == .door ? .object : kind, name, at)
                } else if let kind = fixtureKinds[t] {
                    if t == "X" {
                        add(kind, m.name + " exit door", at, entrance: true)
                    } else {
                        add(kind, fixtureName(t, at: at), at)
                    }
                }
            }
        }
        if hasIPad, d.flags.contains("ipad_setup"), ipadHas("item_detector"),
           !d.flags.contains(hiddenFlag), let p = hiddenSpot(m) {
            add(.chest, "hidden treasure", p)
        }
        return out
    }

    /// Cardinal wall sonar for where you stand now. Doors you can walk
    /// through and people do not sing; walls, building fronts, trees and
    /// deep water do. Called after every step, warp and settings change.
    public func updateSonar() {
        guard navigationAudioActive else {
            if navigationAudioPreviewDepth == 0 { host?.wallSonar([]) }
            return
        }
        guard set.wall_sonar, explore != nil else { host?.wallSonar([]); return }
        let range = clampInt(set.wall_sonar_range, WallSonar.minRange, WallSonar.maxRange)
        let vol: Double = min(1.0, max(0.0, set.wall_sonar_volume))
        let voices = WallSonar.voices(pos: pos, range: range) { [weak self] p in
            guard let self else { return true }
            return self.blocked(p)
        }.map { v in
            WallSonarVoice(dir: v.dir, distance: v.distance, gain: v.gain * vol,
                           pan: v.pan, frequency: v.frequency, key: v.key)
        }
        host?.wallSonar(voices)
    }

    public func silenceSonar() { host?.wallSonar([]) }

    // MARK: warps

    public func warp(to mapId: String, index: Int, via: String? = nil, silent: Bool = false, at: P? = nil) {
        guard let dest = World.maps[mapId] else { return }
        let from = currentMap
        let garage = (from.id == "raumanga" && mapId == "totara7_garage") || (from.id == "totara7_garage" && mapId == "raumanga")
        if !silent {
            if garage {
                sfx("garage_door")
            } else {
                // Every entrance/exit sounds like its own building, indoor
                // to outdoor, building to building, or gate to street.
                let doorMap = dest.indoor ? dest : (from.indoor ? from : dest)
                let doorKind = BuildingDoorSounds.kind(indoorName: doorMap.name, via: via, intro: doorMap.intro)
                sfx(BuildingDoorSounds.openKey(doorKind))
                echoes.append((now + 0.75, BuildingDoorSounds.closeKey(doorKind), 0.65))
            }
            haptic("door")
        }
        lastStreet = nil; lastStreetName = nil
        let spots = dest.warpPositions
        let p = at ?? (index < spots.count ? spots[index] : P(1, 1))
        d.map = mapId
        pos = p
        // Step off the doorway so you don't walk straight back out (coming out of a building, you're already on the street).
        for dir in [d.facing, .south, .north, .east, .west] where at == nil {
            let q = p + dir.delta
            if !blocked(q) && !isDoor(q) && q.x > 0 && q.y > 0 && q.x < dest.width - 1 && q.y < dest.height - 1 { pos = q; d.facing = dir; break }
        }
        // If every square beside the door is blocked (a table in front of a house
        // door did this), walk to the nearest clear square instead of leaving the
        // player standing on the door, with the door beneath their feet.
        if at == nil && isDoor(pos) {
            var seen: Set<P> = [p], todo = [p]
            while !todo.isEmpty && isDoor(pos) {
                let cur = todo.removeFirst()
                for dir in Dir.allCases {
                    let q = cur + dir.delta
                    guard !seen.contains(q), q.x > 0, q.y > 0,
                          q.x < dest.width - 1, q.y < dest.height - 1, !blocked(q) else { continue }
                    seen.insert(q)
                    if !isDoor(q) { pos = q; d.facing = dir; break }
                    todo.append(q)
                }
            }
        }
        var firstVisit = false
        if let town = dest.town {
            if !d.visited.contains(town) { firstVisit = true }
            d.visited.insert(town)
            d.flags.insert("visited_\(town)")
        }
        enterMapAudio()
        updateLoops()
        var text = dest.name + "."
        if firstVisit, let town = dest.town, !dest.indoor { text += " Your first time in \(Story.townName(town)). " + regionText(town) }
        if let intro = dest.intro, from.id != dest.id { text += " " + intro }
        if !silent { say(text + " " + aheadText(), true) }
        save()
    }

    // MARK: interacting

    public func interact() {
        let ahead = pos + d.facing.delta
        let m = currentMap
        if let (_, n) = npcAt(ahead) { talk(n); return }
        let t = m.tile(ahead)
        if RealityPortal.portalAt(mapID: d.map) == ahead { openRealityPortal(); return }
        // Talk across a counter.
        if ["C", "$", "Q", "Z", "R"].contains(t), let (_, n) = npcAt(ahead + d.facing.delta), t != "C" { talk(n); return }
        if let f = m.fixtures[t], !["Q", "F", "L", "H", "K", "B", "W", "P", "C", "$", "X"].contains(t) {
            say(f.text, true)
            if t == "O" || t == "A" { d.needs.add("energy", 2) }
            return
        }
        switch t {
        case "S":
            sfx("sign_read")
            let i = m.signIndex(ahead) ?? 0
            say("The sign says: " + (i < m.signs.count ? m.signs[i] : "Kia ora!"), true)
        case "C": clinicCounter()
        case "$": openShop("dairy")
        case "Q": openShop(d.map.hasSuffix("_clinic") ? "clinic" : "cafe")
        case "P": openStorage()
        case "L": startActivity(Activities.toilet)
        case "H": startActivity(Activities.shower)
        case "K": basinMenu()
        case "B": bedMenu()
        case "F": d.map.hasSuffix("_dairy") ? openShop("dairy") : kitchenMenu()
        case "W": wardrobeMenu()
        case "X": openRealityPortal()
        case "A": say("A table. You sit for a moment and catch your breath.", true); d.needs.add("energy", 2)
        case "Y":
            if m.entrances[ahead] != nil { say(fixtureName(t, at: ahead).capitalizedFirst + ".", true) }
            else if !enterBuilding(at: ahead) { openLandmarkServices(at: ahead) }
        case "G": say("Shelves. You run your hand along them.", true)
        case "O": say("A row of chairs. You sit for a moment.", true); d.needs.add("energy", 2)
        case "R": say("A desk.", true)
        case "J": say("A bookcase full of books.", true)
        case "Z": say("The counter.", true)
        case "U": say("The stage at the front of the room.", true)
        case "h":
            if m.indoor { say("A wall.", true) } else { _ = enterBuilding(at: ahead) }
        case "D", "E":
            if let wi = m.warpIndex(ahead), wi < m.warps.count { say("\(m.warps[wi].name.capitalizedFirst). Walk into it to go through.", true) }
        case "~": say("Deep water. You'd need a boat to cross it.", true)
        case "w": say("Shallow water. You can wade through it, and water Joyomon live here.", true)
        case "g": sfx("loop_geyser"); say("A geyser vent hisses and steams. Too hot to touch!", true)
        case "f": say("A waterfall thunders down the rocks.", true)
        case "T": say("Trees. Native bush, thick and green.", true)
        default: say("Nothing there. " + aheadText(), true)
        }
    }

    public func talk(_ n: NPC) {
        if let tid = n.trainer, let t = Trainers.byId[tid] {
            if d.beaten.contains(tid) {
                sayDialogue(caption: "\(t.title): \(fill(t.lose))", spoken: fill(t.lose), speaker: t.title)
            } else {
                challenge(t)
            }
            return
        }
        guard let talkItem = n.talks.first(where: { tk in tk.need.allSatisfy { d.flags.contains($0) } && !tk.not.contains { d.flags.contains($0) } }) else {
            say("\(n.name) smiles and waves.", true); return
        }
        if let s = n.sound { sfx(s) }
        var acts = talkItem.acts
        // A gentle, kind comment if you really need something (only from ordinary townsfolk).
        if set.needs != "off" && talkItem.acts.allSatisfy({ if case .say = $0 { return true }; return false }) {
            let (need, v) = d.needs.lowest
            if v < 20 {
                let comments: [String: String] = [
                    "hunger": "You look a bit hungry, love. The dairy does a good pie.",
                    "thirst": "You look parched! Grab a drink, eh?",
                    "energy": "You look shattered. Have a lie down at the clinic, they've got beds.",
                    "hygiene": "Been out tramping, eh? The clinic has showers if you fancy one.",
                    "bladder": "If you need a loo, there's one at the clinic.",
                ]
                if let c = comments[need] { acts.append(.say(c)) }
            }
        }
        runScript(acts, speaker: n.name)
    }

    func challenge(_ t: Trainer, then: @escaping () -> Void = {}) {
        sfx("encounter_sting")
        haptic("encounter")
        dialog([(t.title, fill(t.intro))]) { [unowned self] in
            self.trainerBattle(t) { won in
                if won { self.d.beaten.insert(t.id) }
                then()
            }
        }
    }

    /// Unbeaten trainers next to you challenge you.
    func trainerSpots() -> Bool {
        let m = currentMap
        for dir in Dir.allCases {
            let p = pos + dir.delta
            if let (_, n) = npcAt(p), let tid = n.trainer, !d.beaten.contains(tid), let t = Trainers.byId[tid], m.npcs.values.contains(where: { $0.trainer == tid }) {
                d.facing = dir
                say("\(t.title) spots you!", true)
                challenge(t)
                return true
            }
        }
        return false
    }

    func runTriggers() -> Bool {
        for tr in currentMap.triggers where tr.at.contains(pos) {
            if tr.need.allSatisfy({ d.flags.contains($0) }) && !tr.not.contains(where: { d.flags.contains($0) }) {
                runScript(tr.acts, speaker: "")
                return true
            }
        }
        return false
    }

    func checkEncounter(_ t: Character) -> Bool {
        let m = currentMap
        let list: [Enc]
        if t == "\"" { list = m.encounters } else if t == "w" { list = m.waterEnc } else { return false }
        let pool = list.filter { $0.time == 0 || ($0.time == 2) == d.night }
        guard !pool.isEmpty, !d.team.isEmpty, d.team.contains(where: { !$0.fainted }) else { return false }
        let rate = set.encounter_rate == "low" ? 0.05 : set.encounter_rate == "high" ? 0.15 : 0.09
        guard rng.chance(rate) else { return false }
        // 1.4.16: a quarter of wild encounters are from the 54,000 NZ
        // catalogue, so the full catalogue is catchable in the wild.
        if rng.chance(0.25), let nz = NZCatalogue.random(seed: rng.next()) {
            let c = Creature(species: nz.key, level: rng.int(2, 60), rng: &rng)
            c.metAt = m.name
            d.seen.insert(nz.key)
            wildBattle(c, music: "mus_battle_wild") { [unowned self] _ in
                if self.d.team.contains(where: { $0.species == nz.key }) || self.d.box.contains(where: { $0.species == nz.key }) {
                    self.d.caught.insert(nz.key); self.save()
                }
            }
            return true
        }
        let e = pool[rng.weighted(pool.map { $0.weight })]
        let form = e.form == 0 ? (Regional.formIndex(e.species, region: Regional.region(of: m)) ?? 0) : e.form
        let c = Creature(species: e.species, level: rng.int(e.minL, e.maxL), rng: &rng, form: form, warmth: m.warmth)
        c.metAt = m.name
        wildBattle(c, music: "mus_battle_wild") { _ in }
        return true
    }

    // MARK: scripts

    public func runScript(_ acts: [Act], speaker: String, then: @escaping () -> Void = {}) {
        var rest = acts
        var lines = [(String?, String)]()
        func flush(_ k: @escaping () -> Void) {
            let l = lines
            lines = []
            if l.isEmpty { k() } else { dialog(l, then: k) }
        }
        func next() {
            while !rest.isEmpty {
                let a = rest.removeFirst()
                switch a {
                case .say(let t): lines.append((speaker.isEmpty ? nil : speaker, fill(t)))
                case .line(let who, let t): lines.append((who, fill(t)))
                case .narrate(let t): lines.append((nil, fill(t)))
                case .set(let f): d.flags.insert(f)
                case .give(let item, let n):
                    let it = Items.get(item)
                    d.add(item, n)
                    flush { [unowned self] in
                        self.sfx("item_get"); self.haptic("item")
                        self.say(self.extremeBeat("You received \(n == 1 ? "a" : String(n)) \(it.name)\(n == 1 ? "" : "s")."), true)
                        self.after(1.2, next)
                    }
                    return
                case .money(let n):
                    d.money += n
                    flush { [unowned self] in self.sfx("money"); self.say(self.extremeBeat("You received $\(n). You have $\(self.d.money)."), true); self.after(1.0, next) }
                    return
                case .heal:
                    flush { [unowned self] in self.healTeam(); self.after(2.0, next) }
                    return
                case .battle(let tid):
                    flush { [unowned self] in
                        guard let t = Trainers.byId[tid] else { next(); return }
                        self.trainerBattle(t) { won in
                            if won { self.d.beaten.insert(tid) }
                            if won || t.canLose { next() } else { then() }
                        }
                    }
                    return
                case .starter:
                    flush { [unowned self] in self.chooseStarter(next) }
                    return
                case .badge(let n):
                    d.flags.insert("badge\(n)")
                    flush { [unowned self] in
                        self.music(nil)
                        self.sfx("jin_badge"); self.haptic("badge")
                        self.say(self.extremeBeat("\(self.d.name) received the \(BADGE_NAMES[max(0, min(7, n - 1))]) Badge! That's \(plural(self.d.badges, "badge"))."), true)
                        self.save()
                        self.after(3.5) { self.enterMapAudio(); next() }
                    }
                    return
                case .unlock(let what):
                    d.unlocked.insert(what)
                    let text = what == "bus" ? "You can now take the intercity coach between towns you've visited. Use the travel desk in any clinic." :
                        what == "ferry" ? "You can now take the ferries: across Cook Strait between Wellington and Kaikōura, and later to Rakiura. Use the travel desk in any clinic." :
                        "You can now fly between any towns you've visited. Use the travel desk in any clinic."
                    flush { [unowned self] in self.sfx("jin_item"); self.haptic("item"); self.say(self.extremeBeat(text), true); self.after(2.0, next) }
                    return
                case .sound(let k): sfx(k)
                case .haptic(let k): haptic(k)
                case .cue(let k):
                    flush { [unowned self] in self.sfx(k); self.haptic(k); next() }
                    return
                case .need(let n, let v): d.needs.add(n, v)
                case .jingle(let k): sfx(k)
                case .warp(let mapId, let idx):
                    flush { [unowned self] in self.warp(to: mapId, index: idx); next() }
                    return
                case .giveCreature(let sp, let lv):
                    flush { [unowned self] in
                        let c = Creature(species: sp, level: lv, rng: &self.rng)
                        c.metAt = self.currentMap.name
                        self.receiveCreature(c, gift: true, next)
                    }
                    return
                case .legend(let sp, let lv, let flag):
                    flush { [unowned self] in
                        let c = Creature(species: sp, level: lv, rng: &self.rng)
                        c.metAt = self.currentMap.name
                        self.wildBattle(c, music: "mus_battle_legend") { r in
                            if r == .won || r == .caught { self.d.flags.insert(flag) }
                            next()
                        }
                    }
                    return
                case .shop(let kind):
                    flush { [unowned self] in self.openShop(kind, then: next) }
                    return
                case .activity(let id):
                    flush { [unowned self] in
                        let a = [Activities.shower, Activities.toilet, Activities.teeth, Activities.face, Activities.hands].first { $0.id == id } ?? Activities.hands
                        self.startActivity(a, then: next)
                    }
                    return
                case .chapter: break
                case .stamp(let town):
                    flush { [unowned self] in self.giveStamp(town, next) }
                    return
                case .trade:
                    flush { [unowned self] in self.openTrades(then: next) }
                    return
                case .custom(let name):
                    flush { [unowned self] in self.runCustom(name, next) }
                    return
                case .credits:
                    flush { [unowned self] in self.showCredits(next) }
                    return
                case .travel:
                    flush { [unowned self] in self.openTravel(then: next) }
                    return
                case .ifFlag(let f, let a, let b):
                    rest = (d.flags.contains(f) ? a : b) + rest
                case .choice(let q, let opts):
                    flush { [unowned self] in
                        let m = self.menu(self.fill(q), [], ctx: .menu, canGoBack: false)
                        m.items = opts.map { o in MenuItem(self.fill(o.0), { [unowned self] in self.popQuiet(); rest = o.1 + rest; next() }) }
                        self.push(m)
                    }
                    return
                }
            }
            flush { [unowned self] in
                self.save()
                then()
                if self.stack.last is ExploreScreen { self.resumeQuiet() }
                self.checkChapter()
            }
        }
        next()
    }

    /// Re-announce nothing; just bring back the map's sound after a script.
    func resumeQuiet() {
        enterMapAudio()
        updateLoops()
    }

    /// Run something a little later (instantly in tests).
    public func after(_ seconds: Double, _ k: @escaping () -> Void) {
        if instant { k(); return }
        let w = WaitScreen(self, seconds: seconds, done: k)
        push(w)
    }

    public func healTeam() {
        for c in d.team { c.healFully() }
        music(nil)
        sfx("jin_heal")
        haptic("heal")
        say(extremeBeat("Your Joyomon are fully healed."), true)
    }

    func clinicCounter() {
        sfx("clinic_counter")
        dialog([("Nurse Ana", "Kia ora! Welcome to the Joyomon Clinic. I'll look after your team. It takes about ten minutes; Enter skips ahead.")]) { [unowned self] in
            self.music(nil)
            self.startDailyLife(Realified.clinicHealPlan(teamCount: self.d.team.count)) { [unowned self] in
                self.healTeam()
                self.d.lastClinic = self.d.map
                self.passTime(10)
                self.enterMapAudio()
                self.dialog([("Nurse Ana", "All better! Your team is fighting fit. Haere rā, come back any time.")])
                self.save()
            }
        }
    }

    public func checkChapter() {
        guard d.started else { return }
        let n = Story.chapter(for: d.flags)
        let key = "chapter\(n)"
        guard !d.flags.contains(key), stack.last is ExploreScreen else { return }
        d.flags.insert(key)
        let ch = Story.chapters[n - 1]
        sfx("jin_chapter")
        haptic("badge")
        say(extremeBeat("Chapter \(n): \(ch.title). \(ch.blurb)"), false)
    }

    public func objectiveText() -> String {
        let ch = Story.chapter(for: d.flags)
        let goal = Story.objectives.first { !d.flags.contains($0.0) }?.1 ?? Story.finalObjective
        return "Chapter \(ch): \(Story.chapters[ch - 1].title). \(goal)"
    }

    public func teamQuickText() -> String {
        if d.team.isEmpty { return "You don't have any Joyomon yet." }
        return d.team.map { c in "\(c.name), level \(c.level), health \(c.hp) of \(c.maxHP)\(c.fainted ? ", fainted" : ""). \(c.careSummary())" }.joined(separator: " ")
    }

    // MARK: getting Joyomon

    func chooseStarter(_ k: @escaping () -> Void) {
        let m = menu("Choose your first Joyomon", [], intro: "Seven to choose from. Up and Down to listen, Enter to choose, I for more.", canGoBack: false)
        m.items = STARTERS.map { key in
            let sp = Dex.get(key)
            let blurb = ExtrasData.starters.first { $0.key == key }?.blurb ?? ""
            return MenuItem(label: { "\(sp.name), the \(sp.english). \(sp.forms[0].types.map { $0.name }.joined(separator: " and ")) type. \(blurb)" }, { [unowned self] in
                self.ask("Choose \(sp.name)?") { yes in
                    guard yes else { self.resumeTop(); return }
                    self.popQuiet()
                    let c = Creature(species: key, level: 5, rng: &self.rng)
                    c.metAt = "Professor Kingi's lab"
                    c.bond = 50
                    self.d.starter = key
                    self.d.flags.insert("got_starter")
                    self.receiveCreature(c, gift: true, k)
                }
            }, info: { [unowned self] in self.sfx(sp.callKey); return sp.note })
        }
        m.onKey = { [unowned self, unowned m] ev in
            if ev.k == .up || ev.k == .down {
                DispatchQueue.main.async { if m.items.indices.contains(m.i) { self.sfx(Dex.get(STARTERS[m.i]).callKey) } }
            }
            return false
        }
        push(m)
        sfx(Dex.get(STARTERS[0]).callKey)
    }

    /// Add a new Joyomon (caught or given), ask about a nickname, then go on.
    public func receiveCreature(_ c: Creature, gift: Bool, _ k: @escaping () -> Void) {
        d.seen.insert(c.species)
        d.caught.insert(c.species)
        if gift {
            sfx("jin_catch"); haptic("caught")
            say(extremeBeat("\(d.name) received \(c.sp.name)! \(c.genderWord.capitalizedFirst), level \(c.level)."), true)
        }
        offerNickname(c) { [unowned self] in
            if self.d.team.count < 6 { self.d.team.append(c); self.say(self.extremeBeat("\(c.name) joined your team."), true) }
            else { self.d.box.append(c); self.say(self.extremeBeat("Your team is full, so \(c.name) was sent to Joyomon storage. Use the storage terminal in any clinic."), true) }
            self.save()
            self.after(1.5, k)
        }
    }

    public func offerNickname(_ c: Creature, _ k: @escaping () -> Void) {
        ask("Give \(c.sp.name) a nickname?") { [unowned self] yes in
            guard yes else { k(); return }
            self.rename(c, k)
        }
    }

    public func rename(_ c: Creature, _ k: @escaping () -> Void) {
        requestText(title: "Nickname for \(c.sp.name)", message: "Type up to 12 letters. Macrons like ā are fine. Leave it empty to use \(c.sp.name).", initial: c.nickname ?? "") { [unowned self] text in
            if let t = text {
                let clean = String(t.trimmingCharacters(in: .whitespacesAndNewlines).prefix(12))
                c.nickname = clean.isEmpty ? nil : clean
                self.sfx("menu_select")
                self.say(clean.isEmpty ? "\(c.sp.name) will be called \(c.sp.name)." : "\(c.sp.name) is now called \(clean)!", true)
            } else {
                self.say("Kept the name \(c.name).", true)
            }
            self.save()
            self.after(1.0, k)
        }
    }

    // MARK: travel

    public struct TravelOption {
        public let town: String
        public let mode: String      // bus, ferry, flight
        public let minutes: Int
    }

    public func travelOptions() -> [TravelOption] {
        let here = currentMap.town ?? ""
        let hereIsland = Story.towns.first { $0.id == here }?.island ?? "north"
        var out = [TravelOption]()
        for t in Story.towns where t.id != here {
            let reachable = d.visited.contains(t.id) || NewRoads.hubs[t.id].map { d.visited.contains($0) } ?? false
            // Every unlocked way of getting there is offered: Charlie can
            // savour the coach, car, train, ferry or flight as he pleases.
            if d.unlocked.contains("flight") && d.visited.contains(t.id) && !NewRoads.noAirport.contains(t.id) && !NewRoads.noAirport.contains(here) {
                out.append(TravelOption(town: t.id, mode: "flight", minutes: 90))
            }
            if d.unlocked.contains("ferry") {
                if t.id == "kaikoura" && hereIsland == "north" { out.append(TravelOption(town: t.id, mode: "ferry", minutes: 240)) }
                else if t.id == "wellington" && hereIsland != "north" && d.visited.contains("wellington") { out.append(TravelOption(town: t.id, mode: "ferry", minutes: 240)) }
                else if t.id == "rakiura" && d.flags.contains("badge7") { out.append(TravelOption(town: t.id, mode: "ferry", minutes: 180)) }
                else if hereIsland == "rakiura" && t.island == "south" && d.visited.contains(t.id) { out.append(TravelOption(town: t.id, mode: "ferry", minutes: 180)) }
            }
            if d.unlocked.contains("bus") && reachable && t.island == hereIsland && hereIsland != "rakiura" {
                let coach = 60 * (NewRoads.coachHours[t.id] ?? 3)
                out.append(TravelOption(town: t.id, mode: "bus", minutes: coach))
                out.append(TravelOption(town: t.id, mode: "car", minutes: Realified.carMinutes(coachMinutes: coach)))
                out.append(TravelOption(town: t.id, mode: "train", minutes: Realified.trainMinutes(coachMinutes: coach)))
            }
        }
        return out
    }

    public func openTravel(then: @escaping () -> Void = {}) {
        let opts = travelOptions()
        if opts.isEmpty {
            dialog([("Travel desk", "Kia ora! Once you earn your third badge, you can catch the intercity coach, go by car or train between towns you've visited. Ferries and flights come later. For now, it's walking boots!")], then: then)
            return
        }
        let m = menu("Travel desk", opts.map { o in
            MenuItem("\(Realified.modeWords(o.mode)) to \(Story.townName(o.town)), \(Realified.durationText(minutes: o.minutes))", { [unowned self] in
                self.popQuiet()
                self.travel(o, then: then)
            })
        }, intro: "Where would you like to go, and how? Every journey runs in realistic time with bumps, stops and scenery. Enter skips ahead; Settings, Realistic timing, can make travel quick or instant.", onBack: { [unowned self] in self.popQuiet(); then() })
        push(m)
    }

    public func travel(_ o: TravelOption, then: @escaping () -> Void = {}) {
        let name = Story.townName(o.town)
        let strait = o.town == "rakiura" || currentMap.town == "rakiura" ? "Foveaux Strait" : "Cook Strait"
        let plan = Realified.travelPlan(mode: o.mode, destination: name, minutes: o.minutes, strait: strait)
        music(nil)
        ambience(nil)
        host?.loops([]); silenceSonar()
        // The whole journey, staged: boarding, bumps and speedbumps,
        // stops, halfway, arriving. Arrival happens at the end or on
        // skip; instant timing arrives straight away.
        startDailyLife(plan) { [unowned self] in
            self.passTime(o.minutes)
            for _ in 0..<(o.minutes / 2) { self.d.needs.step(rate: self.set.needsRate * 0.6, cold: false) }
            self.sfx("jin_travel")
            self.warp(to: "\(o.town)_clinic", index: 0, silent: true)
            self.d.lastClinic = "\(o.town)_clinic"
            self.enterMapAudio()
            self.say("You've arrived in \(name) by \(Realified.modeWords(o.mode).lowercased()). It's \(self.d.timeText). You're in the Joyomon Clinic. \(self.aheadText())", true)
            then()
            self.checkChapter()
        }
    }

    // MARK: losing a battle

    func whiteout() {
        let dest = d.lastClinic
        for c in d.team { c.healFully() }
        d.needs.add("mood", -5)
        stack = [ExploreScreen(self)]
        d.map = dest
        let m = currentMap
        pos = m.warpPositions.first ?? P(2, 2)
        warp(to: dest, index: 0, silent: true)
        say(extremeBeat("All your Joyomon fainted. You hurry back to \(m.name), where everyone is looked after. No harm done. Your Joyomon are healed and ready to try again."), true)
    }
}

/// Waits a moment, then carries on (Enter skips).
public final class WaitScreen: Screen {
    var left: Double
    let done: () -> Void
    var fired = false
    public init(_ app: GameApp, seconds: Double, done: @escaping () -> Void) { left = seconds; self.done = done; super.init(app) }
    public override var context: InputContext { .narrate }
    func finish() {
        guard !fired else { return }
        fired = true
        if app.stack.last === self { app.popQuiet() }
        done()
    }
    public override func update(_ dt: Double) { left -= dt; if left <= 0 { finish() } }
    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .enter, .space, .escape: app.host?.stopSpeech(); finish()
        case .speakCurrent: app.say(app.caption, true)
        default: break
        }
    }
}

/// A trip by coach, ferry or plane: narration with travel sounds.
public final class TravelScreen: Screen {
    let lines: [(String, String?, Double)]
    var i = -1
    var left = 0.0
    let done: () -> Void
    var finished = false
    public init(_ app: GameApp, lines: [(String, String?, Double)], done: @escaping () -> Void) { self.lines = lines; self.done = done; super.init(app) }
    public override var context: InputContext { .narrate }
    public override func title() -> String { "Travelling" }
    public override func onShow() { if i < 0 { nextLine() } }
    func nextLine() {
        i += 1
        if i >= lines.count {
            guard !finished else { return }
            finished = true
            app.popQuiet()
            done()
            return
        }
        let (t, s, secs) = lines[i]
        if let s = s { app.sfx(s) }
        app.say(t, true)
        left = app.instant ? 0 : secs + Double(t.count) * 0.03
    }
    public override func update(_ dt: Double) { left -= dt; if left <= 0 { nextLine() } }
    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .enter, .space, .escape: nextLine()
        case .speakCurrent: if i >= 0 && i < lines.count { app.say(lines[i].0, true) }
        default: break
        }
    }
}

extension String {
    public var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
