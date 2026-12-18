// SPDX-License-Identifier: GPL-2.0-or-later
// Joyomon 1: New Zealand and the Pleasures of Life Itself 1.2.0: Charlie's Gift Centre, the Encouraging type's Joyomon, an in-game iPad Air (third generation)
// with ASB banking, Joyomon Storage and iPadOS updates that add detectors, health services on Commerce Street and
// Percy Street, and adverts on the shop radio. Text and lists that the Android port shares live in data/extras_1_2.json.
import Foundation

public enum Extras {
    public static var voiceNames: [String: String] { ExtrasData.voiceNames }
    public static let ipadID = "ipad_air3"
    public static var latestOS: Int { ExtrasData.ipadOS.count - 1 }
}

// MARK: - maps and people

extension World {
    static func buildV12(_ m: inout [String: GameMap]) {
        // The Gift Centre, down the hallway from the Trading Centre.
        let gh = streetMap(&m, "gift_hallway", town: "whangarei", music: "mus_trading", amb: "amb_indoor", ground: "carpet", indoor: true,
                           route: ["trading_centre": ("trading_centre", doorIndex("trading_centre", "gift_hallway"))])
        gh.npcs["1"] = NPC("Charlie", "Charlie, the giver of gifts, behind a table piled with presents", [
            Talk(not: ["met_charlie"], [.say("Kia ora, {p}! I'm Charlie, and this is my Gift Centre. Everything here is free, and there's no limit. Take as many gifts as you like, as often as you like."),
                                        .set("met_charlie"), .custom("gift_centre")]),
            Talk([.say("Kia ora again, {p}! What would you like today?"), .custom("gift_centre")]),
        ], sound: "gift_rustle")
        gh.npcs["2"] = person("Gift wrapper", "a volunteer wrapping presents", [
            "I've wrapped about a thousand presents this week. Charlie never runs out!",
            "Charlie says the best gift is a friend who cheers you on. That's why the Encouraging Joyomon are here."])
        gh.npcs["3"] = NPC("Tech desk", "the Totara Place Tech Desk, for iPad help", [Talk([.custom("tech_desk")])])
        // Uncle Rewi now mentions the hallway.
        if let tc = m["trading_centre"] {
            let hi = doorIndex("trading_centre", "gift_hallway")
            tc.warps[hi] = Warp("gift_hallway", doorIndex("gift_hallway", "trading_centre"), StreetData.towns["trading_centre"]!.doors[hi].name)
            tc.npcs["3"] = NPC("Uncle Rewi", "Uncle Rewi, who runs the Trading Centre", [Talk([
                .say("Kia ora, {p}. Mind that metal step at the bottom of the ramp, it catches everyone the first time."),
                .say("We built the ramp so everyone can get in, wheels or feet. The back door's always open to traders."),
                .say("There's a toilet and a basin down the hall, and a storage terminal by the window. Make yourself at home."),
                .say("Oh, and the door on the east wall goes down the hallway to Charlie's Gift Centre. Go and say kia ora!")])])
        }

        // Commerce Street: the district nurses and the sleep clinic.
        if let city = m["whangarei_city"] {
            let ni = doorIndex("whangarei_city", "nurses")
            city.warps[ni] = Warp("whangarei_city_nurses", 0, StreetData.towns["whangarei_city"]!.doors[ni].name)
            let wv = doorIndex("whangarei_city", "whau_valley")
            city.warps[wv] = Warp("whau_valley", doorIndex("whau_valley", "whangarei_city"), StreetData.towns["whangarei_city"]!.doors[wv].name)
        }
        let n = make("whangarei_city_nurses", "District Nursing and Sleep Clinic, Commerce Street", ground: "tile", indoor: true,
                     music: "mus_clinic", amb: "amb_indoor", town: "whangarei", region: "whangarei")
        n.warps = [Warp("whangarei_city", doorIndex("whangarei_city", "nurses"), "the door out to Commerce Street")]
        n.npcs["1"] = NPC("District nurse Mere", "Mere, a district nurse, packing her car kit", [Talk([.custom("district_nurse")])])
        n.npcs["2"] = NPC("Sleep technician Sam", "Sam, the sleep technician, beside the sleep study bedrooms", [Talk([.custom("sleep_clinic")])])
        n.npcs["3"] = person("Receptionist", "the receptionist at the front desk", [
            "Kia ora, welcome. The district nurses are on the right, and the sleep clinic is through on the left.",
            "District nurses visit people at home all over Whangārei: wound care, medicines, and keeping an eye on how you're going.",
            "If you're tired all day or someone says you snore and stop breathing, ask your doctor about a sleep study."])
        m[n.id] = n

        // Whau Valley and Percy Street.
        let wv = streetMap(&m, "whau_valley", town: "whangarei", music: "mus_whangarei_city", amb: "amb_suburb",
                           enc: [Enc("pipipichick", 4, 7, 5), Enc("titipounamuchick", 4, 7, 4), Enc("piwakawakachick", 3, 6, 10), Enc("kererusquab", 4, 6, 6), Enc("ruruowlet", 4, 6, 6, time: 2)],
                           warmth: 0.7,
                           route: ["whangarei_city": ("whangarei_city", doorIndex("whangarei_city", "whau_valley"))])
        wv.npcs["1"] = person("Percy Street local", "a neighbour watering the garden on Percy Street", [
            "Kia ora! The urology centre is right here on Percy Street. Bladders, kidneys and plumbing of the human kind.",
            "Little brown birds have been flocking in the trees up the valley lately. Cheerful wee things. I think they're Pīpipi."])
        wv.npcs["2"] = person("Bakery fan", "someone with a paper bag on Kamo Road", [
            "Charlie's Bakery on Kamo Road does a great pie. No relation to the Gift Centre Charlie, I don't think!",
            "Kamo Road takes you south, down Hatea Drive, back into the city centre."])
        let u = make("whau_valley_urology", "Whau Valley Urology Centre, Percy Street", ground: "tile", indoor: true,
                     music: "mus_clinic", amb: "amb_indoor", town: "whangarei", region: "whangarei")
        u.warps = [Warp("whau_valley", doorIndex("whau_valley", "urology"), "the door out to Percy Street")]
        u.npcs["1"] = NPC("Urology nurse Aroha", "Aroha, the urology nurse, with a bladder scanner", [Talk([.custom("urology")])])
        u.npcs["2"] = person("Urologist Dr Patel", "Dr Patel, the urologist", [
            "Kia ora. Urology looks after kidneys, bladders and the tubes in between, for everyone.",
            "My best advice? Drink water through the day, don't hang on too long, and see your GP if anything stings, changes or worries you."])
        u.npcs["3"] = person("Receptionist", "the urology centre receptionist", [
            "Kia ora, have a seat. The toilet's just through on the left if you need it before your scan.",
            "Most people come to us after their GP refers them. It's a friendly place, honestly."])
        m[u.id] = u
        let wd = make("whau_valley_dairy", "Whau Valley Dairy", ground: "wood", indoor: true, music: "mus_whangarei_city", amb: "amb_indoor", town: "whangarei", region: "whangarei")
        wd.warps = [Warp("whau_valley", doorIndex("whau_valley", "dairy"), "the door out to Kamo Road")]
        wd.npcs["1"] = NPC("Shopkeeper", "the dairy owner", [Talk([.say("Kia ora! Pies are hot, drinks are cold. What can I get you?"), .shop("dairy")])])
        m[wd.id] = wd
    }
}

