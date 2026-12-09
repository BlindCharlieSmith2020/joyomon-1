// SPDX-License-Identifier: GPL-2.0-or-later
// Moves: every name and number here is our own design for ManaMon 3.
import Foundation

public enum MoveCat: String, Codable { case physical, special, status }
public enum Stat: String, Codable, CaseIterable {
    case atk, def, spa, spd, spe
    public var name: String {
        switch self { case .atk: return "attack"; case .def: return "defence"; case .spa: return "song power"; case .spd: return "spirit"; case .spe: return "speed" }
    }
}
public enum Status: String, Codable {
    case scorched, poisoned, stunned, asleep
    public var adjective: String { rawValue }
}

public enum MoveEffect: Equatable {
    case none
    case status(Status)
    case confuse
    case selfStat(Stat, Int)
    case foeStat(Stat, Int)
    case heal
    case drain
    case recoil
    case rest
    case flinch
    case highCrit
    /// The user's type becomes this type (nil copies the foe's first type).
    case selfType(PType?)
    /// The foe's type becomes this type.
    case foeType(PType)
}

public struct Move {
    public let id: String
    public let name: String
    public let type: PType
    public let cat: MoveCat
    public let power: Int
    public let acc: Int          // 0 never misses
    public let pp: Int
    public let effect: MoveEffect
    public let chance: Int       // % for secondary effects on damaging moves
    public let priority: Int
    public let desc: String
}

private func M(_ id: String, _ name: String, _ t: PType, _ c: MoveCat, _ pow: Int, _ acc: Int, _ pp: Int, _ e: MoveEffect, _ ch: Int, pri: Int = 0, _ desc: String) -> Move {
    Move(id: id, name: name, type: t, cat: c, power: pow, acc: acc, pp: pp, effect: e, chance: ch, priority: pri, desc: desc)
}
private func M(_ id: String, _ name: String, _ t: PType, _ c: MoveCat, _ pow: Int, _ acc: Int, _ pp: Int, _ e: MoveEffect, _ desc: String) -> Move {
    M(id, name, t, c, pow, acc, pp, e, 100, desc)
}
private func M(_ id: String, _ name: String, _ t: PType, _ c: MoveCat, _ pow: Int, _ acc: Int, _ pp: Int, pri: Int = 0, _ desc: String) -> Move {
    M(id, name, t, c, pow, acc, pp, .none, 100, pri: pri, desc)
}

