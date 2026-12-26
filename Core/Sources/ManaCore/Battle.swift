// SPDX-License-Identifier: GPL-2.0-or-later
// Turn-based battles: one Joyomon a side, switching, items, catching with Nest Pods and running.
// The battle only produces events (text, sound, haptic); the game reads them out in order.
import Foundation

public struct BEvent: Equatable {
    public var text: String
    public var sound: String?
    public var haptic: String?
    public init(_ text: String, sound: String? = nil, haptic: String? = nil) { self.text = text; self.sound = sound; self.haptic = haptic }
}

public final class BSide {
    public var party: [Creature]
    public var active: Int
    public var stages: [Stat: Int] = [:]
    public var tempTypes: [PType]?
    public var confused = 0
    public var sleepTurns = 0
    public var flinch = false
    public var endured = false
    public var participants: Set<Int> = []
    init(_ party: [Creature], active: Int) { self.party = party; self.active = active; participants = [active] }
    public var cur: Creature { party[active] }
    public var types: [PType] { tempTypes ?? cur.types }
    public var aliveCount: Int { party.filter { !$0.fainted }.count }
    func resetVolatile() { stages = [:]; tempTypes = nil; confused = 0; flinch = false }
    func stage(_ s: Stat) -> Int { stages[s] ?? 0 }
    func eff(_ s: Stat) -> Double {
        let i: Int
        switch s { case .atk: i = 1; case .def: i = 2; case .spa: i = 3; case .spd: i = 4; case .spe: i = 5 }
        let st = stage(s)
        var v = Double(cur.stat(i)) * (st >= 0 ? Double(2 + st) / 2 : 2 / Double(2 - st))
        if s == .spe && cur.status == .stunned { v *= 0.5 }
        if s == .spe && cur.energy < 20 { v *= 0.9 }
        return v
    }
}

public enum BattleResult: Equatable { case won, lost, ran, caught }
public enum BAction: Equatable { case move(Int), switchTo(Int), useItem(String, Int), pod(String), run }

public final class Battle {
    public let trainer: Trainer?
    public let me: BSide
    public let foe: BSide
    public var rng: RNG
    public var events: [BEvent] = []
    public private(set) var result: BattleResult?
    public private(set) var needSwitch = false
    public var night = false
    /// Description intensity; Extreme adds a concrete layer to every
    /// battle event (Charlie, 2026-12-26), occurrence-counted so a
    /// repeated event is never worded the same way twice.
    public var intensity = "graphic"
    var extremeCounts: [String: Int] = [:]
    public var announceHealth = true
    public var playerName = "You"
    public private(set) var caught: Creature?
    public var pendingLearn: [(Creature, String)] = []
    /// Creatures that levelled up this battle; after the battle each is checked for evolution.
    public private(set) var leveledUp: [Creature] = []
    public private(set) var runs = 0
    public private(set) var turnCount = 0
    public var isWild: Bool { trainer == nil }

    public init(trainer: Trainer?, mine: [Creature], foes: [Creature], rng: RNG) {
        self.trainer = trainer
        let first = mine.firstIndex { !$0.fainted } ?? 0
        me = BSide(mine, active: first)
        foe = BSide(foes, active: 0)
        self.rng = rng
    }

    func say(_ t: String, _ s: String? = nil, _ h: String? = nil,
             detail kind: String? = nil, actor: String = "", target: String = "",
             move: Move? = nil) {
        var text = t
        if intensity == "extreme", let kind {
            let key = kind + "|" + actor + "|" + target + "|" + (move?.id ?? "")
            let occ = extremeCounts[key, default: 0]
            extremeCounts[key] = occ + 1
            let layer = ExtremeNarration.battleDetail(kind: kind, actor: actor,
                                                      target: target, move: move,
                                                      occurrence: occ)
            text = text.isEmpty ? layer : text + " " + layer
        }
        events.append(BEvent(text, sound: s, haptic: h))
    }

    public func label(_ side: BSide, cap: Bool = true) -> String {
        if side === me { return side.cur.name }
        if let t = trainer { return "\(t.title)'s \(side.cur.name)" }
        return (cap ? "The wild " : "the wild ") + side.cur.name
    }