// MARK: - the game side

extension GameApp {
    func runCustom(_ name: String, _ k: @escaping () -> Void) {
        switch name {
        case "gift_centre": giftCentre(k)
        case "tech_desk": techDesk(k)
        case "district_nurse": districtNurse(k)
        case "sleep_clinic": sleepClinic(k)
        case "urology": urology(k)
        case "building_services": openBuildingServices(done: k)
        default: k()
        }
    }

    var hasIPad: Bool { d.count(Extras.ipadID) > 0 }
    func ipadHas(_ feature: String) -> Bool {
        ExtrasData.ipadOS.prefix(d.ipadOS + 1).contains { $0.feature == feature }
    }

    // MARK: Gift Centre

    func giftCentre(_ k: @escaping () -> Void) {
        sfx("gift_rustle")
        var items = ExtrasData.gifts.map { g in
            MenuItem(g.name, { [unowned self] in
                self.popQuiet()
                self.askGiftQuantity(g) { qty in
                    guard let qty else { self.giftCentre(k); return }
                    self.giveGift(g.id, quantity: qty) { self.giftCentre(k) }
                }
            }, info: { g.desc })
        }
        items.append(MenuItem("That's all for now, thanks Charlie", { [unowned self] in self.popQuiet(); self.say("Ka kite anō, {p}! Come back any time, there's always more.".replacingOccurrences(of: "{p}", with: self.d.name), true); k() }))
        let m = menu("Charlie's Gift Centre", items, intro: "Choose a gift, then enter how many you would like. I describes it.")
        m.onBack = { [unowned self] in self.popQuiet(); self.say("Ka kite anō!", true); k() }
        push(m)
    }

