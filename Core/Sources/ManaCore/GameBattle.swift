// SPDX-License-Identifier: GPL-2.0-or-later
// The battle screen: menus for Fight, Bag, Joyomon and Run, spoken battle events with sounds and haptics,
// then winnings, catching and nicknames, new moves and evolution.
import Foundation

public final class BattleScreen: Screen {
    public let battle: Battle
    var queue: [BEvent] = []
    var wait = 0.0
    var started = false
    var finished = false
    let musicKey: String
    let done: (BattleResult) -> Void

    init(_ app: GameApp, battle: Battle, music: String, done: @escaping (BattleResult) -> Void) {
        self.battle = battle
        self.musicKey = music
        self.done = done
        super.init(app)
    }
    public override var context: InputContext { .battle }
    public override func title() -> String { battle.trainer.map { "Battle with \($0.title)" } ?? "Wild battle" }

    public override func onShow() {
        if !started {
            started = true
            app.host?.loops([]); app.silenceSonar()
            app.ambience(nil)
            app.music(musicKey)
            if app.set.haptic_triggers { app.host?.triggerProfile("battle") }
            battle.night = app.d.night
            battle.announceHealth = app.set.announce_health
            battle.playerName = app.d.name
            battle.intensity = app.set.description_intensity
            for c in battle.foe.party { app.d.seen.insert(c.species) }
            battle.start()
            enqueue()
        } else if queue.isEmpty && wait <= 0 {
            decide()
        }
    }

    func enqueue() {
        queue += battle.events
        battle.events = []
        wait = 0
    }

    var pace: Double { app.set.narration == "fast" ? 0.65 : app.set.narration == "slow" ? 1.4 : 1.0 }

    public override func update(_ dt: Double) {
        guard app.stack.last === self, !finished else { return }
        if waitingKey { return }
        if wait > 0 { wait -= dt; return }
        if let e = queue.first {
            queue.removeFirst()
            play(e)
            return
        }
        decide()
    }
    var waitingKey = false

