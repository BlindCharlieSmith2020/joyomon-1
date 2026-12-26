// SPDX-License-Identifier: GPL-2.0-or-later
// The evolution scene: who evolves, what is said and played at each beat, cancelling, type changes, nicknames
// kept and the moves the new form learns. The app plays the beats with the evolve shimmer, the jin_evolve
// jingle, the new call and DualSense haptics; this file has no audio or UI code so it can be tested.
import Foundation

public struct EvoBeat: Equatable {
    public let text: String
    public let sound: String?
    public let haptic: String?
    public let wait: Double        // seconds before the next beat
}

public final class EvolutionScene {
    public let creature: Creature
    public let from: String
    public let to: String
    public let byItem: String?
    public private(set) var finished = false
    public private(set) var cancelled = false
    public private(set) var learned: [String] = []
    public private(set) var pendingLearn: [String] = []

    public let intensity: String
    public init(creature: Creature, to: String, byItem: String? = nil,
                intensity: String = "graphic") {
        self.creature = creature
        self.from = creature.species
        self.to = to
        self.byItem = byItem
        self.intensity = intensity
    }

    func beat(_ kind: String, _ text: String, sound: String?, haptic: String?,
              wait: Double) -> EvoBeat {
        let shown = intensity == "extreme" && !text.isEmpty
            ? text + " " + ExtremeNarration.evolutionDetail(kind: kind, name: creature.name)
            : text
        return EvoBeat(text: shown, sound: sound, haptic: haptic, wait: wait)
    }

    /// Who should start evolving after a battle or a level up outside battle (rare candy style items, care, travel).
    public static func candidates(_ party: [Creature], leveled: [Creature], map: String, night: Bool) -> [(Creature, String)] {
        var out = [(Creature, String)]()
        for c in leveled where party.contains(where: { $0 === c }) && !c.fainted {
            if let lvl = c.declinedEvoLevel, lvl >= c.level { continue }
            if let to = c.evolutionReady(map: map, night: night) { out.append((c, to)) }
        }
        return out
    }

    /// The opening beats, played before the player can cancel.
    public var opening: [EvoBeat] {
        [beat("opening", "What? \(creature.name) is evolving!", sound: "call_" + from, haptic: nil, wait: 1.2),
         beat("cancelPrompt", "Press Cancel (Escape, Circle or two-finger tap) now to stop the evolution. Otherwise wait.", sound: "evolve_shimmer", haptic: "evolve", wait: 3.0)]
    }

    /// Player chose to stop it.
    public func cancel() -> [EvoBeat] {
        guard !finished else { return [] }
        cancelled = true; finished = true
        creature.declinedEvoLevel = creature.level
        let how = byItem == nil ? " It will try again at its next level up." : " The \(Items.get(byItem!).name) was not used up."
        return [beat("cancelled", "Huh? \(creature.name) stopped evolving." + how, sound: "call_" + from, haptic: "bump", wait: 0.8)]
    }

    /// Let it happen: changes the creature and returns the closing beats.
    public func complete() -> [EvoBeat] {
        guard !finished else { return [] }
        finished = true
        let oldName = creature.name
        let oldTypes = creature.types
        let hadNick = creature.nickname?.isEmpty == false
        creature.evolve(into: to)
        creature.declinedEvoLevel = nil
        creature.bond = min(100, creature.bond + 5)
        creature.happy = min(100, creature.happy + 10)
        var beats = [EvoBeat]()
        let newName = Dex.get(to).name
        beats.append(beat("complete", "Congratulations! \(oldName) evolved into \(newName)!" + (hadNick ? " \(creature.they.capitalized) is still called \(oldName)." : ""),
                          sound: "jin_evolve", haptic: "level_up", wait: 2.5))
        beats.append(intensity == "extreme"
            ? beat("newCall", "\(creature.name) calls out in its new voice.", sound: "call_" + to, haptic: nil, wait: 1.2)
            : EvoBeat(text: "", sound: "call_" + to, haptic: nil, wait: 1.2))
        if creature.types != oldTypes {
            beats.append(beat("typeChange", "\(creature.name) is now \(creature.displayTypes()) type!", sound: "type_change", haptic: nil, wait: 1.0))
        }
        for m in creature.movesLearnedAt(creature.level) where !creature.moves.contains(where: { $0.id == m }) {
            if creature.moves.count < 4 {
                creature.moves.append(MoveSlot(m)); learned.append(m)
                beats.append(beat("learned", "\(creature.name) learned \(Moves.get(m).name)!", sound: "learn", haptic: nil, wait: 1.0))
            } else { pendingLearn.append(m) }
        }
        return beats
    }
}