    /// How many of this gift? A number-entry dialog instead of choosing the same gift over and over.
    /// Cancelling goes back to the Gift Centre menu with nothing given.
    func askGiftQuantity(_ g: (id: String, name: String, desc: String), _ done: @escaping (Int?) -> Void) {
        requestNumber(title: "How many gifts?",
                      message: "How many lots of \(g.name.lowercased()) would you like? Enter a number from 1 to 999, then choose Done. Cancel goes back.",
                      initial: 1, range: 1...999, done)
    }

    func giveGift(_ id: String, quantity: Int = 1, _ k: @escaping () -> Void) {
        let qty = max(1, quantity)
        func got(_ text: String) {
            sfx("gift_open"); haptic("gift_open")
            say(qty == 1 ? "Charlie hands you a present. You unwrap it: \(text)"
                         : "Charlie hands you \(qty) presents. You unwrap them all: \(text)", true)
            save()
            after(2.0, k)
        }
        switch id {
        case "money":
            d.money += 5000 * qty
            got("\(MoneyText.format(cents: 5000 * qty * 100))! You now have \(d.moneyText).")
        case "tonics":
            d.add("growth_tonic", 3 * qty); d.add("big_growth_tonic", qty)
            got("\(3 * qty) Kawakawa Growth Tonics and \(qty) Big Growth Tonic\(qty == 1 ? "" : "s"). Use them from your bag to level up a Joyomon.")
        case "pods":
            d.add("great_pod", 10 * qty); d.add("ultra_pod", 5 * qty)
            got("\(10 * qty) Great Nest Pods and \(5 * qty) Ultra Nest Pods.")
        case "medicine":
            d.add("max_salve", 5 * qty); d.add("revive_herb", 5 * qty); d.add("spring_water", 5 * qty)
            got("\(5 * qty) Max Salves, \(5 * qty) Revival Herbs and \(5 * qty) bottles of Cool Spring Water.")
        case "kai":
            d.add("pie", 3 * qty); d.add("lp", 3 * qty); d.add("pavlova", 2 * qty); d.add("berry_mix", 3 * qty); d.add("insect_mix", 3 * qty)
            got("\(3 * qty) pies, \(3 * qty) L and P, \(2 * qty) slices of pavlova, and \(3 * qty) berry mix and \(3 * qty) insect mix for your Joyomon.")
        case "manamon":
            let items = ExtrasData.giftManaMon.map { key -> MenuItem in
                let sp = Dex.get(key)
                let lvl = sp.evo.isEmpty ? 25 : 10
                return MenuItem("\(sp.name), the \(sp.english), level \(lvl)", { [unowned self] in
                    self.popQuiet()
                    self.sfx("gift_open"); self.haptic("gift_open")
                    if qty == 1 {
                        var r = self.rng
                        let c = Creature(species: key, level: lvl, rng: &r)
                        self.rng = r
                        c.metAt = "Charlie's Gift Centre"
                        self.say("Charlie hands you a woven pod tied with a ribbon. \(sp.name) pops out and chirps a cheer! Encouraging Joyomon cheer on every foe, even after it faints, and a cheered-up wild Joyomon sometimes asks to join you.", true)
                        self.after(2.5) { self.receiveCreature(c, gift: true, k) }
                    } else {
                        // A whole basket at once: no nickname prompt for each one (rename any time
                        // from the Team menu), just a spoken summary of team and storage.
                        var r = self.rng
                        var toTeam = 0, toBox = 0
                        for _ in 0..<qty {
                            let c = Creature(species: key, level: lvl, rng: &r)
                            c.metAt = "Charlie's Gift Centre"
                            self.d.seen.insert(c.species); self.d.caught.insert(c.species)
                            if self.d.team.count < 6 { self.d.team.append(c); toTeam += 1 }
                            else { self.d.box.append(c); toBox += 1 }
                        }
                        self.rng = r
                        self.sfx("jin_catch"); self.haptic("caught")
                        var text = "Charlie hands you \(qty) woven pods tied with ribbons. \(qty) \(sp.name) pop out and chirp a cheer! Encouraging Joyomon cheer on every foe, even after it faints, and a cheered-up wild Joyomon sometimes asks to join you."
                        if toTeam > 0 { text += " \(toTeam) joined your team." }
                        if toBox > 0 { text += " \(toBox) went to Joyomon storage. Use the storage terminal in any clinic." }
                        text += " You can rename any of them from the Team menu."
                        self.say(text, true)
                        self.save()
                        self.after(2.5, k)
                    }
                }, info: { sp.note })
            }
            let m = menu("Choose a new Joyomon", items, intro: qty == 1 ? "These are Encouraging-type Joyomon."
                                                                        : "Choose which Joyomon your \(qty) gifts will be. These are Encouraging-type Joyomon.")
            m.onBack = { [unowned self] in self.popQuiet(); k() }
            push(m)
        case "ipad":
            if hasIPad {
                say("Charlie laughs. You've already got an iPad! How about something else? If you need help with it, the tech desk is right here.", true)
                after(1.5, k)
                return
            }
            d.add(Extras.ipadID, 1)
            sfx("gift_open"); haptic("gift_open")
            say("Charlie hands you a present. You unwrap it: an iPad Air, third generation, in space grey, still in the box!"
                + (qty > 1 ? " Charlie laughs: one iPad is plenty, so he keeps the other \(qty - 1) for the next person." : "")
                + " Open it from the game menu. Setting it up works just like a real one.", true)
            save()
            after(2.0, k)
        default: k()
        }
    }