    public func start() {
        events = []
        let f = foe.cur
        if let t = trainer {
            say("\(t.title) wants to battle!", nil, "encounter", detail: "trainerStart", actor: t.title, target: f.name)
            say("\(t.title) sends out \(f.name), level \(f.level), \(f.genderWord).", f.sp.callKey, detail: "sendOut", actor: t.title, target: f.name)
        } else {
            let form = f.formName.isEmpty ? "" : " \(f.formName.capitalized) form."
            let shiny = f.shiny ? " Its colours are unusually bright!" : ""
            say("A wild \(f.name) appeared! Level \(f.level), \(f.genderWord). \(f.displayTypes()) type.\(form)\(shiny)", f.sp.callKey, f.sp.legendary ? "legend" : "encounter", detail: "wildStart", actor: f.name)
        }
        say("Go, \(me.cur.name)!", "switch_in", detail: "sendOut", actor: me.cur.name)
    }

    // MARK: turns

    public func act(_ a: BAction) {
        events = []
        guard result == nil, !needSwitch else { return }
        switch a {
        case .run:
            if trainer != nil { say("You can't run from a trainer battle.", detail: "cantRun"); return }
            runs += 1
            let p = 0.5 + 0.2 * Double(runs - 1) + (me.eff(.spe) - foe.eff(.spe)) / 200
            if rng.chance(p) { say("You got away safely.", "run_away", detail: "runSuccess", actor: me.cur.name, target: foe.cur.name); result = .ran; return }
            say("You couldn't get away!", "bump", detail: "runFail", actor: me.cur.name, target: foe.cur.name)
            foeTurn()
        case .pod(let id):
            if trainer != nil { say("You can't catch another trainer's Joyomon.", detail: "cantCatch", target: foe.cur.name); return }
            if throwPod(id) { return }
            foeTurn()
        case .useItem(let id, let idx):
            useItem(id, on: me.party[idx])
            foeTurn()
        case .switchTo(let i):
            doSwitch(i)
            foeTurn()
        case .move(let i):
            let myMove = me.cur.moves.indices.contains(i) ? i : 0
            let fm = chooseFoeMove()
            let mp = me.cur.moves.isEmpty ? 0 : me.cur.moves[myMove].move.priority
            let fp = fm.map { foe.cur.moves[$0].move.priority } ?? 0
            let meFirst = mp != fp ? mp > fp : (me.eff(.spe) != foe.eff(.spe) ? me.eff(.spe) > foe.eff(.spe) : rng.chance(0.5))
            if meFirst {
                execute(me, foe, myMove)
                if result == nil && !foe.cur.fainted && !me.cur.fainted { execute(foe, me, fm) }
            } else {
                execute(foe, me, fm)
                if result == nil && !me.cur.fainted && !foe.cur.fainted { execute(me, foe, myMove) }
            }
            checkFaints()
            if result == nil && !needSwitch { endOfTurn() }
            return
        }
        checkFaints()
        if result == nil && !needSwitch { endOfTurn() }
    }

    private func foeTurn() {
        guard result == nil, !foe.cur.fainted else { return }
        execute(foe, me, chooseFoeMove())
    }

    func doSwitch(_ i: Int) {
        guard me.party.indices.contains(i), !me.party[i].fainted, i != me.active else { return }
        say("Come back, \(me.cur.name)!", "switch_out", detail: "switchOut", actor: me.cur.name)
        me.active = i
        me.resetVolatile()
        me.participants.insert(i)
        say("Go, \(me.cur.name)!", me.cur.sp.callKey, detail: "switchIn", actor: me.cur.name)
    }

    public func switchAfterFaint(_ i: Int) {
        events = []
        guard needSwitch, me.party.indices.contains(i), !me.party[i].fainted else { return }
        needSwitch = false
        me.active = i
        me.resetVolatile()
        me.participants = [i]
        say("Go, \(me.cur.name)!", me.cur.sp.callKey, detail: "switchIn", actor: me.cur.name)
    }

    // MARK: items and catching

    public func useItem(_ id: String, on c: Creature) {
        let it = Items.get(id)
        switch it.kind {
        case .heal(let n):
            let before = c.hp
            c.hp = n == 0 ? c.maxHP : min(c.maxHP, c.hp + n)
            say("You used \(it.name). \(c.name) got back \(c.hp - before) health.", "heal_hp", "heal", detail: "itemHeal", target: c.name)
        case .revive:
            c.hp = max(1, c.maxHP / 2)
            c.status = nil
            say("You used \(it.name). \(c.name) is back on \(c.their) feet!", "heal_hp", "heal", detail: "itemRevive", target: c.name)
        case .cure:
            c.status = nil
            if c === me.cur { me.confused = 0 }
            say("You used \(it.name). \(c.name) feels fresh again.", "heal_hp", "heal", detail: "itemCure", target: c.name)
        default:
            say("That can't be used now.", detail: "cantUse", target: c.name)
        }
    }

