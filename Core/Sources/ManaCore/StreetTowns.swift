// SPDX-License-Identifier: GPL-2.0-or-later
// Version 1.1: real-street towns. Whangārei city centre, Raumanga Valley Road and the Whangārei Trading Centre at
// 7 Totara Place, plus nine new towns: Taupō, Waitahanui, Taihape, Mangaweka, Ōpunake, Te Puke, Tauranga, Nelson
// and Christchurch. Street names, layouts and landmarks come from OpenStreetMap (data/towns/*.json, ODbL); every
// character, line of dialogue and battle here is original.
import Foundation

public enum NewRoads {
    /// The nine towns on the Tour Card, in suggested order.
    public static let tourTowns = ["taupo", "waitahanui", "tepuke", "tauranga", "taihape", "mangaweka", "opunake", "nelson", "christchurch"]
    /// Coach hubs: a new town appears on the coach timetable once you've visited its hub (and earned the coach pass).
    public static let hubs: [String: String] = ["taupo": "rotorua", "waitahanui": "rotorua", "tepuke": "rotorua", "tauranga": "rotorua",
                                                "taihape": "tongariro", "mangaweka": "tongariro", "opunake": "tongariro",
                                                "nelson": "kaikoura", "christchurch": "kaikoura",
                                                "bulls": "tongariro", "manurewa": "auckland"]
    /// Towns with an airport, for flights. The original eight towns keep their flights.
    public static let noAirport: Set<String> = ["waitahanui", "taihape", "mangaweka", "opunake", "tepuke", "bulls", "manurewa"]
    public static let coachHours: [String: Int] = ["waitahanui": 3, "mangaweka": 3, "taihape": 3, "bulls": 4, "manurewa": 1]

    public struct TradeOffer {
        public let flag: String
        public let wants: [String]       // any of these species
        public let gives: String
        public let trader: String
        public let nickname: String
    }
    public static let trades: [TradeOffer] = [
        TradeOffer(flag: "trade_1", wants: ["wekachick", "weka"], gives: "kokakojuv", trader: "Ngaio", nickname: "Waiata"),
        TradeOffer(flag: "trade_2", wants: ["piwakawakachick", "piwakawaka"], gives: "kotarechick", trader: "Ngaio", nickname: "Kōwhai"),
        TradeOffer(flag: "trade_3", wants: ["huhugrub", "huhu"], gives: "titichick", trader: "Ngaio", nickname: "Moana"),
        TradeOffer(flag: "trade_4", wants: ["kererusquab", "kereru"], gives: "kakafledge", trader: "Ngaio", nickname: "Rangi"),
        TradeOffer(flag: "trade_5", wants: ["weta", "wetapunga"], gives: "kekenopup", trader: "Ngaio", nickname: "Pēpi"),
    ]
}

extension World {
    static func streetMap(_ m: inout [String: GameMap], _ id: String, town: String, music: String, amb: String, ground: String = "concrete",
                          indoor: Bool = false, enc: [Enc] = [], water: [Enc] = [], warmth: Double = 0.5,
                          route: [String: (String, Int)] = [:], need: [String: (String, String)] = [:]) -> GameMap {
        let st = StreetData.towns[id]!
        let g = make(id, st.name, ground: ground, indoor: indoor, music: music, amb: amb, town: town, region: town)
        g.streetTown = st
        g.warps = st.doors.map { d in
            let (to, idx) = route[d.to] ?? ("\(id)_\(d.to)", 0)
            let n = need[d.to]
            return Warp(to, idx, d.name, need: n?.0, blocked: n?.1 ?? "")
        }
        g.encounters = enc
        g.waterEnc = water
        g.warmth = warmth
        m[id] = g
        return g
    }

    static func doorIndex(_ id: String, _ role: String) -> Int {
        StreetData.towns[id]!.doors.firstIndex { $0.to == role } ?? 0
    }