    func techDesk(_ k: @escaping () -> Void) {
        guard hasIPad else {
            say("Kia ora! This is the tech desk. Once you've got an iPad, I can help you set it up. Charlie gives them away just over there.", true)
            after(1.5, k); return
        }
        let items = [
            MenuItem("What's the Wi-Fi password?", { [unowned self] in self.say("The Trading Centre Wi-Fi is called Totara Place Trading Centre, and the password is \(ExtrasData.wifiPassword). All lower case.", true) }),
            MenuItem("How do I get updates?", { [unowned self] in self.say("New iPadOS updates come out every couple of days in the game. Open Settings, General, Software Update. Each one adds something new, like the Joyomon Detector.", true) }),
            MenuItem("I forgot my passcode. Please reset my iPad", { [unowned self] in
                self.ask("Erase the iPad and start the setup again? Your ASB money and Joyomon are safe, they're stored online.") { yes in
                    if yes {
                        self.d.flags.subtract(["ipad_setup", "ipad_touchid", "asb_setup"])
                        self.d.ipadPasscode = ""; self.d.ipadName = ""
                        self.sfx("ipad_boot")
                        self.say("Done. The iPad is erased and ready to set up again. Your iPadOS updates are still installed.", true)
                    }
                }
            }),
            MenuItem("Thanks, that's all", { [unowned self] in self.popQuiet(); k() }),
        ]
        let m = menu("Totara Place Tech Desk", items, intro: "Kia ora! How can I help with your iPad?")
        m.onBack = { [unowned self] in self.popQuiet(); k() }
        push(m)
    }

