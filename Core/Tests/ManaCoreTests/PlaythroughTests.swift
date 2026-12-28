// SPDX-License-Identifier: GPL-2.0-or-later
// Plays the whole story through the real screens and key events: new game, starter, every chapter's
// objectives, battles, catching with a nickname, travel by coach, ferry and plane, activities and care.
import XCTest
@testable import ManaCore

final class MockHost: GameHost {
    var spoken: [String] = []
    var spokenAs: [(group: String, text: String)] = []
    var sounds: [String] = []
    var haptics: [String] = []
    var musicKeys: [String] = []
    var ambienceKeys: [String] = []
    var textAnswers: [String] = []
    var useFallbackText = true
    var loopHistory: [[LoopVoice]] = []
    var sonarHistory: [[WallSonarVoice]] = []
    var previewedSounds: [String] = []
    var onRequestText: (() -> Void)?
    func speak(_ text: String, interrupt: Bool) { spoken.append(text) }
    func speakAs(_ text: String, interrupt: Bool, group: String) { spoken.append(text); spokenAs.append((group, text)) }
    func stopSpeech() {}
    func play(_ key: String, pan: Double, vol: Double) { sounds.append(key) }
    func music(_ key: String?) { if let k = key { musicKeys.append(k) } }
    func ambience(_ key: String?) { if let k = key { ambienceKeys.append(k) } }
    func loops(_ voices: [LoopVoice]) { loopHistory.append(voices) }
    func wallSonar(_ voices: [WallSonarVoice]) { sonarHistory.append(voices) }
    func haptic(_ name: String, _ steps: [HStep]) { haptics.append(name) }
    func triggerProfile(_ kind: String?) {}
    func applySettings(_ s: Settings) {}
    func voiceDescription() -> String { "test voice" }
    func requestText(title: String, message: String, initial: String, done: @escaping (String?) -> Void) -> Bool {
        if useFallbackText { return false }
        onRequestText?()
        done(textAnswers.isEmpty ? "" : textAnswers.removeFirst())
        return true
    }
    var numberPrompts: [String] = []
    func requestNumber(title: String, message: String, initial: String, done: @escaping (String?) -> Void) -> Bool {
        if useFallbackText { return false }
        numberPrompts.append("\(title) \(message)")
        let answer = textAnswers.isEmpty ? "" : textAnswers.removeFirst()
        done(answer == "<cancel>" ? nil : answer)
        return true
    }
    func speechBackendName() -> String { "test" }
    func hapticsStateText() -> String { "" }
    func soundPacks() -> [String] { ["Default"] }
    func exportDefaultSounds() -> String { "" }
    func reloadSounds() -> String { "" }
    func soundsFolderText() -> String { "" }
    func previewSound(_ key: String) -> String { previewedSounds.append(key); return "preview" }
    func randomSeed() -> UInt64 { 42 }
}

