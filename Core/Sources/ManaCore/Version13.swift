// SPDX-License-Identifier: GPL-2.0-or-later
// Joyomon 1: New Zealand and the Pleasures of Life Itself 1.3.0: every shop and building, Kamo Road and Tikipunga (Blind Low Vision NZ and Forget Me Not),
// Hilltop and Tauhara in Taupō (the Rātana office and Tahara Primary), Bulls (Clifton School) and Manurewa (Manurewa
// High School and BLENNZ Homai with Manuka hostel). Street data: (c) OpenStreetMap contributors, ODbL 1.0. The interiors
// themselves are in Interiors.swift; every character and line here is original.
import Foundation

extension World {
    static func buildV13(_ m: inout [String: GameMap]) {
        // Whau Valley's new north exit and Taupō's new east exit.
        if let wv = m["whau_valley"] {
            let i = doorIndex("whau_valley", "tikipunga")
            wv.warps[i] = Warp("tikipunga", doorIndex("tikipunga", "whau_valley"), StreetData.towns["whau_valley"]!.doors[i].name)
        }
        if let tp = m["taupo"] {
            let i = doorIndex("taupo", "taupo_hilltop")
            tp.warps[i] = Warp("taupo_hilltop", doorIndex("taupo_hilltop", "taupo"), StreetData.towns["taupo"]!.doors[i].name)
        }

        // MARK: Kamo Road and Tikipunga
        let tk = streetMap(&m, "tikipunga", town: "whangarei", music: "mus_whangarei_city", amb: "amb_suburb",
                           enc: [Enc("piwakawakachick", 4, 7, 10), Enc("pipipichick", 4, 7, 6), Enc("kererusquab", 4, 7, 6), Enc("ruruowlet", 4, 7, 6, time: 2)],
                           warmth: 0.7, route: ["whau_valley": ("whau_valley", doorIndex("whau_valley", "tikipunga"))])
        tk.npcs["1"] = person("Kamo Road walker", "a woman walking a guide dog on Kamo Road", [
            "Kia ora! Blind Low Vision NZ is just along here at 277 Kamo Road. My guide dog knows the way better than I do.",
            "Forget Me Not, the day centre, is out on Boundary Road in Tikipunga. Mind the speed bump on their driveway!"])
        tk.npcs["2"] = person("Boundary Road local", "a man mowing his berm on Boundary Road", [
            "Gidday! Number 119's the day centre. You'll hear the music from the road when they're swing dancing.",
            "Whangārei Falls is just up the road. Lovely spot for a picnic."])

        // MARK: Hilltop and Tauhara, Taupō
        let th = streetMap(&m, "taupo_hilltop", town: "taupo", music: "mus_plateau", amb: "amb_suburb",
                           enc: [Enc("pukeko", 18, 22, 8), Enc("kakafledge", 18, 21, 6), Enc("pekapeka", 19, 22, 6, time: 2)], warmth: 0.55,
                           route: ["taupo": ("taupo", doorIndex("taupo", "taupo_hilltop"))])
        th.npcs["1"] = person("Arthur Crescent neighbour", "a neighbour clipping a hedge on Arthur Crescent", [
            "Kia ora! The Rātana office is at 31B, just along the crescent. Always a cuppa on the go there.",
            "Tahara Primary is up on Crown Road. Every classroom door's open today: some kind of open day."])
        th.npcs["2"] = person("Parent at the gate", "a parent waiting at the school gate on Crown Road", [
            "The kids call it Tahara Primary, the sign says Tauhara. Either way it's a great wee school.",
            "On a clear day you can see right across the lake to the mountains from up here."])

        // MARK: Bulls
        let bu = streetMap(&m, "bulls", town: "bulls", music: "mus_rangitikei", amb: "amb_town",
                           enc: [Enc("pukeko", 22, 25, 8), Enc("weka", 22, 25, 6), Enc("kererusquab", 21, 24, 6), Enc("ruruowlet", 21, 24, 6, time: 2)], warmth: 0.5)
        bu.npcs["1"] = person("Bulls local", "a local outside the town hall on High Street", [
            "Kia ora, welcome to Bulls! A town like no udder. Every sign here is a pun: the police station is const-a-bull, the library is read-a-bull.",
            "Clifton School is on Clifton Street. The coach to Tongariro and beyond leaves from the clinic's travel desk."])
        bu.npcs["2"] = person("Farmer", "a farmer in a swanndri on Bridge Street", ["The Rangitīkei River runs right past town. Good fishing, if the Joyomon don't nab it first."])
        bu.npcs["3"] = person("Clifton School pupil", "a kid with a school bag on Clifton Street", ["I go to Clifton School! Every classroom is open today. Room 4 is making volcanoes."])
        smallInteriors(&m, "bulls", town: "bulls", name: "Bulls", music: "mus_rangitikei")

        // MARK: Manurewa and Homai
        let mr = streetMap(&m, "manurewa", town: "manurewa", music: "mus_auckland", amb: "amb_city",
                           enc: [Enc("piwakawaka", 20, 24, 8), Enc("tui", 21, 25, 6), Enc("pukeko", 20, 24, 6), Enc("ruru", 21, 25, 5, time: 2)], warmth: 0.65)
        mr.npcs["1"] = person("Browns Road student", "a student with a backpack on Browns Road", [
            "Kia ora! Manurewa High's right here. C block's the two-storey one. The VRC is in C3.",
            "BLENNZ is the other way, west along Browns Road, over the railway bridge. You can feel the trains rumble underneath."])
        mr.npcs["2"] = person("Bus driver", "a bus driver on a break on Great South Road", ["Great South Road runs all the way into the city. The intercity coach stops at the clinic."])
        mr.npcs["3"] = person("O and M learner", "a young man practising with a long cane on Browns Road", [
            "I'm staying at Manuka hostel this week. The hallway is so echoey you can hear a pin drop. And so cold!",
            "Fifteen bedrooms all down one hallway. Mine's number nine."])
        smallInteriors(&m, "manurewa", town: "manurewa", name: "Manurewa", music: "mus_auckland")
    }
}

extension GameApp {
    /// The Orbit Reader 40 from the Bag: shows where you are in braille.
    func orbitReader() {
        sfx("ipad_click"); haptic("item")
        let m = currentMap
        var text = m.name
        if let st = m.streetTown?.label(at: pos) { text += ". " + st }
        text += ". " + d.timeText
        say("You switch on the Orbit Reader 40. The forty cells pop up under your fingers and read: \(text).", true)
        resumeQuiet()
    }
}