    // MARK: health services

    func districtNurse(_ k: @escaping () -> Void) {
        sfx("bp_cuff")
        haptic("bp_cuff")
        let mood = d.needs.mood
        d.needs.add("mood", 15)
        d.needs.add("hygiene", 10)
        let lines = [
            "Kia ora, {p}. I'm Mere, one of the district nurses. We visit people at home, but you've caught me between visits. Let's check you over.",
            "She wraps a cuff around your arm. It squeezes, hisses, and lets go. Blood pressure's good.",
            mood < 40 ? "You seem a bit flat today. That's okay. Talk to someone you trust, and remember you can call or text 1737 any time to talk to a counsellor for free." : "You look well. Keep drinking water and keep moving.",
            d.needs.bladder < 30 ? "And you look like you need the loo. There's one at the end of the hall." : "If anything changes, see your GP. That's what they're there for.",
            "Your Joyomon look a little dusty, too. I'll give them a quick once-over.",
        ].map { $0.replacingOccurrences(of: "{p}", with: d.name) }
        for c in d.team { c.healFully() }
        dialog(lines.map { ("Mere", $0) }) { [unowned self] in self.sfx("heal_hp"); self.say("Your Joyomon are healed.", true); self.after(1.0, k) }
    }

    func sleepClinic(_ k: @escaping () -> Void) {
        ask("Sam: Kia ora! Would you like an overnight sleep study? We pop sensors on, you sleep in one of our rooms, and in the morning I tell you how you slept.", yes: "Yes, book me in", no: "Not tonight") { [unowned self] yes in
            guard yes else { self.say("No worries. The rooms are always here if you change your mind.", true); k(); return }
            var r = self.rng
            let wakes = r.int(1, 9), oxygen = r.int(93, 98), deep = r.int(15, 25)
            self.rng = r
            self.sfx("sensor_stick"); self.haptic("sensor_stick")
            self.say("Sam sticks soft sensors on your head, chest and finger, and clips a little tube under your nose. It tickles. Then the lights go out.", true)
            self.after(3.0) {
                self.sleep(full: true)
                self.d.needs.add("energy", 100)
                self.after(3.5) {
                    self.dialog([("Sam", "Mōrena! Here are your results."),
                                 ("Sam", "You woke up \(wakes) times, which is \(wakes > 6 ? "a bit more than usual" : "perfectly normal"). Your oxygen stayed around \(oxygen) percent, and \(deep) percent of your sleep was deep sleep."),
                                 ("Sam", "Tips: keep the same bedtime, keep screens out of bed, and go easy on the flat whites after lunch. Your GP gets a copy of the report.")]) {
                        self.sfx("menu_select"); k()
                    }
                }
            }
        }
    }

    func urology(_ k: @escaping () -> Void) {
        sfx("bladder_scan")
        haptic("bladder_scan")
        let b = d.needs.bladder
        let full = b < 35 ? "very full" : b < 60 ? "about half full" : "nearly empty"
        dialog([
            ("Aroha", "Kia ora, {p}. I'm Aroha, a urology nurse. Hop up on the bed and I'll do a quick bladder scan. It's just cold gel and an ultrasound wand, nothing sharp.".replacingOccurrences(of: "{p}", with: d.name)),
            ("Aroha", "The scanner beeps. Your bladder is \(full)." + (b < 35 ? " Best visit the toilet, it's just through on the left." : " Lovely.")),
            ("Aroha", "Remember: drink water through the day, don't hang on for hours, and tell your GP if it ever stings, burns, or you see blood. Kidneys love water!"),
        ]) { [unowned self] in self.d.needs.add("mood", 5); k() }
    }