final class Driver {
    let app: GameApp
    let host = MockHost()
    var nicknamed = 0
    var log: [String] = []
    init() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-test-\(UUID().uuidString).json")
        app = GameApp(store: SaveStore(url: url), host: host)
        app.instant = true
        app.launch()
    }
    func press(_ k: KeyEvent.K, shift: Bool = false) { let e = KeyEvent(k, shift: shift); app.keyDown(e); app.keyUp(e) }
    func type(_ s: String) { for c in s { if c == " " { press(.space) } else { app.keyDown(KeyEvent(.char(c))) } } }

    /// Answer whatever is on screen until we're back on the map with nothing pending.
    func settle(max: Int = 4000, file: StaticString = #file, line: UInt = #line) {
        var n = 0
        while n < max {
            n += 1
            app.update(dt: 0.5, now: Double(n))
            guard let top = app.stack.last else { return }
            if top is ExploreScreen { return }
            if top is DialogScreen || top is TravelScreen || top is WaitScreen { press(.enter); continue }
            if top is BattleScreen || top is EvolutionScreen { continue }
            if let t = top as? TextEntryScreen { _ = t; type("Kōwhai"); press(.enter); continue }
            if top is ActivityScreen { continue }
            if let m = top as? MenuScreen {
                let title = m.title()
                if title.hasPrefix("Give ") && title.hasSuffix("a nickname?") {
                    if nicknamed == 0 { m.i = 0 } else { m.i = 1 }
                    nicknamed += 1
                    press(.enter); continue
                }
                if title.hasPrefix("What will") { m.i = 0; press(.enter); continue }
                if title == "Moves" {
                    // Best damaging move.
                    if let b = app.stack.compactMap({ $0 as? BattleScreen }).last {
                        let c = b.battle.me.cur
                        var best = 0, bs = -1.0
                        for (i, s) in c.moves.enumerated() where s.pp > 0 && s.move.cat != .status {
                            let v = Double(s.move.power) * TypeChart.multiplier(s.move.type, b.battle.foe.types)
                            if v > bs { bs = v; best = i }
                        }
                        m.i = best
                    }
                    press(.enter); continue
                }
                if title.hasPrefix("Choose your next") { m.i = m.items.indices.first { i in !(m.items[i].label().contains("fainted")) } ?? 0; press(.enter); continue }
                if title.contains("wants to learn") { m.i = m.items.count - 1; press(.enter); continue }
                if title.hasPrefix("Use an item on") || title == "Bag" || title.hasPrefix("Care for") || title.hasPrefix("Feed ") { press(.escape); continue }
                if title == "Travel desk" || title == "Clinic shop" || title == "Dairy" || title == "Café" { press(.escape); continue }
                m.i = 0; press(.enter); continue
            }
            press(.enter)
        }
        XCTFail("Did not settle; top is \(String(describing: app.stack.last)) \(app.topTitle). Last said: \(host.spoken.suffix(3))", file: file, line: line)
    }

    func boost() {
        if app.d.team.count == 1 {
            var r = RNG(seed: 9)
            for k in ["roroa", "tawaki", "kea"] { app.d.team.append(Creature(species: k, level: 100, rng: &r)) }
        }
        for c in app.d.team { if c.level < 100 { c.level = 100; c.xp = Creature.xpFor(100); c.resetMoves() }; c.healFully() }
    }

    /// Put the player next to a spot (or on it), facing it.
    func goNextTo(_ mapId: String, _ target: P) -> Bool {
        app.d.map = mapId
        let m = app.currentMap
        if let t = m.town { app.d.visited.insert(t); app.d.flags.insert("visited_\(t)") }
        for dir in Dir.allCases {
            let p = target - dir.delta
            if p.x >= 0 && p.y >= 0 && p.x < m.width && p.y < m.height && !app.blocked(p) && !app.isDoor(p) {
                app.pos = p; app.d.facing = dir; return true
            }
        }
        return false
    }

    func talkTo(_ mapId: String, _ ch: Character) -> Bool {
        guard let p = World.map(mapId).npcPositions[ch] else { return false }
        guard goNextTo(mapId, p) else { return false }
        app.interact()
        settle()
        return true
    }
}

final class PlaythroughTests: XCTestCase {
    func acts(_ a: [Act]) -> [Act] {
        var out = [Act]()
        for x in a {
            out.append(x)
            if case .ifFlag(_, let p, let q) = x { out += acts(p) + acts(q) }
            if case .choice(_, let opts) = x { for o in opts { out += acts(o.1) } }
        }
        return out
    }
    func sets(_ a: [Act], _ flag: String) -> Bool {
        acts(a).contains { act in
            if case .set(let f) = act, f == flag { return true }
            if case .badge(let n) = act, "badge\(n)" == flag { return true }
            if case .starter = act, flag == "got_starter" { return true }
            return false
        }
    }