    public static func catchChance(_ c: Creature, pod: String, night: Bool) -> Double {
        let mx = Double(c.maxHP), hp = Double(max(1, c.hp))
        var bonus: Double
        if case .pod(let b) = Items.get(pod).kind { bonus = b } else { bonus = 1 }
        if pod == "dusk_pod" && night { bonus = 3 }
        let st: Double = c.status == .asleep ? 2 : (c.status == nil ? 1 : 1.5)
        let low = max(1, Double(30 - c.level) / 10)
        let a = (3 * mx - 2 * hp) * Double(c.sp.catchRate) * bonus * st * low / (3 * mx)
        return min(1, a / 255)
    }

    /// True when the battle ended with a catch.
    func throwPod(_ id: String) -> Bool {
        let c = foe.cur
        let name = Items.get(id).name
        say("You threw a \(name)!", "pod_throw", "pod_throw", detail: "podThrow", target: c.name)
        let p = Battle.catchChance(c, pod: id, night: night)
        let shakeP = pow(p, 0.25)
        var shakes = 0
        while shakes < 4 && rng.chance(shakeP) { shakes += 1 }
        for i in 0..<min(shakes, 3) { say(["Wobble.", "Wobble.", "Wobble."][i], "pod_shake", i % 2 == 0 ? "shake_left" : "shake_right", detail: "podWobble\(i + 1)", target: c.name) }
        if shakes >= 4 {
            say("Click! \(c.name) settled into the pod. Caught!", "pod_click", "caught", detail: "caught", target: c.name)
            caught = c
            result = .caught
            return true
        }
        let lines = ["Oh no! It burst out straight away!", "Aww, it almost settled!", "So close! It wriggled free!", "Argh! It was nearly caught!"]
        say(lines[min(shakes, 3)], "pod_open", "breakout", detail: "breakout", target: c.name)
        return false
    }

    // MARK: moves

    func chooseFoeMove() -> Int? {
        let c = foe.cur
        let usable = c.moves.indices.filter { c.moves[$0].pp > 0 }
        guard !usable.isEmpty else { return nil }
        if trainer == nil || rng.chance(0.25) { return rng.pick(usable) }
        var best = usable[0], bestScore = -1.0
        for i in usable {
            let m = c.moves[i].move
            var s: Double
            if m.cat == .status {
                s = 25
                if case .heal = m.effect { s = c.hp * 2 < c.maxHP ? 120 : 0 }
                if case .status = m.effect, me.cur.status != nil { s = 0 }
            } else {
                s = Double(m.power) * TypeChart.multiplier(m.type, me.types) * (foe.types.contains(m.type) ? 1.5 : 1) * Double(m.acc == 0 ? 100 : m.acc) / 100
            }
            s *= 0.85 + 0.3 * rng.unit()
            if s > bestScore { bestScore = s; best = i }
        }
        return best
    }