    /// The clinic, dairy and café behind a street town's doors (and its Champion Arena, if it has one).
    static func smallInteriors(_ m: inout [String: GameMap], _ id: String, town: String, name: String, music: String) {
        let c = make("\(id)_clinic", "\(name) Joyomon Clinic", ground: "tile", indoor: true, music: "mus_clinic", amb: "amb_indoor", town: town, region: town)
        c.warps = [Warp(id, doorIndex(id, "clinic"), "the door out to \(name)")]
        c.npcs["1"] = NPC("Travel desk", "the travel desk, for the coach, ferry and flights", [Talk([.travel])])
        m[c.id] = c
        let d = make("\(id)_dairy", "\(name) Dairy", ground: "wood", indoor: true, music: music, amb: "amb_indoor", town: town, region: town)
        d.warps = [Warp(id, doorIndex(id, "dairy"), "the door out to \(name)")]
        d.npcs["1"] = NPC("Shopkeeper", "the dairy owner", [Talk([.say("Kia ora! Pies are hot, drinks are cold. What can I get you?"), .shop("dairy")])])
        m[d.id] = d
        let f = make("\(id)_cafe", "\(name) Café", ground: "wood", indoor: true, music: music, amb: "amb_cafe", town: town, region: town)
        f.warps = [Warp(id, doorIndex(id, "cafe"), "the door out to \(name)")]
        f.npcs["1"] = NPC("Barista", "the barista", [Talk([.say("Kia ora! Coffee, kai, or something sweet?"), .shop("cafe")])])
        m[f.id] = f
    }

    static func arena(_ m: inout [String: GameMap], _ id: String, name: String, cup: String, cupName: String, leader: String, a: String, b: String, guide: String) {
        let g = make("\(id)_gym", "\(name) Champion Arena", ground: "wood", indoor: true, music: "mus_gym", amb: "amb_gym", town: id, region: id)
        g.warps = [Warp(id, doorIndex(id, "gym"), "the door out to \(name)")]
        let t = Trainers.byId[leader]!
        g.npcs["1"] = NPC(t.name, "\(t.name), the \(cupName) champion", [
            Talk(not: [cup], [.say("Kia ora, {p}. They say you saved the whole country. Let's see if you can win the \(cupName)."), .battle(leader), .set(cup),
                              .sound("jin_badge"), .say("The \(cupName) is yours! Take this, too."), .give("aurora_shard", 1), .money(5000)]),
            Talk([.say("Champion of the \(cupName)! Come back any time for a friendly rematch.")]),
        ])
        g.npcs["2"] = trainerNPC(a, "an arena trainer")
        g.npcs["3"] = trainerNPC(b, "an arena trainer")
        g.npcs["4"] = person("Arena guide", "the arena guide", [guide])
        m[g.id] = g
    }

    static func guide(_ town: String, _ name: String, _ what: String, _ lines: [String]) -> NPC {
        NPC(name, what, [
            Talk(need: ["tour_card"], not: ["stamp_\(town)"], lines.map { .say($0) } + [.stamp(town)]),
            Talk(not: ["tour_card"], lines.map { .say($0) } + [.say("If you ever get a Tour Card from Professor Kingi, come back and I'll stamp it for you.")]),
            Talk([.say(lines.last ?? "Kia ora!")]),
        ])
    }

