// SPDX-License-Identifier: GPL-2.0-or-later
// Optislim: Charlie's kitchen food, bought as flavoured servings at
// Chemist Warehouse and made either in the kitchen or by a chosen person
// through the Optislim teleporter. Michael means beautifully well, but his
// shakes roll a random texture and a random actual flavour that does not
// match the pack. Everyone else makes a smooth shake that tastes exactly
// like the pack says and nicer than a McDonald's shake.
import Foundation

public enum Optislim {
    public static let flavours: [(id: String, name: String)] = [
        ("chocolate", "chocolate"),
        ("vanilla", "vanilla"),
        ("strawberry", "strawberry"),
        ("banana", "banana"),
        ("coffee", "coffee"),
        ("caramel", "caramel"),
    ]

    public static func servingID(flavour: String) -> String { "optislim_\(flavour)_serving" }
    public static func flavourName(_ id: String) -> String {
        flavours.first { $0.id == id }?.name ?? id
    }

    public struct Maker: Equatable {
        public let id: String
        public let name: String
        public let speaker: String
        public let line: String
        public var isMichael: Bool { id.caseInsensitiveCompare("michael") == .orderedSame }
        public var menuLabel: String {
            isMichael
                ? "Michael makes them, disgusting but made with love"
                : "\(name) makes them, smooth and nicer than McDonald's"
        }
    }

    public static let makers: [Maker] = [
        Maker(id: "Michael", name: "Michael", speaker: "Michael",
              line: "There you go, Charlie. I made them specially. I may have improvised a tiny bit with the texture."),
        Maker(id: "Mere", name: "Mum Mere", speaker: "Mum Mere",
              line: "There you are, love. Smooth as silk, just the flavour on the pack."),
        Maker(id: "Treena", name: "Aunty Treena", speaker: "Aunty Treena",
              line: "All made properly, love. No lumps, no surprises, just lovely."),
        Maker(id: "Nikau", name: "Nikau", speaker: "Nikau",
              line: "Done! Extra smooth. McDonald's could never."),
        Maker(id: "Kingi", name: "Professor Kingi", speaker: "Professor Kingi",
              line: "A precise blend, Charlie. The flavour matches the pack exactly."),
        Maker(id: "Tama", name: "Tama", speaker: "Tama",
              line: "Ha! Taste that. Smooth, cold and better than McDonald's."),
        Maker(id: "Rewi", name: "Uncle Rewi", speaker: "Uncle Rewi",
              line: "There we go. Properly shaken, properly smooth, no funny business."),
    ]

    public static func maker(_ id: String) -> Maker? { makers.first { $0.id.caseInsensitiveCompare(id) == .orderedSame } }

    /// Michael's textures: every serving rolls independently.
    public static let michaelTextures: [String] = [
        "lumpy porridge texture",
        "gritty sand-between-the-teeth texture",
        "gluey wallpaper-paste texture",
        "watery texture with surprise chunks",
        "warm custardy texture",
        "chalky texture that coats your whole mouth",
        "jelly-like texture that wobbles down in blobs",
        "thick cement-mixer texture",
        "thin milky texture with chewy islands",
        "frothy texture with a mysterious gritty bottom",
        "silky top with a sudden lumpy middle",
        "rubbery pudding texture",
        "grainy Weet-Bix soup texture",
        "sticky toffee-glue texture",
        "bubbly texture with soft mysterious lumps",
        "creamy texture interrupted by crunchy bits",
        "slippery seaweed-soup texture",
        "dense mashed-potato texture",
        "foamy texture that collapses into chalk",
        "chewy marshmallow-glue texture",
        "runny custard texture with firm little rafts",
        "powdery texture that puffs up your nose",
        "wobbly blancmange texture",
        "thick yoghurt texture with gritty sprinkles",
    ]

    /// Michael's actual flavours. The roll filters out anything containing
    /// the pack flavour word, so the pack is always telling fibs.
    public static let michaelFlavours: [String] = [
        "warm banana custard",
        "cold chocolate porridge",
        "strawberry jam on wet cardboard",
        "vanilla rice pudding left in the sun",
        "coffee-flavoured gravy",
        "caramelised onion custard",
        "banana peel and custard",
        "chocolate chalk",
        "strawberry toothpaste",
        "vanilla glue",
        "cold coffee and porridge",
        "burnt caramel custard",
        "banana bread soaked in milk",
        "chocolate gravy",
        "strawberry yoghurt gone adventurous",
        "vanilla custard with a salty surprise",
        "coffee-flavoured wallpaper paste",
        "caramel popcorn soup",
        "warm banana milk with lumps",
        "chocolate custard and chalk dust",
        "strawberry jelly melted into milk",
        "vanilla porridge",
        "cold coffee custard",
        "caramel sauce on mashed potato",
        "feijoa custard",
        "marmite milkshake",
        "kumara custard",
        "cold custard and biscuit crumbs",
    ]