    func play(_ e: BEvent) {
        if let s = e.sound { app.sfx(s) }
        if let h = e.haptic { app.haptic(h) }
        app.say(e.text, true)
        if app.instant { wait = 0; return }
        if app.set.narration == "manual" { waitingKey = true; wait = 0; return }
        wait = (0.5 + Double(e.text.count) * 0.058) * pace
        if e.text.isEmpty { wait = 0.9 }
    }

    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .enter, .space:
            app.host?.stopSpeech()
            waitingKey = false
            wait = 0
        case .speakCurrent, .char("r"): app.say(app.caption, true)
        case .char("h"): app.say(healthText(), true)
        case .ctrl: app.host?.stopSpeech()
        default: break
        }
    }

    func healthText() -> String {
        let m = battle.me.cur, f = battle.foe.cur
        return "\(m.name): \(m.hp) of \(m.maxHP) health\(m.status.map { ", \($0.adjective)" } ?? ""). \(battle.label(battle.foe)): \(Int((Double(f.hp) / Double(max(1, f.maxHP)) * 100).rounded())) percent health\(f.status.map { ", \($0.adjective)" } ?? "")."
    }

    func foeInfo() -> String {
        let f = battle.foe.cur
        return "\(battle.label(battle.foe)), level \(f.level), \(f.genderWord). \(battle.foe.types.map { $0.name }.joined(separator: " and ")) type. " + TypeChart.describeDefence(battle.foe.types) + (app.d.caught.contains(f.species) ? " You've caught one before." : "")
    }

    // MARK: choosing

    func decide() {
        guard !finished else { return }
        if battle.result != nil { finish(); return }
        if battle.needSwitch { forcedSwitch(); return }
        mainMenu()
    }

    func extraKeys(_ ev: KeyEvent) -> Bool {
        switch ev.k {
        case .char("h"): app.say(healthText(), true); return true
        case .char("i"):
            if let m = app.stack.last as? MenuScreen, m.items.indices.contains(m.i), m.items[m.i].info != nil { return false }
            app.say(foeInfo(), true); return true
        default: return false
        }
    }

    func mainMenu() {
        let c = battle.me.cur
        var items = [
            MenuItem("Fight", { [unowned self] in self.fightMenu() }),
            MenuItem("Bag", { [unowned self] in self.bagMenu() }),
            MenuItem("Joyomon", { [unowned self] in self.teamMenu(forced: false) }),
        ]
        items.append(MenuItem(battle.isWild ? "Run" : "Run (you can't run from a trainer)", { [unowned self] in self.act(.run) }))
        let m = app.menu("What will \(c.name) do?", items, intro: "", ctx: .battle, canGoBack: false)
        m.onKey = { [unowned self] ev in self.extraKeys(ev) }
        app.push(m)
    }

    func act(_ a: BAction) {
        // Close menus back to the battle screen, then play what happened.
        while app.stack.last !== self && !app.stack.isEmpty { app.popQuiet() }
        if case .pod = a, app.set.haptic_triggers { app.host?.triggerProfile("pod") }
        battle.act(a)
        if case .pod = a, app.set.haptic_triggers { app.host?.triggerProfile("battle") }
        enqueue()
    }

    func fightMenu() {
        let c = battle.me.cur
        let items = c.moves.enumerated().map { (i, slot) -> MenuItem in
            let mv = slot.move
            let eff = mv.cat == .status ? "" : (TypeChart.phrase(TypeChart.multiplier(mv.type, battle.foe.types)).map { " \($0.capitalizedFirst)." } ?? "")
            let stab = c.types.contains(mv.type) && mv.cat != .status ? " Same type bonus." : ""
            return MenuItem(label: { "\(mv.name), \(mv.type.name), \(slot.pp) of \(mv.pp) uses.\(eff)\(stab)" }, { [unowned self] in
                if slot.pp <= 0 && c.moves.contains(where: { $0.pp > 0 }) { self.app.sfx("menu_edge"); self.app.say("\(mv.name) has no uses left. Pick another move.", true); return }
                self.act(.move(i))
            }, info: { Moves.describe(mv) })
        }
        let m = app.menu("Moves", items, intro: "I describes a move.", ctx: .battle)
        m.onKey = { [unowned self] ev in self.extraKeys(ev) }
        app.push(m)
    }

    func bagMenu() {
        var items = [MenuItem]()
        for it in Items.all where app.d.count(it.id) > 0 {
            switch it.kind {
            case .pod:
                guard battle.isWild else { continue }
                items.append(MenuItem(label: { [unowned self] in "\(it.name), \(self.app.d.count(it.id)) left. Catch chance about \(Int((Battle.catchChance(self.battle.foe.cur, pod: it.id, night: self.battle.night) * 100).rounded())) percent." }, { [unowned self] in
                    self.app.d.add(it.id, -1)
                    self.act(.pod(it.id))
                }, info: { it.desc }))
            case .heal, .revive, .cure:
                items.append(MenuItem(label: { [unowned self] in "\(it.name), \(self.app.d.count(it.id)) left" }, { [unowned self] in
                    self.chooseTarget(it)
                }, info: { it.desc }))
            default: continue
            }
        }
        let m = app.menu("Bag", items, intro: battle.isWild ? "" : "You can't use Nest Pods in a trainer battle.", ctx: .battle)
        app.push(m)
    }

    func chooseTarget(_ it: Item) {
        let items = app.d.team.enumerated().map { (i, c) in
            MenuItem(label: { "\(c.name), \(c.hp) of \(c.maxHP) health\(c.fainted ? ", fainted" : "")\(c.status.map { ", \($0.adjective)" } ?? "")" }, { [unowned self] in
                if case .revive = it.kind, !c.fainted { self.app.say("\(c.name) hasn't fainted.", true); return }
                if case .heal = it.kind, c.fainted || c.hp >= c.maxHP { self.app.say(c.fainted ? "\(c.name) has fainted. A Revival Herb would help." : "\(c.name) is already at full health.", true); return }
                self.app.d.add(it.id, -1)
                self.act(.useItem(it.id, i))
            })
        }
        app.push(app.menu("Use \(it.name) on", items, ctx: .battle))
    }

    func teamMenu(forced: Bool) {
        let items = app.d.team.enumerated().map { (i, c) in
            MenuItem(label: { "\(c.name), level \(c.level), \(c.hp) of \(c.maxHP) health\(c.fainted ? ", fainted" : "")\(i == self.battle.me.active ? ", in battle" : "")" }, { [unowned self] in
                if c.fainted { self.app.sfx("menu_edge"); self.app.say("\(c.name) has fainted and can't battle.", true); return }
                if i == self.battle.me.active && !forced { self.app.say("\(c.name) is already battling.", true); return }
                if forced {
                    while self.app.stack.last !== self { self.app.popQuiet() }
                    self.battle.switchAfterFaint(i)
                    self.enqueue()
                } else { self.act(.switchTo(i)) }
            }, info: { c.fullSummary() })
        }
        let m = app.menu(forced ? "Choose your next Joyomon" : "Switch to", items, intro: "I for a full summary.", ctx: .battle, canGoBack: !forced)
        app.push(m)
    }

    func forcedSwitch() { teamMenu(forced: true) }

    // MARK: the end

    func finish() {
        guard !finished, let r = battle.result else { return }
        finished = true
        if app.set.haptic_triggers { app.host?.triggerProfile(nil) }
        while app.stack.last !== self && !app.stack.isEmpty { app.popQuiet() }
        app.popQuiet()
        var steps = [(@escaping () -> Void) -> Void]()
        let a = app
        switch r {
        case .won:
            steps.append { k in
                a.music(nil)
                a.sfx("jin_victory")
                if let t = self.battle.trainer {
                    a.d.money += t.money
                    a.say("You won! \(t.title) gives you $\(t.money). You have $\(a.d.money)." + (a.set.description_intensity == "extreme" ? " " + ExtremeNarration.battleDetail(kind: "victory", actor: self.battle.me.cur.name, target: t.title) : ""), true)
                } else { a.say("You won!" + (a.set.description_intensity == "extreme" ? " " + ExtremeNarration.battleDetail(kind: "victory", actor: self.battle.me.cur.name) : ""), true) }
                a.after(2.5, k)
            }
        case .caught:
            if let c = battle.caught {
                steps.append { k in
                    a.music(nil)
                    a.sfx("jin_catch")
                    a.haptic("caught")
                    c.status = nil
                    c.metAt = a.currentMap.name
                    a.say((self.battle.recruited ? "\(c.sp.name) joined you! " : "Gotcha! \(c.sp.name) was caught! ") + (a.d.caught.contains(c.species) ? "" : "New JoyoDex entry: \(c.sp.name), the \(c.sp.english).") + (a.set.description_intensity == "extreme" ? " " + ExtremeNarration.battleDetail(kind: self.battle.recruited ? "recruit" : "caught", actor: c.sp.name) : ""), true)
                    a.after(2.5) { a.receiveCreature(c, gift: false, k) }
                }
            }
        case .ran: break
        case .lost:
            if battle.trainer?.canLose == true {
                steps.append { k in
                    for c in a.d.team { c.healFully() }
                    a.say("You lost this time, but it was only a practice battle. Your Joyomon have had a rest." + (a.set.description_intensity == "extreme" ? " " + ExtremeNarration.battleDetail(kind: "defeat") : ""), true)
                    a.after(2.0, k)
                }
            }
        }
        // New moves.
        for (c, mv) in battle.pendingLearn { steps.append { k in a.offerMove(c, mv, k) } }
        // Evolution.
        if r != .lost {
            steps.append { k in
                let list = EvolutionScene.candidates(a.d.team, leveled: self.battle.leveledUp, map: a.d.map, night: a.d.night)
                a.runEvolutions(list, k)
            }
        }
        a.chain(steps) {
            if r == .lost && self.battle.trainer?.canLose != true {
                self.done(r)
                a.whiteout()
                return
            }
            a.enterMapAudio()
            a.updateLoops()
            a.save()
            self.done(r)
        }
    }
}