    static func buildNewRoads(_ m: inout [String: GameMap]) {
        // MARK: Whangārei city centre
        let city = streetMap(&m, "whangarei_city", town: "whangarei", music: "mus_whangarei_city", amb: "amb_city",
                             enc: [Enc("piwakawakachick", 3, 5, 12), Enc("wekachick", 3, 5, 10), Enc("huhugrub", 2, 4, 8), Enc("kererusquab", 3, 5, 6), Enc("ruruowlet", 3, 5, 6, time: 2)],
                             water: [Enc("tunaelver", 3, 6)], warmth: 0.7,
                             route: ["whangarei": ("whangarei", 6), "raumanga": ("raumanga", doorIndex("raumanga", "whangarei_city"))])
        city.npcs["1"] = NPC("Shopper", "a shopper with a trolley outside PAK'nSAVE", [Talk([
            .say("Kia ora! PAK'nSAVE is right here on Bank Street. Big yellow sign, you can't miss it."),
            .say("NorthAble is up on John Street, and Okara Shopping Centre is down on Port Road, past the Town Basin.")])])
        city.npcs["2"] = NPC("Busker Manaia", "a busker with a guitar on Dent Street", [Talk([
            .say("Chur! I play down by the Town Basin most days. The clock museum's just along there."),
            .say("Heading to the Trading Centre? Go south on State Highway 1 to Otaika Road, then up Raumanga Valley Road. Count the speed bumps!")])],
            sound: "call_tui")
        city.npcs["3"] = NPC("Okara local", "a local waiting for the bus on Port Road", [Talk([
            .say("Okara Shopping Centre has everything. I come here for my groceries and my lunch."),
            .say("Press the left and right brackets to pick a street or a place, then G to walk there. Handy when the streets get busy.")])])
        smallInteriors(&m, "whangarei_city", town: "whangarei", name: "Whangārei city centre", music: "mus_whangarei_city")

        // MARK: Raumanga Valley Road and 7 Totara Place
        let rau = streetMap(&m, "raumanga", town: "whangarei", music: "mus_whangarei_city", amb: "amb_suburb",
                            enc: [Enc("piwakawakachick", 3, 6, 10), Enc("kererusquab", 4, 6, 8), Enc("mokobaby", 4, 6, 6), Enc("ruruowlet", 4, 6, 8, time: 2), Enc("kiwipi", 4, 6, 1, time: 2)],
                            warmth: 0.7,
                            route: ["whangarei_city": ("whangarei_city", doorIndex("whangarei_city", "raumanga")), "totara7_garage": ("totara7_garage", doorIndex("totara7_garage", "raumanga"))])
        _ = rau
        let gar = streetMap(&m, "totara7_garage", town: "whangarei", music: "mus_trading", amb: "amb_garage", ground: "concrete", indoor: true,
                            route: ["raumanga": ("raumanga", doorIndex("raumanga", "totara7_garage")), "trading_centre": ("trading_centre", doorIndex("trading_centre", "totara7_garage"))])
        _ = gar
        let tc = streetMap(&m, "trading_centre", town: "whangarei", music: "mus_trading", amb: "amb_indoor", ground: "carpet", indoor: true,
                           route: ["totara7_garage": ("totara7_garage", doorIndex("totara7_garage", "trading_centre"))])
        tc.npcs["1"] = NPC("Ngaio", "Ngaio, the trade broker", [
            Talk(not: ["met_ngaio"], [.say("Nau mai, haere mai! Welcome to the Whangārei Trading Centre. You found us: up Raumanga Valley Road, over all seven speed bumps, down the long driveway and up the ramp."),
                                      .say("Trainers from all over Northland swap Joyomon here. I've got friends who want to trade. Have a look."), .set("met_ngaio"), .trade]),
            Talk([.say("Kia ora, {p}! Fancy a trade?"), .trade]),
        ])
        tc.npcs["2"] = NPC("Swap-shop counter", "the swap shop counter", [Talk([.say("Kia ora! Pods, kai for your Joyomon and a few rare bits. Have a browse."), .shop("trading")])])
        tc.npcs["3"] = NPC("Uncle Rewi", "Uncle Rewi, who runs the Trading Centre", [Talk([
            .say("Kia ora, {p}. Mind that metal step at the bottom of the ramp, it catches everyone the first time."),
            .say("We built the ramp so everyone can get in, wheels or feet. The back door's always open to traders."),
            .say("There's a toilet and a basin down the hall, and a storage terminal by the window. NorthAble is next door in the same building, over the speed bump in the floor — ask them about Lynkz, the day programme for young disabled people, from the game menu. Make yourself at home.")])])

        // MARK: Taupō
        let tp = streetMap(&m, "taupo", town: "taupo", music: "mus_plateau", amb: "amb_lake",
                           enc: [Enc("pukeko", 18, 22, 8), Enc("kakafledge", 18, 21, 7), Enc("hihi", 19, 22, 5), Enc("karereaeyas", 18, 21, 4), Enc("pekapeka", 19, 22, 6, time: 2)],
                           water: [Enc("tuna", 18, 23, 8), Enc("kourajuv", 17, 20, 8), Enc("whioduckling", 18, 21, 4)], warmth: 0.6)
        tp.npcs["1"] = guide("taupo", "Hemi Tūwhare", "Hemi, the guide at the visitor centre on Tongariro Street", [
            "Kia ora! Welcome to Taupō, on the shore of Taupō-nui-a-Tia, the biggest lake in Aotearoa.",
            "The Waikato River starts its long journey to the sea right here. Huka Falls is just up the river, and on a clear day you can see Ruapehu, Ngāuruhoe and Tongariro across the water."])
        tp.npcs["2"] = trainerNPC("t_taupo", "a kayaker on Lake Terrace")
        tp.npcs["3"] = person("Hot pools fan", "a man in a towel on Spa Road", ["The hot streams up Spa Road are lovely. Just don't put your head under: the water can carry nasties.", "Taupō's lake was made by a huge eruption, long ago. Hard to believe when it's this calm."])
        smallInteriors(&m, "taupo", town: "taupo", name: "Taupō", music: "mus_plateau")

        // MARK: Waitahanui
        let wt = streetMap(&m, "waitahanui", town: "waitahanui", music: "mus_plateau", amb: "amb_lake",
                           enc: [Enc("whioduckling", 18, 21, 6), Enc("kotarechick", 17, 20, 8), Enc("tuifledge", 17, 20, 8), Enc("ruru", 19, 22, 6, time: 2)],
                           water: [Enc("tuna", 19, 24, 10), Enc("koura", 19, 23, 6), Enc("tunaelver", 17, 20, 8)], warmth: 0.55)
        wt.npcs["1"] = guide("waitahanui", "Aunty Kiri", "Aunty Kiri, sitting on her front step by the highway", [
            "Kia ora, moko. Welcome to Waitahanui, on the eastern shore of the lake.",
            "In the season, the anglers stand shoulder to shoulder at the river mouth. We call it the picket fence. Tutetawhā Marae is just up the road."])
        wt.npcs["2"] = trainerNPC("t_waitahanui", "an angler on Mill Road")
        wt.npcs["3"] = person("Kid on a bike", "a kid on a bike on Hurae Road", ["I saw a tuna as long as my leg in the river! Water Joyomon love it here.", "Wade into the lake shallows to find them. Hold the arrow to keep going."])
        smallInteriors(&m, "waitahanui", town: "waitahanui", name: "Waitahanui", music: "mus_plateau")

        // MARK: Te Puke
        let tk = streetMap(&m, "tepuke", town: "tepuke", music: "mus_bayofplenty", amb: "amb_town",
                           enc: [Enc("huhugrub", 18, 21, 8), Enc("huhu", 20, 23, 5), Enc("hihifledge", 18, 21, 8), Enc("kakafledge", 19, 22, 6), Enc("katipo", 20, 22, 4)], warmth: 0.75)
        tk.npcs["1"] = guide("tepuke", "Priya Singh", "Priya, an orchard manager on Jellicoe Street", [
            "Kia ora, welcome to Te Puke, the Kiwifruit Capital of the World!",
            "The orchards stretch for miles out along No 1 Road. Kiwifruit came from China as a fruit called the Chinese gooseberry, but Te Puke made it famous."])
        tk.npcs["2"] = trainerNPC("t_tepuke", "an orchardist on Boucher Avenue")
        tk.npcs["3"] = person("Picker", "a fruit picker with a bin on No 1 Road", ["Picking season's busy. Huhu beetles buzz around the shelter belts at night.", "Grab a pie from the dairy before you go. You'll need the energy."])
        smallInteriors(&m, "tepuke", town: "tepuke", name: "Te Puke", music: "mus_bayofplenty")

        // MARK: Tauranga
        let tg = streetMap(&m, "tauranga", town: "tauranga", music: "mus_bayofplenty", amb: "amb_coast",
                           enc: [Enc("titichick", 22, 25, 8), Enc("kotare", 22, 26, 6), Enc("kererusquab", 20, 23, 6), Enc("tui", 23, 26, 5)],
                           water: [Enc("korora", 23, 27, 8), Enc("kekenopup", 22, 25, 6), Enc("toroachick", 22, 25, 4), Enc("tupoupoucalf", 21, 24, 3)], warmth: 0.7,
                           need: ["gym": ("game_clear", "The Champion Arena is for champions only. Come back when you've finished your journey through Aotearoa.")])
        tg.npcs["1"] = guide("tauranga", "Wiremu", "Wiremu, a harbour guide on Devonport Road", [
            "Kia ora! Welcome to Tauranga. Walk down to The Strand and look across the harbour: that's Mauao, the mountain at the harbour entrance.",
            "Climb Mauao one day. Keep to the tracks and respect the maunga, it's a special place to tangata whenua."])
        tg.npcs["2"] = trainerNPC("t_tauranga", "a sailor on The Strand")
        tg.npcs["3"] = person("Book lover", "a book lover on Elizabeth Street", ["Have you seen the bronze dogs from the Hairy Maclary books? They're down by the waterfront. Kids love them.", "Big murals on the city walls too. Look up as you walk!"])
        smallInteriors(&m, "tauranga", town: "tauranga", name: "Tauranga", music: "mus_bayofplenty")
        arena(&m, "tauranga", name: "Tauranga", cup: "cup_tauranga", cupName: "Mauao Cup", leader: "cup1", a: "cup1a", b: "cup1b",
              guide: "Moana uses sea and sky Joyomon. Storm moves hit Water and Sky hard. Bring healing: the Mauao Cup is the real deal.")

        // MARK: Taihape
        let th = streetMap(&m, "taihape", town: "taihape", music: "mus_rangitikei", amb: "amb_town",
                           enc: [Enc("weka", 22, 25, 8), Enc("pukeko", 22, 25, 6), Enc("keajuv", 22, 25, 5), Enc("kererusquab", 21, 24, 6), Enc("ruruowlet", 21, 24, 6, time: 2)], warmth: 0.4)
        th.npcs["1"] = guide("taihape", "Bev Kingi", "Bev, in gumboots, on Hautapu Street", [
            "Kia ora! Welcome to Taihape, the Gumboot Capital of the World. That giant gumboot is made of corrugated iron.",
            "Every year we hold Gumboot Day, with a gumboot-throwing contest. My record is thirty-eight metres. Don't tell my cousin Professor Kingi, she reckons she can beat it."])
        th.npcs["2"] = trainerNPC("t_taihape", "a farmer on Mataroa Road")
        th.npcs["3"] = person("Train spotter", "a train spotter on Kuku Street", ["Taihape was a big railway town once. The main trunk line still runs through the valley.", "It gets cold up here in winter. Wear something warm from your wardrobe."])
        smallInteriors(&m, "taihape", town: "taihape", name: "Taihape", music: "mus_rangitikei")

        // MARK: Mangaweka
        let mw = streetMap(&m, "mangaweka", town: "mangaweka", music: "mus_rangitikei", amb: "amb_river",
                           enc: [Enc("whioduckling", 22, 25, 7), Enc("karereaeyas", 22, 25, 5), Enc("kotarechick", 21, 24, 7), Enc("pekapekapup", 22, 25, 6, time: 2)],
                           water: [Enc("whio", 24, 27, 4), Enc("tuna", 23, 26, 6)], warmth: 0.45)
        mw.npcs["1"] = guide("mangaweka", "Dougal", "Dougal, the rafting guide on Broadway", [
            "Gidday! Welcome to Mangaweka, a wee village above the Rangitīkei River.",
            "The white cliffs along the river are papa, soft mudstone. We take rafts down through the gorges. And yes, that's a real DC-3 aeroplane by the highway."])
        mw.npcs["2"] = trainerNPC("t_mangaweka", "a river rafter on State Highway 1")
        mw.npcs["3"] = person("Village kid", "a kid on Kawakawa Street", ["Our village is tiny, but everyone driving State Highway 1 stops to look at the plane.", "Whio live in the fast water below the cliffs. They whistle, listen!"])
        smallInteriors(&m, "mangaweka", town: "mangaweka", name: "Mangaweka", music: "mus_rangitikei")

        // MARK: Ōpunake
        let op = streetMap(&m, "opunake", town: "opunake", music: "mus_taranaki", amb: "amb_coast",
                           enc: [Enc("titichick", 24, 27, 7), Enc("weka", 24, 27, 6), Enc("kotare", 25, 28, 5), Enc("kororachick", 23, 26, 6, time: 2)],
                           water: [Enc("korora", 25, 29, 7), Enc("kekeno", 26, 29, 5), Enc("tupoupoucalf", 24, 27, 4)], warmth: 0.55)
        op.npcs["1"] = guide("opunake", "Tania", "Tania, a surf instructor on Tasman Street", [
            "Kia ora, welcome to Ōpunake on the Surf Highway! The beach is down Beach Road, sheltered and perfect for learners.",
            "Look inland on a clear day: Taranaki Maunga stands right behind the town. The Taranaki iwi history boards by the beach are worth a read."])
        op.npcs["2"] = trainerNPC("t_opunake", "a surfer on Beach Road")
        op.npcs["3"] = person("Runner", "a runner stretching on King Street", ["Peter Snell, the Olympic champion, was born right here in Ōpunake. There's a statue of him.", "I run the beach every morning. The kororā come ashore at dusk."])
        smallInteriors(&m, "opunake", town: "opunake", name: "Ōpunake", music: "mus_taranaki")

        // MARK: Nelson
        let ne = streetMap(&m, "nelson", town: "nelson", music: "mus_nelson", amb: "amb_town",
                           enc: [Enc("kereru", 34, 37, 7), Enc("kaka", 35, 38, 5), Enc("tui", 34, 37, 7), Enc("kokakojuv", 33, 36, 4), Enc("weta", 34, 37, 6)], warmth: 0.65)
        ne.npcs["1"] = guide("nelson", "Sione", "Sione, a street artist on Trafalgar Street", [
            "Mālō e lelei, and kia ora! Welcome to Nelson, Whakatū, the sunniest city around.",
            "Walk to the top of Trafalgar Street and climb the Church Steps to the cathedral. Then head up the hill in the Botanical Reserve to the Centre of New Zealand monument."])
        ne.npcs["2"] = trainerNPC("t_nelson", "a tramper on Halifax Street")
        ne.npcs["3"] = person("Market stallholder", "a stallholder on Collingwood Street", ["Saturday market is the best: fresh fruit, crafts and the smell of good coffee.", "The Abel Tasman track starts not far from here. Kākā love the bush out there."])
        smallInteriors(&m, "nelson", town: "nelson", name: "Nelson", music: "mus_nelson")

        // MARK: Christchurch
        let cc = streetMap(&m, "christchurch", town: "christchurch", music: "mus_christchurch", amb: "amb_city",
                           enc: [Enc("piwakawaka", 36, 39, 8), Enc("kotukuchick", 35, 38, 4), Enc("kereru", 36, 39, 6), Enc("pukeko", 36, 39, 6), Enc("ruru", 37, 40, 6, time: 2)],
                           water: [Enc("whio", 37, 40, 4), Enc("tuna", 36, 40, 8), Enc("kotuku", 38, 41, 2)], warmth: 0.45,
                           need: ["gym": ("game_clear", "The Champion Arena is for champions only. Come back when you've finished your journey through Aotearoa.")])
        cc.npcs["1"] = guide("christchurch", "Josh", "Josh, an i-SITE guide on Colombo Street", [
            "Kia ora, welcome to Christchurch, Ōtautahi! The city has rebuilt so much since the earthquakes.",
            "Take a punt on the Avon River, Ōtākaro, from the Antigua Boat Sheds, then wander through the Botanic Gardens. The earthquake memorial by the river is a quiet place to remember."])
        cc.npcs["2"] = trainerNPC("t_christchurch", "a punter in a straw hat on Cambridge Terrace")
        cc.npcs["3"] = NPC("Kev Thistle", "a man in a yellow jacket, muttering on Hereford Street", [
            Talk(not: ["stamps_done"], [.say("What are you looking at? I'm just... admiring the trams. Move along.")]),
            Talk(need: ["stamps_done"], not: ["thistle_done"], [
                .say("You've been all over the country with that Tour Card, haven't you? Following me."),
                .say("Victor's gone, but the Gorse Syndicate never really dies. Like gorse, we grow back. And Christchurch has lovely open ground."),
                .battle("thistle"), .set("thistle_done"),
                .narrate("Kev drops a bag of gorse seeds. A ranger arrives and takes it away, and Kev with it."),
                .line("Ranger Aroha", "{p}! I came down from Northland to help. That's the last of them, I promise. Thank you, kaitiaki."),
                .give("aurora_shard", 1), .money(10000), .sound("jin_badge"),
                .line("Ranger Aroha", "Professor Kingi wants to hear all about your trip. Ring her, or pop in next time you're home.")]),
            Talk([.say("I'm going straight now. Planting natives. Honest.")]),
        ], hideIf: nil, sound: nil)
        smallInteriors(&m, "christchurch", town: "christchurch", name: "Christchurch", music: "mus_christchurch")
        arena(&m, "christchurch", name: "Christchurch", cup: "cup_christchurch", cupName: "Ōtautahi Cup", leader: "cup2", a: "cup2a", b: "cup2b",
              guide: "Harriet uses the toughest Joyomon of the Southern Alps. Volcanic and Steam moves melt Frost; Stone moves knock down Sky.")
    }
}

