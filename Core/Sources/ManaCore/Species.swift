// SPDX-License-Identifier: GPL-2.0-or-later
// The Joyomon of Aotearoa: New Zealand native creatures. Stats, moves, evolutions, diets and notes are our own.
import Foundation

public enum FoodKind: String, Codable, CaseIterable {
    case nectar, insects, fruit, seeds, leaves, fish, worms, meat, krill
}

public enum GenderRule: Equatable {
    /// Chance of being female, 0...1.
    case ratio(Double)
    /// No gender (for example a hermaphrodite snail, or a legendary).
    case none(String)
    /// Like real tuatara: warmer nests hatch more males.
    case temperature
}

public enum Evo: Equatable {
    case level(Int, String)
    case bond(Int, String)           // evolves on a level up when bond is at least this
    case item(String, String)
    case night(Int, String)          // a level up at night (8 pm to 6 am)
    case day(Int, String)            // a level up in daytime
    case location(Int, String, String)   // a level up in a kind of place: tongariro, sea or alpine
}

public enum EvoPlaces {
    public static let places: [String: Set<String>] = [
        "tongariro": ["tongariro", "r3", "r4", "tongariro_clinic", "tongariro_gym", "tongariro_dairy", "tongariro_cafe"],
        "sea": ["kaikoura", "r4", "r5", "wellington", "auckland", "rakiura", "r7"],
        "alpine": ["tongariro", "r5", "r6", "fiordland"],
    ]
    public static let words: [String: String] = ["tongariro": "near Tongariro", "sea": "beside the sea", "alpine": "high in the mountains"]
}

public struct Form {
    public let name: String
    public let types: [PType]
    /// 1.3.0: the region a regional form lives in (RegionalData), nil for other forms.
    public var region: String? = nil
}

public struct Species {
    public let num: Int
    public let key: String
    public let name: String
    public let english: String
    public let forms: [Form]
    public let base: [Int]           // hp, atk, def, spa, spd, spe
    public let gender: GenderRule
    public let catchRate: Int
    public let xp: Int
    public let learn: [(Int, String)]
    public let evo: [Evo]
    public let diet: Set<FoodKind>
    public let note: String
    public let legendary: Bool
    public var types: [PType] { forms[0].types }
    public var callKey: String { "call_\(key)" }
}

private func L(_ s: String) -> [(Int, String)] {
    s.split(separator: ",").map { p in
        let parts = p.trimmingCharacters(in: .whitespaces).split(separator: " ")
        return (Int(parts[0])!, String(parts[1]))
    }
}

private func S(_ num: Int, _ key: String, _ name: String, _ english: String, _ types: [PType], _ base: [Int],
               _ g: GenderRule, _ cr: Int, _ xp: Int, _ learn: String, _ evo: [Evo] = [], _ diet: [FoodKind], _ note: String,
               forms: [Form] = [], legendary: Bool = false) -> Species {
    Species(num: num, key: key, name: name, english: english, forms: [Form(name: "", types: types)] + forms, base: base, gender: g,
            catchRate: cr, xp: xp, learn: L(learn), evo: evo, diet: Set(diet), note: note, legendary: legendary)
}