    // MARK: shop adverts

    func shopAdvert() -> String {
        let ads = ExtrasData.adverts
        guard !ads.isEmpty else { return "" }
        let i = (d.day * 7 + d.minutes / 10 + d.steps) % ads.count
        return "On the shop radio: \(ads[i]) "
    }

    // MARK: level-up tonics

    func growCreature(_ c: Creature, _ levels: Int, _ k: @escaping () -> Void) {
        var pending = [String]()
        var learned = [String]()
        let start = c.level
        for _ in 0..<levels where c.level < 100 {
            let oldMax = c.maxHP
            c.level += 1
            c.xp = max(c.xp, Creature.xpFor(c.level))
            c.hp = min(c.maxHP, c.hp + c.maxHP - oldMax)
            for m in c.movesLearnedAt(c.level) {
                if c.moves.count < 4 { c.moves.append(MoveSlot(m)); learned.append(Moves.get(m).name) } else { pending.append(m) }
            }
        }
        sfx("level_up"); haptic("level_up")
        say("\(c.name) grew from level \(start) to level \(c.level)!" + (learned.isEmpty ? "" : " \(c.name) learned \(joinAnd(learned))!"), true)
        var steps = [(@escaping () -> Void) -> Void]()
        for m in pending { steps.append { [unowned self] k2 in self.offerMove(c, m, k2) } }
        steps.append { [unowned self] k2 in
            let list = EvolutionScene.candidates(self.d.team, leveled: [c], map: self.d.map, night: self.d.night)
            self.runEvolutions(list, k2)
        }
        after(1.5) { [unowned self] in self.chain(steps) { self.save(); k() } }
    }

    // MARK: hidden items for the Item Detector

    func hiddenSpot(_ m: GameMap) -> P? {
        guard !m.indoor else { return nil }
        var cells = [P]()
        for y in 1..<max(1, m.height - 1) { for x in 1..<max(1, m.width - 1) {
            let t = m.tile(P(x, y))
            if !GameMap.solid.contains(t) && !t.isNumber && t != "D" && t != "E" && t != "~" { cells.append(P(x, y)) }
        } }
        guard !cells.isEmpty else { return nil }
        var h: UInt64 = 1469598103934665603
        for b in "\(m.id)#\(d.day)".utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        return cells[Int(h % UInt64(cells.count))]
    }
    var hiddenFlag: String { "hidden_\(d.map)_\(d.day)" }

    /// Called after every step: pick up today's hidden item once the Item Detector is installed.
    func checkHiddenItem() {
        guard hasIPad, d.flags.contains("ipad_setup"), ipadHas("item_detector"), !d.flags.contains(hiddenFlag),
              let p = hiddenSpot(currentMap), p == pos else { return }
        d.flags = d.flags.filter { !$0.hasPrefix("hidden_\(d.map)_") }
        d.flags.insert(hiddenFlag)
        let list = ExtrasData.hiddenItems
        let id = list[(d.day + d.map.count) % list.count]
        d.add(id, 1)
        sfx("item_found"); haptic("item_found")
        say("Your iPad's Item Detector chimes. You found a \(Items.get(id).name) hidden here!", true)
    }

    func directionText(from a: P, to b: P) -> String {
        let dx = b.x - a.x, dy = b.y - a.y
        if dx == 0 && dy == 0 { return "right here" }
        var parts = [String]()
        if dy != 0 { parts.append("\(abs(dy)) \(abs(dy) == 1 ? "square" : "squares") \(dy < 0 ? "north" : "south")") }
        if dx != 0 { parts.append("\(abs(dx)) \(abs(dx) == 1 ? "square" : "squares") \(dx < 0 ? "west" : "east")") }
        return parts.joined(separator: " and ")
    }
}