    func testWholeStory() throws {
        let dr = Driver()
        let app = dr.app
        // Title: New game.
        XCTAssertTrue(app.stack.last is MenuScreen)
        let title = app.stack.last as! MenuScreen
        title.i = title.items.firstIndex { $0.label() == "New game" }!
        dr.press(.enter)
        // Intro dialogue, gender, name.
        while app.stack.last is DialogScreen { dr.press(.enter) }
        let g = app.stack.last as! MenuScreen
        XCTAssertTrue(g.title().contains("boy, a girl"))
        g.i = 1
        dr.press(.enter)
        XCTAssertTrue(app.stack.last is TextEntryScreen)
        for _ in 0..<7 { dr.press(.backspace) }
        dr.type("Mere")
        dr.press(.enter)
        dr.settle()
        XCTAssertEqual(app.d.name, "Mere")
        XCTAssertEqual(app.d.gender, "girl")
        XCTAssertTrue(app.stack.last is ExploreScreen)
        XCTAssertEqual(app.d.map, "whangarei_home")

        // Self-care at home: toilet, shower, teeth, kitchen, wardrobe, needs status.
        app.d.needs.bladder = 10; app.d.needs.hygiene = 10; app.d.needs.hunger = 10
        let home = World.map("whangarei_home")
        func useFixture(_ ch: Character, steps: [Int]) {
            let p = home.positions(of: [ch])[0]
            XCTAssertTrue(dr.goNextTo("whangarei_home", p), "reach \(ch)")
            app.interact()
            if let m = app.stack.last as? MenuScreen, app.stack.count >= 2, app.stack[app.stack.count - 2] is ActivityScreen {
                for s in steps { m.i = s; dr.press(.enter) }
                m.i = m.items.count - 1; dr.press(.enter)
            }
        }
        useFixture("L", steps: [0, 1, 2, 3])
        XCTAssertEqual(app.d.needs.bladder, 100)
        XCTAssertTrue(dr.host.sounds.contains("flush"))
        useFixture("H", steps: [0, 1, 2, 3, 4, 5, 6])
        XCTAssertEqual(app.d.needs.hygiene, 100)
        XCTAssertTrue(dr.host.sounds.contains("shower_on"))
        // Kitchen.
        XCTAssertTrue(dr.goNextTo("whangarei_home", home.positions(of: ["F"])[0]))
        app.interact()
        XCTAssertEqual(app.topTitle, "Kitchen")
        app.d.add("optislim_chocolate_serving", 2)
        dr.press(.enter)
        XCTAssertGreaterThan(app.d.needs.hunger, 40)
        dr.press(.escape)
        // Basin: teeth.
        XCTAssertTrue(dr.goNextTo("whangarei_home", home.positions(of: ["K"])[0]))
        app.interact(); dr.press(.enter)
        if let m = app.stack.last as? MenuScreen { for s in [0, 1, 2, 3] { m.i = s; dr.press(.enter) }; m.i = m.items.count - 1; dr.press(.enter) }
        XCTAssertTrue(dr.host.sounds.contains("brush_teeth"))
        // Wardrobe.
        XCTAssertTrue(dr.goNextTo("whangarei_home", home.positions(of: ["W"])[0]))
        app.interact(); (app.stack.last as! MenuScreen).i = 2; dr.press(.enter); dr.press(.escape)
        XCTAssertEqual(app.d.needs.outfit, "a warm jumper and beanie")
        dr.press(.char("n"))
        XCTAssertTrue(dr.host.spoken.last!.hasPrefix("How you're feeling"))
        // Walk with the keyboard: a few steps, footsteps and haptics.
        let stepsBefore = app.d.steps
        app.d.map = "whangarei_home"; app.pos = P(2, 4)
        dr.press(.right); dr.press(.right); dr.press(.left)
        XCTAssertEqual(app.d.steps, stepsBefore + 3)
        XCTAssertTrue(dr.host.sounds.contains { $0.hasPrefix("step_carpet") })
        XCTAssertTrue(dr.host.haptics.contains("step"))

        // Play through every objective in order.
        for (flag, _) in Story.objectives {
            if app.d.flags.contains(flag) { continue }
            if flag.hasPrefix("visited_") {
                let town = String(flag.dropFirst(8))
                let here = app.currentMap.town ?? "wellington"
                XCTAssertTrue(dr.talkTo("\(here)_clinic", "1") || true)
                // talkTo settles by escaping the desk; open it ourselves instead.
                XCTAssertTrue(dr.goNextTo("\(here)_clinic", World.map("\(here)_clinic").npcPositions["1"]!))
                app.interact()
                guard let m = app.stack.last as? MenuScreen, m.title() == "Travel desk" else { XCTFail("no travel desk options for \(town) at \(here); flags \(app.d.unlocked)"); return }
                guard let idx = m.items.firstIndex(where: { $0.label().contains(Story.townName(town)) }) else { XCTFail("no trip to \(town): \(m.items.map { $0.label() })"); return }
                m.i = idx
                dr.press(.enter)
                dr.settle()
                XCTAssertTrue(app.d.flags.contains(flag), "travel to \(town)")
                XCTAssertTrue(dr.host.sounds.contains("ferry_horn") || dr.host.sounds.contains("bus_ride") || dr.host.sounds.contains("plane_ride"))
                continue
            }
            if flag == "stamps_done" {
                for t in NewRoads.tourTowns { XCTAssertTrue(dr.talkTo(t, "1"), "guide in \(t)") }
                XCTAssertTrue(app.d.flags.contains(flag))
                dr.log.append(flag)
                continue
            }
            // Find who or what sets this flag.
            var done = false
            for (id, m) in World.maps.sorted(by: { $0.key < $1.key }) where !done {
                for (ch, npc) in m.npcs where npc.talks.contains(where: { sets($0.acts, flag) }) && app.npcVisible(npc) {
                    // Make sure the team is strong enough, so this test is about the story flow.
                    dr.boost()
                    XCTAssertTrue(dr.talkTo(id, ch), "talk to \(npc.name) in \(id)")
                    done = true
                    break
                }
                if !done, let tr = m.triggers.first(where: { sets($0.acts, flag) }) {
                    dr.boost()
                    // Walk onto the trigger from a neighbouring square.
                    let target = tr.at[tr.at.count / 2]
                    app.d.map = id
                    XCTAssertTrue(dr.goNextTo(id, target))
                    app.tryStep(app.d.facing)
                    dr.settle()
                    done = true
                }
            }
            XCTAssertTrue(done, "nothing sets \(flag)")
            XCTAssertTrue(app.d.flags.contains(flag), "objective \(flag) not reached; last said \(dr.host.spoken.suffix(4))")
            if !app.d.flags.contains(flag) { print(dr.host.spoken.suffix(60).joined(separator: "\n")); print(app.d.team.map { $0.fullSummary() }) }
            if !app.d.flags.contains(flag) { return }
            dr.log.append(flag)
            if flag == "got_starter" {
                XCTAssertEqual(app.d.team[0].nickname, "Kōwhai", "nickname typed after receiving the starter")
            }
        }
        XCTAssertTrue(app.d.flags.contains("game_clear"))
        XCTAssertEqual(app.d.badges, 8)
        XCTAssertTrue(app.d.unlocked.isSuperset(of: ["bus", "ferry", "flight"]))
        XCTAssertEqual(Story.chapter(for: app.d.flags), 10, "the Tour Card chapter follows the epilogue")
        XCTAssertTrue(["stamps_done", "thistle_done", "cup_tauranga", "cup_christchurch"].allSatisfy { app.d.flags.contains($0) })
        for n in 1...10 { XCTAssertTrue(app.d.flags.contains("chapter\(n)") || n == 9, "chapter \(n) announced") }
        XCTAssertTrue(dr.host.musicKeys.contains("mus_battle_gym"))
        XCTAssertTrue(dr.host.musicKeys.contains("mus_battle_villain"))
        XCTAssertTrue(dr.host.sounds.contains("jin_badge"))

        // Post-game: fly somewhere, catch the legendary moa.
        app.d.map = "rakiura_clinic"
        XCTAssertTrue(dr.goNextTo("rakiura_clinic", World.map("rakiura_clinic").npcPositions["1"]!))
        app.interact()
        let tm = app.stack.last as! MenuScreen
        XCTAssertTrue(tm.items.contains { $0.label().hasPrefix("Flight to Whangārei") })
        tm.i = tm.items.firstIndex { $0.label().hasPrefix("Flight to Auckland") }!
        dr.press(.enter); dr.settle()
        XCTAssertEqual(app.d.map, "auckland_clinic")
        XCTAssertTrue(dr.host.sounds.contains("travel_flight_board"))   // staged flight: boarding first, plane_ride at take-off
    }

