// SPDX-License-Identifier: GPL-2.0-or-later
// The story of Joyomon 1: New Zealand and the Pleasures of Life Itself, its places, people and chapters. All characters and dialogue are original.
// Tokens in text: {p} player name, {they} {them} {their} {kid} {sib} player pronouns and family words, {rival} the rival's name.
import Foundation

public struct Chapter {
    public let num: Int
    public let title: String
    public let blurb: String
}

public enum Story {
    public static let chapters: [Chapter] = [
        Chapter(num: 1, title: "Home in Whangārei", blurb: "Meet Professor Kingi, choose your first Joyomon and earn the Kauri Badge."),
        Chapter(num: 2, title: "City of Volcanoes", blurb: "Walk south to Auckland, where the Gorse Syndicate is making trouble at the harbour."),
        Chapter(num: 3, title: "Steam and Sulphur", blurb: "Follow the Waikato River to Rotorua, where someone is drilling into the geothermal field."),
        Chapter(num: 4, title: "The Mountains", blurb: "Cross the Volcanic Plateau to Tongariro, and treat the maunga with respect."),
        Chapter(num: 5, title: "The Windy City", blurb: "Reach Wellington and face the boss of the Gorse Syndicate."),
        Chapter(num: 6, title: "Across the Strait", blurb: "Sail across Cook Strait to Kaikōura, where the mountains meet the sea."),
        Chapter(num: 7, title: "Fiords and Feathers", blurb: "Head deep into Fiordland, where the Gorse Syndicate hunts a legend."),
        Chapter(num: 8, title: "Rakiura, Land of Glowing Skies", blurb: "Cross Foveaux Strait for the last badge and the final stand."),
        Chapter(num: 9, title: "Epilogue", blurb: "Aotearoa is safe. Explore, fill your JoyoDex and seek the moa of the hidden valley."),
        Chapter(num: 10, title: "The Long Way Round", blurb: "Professor Kingi's Tour Card takes you to nine new towns, two Champion Cups and the last of the Gorse Syndicate."),
    ]

    /// The current goal: the first unmet step.
    public static let objectives: [(String, String)] = [
        ("got_starter", "Visit Professor Kingi's lab. Leave your house and go east along the top path of Whangārei; the lab door is on the north side."),
        ("badge1", "Challenge Rāwiri at the Whangārei gym, the building on the east side of the middle row."),
        ("ak_gorse", "Take the south exit out of Whangārei onto the Brynderwyn Bush Track and walk to Auckland. Then find the Gorse Syndicate by the harbour on the east side of the city."),
        ("badge2", "Challenge Priya at the Auckland gym, the door on the west side of the middle row."),
        ("rival2_done", "Leave Auckland by the south exit, onto the Waikato River Trail."),
        ("ro_gorse", "Reach Rotorua and stop the Gorse Syndicate by the geysers on the east side of town."),
        ("badge3", "Challenge Hēmi at the Rotorua gym."),
        ("rival3_done", "Travel south on the Volcanic Plateau Trail to Tongariro. Tama is waiting on the east side of the village."),
        ("badge4", "Challenge Ellie at the Tongariro gym."),
        ("stacey2_done", "Head south on the Kāpiti Coast Trail towards Wellington."),
        ("we_gorse", "In Wellington, confront the Gorse Syndicate on the waterfront, on the east side of the city."),
        ("badge5", "Challenge Sam at the Wellington gym."),
        ("visited_kaikoura", "Take the ferry across Cook Strait. Talk to the travel desk in any clinic and choose Kaikōura."),
        ("ka_gorse", "Stop the Gorse Syndicate bothering the seals on the Kaikōura shore, on the east side of town."),
        ("badge6", "Challenge Mei at the Kaikōura gym."),
        ("rival4_done", "Leave Kaikōura by the south exit, onto the Southern Alps Road."),
        ("grant2_done", "Reach Fiordland, then follow the Fiordland Track south of town to stop Grant Marsh."),
        ("badge7", "Challenge Callum at the Fiordland gym."),
        ("visited_rakiura", "Take the ferry to Rakiura from a clinic travel desk."),
        ("badge8", "Challenge Kahurangi at the Rakiura gym."),
        ("victor2_done", "Follow the Rakiura Track south of Oban and stop Victor Thorne."),
        ("rival5_done", "Tama is waiting for you in Oban, on the east side of town near the beach."),
        ("tour_card", "Go home to Whangārei and visit Professor Kingi's lab. She has something new for you."),
        ("stamps_done", "Get your Tour Card stamped by the local guide in Taupō, Waitahanui, Te Puke, Tauranga, Taihape, Mangaweka, Ōpunake, Nelson and Christchurch. Catch the coach or fly from any clinic travel desk."),
        ("thistle_done", "Someone in a yellow jacket is lurking on Hereford Street in Christchurch. Find out what he's up to."),
        ("cup_tauranga", "Win the Mauao Cup at the Champion Arena on Cameron Road in Tauranga."),
        ("cup_christchurch", "Win the Ōtautahi Cup at the Champion Arena on Armagh Street in Christchurch."),
    ]
    public static let finalObjective = "You're the hero of Aotearoa! Explore, fill your JoyoDex, and look for the moa in the hidden valley at the bottom of the Rakiura Track."

    public static func chapter(for flags: Set<String>) -> Int {
        if flags.contains("tour_card") { return 10 }
        if flags.contains("game_clear") { return 9 }
        var n = 1
        for b in 1...7 where flags.contains("badge\(b)") { n = b + 1 }
        return n
    }

