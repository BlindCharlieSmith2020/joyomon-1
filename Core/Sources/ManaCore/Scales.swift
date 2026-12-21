// SPDX-License-Identifier: GPL-2.0-or-later
// Home scales: weigh Charlie and/or his Joyomon. Kind, judgement-free,
// no health coaching or medical advice. In-game starting weight is a
// neutral game value, never Charlie's real weight hard-coded.
import Foundation

public enum Scales {
    public static func kgText(_ kg: Double) -> String {
        String(format: "%.1f kilograms", (kg * 10).rounded() / 10)
    }

    public static func joyomonWeightKg(_ c: Creature) -> Double {
        let sp = c.sp
        let base = Double(sp.base[0] + sp.base[1] + sp.base[2]) / 12.0
        let level = 0.7 + Double(c.level) / 60.0
        let condition = 0.92 + Double(c.happy) / 500.0 + Double(c.hunger) / 800.0
        return max(0.3, (base * level * condition * 10).rounded() / 10)
    }

    public static func changeText(previous: Double?, current: Double) -> String {
        guard let previous else { return "First weigh-in recorded." }
        let diff = ((current - previous) * 10).rounded() / 10
        if abs(diff) < 0.05 { return "Exactly the same as last time." }
        return diff > 0
            ? String(format: "Up %.1f kilograms since last time.", diff)
            : String(format: "Down %.1f kilograms since last time.", -diff)
    }
}

extension GameApp {
    func scalesMenu(kitchen: Bool = false) {
        sfx("scales_beep"); haptic("scales_step_on")
        let lead = d.team.first
        let items: [MenuItem] = [
            MenuItem("Weigh myself", { [unowned self] in self.weighPlayer() }),
            MenuItem(lead.map { "Weigh my Joyomon, \($0.name)" } ?? "Weigh my Joyomon", { [unowned self] in self.weighJoyomon() }),
            MenuItem("Weigh both of us", { [unowned self] in self.weighBoth() }),
            MenuItem("Hear last weights", { [unowned self] in self.say(self.lastWeightsText(), true) }),
            MenuItem("Weight history", { [unowned self] in self.say(self.weightHistoryText(), true) }),
            MenuItem("Step away from the scales", { [unowned self] in self.popQuiet(); self.resumeQuiet() }),
        ]
        let m = menu(kitchen ? "Kitchen scales" : "Bathroom scales", items,
                     intro: "Talking scales on the floor. Step on, stand still, numbers settling, beep, step off. Every action described, kindly, with no judgement.")
        m.onBack = { [unowned self] in self.popQuiet(); self.resumeQuiet() }
        push(m)
    }

    func updatePlayerWeight() -> Double {
        let days = max(0, d.day - d.lastWeighDay)
        if days > 0 && d.lastWeighDay > 0 {
            var drift = Double(days) * (d.needs.hunger > 70 ? 0.03 : d.needs.hunger < 30 ? -0.05 : 0.0)
            if !d.sicknessID.isEmpty { drift -= Double(days) * 0.08 }
            drift += Double(days) * (Double(rng.int(0, 4)) - 2) * 0.01
            d.playerWeightKg = max(35, min(250, ((d.playerWeightKg + drift) * 10).rounded() / 10))
        }
        d.lastWeighDay = d.day
        return d.playerWeightKg
    }

    func recordWeight(who: String, kg: Double) -> Double? {
        let previous = d.weightHistory.last(where: { $0.split(separator: "|").dropFirst().first.map(String.init) == who })
            .flatMap { Double($0.split(separator: "|").last.map(String.init) ?? "") }
        d.weightHistory.append("\(d.day)|\(who)|\(String(format: "%.1f", kg))")
        if d.weightHistory.count > 200 { d.weightHistory.removeFirst(d.weightHistory.count - 200) }
        return previous
    }

    public func weighPlayerText() -> String {
        let kg = updatePlayerWeight()
        let previous = recordWeight(who: "Charlie", kg: kg)
        save()
        return "You step onto the scales. The platform clicks under your feet. Stand still, arms relaxed. Numbers settling, settling, beep. \(Scales.kgText(kg)). \(Scales.changeText(previous: previous, current: kg)) You step off, and the scales say goodbye with a soft beep."
    }

    public func weighJoyomonText() -> String {
        guard let lead = d.team.first else {
            return "You have no Joyomon with you yet. Once Professor Kingi gives you your first friend, the scales will happily weigh them too."
        }
        let kg = Scales.joyomonWeightKg(lead)
        let previous = recordWeight(who: lead.name, kg: kg)
        save()
        return "\(lead.name) hops onto the scales and tries very hard to stand still. Little feet shuffle. Numbers settling, settling, beep. \(lead.name) weighs \(Scales.kgText(kg)). \(Scales.changeText(previous: previous, current: kg)) \(lead.name) hops off, very proud."
    }

    func weighPlayer() { sfx("scales_settle"); haptic("scales_step_on"); say(weighPlayerText(), true); sfx("scales_beep"); haptic("scales_done") }
    func weighJoyomon() { sfx("scales_settle"); haptic("scales_step_on"); say(weighJoyomonText(), true); sfx("scales_beep"); haptic("scales_done") }
    func weighBoth() {
        sfx("scales_settle"); haptic("scales_step_on")
        say(weighPlayerText() + " " + weighJoyomonText(), true)
        sfx("scales_beep"); haptic("scales_done")
    }

    public func lastWeightsText() -> String {
        var seen: [String: String] = [:]
        for entry in d.weightHistory.reversed() {
            let parts = entry.split(separator: "|").map(String.init)
            guard parts.count == 3, seen[parts[1]] == nil else { continue }
            seen[parts[1]] = "Day \(parts[0]): \(parts[1]), \(parts[2]) kilograms"
        }
        if seen.isEmpty { return "No weigh-ins yet. Step on whenever you like; the scales are patient and kind." }
        return "Last weights. " + seen.values.sorted().joined(separator: ". ") + "."
    }

    public func weightHistoryText() -> String {
        if d.weightHistory.isEmpty { return "No weight history yet." }
        let lines = d.weightHistory.suffix(20).map { entry -> String in
            let parts = entry.split(separator: "|").map(String.init)
            return parts.count == 3 ? "Day \(parts[0]), \(parts[1]), \(parts[2]) kilograms" : entry
        }
        return "Weight history, oldest to newest. " + lines.joined(separator: ". ") + "."
    }
}
