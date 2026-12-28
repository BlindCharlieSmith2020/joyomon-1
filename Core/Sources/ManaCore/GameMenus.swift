// SPDX-License-Identifier: GPL-2.0-or-later
// Menus: the title screen and a new game, the pause menu, team and care, the bag, the JoyoDex, storage, shops,
// the bathroom, kitchen, wardrobe and bed, settings, the type chart, help and credits.
import Foundation

public let HELP_LINES: [String] = [
    "Controls and help. Up and Down read this list. Escape goes back.",
    "Everything can be played with a Bluetooth keyboard, a DualSense or other controller, or touch gestures on the game area. VoiceOver works, and the game area takes gestures directly.",
    "Walking. Keyboard: arrow keys walk one square; hold to keep walking. Shift and an arrow turns without moving. Comma turns left on the spot and full stop turns right, without stepping. Controller: D-pad or left stick walk, right stick left and right turns on the spot. Touch: swipe with one finger; keep your finger down to keep walking.",
    "Wall sonar. While you explore, four soft continuous tones tell you where the walls are, Manamon-style: north is a low 220 hertz tone in the centre, south is lower still at about 147 hertz in the centre, west is 440 hertz in your left ear and east is 880 hertz in your right ear. The closer a wall, building, tree or deep water is in that direction, the louder its tone; walk towards it and it swells, walk away and it fades. Doors you can walk through do not sing. Sonar and beacon loops pause while you talk to people or use menus, then resume when you return to exploring. Settings has Wall sonar on or off, its volume and how many steps it can hear. The nearest door or exit also chimes softly from its direction, louder as you approach: that is the door beacon, and Settings can turn it off too. To use your own sonar sounds, put wall_north.wav, wall_south.wav, wall_west.wav or wall_east.wav in the Sounds folder (land.wav and water.wav work too) and choose Reload sounds; with no files there, the game generates the tones itself.",
    "Walk into doors and exits to go through them. Footsteps change with the ground: grass, tall grass, gravel, sand, boardwalk, tiles, carpet, snow, mud, water, road and rock. A soft thud means a wall ahead.",
    "Interact. Enter or Space, Cross on the controller, or a one-finger double tap: talk to the person in front of you, read a sign, or use what's ahead, like a shower, toilet, basin, bed, kitchen, wardrobe, clinic counter, shop counter or storage terminal.",
    "Beacon sounds. Like Manamon, people, doors, chests and hidden treasures, healing places, shops and useful objects each sing continuously from where they stand: the sound pans towards them, swells as you approach and fades as you leave. Settings has Beacon sounds on or off, volume and range, and Learn sounds teaches every loop by ear.",
    "Looking around. L, Circle, or a two-finger swipe down: what's north, east, south and west. V, Square, or a two-finger tap: beacon scan, people, doors and objects nearest first, each with its distance in steps and compass bearing. C, L2, or a three-finger tap: where you are. O, Triangle, or a two-finger swipe up: your current goal.",
    "Getting places. Left and right brackets, L1 and R1, or two-finger swipes left and right: pick a nearby place, person or door. G, L3, or a two-finger double tap: walk there automatically. Any key stops.",
    "Status. N, the touchpad button, or a three-finger swipe down: how you're feeling. K: your team's health and care. T, R2, or a three-finger swipe up: the time and your money. R, R3, or a three-finger swipe right: repeat the last message. Shift R or a three-finger swipe left: recent messages.",
    "Shops. Enter on an item opens Buy one, Buy a quantity (type how many), and Sell one or a quantity for half price, for things you are carrying that a shop will take. Key items cannot be sold.",
    "Menus. Escape, Options, or a two-finger touch and hold: the game menu. P: team. B: bag. S: save. In menus, Up and Down move, Enter chooses, Escape goes back, Left and Right change settings, I gives more information, and a letter jumps to items starting with it. L1 and R1 jump by ten.",
    "Touch in menus: swipe up and down to move, left and right to change a setting, double tap to choose, single tap to hear the item again, two-finger tap for more information, two-finger touch and hold to go back.",
    "Battles. Choose Fight, Bag, Joyomon or Run. In the moves list each move says its type, uses left and whether it's super effective. H says everyone's health. I describes the wild or trainer's Joyomon. Enter skips ahead in the battle commentary.",
    "Catching. Weaken a wild Joyomon, then throw a Nest Pod from the Bag. Afterwards you can give it a nickname, typed in an accessible text field. Macrons are fine. Rename any time from its summary in the Team menu.",
    "Evolution. When a Joyomon is ready it starts evolving. Press Escape, Circle, or a two-finger touch and hold during the shimmer to stop it. It will try again at its next level up. Some evolve when your bond is strong, at night, in daytime, near Tongariro, beside the sea, high in the mountains, or with an item.",
    "Looking after yourself. Hunger, thirst, energy, hygiene, bathroom and mood change as you play. Showers, toilets and basins are in your home, clinics and cafés. Eat at home, buy kai at dairies and cafés, and sleep in beds. Low needs only make you walk a little slower. Change or turn them off in Settings.",
    "Looking after your Joyomon. In the Team menu choose Care to feed, water, groom, bathe, toilet, play with, pat or rest them. Every species has its own favourite foods. Well-cared-for Joyomon battle better, listen to you, and grow closer, and some evolve through a close bond.",
    "Travel. Walk the routes between towns. After the third badge, the travel desk in any clinic offers the intercity coach between towns you've visited. Later come ferries across Cook Strait and Foveaux Strait, and finally flights.",
    "Controller summary. Cross: interact or choose. Circle: look around, or back in menus. Square: nearby list, or more info in menus. Triangle: goal, or health in battle. L1 and R1: pick a place, or page in menus. L2: where am I. R2: time and money. L3: walk to the picked place. R3: repeat. Touchpad button: how you're feeling. Options: game menu. Create: this help.",
    "Four-finger tap or Control stops speech. Three-finger double tap or F1 opens this help.",
    "Custom sounds and music. In the Files app open On My iPad or iPhone, Joyomon, Sounds. Sound list.txt names every sound and music track. Put a file with the same name in the Sounds folder to replace it, then choose Reload sounds in Settings.",
]

extension GameApp {
    // MARK: title and new game

    public func titleMenu() -> MenuScreen {
        music("mus_title")
        ambience(nil)
        host?.loops([]); silenceSonar()
        let m = MenuScreen(self, APP_TITLE, [], intro: "Version \(APP_VERSION). A fan-made audio adventure set in Aotearoa New Zealand.")
        m.builder = { [unowned self] in
            var items = [MenuItem]()
            if self.store.exists {
                items.append(MenuItem("Continue: \(self.d.name), \(plural(self.d.badges, "badge")), \(World.maps[self.d.map]?.name ?? ""), played \(Int(self.d.playSeconds / 60)) minutes", { [unowned self] in self.continueGame() }))
            }
            items.append(MenuItem("New game", { [unowned self] in self.newGameAsk() }))
            items.append(MenuItem("Settings", { [unowned self] in self.openSettings() }))
            items.append(MenuItem("Controls and help", { [unowned self] in self.showHelp() }))
            items.append(MenuItem("About", { [unowned self] in self.push(Reader(self, "About", self.aboutLines())) }))
            return items
        }
        m.canGoBack = false
        return m
    }

    public func aboutLines() -> [String] {
        ["\(APP_TITLE), version \(APP_VERSION), build \(APP_BUILD).",
         "A fan-inspired audio adventure for personal use, set in Aotearoa New Zealand. Every creature, character, map and story line is original and made for this game.",
         "Sounds: CC0 1.0 from Freesound, Kenney.nl and OpenGameArt. Credits for every sound are in credits.csv.",
         "Inspired by the spirit of audio games like VGStorm's Manamon series, with thanks. Not affiliated with or endorsed by VGStorm.",
         "\(Dex.all.count) Joyomon, \(Story.chapters.count) chapters, \(Story.towns.count) towns and \(World.maps.count) places.",
         "Buildings, shops, Kingdom Halls and street names of the real places: (c) OpenStreetMap contributors, available under the Open Database Licence (ODbL 1.0), openstreetmap.org/copyright. The insides of buildings, the people in them and the lines they say are invented for the game.",
         "Ride, zoo and park sounds and their vibration patterns are synthesised for the game by tools/rides.py and are free software under the GNU General Public License, version 2 or later.",
         "Free software under the GNU General Public License, version 2 or later."]
    }

    func continueGame() {
        music(nil)
        enterWorld()
    }

    func newGameAsk() {
        if store.exists {
            ask("Start a new game? Your saved game will be replaced when you next save.") { [unowned self] yes in
                if yes { self.newGame() } else { self.resumeTop() }
            }
        } else { newGame() }
    }

    func newGame() {
        let keep = set
        d = SaveData()
        d.settings = keep
        d.rngSeed = rng.next()
        dialog([("Professor Kingi", "Kia ora, and welcome to Aotearoa! My name is Anahera Kingi, but everyone calls me Professor Kingi."),
                ("Professor Kingi", "These islands are home to Joyomon, amazing creatures found nowhere else on Earth. Birds that sing like bells, ancient reptiles, penguins, dolphins and more."),
                ("Professor Kingi", "Some people battle with them, some study them, and the best of us look after them. But first, tell me a little about yourself.")]) { [unowned self] in
            let m = self.menu("Are you a boy, a girl, or neither?", [
                MenuItem("A boy", { [unowned self] in self.d.gender = "boy"; self.popQuiet(); self.askName() }),
                MenuItem("A girl", { [unowned self] in self.d.gender = "girl"; self.popQuiet(); self.askName() }),
                MenuItem("Neither, use they and them", { [unowned self] in self.d.gender = "neither"; self.popQuiet(); self.askName() }),
            ], canGoBack: false)
            self.push(m)
        }
    }