extension GameApp {
    // MARK: Tour Card stamps
    func giveStamp(_ town: String, _ k: @escaping () -> Void) {
        d.flags.insert("stamp_\(town)")
        let have = NewRoads.tourTowns.filter { d.flags.contains("stamp_\($0)") }.count
        sfx("item_get"); haptic("item")
        var text = "Your Tour Card is stamped for \(Story.townName(town)). That's \(have) of \(NewRoads.tourTowns.count)."
        if have == NewRoads.tourTowns.count {
            d.flags.insert("stamps_done")
            text += " Your Tour Card is full! Someone in a yellow jacket was seen in Christchurch, on Hereford Street..."
        } else {
            let left = NewRoads.tourTowns.filter { !d.flags.contains("stamp_\($0)") }.map { Story.townName($0) }
            text += " Still to visit: \(joinAnd(left))."
        }
        say(extremeBeat(text), true)
        save()
        after(2.0, k)
    }

    // MARK: Trading Centre
    public func openTrades(then: @escaping () -> Void = {}) {
        let m = menu("Trades", [], intro: "Ngaio's friends want to swap. Choose a trade, then which Joyomon to send.", onBack: { [unowned self] in self.popQuiet(); then() })
        m.builder = { [unowned self] in
            NewRoads.trades.map { o in
                let want = joinOr(o.wants.map { Dex.get($0).name })
                let give = Dex.get(o.gives)
                if self.d.flags.contains(o.flag) {
                    return MenuItem("Done: \(want) for \(give.name).", { [unowned self] in self.say("You've already made that trade. Thanks!", true) })
                }
                return MenuItem(label: { "Send a \(want), get a \(give.name), the \(give.english)." }, { [unowned self] in self.chooseTradeMon(o) },
                                info: { [unowned self] in self.sfx(give.callKey); return give.note })
            }
        }
        push(m)
    }