public enum Dex {
    /// Every species, with its 1.3.0 regional forms added after its other forms (so saved form numbers never change).
    public static let all: [Species] = Regional.extend(base)
    static let base: [Species] = [
        S(1, "kiwipi", "Kiwi Pī", "kiwi chick", [.earth], [45, 52, 48, 40, 45, 50], .ratio(0.5), 45, 62,
          "1 bump,1 stare_down,4 dust_kick,8 puff_up,11 mud_fling,15 shadow_nip,19 burrow_strike,24 night_hunt,29 rest_up",
          [.level(16, "kiwi")], [.worms, .insects], "A fluffy kiwi chick that leaves the nest after a few days and sniffs out worms with the nostrils at the tip of its beak."),
        S(2, "kiwi", "Kiwi", "brown kiwi", [.earth, .night], [65, 72, 66, 50, 60, 64], .ratio(0.5), 45, 142,
          "1 bump,1 dust_kick,1 mud_fling,15 shadow_nip,19 burrow_strike,24 night_hunt,29 rest_up,33 fault_shake",
          [.level(34, "roroa")], [.worms, .insects], "Hunts at night by smell and touch. Its shrill whistle carries a long way through the bush."),
        S(3, "roroa", "Roroa", "great spotted kiwi", [.earth, .night], [90, 100, 85, 65, 80, 80], .ratio(0.5), 45, 236,
          "1 bump,1 burrow_strike,1 night_hunt,34 fault_shake,40 moonless_gaze,46 big_heart",
          [], [.worms, .insects], "The largest kiwi of the high country. Tough enough to shrug off snow and storms."),
        S(4, "tuataraegg", "Tuatara Hatchling", "young tuatara", [.earth], [48, 50, 55, 42, 50, 40], .temperature, 45, 62,
          "1 bump,1 stare_down,4 dust_kick,8 puff_up,12 old_bite,16 burrow_strike,20 parietal_glare,25 wait_it_out",
          [.level(16, "tuatara")], [.insects, .worms], "Hatches after more than a year in the ground. Like real tuatara, a warm nest makes more males and a cool one more females."),
        S(5, "tuatara", "Tuatara", "tuatara", [.earth, .ancient], [68, 70, 78, 52, 66, 46], .temperature, 45, 142,
          "1 bump,1 old_bite,1 dust_kick,16 burrow_strike,20 parietal_glare,25 wait_it_out,30 fossil_crush,35 deep_time",
          [.level(36, "eldertuatara")], [.insects, .worms], "The last of an ancient line older than the dinosaurs. Gains the Ancient type as it grows."),
        S(6, "eldertuatara", "Elder Tuatara", "very old tuatara", [.ancient, .stone], [95, 92, 110, 70, 90, 52], .temperature, 45, 236,
          "1 old_bite,1 fossil_crush,1 greywacke_guard,36 scree_fall,40 deep_time,46 boulder_drop",
          [], [.insects, .worms], "Can live for well over a hundred years. Its skin has turned as hard and grey as river stone."),
        S(7, "hoihochick", "Hoiho Chick", "yellow-eyed penguin chick", [.water], [50, 48, 50, 50, 52, 44], .ratio(0.5), 45, 62,
          "1 bump,1 puff_up,4 splash_jet,8 stare_down,12 ripple,16 wing_flick,20 river_rush,25 mist_veil",
          [.level(16, "hoiho")], [.fish, .krill], "A downy brown chick that waits in the coastal bush for its parents to come home from fishing."),
        S(8, "hoiho", "Hoiho", "yellow-eyed penguin", [.water], [70, 68, 68, 70, 70, 60], .ratio(0.5), 45, 142,
          "1 bump,1 splash_jet,1 ripple,16 wing_flick,20 river_rush,25 mist_veil,30 tide_surge,33 drench",
          [.level(34, "tawaki")], [.fish, .krill], "One of the rarest penguins in the world. Its shrill, trilling call greets its mate at dusk."),
        S(9, "tawaki", "Tawaki", "Fiordland crested penguin", [.water, .frost], [90, 88, 85, 95, 85, 75], .ratio(0.5), 45, 236,
          "1 splash_jet,1 river_rush,1 frost_nip,34 hail_peck,38 tide_surge,42 glacier_breath,48 whiteout",
          [], [.fish, .krill], "Grows yellow crests and gains the Frost type, braving cold southern seas and rainforest streams."),
        S(10, "piwakawaka", "Pīwakawaka", "fantail", [.sky], [45, 50, 40, 45, 45, 80], .ratio(0.5), 190, 58,
          "1 wing_flick,1 quick_dash,5 leg_scratch,9 updraft,14 gale_feather,19 talon_strike,25 dive_swoop",
          [], [.insects], "Follows walkers through the bush to snap up the insects they disturb. Its cheeky chatter is hard to miss.",
          forms: [Form(name: "black", types: [.sky, .night])]),
        S(11, "tuifledge", "Tūī Fledgling", "young tūī", [.song], [45, 40, 42, 58, 50, 55], .ratio(0.5), 190, 60,
          "1 bell_note,1 puff_up,5 wing_flick,9 click_call,14 gale_feather,18 two_voice,24 lullaby",
          [.bond(70, "tui")], [.nectar, .fruit, .insects], "Practises its song all day. It grows up when it trusts its friend."),
        S(12, "tui", "Tūī", "tūī", [.song, .sky], [70, 60, 62, 90, 75, 85], .ratio(0.5), 60, 175,
          "1 bell_note,1 click_call,1 two_voice,24 lullaby,28 dive_swoop,34 dawn_chorus,40 mimic_call",
          [], [.nectar, .fruit, .insects], "Sings with two voice boxes at once: bell notes, clicks, creaks and wheezes. It can mimic other sounds."),
        S(13, "korimako", "Korimako", "bellbird", [.song], [55, 45, 50, 70, 60, 70], .ratio(0.5), 160, 90,
          "1 bell_note,1 wing_flick,7 click_call,13 lullaby,19 two_voice,26 dawn_chorus",
          [], [.nectar, .insects, .fruit], "Its pure, liquid notes ring like bells. Early visitors said its dawn chorus was deafening."),
        S(14, "hihi", "Hihi", "stitchbird", [.song, .bush], [55, 55, 50, 68, 62, 72], .ratio(0.5), 120, 110,
          "1 bell_note,1 leaf_flick,8 click_call,14 vine_lash,20 two_voice,27 moss_drain",
          [], [.nectar, .fruit, .insects], "Named in English for its call, which sounds like someone saying stitch."),
        S(15, "kokako", "Kōkako", "kōkako", [.song, .bush], [75, 60, 65, 85, 80, 50], .ratio(0.5), 60, 165,
          "1 bell_note,1 leaf_flick,10 lullaby,16 two_voice,22 fern_shade,28 dawn_chorus,34 kauri_crush",
          [], [.leaves, .fruit, .insects], "Bounds through the trees more than it flies. Its slow, organ-like song is one of the loveliest in the forest."),
        S(16, "keajuv", "Kea Juvenile", "young kea", [.sky], [55, 62, 48, 45, 45, 60], .ratio(0.5), 120, 70,
          "1 wing_flick,1 bump,6 pebble_toss,11 talon_strike,16 stare_down,22 dive_swoop",
          [.level(30, "kea")], [.fruit, .seeds, .insects], "Curious and very clever. It will take apart anything it can get its beak on."),
        S(17, "kea", "Kea", "kea", [.sky, .frost], [80, 95, 70, 60, 68, 85], .ratio(0.5), 60, 180,
          "1 wing_flick,1 talon_strike,1 frost_nip,30 hail_peck,34 dive_swoop,38 glacier_breath,44 scree_fall",
          [], [.fruit, .seeds, .insects], "The only alpine parrot in the world. Flashes orange under its wings as it calls its own name over the mountains."),
        S(18, "kaka", "Kākā", "kākā", [.bush, .sky], [72, 75, 65, 70, 65, 70], .ratio(0.5), 90, 150,
          "1 leaf_flick,1 wing_flick,9 vine_lash,15 click_call,21 dive_swoop,27 flax_whip,33 kauri_crush",
          [], [.nectar, .fruit, .insects], "A noisy forest parrot that rasps and whistles from the canopy."),
        S(19, "kakapo", "Kākāpō", "kākāpō", [.bush, .night], [100, 70, 75, 85, 85, 30], .ratio(0.5), 25, 200,
          "1 leaf_flick,1 puff_up,10 shadow_nip,16 boom_call,22 fern_shade,28 moonless_gaze,34 kauri_crush,40 dawn_chorus",
          [], [.leaves, .fruit, .seeds], "A heavy, flightless night parrot that smells sweet and booms from its bowl on summer nights. Every one is precious."),
        S(20, "kereru", "Kererū", "New Zealand pigeon", [.sky, .bush], [75, 70, 70, 55, 65, 60], .ratio(0.5), 150, 120,
          "1 wing_flick,1 puff_up,8 leaf_flick,14 gale_feather,20 vine_lash,26 dive_swoop,32 fern_shade",
          [], [.fruit, .leaves], "Its wings make a loud whoosh-whoosh as it flies. It spreads the seeds of big forest trees."),
        S(21, "pukeko", "Pūkeko", "swamphen", [.water, .plain], [60, 62, 55, 45, 55, 58], .ratio(0.5), 200, 70,
          "1 bump,1 splash_jet,6 stare_down,11 quick_dash,16 ripple,22 heavy_stomp",
          [.level(28, "takahe")], [.leaves, .seeds, .insects], "Flicks its white tail and screeches from the swamp edge. Lives in noisy family groups.",
          forms: [Form(name: "thermal", types: [.steam, .plain])]),
        S(22, "takahe", "Takahē", "takahē", [.bush, .plain], [95, 85, 85, 55, 75, 50], .ratio(0.5), 45, 190,
          "1 bump,1 leaf_flick,1 heavy_stomp,28 flax_whip,32 fern_shade,38 kauri_crush,44 big_heart",
          [], [.leaves, .seeds], "Once thought to be gone for ever, then found again in the mountains. Strips tussock with its big red beak."),
        S(23, "weka", "Weka", "weka", [.plain, .earth], [60, 65, 55, 45, 50, 62], .ratio(0.5), 200, 75,
          "1 bump,1 dust_kick,6 quick_dash,11 mud_fling,16 stare_down,22 burrow_strike,28 heavy_stomp",
          [], [.insects, .worms, .fruit, .seeds], "A bold, curious bird that will sneak into a tent and run off with something shiny.",
          forms: [Form(name: "scoria", types: [.volcanic, .earth])]),
        S(24, "ruru", "Ruru", "morepork", [.night, .sky], [60, 62, 55, 68, 62, 70], .ratio(0.5), 120, 110,
          "1 shadow_nip,1 wing_flick,8 silent_glide,14 dark_hoot,20 moonless_gaze,26 night_hunt,32 talon_strike",
          [], [.insects, .meat], "Its two-note hoot drifts through the night. It flies without a sound."),
        S(25, "pekapeka", "Pekapeka", "long-tailed bat", [.night, .song], [50, 50, 45, 72, 58, 85], .ratio(0.5), 120, 105,
          "1 shadow_nip,1 bell_note,8 click_call,14 silent_glide,20 dark_hoot,26 two_voice,32 night_hunt",
          [], [.insects], "One of New Zealand's only native land mammals. It finds insects in the dark by listening to echoes."),
        S(26, "weta", "Wētā", "tree wētā", [.critter], [50, 60, 60, 35, 45, 40], .ratio(0.5), 220, 60,
          "1 leg_scratch,1 puff_up,6 stridulate,11 jaw_snap,17 venom_bite,22 swarm_rush",
          [.level(26, "wetapunga")], [.leaves, .insects], "Raises its spiky back legs and hisses with a rasp when it feels threatened."),
        S(27, "wetapunga", "Wētāpunga", "giant wētā", [.critter, .stone], [85, 92, 100, 45, 65, 35], .ratio(0.5), 60, 170,
          "1 leg_scratch,1 jaw_snap,1 pebble_toss,26 scree_fall,30 swarm_rush,36 greywacke_guard,42 boulder_drop",
          [], [.leaves], "One of the heaviest insects in the world, as big as a hand. Gains the Stone type as its armour hardens."),
        S(28, "huhugrub", "Huhu Grub", "huhu beetle grub", [.critter, .bush], [45, 45, 50, 30, 40, 20], .ratio(0.5), 255, 45,
          "1 leg_scratch,1 puff_up,6 vine_lash,11 jaw_snap,16 moss_drain",
          [.level(20, "huhu")], [.leaves], "Spends years chewing tunnels through rotting logs."),
        S(29, "huhu", "Huhu Beetle", "huhu beetle", [.critter, .sky], [65, 80, 70, 45, 55, 70], .ratio(0.5), 120, 140,
          "1 leg_scratch,1 jaw_snap,1 wing_flick,20 swarm_rush,26 dive_swoop,32 stridulate",
          [], [.leaves], "Clumsy but strong. It buzzes towards lights on summer nights and swaps Bush for Sky as it learns to fly."),
        S(30, "katipo", "Katipō", "katipō spider", [.critter, .night], [50, 70, 50, 55, 55, 70], .ratio(0.7), 90, 110,
          "1 leg_scratch,1 shadow_nip,9 venom_bite,15 stare_down,21 night_hunt,27 swarm_rush",
          [], [.insects], "A shy little spider of the sand dunes, getting rarer. Best left alone."),
        S(31, "pupurangi", "Pūpūrangi", "kauri snail", [.critter, .stone], [70, 50, 95, 50, 80, 15], .none("Like real kauri snails, every one is both male and female."), 120, 120,
          "1 puff_up,1 pebble_toss,10 leg_scratch,16 greywacke_guard,22 grit_spray,28 rest_up,34 scree_fall",
          [], [.worms], "A giant meat-eating snail that slurps up earthworms like spaghetti."),
        S(32, "mokokakariki", "Moko Kākāriki", "green gecko", [.bush], [55, 55, 55, 60, 60, 65], .ratio(0.5), 150, 85,
          "1 leaf_flick,1 stare_down,7 vine_lash,13 blend_in,19 moss_drain,25 bell_note,31 flax_whip",
          [], [.insects, .nectar, .fruit], "A bright green gecko that gives birth to live young. It chirps and barks when it is upset."),
        S(33, "tuna", "Tuna", "longfin eel", [.water, .earth], [80, 78, 65, 60, 60, 55], .ratio(0.5), 120, 150,
          "1 splash_jet,1 bump,9 mud_fling,15 river_rush,21 burrow_strike,27 tide_surge,33 fault_shake",
          [], [.fish, .worms], "Can live for a century and swims thousands of kilometres out to sea to breed, just once."),
        S(34, "koura", "Kōura", "freshwater crayfish", [.water, .stone], [55, 70, 80, 40, 50, 45], .ratio(0.5), 190, 80,
          "1 splash_jet,1 pebble_toss,7 puff_up,12 ripple,17 grit_spray,23 river_rush,29 scree_fall",
          [.item("geyser_pebble", "koura")], [.insects, .leaves], "Scuttles backwards under stream stones with a flick of its tail. A Geyser Pebble turns it into its thermal form.",
          forms: [Form(name: "thermal", types: [.water, .steam])]),
        S(35, "whio", "Whio", "blue duck", [.water, .storm], [60, 65, 58, 62, 60, 72], .ratio(0.5), 90, 120,
          "1 splash_jet,1 wing_flick,8 static_flick,14 ripple,20 gust_burst,26 river_rush,32 lightning_dive",
          [], [.insects], "Rides white-water rapids that no other duck would dare. Its name comes from the male's whistle."),
        S(36, "korora", "Kororā", "little penguin", [.water, .night], [55, 55, 55, 60, 60, 60], .ratio(0.5), 160, 90,
          "1 splash_jet,1 shadow_nip,7 puff_up,12 ripple,18 silent_glide,24 tide_surge",
          [], [.fish, .krill], "The world's smallest penguin. It waddles ashore after dark and brays loudly from its burrow."),
        S(37, "kekeno", "Kekeno", "New Zealand fur seal", [.water, .frost], [85, 80, 70, 70, 70, 60], .ratio(0.5), 90, 160,
          "1 splash_jet,1 bump,10 frost_nip,16 river_rush,22 hail_peck,28 tide_surge,34 glacier_breath",
          [], [.fish], "Barks and grumbles on rocky shores. Please give it plenty of space."),
        S(38, "tupoupou", "Tūpoupou", "Hector's dolphin", [.water, .song], [70, 60, 60, 85, 75, 90], .ratio(0.5), 60, 175,
          "1 splash_jet,1 bell_note,10 click_call,16 ripple,22 two_voice,28 tide_surge,34 dawn_chorus",
          [], [.fish], "One of the smallest dolphins, found only in New Zealand. It hunts with high clicks, too quick to count."),
        S(39, "toroa", "Toroa", "albatross", [.sky, .storm], [80, 75, 70, 80, 80, 75], .ratio(0.5), 45, 185,
          "1 wing_flick,1 gust_burst,10 updraft,16 gale_feather,22 lightning_dive,28 dive_swoop,34 southerly",
          [], [.fish, .krill], "Glides around the world on wings over three metres wide, hardly flapping at all."),
        S(40, "titi", "Tītī", "sooty shearwater", [.sky, .water], [60, 60, 55, 60, 55, 78], .ratio(0.5), 160, 95,
          "1 wing_flick,1 splash_jet,8 quick_dash,14 gale_feather,20 river_rush,26 dive_swoop",
          [], [.fish, .krill], "Crosses the Pacific every year and comes back to the same burrow."),
        S(41, "karearea", "Kārearea", "New Zealand falcon", [.sky, .volcanic], [65, 90, 55, 60, 55, 100], .ratio(0.5), 60, 170,
          "1 wing_flick,1 cinder,8 quick_dash,14 talon_strike,20 lava_lunge,26 dive_swoop,32 magma_fist",
          [], [.meat, .insects], "Hunts at astonishing speed. Its fierce temper burns hot enough to give it the Volcanic type."),
        S(42, "kotuku", "Kōtuku", "white heron", [.water, .sky], [70, 72, 60, 75, 75, 70], .ratio(0.5), 45, 175,
          "1 splash_jet,1 wing_flick,10 stare_down,16 ripple,22 gale_feather,28 tide_surge,34 dive_swoop",
          [], [.fish], "A rare and graceful sight. People say you may see one only once in a lifetime."),
        S(43, "piwauwau", "Pīwauwau", "rock wren", [.frost, .stone], [50, 60, 65, 45, 55, 65], .ratio(0.5), 150, 90,
          "1 frost_nip,1 pebble_toss,8 snow_burrow,14 hail_peck,20 grit_spray,26 scree_fall",
          [], [.insects], "A tiny alpine bird that bobs up and down and spends the winter snug under the snow."),
        S(44, "kotare", "Kōtare", "sacred kingfisher", [.sky, .water], [55, 68, 50, 55, 50, 75], .ratio(0.5), 160, 90,
          "1 wing_flick,1 splash_jet,7 quick_dash,13 dive_swoop,19 ripple,25 talon_strike",
          [], [.fish, .insects], "Sits very still on a wire, then plunges. Its call is a sharp kek-kek-kek."),

        // Young stages: every Joyomon has an evolution line.
        S(47, "piwakawakachick", "Pīwakawaka Chick", "fantail chick", [.sky], [32, 36, 30, 32, 32, 60], .ratio(0.5), 220, 40,
          "1 wing_flick,1 quick_dash,5 leg_scratch,9 updraft", [.level(14, "piwakawaka")], [.insects], "A stubby-tailed fantail chick that flutters after its parents begging for flies."),
        S(48, "korimakofledge", "Korimako Fledgling", "young bellbird", [.song], [40, 32, 36, 52, 44, 52], .ratio(0.5), 200, 50,
          "1 bell_note,1 wing_flick,7 click_call,13 lullaby", [.level(18, "korimako")], [.nectar, .insects], "Its first bell notes come out wobbly and flat, but it keeps practising."),
        S(49, "hihifledge", "Hihi Fledgling", "young stitchbird", [.song], [40, 40, 36, 50, 46, 54], .ratio(0.5), 180, 55,
          "1 bell_note,1 leaf_flick,8 click_call,14 vine_lash", [.day(20, "hihi")], [.nectar, .fruit], "Only evolves in daylight, when the flowers are open and full of nectar."),
        S(50, "kokakojuv", "Kōkako Juvenile", "young kōkako", [.bush], [54, 44, 48, 60, 58, 36], .ratio(0.5), 120, 70,
          "1 leaf_flick,1 puff_up,10 lullaby,16 fern_shade,22 vine_lash", [.level(30, "kokako")], [.leaves, .fruit], "Hops quietly through the branches. Its famous song, and the Song type, come with age."),
        S(51, "kakafledge", "Kākā Fledgling", "young kākā", [.sky], [52, 54, 46, 50, 46, 50], .ratio(0.5), 150, 70,
          "1 wing_flick,1 leaf_flick,9 vine_lash,15 click_call", [.level(22, "kaka")], [.nectar, .fruit, .insects], "Noisy and nosy. It becomes Bush type when it grows into a forest parrot."),
        S(52, "kakapochick", "Kākāpō Chick", "kākāpō chick", [.bush], [72, 50, 54, 60, 60, 22], .ratio(0.5), 45, 90,
          "1 leaf_flick,1 puff_up,10 shadow_nip,16 fern_shade", [.bond(75, "kakapo")], [.leaves, .fruit], "Fluffy grey-green and very precious. It grows up only when it feels truly safe and loved."),
        S(53, "kererusquab", "Kererū Squab", "kererū chick", [.bush], [54, 50, 50, 40, 46, 42], .ratio(0.5), 180, 55,
          "1 puff_up,1 leaf_flick,8 bump,14 vine_lash", [.bond(60, "kereru")], [.fruit, .leaves], "Fed on crop milk by its parents. Gains the Sky type, and its wing whoosh, as it grows close to you."),
        S(54, "wekachick", "Weka Chick", "weka chick", [.plain], [44, 46, 40, 32, 36, 46], .ratio(0.5), 230, 45,
          "1 bump,1 dust_kick,6 quick_dash,11 mud_fling", [.level(15, "weka")], [.insects, .worms, .fruit], "A dark, fluffy chick already trying to steal things."),
        S(55, "ruruowlet", "Ruru Owlet", "morepork chick", [.night], [44, 44, 40, 50, 46, 50], .ratio(0.5), 160, 55,
          "1 shadow_nip,1 stare_down,8 silent_glide,14 dark_hoot", [.night(20, "ruru")], [.insects], "A downy owlet with huge yellow eyes. It grows its wings, and the Sky type, only at night."),
        S(56, "pekapekapup", "Pekapeka Pup", "bat pup", [.night], [36, 36, 32, 52, 42, 60], .ratio(0.5), 160, 50,
          "1 shadow_nip,1 bell_note,8 click_call,14 silent_glide", [.night(22, "pekapeka")], [.insects], "Clings to its roost and practises echo clicks. Gains the Song type when it evolves at night."),
        S(57, "katipoling", "Katipō Spiderling", "baby katipō", [.critter], [36, 50, 36, 40, 40, 50], .ratio(0.7), 160, 45,
          "1 leg_scratch,1 shadow_nip,9 venom_bite", [.night(20, "katipo")], [.insects], "A tiny speck of a spider hiding in driftwood. Turns Night type when it evolves after dark."),
        S(58, "pupurangihatch", "Pūpūrangi Hatchling", "young kauri snail", [.critter], [50, 36, 68, 36, 58, 10], .none("Like real kauri snails, every one is both male and female."), 180, 60,
          "1 puff_up,1 leg_scratch,10 pebble_toss", [.level(24, "pupurangi")], [.worms], "Hatches from an egg like a tiny bird's. Its shell hardens into the Stone type."),
        S(59, "mokobaby", "Moko Baby", "baby green gecko", [.bush], [40, 40, 40, 44, 44, 48], .ratio(0.5), 190, 45,
          "1 leaf_flick,1 stare_down,7 vine_lash,13 blend_in", [.level(18, "mokokakariki")], [.insects, .nectar], "Born live, already bright green and ready to climb."),
        S(60, "tunaelver", "Tuna Elver", "young eel", [.water], [56, 54, 46, 42, 42, 46], .ratio(0.5), 180, 60,
          "1 splash_jet,1 bump,9 mud_fling,15 river_rush", [.level(25, "tuna")], [.fish, .worms], "Climbs up waterfalls and wet rocks on its way upstream. Gains the Earth type as it grows."),
        S(61, "kourajuv", "Kōura Juvenile", "young freshwater crayfish", [.water], [40, 50, 56, 30, 36, 34], .ratio(0.5), 230, 45,
          "1 splash_jet,1 pebble_toss,7 puff_up", [.level(16, "koura")], [.insects, .leaves], "Clings under its mother's tail at first. Its shell hardens into the Stone type."),
        S(62, "whioduckling", "Whio Duckling", "blue duck duckling", [.water], [42, 46, 40, 44, 42, 50], .ratio(0.5), 120, 60,
          "1 splash_jet,1 wing_flick,8 ripple", [.item("storm_feather", "whio")], [.insects], "A Storm Feather gives it the courage, and the Storm type, to ride the rapids."),
        S(63, "kororachick", "Kororā Chick", "little penguin chick", [.water], [40, 40, 40, 42, 42, 42], .ratio(0.5), 200, 45,
          "1 splash_jet,1 puff_up,7 ripple", [.night(18, "korora")], [.fish, .krill], "Waits in the burrow for its parents to come home after dark. Evolves at night and gains the Night type."),
        S(64, "kekenopup", "Kekeno Pup", "fur seal pup", [.water], [60, 56, 50, 50, 50, 44], .ratio(0.5), 150, 70,
          "1 splash_jet,1 bump,10 ripple,16 river_rush", [.item("frost_crystal", "kekeno")], [.fish], "Plays in rock pools while its mother fishes. A Frost Crystal brings out its Frost type."),
        S(65, "tupoupoucalf", "Tūpoupou Calf", "dolphin calf", [.water], [50, 42, 42, 60, 54, 64], .ratio(0.5), 90, 80,
          "1 splash_jet,1 bell_note,10 click_call,16 ripple", [.location(30, "sea", "tupoupou")], [.fish], "Swims tucked beside its mother. Evolves beside the sea, gaining the Song type."),
        S(66, "toroachick", "Toroa Chick", "albatross chick", [.sky], [58, 52, 50, 56, 56, 44], .ratio(0.5), 90, 80,
          "1 wing_flick,1 puff_up,10 gust_burst,16 gale_feather", [.location(32, "sea", "toroa")], [.fish, .krill], "Sits on its nest for most of a year. Evolves beside the sea and gains the Storm type."),
        S(67, "titichick", "Tītī Chick", "shearwater chick", [.sky], [44, 42, 40, 42, 40, 56], .ratio(0.5), 200, 50,
          "1 wing_flick,1 puff_up,8 quick_dash", [.level(24, "titi")], [.fish, .krill], "Fat and fluffy deep in its burrow. Gains the Water type when it first goes to sea."),
        S(68, "karereaeyas", "Kārearea Eyas", "falcon chick", [.sky], [46, 64, 40, 42, 40, 70], .ratio(0.5), 90, 70,
          "1 wing_flick,1 quick_dash,8 talon_strike,14 cinder", [.location(26, "tongariro", "karearea")], [.meat, .insects], "Fierce from the moment it hatches. Near the volcanoes of Tongariro its temper ignites into the Volcanic type."),
        S(69, "kotukuchick", "Kōtuku Chick", "white heron chick", [.water], [50, 50, 42, 52, 52, 50], .ratio(0.5), 60, 75,
          "1 splash_jet,1 stare_down,10 ripple,16 gale_feather", [.item("paua_shell", "kotuku")], [.fish], "Grows up in one special colony. A shimmering Pāua Shell helps it spread its white wings and gain the Sky type."),
        S(70, "piwauwauchick", "Pīwauwau Chick", "rock wren chick", [.stone], [36, 42, 46, 32, 40, 48], .ratio(0.5), 190, 45,
          "1 pebble_toss,1 puff_up,8 grit_spray", [.location(22, "alpine", "piwauwau")], [.insects], "Bobs on alpine boulders. Up in the mountains it gains the Frost type."),
        S(71, "kotarechick", "Kōtare Chick", "kingfisher chick", [.sky], [40, 48, 36, 40, 36, 54], .ratio(0.5), 200, 45,
          "1 wing_flick,1 quick_dash,7 dive_swoop", [.level(18, "kotare")], [.insects, .fish], "Lives in a tunnel in a clay bank. Gains the Water type when it learns to dive."),
        // 1.2.0: the Encouraging type. These cheerful little forest birds cheer on everyone, even a foe who has just fainted.
        S(72, "pipipichick", "Pīpipi Chick", "brown creeper chick", [.encouraging], [40, 38, 40, 46, 48, 52], .ratio(0.5), 190, 48,
          "1 kind_words,1 wing_flick,5 cheer_on,9 high_five,14 pep_talk", [.level(18, "pipipi")], [.insects, .fruit],
          "A fluffy brown chick that follows its flock through the canopy, chirping encouragement to anyone who will listen."),
        S(73, "pipipi", "Pīpipi", "brown creeper", [.encouraging, .bush], [62, 58, 62, 74, 72, 76], .ratio(0.5), 90, 140,
          "1 kind_words,1 cheer_on,1 high_five,14 pep_talk,18 vine_lash,22 never_give_up,28 you_got_this,36 standing_ovation", [], [.insects, .fruit],
          "Travels in chattering flocks in the beech forests of Te Waipounamu. When a Joyomon faints, a Pīpipi is the first to sing it back to its feet."),
        S(74, "titipounamuchick", "Tītitipounamu Chick", "rifleman chick", [.encouraging], [36, 42, 36, 40, 40, 60], .ratio(0.5), 190, 48,
          "1 kind_words,1 quick_dash,6 high_five,10 cheer_on,15 never_give_up", [.level(20, "titipounamu")], [.insects],
          "The tiniest Joyomon of all. It weighs about as much as a teaspoon of sugar, but its pep talks are enormous."),
        S(75, "titipounamu", "Tītitipounamu", "rifleman", [.encouraging, .sky], [56, 70, 54, 66, 62, 92], .ratio(0.5), 90, 145,
          "1 kind_words,1 high_five,1 never_give_up,20 dive_swoop,24 pep_talk,30 you_got_this,38 standing_ovation", [], [.insects],
          "Flicks its wings as it spirals up tree trunks. It cheers so warmly that fainted foes sometimes get up and ask to join its team."),
        S(45, "moa", "Moa", "giant moa", [.ancient, .earth], [120, 120, 100, 70, 90, 70], .none("Legendary Joyomon have no gender."), 25, 300,
          "1 heavy_stomp,1 old_bite,1 fault_shake,50 moa_stampede,55 deep_time,60 kauri_crush",
          [], [.leaves, .fruit, .seeds], "Real moa vanished hundreds of years ago. This one is a legend of the hidden valleys, gentle unless the forest is threatened.",
          forms: [Form(name: "ascended", types: [.ancient, .bush])], legendary: true),
        S(46, "pouakai", "Pouākai", "Haast's eagle", [.sky, .ancient], [100, 130, 85, 80, 85, 110], .none("Legendary Joyomon have no gender."), 25, 300,
          "1 talon_strike,1 dive_swoop,1 old_bite,45 giant_talon,50 deep_time,55 updraft",
          [], [.meat], "The largest eagle that ever lived once ruled the South Island skies. This legend still circles the high peaks of Fiordland.",
          forms: [Form(name: "ascended", types: [.sky, .storm])], legendary: true),
    ]