    func execute(_ u: BSide, _ t: BSide, _ slot: Int?) {
        let user = u.cur
        guard !user.fainted else { return }
        if user.status == .asleep {
            u.sleepTurns -= 1
            if u.sleepTurns > 0 { say("\(label(u)) is fast asleep.", "status_sleep", detail: "sleeping", actor: user.name); return }
            user.status = nil
            say("\(label(u)) woke up!", detail: "woke", actor: user.name)
        }
        if user.status == .stunned && rng.chance(0.25) { say("\(label(u)) is stunned and can't move!", "status_stun", u === me ? "stun_me" : nil, detail: "stunned", actor: user.name); return }
        if u.flinch { u.flinch = false; say("\(label(u)) flinched and couldn't move!", detail: "flinched", actor: user.name); return }
        if u.confused > 0 {
            u.confused -= 1
            if u.confused == 0 { say("\(label(u)) snapped out of confusion.", detail: "snappedOut", actor: user.name) } else {
                say("\(label(u)) is confused.", "status_confuse", detail: "confused", actor: user.name)
                if rng.chance(0.33) {
                    let d = max(1, Int(Double((2 * user.level / 5 + 2) * 40) * u.eff(.atk) / u.eff(.def) / 50) + 2)
                    user.hp = max(0, user.hp - d)
                    say("It hurt itself in its confusion!", "hit_plain", u === me ? "hit_me" : "hit_foe", detail: "confusionSelf", actor: user.name)
                    return
                }
            }
        }
        if u === me && user.careAverage < 30 && user.bond < 40 && rng.chance(0.25) {
            let (need, _) = user.lowestNeed
            say("\(user.name) is too \(need) to concentrate, and doesn't listen. Looking after \(user.name) will help.", detail: "lowCare", actor: user.name)
            return
        }
        let move: Move
        if let s = slot, user.moves.indices.contains(s), user.moves[s].pp > 0 {
            user.moves[s].pp -= 1
            move = user.moves[s].move
        } else {
            move = Move(id: "struggle", name: "Last Stand", type: .plain, cat: .physical, power: 40, acc: 0, pp: 1, effect: .recoil, chance: 100, priority: 0, desc: "")
            say("\(label(u)) has no moves left!", detail: "noMoves", actor: user.name)
        }
        say("\(label(u)) used \(move.name)!", "move_\(move.type.rawValue)", detail: "move", actor: user.name, target: t.cur.name, move: move)
        if move.acc > 0 && !rng.chance(Double(move.acc) / 100) {
            say("\(u === me ? label(t) : user.name) avoided the attack!", "miss", detail: "miss", actor: user.name, target: t.cur.name, move: move)
            return
        }
        if move.cat == .status { applyEffect(move, u, t, damage: 0); return }

        let eff = TypeChart.multiplier(move.type, t.types)
        if eff == 0 { say("It doesn't affect \(label(t, cap: false)).", "miss", detail: "immune", actor: user.name, target: t.cur.name, move: move); return }
        let physical = move.cat == .physical
        let a = u.eff(physical ? .atk : .spa), d = t.eff(physical ? .def : .spd)
        let critRate = move.effect == .highCrit ? 0.125 : (u === me && user.bond >= 80 ? 0.09 : 0.0625)
        let crit = rng.chance(critRate)
        var dmg = (Double(2 * user.level / 5 + 2) * Double(move.power) * a / d) / 50 + 2
        if u.types.contains(move.type) { dmg *= 1.5 }
        dmg *= eff
        dmg *= 0.85 + 0.15 * rng.unit()
        if crit { dmg *= 1.5 }
        if physical && user.status == .scorched { dmg *= 0.5 }
        if u === me { dmg *= 0.9 + 0.2 * user.careAverage / 100 }
        var n = max(1, Int(dmg))
        let target = t.cur
        if n >= target.hp && t === me && target.bond >= 80 && !t.endured && target.hp > 1 && rng.chance(0.3) {
            n = target.hp - 1
            t.endured = true
        }
        target.hp = max(0, target.hp - n)
        let snd = eff > 1 ? "hit_super" : eff < 1 ? "hit_weak" : "hit_plain"
        var text = crit ? "A critical hit! " : ""
        if let ph = TypeChart.phrase(eff) { text += ph + " " }
        if announceHealth && !target.fainted { text += "\(target.name) has \(max(1, target.hp * 100 / target.maxHP)) percent health." }
        let hap = (t === me ? "hit_me" : "hit_foe") + (eff > 1 || crit ? "_big" : "")
        say(text.trimmingCharacters(in: .whitespaces), crit ? "crit" : snd, hap, detail: crit ? "crit" : eff > 1 ? "superHit" : eff < 1 ? "weakHit" : "plainHit", actor: user.name, target: target.name, move: move)
        if t.endured && target.hp == 1 && n > 0 && t === me {
            say("\(target.name) held on for \(playerName), out of sheer friendship!", detail: "endured", actor: target.name)
        }
        applyEffect(move, u, t, damage: n)
    }