// MARK: - evolution

public final class EvolutionScreen: Screen {
    let scene: EvolutionScene
    var beats: [EvoBeat] = []
    var left = 0.0
    var phase = 0          // 0 opening, 1 closing, 2 done
    var started = false
    let done: (Bool) -> Void

    public init(_ app: GameApp, scene: EvolutionScene, done: @escaping (Bool) -> Void) {
        self.scene = scene
        self.done = done
        super.init(app)
    }
    public override var context: InputContext { .menu }
    public override func title() -> String { "Evolution" }

    public override func onShow() {
        guard !started else { return }
        started = true
        app.music(nil)
        app.host?.loops([]); app.silenceSonar()
        beats = scene.opening
        nextBeat()
    }

    func nextBeat() {
        if beats.isEmpty {
            if phase == 0 { phase = 1; beats = scene.complete(); if beats.isEmpty { end(); return } }
            else { end(); return }
        }
        let b = beats.removeFirst()
        if let s = b.sound { app.sfx(s) }
        if let h = b.haptic { app.haptic(h) }
        if !b.text.isEmpty { app.say(b.text, true) }
        left = app.instant ? 0 : b.wait + Double(b.text.count) * 0.035
    }

    func end() {
        guard phase != 2 else { return }
        phase = 2
        app.popQuiet()
        let learn = scene.pendingLearn
        let a = app
        a.chain(learn.map { mv in { k in a.offerMove(self.scene.creature, mv, k) } }) {
            if !self.scene.cancelled { a.d.seen.insert(self.scene.to); a.d.caught.insert(self.scene.to) }
            a.save()
            self.done(!self.scene.cancelled)
        }
    }