public enum Moves {
    public static let all: [Move] = [
        // Plain
        M("bump", "Bump", .plain, .physical, 40, 100, 35, "A friendly but firm shove."),
        M("quick_dash", "Quick Dash", .plain, .physical, 40, 100, 30, pri: 1, "A burst of speed that almost always goes first."),
        M("heavy_stomp", "Heavy Stomp", .plain, .physical, 80, 95, 15, .flinch, 20, "Stamps down hard. May make the foe flinch."),
        M("stare_down", "Stare Down", .plain, .status, 0, 100, 30, .foeStat(.atk, -1), "A long, steady look that lowers the foe's attack."),
        M("puff_up", "Puff Up", .plain, .status, 0, 0, 30, .selfStat(.def, 1), "Fluffs up its feathers or scales to raise defence."),
        M("rest_up", "Rest Up", .plain, .status, 0, 0, 10, .rest, "Falls asleep to restore all health and clear problems."),
        M("mimic_call", "Mimic Call", .plain, .status, 0, 0, 15, .selfType(nil), "Copies the foe so well that it takes on the foe's type."),
        M("big_heart", "Big Heart", .plain, .special, 70, 100, 15, "Pours its friendship into a warm blast."),
        // Encouraging (1.2.0)
        M("kind_words", "Kind Words", .encouraging, .special, 40, 100, 30, "Gentle, kind words that land surprisingly hard."),
        M("high_five", "High Five", .encouraging, .physical, 60, 100, 25, "An enthusiastic high five with a wing."),
        M("cheer_on", "Cheer On", .encouraging, .status, 0, 0, 20, .selfStat(.atk, 1), "Cheers itself on to raise its attack."),
        M("pep_talk", "Pep Talk", .encouraging, .status, 0, 0, 10, .heal, "A quick pep talk that restores half its health."),
        M("never_give_up", "Never Give Up", .encouraging, .status, 0, 0, 10, .selfStat(.spe, 2), "Refuses to give up, sharply raising its speed."),
        M("you_got_this", "You Got This", .encouraging, .special, 90, 100, 10, .selfStat(.spa, 1), 30, "A rousing speech. May raise its song power."),
        M("standing_ovation", "Standing Ovation", .encouraging, .special, 110, 90, 5, "A roaring ovation that lifts everyone, then hits hard."),
        // Bush
        M("leaf_flick", "Leaf Flick", .bush, .special, 40, 100, 30, "Flicks sharp leaves."),
        M("vine_lash", "Vine Lash", .bush, .physical, 55, 100, 25, "Lashes out with a supple vine."),
        M("flax_whip", "Flax Whip", .bush, .physical, 75, 95, 15, "Cracks a long, strong flax blade."),
        M("kauri_crush", "Kauri Crush", .bush, .physical, 95, 90, 10, "Brings the weight of a great forest down."),
        M("fern_shade", "Fern Shade", .bush, .status, 0, 0, 10, .heal, "Rests under a fern frond to restore half its health."),
        M("pollen_puff", "Pollen Haze", .bush, .status, 0, 75, 15, .status(.asleep), "A drowsy cloud of pollen that sends the foe to sleep."),
        M("moss_drain", "Moss Drain", .bush, .special, 60, 100, 15, .drain, "Soaks up the foe's strength to heal itself."),
        M("blend_in", "Blend In", .bush, .status, 0, 0, 15, .selfType(.bush), "Hides in the undergrowth and becomes Bush type."),
        // Water
        M("splash_jet", "Splash Jet", .water, .special, 40, 100, 30, "A quick jet of water."),
        M("ripple", "Ripple Ring", .water, .special, 55, 100, 25, .flinch, 20, "Rings of water that may make the foe flinch."),
        M("river_rush", "River Rush", .water, .physical, 80, 100, 15, "Charges like a river in flood."),
        M("tide_surge", "Tide Surge", .water, .special, 90, 100, 10, "A huge rolling wave."),
        M("drench", "Drench", .water, .status, 0, 100, 15, .foeType(.water), "Soaks the foe so thoroughly it becomes Water type."),
        M("mist_veil", "Mist Veil", .water, .status, 0, 0, 20, .selfStat(.spd, 2), "Wraps itself in cool mist to sharply raise spirit."),
        // Volcanic
        M("cinder", "Cinder Flick", .volcanic, .special, 40, 100, 25, .status(.scorched), 10, "Hot cinders that may scorch."),
        M("lava_lunge", "Lava Lunge", .volcanic, .physical, 75, 100, 15, .status(.scorched), 10, "A red-hot lunge that may scorch."),
        M("magma_fist", "Magma Strike", .volcanic, .physical, 90, 95, 10, "A blow as hot as fresh lava."),
        M("eruption_blast", "Cone Blast", .volcanic, .special, 110, 85, 5, "Blasts like a waking volcanic cone."),
        M("ash_cloud", "Ash Cloud", .volcanic, .status, 0, 90, 20, .foeStat(.spa, -1), "Thick ash that lowers the foe's song power."),
        // Stone
        M("pebble_toss", "Pebble Toss", .stone, .physical, 40, 100, 30, "Throws a handful of river stones."),
        M("grit_spray", "Grit Spray", .stone, .special, 60, 100, 20, "A stinging spray of grit."),
        M("scree_fall", "Scree Fall", .stone, .physical, 75, 90, 15, .flinch, 20, "Loose scree tumbles onto the foe."),
        M("boulder_drop", "Boulder Drop", .stone, .physical, 100, 85, 5, "Drops a huge boulder."),
        M("greywacke_guard", "Greywacke Guard", .stone, .status, 0, 0, 15, .selfStat(.def, 2), "Braces like bedrock to sharply raise defence."),
        // Earth
        M("dust_kick", "Dust Kick", .earth, .physical, 40, 100, 30, "Kicks up dirt."),
        M("mud_fling", "Mud Fling", .earth, .special, 50, 100, 20, .foeStat(.spe, -1), 30, "Sticky mud that may slow the foe."),
        M("burrow_strike", "Burrow Strike", .earth, .physical, 70, 100, 15, "Pops up from the soil to strike."),
        M("fault_shake", "Fault Shake", .earth, .physical, 100, 90, 10, "Shakes the ground like a fault line slipping."),
        M("moa_stampede", "Moa Stampede", .earth, .physical, 110, 90, 5, .flinch, 30, "The ground thunders under giant feet."),
        // Sky
        M("wing_flick", "Wing Flick", .sky, .physical, 40, 100, 35, "A quick flick of the wing."),
        M("gale_feather", "Gale Feather", .sky, .special, 65, 100, 20, "Sends feathers flying on a strong wind."),
        M("dive_swoop", "Dive Swoop", .sky, .physical, 80, 95, 15, "Swoops down from high above."),
        M("talon_strike", "Talon Strike", .sky, .physical, 70, 100, 15, .highCrit, "Sharp talons that often land a critical hit."),
        M("updraft", "Updraft", .sky, .status, 0, 0, 20, .selfStat(.spe, 2), "Rides a rising wind to sharply raise speed."),
        M("giant_talon", "Giant Talon", .sky, .physical, 120, 90, 5, .highCrit, "The grip of the largest eagle that ever flew."),
        // Song
        M("bell_note", "Bell Note", .song, .special, 40, 100, 30, "One clear, ringing note."),
        M("click_call", "Click Call", .song, .special, 50, 100, 25, .confuse, 20, "A burst of clicks and wheezes that may confuse."),
        M("two_voice", "Two-Voice Song", .song, .special, 75, 100, 15, "Sings two notes at the same time."),
        M("boom_call", "Booming Call", .song, .special, 80, 100, 10, .foeStat(.def, -1), 20, "A deep boom felt more than heard. May lower defence."),
        M("dawn_chorus", "Dawn Chorus", .song, .special, 95, 100, 10, "The whole forest joins in at sunrise."),
        M("lullaby", "Lullaby Trill", .song, .status, 0, 70, 15, .status(.asleep), "A soft trill that sends the foe to sleep."),
        // Night
        M("shadow_nip", "Shadow Nip", .night, .physical, 40, 100, 30, "A nip from out of the dark."),
        M("silent_glide", "Silent Glide", .night, .physical, 60, 100, 20, pri: 1, "Glides in without a sound. Usually goes first."),
        M("dark_hoot", "Dark Hoot", .night, .special, 70, 100, 15, .flinch, 20, "An eerie double hoot that may make the foe flinch."),
        M("night_hunt", "Night Hunt", .night, .physical, 80, 100, 15, .highCrit, "Hunts by sound in the dark. Often a critical hit."),
        M("moonless_gaze", "Moonless Gaze", .night, .status, 0, 85, 15, .confuse, "Wide eyes in the dark that confuse the foe."),
        // Frost
        M("frost_nip", "Frost Nip", .frost, .special, 40, 100, 30, "A bite of cold air."),
        M("hail_peck", "Hail Peck", .frost, .physical, 70, 100, 15, "Pecks like hailstones."),
        M("snow_burrow", "Snow Burrow", .frost, .status, 0, 0, 20, .selfStat(.def, 1), "Digs into snow to raise defence."),
        M("glacier_breath", "Glacier Breath", .frost, .special, 90, 100, 10, "Breath as cold as a glacier."),
        M("whiteout", "Whiteout", .frost, .special, 110, 75, 5, "A blinding alpine storm."),
        // Critter
        M("leg_scratch", "Leg Scratch", .critter, .physical, 40, 100, 30, "Scratches with spiny legs."),
        M("stridulate", "Stridulate", .critter, .special, 60, 100, 20, .foeStat(.spa, -1), 50, "Rubs its legs together in a harsh rasp. May lower song power."),
        M("venom_bite", "Venom Bite", .critter, .physical, 60, 100, 20, .status(.poisoned), 30, "A small bite that may poison."),
        M("jaw_snap", "Jaw Snap", .critter, .physical, 65, 100, 20, .flinch, 10, "Big jaws snap shut."),
        M("swarm_rush", "Swarm Rush", .critter, .physical, 85, 95, 10, "A rush like a cloud of insects."),
        // Storm
        M("static_flick", "Static Flick", .storm, .special, 40, 100, 30, .status(.stunned), 10, "A crackle of static that may stun."),
        M("gust_burst", "Gust Burst", .storm, .special, 70, 100, 15, "A sudden gust of wind."),
        M("lightning_dive", "Lightning Dive", .storm, .physical, 90, 95, 10, .status(.stunned), 20, "Dives like a lightning bolt. May stun."),
        M("southerly", "Southerly Buster", .storm, .special, 100, 85, 5, "A freezing southerly change that knocks everything sideways."),
        M("charge_up", "Charge Up", .storm, .status, 0, 0, 20, .selfStat(.spa, 2), "Builds up storm energy to sharply raise song power."),
        // Ancient
        M("old_bite", "Old Bite", .ancient, .physical, 60, 100, 20, "A slow, strong bite with very old teeth."),
        M("parietal_glare", "Third-Eye Glare", .ancient, .status, 0, 90, 15, .status(.stunned), "A glare from its third eye that leaves the foe stunned."),
        M("wait_it_out", "Wait It Out", .ancient, .status, 0, 0, 10, .heal, "Waits patiently in the sun, restoring half its health."),
        M("fossil_crush", "Fossil Crush", .ancient, .physical, 90, 95, 10, "Strikes with the weight of ages."),
        M("deep_time", "Deep Time", .ancient, .special, 100, 90, 5, "Calls on two hundred million years of survival."),
        // Steam
        M("mud_bubble", "Mud Pool Bubble", .steam, .special, 50, 100, 20, .foeStat(.spe, -1), 30, "A hot mud bubble pops on the foe. May slow it."),
        M("scald_spray", "Scald Spray", .steam, .special, 60, 100, 20, .status(.scorched), 30, "Scalding spray that may scorch."),
        M("sulphur_cloud", "Sulphur Cloud", .steam, .status, 0, 85, 15, .status(.poisoned), "A smelly cloud that poisons the foe."),
        M("steam_veil", "Steam Veil", .steam, .status, 0, 0, 20, .selfStat(.spd, 2), "Hides in steam to sharply raise spirit."),
        M("geyser_burst", "Geyser Burst", .steam, .special, 90, 100, 10, "Erupts like a geyser."),
    ]

    public static let byId: [String: Move] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    public static func get(_ id: String) -> Move { byId[id] ?? byId["bump"]! }

    public static func describe(_ m: Move) -> String {
        var s = "\(m.name). \(m.type.name) type, \(m.cat.rawValue)."
        if m.power > 0 { s += " Power \(m.power)." }
        s += m.acc == 0 ? " Never misses." : " Accuracy \(m.acc)."
        s += " \(m.pp) uses. \(m.desc)"
        return s
    }
}