    func applyEffect(_ m: Move, _ u: BSide, _ t: BSide, damage: Int) {
        let isStatus = m.cat == .status
        let rolls = isStatus || rng.chance(Double(m.chance) / 100)
        switch m.effect {
        case .none, .highCrit: break
        case .status(let s):
            guard rolls, !t.cur.fainted else { break }
            if t.cur.status != nil { if isStatus { say("But \(label(t, cap: false)) already has a problem.", detail: "statusAlready", target: t.cur.name, move: m) }; break }
            if s == .poisoned && t.types.contains(.steam) || s == .scorched && t.types.contains(.volcanic) || s == .stunned && t.types.contains(.storm) {
                if isStatus { say("It doesn't affect \(label(t, cap: false)).", detail: "immune", actor: u.cur.name, target: t.cur.name, move: m) }; break
            }
            t.cur.status = s
            if s == .asleep { t.sleepTurns = rng.int(2, 4) }
            let words: [Status: String] = [.scorched: "was scorched", .poisoned: "was poisoned", .stunned: "is stunned and may not move", .asleep: "fell asleep"]
            say("\(label(t)) \(words[s]!).", "status_\(s == .scorched ? "burn" : s == .poisoned ? "poison" : s == .stunned ? "stun" : "sleep")", detail: s == .scorched ? "statusScorched" : s == .poisoned ? "statusPoisoned" : s == .stunned ? "statusStunned" : "statusAsleep", actor: u.cur.name, target: t.cur.name, move: m)
        case .confuse:
            guard rolls, !t.cur.fainted, t.confused == 0 else { if isStatus { say("It didn't work.", detail: "nothingChanged", actor: u.cur.name, target: t.cur.name, move: m) }; break }
            t.confused = rng.int(2, 5)
            say("\(label(t)) became confused!", "status_confuse", detail: "confuseApplied", actor: u.cur.name, target: t.cur.name, move: m)
        case .selfStat(let s, let n):
            guard rolls else { break }
            changeStage(u, s, n)
        case .foeStat(let s, let n):
            guard rolls, !t.cur.fainted else { break }
            changeStage(t, s, n)
        case .heal:
            let c = u.cur
            if c.hp >= c.maxHP { say("\(label(u))'s health is already full.", detail: "alreadyFull", actor: u.cur.name, move: m); break }
            let before = c.hp
            c.hp = min(c.maxHP, c.hp + c.maxHP / 2)
            say("\(label(u)) got back \(c.hp - before) health.", "heal_hp", u === me ? "heal" : nil, detail: "healMove", actor: c.name, move: m)
        case .drain:
            let c = u.cur
            let g = max(1, damage / 2)
            c.hp = min(c.maxHP, c.hp + g)
            say("\(label(u)) drained some energy.", "heal_hp", detail: "drain", actor: c.name, target: t.cur.name, move: m)
        case .recoil:
            let c = u.cur
            c.hp = max(0, c.hp - max(1, damage / 4))
            say("\(label(u)) is hurt by the effort.", detail: "recoil", actor: c.name, move: m)
        case .rest:
            let c = u.cur
            c.hp = c.maxHP
            c.status = .asleep
            u.sleepTurns = 3
            say("\(label(u)) curled up and fell asleep. Health fully restored.", "status_sleep", u === me ? "heal" : nil, detail: "restMove", actor: c.name, move: m)
        case .flinch:
            if rolls && !t.cur.fainted { t.flinch = true }
        case .selfType(let ty):
            let newTypes: [PType] = ty.map { [$0] } ?? [t.types[0]]
            if u.types == newTypes { say("But nothing changed.", detail: "nothingChanged", actor: u.cur.name, move: m); break }
            u.tempTypes = newTypes
            say("\(label(u)) changed type! It is now \(newTypes.map { $0.name }.joined(separator: " and ")) type.", "type_change", "type_change", detail: "typeChange", actor: u.cur.name, move: m)
        case .foeType(let ty):
            guard !t.cur.fainted else { break }
            if t.types == [ty] { say("But \(label(t, cap: false)) is already \(ty.name) type.", detail: "nothingChanged", target: t.cur.name, move: m); break }
            t.tempTypes = [ty]
            say("\(label(t)) is now \(ty.name) type!", "type_change", "type_change", detail: "typeChange", actor: u.cur.name, target: t.cur.name, move: m)
        }
    }

    func changeStage(_ s: BSide, _ st: Stat, _ n: Int) {
        let cur = s.stage(st)
        let nv = max(-6, min(6, cur + n))
        if nv == cur { say("\(label(s))'s \(st.name) won't go any \(n > 0 ? "higher" : "lower").", detail: "statLimit", actor: s.cur.name); return }
        s.stages[st] = nv
        let how = abs(n) >= 2 ? (n > 0 ? "rose sharply" : "fell sharply") : (n > 0 ? "rose" : "fell")
        say("\(label(s))'s \(st.name) \(how).", n > 0 ? "stat_up" : "stat_down", detail: n > 0 ? "statUp" : "statDown", actor: s.cur.name)
    }

    // MARK: end of turn and fainting