    func chooseTradeMon(_ o: NewRoads.TradeOffer) {
        let picks = d.team.enumerated().filter { o.wants.contains($0.element.species) }
        if picks.isEmpty {
            say("You don't have a \(joinOr(o.wants.map { Dex.get($0).name })) in your team. Catch one, or take it out of storage, then come back.", true)
            return
        }
        let m = menu("Which Joyomon will you send?", picks.map { (i, c) in
            MenuItem("\(c.name), level \(c.level)", { [unowned self] in
                self.ask("Trade \(c.name) for a \(Dex.get(o.gives).name)? \(c.name) will go to a good home.") { yes in
                    guard yes else { self.resumeTop(); return }
                    self.popQuiet()
                    self.doTrade(o, index: i)
                }
            })
        })
        push(m)
    }

    func doTrade(_ o: NewRoads.TradeOffer, index: Int) {
        guard index < d.team.count else { return }
        let old = d.team.remove(at: index)
        let c = Creature(species: o.gives, level: max(5, old.level), rng: &rng)
        c.metAt = "the Whangārei Trading Centre, a trade with \(o.trader)"
        c.nickname = o.nickname
        c.bond = 40
        d.flags.insert(o.flag)
        sfx("trade_done"); haptic("trade")
        say("You send \(old.name) off with a pat. In return, here comes \(o.nickname), a \(c.sp.name)!", true)
        d.seen.insert(c.species); d.caught.insert(c.species)
        if d.team.count < 6 { d.team.insert(c, at: min(index, d.team.count)) } else { d.box.append(c) }
        save()
        after(2.0) { [unowned self] in
            self.say("\(c.name) joined your team.", true)
            self.resumeTop()
        }
    }
}

func joinOr(_ xs: [String]) -> String {
    if xs.count <= 1 { return xs.first ?? "" }
    return xs.dropLast().joined(separator: ", ") + " or " + xs.last!
}