    public static let towns: [(id: String, name: String, island: String)] = [
        ("whangarei", "Whangārei", "north"), ("auckland", "Auckland", "north"), ("rotorua", "Rotorua", "north"),
        ("tongariro", "Tongariro", "north"), ("wellington", "Wellington", "north"), ("kaikoura", "Kaikōura", "south"),
        ("fiordland", "Fiordland", "south"), ("rakiura", "Rakiura", "rakiura"),
        ("taupo", "Taupō", "north"), ("waitahanui", "Waitahanui", "north"), ("tepuke", "Te Puke", "north"), ("tauranga", "Tauranga", "north"),
        ("taihape", "Taihape", "north"), ("mangaweka", "Mangaweka", "north"), ("opunake", "Ōpunake", "north"),
        ("nelson", "Nelson", "south"), ("christchurch", "Christchurch", "south"),
        ("bulls", "Bulls", "north"), ("manurewa", "Manurewa", "north"),
    ]
    public static func townName(_ id: String) -> String { towns.first { $0.id == id }?.name ?? id }
}

public enum World {
    public static let maps: [String: GameMap] = build()
    public static func map(_ id: String) -> GameMap { maps[id]! }

    static func person(_ name: String, _ what: String, _ lines: [String], showIf: String? = nil, hideIf: String? = nil) -> NPC {
        NPC(name, what, [Talk(lines.map { .say($0) })], showIf: showIf, hideIf: hideIf)
    }
    static func trainerNPC(_ id: String, _ what: String, showIf: String? = nil, hideIf: String? = nil) -> NPC {
        let t = Trainers.byId[id]!
        return NPC(t.title, what, [], showIf: showIf, hideIf: hideIf, trainer: id)
    }

    static func make(_ id: String, _ name: String, ground: String, indoor: Bool, music: String, amb: String, town: String?, region: String) -> GameMap {
        GameMap(id: id, name: name, rows: MapData.rows[id]!, ground: ground, indoor: indoor, music: music, ambience: amb, town: town, region: region)
    }

    struct TownSpec {
        let id: String, name: String, music: String, amb: String, ground: String
        let north: (String, Int)?, south: (String, Int)?
        let southNeed: String?, southBlocked: String
        let gymNeed: String?, gymBlocked: String
        let npcs: [Character: NPC]
        let signs: [String]
        let leader: NPC, gymA: String, gymB: String, guide: [String]
        let warmth: Double
    }

    static func addInteriors(_ m: inout [String: GameMap], town: String, name: String, music: String, clinicIdx: Int, gymIdx: Int, cafeIdx: Int?, leader: NPC, gymA: String, gymB: String, guide: [String]) {
        let c = make("\(town)_clinic", "\(name) Joyomon Clinic", ground: "tile", indoor: true, music: "mus_clinic", amb: "amb_clinic", town: town, region: town)
        c.warps = [Warp(town, clinicIdx, "the door out to \(name)")]
        c.npcs["1"] = NPC("Travel desk", "the travel desk, for the coach, ferry and flights", [Talk([.travel])])
        m[c.id] = c
        let d = make("\(town)_dairy", "\(name) Dairy", ground: "wood", indoor: true, music: music, amb: "amb_food_shop", town: town, region: town)
        d.warps = [Warp(town, clinicIdx + 1, "the door out to \(name)")]
        d.npcs["1"] = NPC("Shopkeeper", "the dairy owner", [Talk([.say("Kia ora! Pies are hot, drinks are cold. What can I get you?"), .shop("dairy")])])
        m[d.id] = d
        let g = make("\(town)_gym", "\(name) Gym", ground: "wood", indoor: true, music: "mus_gym", amb: "amb_gym", town: town, region: town)
        g.warps = [Warp(town, gymIdx, "the door out to \(name)")]
        g.npcs["1"] = leader
        g.npcs["2"] = trainerNPC(gymA, "a gym trainer")
        g.npcs["3"] = trainerNPC(gymB, "a gym trainer")
        g.npcs["4"] = person("Gym guide", "the gym guide", guide)
        m[g.id] = g
        if let ci = cafeIdx {
            let f = make("\(town)_cafe", "\(name) Café", ground: "wood", indoor: true, music: music, amb: "amb_cafe", town: town, region: town)
            f.warps = [Warp(town, ci, "the door out to \(name)")]
            f.npcs["1"] = NPC("Barista", "the barista", [Talk([.say("Kia ora! Coffee, kai, or something sweet?"), .shop("cafe")])])
            m[f.id] = f
        }
    }

    static func leader(_ n: Int, _ tid: String, _ what: String, _ before: [String], _ after: [String], reward: [Act] = []) -> NPC {
        let t = Trainers.byId[tid]!
        return NPC(t.name, what, [
            Talk(not: ["badge\(n)"], before.map { .say($0) } + [.battle(tid), .badge(n)] + after.map { .say($0) } + reward),
            Talk(need: ["badge\(n)"], [.say(after.last ?? "Good luck out there.")]),
        ])
    }

    static func town(_ m: inout [String: GameMap], _ s: TownSpec) {
        let t = make(s.id, s.name, ground: s.ground, indoor: false, music: s.music, amb: s.amb, town: s.id, region: s.id)
        var w = [Warp]()
        if let n = s.north { w.append(Warp(n.0, n.1, "the north exit")) }
        let base = w.count
        w.append(Warp("\(s.id)_clinic", 0, "the Joyomon Clinic"))
        w.append(Warp("\(s.id)_dairy", 0, "the dairy"))
        w.append(Warp("\(s.id)_gym", 0, "the gym", need: s.gymNeed, blocked: s.gymBlocked))
        w.append(Warp("\(s.id)_cafe", 0, "the café"))
        if let so = s.south { w.append(Warp(so.0, so.1, "the south exit", need: s.southNeed, blocked: s.southBlocked)) }
        t.warps = w
        t.npcs = s.npcs
        t.signs = s.signs
        t.warmth = s.warmth
        m[t.id] = t
        addInteriors(&m, town: s.id, name: s.name, music: s.music, clinicIdx: base, gymIdx: base + 2, cafeIdx: base + 3, leader: s.leader, gymA: s.gymA, gymB: s.gymB, guide: s.guide)
    }