    public static let niceTextures: [String] = [
        "silky smooth texture",
        "velvety smooth texture",
        "thick, creamy, perfectly smooth texture",
        "cold and silky texture",
        "whipped, smooth texture",
    ]

    public struct Shake: Equatable {
        public let packFlavour: String
        public let actualFlavour: String
        public let texture: String
        public let disgusting: Bool

        public func summary(for who: String, intensity: String = "graphic") -> String {
            let ultra = intensity == "ultra"
            let extreme = intensity == "extreme"
            if disgusting {
                return "\(who): the pack says \(packFlavour), but it tastes like \(actualFlavour), with a \(texture). Disgusting, bless Michael, but it still fills the gap." +
                    (extreme ? " It coats your tongue in a gritty film, clings to the back of your throat, lumps slide down whole, your stomach churns, gurgles and sloshes in protest, face scrunched, eyes watering, nose wrinkled, and every swallow is a brave little battle you win sip by sip."
                     : ultra ? " It coats your tongue, clings to your throat, your stomach churns and gurgles in protest, your face scrunches, eyes water, and every swallow is a brave little battle." : "")
            }
            return "\(who): the pack says \(packFlavour), and it tastes exactly like \(actualFlavour), with a \(texture). Smooth and genuinely delicious, nicer than a McDonald's shake." +
                (extreme ? " Cold silk pours over your tongue, flavour blooms to the back of your mouth, throat soothed with every swallow, stomach settling warm and content, shoulders dropping, breath slowing, and the last mouthful is savoured like pudding."
                 : ultra ? " Cold and silky over your tongue, flavour blooming, throat soothed, stomach settling warm and content, shoulders dropping with pleasure." : "")
        }
    }

    public static func roll(maker: Maker, packFlavour: String, rng: inout RNG) -> Shake {
        let pack = flavourName(packFlavour)
        if maker.isMichael {
            let choices = michaelFlavours.filter { !$0.lowercased().contains(pack.lowercased()) }
            return Shake(packFlavour: pack,
                         actualFlavour: rng.pick(choices.isEmpty ? michaelFlavours : choices),
                         texture: rng.pick(michaelTextures),
                         disgusting: true)
        }
        return Shake(packFlavour: pack,
                     actualFlavour: pack,
                     texture: rng.pick(niceTextures),
                     disgusting: false)
    }

    /// Self-made kitchen shakes are nice and match the pack too.
    public static func selfMade(packFlavour: String, rng: inout RNG) -> Shake {
        Shake(packFlavour: flavourName(packFlavour),
              actualFlavour: flavourName(packFlavour),
              texture: rng.pick(niceTextures),
              disgusting: false)
    }

    public static func apply(_ shake: Shake, to needs: inout Needs) {
        needs.add("hunger", 45)
        needs.add("thirst", shake.disgusting ? 30 : 35)
        needs.add("mood", shake.disgusting ? -4 : 12)
        needs.add("bladder", -6)
    }

