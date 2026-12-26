// SPDX-License-Identifier: GPL-2.0-or-later
// Kingdom Halls modelled realistically: street frontage, sign, gate and
// fence, driveway, car park with accessible parks, footpath and ramp,
// foyer, auditorium, platform, literature counter, library, mothers'
// room, toilets, cleaning cupboard, kitchenette, noticeboard, sound and
// AV desk, exits and gardens. Placement is OSM-style modelling; real
// street/building names already in game are (c) OpenStreetMap
// contributors, ODbL 1.0. No Google Maps data. Maunu Kingdom Hall
// Armstrong Avenue gate/door/alarm keypads are preserved exactly in
// MaunuGate.swift and untouched here.
import Foundation

public enum KingdomHalls {
    public static let rooms = [
        "foyer with noticeboard", "auditorium with rows of chairs", "platform",
        "literature counter", "library", "mothers' room", "accessible toilets",
        "cleaning cupboard", "kitchenette", "sound and AV desk", "fire exits", "gardens",
    ]

    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "kingdom_hall_song", desc: "Kingdom Hall meeting song, piano and voices. Generated unless you supply kingdom_hall_song.wav", loops: false, ext: "wav"),
        SoundRow(key: "kingdom_hall_chairs", desc: "Rows of chairs, people settling in the auditorium. Generated unless you supply kingdom_hall_chairs.wav", loops: false, ext: "wav"),
        SoundRow(key: "albatross_call", desc: "Friendly albatross calling. Generated unless you supply albatross_call.wav", loops: false, ext: "wav"),
        SoundRow(key: "albatross_wingbeats", desc: "Albatross wingbeats. Generated unless you supply albatross_wingbeats.wav", loops: true, ext: "wav"),
        SoundRow(key: "albatross_wind", desc: "Wind over albatross wings in flight. Generated unless you supply albatross_wind.wav", loops: true, ext: "wav"),
        SoundRow(key: "albatross_land", desc: "Albatross landing, feet skimming grass. Generated unless you supply albatross_land.wav", loops: false, ext: "wav"),
        SoundRow(key: "scales_beep", desc: "Talking scales beep. Generated unless you supply scales_beep.wav", loops: false, ext: "wav"),
        SoundRow(key: "scales_settle", desc: "Numbers settling on talking scales. Generated unless you supply scales_settle.wav", loops: false, ext: "wav"),
    ]

    static func hallInterior(id: String, name: String, town: String) -> GameMap {
        let rows = [
            "#####################",
            "#...#.......#...#...#",
            "#.1.#..OOO..#.2.#.3.#",
            "#...#..OOO..#...#...#",
            "##.###.###.###.###.##",
            "#...................#",
            "#.Z...G...R...K...L.#",
            "##########E##########",
        ]
        let map = GameMap(id: id, name: name, rows: rows, ground: "carpet", indoor: true,
                          music: "mus_home", ambience: "amb_indoor", town: town, region: "whangarei")
        map.intro = "\(name). Foyer with noticeboard, auditorium with rows of chairs facing the platform, literature counter, library, mothers' room, accessible toilets, cleaning cupboard, kitchenette, sound and AV desk, fire exits and gardens outside. Attendants greet you at the door and will find you a seat."
        map.signs = [rooms.joined(separator: ". ")]
        map.fixtures = [
            "Z": ("the literature counter", "The literature counter: magazines, books and tracts, with large-print and audio options an attendant reads aloud."),
            "G": ("the noticeboard", "The noticeboard: meeting times, ministry arrangements, cleaning roster and announcements, read aloud for you."),
            "R": ("the sound and AV desk", "The sound and AV desk: microphones, hearing loop, song lyrics and video controls, explained by the brother on sound."),
            "K": ("the kitchenette", "The kitchenette: urn, cups and biscuits for after the meeting."),
            "L": ("the accessible toilet", "Accessible toilet with grab rails and room to turn."),
            "O": ("rows of auditorium chairs", "Rows of chairs facing the platform. You sit, and the chair beside you is saved for your Joyomon."),
        ]
        map.npcs = [
            "1": NPC("Attendant Wiremu", "Attendant Wiremu at the Kingdom Hall door",
                     [Talk([.say("Kia ora, welcome to the Kingdom Hall. Step-free entrance, hearing loop, large-print songbooks, quiet mothers' room, and I will find you a seat and guide you anywhere. Support person and guide dog welcome.")])]),
            "2": NPC("Sister Aroha", "Sister Aroha in the auditorium",
                     [Talk([.say("Lovely to see you. Sit with me; I will describe the platform, the songs and who is speaking, and save your Joyomon the aisle seat.")])]),
            "3": NPC("Brother Hemi", "Brother Hemi by the literature counter",
                     [Talk([.say("After the meeting there is ministry arranged, cleaning if you would like to help, and a cup of tea in the kitchenette. No pressure at all.")])]),
        ]
        return map
    }

    static func kerikeriMap() -> GameMap {
        let rows = [
            "#########################",
            "#hhhh..rrrrrrrr..hhhhhhh#",
            "#hhhh..r......r..hhhhhhh#",
            "#..D...r..cc..r....Y....#",
            "#......r..cc..r.........#",
            "#.ppppprrrrrrrrppppppp..#",
            "#.p...................p.#",
            "rrrrrrrrrrrkrrrrrrrrrrrrr",
        ]
        let map = GameMap(id: "kerikeri_waipapa", name: "Kerikeri and Waipapa, Kerikeri Road",
                          rows: rows, ground: "concrete", indoor: false, music: "mus_whangarei",
                          ambience: "amb_town", town: "kerikeri", region: "whangarei")
        map.intro = "Kerikeri and Waipapa, up north. Kerikeri Road main street with shops, footpaths, kerb crossings and tactile paving; traffic lights only at the main arterial junction, give-way signs on quiet streets. Waipapa Kingdom Hall fronts the street with sign, gate and fence, driveway, car park with accessible parks, footpath and ramp to the foyer, gardens around it."
        map.warps = [Warp("waipapa_kingdom_hall", 0, "Waipapa Kingdom Hall entrance, ramp to the foyer")]
        map.signs = ["Waipapa Kingdom Hall. Kerikeri Road shops. Albatross landing green beside the hall."]
        map.notes = [
            StreetNote(12, 7, "Kerikeri Road, main street. Traffic lights at the main arterial junction with pedestrian push-buttons, tactile paving, locator tick and walk beeps; quiet side streets have give-way signs and zebra crossings.", "svc_traffic_locator_tick", "kerb"),
            StreetNote(4, 5, "Waipapa Kingdom Hall gate and sign. Driveway and car park with accessible parks to one side, footpath and ramp to the foyer, gardens in front.", "kingdom_hall_chairs", "street"),
        ]
        return map
    }

    public static func build(_ maps: inout [String: GameMap]) {
        let kerikeri = kerikeriMap()
        maps[kerikeri.id] = kerikeri
        let waipapa = hallInterior(id: "waipapa_kingdom_hall", name: "Waipapa Kingdom Hall, Kerikeri", town: "kerikeri")
        waipapa.warps = [Warp("kerikeri_waipapa", 0, "the foyer door, ramp out to Waipapa Kingdom Hall gate and Kerikeri Road")]
        maps[waipapa.id] = waipapa
        let generic = hallInterior(id: "kingdom_hall_interior", name: "Kingdom Hall", town: "whangarei")
        generic.warps = [Warp("whangarei", 0, "the way out")]
        maps[generic.id] = generic
    }

    public static func meetingPlan(hall: String, intensity: String = "graphic") -> DailyLife.Plan {
        // Per-stage concrete detail: Ultra adds the room around that
        // moment, Extreme adds the next layer of the same moment.
        // No shared tail repeated down the meeting, and worship stays
        // dignified and tender at every intensity.
        let ultraDetail: [String: String] = [
            "Arriving": "Carpet hush replaces street noise, garden air and warm foyer air meet at the door, and the sign is read aloud.",
            "Greeting": "Handshakes, names remembered, and your preferred seat asked about rather than assumed.",
            "Finding a seat": "Chair fabric under your hands, hearing loop clear, songbook weight resting on your lap.",
            "Singing": "Piano chords roll through the floor, voices rise on every side, and pages turn together.",
            "Prayer": "Breathing softens around you and the room's quiet feels held, kind and unhurried.",
            "Public talk": "Microphone and hearing loop carry every scripture clearly, pens scratching notes nearby.",
            "Watchtower study": "Answers come from across the auditorium and each brother or sister is thanked by name.",
            "Ministry arrangements": "Groups, times and lifts home are announced so nobody is left guessing.",
            "Cleaning and tea": "Chair legs stack, vacuum hums, the urn boils, and biscuits arrive with conversation.",
            "Leaving": "Goodbyes in the foyer, ramp under your cane, gate clicking shut behind you.",
        ]
        let extremeDetail: [String: String] = [
            "Arriving": "Ramp boards flex under your shoes, garden scent gives way to carpet and warm air, and the door latch clicks behind you.",
            "Greeting": "A palm meets yours, fingers squeeze warmly, and the attendant walks at your pace with an offered elbow.",
            "Finding a seat": "Chair backs pass under your trailing hand, cushion takes your weight, and your Joyomon settles against your ankle.",
            "Singing": "Harmony vibrates through the chair into your back, breaths are taken together, and the final chord rings in the ceiling.",
            "Prayer": "A child whispers in the mothers' room, fabric rustles once, then stillness holds the whole hall gently.",
            "Public talk": "Scripture pages turn in a soft wave, the speaker pauses for thought, and your notes fill line by line.",
            "Watchtower study": "Hands rise, the microphone travels, answers are welcomed warmly, and your own comment is received with thanks.",
            "Ministry arrangements": "Rosters are read, lifts home are matched to names, and encouragement is given to anyone who needs it.",
            "Cleaning and tea": "Tea steam curls past your face, biscuit crumbs gather on the saucer, and nobody rushes the conversation.",
            "Leaving": "Foyer goodbyes are aimed at you by name, garden air returns, and you leave encouraged down the ramp.",
        ]
        func stage(_ f: Double, _ t: String, _ n: String, _ s: String, _ h: String) -> DailyLife.Stage {
            let extra = intensity == "extreme"
                ? " " + (ultraDetail[t] ?? "") + " " + (extremeDetail[t] ?? "")
                : intensity == "ultra" ? " Ultra detail: " + (ultraDetail[t] ?? "")
                : ""
            return DailyLife.Stage(fraction: f, title: t,
                            narration: n + extra,
                            sound: s, haptic: h, pan: 0)
        }
        return DailyLife.Plan(kind: "kingdom_hall_meeting", title: "Meeting at \(hall)", minutes: 105, stages: [
            stage(0, "Arriving", "You arrive through the gate, up the footpath and ramp, past the gardens and car park with accessible parks. The hall sign is read aloud.", "door_open", "door"),
            stage(0.06, "Greeting", "Attendants greet you in the foyer by the noticeboard, shake your hand, and ask where you would like to sit.", "kingdom_hall_chairs", "pat"),
            stage(0.12, "Finding a seat", "You are guided down the aisle between rows of chairs, hand on chair backs, and settle with your Joyomon beside you. Hearing loop on, large-print songbook ready.", "kingdom_hall_chairs", "pat"),
            stage(0.2, "Singing", "The song begins: piano, voices all around, pages turning. You sing along, feeling the harmony through the chair.", "kingdom_hall_song", "encourage"),
            stage(0.3, "Prayer", "Heads bow for prayer. The room goes quiet except for soft breathing and a child whispering in the mothers' room.", "kingdom_hall_chairs", "pat"),
            stage(0.45, "Public talk", "The public talk from the platform: microphone clear through the hearing loop, scriptures read aloud, heads nodding, pens scratching notes.", "kingdom_hall_chairs", "pat"),
            stage(0.65, "Watchtower study", "Watchtower study: paragraphs read, hands go up, answers from around the auditorium, the conductor thanking each one by name. Your answer is welcomed warmly.", "kingdom_hall_chairs", "encourage"),
            stage(0.82, "Ministry arrangements", "Ministry arrangements and announcements from the noticeboard: groups, times, cleaning roster, and who needs a lift home.", "kingdom_hall_chairs", "pat"),
            stage(0.92, "Cleaning and tea", "After the meeting: chairs stacked, vacuum humming, literature counter tidied, kitchenette urn boiling, tea and biscuits, unhurried conversation.", "kingdom_hall_chairs", "scrub"),
            stage(0.98, "Leaving", "Goodbyes in the foyer, down the ramp past the gardens, gate clicking behind you. You leave encouraged.", "door_close", "door"),
        ], repeatSound: "kingdom_hall_chairs", repeatHaptic: "pat", ambience: "amb_indoor", repeatInterval: 20)
    }

    public static func albatrossPlan(northbound: Bool, joyomonName: String?) -> DailyLife.Plan {
        let dest = northbound ? "Waipapa Kingdom Hall, Kerikeri" : "Whangārei"
        let friend = joyomonName.map { " and \($0)" } ?? ""
        func stage(_ f: Double, _ t: String, _ n: String, _ s: String, _ h: String, _ pan: Double = 0) -> DailyLife.Stage {
            DailyLife.Stage(fraction: f, title: t, narration: n, sound: s, haptic: h, pan: pan)
        }
        return DailyLife.Plan(kind: "albatross_flight", title: "Albatross flight to \(dest)", minutes: 75, stages: [
            stage(0, "Calling the albatross", "You call, and a friendly albatross answers from the sky, huge wings tilting as she circles down to you\(friend). She bows her head so you can climb on.", "albatross_call", "albatross_wingbeat"),
            stage(0.08, "Climbing on", "You climb onto her warm feathery back, settle between her wings, and hold on. Your Joyomon nestles in safely. She checks you are ready with a gentle clack of her beak.", "albatross_wingbeats", "albatross_wingbeat"),
            stage(0.16, "Take-off", "Wingbeats: whoosh, whoosh, whoosh, each one lifting you higher. The ground falls away, wind in your face, stomach fluttering happily.", "albatross_wingbeats", "albatross_wingbeat"),
            stage(0.32, "Coastline below", northbound
                  ? "North along the coast: Whangārei Harbour below, then bays, headlands and white surf described as you pass, salt wind and sun warm on your back."
                  : "South along the coast: Kerikeri inlet below, then bays, headlands and white surf described as you pass, salt wind and sun warm on your back.",
                  "albatross_wind", "albatross_wind", 0.2),
            stage(0.5, "Thermal", "She finds a thermal and circles upward without a single flap, wings locked wide, the world turning slowly and peacefully below.", "albatross_wind", "albatross_bank", -0.2),
            stage(0.66, "Banking", "A long banked turn: one wing dips, your body leans with her, wind sings louder over the feathers, then levels smooth as silk.", "albatross_wind", "albatross_bank", 0.25),
            stage(0.82, "Coming down", northbound
                  ? "Kerikeri Road and Waipapa below: shops, gardens, and the Kingdom Hall roof. She spirals down gently, wingbeats slowing."
                  : "Whangārei below: harbour, streets and home. She spirals down gently, wingbeats slowing.",
                  "albatross_wingbeats", "albatross_wingbeat"),
            stage(0.96, "Landing", northbound
                  ? "Feet skimming grass on the landing green beside Waipapa Kingdom Hall. A soft thump, wings folding like great sails. You climb down, legs wobbly and grinning, at the hall gate."
                  : "Feet skimming grass. A soft thump, wings folding like great sails. You climb down, legs wobbly and grinning, back in Whangārei.",
                  "albatross_land", "albatross_land"),
        ], repeatSound: "albatross_wind", repeatHaptic: "albatross_wind", ambience: "amb_coast",
           repeatInterval: 8, repeatSounds: ["albatross_wind", "albatross_wingbeats", "albatross_wind"],
           repeatHaptics: ["albatross_wind", "albatross_wingbeat", "albatross_bank"] )
    }
}