    func endOfTurn() {
        turnCount += 1
        for s in [me, foe] {
            let c = s.cur
            guard !c.fainted else { continue }
            if c.status == .scorched || c.status == .poisoned {
                let d = max(1, c.maxHP / (c.status == .poisoned ? 8 : 16))
                c.hp = max(0, c.hp - d)
                say("\(label(s)) is hurt by \(c.status == .poisoned ? "poison" : "its scorch").", c.status == .poisoned ? "status_poison" : "status_burn", detail: c.status == .poisoned ? "hurtPoison" : "hurtScorch", actor: c.name)
            }
        }
        checkFaints()
    }

    func checkFaints() {
        if foe.cur.fainted && result == nil {
            say("\(label(foe)) fainted!", "faint", "faint_foe", detail: "faintFoe", actor: foe.cur.name)
            awardXP()
            if encourageFallen() { return }
            if let next = foe.party.firstIndex(where: { !$0.fainted }) {
                foe.active = next
                foe.resetVolatile()
                me.participants = [me.active]
                say("\(trainer!.title) sends out \(foe.cur.name), level \(foe.cur.level), \(foe.cur.genderWord).", foe.cur.sp.callKey, detail: "nextFoe", actor: trainer!.title, target: foe.cur.name)
            } else {
                result = .won
                if let t = trainer {
                    say("You defeated \(t.title)!", detail: "trainerDefeated", actor: t.title)
                    if !t.lose.isEmpty { say("\(t.name): \(t.lose)", detail: "trainerLose", actor: t.name) }
                }
            }
        }
        if me.cur.fainted && result == nil {
            say("\(me.cur.name) fainted!", "faint", "faint_me", detail: "faintMe", actor: me.cur.name)
            me.cur.happy = max(0, me.cur.happy - 5)
            if me.aliveCount > 0 { needSwitch = true } else {
                result = .lost
                say("You have no Joyomon left who can battle.", detail: "defeat")
            }
        }
    }

    /// The Encouraging type cheers on a foe even after it faints. A cheered-up wild Joyomon may get up and ask to join you.
    public var recruited = false
    func encourageFallen() -> Bool {
        guard me.types.contains(.encouraging), !me.cur.fainted else { return false }
        let f = foe.cur
        let cheers = ["You did so well! Never give up!", "What a great battle! You'll be even stronger next time!", "Kia kaha! You were awesome out there!", "Ka pai! That was brave!"]
        say("\(me.cur.name) cheers on the fainted \(f.name): \(rng.pick(cheers))", "encourage", "encourage", detail: "encourage", actor: me.cur.name, target: f.name)
        if trainer == nil && caught == nil && rng.chance(0.3) {
            f.hp = max(1, f.maxHP / 2)
            say("Encouraged, \(label(foe)) gets back up, chirps happily and decides to join you!", "pod_click", "caught", detail: "recruit", actor: f.name)
            caught = f
            recruited = true
            result = .caught
            return true
        }
        say("\(f.name) looks encouraged.\(trainer != nil ? " Even its trainer smiles." : "")", detail: "encourage", actor: me.cur.name, target: f.name)
        return false
    }

    func awardXP() {
        let f = foe.cur
        let alive = me.participants.filter { !me.party[$0].fainted }
        guard !alive.isEmpty else { return }
        let total = Double(f.sp.xp * f.level) / 7 * (trainer == nil ? 1 : 1.5)
        let each = max(1, Int(total / Double(alive.count)))
        for i in alive.sorted() {
            let c = me.party[i]
            if c.level >= 100 { continue }
            c.xp += each
            say("\(c.name) gained \(each) experience.", "xp_tick", detail: "xp", actor: c.name)
            c.bond = min(100, c.bond + 1)
            while c.level < 100 && c.xp >= Creature.xpFor(c.level + 1) {
                let oldMax = c.maxHP
                c.level += 1
                c.hp = min(c.maxHP, c.hp + c.maxHP - oldMax)
                say("\(c.name) grew to level \(c.level)!", "level_up", "level_up", detail: "levelUp", actor: c.name)
                if !leveledUp.contains(where: { $0 === c }) { leveledUp.append(c) }
                for m in c.movesLearnedAt(c.level) {
                    if c.moves.count < 4 {
                        c.moves.append(MoveSlot(m))
                        say("\(c.name) learned \(Moves.get(m).name)!", "learn", detail: "learnMove", actor: c.name, move: Moves.get(m))
                    } else {
                        pendingLearn.append((c, m))
                    }
                }
            }
        }
    }
}