    public static func apply(_ shake: Shake, to creature: Creature) {
        creature.hunger = clampD(creature.hunger + 45)
        creature.thirst = clampD(creature.thirst + (shake.disgusting ? 25 : 30))
        creature.happy = clampD(creature.happy + (shake.disgusting ? -5 : 12))
        creature.bond = clampD(creature.bond + (shake.disgusting ? 0.5 : 1.5))
    }

    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "Optislim_sachet", desc: "Optislim sachet tearing open. Generated unless you supply optislim_sachet.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Optislim_shake", desc: "Optislim shaker rattling. Generated unless you supply optislim_shake.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Optislim_teleporter_charge", desc: "Optislim teleporter charging up. Generated unless you supply optislim_teleporter_charge.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Optislim_teleporter_arrive", desc: "Optislim shake teleporting in. Generated unless you supply optislim_teleporter_arrive.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Optislim_gulp_nice", desc: "Happy smooth Optislim gulps. Generated unless you supply optislim_gulp_nice.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Optislim_grimace", desc: "Funny grimacing at one of Michael's Optislim shakes. Generated unless you supply optislim_grimace.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Optislim_happy", desc: "Delighted sound for a lovely Optislim shake. Generated unless you supply optislim_happy.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Optislim_empty", desc: "No Optislim servings left. Generated unless you supply optislim_empty.wav", loops: false, ext: "Wav"),
    ]

    public static func plan(maker: Maker?, shakes: [Shake], joyomonName: String?,
                            viaTeleporter: Bool, intensity: String = "graphic") -> DailyLife.Plan {
        let disgusting = shakes.contains { $0.disgusting }
        let who = joyomonName.map { "you and \($0)" } ?? "you"
        let makerName = maker?.name ?? "You"
        let first = shakes.first
        let second = shakes.count > 1 ? shakes[1] : nil
        let tasteSound = disgusting ? "optislim_grimace" : "Optislim_gulp_nice"
        let tasteHaptic = disgusting ? "optislim_grimace" : "Optislim_happy"
        var stages: [DailyLife.Stage] = []
        if viaTeleporter, let maker {
            stages.append(DailyLife.Stage(
                fraction: 0, title: "Choosing the maker",
                narration: "The Optislim teleporter hums awake. \(maker.name) is making Optislim for \(who), using your own servings from your bag.",
                sound: "Optislim_teleporter_charge", haptic: "Optislim_teleporter", pan: -0.25))
            stages.append(DailyLife.Stage(
                fraction: 0.25, title: "Shaking",
                narration: maker.isMichael
                    ? "Somewhere, Michael shakes with enormous enthusiasm and complete confidence. The shaker rattles like it is trying to escape."
                    : "\(maker.name) shakes it properly: cold, smooth and not a lump in sight.",
                sound: "Optislim_shake", haptic: "Optislim_shake", pan: 0.2))
            stages.append(DailyLife.Stage(
                fraction: 0.45, title: "Teleporting in",
                narration: "The teleporter sings, sparkles, and pop: the Optislim arrives, cold and ready.",
                sound: "Optislim_teleporter_arrive", haptic: "Optislim_teleporter", pan: 0))
        } else {
            stages.append(DailyLife.Stage(
                fraction: 0, title: "Opening the sachet",
                narration: "\(makerName) \(maker == nil ? "tear" : "Tears") open the Optislim sachet in the kitchen. No generic kitchen food here: Optislim is the kai.",
                sound: "Optislim_sachet", haptic: "Optislim_shake", pan: -0.2))
            stages.append(DailyLife.Stage(
                fraction: 0.25, title: "Shaking",
                narration: "Water, lid on, shake shake shake until it is smooth and cold.",
                sound: "Optislim_shake", haptic: "Optislim_shake", pan: 0.2))
        }
        if let first {
            stages.append(DailyLife.Stage(
                fraction: 0.62, title: "Your first mouthful",
                narration: first.summary(for: "Your shake", intensity: intensity),
                sound: tasteSound, haptic: tasteHaptic, pan: -0.15))
        }
        if let second, let joyomonName {
            stages.append(DailyLife.Stage(
                fraction: 0.8, title: "\(joyomonName)'s shake",
                narration: second.summary(for: "\(joyomonName)'s shake", intensity: intensity) +
                    (second.disgusting
                        ? " \(joyomonName) pulls a face so big it deserves its own postcode."
                        : " \(joyomonName) drinks happily, tail, wings or whole self wiggling with joy."),
                sound: tasteSound, haptic: tasteHaptic, pan: 0.15))
        }
        stages.append(DailyLife.Stage(
            fraction: 0.93, title: "Finished",
            narration: disgusting
                ? "Finished. Full, slightly haunted by the texture, and grateful Michael meant well."
                : "Finished. Full, happy, and still thinking it was nicer than McDonald's.",
            sound: disgusting ? "optislim_grimace" : "Optislim_happy",
            haptic: tasteHaptic, pan: 0))
        return DailyLife.Plan(
            kind: viaTeleporter ? "optislim_teleporter" : "Optislim",
            title: viaTeleporter ? "Optislim teleporter" : "Making Optislim in the kitchen",
            minutes: viaTeleporter ? 12 : 10,
            stages: stages,
            repeatSound: disgusting ? "optislim_grimace" : "Optislim_gulp_nice",
            repeatHaptic: tasteHaptic,
            repeatInterval: 3.0,
            repeatSounds: ["optislim_shake", tasteSound],
            repeatHaptics: ["optislim_shake", tasteHaptic])
    }
}