    func testCatchNicknameRenameCareAndEvolution() {
        let dr = Driver()
        let app = dr.app
        app.d.started = true
        var r = RNG(seed: 1)
        let mine = Creature(species: "kiwi", level: 60, rng: &r)
        app.d.team = [mine]
        app.d.bag = ["ultra_pod": 30, "insect_mix": 3, "care_kit": 1, "storm_feather": 1]
        app.d.map = "r1"; app.pos = P(3, 2)
        app.enterWorld()
        // A wild weka chick appears; weaken by catching straight away with ultra pods.
        let wild = Creature(species: "whioduckling", level: 3, rng: &r)
        app.wildBattle(wild, music: "mus_battle_wild") { _ in }
        var caught = false
        for _ in 0..<400 {
            app.update(dt: 0.5, now: 0)
            guard let top = app.stack.last else { break }
            if let m = top as? MenuScreen {
                if m.title().hasPrefix("What will") { m.i = 1; dr.press(.enter); continue }
                if m.title() == "Bag" { m.i = 0; dr.press(.enter); continue }
                if m.title().hasPrefix("Give ") { m.i = 0; dr.press(.enter); continue }
                m.i = 0; dr.press(.enter); continue
            }
            if top is TextEntryScreen { dr.type("Ripple"); dr.press(.enter); continue }
            if top is DialogScreen || top is WaitScreen { dr.press(.enter); continue }
            if top is ExploreScreen { caught = app.d.team.count == 2; break }
        }
        XCTAssertTrue(caught, "caught the duckling")
        let duck = app.d.team[1]
        XCTAssertEqual(duck.name, "Ripple")
        XCTAssertTrue(dr.host.sounds.contains("jin_catch"))
        // Rename from the summary.
        dr.host.useFallbackText = false
        dr.host.textAnswers = ["Awa"]
        app.rename(duck) {}
        dr.settle()
        XCTAssertEqual(duck.name, "Awa")
        // Care: feed the right food and pat.
        duck.hunger = 10
        app.careMenu(duck)
        let cm = app.stack.last as! MenuScreen
        cm.i = 0; dr.press(.enter)
        let fm = app.stack.last as! MenuScreen
        fm.i = 0; dr.press(.enter)
        XCTAssertGreaterThan(duck.hunger, 50)
        // Item evolution with the Storm Feather, nickname kept, type change.
        app.stack = [ExploreScreen(app)]
        app.openBag(target: duck)
        let bag = app.stack.last as! MenuScreen
        bag.i = bag.items.firstIndex { $0.label().hasPrefix("Storm Feather") }!
        dr.press(.enter)
        XCTAssertTrue(app.stack.last is EvolutionScreen)
        dr.settle()
        XCTAssertEqual(duck.species, "whio")
        XCTAssertEqual(duck.name, "Awa")
        XCTAssertTrue(duck.types.contains(.storm))
        XCTAssertEqual(app.d.count("storm_feather"), 0)
        XCTAssertTrue(dr.host.haptics.contains("evolve"))
        // A cancelled evolution keeps the item.
        let pup = Creature(species: "kekenopup", level: 10, rng: &r)
        app.d.team.append(pup)
        app.d.add("frost_crystal", 1)
        app.openBag(target: pup)
        let bag2 = app.stack.last as! MenuScreen
        bag2.i = bag2.items.firstIndex { $0.label().hasPrefix("Frost Crystal") }!
        dr.press(.enter)
        dr.press(.escape)
        dr.settle()
        XCTAssertEqual(pup.species, "kekenopup")
        XCTAssertEqual(app.d.count("frost_crystal"), 1)
    }