    /// JoyoDex order: each young stage comes just before what it grows into.
    public static let ordered: [Species] = {
        var out = [Species]()
        var done = Set<String>()
        func add(_ sp: Species) {
            guard !done.contains(sp.key) else { return }
            for pre in all where pre.evo.contains(where: { evoTarget($0) == sp.key }) && pre.key != sp.key { add(pre) }
            done.insert(sp.key); out.append(sp)
        }
        for sp in all { add(sp) }
        return out
    }()
    public static func number(_ key: String) -> Int { (ordered.firstIndex { $0.key == key } ?? 0) + 1 }
    public static func evoTarget(_ e: Evo) -> String {
        switch e { case .level(_, let t), .bond(_, let t), .item(_, let t), .night(_, let t), .day(_, let t), .location(_, _, let t): return t }
    }
    public static func evoText(_ e: Evo) -> String {
        let to = get(evoTarget(e)).name
        switch e {
        case .level(let l, _): return "Evolves into \(to) at level \(l)."
        case .bond(let b, _): return "Evolves into \(to) on a level up once your bond is strong, \(b) or more. Care for it every day."
        case .item(let i, _): return i == "geyser_pebble" ? "A Geyser Pebble switches its form." : "Evolves into \(to) when you use a \(Items.get(i).name) on it."
        case .night(let l, _): return "Evolves into \(to) on a level up at night, from level \(l)."
        case .day(let l, _): return "Evolves into \(to) on a level up in the daytime, from level \(l)."
        case .location(let l, let p, _): return "Evolves into \(to) on a level up \(EvoPlaces.words[p] ?? p), from level \(l)."
        }
    }

    public static let byKey: [String: Species] = Dictionary(uniqueKeysWithValues: all.map { ($0.key, $0) })
    public static func get(_ key: String) -> Species {
        if let s = byKey[key] { return s }
        // 1.4.16: NZ catalogue species (nz<id>) convert on demand, so
        // encounters, capture, party, storage and old saves all work
        // without storing 54,000 species.
        if key.hasPrefix("nz"), let id = Int(key.dropFirst(2)),
           let nz = NZCatalogue.species(at: id) { return nz.toSpecies() }
        return byKey["kiwipi"]!
    }

    public static func genderText(_ s: Species) -> String {
        switch s.gender {
        case .ratio(let f): return f == 0.5 ? "Half female, half male." : "\(Int((f * 100).rounded())) percent female."
        case .none(let why): return "No gender. " + why
        case .temperature: return "Gender depends on how warm its nest was: warm places hatch more males, cool places more females."
        }
    }
}