extension GameApp {
    /// One starter box so the kitchen/teleporter work on first test;
    /// after that, Chemist Warehouse is the refill route.
    func ensureOptislimStarterStock() {
        guard d.started, !d.flags.contains("optislim_starter_stock") else { return }
        d.flags.insert("optislim_starter_stock")
        if optislimServings == 0 { d.add(Optislim.servingID(flavour: "Chocolate"), 7) }
        save()
    }

    public var optislimServings: Int {
        Optislim.flavours.reduce(0) { $0 + d.count(Optislim.servingID(flavour: $1.id)) }
    }

    public var optislimStockText: String {
        let parts = Optislim.flavours.compactMap { flavour -> String? in
            let n = d.count(Optislim.servingID(flavour: flavour.id))
            return n > 0 ? "\(n) \(flavour.name)" : nil
        }
        if parts.isEmpty { return "no Optislim servings" }
        return "\(optislimServings) Optislim \(optislimServings == 1 ? "serving" : "Servings"): " + parts.joined(separator: ", ")
    }

    func optislimPackFlavours(count: Int) -> [String]? {
        guard optislimServings >= count else { return nil }
        var left = count
        var out: [String] = []
        for flavour in Optislim.flavours where left > 0 {
            let take = min(left, d.count(Optislim.servingID(flavour: flavour.id)))
            out += Array(repeating: flavour.id, count: take)
            left -= take
        }
        return out.count == count ? out : nil
    }

    func sayNoOptislim(needed: Int) {
        sfx("optislim_empty"); haptic("optislim_grimace")
        say("No Optislim to make that with. You need \(needed) \(needed == 1 ? "serving" : "Servings") and you have \(optislimStockText). Chemist Warehouse sells Optislim in its Optislim department: buy a sachet or a box, then come back to the kitchen or the Optislim teleporter.", true)
    }

    /// Kitchen: Optislim instead of generic food. Water and tea stay.
    func openKitchenOptislim() {
        let lead = d.team.first
        var items: [MenuItem] = [
            MenuItem(label: { [unowned self] in "Make Optislim for yourself, 1 serving, about 10 minutes. You have \(self.optislimStockText)." },
                     { [unowned self] in self.serveOptislim(maker: nil, includeJoyomon: false, viaTeleporter: false) }),
        ]
        if let lead {
            items.append(MenuItem(
                label: { [unowned self] in "Make Optislim for you and \(lead.name), 2 servings, about 10 minutes. You have \(self.optislimStockText)." },
                { [unowned self] in self.serveOptislim(maker: nil, includeJoyomon: true, viaTeleporter: false) }))
        }
        items.append(MenuItem(
            label: { [unowned self] in "Optislim teleporter, choose who makes it for you\(lead.map { " and \($0.name)" } ?? ""). You have \(self.optislimStockText)." },
            { [unowned self] in self.openOptislimTeleporter(source: "Kitchen") }))
        items.append(MenuItem("A glass of water, about 3 minutes", { [unowned self] in self.kitchenDrink(name: "A glass of water", thirst: 50, minutes: 3, hot: false) }))
        items.append(MenuItem("A cup of tea, about 10 minutes", { [unowned self] in self.kitchenDrink(name: "A cup of tea", thirst: 30, minutes: 10, hot: true) }))
        items.append(MenuItem("Kitchen scales, weigh myself or my Joyomon", { [unowned self] in self.scalesMenu(kitchen: true) }))
        items.append(MenuItem(label: { [unowned self] in "Check Optislim stock: \(self.optislimStockText). Refill at Chemist Warehouse." },
                              { [unowned self] in self.say("Optislim stock: \(self.optislimStockText). Chemist Warehouse has the Optislim department when you need more.", true) }))
        push(menu("Kitchen", items,
                  intro: "The kitchen food is Optislim now. Make it yourself, use the Optislim teleporter and choose who makes it, or have water or tea. You have \(optislimStockText)."))
    }

    func kitchenDrink(name: String, thirst: Double, minutes: Int, hot: Bool) {
        let plan = DailyLife.drinking(name: name, minutes: minutes, hot: hot)
        startDailyLife(plan) { [unowned self] in
            self.d.needs.add("thirst", thirst); self.d.needs.add("mood", 3)
            if thirst > 20 { self.d.needs.add("bladder", -6) }
            self.passTime(minutes)
            self.say("You have \(name). Drink: \(Needs.word("thirst", self.d.needs.thirst)). It is now \(self.d.timeText).", true)
            self.save()
        }
    }