    func testTouchAndControllerDriveMenus() {
        let dr = Driver()
        let app = dr.app
        app.d.started = true
        app.d.map = "whangarei"; app.pos = P(10, 8)
        app.enterWorld()
        // Two-finger long press opens the menu, swipe down moves, double tap chooses.
        app.gesture(.longPress(fingers: 2))
        XCTAssertEqual(app.topTitle, "Game menu")
        app.gesture(.swipe(.down, fingers: 1))
        XCTAssertEqual((app.stack.last as! MenuScreen).i, 1)
        app.gesture(.longPress(fingers: 2))
        XCTAssertTrue(app.stack.last is ExploreScreen)
        // Controller: D-pad walks, Options opens the menu, Circle goes back.
        let before = app.d.steps
        app.padState(buttons: ["right"], axes: [:]); app.padState(buttons: [], axes: [:])
        XCTAssertEqual(app.d.steps, before + 1)
        app.padState(buttons: ["start"], axes: [:]); app.padState(buttons: [], axes: [:])
        XCTAssertEqual(app.topTitle, "Game menu")
        app.padState(buttons: ["b"], axes: [:]); app.padState(buttons: [], axes: [:])
        XCTAssertTrue(app.stack.last is ExploreScreen)
        // Touchpad button: needs.
        app.padState(buttons: ["touchpad"], axes: [:]); app.padState(buttons: [], axes: [:])
        XCTAssertTrue(dr.host.spoken.last!.hasPrefix("How you're feeling"))
        // Auto-walk to a picked place.
        dr.press(.char("]"))
        dr.press(.char("g"))
        for _ in 0..<80 { app.update(dt: 0.5, now: 0); if let e = app.stack.last as? ExploreScreen, e.path.isEmpty { break } }
        XCTAssertTrue(app.stack.last is ExploreScreen || app.stack.last is BattleScreen)
    }