extension GameApp {
    public func openKingdomHalls() {
        let items: [MenuItem] = [
            MenuItem("Waipapa Kingdom Hall, Kerikeri, by albatross", { [unowned self] in self.albatrossFlight(northbound: true) }),
            MenuItem("Albatross flight back to Whangārei", { [unowned self] in self.albatrossFlight(northbound: false) }),
            MenuItem("Attend a meeting at Waipapa Kingdom Hall", { [unowned self] in self.attendKingdomHallMeeting(hall: "Waipapa Kingdom Hall, Kerikeri") }),
            MenuItem("Attend a meeting at Maunu Kingdom Hall, Armstrong Avenue keypads as always", { [unowned self] in self.attendKingdomHallMeeting(hall: "Maunu Kingdom Hall") }),
            MenuItem("Explore Waipapa Kingdom Hall and Kerikeri", { [unowned self] in
                self.d.map = "kerikeri_waipapa"; self.d.x = 12; self.d.y = 6; self.d.facing = .north
                self.enterWorld(); self.say(World.map("kerikeri_waipapa").intro ?? "Kerikeri and Waipapa.", true); self.save()
            }),
            MenuItem("Leave", { [unowned self] in self.popQuiet(); self.resumeQuiet() }),
        ]
        let m = menu("Kingdom Halls and the albatross", items,
                     intro: "Kingdom Halls with foyer, auditorium, platform, literature counter, library, mothers' room, toilets, kitchenette, sound desk and gardens. Waipapa Kingdom Hall is in Kerikeri, up north, and a friendly albatross will take you and your Joyomon there and back, no grind, whenever you like. Maunu Kingdom Hall keeps its Armstrong Avenue gate, door and alarm keypads exactly as always.")
        m.onBack = { [unowned self] in self.popQuiet(); self.resumeQuiet() }
        push(m)
    }