    func askName() {
        requestText(title: "Your name", message: "What's your name? Up to 12 letters.", initial: "Charlie") { [unowned self] t in
            let n = String((t ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(12))
            self.d.name = n.isEmpty ? "Charlie" : n
            self.dialog([("Professor Kingi", self.fill("\(self.d.name)! What a great name. You live in Whangārei, in Northland, with your mum Mere and your little brother Nikau.")),
                         ("Professor Kingi", "Come and see me at my lab today. I have a Joyomon who would love to meet you."),
                         (nil, "Your adventure begins. You wake up at home in Whangārei. Press O any time for your goal, and F1 for help.")]) { [unowned self] in
                self.d.started = true
                self.d.map = "whangarei_home"
                self.d.x = 2; self.d.y = 2; self.d.facing = .south
                self.d.lastClinic = "whangarei_home"
                self.ensureOptislimStarterStock()
                self.save()
                self.music(nil)
                self.enterWorld()
            }
        }
    }

    // MARK: pause menu

    public func openPauseMenu() {
        var items = [
            MenuItem(label: { [unowned self] in "Team, \(plural(self.d.team.count, "Joyomon"))" }, { [unowned self] in self.openTeam() }),
            MenuItem("Bag", { [unowned self] in self.openBag() }),
            MenuItem(label: { [unowned self] in "NZ Joyomon catalogue, 54,000 types, \(self.d.seen.filter { $0.hasPrefix("nz") }.count) seen" }, { [unowned self] in self.openNZCatalogue() }),
            MenuItem(label: { [unowned self] in self.d.pets.isEmpty ? "Pets, adopt at the Pet Shelter" : "Pets, \(self.d.pets.map(\.name).joined(separator: ", ")) following you" }, { [unowned self] in self.openPets() }),
            MenuItem(label: { [unowned self] in "Voice chat with \(self.d.name)" }, { [unowned self] in self.openVoiceChat() }),
            MenuItem(label: { [unowned self] in "Villains, \(Villains.badgesEarned(self.d.villainStates).count) of 4 factions defeated" }, { [unowned self] in self.openVillains() }),
            MenuItem(label: { [unowned self] in "JoyoDex, \(self.d.seen.count) seen, \(self.d.caught.count) caught of \(Dex.all.count)" }, { [unowned self] in self.openDex() }),
            MenuItem(label: { [unowned self] in
                if let s = self.currentSensation { return "How you're feeling, \(s.name), care choices" }
                return self.currentSickness.map { "How you're feeling, recovering from \($0.name)" } ?? "How you're feeling"
            }, { [unowned self] in self.openFeeling() }),
            MenuItem(label: { [unowned self] in
                self.inRealityBedroom ? "Reality Portal back to the Joyomon Clinic, in-game"
                    : self.inClinic ? "Reality Portal to Charlie's bedroom, in-game, rest and save"
                    : "Reality Portal, in every Joyomon Clinic waiting area"
            }, { [unowned self] in
                if self.inClinic || self.inRealityBedroom { self.openRealityPortal() }
                else { self.say("The Reality Portal stands in every Joyomon Clinic waiting area, singing its beacon while you walk. It leads to Charlie's bedroom inside the game, where you can rest and save, then step back to the same clinic.", true) }
            }),
            MenuItem("Goal", { [unowned self] in self.say(self.objectiveText(), true) }),
            MenuItem("Story so far", { [unowned self] in self.storySoFar() }),
            MenuItem(label: { [unowned self] in "Trainer card: \(self.d.name), \(plural(self.d.badges, "badge")), $\(self.d.money)" }, { [unowned self] in self.trainerCard() }),
            MenuItem("Type chart", { [unowned self] in self.openTypeChart() }),
            MenuItem(label: { [unowned self] in self.d.appointments.isEmpty ? "Services, doctor, hospital and shops" : "Services, doctor, hospital and shops, \(self.d.appointments.count) appointments booked" }, { [unowned self] in self.openServices() }),
            MenuItem("NorthAble, Lynkz day programme", { [unowned self] in self.openNorthAble() }),
            MenuItem("Chemist Warehouse", { [unowned self] in self.openChemistWarehouse() }),
            MenuItem(label: { [unowned self] in self.d.count("windows_laptop") > 0 ? "Windows laptop, \(self.d.laptopModel)" : "Noel Leeming, buy a Windows laptop" }, { [unowned self] in self.d.count("windows_laptop") > 0 ? self.openWindowsLaptop() : self.openNoelLeeming() }),
            MenuItem(label: { [unowned self] in "Customise \(self.d.name) and my devices" }, { [unowned self] in self.customiseCharacter { self.openPauseMenu() } }),
            MenuItem("Save game", { [unowned self] in self.saveGame() }),
            MenuItem("Settings", { [unowned self] in self.openSettings() }),
            MenuItem("Controls and help", { [unowned self] in self.showHelp() }),
            MenuItem("Save and go to the title screen", { [unowned self] in self.save(); self.stack = []; self.push(self.titleMenu()) }),
        ]
        if hasIPad { items.insert(MenuItem(label: { [unowned self] in self.d.flags.contains("ipad_setup") ? "iPad" + (self.updateAvailable ? ", software update available" : "") : "iPad, not set up yet" }, { [unowned self] in self.openIPad() }), at: 2) }
        items.insert(MenuItem(label: { [unowned self] in self.hasIPhone ? (self.d.flags.contains("iphone_setup") ? "iPhone 18 Pro" : "iPhone 18 Pro, not set up yet") : "One NZ shop, buy an iPhone 18 Pro" },
                              { [unowned self] in self.hasIPhone ? self.openIPhone() : self.openOneNZ() }), at: 3)
        push(menu("Game menu", items, intro: "It's \(d.timeText)."))
    }

    public func saveGame() {
        save()
        sfx("save")
        say("Game saved. \(d.name), \(currentMap.name), \(d.timeText).", true)
    }

    func storySoFar() {
        let ch = Story.chapter(for: d.flags)
        var lines = Story.chapters.prefix(ch).map { "Chapter \($0.num): \($0.title). \($0.blurb)" }
        lines.append("Now: " + objectiveText())
        lines.append("Chapters to come: \(Story.chapters.count - ch).")
        push(Reader(self, "Story so far", lines))
    }

    func trainerCard() {
        let badges = (1...8).filter { d.flags.contains("badge\($0)") }.map { BADGE_NAMES[$0 - 1] }
        let travel = ["bus": "coach", "ferry": "ferry", "flight": "flights"].filter { d.unlocked.contains($0.key) }.map { $0.value }.sorted()
        let lines = ["\(d.name). Money $\(d.money). Played \(Int(d.playSeconds / 60)) minutes. Day \(d.day).",
                     badges.isEmpty ? "No badges yet." : "Badges: " + joinAnd(badges) + ".",
                     "Towns visited: " + joinAnd(Story.towns.filter { d.visited.contains($0.id) }.map { $0.name }) + ".",
                     travel.isEmpty ? "No fast travel yet." : "Fast travel: " + joinAnd(travel) + ".",
                     "JoyoDex: \(d.seen.count) seen, \(d.caught.count) caught, of \(Dex.all.count)."]
        push(Reader(self, "Trainer card", lines))
    }

    func openTypeChart() {
        var items = PType.allCases.map { t in MenuItem(label: { "\(t.name): " + TypeChart.describeAttack(t) }) }
        items.insert(MenuItem(label: { [unowned self] in
            self.d.team.isEmpty ? "Your team: none yet." : "Your team. " + self.d.team.map { "\($0.name), \($0.displayTypes()): " + TypeChart.describeDefence($0.types) }.joined(separator: " ")
        }), at: 0)
        push(menu("Type chart", items, intro: "Each type and what its moves are strong and weak against. Some Joyomon change type when they evolve."))
    }

    // MARK: team and care

    public func openTeam() {
        let m = MenuScreen(self, "Team", [], intro: "Enter for options.")
        m.builder = { [unowned self] in
            self.d.team.enumerated().map { (i, c) in
                MenuItem(label: { "\(c.name), level \(c.level), \(c.hp) of \(c.maxHP) health\(c.fainted ? ", fainted" : ""). \(c.careSummary())" }, { [unowned self] in self.creatureMenu(c, index: i) }, info: { c.fullSummary() })
            }
        }
        push(m)
    }

    func creatureMenu(_ c: Creature, index: Int) {
        let m = MenuScreen(self, c.name, [])
        m.builder = { [unowned self] in
            var items = [
                MenuItem("Summary", { [unowned self] in self.say(c.fullSummary(), true) }),
                MenuItem("Care", { [unowned self] in self.careMenu(c) }),
                MenuItem("Rename", { [unowned self] in self.rename(c) { self.resumeTop() } }),
                MenuItem("Listen to \(c.their) call", { [unowned self] in self.sfx(c.sp.callKey); self.say(c.name, false) }),
                MenuItem("Moves", { [unowned self] in self.push(Reader(self, "\(c.name)'s moves", c.moves.map { Moves.describe($0.move) + " \($0.pp) of \($0.move.pp) uses left." })) }),
                MenuItem("Use an item", { [unowned self] in self.openBag(target: c) }),
                MenuItem(label: { "Evolution: " + self.evoInfo(c) }),
            ]
            if index > 0 && index < self.d.team.count {
                items.append(MenuItem("Move to the front of your team", { [unowned self] in
                    if let i = self.d.team.firstIndex(where: { $0 === c }) { self.d.team.remove(at: i); self.d.team.insert(c, at: 0) }
                    self.say("\(c.name) now leads your team.", true)
                    self.pop()
                }))
            }
            return items
        }
        push(m)
    }

    func evoInfo(_ c: Creature) -> String {
        let evos = c.sp.evo.filter { Dex.evoTarget($0) != c.species }
        if evos.isEmpty {
            if c.sp.legendary { return "\(c.sp.name) doesn't evolve, but an Aurora Shard switches it to its ascended form." }
            return "\(c.sp.name) is fully evolved."
        }
        return evos.map { Dex.evoText($0) }.joined(separator: " ") + " Bond now: \(c.bondWord)."
    }

    public func careMenu(_ c: Creature) {
        let m = MenuScreen(self, "Care for \(c.name)", [], intro: c.careSummary())
        m.builder = { [unowned self] in
            [
                MenuItem(label: { "Feed. Hunger: \(c.careWord(c.hunger))" }, { [unowned self] in self.feedMenu(c) }),
                MenuItem(label: { "Give water, about 3 minutes. Thirst: \(c.careWord(c.thirst))" }, { [unowned self] in
                    let plan = Realified.carePlan(action: "water", name: c.name)
                    self.startDailyLife(plan) { [unowned self] in
                        self.passTime(plan.minutes); self.say(Care.water(c), true); self.save()
                    }
                }),
                MenuItem(label: { "Groom, about 15 minutes. Cleanliness: \(c.careWord(c.clean))" }, { [unowned self] in
                    guard self.d.count("care_kit") > 0 else { self.say("You need a care kit to groom \(c.name).", true); return }
                    let plan = Realified.carePlan(action: "groom", name: c.name)
                    self.startDailyLife(plan) { [unowned self] in
                        self.passTime(plan.minutes); self.say(Care.groom(c), true); self.save()
                    }
                }),
                MenuItem("Bathe, about 20 minutes", { [unowned self] in
                    let m = self.currentMap
                    let ok = m.indoor && (m.id.hasSuffix("_clinic") || m.id.hasSuffix("_home")) || self.nearest(["w", "~"], radius: 1) != nil
                    guard ok else { self.say("Find a clinic, your home, or some water to bathe \(c.name).", true); return }
                    let plan = Realified.carePlan(action: "bathe", name: c.name)
                    self.startDailyLife(plan) { [unowned self] in
                        self.passTime(plan.minutes); self.say(Care.bathe(c), true); self.save()
                    }
                }),
                MenuItem(label: { "Toilet break, defecating, about \(Realified.defecationMinutes(thirst: c.thirst, hunger: c.hunger)) minutes depending on \(c.name)'s body" }, { [unowned self] in
                    let plan = Realified.carePlan(action: "toilet", name: c.name, hunger: c.hunger, thirst: c.thirst)
                    self.startDailyLife(plan) { [unowned self] in
                        self.passTime(plan.minutes); self.say(Care.toilet(c), true); self.save()
                    }
                }),
                MenuItem(label: { "Play, about 15 minutes. Happiness: \(c.careWord(c.happy))" }, { [unowned self] in
                    self.sfx(c.sp.callKey, vol: 0.7)
                    let plan = Realified.carePlan(action: "play", name: c.name)
                    self.startDailyLife(plan) { [unowned self] in
                        self.passTime(plan.minutes); self.say(Care.play(c), true); self.save()
                    }
                }),
                MenuItem("Pat, a few minutes", { [unowned self] in
                    let plan = Realified.carePlan(action: "pat", name: c.name)
                    self.startDailyLife(plan) { [unowned self] in
                        self.passTime(plan.minutes); self.say(Care.pat(c), true); self.save()
                    }
                }),
                MenuItem(label: { "Rest for half an hour. Energy: \(c.careWord(c.energy))" }, { [unowned self] in
                    let plan = Realified.carePlan(action: "rest", name: c.name)
                    self.startDailyLife(plan) { [unowned self] in
                        self.passTime(plan.minutes); self.say(Care.rest(c), true); self.save()
                    }
                }),
                MenuItem(label: { "How \(c.name) is doing" }, { [unowned self] in self.say("\(c.careSummary()) Bond: \(c.bondWord). Favourite foods: \(joinAnd(c.sp.diet.map { $0.rawValue }.sorted())).", true) }),
            ]
        }
        push(m)
    }

    func feedMenu(_ c: Creature) {
        let foods = Items.all.filter { if case .feed = $0.kind { return self.d.count($0.id) > 0 }; return false }
        if foods.isEmpty { say("You don't have any Joyomon food. Clinic shops sell it. \(c.name) likes \(joinAnd(c.sp.diet.map { $0.rawValue }.sorted())).", true); return }
        let items = foods.map { it in
            MenuItem(label: { [unowned self] in "\(it.name), \(self.d.count(it.id)) left, about 10 minutes" }, { [unowned self] in
                guard case .feed(let kind) = it.kind else { return }
                guard c.sp.diet.contains(kind) else {
                    let (text, _) = Care.feed(c, food: kind)
                    self.sfx("menu_edge"); self.say(text, true); return
                }
                let plan = Realified.carePlan(action: "feed", name: c.name)
                self.startDailyLife(plan) { [unowned self] in
                    let (text, ok) = Care.feed(c, food: kind)
                    if ok { self.d.add(it.id, -1) }
                    self.passTime(plan.minutes)
                    self.say(text, true); self.save()
                    if ok { self.popQuiet(); self.resumeQuiet() }
                }
            }, info: { it.desc })
        }
        push(menu("Feed \(c.name)", items, intro: "\(c.name) likes \(joinAnd(c.sp.diet.map { $0.rawValue }.sorted()))."))
    }

    // MARK: bag

    public func openBag(target: Creature? = nil) {
        let m = MenuScreen(self, target.map { "Use an item on \($0.name)" } ?? "Bag", [], intro: "Enter uses an item. I describes it.")
        m.builder = { [unowned self] in
            Items.all.filter { self.d.count($0.id) > 0 }.map { it in
                MenuItem(label: { [unowned self] in "\(it.name), \(self.d.count(it.id))" }, { [unowned self] in self.useItem(it, target: target) }, info: { it.desc })
            }
        }
        push(m)
    }

    func pickCreature(_ title: String, _ k: @escaping (Creature) -> Void) {
        let items = d.team.map { c in MenuItem("\(c.name), level \(c.level), \(c.hp) of \(c.maxHP) health\(c.fainted ? ", fainted" : "")", { [unowned self] in self.popQuiet(); k(c) }) }
        push(menu(title, items))
    }

    func useItem(_ it: Item, target: Creature?) {
        func withTarget(_ k: @escaping (Creature) -> Void) {
            if let t = target { k(t) } else { pickCreature("Use \(it.name) on") { k($0) } }
        }
        switch it.kind {
        case .pod: say("Nest Pods are for wild Joyomon. Use them in a battle.", true)
        case .key:
            if it.id == Extras.ipadID { openIPad() } else if it.id == OneNZ.phoneID { openIPhone() } else if it.id == "windows_laptop" { openWindowsLaptop() } else if it.id == "orbit_reader_40" { orbitReader() } else { say(it.desc, true) }
        case .levelUp(let n):
            withTarget { [unowned self] c in
                guard c.level < 100 else { self.say("\(c.name) is already level 100.", true); return }
                self.d.add(it.id, -1)
                self.growCreature(c, n) { self.resumeQuiet() }
            }
        case .meal(let hunger, let thirst, let mood, let drink):
            let plan = drink
                ? DailyLife.drinking(name: it.name.lowercased(), minutes: DailyLife.drinkMinutes(id: it.id),
                                     fizzy: it.id == "lp", hot: ["flat_white", "flat_white_large", "hot_chocolate", "coffee_jar", "tea_box"].contains(it.id))
                : DailyLife.eating(name: it.name.lowercased(), minutes: DailyLife.foodMinutes(id: it.id, hunger: hunger),
                                   crunchy: ["chips_packet", "kumara_chips", "afghan", "weetbix", "apples_bag"].contains(it.id))
            startDailyLife(plan) { [unowned self] in
                self.d.add(it.id, -1)
                self.d.needs.add("hunger", hunger); self.d.needs.add("thirst", thirst); self.d.needs.add("mood", mood)
                self.d.needs.add("bladder", drink ? -8 : -3)
                self.passTime(plan.minutes)
                self.say("You \(drink ? "drink" : "eat") the \(it.name.lowercased()). \(drink ? "Refreshing!" : "Delicious!") Food: \(Needs.word("hunger", self.d.needs.hunger)). Drink: \(Needs.word("thirst", self.d.needs.thirst)). It is now \(self.d.timeText).", true)
                self.save(); self.resumeQuiet()
            }
        case .feed:
            withTarget { [unowned self] c in
                guard case .feed(let kind) = it.kind else { return }
                guard c.sp.diet.contains(kind) else {
                    let (text, _) = Care.feed(c, food: kind)
                    self.sfx("menu_edge"); self.say(text, true); self.resumeQuiet(); return
                }
                let plan = Realified.carePlan(action: "feed", name: c.name)
                self.startDailyLife(plan) { [unowned self] in
                    let (text, ok) = Care.feed(c, food: kind)
                    if ok { self.d.add(it.id, -1) }
                    self.passTime(plan.minutes)
                    self.say(text, true); self.save(); self.resumeQuiet()
                }
            }
        case .heal, .revive, .cure:
            withTarget { [unowned self] c in
                if case .revive = it.kind, !c.fainted { self.say("\(c.name) hasn't fainted.", true); return }
                if case .heal = it.kind, c.fainted || c.hp >= c.maxHP { self.say(c.fainted ? "\(c.name) has fainted." : "\(c.name) is already at full health.", true); return }
                self.d.add(it.id, -1)
                let b = Battle(trainer: nil, mine: [c], foes: [c], rng: self.rng)
                b.useItem(it.id, on: c)
                self.sfx("heal_hp"); self.haptic("heal")
                self.say(b.events.map { $0.text }.joined(separator: " "), true)
            }
        case .evoStone:
            withTarget { [unowned self] c in
                guard let to = c.itemEvolution(it.id) else { self.say("It has no effect on \(c.name).", true); return }
                let scene = EvolutionScene(creature: c, to: to, byItem: it.id, intensity: set.description_intensity)
                self.push(EvolutionScreen(self, scene: scene) { evolved in
                    if evolved { self.d.add(it.id, -1) }
                    self.resumeTop()
                })
            }
        case .formStone:
            withTarget { [unowned self] c in
                let isPebble = it.id == "geyser_pebble"
                let fits = isPebble ? c.species == "koura" : c.sp.legendary
                guard fits, c.sp.forms.count > 1 else { self.say("It has no effect on \(c.name).", true); return }
                c.form = c.form == 0 ? 1 : 0
                self.music(nil)
                self.sfx("type_change"); self.haptic("type_change")
                let formName = c.formName.isEmpty ? "normal" : c.formName
                self.sfx(c.form == 1 && c.sp.legendary ? "call_\(c.species)_ascended" : c.sp.callKey)
                self.say("\(c.name) shimmers and changes to \(c.their) \(formName) form! \(c.displayTypes()) type.", true)
                self.resumeQuiet()
            }
        }
    }

    // MARK: JoyoDex

    func openDex() {
        let items = Dex.ordered.map { sp -> MenuItem in
            let n = Dex.number(sp.key)
            return MenuItem(label: { [unowned self] in
                if self.d.caught.contains(sp.key) { return "\(n). \(sp.name), caught. \(sp.forms[0].types.map { $0.name }.joined(separator: " and "))." }
                if self.d.seen.contains(sp.key) { return "\(n). \(sp.name), seen." }
                return "\(n). Unknown."
            }, { [unowned self] in
                guard self.d.seen.contains(sp.key) else { self.say("You haven't met this Joyomon yet.", true); return }
                self.sfx(sp.callKey)
                var lines = ["\(sp.name), the \(sp.english). Number \(n). \(sp.forms[0].types.map { $0.name }.joined(separator: " and ")) type.", sp.note, Dex.genderText(sp)]
                let evos = sp.evo.filter { Dex.evoTarget($0) != sp.key }
                if !evos.isEmpty { lines.append(evos.map { Dex.evoText($0) }.joined(separator: " ")) }
                if let pre = Dex.all.first(where: { $0.evo.contains { Dex.evoTarget($0) == sp.key } && $0.key != sp.key }) { lines.append("Evolves from \(self.d.seen.contains(pre.key) ? pre.name : "a Joyomon you haven't met yet").") }
                if sp.forms.count > 1 { lines.append("Other forms: " + sp.forms.dropFirst().map { "\($0.name), \($0.types.map { $0.name }.joined(separator: " and "))" }.joined(separator: "; ") + ".") }
                lines.append("Favourite foods: \(joinAnd(sp.diet.map { $0.rawValue }.sorted())).")
                if !self.d.caught.contains(sp.key) { lines.append("Not caught yet.") }
                self.push(Reader(self, sp.name, lines))
            })
        }
        push(menu("JoyoDex", items, intro: "\(d.seen.count) seen and \(d.caught.count) caught of \(Dex.all.count). Each young Joyomon is listed just before what it grows into."))
    }

    // MARK: storage

    func openStorage() {
        sfx("menu_select")
        let items = [
            MenuItem("Put a Joyomon into storage", { [unowned self] in
                guard self.d.team.count > 1 else { self.say("You need to keep at least one Joyomon with you.", true); return }
                let m = MenuScreen(self, "Put into storage", [])
                m.builder = { [unowned self] in self.d.team.map { c in MenuItem("\(c.name), level \(c.level)", { [unowned self] in
                    guard self.d.team.count > 1, let i = self.d.team.firstIndex(where: { $0 === c }) else { self.say("You need to keep at least one Joyomon with you.", true); return }
                    self.d.team.remove(at: i); c.healFully(); self.d.box.append(c)
                    self.say("\(c.name) is resting in storage.", true); self.pop()
                }) } }
                self.push(m)
            }),
            MenuItem("Take a Joyomon out of storage", { [unowned self] in
                guard !self.d.box.isEmpty else { self.say("Storage is empty.", true); return }
                guard self.d.team.count < 6 else { self.say("Your team is full. Put one into storage first.", true); return }
                let m = MenuScreen(self, "Take out of storage", [])
                m.builder = { [unowned self] in self.d.box.map { c in MenuItem("\(c.name), level \(c.level), \(c.displayTypes())", { [unowned self] in
                    guard self.d.team.count < 6, let i = self.d.box.firstIndex(where: { $0 === c }) else { return }
                    self.d.box.remove(at: i); self.d.team.append(c)
                    self.say("\(c.name) joined your team.", true); self.pop()
                }, info: { c.fullSummary() }) } }
                self.push(m)
            }),
            MenuItem(label: { [unowned self] in "\(self.d.box.count) Joyomon in storage" }, { [unowned self] in
                self.push(Reader(self, "Storage", self.d.box.map { $0.summary() }))
            }),
        ]
        push(menu("Joyomon storage terminal", items))
    }

    // MARK: shops

    public func openShop(_ kind: String, then: @escaping () -> Void = {}) {
        sfx("shop_bell")
        let buildingKind: BuildingKind = kind == "cafe" ? .cafe : kind == "chemist" ? .pharmacy : kind == "noel_leeming" ? .tech : kind == "dairy" ? .dairy : kind == "clinic" ? .health : .shop
        ambience(BuildingSounds.ambience(buildingKind)); sfx(BuildingSounds.action(buildingKind), vol: 0.7)
        let stock = Shops.stock(kind, badges: d.badges, town: currentMap.town ?? "", cleared: d.flags.contains("game_clear"))
        let title = kind == "dairy" ? "Dairy" : kind == "cafe" ? "Café" : kind == "trading" ? "Swap shop" : kind == "chemist" ? "Chemist Warehouse" : kind == "noel_leeming" ? "Noel Leeming" : "Clinic shop"
        sfx("advert_jingle")
        let m = MenuScreen(self, title, [], intro: shopAdvert() + "You have \(d.moneyText). Prices are representative New Zealand prices, December 2026. Enter on an item to buy one, buy a quantity, or sell. I describes an item.")
        m.builder = { [unowned self] in
            [MenuItem("Services at this shop, book or go now", { [unowned self] in self.openServicesForShop(kind) })]
            + (kind == "chemist" ? [MenuItem(label: { [unowned self] in "Optislim teleporter, choose who makes it. You have \(self.optislimStockText)." },
                                             { [unowned self] in self.openOptislimTeleporter(source: "chemist") })] : [])
            + stock.map { id in
                let it = Items.get(id)
                return MenuItem(label: { [unowned self] in "\(it.name), \(it.priceText). You have \(self.d.count(id))." },
                                { [unowned self] in self.shopItemMenu(it) }, info: { it.desc })
            }
        }
        m.onBack = { [unowned self] in self.popQuiet(); self.sfx("shop_bell", vol: 0.7); self.sfx("door_close", vol: 0.8); self.enterMapAudio(); self.say("Thanks, see you again!", true); then() }
        push(m)
    }

    /// Buy one, buy a quantity, sell one, sell a quantity (half price).
    /// Key items and free gifts cannot be sold.
    func shopItemMenu(_ it: Item) {
        let sellCents = it.priceCents / 2
        let sellable = it.kind != .key && sellCents > 0
        func buy(_ n: Int) {
            let total = it.priceCents * n
            guard d.spendCents(total) else {
                sfx("menu_edge")
                say("You can't afford \(n) \(it.name). That is \(MoneyText.format(cents: total)) and you have \(d.moneyText).", true)
                return
            }
            if let product = RetailCatalogue.product(it.id), product.servings > 0, let flavour = product.flavour {
                d.add(Optislim.servingID(flavour: flavour), product.servings * n)
                sfx("shop_till"); sfx("shop_bag", vol: 0.7)
                say("Bought \(n) \(it.name) for \(MoneyText.format(cents: total)). Added \(product.servings * n) \(flavour) Optislim servings to your bag. You now have \(optislimStockText). Money left: \(d.moneyText).", true)
            } else {
                d.add(it.id, n)
                sfx("shop_till"); sfx("shop_bag", vol: 0.7)
                say("Bought \(n) \(it.name) for \(MoneyText.format(cents: total)). You now have \(d.count(it.id)). Money left: \(d.moneyText).", true)
            }
            save()
        }
        func sell(_ n: Int) {
            let have = d.count(it.id)
            let k = min(n, have)
            guard sellable, k > 0 else {
                sfx("menu_edge")
                say(sellable ? "You don't have any \(it.name) to sell." : "\(it.name) can't be sold.", true)
                return
            }
            d.add(it.id, -k)
            let total = sellCents * k
            let cents = d.totalMoneyCents + total
            d.money = cents / 100; d.moneyCents = cents % 100
            sfx("shop_till"); sfx("money", vol: 0.7)
            say("Sold \(k) \(it.name) for \(MoneyText.format(cents: total)). You have \(d.count(it.id)) left. Money: \(d.moneyText).", true)
            save()
        }
        var items: [MenuItem] = [
            MenuItem(label: { [unowned self] in "Buy one \(it.name), \(it.priceText). You have \(self.d.count(it.id)) and \(self.d.moneyText)." }, { buy(1) }),
            MenuItem("Buy a quantity", { [unowned self] in
                let afford = it.priceCents > 0 ? max(1, min(99, self.d.totalMoneyCents / it.priceCents)) : 99
                self.requestNumber(title: "How many \(it.name)?",
                                   message: "Each is \(it.priceText). You have \(self.d.moneyText), enough for \(afford). Enter 1 to 99, then Done. Cancel goes back.",
                                   initial: 1, range: 1...99) { [unowned self] n in
                    if let n = n { buy(n) }
                    self.resumeTop()
                }
            }),
        ]
        if sellable {
            items.append(MenuItem(label: { [unowned self] in "Sell one \(it.name) for \(MoneyText.format(cents: sellCents)). You have \(self.d.count(it.id))." }, { sell(1) }))
            items.append(MenuItem("Sell a quantity", { [unowned self] in
                let have = self.d.count(it.id)
                guard have > 0 else { self.sfx("menu_edge"); self.say("You don't have any \(it.name) to sell.", true); return }
                self.requestNumber(title: "Sell how many \(it.name)?",
                                   message: "You have \(have). The shop pays \(MoneyText.format(cents: sellCents)) each. Enter 1 to \(have), then Done. Cancel goes back.",
                                   initial: 1, range: 1...max(1, have)) { [unowned self] n in
                    if let n = n { sell(n) }
                    self.resumeTop()
                }
            }))
        } else {
            items.append(MenuItem(label: { "\(it.name) can't be sold." }))
        }
        items.append(MenuItem("About \(it.name)", { [unowned self] in self.say(it.desc, true) }))
        push(menu(it.name, items, intro: "You have \(d.count(it.id)). Money: \(d.moneyText)."))
    }

    // MARK: activities

    public func startActivity(_ a: Activity, then: @escaping () -> Void = {}) {
        if a.id == "shower" {
            startDailyLife(DailyLife.showerPlan) { [unowned self] in
                self.d.needs.hygiene = 100
                self.d.needs.add("mood", 8); self.d.needs.add("energy", 2)
                self.passTime(DailyLife.showerPlan.minutes)
                self.sfx("door_open", vol: 0.6); self.updateLoops()
                self.say("You step out squeaky clean, wrapped in the towel, feeling brand new. It is now \(self.d.timeText).", true)
                self.save(); then()
            }
            return
        }
        push(ActivityScreen(self, a, done: then))
    }

    /// Showering, care, eating, drinking, travel, sleep and the rest in
    /// full realistic staged time (1 real minute per game minute by
    /// default), sounds and haptics throughout, Enter to skip ahead. The
    /// completion (needs, time passing) happens at the end or on skip,
    /// exactly like services. Shorter/quick/instant only if chosen.
    public func startDailyLife(_ plan: DailyLife.Plan, done: @escaping () -> Void) {
        if instant || plan.seconds(timing: set.service_timing) <= 0 {
            if let first = plan.stages.first { sfx(first.sound); haptic(first.haptic) }
            done(); return
        }
        push(DailyLifeScreen(self, plan: plan, done: done))
    }

    func basinMenu() {
        let items = [
            MenuItem("Brush your teeth", { [unowned self] in self.popQuiet(); self.startActivity(Activities.teeth) }),
            MenuItem("Wash your face", { [unowned self] in self.popQuiet(); self.startActivity(Activities.face) }),
            MenuItem("Wash your hands", { [unowned self] in self.popQuiet(); self.startActivity(Activities.hands) }),
            MenuItem("Bathroom scales, weigh myself or my Joyomon", { [unowned self] in self.scalesMenu() }),
        ]
        push(menu("The basin", items))
    }

    func kitchenMenu() {
        // Instead of generic food in the kitchen: Optislim, plus water/tea.
        openKitchenOptislim()
    }

    func wardrobeMenu() {
        let items = Activities.outfits.map { o in
            MenuItem(label: { [unowned self] in o + (self.d.needs.outfit == o ? ", wearing now" : ", about 5 minutes to change") }, { [unowned self] in
                let plan = Realified.wardrobePlan(outfit: o)
                self.startDailyLife(plan) { [unowned self] in
                    self.d.needs.outfit = o
                    self.d.needs.add("mood", 2)
                    self.passTime(plan.minutes)
                    self.say("You get changed into \(o)." + (Needs.warmOutfits.contains(o) ? " Nice and warm for the mountains and the deep south." : ""), true)
                    self.save()
                }
            })
        }
        push(menu("Wardrobe", items, intro: "What would you like to wear?"))
    }

    func bedMenu() {
        let items = [
            MenuItem("Sleep until morning", { [unowned self] in self.popQuiet(); self.sleep(full: true) }),
            MenuItem("Have a nap for an hour", { [unowned self] in self.popQuiet(); self.sleep(full: false) }),
        ]
        push(menu("Bed", items, intro: "Energy: \(Needs.word("energy", d.needs.energy))."))
    }

    func sleep(full: Bool) {
        let mins: Int
        if full {
            let h = d.minutes
            mins = h < 7 * 60 ? 7 * 60 - h : 24 * 60 - h + 7 * 60
        } else { mins = 60 }
        music(nil)
        let plan = Realified.sleepPlan(full: full, minutes: mins)
        startDailyLife(plan) { [unowned self] in
            self.passTime(mins)
            self.d.needs.add("energy", full ? 100 : 30)
            self.d.needs.add("mood", full ? 10 : 3)
            self.d.needs.add("hunger", full ? -15 : -3)
            self.d.needs.add("thirst", full ? -15 : -3)
            self.d.needs.add("bladder", full ? -25 : -5)
            self.d.needs.add("hygiene", full ? -10 : -2)
            for c in self.d.team { c.energy = 100 }
            let home = self.d.map == "whangarei_home" || self.d.map.hasSuffix("_clinic") || self.inRealityBedroom
            if home { for c in self.d.team { c.healFully() } }
            self.sfx("jin_sleep")
            if full { self.sfx("morning_birds") }
            self.enterMapAudio()
            let life = self.sicknessAfterSleep(full: full)
            self.say((full ? "Mōrena! You wake up at \(self.d.timeText)." + (home ? " Your Joyomon are rested and healed too." : "") + " " + (self.d.needs.bladder < 40 ? "You need the toilet. " : "") + "Maybe a shower and some breakfast?" : "You wake up feeling a bit better. It's \(self.d.timeText).") + life, true)
            self.save()
        }
    }

    // MARK: credits

    func showCredits(_ k: @escaping () -> Void) {
        music("mus_title")
        let lines = ["The end of the story, for now. Thank you for playing Joyomon 1: New Zealand and the Pleasures of Life Itself.",
                     "Story, characters, Joyomon and maps: original, made for this game.",
                     "Sounds: CC0 1.0 from Freesound, Kenney.nl and OpenGameArt.",
                     "With respect and thanks to the people, places and creatures of Aotearoa. Look after them.",
                     "Your adventure continues. Fill your JoyoDex, fly anywhere you've been, and look for the moa in the hidden valley at the bottom of the Rakiura Track. "]
        dialog(lines.map { (nil, $0) }) { [unowned self] in self.enterMapAudio(); k() }
    }

    // MARK: settings

    public func openSettings() {
        func onoff(_ b: Bool) -> String { b ? "on" : "off" }
        func cyc(_ get: @escaping () -> String, _ setv: @escaping (String) -> Void, _ opts: [String]) -> (Int) -> Void {
            { d in
                let i = opts.firstIndex(of: get()) ?? 0
                setv(opts[((i + d) % opts.count + opts.count) % opts.count])
            }
        }
        func apply() { host?.applySettings(set); store.save() }
        var items: [MenuItem] = [
            MenuItem(label: { [unowned self] in "Speech: \(self.set.speech == "auto" ? "VoiceOver when it's on, otherwise the built-in voice" : self.set.speech == "voice" ? "always the built-in voice" : "VoiceOver"). Now using \(self.host?.speechBackendName() ?? "none")." },
                     adjust: cyc({ [unowned self] in self.set.speech }, { [unowned self] in self.set.speech = $0; apply() }, ["auto", "voice", "voiceover"])),
            MenuItem(label: { [unowned self] in "Built-in voice: \(ExtrasData.voiceNames[self.set.voice] ?? self.set.voice). \(self.host?.voiceDescription() ?? "")" },
                     adjust: cyc({ [unowned self] in self.set.voice }, { [unowned self] in self.set.voice = $0; apply(); self.host?.speak("Kia ora, I'm your new voice. Ka pai!", interrupt: false) }, ["auto", "nz_female", "nz_male", "mi_female", "mi_male"])),
            MenuItem(label: { [unowned self] in "Built-in voice speed: \(self.set.speech_rate)" }, adjust: { [unowned self] dd in self.set.speech_rate = clampInt(self.set.speech_rate + dd, -10, 10); apply() }),
            MenuItem(label: { [unowned self] in "Character voices: \(self.set.character_voices.values.filter { $0.isExplicit }.count) of \(VoiceGroups.count) slots cast, including \(VoiceGroups.childIDs.count) children's slots from toddlers to teenagers. Choose installed voices for the narrator, family, children, nurses, shopkeepers, trainers and everyone else" },
                     { [unowned self] in self.push(self.characterVoicesMenu()) }),
            MenuItem(label: { [unowned self] in "Battle commentary speed: \(self.set.narration)" }, adjust: cyc({ [unowned self] in self.set.narration }, { [unowned self] in self.set.narration = $0; apply() }, ["fast", "normal", "slow", "manual"])),
            MenuItem(label: { [unowned self] in "Realistic timing, shorten the time if necessary: \(self.set.service_timing == "realistic" ? "realistic, 1 real minute per game minute for services, showering, Joyomon care, personal care, eating, drinking, travel and sleep; a 15-minute shower takes 15 real minutes, bathing a Joyomon 20, a 60-minute massage or nap 1 real hour" : self.set.service_timing == "shorter" ? "shorter, 1 real second per game minute; a 15-minute shower takes 15 real seconds and a 60-minute massage takes 1 real minute" : self.set.service_timing == "quick" ? "quick, about a quarter of the shorter pace" : "instant, scenes finish straight away"). Walking stays at stride pace either way. Enter skips a scene either way." }, adjust: cyc({ [unowned self] in self.set.service_timing }, { [unowned self] in self.set.service_timing = $0; apply() }, ["realistic", "shorter", "quick", "instant"])),
            MenuItem(label: { [unowned self] in "Description intensity: \(self.set.description_intensity == "ultra" ? "ultra graphic, real life, as real life" : self.set.description_intensity == "extreme" ? "extreme graphic, above ultra, services, battles and every cutscene in concrete layers with no repeats" : self.set.description_intensity). Extreme graphic is the richest: each action gets its own next layer of pressure, sound, temperature and after-effect, never a repeated tail. Ultra graphic is rich sensory and body detail in services, sickness, eating, Optislim, showering, travel, weather, buildings and bodily needs. Graphic is rich, vivid is colourful, gentle is soft. Worship, medical care and family stay dignified and tender at every level" }, adjust: cyc({ [unowned self] in self.set.description_intensity }, { [unowned self] in self.set.description_intensity = $0; apply(); self.say("Description intensity: \($0 == "ultra" ? "ultra graphic, real life, as real life" : $0 == "extreme" ? "extreme graphic, above ultra, no repeats" : $0). " + self.describe(gentle: "Soft and simple.", vivid: "Colourful and sensory.", graphic: "Rich, funny, full body detail: stomachs gurgling like drains, noses running like faulty taps, wind trumpeting warm and shameless.", ultra: "Ultra graphic: every smell, texture, temperature, ache, gurgle, shiver, sweat bead and stomach churn, real life, as real life, with dignity and no gore.", extreme: "Extreme graphic: thumbs sink into shoulder knots until they pulse and release, shower water sheets through hair until it squeaks, a first bite breaks crust and floods flavour, each action, battle exchange and cutscene line described in its own concrete layers, nothing repeated, dignity intact."), true) }, ["graphic", "ultra", "extreme", "vivid", "gentle"])),
            MenuItem(label: { [unowned self] in "DualSense service and travel haptics intensity: \(Int((self.set.service_haptic_intensity * 100).rounded())) percent. Building, stage and vehicle patterns during services and travel" }, adjust: { [unowned self] dd in self.set.service_haptic_intensity = min(1.5, max(0.0, ((self.set.service_haptic_intensity + Double(dd) * 0.1) * 10).rounded() / 10)); apply(); self.serviceHaptic(kind: .massage, stage: 2) }),
            MenuItem("Test service and travel haptics, massage, haircut, bus bumps, speedbump, train, ferry", { [unowned self] in self.say("Testing haptics: massage waves, haircut snips, coach road rumble, a bump, a speedbump, train clickety-clack, ferry waves.", true); self.serviceHaptic(kind: .massage, stage: 2); self.after(1.6) { self.serviceHaptic(kind: .hair, stage: 2) }; self.after(3.2) { self.haptic("travel_road") }; self.after(5.0) { self.haptic("travel_bump") }; self.after(6.2) { self.haptic("travel_speedbump") }; self.after(7.8) { self.haptic("travel_rails") }; self.after(9.8) { self.haptic("travel_waves") } }),
            MenuItem(label: { [unowned self] in "Sicknesses, flu, cold, gastro, Covid and friends, how often: \(self.set.sickness_frequency)" }, adjust: cyc({ [unowned self] in self.set.sickness_frequency }, { [unowned self] in self.set.sickness_frequency = $0; apply() }, ["normal", "low", "off"])),
            MenuItem(label: { [unowned self] in "Narration verbosity: \(self.set.narration_verbosity == "every_action" ? "every action described in services and daily-life actions" : "stage summaries only"). Progress names the current action either way" }, adjust: cyc({ [unowned self] in self.set.narration_verbosity }, { [unowned self] in self.set.narration_verbosity = $0; apply(); self.say("Narration verbosity: \($0 == "every_action" ? "every action" : "stage summaries").", true) }, ["every_action", "stage_summaries"])),
            MenuItem(label: { [unowned self] in "Incoming calls from anyone: \(self.set.incoming_call_frequency). Family, friends, shops, hospital, district nurses, Kingdom Hall, anyone" }, adjust: cyc({ [unowned self] in self.set.incoming_call_frequency }, { [unowned self] in self.set.incoming_call_frequency = $0; apply(); self.say("Incoming calls from anyone: \($0).", true) }, ["off", "low", "normal", "chatty"])),
            MenuItem(label: { [unowned self] in "Cyber-attack events: \(self.set.cyber_attack_events). Drill in Phone whenever you choose; recovery always possible, nothing permanently lost" }, adjust: cyc({ [unowned self] in self.set.cyber_attack_events }, { [unowned self] in self.set.cyber_attack_events = $0; apply(); self.say("Cyber-attack events: \($0).", true) }, ["off", "rare", "normal"])),
            MenuItem(label: { [unowned self] in "Sickness intensity: \(self.set.sickness_intensity). Gentle is the old kind recovery. Realistic lasts longer and drains more. Punishing is real life: stronger symptoms, slower walking, faster needs drain, harder Joyomon care, relapse if you push through, and rest, fluids, kai and Optislim really matter. No game over, ever" }, adjust: cyc({ [unowned self] in self.set.sickness_intensity }, { [unowned self] in self.set.sickness_intensity = $0; apply(); self.say("Sickness intensity: \($0).", true) }, ["gentle", "realistic", "punishing"])),
            MenuItem(label: { [unowned self] in "Random day sensations, dystonia, UTI feelings, hay fever, fatigue, hunger and pleasant feelings arriving through the day: \(self.set.random_sensations). Care choices are in How you're feeling" }, adjust: cyc({ [unowned self] in self.set.random_sensations }, { [unowned self] in
                self.set.random_sensations = $0
                if $0 == "off" { self.d.sensationID = ""; self.d.sensationNextAt = 0 }
                else if self.d.sensationNextAt == 0 && self.currentSensation == nil { self.d.sensationNextAt = self.absoluteMinutes + self.rng.int(18, 55) }
                apply(); self.say("Random day sensations: \($0).", true)
            }, ["normal", "frequent", "low", "off"])),
            MenuItem(label: { [unowned self] in "Dystonia and UTI sensations within random day sensations: \(onoff(self.set.dystonia_uti_sensations))" }, adjust: { [unowned self] _ in
                self.set.dystonia_uti_sensations.toggle()
                if !self.set.dystonia_uti_sensations, self.currentSensation?.condition == true { self.d.sensationID = ""; self.d.sensationNextAt = self.absoluteMinutes + 30 }
                apply(); self.say("Dystonia and UTI sensations: \(onoff(self.set.dystonia_uti_sensations)).", true)
            }),
            MenuItem(label: { [unowned self] in "Needs (hunger, thirst, sleep, hygiene, bathroom): \(self.set.needs == "normal" ? "normal" : self.set.needs == "slow" ? "slow" : "off")" }, adjust: cyc({ [unowned self] in self.set.needs }, { [unowned self] in self.set.needs = $0; apply() }, ["normal", "slow", "off"])),
            MenuItem(label: { [unowned self] in "Joyomon care needs: \(self.set.care)" }, adjust: cyc({ [unowned self] in self.set.care }, { [unowned self] in self.set.care = $0; apply() }, ["normal", "slow", "off"])),
            MenuItem(label: { [unowned self] in "Wild encounters in tall grass: \(self.set.encounter_rate)" }, adjust: cyc({ [unowned self] in self.set.encounter_rate }, { [unowned self] in self.set.encounter_rate = $0; apply() }, ["low", "normal", "high"])),
            MenuItem(label: { [unowned self] in "Duck music under speech: \(onoff(self.set.duck_speech))" }, adjust: { [unowned self] _ in self.set.duck_speech.toggle(); apply() }),
            MenuItem(label: { [unowned self] in "Wall sounds: \(onoff(self.set.wall_sounds))" }, adjust: { [unowned self] _ in self.set.wall_sounds.toggle(); apply() }),
            MenuItem(label: { [unowned self] in "Wall sonar, Manamon-style cardinal tones: \(onoff(self.set.wall_sonar))" }, adjust: { [unowned self] _ in self.set.wall_sonar.toggle(); apply(); self.updateSonar() }),
            MenuItem(label: { [unowned self] in "Wall sonar volume: \(Int((self.set.wall_sonar_volume * 100).rounded())) percent" }, adjust: { [unowned self] dd in self.set.wall_sonar_volume = min(1.0, max(0.0, ((self.set.wall_sonar_volume + Double(dd) * 0.1) * 100).rounded() / 100)); apply(); self.updateSonar() }),
            MenuItem(label: { [unowned self] in "Wall sonar range: \(self.set.wall_sonar_range) steps" }, adjust: { [unowned self] dd in self.set.wall_sonar_range = clampInt(self.set.wall_sonar_range + dd, WallSonar.minRange, WallSonar.maxRange); apply(); self.updateSonar() }),
            MenuItem("Test wall sonar", { [unowned self] in
                let items = [Dir.north, .south, .west, .east].map { dir in
                    MenuItem("Test \(dir.rawValue), \(Int(WallSonar.frequency(dir))) hertz\(dir == .west ? ", left ear" : dir == .east ? ", right ear" : ", centre")", { [unowned self] in
                        self.previewSonar([WallSonarVoice(dir: dir, distance: 1, gain: max(0.2, self.set.wall_sonar_volume), pan: WallSonar.pan(dir), frequency: WallSonar.frequency(dir), key: WallSonar.key(dir))])
                        self.say("\(dir.rawValue.capitalized) sonar.", true)
                    })
                }
                self.push(self.menu("Test wall sonar", items, intro: "Enter plays that direction's tone for a moment. North 220 hertz centre, south about 147 centre, west 440 left ear, east 880 right ear. Your own wall_north.wav and friends in the Sounds folder replace the generated tones."))
            }),
            MenuItem(label: { [unowned self] in "Beacon sounds, Manamon-style looped people, doors, chests, healing, shops and objects: \(onoff(self.set.beacon_sounds))" }, adjust: { [unowned self] _ in self.set.beacon_sounds.toggle(); apply(); self.updateLoops() }),
            MenuItem(label: { [unowned self] in "Beacon sounds volume: \(Int((self.set.beacon_volume * 100).rounded())) percent" }, adjust: { [unowned self] dd in self.set.beacon_volume = min(1.0, max(0.0, ((self.set.beacon_volume + Double(dd) * 0.1) * 100).rounded() / 100)); apply(); self.updateLoops() }),
            MenuItem(label: { [unowned self] in "Beacon sounds range: \(self.set.beacon_range) steps" }, adjust: { [unowned self] dd in self.set.beacon_range = clampInt(self.set.beacon_range + dd, BeaconSounds.minRange, BeaconSounds.maxRange); apply(); self.updateLoops() }),
            MenuItem(label: { [unowned self] in "Door beacon loop: \(onoff(self.set.door_beacon))" }, adjust: { [unowned self] _ in self.set.door_beacon.toggle(); apply(); self.updateLoops() }),
            MenuItem("Learn sounds", { [unowned self] in self.push(self.learnSoundsMenu()) }),
            MenuItem(label: { [unowned self] in "Say health after each hit: \(onoff(self.set.announce_health))" }, adjust: { [unowned self] _ in self.set.announce_health.toggle(); apply() }),
            MenuItem(label: { [unowned self] in "Controller haptics: \(onoff(self.set.haptics)). \(self.host?.hapticsStateText() ?? "")" }, adjust: { [unowned self] _ in self.set.haptics.toggle(); apply() }),
            MenuItem(label: { [unowned self] in "iPhone vibration: \(onoff(self.set.device_haptics))" }, adjust: { [unowned self] _ in self.set.device_haptics.toggle(); apply() }),
            MenuItem(label: { [unowned self] in "Haptic strength: \(self.set.haptic_strength)" }, adjust: cyc({ [unowned self] in self.set.haptic_strength }, { [unowned self] in self.set.haptic_strength = $0; apply() }, ["low", "medium", "high"])),
            MenuItem(label: { [unowned self] in "DualSense adaptive triggers: \(onoff(self.set.haptic_triggers)). Squeeze L2 and R2 to feel them" }, adjust: { [unowned self] _ in self.set.haptic_triggers.toggle(); if !self.set.haptic_triggers { self.host?.triggerProfile(nil) }; apply() }),
            MenuItem("Test haptics", { [unowned self] in
                self.say("Testing: the wild encounter heartbeat. \(self.host?.hapticsStateText() ?? "")", true)
                self.haptic("encounter")
            }),
            MenuItem("Test DualSense PS5 feel", { [unowned self] in self.dualSensePreview() }),
            MenuItem(label: { [unowned self] in "Sound pack: \(self.set.sound_pack.lowercased() == "default" ? "Default" : self.set.sound_pack)" }, adjust: { [unowned self] dd in
                let packs = self.host?.soundPacks() ?? ["Default"]
                let cur = packs.firstIndex { $0.lowercased() == self.set.sound_pack.lowercased() } ?? 0
                self.set.sound_pack = packs[((cur + dd) % packs.count + packs.count) % packs.count]
                apply()
            }),
            MenuItem("Export default sounds to the Sounds folder", { [unowned self] in self.say(self.host?.exportDefaultSounds() ?? "", true) }),
            MenuItem("Reload sounds", { [unowned self] in self.say(self.host?.reloadSounds() ?? "", true) }),
            MenuItem("Preview sounds and music", { [unowned self] in self.push(self.previewMenu()) }),
            MenuItem("Where is the Sounds folder?", { [unowned self] in self.say(self.host?.soundsFolderText() ?? "", true) }),
        ]
        for (w, name) in [("master", "Master"), ("music", "Music"), ("sfx", "Sound effects"), ("ambience", "Background and places"), ("voices", "Joyomon calls")] {
            items.insert(MenuItem(label: { [unowned self] in "\(name) volume: \(Int((self.set.volumes[w] * 100).rounded())) percent" }, adjust: { [unowned self] dd in self.changeVolume(w, Double(dd) * 0.1) }), at: items.count - 5)
        }
        push(menu("Settings", items, intro: "Left and Right, or Enter, change a setting."))
    }


    // MARK: character voice casting

    func voiceProfile(_ group: String) -> VoiceProfile { set.character_voices[group] ?? VoiceProfile() }
    func setVoiceProfile(_ group: String, _ profile: VoiceProfile) {
        if profile == VoiceProfile() { set.character_voices[group] = nil } else { set.character_voices[group] = profile }
        host?.applySettings(set); store.save()
    }
    func voiceName(_ identifier: String, group: String) -> String {
        if identifier.isEmpty { return group == "narrator" ? "built-in voice choice above" : "automatic distinct character voice" }
        if identifier == "system" { return "system default voice" }
        return host?.installedVoices().first { $0.identifier == identifier }?.label ?? "voice no longer installed, narrator will be used"
    }
    func characterVoicesMenu() -> MenuScreen {
        let m = menu("Character voices", [], intro: "\(VoiceGroups.count) voice slots, including \(VoiceGroups.childIDs.count) children's slots from toddlers to teenagers. Cast an installed voice for each one. Sapple, Classic TTS, ToBe Said and Apple voices all appear in each picker. Cast slots speak in their own voice even while VoiceOver is on. Uncast slots use an automatic distinct installed voice, never the narrator, and children's slots start at a young pitch. Type a letter to jump to slots starting with it.")
        m.builder = { [unowned self] in
            // Snapshot the installed voices once for all slots: asking the
            // host per slot made this menu crawl with 60+ voices.
            let names = Dictionary(self.host?.installedVoices().map { ($0.identifier, $0.label) } ?? [],
                                   uniquingKeysWith: { first, _ in first })
            return VoiceGroups.all.map { g in
                let identifier = self.voiceProfile(g.id).identifier
                let cast = identifier.isEmpty ? (g.id == "narrator" ? "built-in voice choice above" : "automatic distinct character voice")
                    : identifier == "system" ? "system default voice"
                    : names[identifier] ?? "voice no longer installed, narrator will be used"
                return MenuItem("\(g.title): \(cast)",
                                { [unowned self] in self.push(self.characterVoiceMenu(g.id)) })
            }
        }
        return m
    }
    func characterVoiceMenu(_ group: String) -> MenuScreen {
        let m = menu(VoiceGroups.title(group), [], intro: "Choose voice opens every installed voice. Left and Right adjust pitch, speed, volume and effect amount. Audio effect is optional per slot and works with TalkBack or VoiceOver off. Test voice speaks a sample.")
        m.builder = { [unowned self] in
            return [
                MenuItem(label: { [unowned self] in "Choose voice: \(self.voiceName(self.voiceProfile(group).identifier, group: group))" },
                         { [unowned self] in self.push(self.voicePickerMenu(group)) }),
                MenuItem(label: { [unowned self] in "Pitch: \(String(format: "%.1f", self.voiceProfile(group).pitch))" },
                         adjust: { [unowned self] dd in var p = self.voiceProfile(group); p.pitch = min(2.0, max(0.5, ((p.pitch + Double(dd) * 0.1) * 10).rounded() / 10)); self.setVoiceProfile(group, p) }),
                MenuItem(label: { [unowned self] in "Speed offset: \(self.voiceProfile(group).rateOffset)" },
                         adjust: { [unowned self] dd in var p = self.voiceProfile(group); p.rateOffset = clampInt(p.rateOffset + dd, -10, 10); self.setVoiceProfile(group, p) }),
                MenuItem(label: { [unowned self] in "Volume: \(Int((self.voiceProfile(group).volume * 100).rounded())) percent" },
                         adjust: { [unowned self] dd in var p = self.voiceProfile(group); p.volume = min(1.0, max(0.0, ((p.volume + Double(dd) * 0.1) * 100).rounded() / 100)); self.setVoiceProfile(group, p) }),
                MenuItem(label: { [unowned self] in "Audio effect: \(self.voiceProfile(group).effect)" },
                         adjust: { [unowned self] dd in var p = self.voiceProfile(group); let i = VoiceProfile.effects.firstIndex(of: p.effect) ?? 0; p.effect = VoiceProfile.effects[(i + dd + VoiceProfile.effects.count) % VoiceProfile.effects.count]; self.setVoiceProfile(group, p); self.host?.testCharacterVoice(group: group, sample: VoiceGroups.sample(group)) }),
                MenuItem(label: { [unowned self] in "Effect amount: \(Int((self.voiceProfile(group).effectAmount * 100).rounded())) percent" },
                         adjust: { [unowned self] dd in var p = self.voiceProfile(group); p.effectAmount = min(1.0, max(0.0, ((p.effectAmount + Double(dd) * 0.1) * 100).rounded() / 100)); self.setVoiceProfile(group, p) }),
                MenuItem("Test voice", { [unowned self] in self.host?.testCharacterVoice(group: group, sample: VoiceGroups.sample(group)) }),
                MenuItem("Reset \(VoiceGroups.title(group)) voice", { [unowned self] in
                    self.setVoiceProfile(group, VoiceProfile())
                    self.say("\(VoiceGroups.title(group)) voice reset.", true)
                }),
            ]
        }
        return m
    }
    func voicePickerMenu(_ group: String) -> MenuScreen {
        let voices = host?.installedVoices() ?? []
        var items: [MenuItem] = [
            MenuItem(label: { [unowned self] in "\(group == "narrator" ? "Built-in voice choice" : "Automatic distinct character voice")\(self.voiceProfile(group).identifier.isEmpty ? ", selected" : "")" },
                     { [unowned self] in var p = self.voiceProfile(group); p.identifier = ""; self.setVoiceProfile(group, p); self.host?.testCharacterVoice(group: group, sample: VoiceGroups.sample(group)) }),
            MenuItem(label: { [unowned self] in "System default voice\(self.voiceProfile(group).identifier == "system" ? ", selected" : "")" },
                     { [unowned self] in var p = self.voiceProfile(group); p.identifier = "system"; self.setVoiceProfile(group, p); self.host?.testCharacterVoice(group: group, sample: VoiceGroups.sample(group)) }),
        ]
        if voices.isEmpty {
            items.append(MenuItem("No installed voices reported by this device", { [unowned self] in self.say("No installed voices were reported. Download voices in iOS Settings, Accessibility, Spoken Content, Voices, then come back.", true) }))
        }
        for v in voices {
            items.append(MenuItem(label: { [unowned self] in "\(v.label)\(self.voiceProfile(group).identifier == v.identifier ? ", selected" : "")" },
                                  { [unowned self] in var p = self.voiceProfile(group); p.identifier = v.identifier; self.setVoiceProfile(group, p); self.host?.testCharacterVoice(group: group, sample: VoiceGroups.sample(group)) }))
        }
        return menu("Choose voice for \(VoiceGroups.title(group))", items,
                    intro: "\(voices.count) installed voices. Enter casts a voice and speaks a sample straight away. Type a letter to jump to voices starting with it.")
    }


    /// Manamon-style Learn Sounds submenu: hear each continuous beacon
    /// loop and wall-sonar tone by name, with what it means and how its
    /// pan and volume behave as you approach or leave.
    func learnSoundsMenu() -> MenuScreen {
        var items: [MenuItem] = BeaconKind.allCases.map { kind in
            MenuItem("\(kind.title) beacon", { [unowned self] in
                let source = self.host?.previewSound(kind.key) ?? ""
                self.say("\(kind.title). \(kind.learnText) \(source)", true)
            }, info: { kind.learnText })
        }
        // Per-building door beacons and doors (1.4.20): every building
        // entrance, clinic and shop included, sings loop_door_<kind>.
        for kind in BuildingKind.allCasesForSounds {
            let key = BuildingDoorSounds.beaconKey(kind)
            items.append(MenuItem("Building door beacon: \(kind.rawValue)", { [unowned self] in
                let source = self.host?.previewSound(key) ?? ""
                self.say("\(BuildingDoorSounds.beaconPatternText(kind)). It pans towards the \(kind.rawValue) doorway and grows louder as you approach. \(source)", true)
            }, info: { BuildingDoorSounds.beaconPatternText(kind) }))
        }
        for kind in BuildingDoorSounds.learnExampleKinds {
            for (label, key) in [("open", BuildingDoorSounds.openKey(kind)),
                                 ("close", BuildingDoorSounds.closeKey(kind))] {
                items.append(MenuItem("Building door \(label): \(kind.rawValue)", { [unowned self] in
                    let source = self.host?.previewSound(key) ?? ""
                    self.say("\(kind.rawValue) door \(label), slot \(key).wav. \(source)", true)
                }))
            }
        }
        for dir in [Dir.north, .south, .west, .east] {
            items.append(MenuItem("Wall sonar \(dir.rawValue), \(Int(WallSonar.frequency(dir))) hertz", { [unowned self] in
                let source = self.host?.previewSound(WallSonar.key(dir)) ?? ""
                self.say("Wall \(dir.rawValue). \(dir == .west ? "Left ear." : dir == .east ? "Right ear." : "Centre.") Louder nearer a wall \(dir.rawValue), quieter as you leave it. \(source)", true)
            }))
        }
        items.append(MenuItem("Land sonar", { [unowned self] in
            let source = self.host?.previewSound("land") ?? ""
            self.say("Land sonar. A soft high hiss for land nearby. \(source)", true)
        }))
        for row in Pets.catalogueRows + Villains.catalogueRows + MassiveUpdateSounds.catalogueRows {
            items.append(MenuItem("\(row.key): \(row.desc)", { [unowned self] in
                let source = self.host?.previewSound(row.key) ?? ""
                self.say("\(row.desc) \(source)", true)
            }, info: { row.desc }))
        }
        for row in Optislim.catalogueRows {
            items.append(MenuItem("\(row.key): \(row.desc)", { [unowned self] in
                let source = self.host?.previewSound(row.key) ?? ""
                self.say("\(row.desc) \(source)", true)
            }, info: { row.desc }))
        }
        items.append(MenuItem("Water sonar", { [unowned self] in
            let source = self.host?.previewSound("water") ?? ""
            self.say("Water sonar. Bubbly chirps for water nearby. \(source)", true)
        }))
        return menu("Learn sounds", items,
                    intro: "Like Manamon's Learn Sounds submenu. Enter plays each loop and explains it. In the world these sounds are continuous: they pan towards their person, door, chest, healing place, shop or object, swell as you approach and fade as you leave. Every building entrance, clinic and shop included, sings its own loop_door building beacon with a wide pitch and pulse pattern; clinic and shop counters inside keep loop_healing and loop_shop. Your own files in the selected sound pack replace the generated loops, and Preview says the exact pack and path.")
    }

    func previewMenu() -> MenuScreen {
        let items = SoundMapping.previewCategories.map { cat in
            MenuItem("\(cat.title), \(cat.rows.count) sounds", { [unowned self] in
                let sounds = cat.rows.map { row in
                    MenuItem("\(row.key): \(row.desc)", { [unowned self] in self.say(self.host?.previewSound(row.key) ?? "", true) })
                }
                self.push(self.menu(cat.title, sounds, intro: "Enter plays a sound and says whether it is yours, mapped in sound-map.txt, from a sound pack, or built-in."))
            })
        }
        return menu("Preview sounds", items, intro: "Sounds are grouped by category. Enter a category, then Enter plays a sound and says where it comes from: your mapped file, your Sounds folder, a sound pack, or the built-in CC0 sound pack.")
    }
}

// MARK: - a step-by-step activity: shower, toilet, basin

public final class ActivityScreen: Screen {
    let a: Activity
    var doneSteps = Set<String>()
    var temp = 2
    let done: () -> Void
    var menuShown = false
    public init(_ app: GameApp, _ a: Activity, done: @escaping () -> Void) { self.a = a; self.done = done; super.init(app) }
    public override func title() -> String { a.title }
    public override func onShow() {
        guard !menuShown else { return }
        menuShown = true
        app.sfx("door_open", vol: 0.6)
        let m = MenuScreen(app, a.title, [], intro: a.intro + " Choose each step. You can do them in any sensible order.")
        m.builder = { [unowned self] in
            var items = self.a.steps.map { st in
                MenuItem(label: { [unowned self] in
                    if st.id == "temp" { return "Adjust the temperature: \(Activities.temps[self.temp]). Left and Right change it." }
                    return st.label + (self.doneSteps.contains(st.id) ? ", done" : "")
                }, { [unowned self] in self.doStep(st, 1) }, adjust: st.id == "temp" ? { [unowned self] dd in self.doStep(st, dd) } : nil)
            }
            items.append(MenuItem(self.a.finishLabel, { [unowned self] in self.finish() }))
            return items
        }
        m.onBack = { [unowned self] in self.finish() }
        app.push(m)
    }

    func doStep(_ st: ActivityStep, _ dd: Int) {
        if let need = st.after, !doneSteps.contains(need) {
            app.sfx("menu_edge"); app.say(st.hint, true); return
        }
        if st.id == "off" && !doneSteps.contains("on") { app.say(st.hint, true); return }
        if st.id == "temp" {
            temp = clampInt(temp + (dd == 0 ? 1 : dd), 0, 3)
            app.sfx("water_temp")
            let feel = ["Brr! Freezing cold.", "Cool and refreshing.", "Lovely and warm.", "Hot and steamy!"][temp]
            app.say("\(Activities.temps[temp].capitalizedFirst). \(feel)", true)
            doneSteps.insert("temp")
            return
        }
        if st.id == "off" { app.host?.loops([]); app.silenceSonar() }
        if let s = st.sound { app.sfx(s) }
        if let h = st.haptic { app.haptic(h) }
        doneSteps.insert(st.id)
        if st.id == "on" { doneSteps.remove("off") }
        app.say(st.text, true)
    }

    func finish() {
        let missing = a.required.filter { !doneSteps.contains($0) }
        let n = app
        let steps = doneSteps
        let chosenTemp = temp
        let activity = a
        let completion = done
        n.popQuiet()   // the menu
        n.popQuiet()   // this screen
        // Choosing the steps was the menu; now the activity itself takes
        // its real minutes, sounded and felt, before needs change.
        // Shower has its own longer plan and never reaches here.
        let plan: DailyLife.Plan
        if activity.id == "toilet" {
            let kind = steps.contains("defecate") && steps.contains("urinate") ? "both"
                : steps.contains("defecate") ? "defecation"
                : steps.contains("urinate") ? "urination" : "none"
            plan = Realified.toiletPlan(kind: kind, bladder: n.d.needs.bladder,
                                        thirst: n.d.needs.thirst,
                                        hunger: n.d.needs.hunger,
                                        sicknessID: n.d.sicknessID)
        } else {
            plan = Realified.activityPlan(id: activity.id)
        }
        n.startDailyLife(plan) {
            var gained = [String]()
        switch activity.id {
        case "shower":
            if steps.contains("on") && !steps.contains("off") { n.sfx("shower_off"); gained.append("You turn the water off on your way out.") }
            if steps.contains("body") && steps.contains("rinse") {
                n.d.needs.hygiene = 100
                n.d.needs.add("mood", chosenTemp >= 2 ? 8 : 3)
                n.d.needs.add("energy", chosenTemp == 0 ? 6 : 2)
                gained.append("You feel squeaky clean.")
                if !steps.contains("towel") { gained.append("You're dripping a bit. A towel next time!") }
            } else { n.d.needs.add("hygiene", 10); gained.append("Not much of a wash, but a little fresher.") }
            n.passTime(15)
        case "toilet":
            if steps.contains("urinate") || steps.contains("defecate") {
                n.d.needs.bladder = 100
                if steps.contains("defecate") {
                    n.d.needs.add("mood", 6); n.d.needs.add("hygiene", 2)
                    gained.append("Belly empty and light after \(plan.minutes) minutes. Much better.")
                } else {
                    gained.append("Bladder empty after \(plan.minutes) minutes. Much better.")
                }
                if !steps.contains("flush") { n.sfx("flush"); gained.append("You flush on your way out.") }
                if steps.contains("wash") { n.d.needs.add("hygiene", 3) } else { gained.append("Don't forget to wash your hands next time.") }
            } else { gained.append("You didn't need to go after all.") }
            n.passTime(plan.minutes)
        case "teeth":
            if missing.isEmpty { n.d.needs.add("hygiene", 10); n.d.needs.add("mood", 3); gained.append("Your teeth feel smooth and minty.") }
            else { n.d.needs.add("hygiene", 3); gained.append("A quick brush. Try top and bottom next time.") }
            n.passTime(3)
        case "face":
            n.d.needs.add("hygiene", missing.isEmpty ? 8 : 3); n.d.needs.add("energy", 5)
            gained.append("Fresh-faced and wide awake.")
            n.passTime(2)
        default:
            n.d.needs.add("hygiene", missing.isEmpty ? 4 : 1)
            gained.append("Clean hands.")
            n.passTime(1)
        }
            n.sfx("door_open", vol: 0.6)
            n.updateLoops()
            n.say(gained.joined(separator: " "), true)
            n.save()
            completion()
        }
    }
}

/// Eating, drinking or showering in real time: stage narration, sounds
/// and haptics as it progresses, gentle repeats between stages, spoken
/// progress on request, Enter/Space/Escape skips ahead to the outcome.
public final class DailyLifeScreen: Screen {
    let plan: DailyLife.Plan
    let stages: [DailyLife.Stage]
    let done: () -> Void
    var elapsed = 0.0
    /// Wall-clock start (app.now), like services, so backgrounding or
    /// screen lock does not corrupt completion: on return, elapsed
    /// catches up to real time and the scene finishes if its span has
    /// passed, with needs/effects applied exactly once.
    var startedAt: Double?
    var stageIndex = -1
    var lastRepeat = 0.0
    var repeatCount = 0
    var finished = false
    public var seconds: Double { plan.seconds(timing: app.set.service_timing) }

    public init(_ app: GameApp, plan: DailyLife.Plan, done: @escaping () -> Void) {
        self.plan = plan
        self.stages = DailyLife.actionStages(plan: plan, intensity: app.set.description_intensity,
                                             verbosity: app.set.narration_verbosity)
        self.done = done; super.init(app)
    }
    public override var context: InputContext { .narrate }
    public override func title() -> String { plan.title }
    public var fraction: Double { seconds <= 0 ? 1 : min(1, elapsed / seconds) }
    public var percent: Int { Int((fraction * 100).rounded()) }
    public var remainingSeconds: Int { max(0, Int((seconds - elapsed).rounded(.up))) }

    public override func onShow() {
        if startedAt == nil { startedAt = app.now }
        if let amb = plan.ambience { app.ambience(amb) }
        app.say("\(plan.title). About \(plan.minutes) minutes here, about \(BuildingSounds.realDurationText(seconds: seconds)) for you. Every action described, sounds and haptics throughout. Press Enter to skip ahead, or ask for progress any time.", true)
        advanceStageIfNeeded()
    }

    func advanceStageIfNeeded() {
        var next = stageIndex
        for (i, stage) in stages.enumerated() where fraction >= stage.fraction { next = i }
        guard next > stageIndex else { return }
        let crossed = Array((stageIndex + 1)...next)
        for i in (crossed.count > 2 ? [next] : crossed) {
            app.sfx(stages[i].sound, pan: stages[i].pan)
            app.haptic(stages[i].haptic)
        }
        stageIndex = next
        lastRepeat = elapsed
        let stage = stages[next]
        app.say(next == 0 ? stage.narration : "\(stage.title), \(percent) percent. \(stage.narration)", true)
    }

    func progressText() -> String {
        let stage = stages[max(0, stageIndex)]
        return "\(plan.title): current action, \(stage.title). \(percent) percent done, about \(BuildingSounds.realDurationText(seconds: Double(remainingSeconds))) left. Enter skips ahead."
    }

    public override func update(_ dt: Double) {
        guard !finished else { return }
        elapsed += dt
        if let startedAt, app.now > startedAt {
            elapsed = max(elapsed, app.now - startedAt)
        }
        if elapsed >= seconds { finish(skipped: false); return }
        advanceStageIfNeeded()
        if elapsed - lastRepeat >= plan.effectiveRepeatInterval(timing: app.set.service_timing) {
            lastRepeat = elapsed
            repeatCount += 1
            let pan = [-0.3, 0.0, 0.3, 0.0][repeatCount % 4]
            let sound = plan.repeatSounds.isEmpty ? plan.repeatSound
                : plan.repeatSounds[repeatCount % plan.repeatSounds.count]
            let hap = plan.repeatHaptics.isEmpty ? plan.repeatHaptic
                : plan.repeatHaptics[repeatCount % plan.repeatHaptics.count]
            app.sfx(sound, pan: pan, vol: 0.6)
            app.haptic(hap)
        }
    }

    func finish(skipped: Bool) {
        guard !finished else { return }
        finished = true
        if app.stack.last === self { app.popQuiet() }
        if plan.ambience != nil { app.ambience(nil) }
        if skipped { app.say("Skipping ahead to the end of \(plan.title.lowercased()).", true) }
        done()
    }

    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .enter, .space, .escape:
            app.host?.stopSpeech(); finish(skipped: true)
        case .speakCurrent, .down, .right, .char("p"):
            app.say(progressText(), true)
        case .ctrl:
            app.host?.stopSpeech()
        case .f1:
            app.say("You are \(plan.title.lowercased()). Realistic timing runs in full real time, 1 real minute per game minute, every action described with sounds and haptics. Enter skips ahead. Down or P says how far through you are, with percent and real time left. Settings, Realistic timing, can shorten services, showering, care, eating, drinking, travel and sleep to shorter, quick or instant.", true)
        default:
            break
        }
    }
}