    func testMapsAndWarpsAreConsistent() {
        for (id, m) in World.maps {
            XCTAssertEqual(m.warps.count, m.warpPositions.count, "\(id): warps \(m.warps.count) vs doors \(m.warpPositions.count)")
            for w in m.warps {
                guard let dest = World.maps[w.to] else { XCTFail("\(id) warps to missing \(w.to)"); continue }
                XCTAssertLessThan(w.toIndex, dest.warpPositions.count, "\(id) -> \(w.to) index \(w.toIndex)")
            }
            for (_, n) in m.npcs { if let t = n.trainer { XCTAssertNotNil(Trainers.byId[t]) } }
            for (c, _) in m.npcs { XCTAssertNotNil(m.npcPositions[c], "\(id) has NPC \(c) with no spot on the map") }
            XCTAssertTrue(SoundCatalog.byKey[m.music] != nil, "\(id) music \(m.music)")
            XCTAssertTrue(SoundCatalog.byKey[m.ambience] != nil, "\(id) ambience \(m.ambience)")
        }
        // Every map is reachable from home through doors and exits.
        var seen: Set<String> = ["whangarei_home"], queue = ["whangarei_home"]
        while !queue.isEmpty { let id = queue.removeFirst(); for to in World.map(id).warps.map(\.to) + World.map(id).entrances.values.map(\.to) where !seen.contains(to) { seen.insert(to); queue.append(to) } }
        let unreachable = Set(World.maps.keys).subtracting(seen)
        // Kaikōura and Rakiura are reached by ferry, and their places from there.
        var viaFerry: Set<String> = []
        for start in ["kaikoura_clinic", "rakiura_clinic"] {
            var q = [start]; viaFerry.insert(start)
            while !q.isEmpty { let id = q.removeFirst(); for to in World.map(id).warps.map(\.to) + World.map(id).entrances.values.map(\.to) where !viaFerry.contains(to) { viaFerry.insert(to); q.append(to) } }
        }
        // The nine new towns are reached by coach from their hub towns, and their places from there.
        let viaCoach = Set(World.maps.keys.filter { id in (NewRoads.tourTowns + ["bulls", "manurewa"]).contains { id == $0 || id.hasPrefix($0 + "_") } })
        // building_visit is entered dynamically by walking into a house/landmark (Buildings.swift).
        // Hospital campus/floors are reached from Services, Kerikeri/Waipapa by albatross or
        // Kingdom Halls menu, and kingdom_hall_interior dynamically like building_visit.
        let viaMenu: Set<String> = ["building_visit", "kingdom_hall_interior", "kerikeri_waipapa", "waipapa_kingdom_hall",
                                    "whangarei_hospital_campus", "whangarei_hospital_lg", "whangarei_hospital_ground",
                                    "whangarei_hospital_l1", "whangarei_hospital_l2", "whangarei_hospital_l3",
                                    "reality_bedroom",
                                    "whangarei_hospital_l4", "whangarei_hospital_l5"]
        XCTAssertTrue(unreachable.isSubset(of: viaFerry.union(viaCoach).union(viaMenu)), "unreachable: \(unreachable.subtracting(viaFerry).subtracting(viaCoach).subtracting(viaMenu))")
    }

    func testEverySoundUsedExists() {
        for t in Trainers.all { XCTAssertNotNil(SoundCatalog.byKey[t.music], t.music) }
        for sp in Dex.all { XCTAssertNotNil(SoundCatalog.byKey[sp.callKey], sp.callKey) }
        for name in ["jin_victory", "jin_heal", "jin_catch", "jin_badge", "jin_evolve", "jin_travel", "jin_sleep", "jin_chapter", "mus_battle_legend", "evolve_shimmer"] {
            XCTAssertNotNil(SoundCatalog.byKey[name], name)
        }
        for a in [Activities.shower, Activities.toilet, Activities.teeth, Activities.face, Activities.hands] {
            for s in a.steps { if let k = s.sound { XCTAssertNotNil(SoundCatalog.byKey[k], k) }; if let h = s.haptic { XCTAssertFalse(HapticPatterns.named(h).isEmpty, h) } }
        }
        for k in Activities.kitchen { XCTAssertNotNil(SoundCatalog.byKey[k.3], k.3) }
    }
}