    public func attendKingdomHallMeeting(hall: String) {
        let plan = KingdomHalls.meetingPlan(hall: hall, intensity: set.description_intensity)
        startDailyLife(plan) { [unowned self] in
            self.passTime(plan.minutes)
            self.d.needs.add("mood", 18)
            self.d.needs.add("energy", 4)
            self.say("Meeting finished at \(hall). You feel encouraged, looked after, and glad you came. It is \(self.d.timeText).", true)
            self.save()
        }
    }

    public func albatrossFlight(northbound: Bool) {
        let plan = KingdomHalls.albatrossPlan(northbound: northbound, joyomonName: d.team.first?.name)
        music(nil); ambience(nil); host?.loops([]); silenceSonar()
        startDailyLife(plan) { [unowned self] in
            self.passTime(plan.minutes)
            self.d.needs.add("mood", 16)
            if northbound {
                self.d.map = "kerikeri_waipapa"; self.d.x = 4; self.d.y = 5; self.d.facing = .north
                self.d.visited.insert("kerikeri")
            } else {
                self.d.map = "whangarei_home"; self.d.x = 5; self.d.y = 5; self.d.facing = .north
            }
            self.enterWorld()
            self.say(northbound
                     ? "Landed on the green beside Waipapa Kingdom Hall in Kerikeri. The hall gate, ramp and foyer are just north of you. Sonar and beacons are back on now you are walking again. It is \(self.d.timeText)."
                     : "Landed back in Whangārei, at home. Sonar and beacons are back on now you are walking again. It is \(self.d.timeText).", true)
            self.save()
        }
    }
}