    public override func update(_ dt: Double) {
        guard phase < 2, app.stack.last === self else { return }
        left -= dt
        if left <= 0 { nextBeat() }
    }

    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .escape, .backspace, .char("x"):
            if phase == 0 { beats = scene.cancel(); phase = 1; app.sfx("menu_back"); nextBeat() }
        case .enter, .space:
            if phase == 1 { app.host?.stopSpeech(); left = 0 }
            else { app.say("\(scene.creature.name) is evolving. Wait, or press Escape or Circle to stop it.", true) }
        case .speakCurrent: app.say(app.caption, true)
        default: break
        }
    }
}

extension GameApp {
    public func trainerBattle(_ t: Trainer, done: @escaping (Bool) -> Void) {
        let foes = Trainers.team(t, playerStarter: d.starter.isEmpty ? "kiwipi" : d.starter, rng: &rng)
        let b = Battle(trainer: t, mine: d.team, foes: foes, rng: RNG(seed: rng.next()))
        haptic("encounter")
        push(BattleScreen(self, battle: b, music: t.music) { r in done(r == .won) })
    }

    public func wildBattle(_ c: Creature, music m: String, done: @escaping (BattleResult) -> Void) {
        let b = Battle(trainer: nil, mine: d.team, foes: [c], rng: RNG(seed: rng.next()))
        sfx("encounter_sting")
        haptic(c.sp.legendary ? "legend" : "encounter")
        push(BattleScreen(self, battle: b, music: m, done: done))
    }

    /// Run steps one after another; each calls its continuation when finished.
    public func chain(_ steps: [(@escaping () -> Void) -> Void], _ end: @escaping () -> Void) {
        var rest = steps
        func next() {
            if rest.isEmpty { end(); return }
            let s = rest.removeFirst()
            s(next)
        }
        next()
    }

    public func runEvolutions(_ list: [(Creature, String)], _ k: @escaping () -> Void) {
        chain(list.map { (c, to) in { next in
            self.push(EvolutionScreen(self, scene: EvolutionScene(creature: c, to: to, intensity: self.set.description_intensity)) { _ in next() })
        } }, k)
    }

    /// A Joyomon wants to learn a move: learn it, or choose one to forget.
    public func offerMove(_ c: Creature, _ mv: String, _ k: @escaping () -> Void) {
        if c.moves.contains(where: { $0.id == mv }) { k(); return }
        let m = Moves.get(mv)
        if c.moves.count < 4 {
            c.moves.append(MoveSlot(mv)); sfx("learn"); say("\(c.name) learned \(m.name)!" + (set.description_intensity == "extreme" ? " " + ExtremeNarration.battleDetail(kind: "learnMove", actor: c.name, move: m) : ""), true); after(1.5, k); return
        }
        var items = c.moves.enumerated().map { (i, slot) in
            MenuItem("Forget \(slot.move.name)", { [unowned self] in
                self.popQuiet()
                let old = slot.move.name
                c.moves[i] = MoveSlot(mv)
                self.sfx("learn")
                self.say("1, 2 and... poof! \(c.name) forgot \(old) and learned \(m.name)!" + (self.set.description_intensity == "extreme" ? " " + ExtremeNarration.battleDetail(kind: "learnMove", actor: c.name, move: m) : ""), true)
                self.after(2.0, k)
            }, info: { Moves.describe(slot.move) })
        }
        items.append(MenuItem("Don't learn \(m.name)", { [unowned self] in self.popQuiet(); self.say("\(c.name) did not learn \(m.name).", true); self.after(1.2, k) }))
        let menu = self.menu("\(c.name) wants to learn \(m.name)", items, intro: "\(Moves.describe(m)) But \(c.name) already knows four moves. Choose one to forget, or don't learn it. I describes a move.", canGoBack: false)
        push(menu)
    }
}