    static func route(_ m: inout [String: GameMap], _ id: String, _ name: String, music: String, amb: String, north: (String, Int), south: (String, Int)?, enc: [Enc], water: [Enc] = [], warmth: Double = 0.5) -> GameMap {
        let r = make(id, name, ground: "grass", indoor: false, music: music, amb: amb, town: nil, region: id)
        r.warps = [Warp(north.0, north.1, "the north exit")] + (south.map { [Warp($0.0, $0.1, "the south exit")] } ?? [])
        r.encounters = enc
        r.waterEnc = water
        r.warmth = warmth
        m[id] = r
        return r
    }

    static func rowTrigger(_ map: GameMap, row: Int, need: [String] = [], not: [String], _ acts: [Act]) -> Trigger {
        let pts = (0..<map.width).map { P($0, row) }.filter { !GameMap.solid.contains(map.tile($0)) }
        return Trigger(at: pts, need: need, not: not, acts: acts)
    }

    static func build() -> [String: GameMap] {
        var m = [String: GameMap]()

        // MARK: Whangārei
        let wh = make("whangarei", "Whangārei", ground: "grass", indoor: false, music: "mus_whangarei", amb: "amb_bush", town: "whangarei", region: "whangarei")
        wh.warps = [Warp("whangarei_home", 0, "your house"), Warp("whangarei_lab", 0, "Professor Kingi's lab"),
                    Warp("whangarei_clinic", 0, "the Joyomon Clinic"), Warp("whangarei_dairy", 0, "the dairy"),
                    Warp("whangarei_gym", 0, "the gym", need: "got_starter", blocked: "The gym door has a sign: Challengers need a Joyomon partner. See Professor Kingi first."),
                    Warp("r1", 0, "the south exit to the Brynderwyn Bush Track", need: "badge1", blocked: "A Department of Conservation ranger smiles. The track south is for trainers with the Kauri Badge. Try the gym first."),
                    Warp("whangarei_city", doorIndex("whangarei_city", "whangarei"), "the road to the city centre: Bank Street, the Town Basin, and Raumanga beyond")]
        wh.signs = ["Whangārei. Where the falls sing and the kauri stand tall.", "South: Brynderwyn Bush Track, to Auckland. South-east: the city centre, Bank Street and Raumanga."]
        wh.npcs["1"] = NPC("Aunty Huia", "a friendly neighbour", [
            Talk(not: ["got_starter"], [.say("Mōrena, {p}! Big day today. Professor Kingi's lab is the building at the top, on the east side.")]),
            Talk([.say("Remember to look after yourself as well as your Joyomon, love. Eat, drink, rest, and wash behind your ears!"), .say("Press N whenever you want to check how you're feeling.")]),
        ])
        wh.npcs["2"] = NPC("Kid", "a kid with a fantail", [Talk([.say("My pīwakawaka follows me everywhere. It eats the bugs I scare up!")])], sound: "call_piwakawaka")
        wh.encounters = [Enc("piwakawaka", 3, 5, 12), Enc("weka", 3, 5, 10), Enc("huhugrub", 2, 4, 8), Enc("ruru", 4, 5, 6, time: 2)]
        wh.waterEnc = [Enc("koura", 3, 5, 10), Enc("tuna", 4, 6, 4)]
        wh.warmth = 0.7
        m[wh.id] = wh

        let home = make("whangarei_home", "Your house", ground: "carpet", indoor: true, music: "mus_home", amb: "amb_home", town: "whangarei", region: "whangarei")
        home.warps = [Warp("whangarei", 0, "the front door")]
        home.npcs["1"] = NPC("Mum", "your mum, Mere", [
            Talk(not: ["got_starter"], [.say("Mōrena, {p}! Today's the day. Professor Kingi is expecting you at her lab."),
                                       .say("Grab some kai from the kitchen and have a shower first if you like. The bathroom's just north of here, and your bedroom's in the corner."),
                                       .say("Press Escape or two-finger touch and hold for your menu, and O for what to do next.")]),
            Talk(need: ["got_starter"], not: ["mum_gift"], [.say("Oh, look at your new friend! Kia ora, little one."),
                                       .say("Here, take these for the road. And ring me if you need anything."),
                                       .money(500), .give("manuka_salve", 3), .give("water_bottle", 2), .give("pie", 1), .set("mum_gift"),
                                       .say("Your brother made you a sign for your door. Ka kite, my darling. I'm so proud of you.")]),
            Talk(need: ["game_clear"], [.say("My {kid}, the hero of Aotearoa! Come here and give your mum a hug."), .heal, .say("There. All rested.")]),
            Talk([.say("Have a rest whenever you need, {p}. Your bed's always made."), .heal, .say("Your Joyomon look happy and healthy now.")]),
        ])
        home.npcs["2"] = NPC("Nikau", "your little brother, Nikau", [
            Talk(not: ["got_starter"], [.say("Are you getting a kiwi? Get a kiwi! No, a tuatara! No, a penguin!")]),
            Talk(not: ["badge4"], [.say("When I'm older I'm going to catch a kākāpō. Did you know they smell like honey?")]),
            Talk([.say("Everyone at school knows my big {sib} is a Joyomon champion. Choice!")]),
        ])
        m[home.id] = home

        let lab = make("whangarei_lab", "Professor Kingi's lab", ground: "tile", indoor: true, music: "mus_home", amb: "amb_lab", town: "whangarei", region: "whangarei")
        lab.warps = [Warp("whangarei", 1, "the door out")]
        lab.npcs["1"] = NPC("Professor Kingi", "Professor Anahera Kingi", [
            Talk(not: ["got_starter"], [
                .say("Kia ora, {p}! Welcome to my lab. I study the Joyomon of Aotearoa, the creatures that share these islands with us."),
                .say("Many of them are found nowhere else on Earth, and some are very rare. A good trainer is also a good kaitiaki, a guardian, who looks after them and the places they live."),
                .say("I have seven young Joyomon who each need a friend. Listen to them, then choose."),
                .starter,
                .say("A wonderful choice. Look after each other."),
                .line("Tama", "Aunty! Sorry I'm late. Ooh, then this one's mine!"),
                .say("This is my nephew, Tama. He's just starting out too."),
                .line("Tama", "Let's have a practice battle, {p}! Come on!"),
                .battle("rival1"), .set("rival1_done"),
                .say("What a battle! Here are five Nest Pods for catching wild Joyomon, and a care kit."),
                .give("nest_pod", 5), .give("care_kit", 1), .give("berry_mix", 3), .give("insect_mix", 3), .give("earthworms", 3), .set("pods_given"),
                .say("Joyomon need care just like we do: food, water, a wash, rest and play. Open your team in the menu and choose Care. A well-loved Joyomon battles better and grows closer to you."),
                .say("The Whangārei gym leader, Rāwiri, is a good friend of mine. Earn his Kauri Badge, then the whole country opens up to you."),
                .line("Tama", "See you on the road, {p}! I'm going to fill my JoyoDex first!"),
            ]),
            Talk(not: ["badge1"], [.say("The gym is the east building in the middle row of town. Bush types are weak to Volcanic, Sky, Frost and Critter moves."), .say("Press T in the menu, or look at the Type chart, to learn more.")]),
            Talk(need: ["game_clear"], not: ["tour_card"], [
                .say("You did it, {p}. The country is safer, and the Joyomon are thriving. Thank you, kaitiaki."),
                .say("But Aotearoa is bigger than the main road. There are towns you haven't seen yet: Taupō and Waitahanui by the great lake, Te Puke and Tauranga in the Bay of Plenty, Taihape and Mangaweka in the hill country, Ōpunake under Taranaki, and Nelson and Christchurch in the south."),
                .say("Here's my Tour Card. Get it stamped by the local guide in each town. I've heard the Gorse Syndicate left a few stragglers behind, too. Keep your eyes open."),
                .give("tour_card", 1), .set("tour_card"),
                .say("The coach from any clinic travel desk will take you there, or fly to the bigger towns. Haere rā, {p}!")]),
            Talk(need: ["thistle_done"], [.say("Aroha told me everything. You really are the kaitiaki of all Aotearoa, {p}. Now go and win those Champion Cups, if you haven't already!")]),
            Talk(need: ["game_clear"], [.say("How's the Tour Card going, {p}? Every town has its own story. Listen to the locals.")]),
            Talk([.say("Keep going, {p}! I'm keeping an eye on the Gorse Syndicate. Call in whenever you're in town.")]),
        ])
        lab.npcs["2"] = NPC("Tama", "Tama, the professor's nephew", [Talk([.say("Aunty says I'm always late. I'm not late, everyone else is early!")])], hideIf: "rival1_done")
        m[lab.id] = lab
        addInteriors(&m, town: "whangarei", name: "Whangārei", music: "mus_whangarei", clinicIdx: 2, gymIdx: 4, cafeIdx: nil,
                     leader: leader(1, "g1", "Rāwiri, the Whangārei gym leader",
                                    ["Kia ora, {p}. Anahera told me you'd be coming. Shall we?"],
                                    ["Take the Kauri Badge, and these Great Nest Pods. The track south to Auckland is open to you now.", "Go well, and look after the bush."],
                                    reward: [.give("great_pod", 3)]),
                     gymA: "g1a", gymB: "g1b", guide: ["Kia ora, challenger! Rāwiri uses Bush types. Volcanic, Sky, Frost and Critter moves are super effective against Bush."])

        // MARK: Routes
        let r1 = route(&m, "r1", "Brynderwyn Bush Track", music: "mus_route_north", amb: "amb_bush", north: ("whangarei", 5), south: ("auckland", 0),
                       enc: [Enc("piwakawakachick", 4, 7), Enc("tuifledge", 4, 7), Enc("weta", 4, 6), Enc("kererusquab", 5, 7, 8), Enc("wekachick", 4, 7), Enc("mokobaby", 5, 7, 6),
                             Enc("pupurangihatch", 5, 7, 3), Enc("ruruowlet", 5, 7, 8, time: 2), Enc("kiwipi", 5, 7, 2, time: 2)], warmth: 0.7)
        r1.signs = ["Brynderwyn Bush Track. Please stay on the track and clean your boots to protect the kauri."]
        r1.npcs["1"] = trainerNPC("r1a", "a tramper")
        r1.npcs["2"] = NPC("Gorse grunt Darren", "a shifty man in a yellow jacket", [
            Talk(not: ["grunt_r1"], [.say("What? I'm not doing anything. This kiwi egg? Found it. Finders keepers."), .battle("grunt_r1"), .set("grunt_r1"),
                                     .narrate("The grunt drops the kiwi egg and runs off south. You carefully pick it up."),
                                     .narrate("A ranger hurries up the track."),
                                     .line("Ranger Aroha", "Is that a kiwi egg? Oh, thank goodness. I'll get it straight back to its burrow. The Gorse Syndicate has been poaching all over Northland."),
                                     .line("Ranger Aroha", "Please take this as thanks."), .give("super_salve", 2)]),
        ], hideIf: "grunt_r1")
        r1.npcs["3"] = trainerNPC("r1b", "a birdwatcher")

        let r2 = route(&m, "r2", "Waikato River Trail", music: "mus_route_north", amb: "amb_river", north: ("auckland", 5), south: ("rotorua", 0),
                       enc: [Enc("pukeko", 10, 13), Enc("korimakofledge", 10, 13), Enc("huhugrub", 9, 12, 6), Enc("katipoling", 10, 12, 5), Enc("hihifledge", 11, 13, 4), Enc("pekapekapup", 11, 13, 8, time: 2)],
                       water: [Enc("tunaelver", 10, 14), Enc("kourajuv", 9, 12), Enc("whioduckling", 11, 13, 4)], warmth: 0.6)
        r2.signs = ["Waikato River Trail. The longest river in Aotearoa flows beside you."]
        r2.npcs["1"] = trainerNPC("r2a", "an angler")
        r2.npcs["2"] = trainerNPC("r2b", "a farmer")
        r2.npcs["3"] = trainerNPC("r2c", "a kayaker")
        r2.triggers = [rowTrigger(r2, row: 1, not: ["rival2_done"], [.line("Tama", "{p}! Wait up! I just got my second badge too."), .battle("rival2"), .set("rival2_done"),
                                                                      .line("Tama", "I'm heading to Rotorua. Last one there's a rotten egg! Which, in Rotorua, is everyone.")])]

        let r3 = route(&m, "r3", "Volcanic Plateau Trail", music: "mus_route_north", amb: "amb_geothermal", north: ("rotorua", 5), south: ("tongariro", 0),
                       enc: [Enc("pukeko", 14, 18, 8, form: 1), Enc("weka", 14, 17), Enc("kereru", 15, 18), Enc("kakafledge", 15, 18, 7), Enc("hihi", 15, 17, 5),
                             Enc("keajuv", 16, 18, 4), Enc("pekapeka", 15, 18, 8, time: 2), Enc("kakapochick", 17, 19, 1, time: 2)], warmth: 0.8)
        r3.signs = ["Volcanic Plateau Trail. Hot ground: keep to the path. Lake Taupō lies to the west."]
        r3.npcs["1"] = trainerNPC("r3a", "a hiker")
        r3.npcs["2"] = trainerNPC("r3b", "a mud pool fan")
        r3.npcs["3"] = trainerNPC("r3c", "a mountain biker")

        let r4 = route(&m, "r4", "Kāpiti Coast Trail", music: "mus_route_north", amb: "amb_coast", north: ("tongariro", 5), south: ("wellington", 0),
                       enc: [Enc("piwauwauchick", 20, 21, 6), Enc("keajuv", 20, 24, 6), Enc("takahe", 22, 24, 2), Enc("titichick", 20, 23), Enc("kotarechick", 16, 17),
                             Enc("katipo", 21, 23, 5), Enc("weta", 20, 23, 5), Enc("kororachick", 16, 17, 8, time: 2)],
                       water: [Enc("kekenopup", 21, 24, 6), Enc("korora", 21, 24, 6), Enc("titi", 21, 24, 4)], warmth: 0.5)
        r4.signs = ["Kāpiti Coast Trail. Snow behind you, surf ahead. Kāpiti Island is a sanctuary: look, but please don't land."]
        r4.npcs["1"] = trainerNPC("r4a", "a skier")
        r4.npcs["2"] = trainerNPC("r4b", "a surfer")
        r4.npcs["3"] = trainerNPC("r4c", "a birdwatcher")
        r4.triggers = [rowTrigger(r4, row: 4, not: ["stacey2_done"], [.line("Stacey Vane", "Well, well. The kid from Auckland."), .battle("stacey2"), .set("stacey2_done"),
                                                                       .narrate("Stacey storms off towards Wellington.")])]

        let r5 = route(&m, "r5", "Southern Alps Road", music: "mus_route_south", amb: "amb_alpine", north: ("kaikoura", 4), south: ("fiordland", 0),
                       enc: [Enc("kea", 30, 34, 7), Enc("piwauwau", 30, 33), Enc("wetapunga", 30, 33, 7), Enc("kereru", 30, 33), Enc("kotukuchick", 30, 33, 2),
                             Enc("ruru", 31, 34, 8, time: 2), Enc("kiwi", 31, 34, 5, time: 2), Enc("takahe", 32, 34, 3)],
                       water: [Enc("toroachick", 28, 31, 6), Enc("kekeno", 30, 33, 6), Enc("tupoupoucalf", 26, 29, 3)], warmth: 0.3)
        r5.signs = ["Southern Alps Road. Kea about! Please don't feed them, and watch your car aerial."]
        r5.npcs["1"] = trainerNPC("r5a", "a tramper")
        r5.npcs["2"] = trainerNPC("r5b", "a fisher")
        r5.npcs["3"] = trainerNPC("r5c", "a climber")
        r5.triggers = [rowTrigger(r5, row: 1, not: ["rival4_done"], [.line("Tama", "Six badges! Same as me. Here we go again!"), .battle("rival4"), .set("rival4_done"),
                                                                      .line("Tama", "I'll see you down south. Watch out for the kea, they took my sandwich.")])]

        let r6 = route(&m, "r6", "Fiordland Track", music: "mus_route_south", amb: "amb_fiord", north: ("fiordland", 5), south: nil,
                       enc: [Enc("kea", 36, 40, 7), Enc("piwauwau", 36, 39), Enc("kokakojuv", 26, 29, 6), Enc("karereaeyas", 22, 25, 6), Enc("kakapo", 38, 40, 1),
                             Enc("kiwi", 36, 39, 6, time: 2), Enc("ruru", 36, 39, 6, time: 2)], warmth: 0.25)
        r6.signs = ["Fiordland Track. The weather changes fast. Carry warm clothes, and tell someone your plans."]
        r6.npcs["1"] = trainerNPC("r6a", "a track guide")
        r6.npcs["2"] = NPC("Grant Marsh", "Grant Marsh of the Gorse Syndicate", [
            Talk(not: ["grant2_done"], [.say("You! The eagle is almost in our net."), .battle("grant2"), .set("grant2_done"),
                                        .narrate("Grant's net snaps. A vast shadow passes overhead, and a cry echoes off the cliffs. Something enormous has landed at the end of the track."),
                                        .say("Do what you like. I'm done with the Syndicate.")]),
        ], hideIf: "grant2_done")
        r6.npcs["3"] = trainerNPC("r6b", "a photographer")
        r6.npcs["9"] = NPC("Pouākai", "a gigantic eagle perched on the rocks", [
            Talk(need: ["grant2_done"], not: ["pouakai_done"], [.narrate("The great eagle spreads wings as wide as a car and fixes you with a golden eye."), .legend("pouakai", 45, "pouakai_done")]),
            Talk(not: ["grant2_done"], [.narrate("High above, something huge is circling. You'd better deal with the Gorse Syndicate first.")]),
        ], showIf: "grant2_done", hideIf: "pouakai_done", sound: "call_pouakai")

        let r7 = route(&m, "r7", "Rakiura Track", music: "mus_route_south", amb: "amb_rakiura", north: ("rakiura", 4), south: nil,
                       enc: [Enc("roroa", 42, 46, 6), Enc("kiwi", 42, 45, 8, time: 2), Enc("kaka", 42, 45), Enc("titi", 42, 45), Enc("katipo", 42, 44, 5),
                             Enc("kakapo", 44, 46, 2), Enc("korora", 42, 45, 8, time: 2), Enc("piwakawaka", 42, 44, 6, form: 1)], warmth: 0.3)
        r7.signs = ["Rakiura Track. Rakiura means glowing skies. Look up on clear nights for the southern lights."]
        r7.npcs["1"] = trainerNPC("r7a", "a ranger")
        r7.npcs["2"] = trainerNPC("r7b", "a kayaker")
        r7.npcs["3"] = trainerNPC("r7c", "a botanist")
        r7.npcs["4"] = NPC("Victor Thorne", "Victor Thorne, boss of the Gorse Syndicate", [
            Talk(not: ["badge8"], [.say("Not yet, child. Come back when you have all eight badges, and I'll show you what real power is.")]),
            Talk(not: ["victor2_done"], [.say("So you came all this way. This island is wild and untouched. Imagine it covered in gorse, owned, fenced, sold."),
                                         .say("Why do you fight so hard for birds and bugs?"), .battle("victor2"), .set("victor2_done"),
                                         .narrate("Victor sinks to the ground. Far off, you hear a kiwi call, then another."),
                                         .say("I grew up on a farm where the bush had all been cleared. I'd never heard a kiwi until today."),
                                         .narrate("Rangers and police arrive along the track. Victor goes with them quietly."),
                                         .line("Ranger Kiri", "Kia ora rawa atu, {p}. Thank you. Tama's waiting for you back in Oban.")]),
        ], hideIf: "victor2_done")
        r7.npcs["9"] = NPC("Moa", "a towering moa grazing in a hidden valley", [
            Talk(not: ["moa_done"], [.narrate("Ferns part, and a bird taller than any person steps out, calm and ancient, as if the forest itself is watching you."), .legend("moa", 55, "moa_done")]),
        ], showIf: "game_clear", hideIf: "moa_done", sound: "call_moa")

        // MARK: Towns
        town(&m, TownSpec(id: "auckland", name: "Auckland", music: "mus_auckland", amb: "amb_city", ground: "concrete",
                          north: ("r1", 1), south: ("r2", 0), southNeed: "badge2", southBlocked: "Roadworks! A worker says: Sorry mate, only trainers with the Cone Badge can get past today.",
                          gymNeed: "ak_gorse", gymBlocked: "The gym doors are locked. A note says: Gone to the harbour to deal with the Gorse Syndicate. Priya.",
                          npcs: [
                            "1": person("Commuter", "a busy commuter", ["Auckland is built on a volcanic field. Some of the cones are right in people's backyards!"]),
                            "2": NPC("Stacey Vane", "a woman in a yellow Gorse Syndicate jacket, by the harbour", [
                                Talk(not: ["ak_gorse"], [.say("The Gorse Syndicate is shipping rare Joyomon overseas from this harbour. Priya tried to stop us. You won't do any better."),
                                                         .battle("stacey1"), .set("ak_gorse"),
                                                         .narrate("Stacey's crew scatters. Priya, the gym leader, jogs up the wharf."),
                                                         .line("Priya", "You did that? Amazing! The cages are open and the Joyomon are safe. Meet me at the gym, I owe you a battle.")]),
                            ], hideIf: "ak_gorse"),
                            "3": person("Gym fan", "a gym fan", ["Priya's Joyomon burn hot. Water, Stone and Earth moves cool them right down."]),
                            "4": person("Busker", "a busker with a ukulele", ["I'm writing a song about a tūī who loves pies. Needs work."]),
                          ],
                          signs: ["Auckland, Tāmaki Makaurau. City of sails and volcanoes.", "South: Waikato River Trail, to Rotorua."],
                          leader: leader(2, "g2", "Priya, the Auckland gym leader", ["Thanks for saving the harbour. Now, let's see that fire in your belly!"],
                                         ["The Cone Badge! The Professor rang, by the way. She's sending you a coach pass, so you can ride between towns you've visited.", "Next stop Rotorua. Enjoy the smell!"],
                                         reward: [.unlock("bus")]),
                          gymA: "g2a", gymB: "g2b", guide: ["Priya uses Volcanic types. Water, Stone and Earth moves are super effective."], warmth: 0.6))

        town(&m, TownSpec(id: "rotorua", name: "Rotorua", music: "mus_rotorua", amb: "amb_geothermal", ground: "grass",
                          north: ("r2", 1), south: ("r3", 0), southNeed: "badge3", southBlocked: "A geothermal ranger: The plateau trail is steaming today. Come back with the Geyser Badge.",
                          gymNeed: "ro_gorse", gymBlocked: "The gym is closed. A sign says: Leader at the geyser field. Something's not right.",
                          npcs: [
                            "1": person("Local", "a local", ["That smell is hydrogen sulphide from the ground. You get used to it! Mostly."]),
                            "2": NPC("Grant Marsh", "a man next to a rumbling drill by the geysers", [
                                Talk(not: ["ro_gorse"], [.say("Once this drill hits hot water, the Gorse Syndicate will sell the steam to the highest bidder."), .battle("grant1"), .set("ro_gorse"),
                                                         .narrate("The drill sputters and dies. Hēmi, the gym leader, arrives with geothermal rangers."),
                                                         .line("Hēmi", "Tēnā koe, {p}. This land and its waters are precious to the people here. Come to the gym when you're ready.")]),
                            ], hideIf: "ro_gorse", sound: "loop_geyser"),
                            "3": person("Gym fan", "a gym fan", ["Hēmi's Steam types hate Water moves. Stone and Steam moves don't do much to Steam though."]),
                            "4": person("Tourist", "a tourist", ["I came for the mud pools and stayed for the Joyomon. Have you seen a thermal kōura? It glows a bit orange!"]),
                          ],
                          signs: ["Rotorua. Mind the steam, and keep to the paths.", "South: Volcanic Plateau Trail, to Tongariro."],
                          leader: leader(3, "g3", "Hēmi, the Rotorua gym leader", ["Kia ora. Welcome to the Rotorua gym. Let's begin."],
                                         ["The Geyser Badge is yours. Take this Geyser Pebble too. Show it to a Kōura and see what happens.", "Travel safely over the plateau."],
                                         reward: [.give("geyser_pebble", 1)]),
                          gymA: "g3a", gymB: "g3b", guide: ["Hēmi uses Steam types. Water moves are super effective against Steam."], warmth: 0.9))

        town(&m, TownSpec(id: "tongariro", name: "Tongariro", music: "mus_tongariro", amb: "amb_alpine", ground: "snow",
                          north: ("r3", 1), south: ("r4", 0), southNeed: "badge4", southBlocked: "A ranger: The coast trail south is open to Summit Badge holders only.",
                          gymNeed: "rival3_done", gymBlocked: "Tama is leaning on the gym door. He wants to talk to you first. He's on the east side of the village.",
                          npcs: [
                            "1": person("Ranger Pita", "a Department of Conservation ranger", ["Kia ora. These mountains are sacred to the local iwi, Ngāti Tūwharetoa, who gifted them so everyone could share them.",
                                                                                              "Please stay on the tracks and treat the maunga with respect. No Joyomon battles on the summits."]),
                            "2": NPC("Tama", "Tama, waiting by the gym", [
                                Talk(not: ["rival3_done"], [.say("There you are! Four badges is the big one. Let's warm up first."), .battle("rival3"), .set("rival3_done")]),
                                Talk([.say("Go on, Ellie's waiting. She's tough!")]),
                            ], hideIf: "badge4"),
                            "3": person("Gym fan", "a gym fan", ["Ellie's Stone types crumble under Bush, Water and Earth moves."]),
                            "4": person("Skier", "a skier", ["Brr! Put on something warm from your wardrobe before you head out, or you'll feel it."]),
                          ],
                          signs: ["Tongariro. Please respect the maunga.", "South: Kāpiti Coast Trail, to Wellington."],
                          leader: leader(4, "g4", "Ellie, the Tongariro gym leader", ["You made it up the mountain. Now try to move me."],
                                         ["The Summit Badge. You're halfway, {p}. Wellington's next, and they say the Gorse boss is there.", "Stay warm."]),
                          gymA: "g4a", gymB: "g4b", guide: ["Ellie uses Stone types. Bush, Water and Earth moves are super effective. Steam works too."], warmth: 0.2))

        town(&m, TownSpec(id: "wellington", name: "Wellington", music: "mus_wellington", amb: "amb_harbour", ground: "concrete",
                          north: ("r4", 1), south: nil, southNeed: nil, southBlocked: "",
                          gymNeed: "we_gorse", gymBlocked: "The gym's closed. Sam's note says: Down at the waterfront. Gorse trouble.",
                          npcs: [
                            "1": person("Office worker", "an office worker holding an umbrella inside out", ["You can't beat Wellington on a good day. This is not a good day."]),
                            "2": NPC("Victor Thorne", "a tall man in a long coat on the waterfront", [
                                Talk(not: ["we_gorse"], [.say("So you're the trainer who keeps ruining my plans. I'm Victor Thorne."), .battle("victor1"), .set("we_gorse"),
                                                         .say("Enjoy your win. My people are already across the strait. The South Island will be ours."),
                                                         .narrate("Victor boards a fast boat and disappears across the harbour.")]),
                            ], hideIf: "we_gorse"),
                            "3": NPC("Gorse grunt Shane", "a Gorse grunt guarding the wharf", [
                                Talk(not: ["grunt_we"], [.battle("grunt_we"), .set("grunt_we")]),
                                Talk([.say("I'm just standing here. Leave me alone.")]),
                            ], hideIf: "we_gorse"),
                            "4": person("Ferry worker", "a ferry worker", ["The Cook Strait ferry leaves from the terminal here. You'll need a ferry pass. Ask at the clinic travel desk."]),
                          ],
                          signs: ["Wellington, Te Whanganui-a-Tara. Hold on to your hat.", "Ferry to the South Island: ask at the clinic travel desk."],
                          leader: leader(5, "g5", "Sam, the Wellington gym leader", ["Chur for running off the Syndicate! Now hold on tight."],
                                         ["The Gale Badge! And here's a ferry pass from Professor Kingi. Talk to any clinic travel desk to sail to Kaikōura.", "Mind the swell in the strait."],
                                         reward: [.unlock("ferry")]),
                          gymA: "g5a", gymB: "g5b", guide: ["Sam uses Storm types. Earth moves don't feel storms, but Storm can't touch Earth either. Stone and Bush hold up well."], warmth: 0.4))

        town(&m, TownSpec(id: "kaikoura", name: "Kaikōura", music: "mus_kaikoura", amb: "amb_coast", ground: "sand",
                          north: nil, south: ("r5", 0), southNeed: "badge6", southBlocked: "A road worker: The alpine road is only open to Tide Badge holders.",
                          gymNeed: "ka_gorse", gymBlocked: "The gym's empty. A note says: Gone to help the seals on the shore. Mei.",
                          npcs: [
                            "1": person("Whale watcher", "a whale watching guide", ["The seabed drops away into a deep canyon just offshore. That's why the whales and dolphins love it here."]),
                            "2": NPC("Gorse grunt Kev", "a Gorse grunt shooing seals off the rocks", [
                                Talk(not: ["ka_gorse"], [.battle("grunt_ka"), .set("ka_gorse"),
                                                         .line("Mei", "Thank you! Seals need their rest on these rocks. Always keep twenty metres away from them. I'll see you at the gym.")]),
                            ], hideIf: "ka_gorse", sound: "call_kekeno"),
                            "3": person("Gym fan", "a gym fan", ["Mei's Water types don't like Bush or Storm moves."]),
                            "4": person("Crayfish seller", "someone selling crayfish from a caravan", ["Kai kōura means a meal of crayfish. Best on the coast!"]),
                          ],
                          signs: ["Kaikōura. Mountains meet the sea.", "South: Southern Alps Road, to Fiordland."],
                          leader: leader(6, "g6", "Mei, the Kaikōura gym leader", ["The seals say thanks. Now, dive in!"],
                                         ["The Tide Badge. The road south through the Alps is open to you.", "Watch the weather in Fiordland."]),
                          gymA: "g6a", gymB: "g6b", guide: ["Mei uses Water types. Bush and Storm moves are super effective."], warmth: 0.45))

        town(&m, TownSpec(id: "fiordland", name: "Fiordland", music: "mus_fiordland", amb: "amb_fiord", ground: "grass",
                          north: ("r5", 1), south: ("r6", 0), southNeed: nil, southBlocked: "",
                          gymNeed: "grant2_done", gymBlocked: "A sign on the door: Callum has gone up the Fiordland Track after the Gorse Syndicate. Back soon.",
                          npcs: [
                            "1": person("Sandfly victim", "someone scratching a lot", ["The sandflies! Keep moving and they can't land. That's my advice."]),
                            "2": person("Boat skipper", "a boat skipper", ["It rains more than six metres a year in parts of Fiordland. Thousands of waterfalls after a storm!"]),
                            "3": person("Gym fan", "a gym fan", ["Callum's Frost types melt with Volcanic and Steam moves. Stone works too."]),
                            "4": person("Tramper", "a muddy tramper", ["A man in a yellow jacket went up the Fiordland Track with a giant net. Up to no good."]),
                          ],
                          signs: ["Fiordland. Where the mountains drop into the sea.", "South: Fiordland Track."],
                          leader: leader(7, "g7", "Callum, the Fiordland gym leader", ["You freed the great eagle? Then you're worth a proper battle."],
                                         ["The Fiord Badge. One more to go, on Rakiura. You can take the ferry from any clinic travel desk now.", "Dress warm. It's colder still down there."]),
                          gymA: "g7a", gymB: "g7b", guide: ["Callum uses Frost types. Volcanic, Stone and Steam moves are super effective."], warmth: 0.2))

        town(&m, TownSpec(id: "rakiura", name: "Rakiura", music: "mus_rakiura", amb: "amb_rakiura", ground: "grass",
                          north: nil, south: ("r7", 0), southNeed: "badge8", southBlocked: "A ranger: Victor Thorne is somewhere on the track. Only Aurora Badge holders should go after him.",
                          gymNeed: nil, gymBlocked: "",
                          npcs: [
                            "1": person("Local", "an Oban local", ["Fewer than five hundred people live on Rakiura, but heaps of kiwi do. You might even see one on the beach at night."]),
                            "2": NPC("Tama", "Tama, by the beach", [
                                Talk(not: ["victor2_done"], [.say("I heard Victor Thorne is on the Rakiura Track. Get your last badge, then let's stop him!")]),
                                Talk(not: ["rival5_done"], [.say("You stopped Victor! Everyone's talking about it."), .say("So... want to finish what we started back in Aunty's lab?"),
                                                            .battle("rival5"), .set("rival5_done"),
                                                            .say("Aunty's on the phone. She says you're officially a kaitiaki of Aotearoa. And so am I, a bit."),
                                                            .unlock("flight"), .set("game_clear"), .credits]),
                                Talk([.say("Shall we go and find that moa people talk about? It's meant to be in a hidden valley at the bottom of the Rakiura Track.")]),
                            ]),
                            "3": person("Gym fan", "a gym fan", ["Kahurangi's Night types are weak to Song, Critter and Night moves... wait, Night moves are not very effective on Night. Song and Critter then!"]),
                            "4": person("Stargazer", "a stargazer", ["On a clear night you might see the aurora australis, the southern lights. Rakiura means glowing skies."]),
                          ],
                          signs: ["Rakiura, Stewart Island. Glowing skies.", "South: Rakiura Track."],
                          leader: leader(8, "g8", "Kahurangi, the Rakiura gym leader", ["Kia ora, {p}. The last badge. Let's make it a good one."],
                                         ["The Aurora Badge. All eight! Victor Thorne is on the Rakiura Track, south of town. Go carefully.", "The night is yours."]),
                          gymA: "g8a", gymB: "g8b", guide: ["Kahurangi uses Night types. Song and Critter moves are super effective."], warmth: 0.25))
        buildNewRoads(&m)
        buildV12(&m)
        buildV13(&m)
        Regional.addEncounters(&m)
        Interiors.build(&m)
        WhangareiHospital.build(&m)
        KingdomHalls.build(&m)
        // One reusable interior for houses, landmark buildings, parks and marae without
        // their own map (Buildings.swift re-dresses it per building, so memory stays flat).
        let visit = GameMap(id: "building_visit", name: "Inside a building",
                            // The square inside the door (north of E) must stay clear floor:
                            // a table there left the player standing on the door itself.
                            rows: ["###########", "#LK#..JJ..#", "#tt#......#", "##t#..1...#",
                                   "#..G...R..#", "#OO...A.Z2#", "#####E#####"],
                            ground: "wood", indoor: true, music: "mus_whangarei_city",
                            ambience: "amb_indoor", town: nil, region: "whangarei")
        visit.warps = [Warp("whangarei", 0, "the way out")]
        visit.intro = "Inside a building. The way out is behind you."
        m[visit.id] = visit
        // 1.4.19: Charlie's bedroom through the Reality Portal in every clinic.
        let bedroom = RealityPortal.bedroomMap()
        m[bedroom.id] = bedroom
        return m
    }
}