    public func openOptislimTeleporter(source: String) {
        let lead = d.team.first
        let needed = lead == nil ? 1 : 2
        var items = Optislim.makers.map { maker in
            MenuItem(label: { [unowned self] in "\(maker.menuLabel). Uses \(needed) of your servings; you have \(self.optislimStockText)." },
                     { [unowned self] in self.serveOptislim(maker: maker, includeJoyomon: lead != nil, viaTeleporter: true) },
                     info: { maker.isMichael
                        ? "Michael makes them disgusting, with random textures and random flavours that do not match the pack. He means well."
                        : "\(maker.name) makes them smooth, the flavour matches the pack, and nicer than McDonald's shakes." })
        }
        items.append(MenuItem("Cancel, back", { [unowned self] in self.pop() }))
        let m = menu("Optislim teleporter", items,
                     intro: "Choose who makes the Optislim for you\(lead.map { " and \($0.name)" } ?? ""). It uses \(needed) \(needed == 1 ? "serving" : "Servings") from your bag; you have \(optislimStockText). Michael's are disgusting with random textures and flavours that do not match the pack. Everyone else's are smooth, match the pack, and nicer than McDonald's. Cancel goes back.")
        push(m)
        if optislimServings < needed { sayNoOptislim(needed: needed) }
    }

    func serveOptislim(maker: Optislim.Maker?, includeJoyomon: Bool, viaTeleporter: Bool) {
        let lead = includeJoyomon ? d.team.first : nil
        let needed = lead == nil ? 1 : 2
        guard let packFlavours = optislimPackFlavours(count: needed) else {
            sayNoOptislim(needed: needed)
            return
        }
        var shakes: [Optislim.Shake] = []
        for flavour in packFlavours {
            if let maker {
                shakes.append(Optislim.roll(maker: maker, packFlavour: flavour, rng: &rng))
            } else {
                shakes.append(Optislim.selfMade(packFlavour: flavour, rng: &rng))
            }
        }
        let plan = Optislim.plan(maker: maker, shakes: shakes, joyomonName: lead?.name,
                                 viaTeleporter: viaTeleporter, intensity: set.description_intensity)
        startDailyLife(plan) { [unowned self] in
            // Consume only on completion/skip, like eating and services.
            for flavour in packFlavours { self.d.add(Optislim.servingID(flavour: flavour), -1) }
            if let first = shakes.first { Optislim.apply(first, to: &self.d.needs) }
            if shakes.count > 1, let lead { Optislim.apply(shakes[1], to: lead) }
            self.passTime(plan.minutes)
            let disgusting = shakes.contains { $0.disgusting }
            self.sfx(disgusting ? "optislim_grimace" : "Optislim_happy")
            self.haptic(disgusting ? "optislim_grimace" : "Optislim_happy")
            if let maker {
                self.sayAs("\(maker.name): \(maker.line)", speaker: maker.speaker, true)
            }
            var summary = shakes.enumerated().map { index, shake in
                shake.summary(for: index == 0 ? "Your shake" : "\(lead?.name ?? "Your Joyomon")'s shake",
                              intensity: self.set.description_intensity)
            }.joined(separator: " ")
            // Sickness: Michael's while sick is extra grim; a nice shake comforts.
            if self.currentSickness != nil {
                if disgusting {
                    self.d.needs.add("mood", -8); self.d.needs.add("thirst", -5)
                    summary += " While sick, Michael's shake is extra grim: nausea rolls, your stomach churns, and you sit very still until it settles. Bless him, he meant well."
                } else {
                    self.d.needs.add("mood", 8); self.d.needs.add("energy", 6)
                    summary += " While sick, that lovely smooth shake is real comfort: cool, gentle kai that stays down and helps."
                    self.recoveryProgress()
                }
            }
            summary += " Food: \(Needs.word("hunger", self.d.needs.hunger)). Drink: \(Needs.word("thirst", self.d.needs.thirst)). Mood: \(Needs.word("mood", self.d.needs.mood))."
            if let lead { summary += " \(lead.name): food \(lead.careWord(lead.hunger)), happiness \(lead.careWord(lead.happy))." }
            summary += " Optislim left: \(self.optislimStockText). It is now \(self.d.timeText)."
            self.say(summary, maker == nil)
            self.save()
        }
    }
}
