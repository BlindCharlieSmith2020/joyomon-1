// SPDX-License-Identifier: GPL-2.0-or-later
// Character voice casting: one saved profile per character/NPC group. The
// identifier is an installed system voice identifier, so provider voices
// (Sapple, Classic TTS, ToBe Said and friends) appear beside Apple voices.
import Foundation

public struct VoiceProfile: Codable, Equatable {
    /// "" inherits the narrator (or the legacy built-in choice for narrator);
    /// "system" is the device default; anything else is a voice identifier.
    public var identifier = ""
    public var pitch = 1.0       // 0.5 ... 2.0
    public var rateOffset = 0    // -10 ... 10, added to the global speed
    public var volume = 1.0      // 0 ... 1
    /// Optional audio effect for this slot: none, reverb, echo, cave,
    /// robot, telephone, deep or bright. Applied to rendered speech so
    /// it works with TalkBack/VoiceOver off (self-voicing).
    public var effect = "none"
    public var effectAmount = 0.5 // 0 ... 1
    public static let effects = ["none","reverb","echo","cave","robot","telephone","deep","bright"]
    public init(identifier: String = "", pitch: Double = 1.0, rateOffset: Int = 0, volume: Double = 1.0, effect: String = "none", effectAmount: Double = 0.5) {
        self.identifier = identifier
        self.pitch = min(2.0, max(0.5, pitch))
        self.rateOffset = clampInt(rateOffset, -10, 10)
        self.volume = min(1.0, max(0.0, volume))
        self.effect = VoiceProfile.effects.contains(effect) ? effect : "none"
        self.effectAmount = min(1.0, max(0.0, effectAmount))
    }
    enum CodingKeys: String, CodingKey { case identifier, pitch, rateOffset, volume, effect, effectAmount }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        identifier = try c.decodeIfPresent(String.self, forKey: .identifier) ?? ""
        pitch = min(2.0, max(0.5, try c.decodeIfPresent(Double.self, forKey: .pitch) ?? 1.0))
        rateOffset = clampInt(try c.decodeIfPresent(Int.self, forKey: .rateOffset) ?? 0, -10, 10)
        volume = min(1.0, max(0.0, try c.decodeIfPresent(Double.self, forKey: .volume) ?? 1.0))
        let e = try c.decodeIfPresent(String.self, forKey: .effect) ?? "none"
        effect = VoiceProfile.effects.contains(e) ? e : "none"
        effectAmount = min(1.0, max(0.0, try c.decodeIfPresent(Double.self, forKey: .effectAmount) ?? 0.5))
    }
    public var isExplicit: Bool { !identifier.isEmpty }
    /// A character group with no explicit casting must not silently inherit
    /// the narrator. Pick a stable, distinct installed voice instead, so
    /// setting only the narrator (for example Ivy) does not make Ivy read
    /// every character's lines.
    public static func automatic(group: String, installedIdentifiers: [String], narratorIdentifier: String) -> VoiceProfile {
        let candidates = installedIdentifiers.filter { !$0.isEmpty && $0 != narratorIdentifier }
        guard !candidates.isEmpty else { return VoiceProfile(identifier: "system") }
        let groupIndex = VoiceGroups.all.firstIndex { $0.id == group } ?? VoiceGroups.all.count - 1
        // A stride keeps neighbouring groups apart when many voices exist.
        let chosen = candidates[(groupIndex * 7 + 3) % candidates.count]
        // Children sound like children even before casting: their slots
        // sit well above adult pitch, teens a little above, elders below.
        // A small per-slot offset keeps neighbouring slots distinct.
        let base = VoiceGroups.defaultPitch(group)
        let offset = Double((groupIndex * 37) % 9 - 4) * 0.02
        return VoiceProfile(identifier: chosen, pitch: base + offset)
    }
}

public struct InstalledVoice: Equatable {
    public let identifier: String
    public let name: String
    public let language: String
    public let quality: String
    public init(identifier: String, name: String, language: String, quality: String) {
        self.identifier = identifier; self.name = name; self.language = language; self.quality = quality
    }
    public var label: String { "\(name), \(language), \(quality)" }
}

public enum VoiceGroups {
    /// Every castable voice slot. Charlie asked for more than sixty,
    /// children's voices included, so children get eleven slots of their
    /// own (toddler through teen) beside the original fifteen groups,
    /// whose ids are unchanged so old casting and saves carry over.
    public static let all: [(id: String, title: String, sample: String)] = [
        ("narrator", "Narrator and menus", "Kia ora, I'm the narrator. Your adventure begins in Whangārei."),
        ("player", "You, the player", "Kia ora, I'm ready for an adventure!"),
        ("mum", "Mum Mere", "Kia ora love, have you eaten? Come home any time."),
        ("nikau", "Nikau, your brother", "Race you to the dairy! Last one there is a rotten kūmara!"),
        ("professor", "Professor Kingi", "Kia ora, and welcome to Aotearoa! I'm Professor Kingi."),
        ("tama", "Tama, your rival", "I'm not late, everyone else is early!"),
        ("nurse", "Nurses and clinic staff", "Kia ora! Welcome to the Joyomon Clinic. I'll look after your team."),
        ("shopkeeper", "Shopkeepers and café staff", "Kia ora! Pies are hot, drinks are cold. What can I get you?"),
        ("trainer", "Trainers", "I challenge you to a battle!"),
        ("leader", "Gym leaders and champions", "You've come a long way. Show me what you've learned!"),
        ("villain", "Gorse Syndicate villains", "The South Island will be ours!"),
        ("child", "Children", "My pīwakawaka follows me everywhere!"),
        ("elder", "Elders and aunties and uncles", "Come in, love, the kettle's on."),
        ("family", "Family and close friends", "We're proud of you. Kia kaha!"),
        ("npc", "Everyone else", "Kia ora! Lovely day for exploring."),
        ("toddler", "Toddlers", "Look! Birdie! Birdie go tweet tweet!"),
        ("young_child", "Young children", "I drawed a Joyomon and it's got wings and everything!"),
        ("child_girl", "Girls", "My pīwakawaka can sing the whole song, listen!"),
        ("child_boy", "Boys", "Race you to the big tree! No cheating this time!"),
        ("older_child", "Older children", "When I'm ten I'm going to catch a real Joyomon myself."),
        ("school_child", "School children and pupils", "Miss said we can bring our Joyomon cards on Friday!"),
        ("playground_child", "Playground children", "Tag, you're it! You can't catch me round the slide!"),
        ("child_trainer", "Child trainers", "My Joyomon is small but brave, just like me!"),
        ("teen_girl", "Teenage girls", "Okay, that battle was actually kind of amazing."),
        ("teen_boy", "Teenage boys", "Nah, my team's way stronger than last week, watch this."),
        ("dad", "Dad", "Good on you, kiddo. Ring if you need a ride home."),
        ("sister", "Sisters", "Don't tell Mum, but I saved you the last biscuit."),
        ("cousin", "Cousins", "Cuz! Haven't seen you since the last big feed!"),
        ("aunty", "Aunties", "Come here, love, give your aunty a hug."),
        ("uncle", "Uncles", "Righto, who wants to hear about the one that got away?"),
        ("grandma", "Grandmothers and nanas", "Sit down, dear, there's soup and fresh bread."),
        ("grandpa", "Grandfathers and koro", "Back in my day we walked to school through the frost."),
        ("michael", "Michael, your cousin", "Morning! Sheets, shower, then you're ready for the day."),
        ("treena", "Aunty Treena", "Morning and night ones are in the bottles, all sorted."),
        ("basil", "Uncle Basil", "Dinner's nearly ready, come and sit up."),
        ("teacher", "Teachers", "Kia ora class, today we're learning about native birds."),
        ("librarian", "Librarians", "That book is due back in three weeks, enjoy!"),
        ("pharmacist", "Pharmacists", "Take one in the morning and one at night, with food."),
        ("dentist", "Dentists and dental staff", "Open wide for me, nearly done, you're doing great."),
        ("vet", "Vets", "Let's have a gentle look at this brave Joyomon."),
        ("hairdresser", "Hairdressers and barbers", "Just a tidy up today, or are we going shorter?"),
        ("bus_driver", "Bus and coach drivers", "Mind the step, seats up the back are free."),
        ("ferry_captain", "Ferry and boat captains", "Welcome aboard, we'll be away in five minutes."),
        ("police_officer", "Police officers", "Kia ora, is everything all right here?"),
        ("firefighter", "Firefighters", "Stand well back, please, we've got this."),
        ("paramedic", "Paramedics and ambulance staff", "You're in good hands, just breathe nice and slow."),
        ("farmer", "Farmers", "She'll be right, rain's coming Thursday though."),
        ("fisher", "Fishers and anglers", "Should have seen the snapper I nearly landed!"),
        ("scientist", "Scientists and researchers", "Fascinating! The data suggests something wonderful."),
        ("artist", "Artists", "Hold still, the light on the harbour is perfect."),
        ("musician", "Musicians and singers", "One, two, three, and sing it like you mean it!"),
        ("busker", "Buskers", "Thank you kindly! This next song is for Whangārei."),
        ("athlete", "Athletes and sportspeople", "Personal best today, I can feel it!"),
        ("neighbour_woman", "Women neighbours", "Your garden's looking lovely this spring."),
        ("neighbour_man", "Men neighbours", "Need a hand with that fence this weekend?"),
        ("receptionist", "Receptionists", "Kia ora, take a seat and we'll call your name."),
        ("cafe_worker", "Café workers and baristas", "Flat white for Charlie, nice and hot!"),
        ("dairy_worker", "Dairy and corner-shop workers", "Milk's in the chiller, bread came in this morning."),
        ("market_seller", "Market stall sellers", "Fresh kūmara, two dollars a bag, get in quick!"),
        ("trainer_woman", "Women trainers", "My team and I have trained all winter for this!"),
        ("trainer_man", "Men trainers", "No holding back, let's see your best Joyomon!"),
        ("young_trainer", "Young trainers", "I only just started, but I'm not scared!"),
        ("old_trainer", "Older trainers", "Sixty years of battles, and I still love every one."),
        ("gym_leader_woman", "Women gym leaders", "Welcome to my gym. Show me your heart."),
        ("gym_leader_man", "Men gym leaders", "You've earned this battle. Let's begin!"),
        ("champion", "Champions", "So we meet at last. Give me everything you've got!"),
        ("villain_leader", "Gorse Syndicate leader", "Everything is proceeding exactly as I planned."),
        ("villain_grunt_woman", "Gorse Syndicate women grunts", "The boss says nobody gets past me!"),
        ("villain_grunt_man", "Gorse Syndicate men grunts", "Heh, you're in the wrong place, trainer."),
        ("villain_scientist", "Gorse Syndicate scientists", "The experiment is almost complete, stand back!"),
        ("radio_announcer", "Radio announcers", "Good morning Northland, here's the weather."),
        ("advert_voice", "Advert and jingle voices", "Try it today, you'll love it, guaranteed!"),
        ("phone_caller", "Phone callers", "Hello? Oh good, I caught you, how are you?"),
        ("meeting_chair", "Meeting chairmen", "Welcome everyone, let's open with song."),
        ("meeting_reader", "Meeting readers", "Let's read the paragraph together."),
        ("prayer_voice", "Prayer voices", "Thank you for this day and for each other."),
        ("singing_voice", "Congregation singing", "Sing out with joy, everyone together."),
        ("tutorial_voice", "Tutorial and help voices", "Press Enter to talk to people and read signs."),
    ]
    public static var count: Int { all.count }
    /// The children's slots, youngest first.
    public static let childIDs = ["child", "toddler", "young_child", "child_girl", "child_boy",
                                  "older_child", "school_child", "playground_child", "child_trainer",
                                  "teen_girl", "teen_boy"]
    public static func isChild(_ id: String) -> Bool { childIDs.contains(id) }
    /// Pitch an uncast slot starts at, so children sound young and elders
    /// settled even with an ordinary adult installed voice.
    public static func defaultPitch(_ id: String) -> Double {
        switch id {
        case "toddler": return 1.7
        case "young_child": return 1.55
        case "child", "child_girl", "playground_child": return 1.45
        case "child_boy", "school_child", "child_trainer": return 1.4
        case "older_child": return 1.3
        case "teen_girl": return 1.2
        case "teen_boy", "young_trainer": return 1.12
        case "elder", "grandma", "grandpa", "old_trainer": return 0.85
        case "villain", "villain_leader", "villain_grunt_man": return 0.8
        case "professor", "leader", "champion": return 0.92
        case "nikau", "tama": return 1.15
        case "mum", "aunty", "treena": return 1.05
        default: return 1.0
        }
    }
    public static func title(_ id: String) -> String { all.first { $0.id == id }?.title ?? id }
    public static func sample(_ id: String) -> String { all.first { $0.id == id }?.sample ?? "Kia ora!" }

    /// Route a dialogue speaker name to its casting group. Specific
    /// people and roles first, so a girl, a toddler, a busker and Aunty
    /// Treena each land in their own slot; the original broad groups
    /// still catch everyone else.
    public static func group(forSpeaker speaker: String?, playerName: String) -> String {
        guard let raw = speaker, !raw.isEmpty else { return "narrator" }
        let s = raw.lowercased()
        if s == playerName.lowercased() || s == "you" { return "player" }
        // Named family first: they have slots of their own.
        if s.contains("treena") { return "treena" }
        if s.contains("basil") { return "basil" }
        if s.contains("michael") { return "michael" }
        if s.contains("professor") || s.contains("kingi") { return "professor" }
        if s == "mum" || s.contains("mere") && !s.contains("nurse") { return "mum" }
        if s.contains("nikau") { return "nikau" }
        if s.contains("tama") { return "tama" }
        // Children, youngest and most specific first.
        if s.contains("toddler") || s.contains("baby") { return "toddler" }
        if s.contains("teen") && (s.contains("girl") || s.contains("she")) { return "teen_girl" }
        if s.contains("teen") { return "teen_boy" }
        if s.contains("young child") || s.contains("little kid") || s.contains("little girl") || s.contains("little boy") { return "young_child" }
        if s.contains("child trainer") || s.contains("kid trainer") { return "child_trainer" }
        if s.contains("pupil") || s.contains("school") || s.contains("student") { return "school_child" }
        if s.contains("playground") { return "playground_child" }
        if s.contains("older child") || s.contains("big kid") { return "older_child" }
        if s.contains("girl") { return "child_girl" }
        if s.contains("boy") { return "child_boy" }
        if s.contains("kid") || s.contains("child") { return "child" }
        // Family roles.
        if s.contains("grandma") || s.contains("nana") || s.contains("grandmother") { return "grandma" }
        if s.contains("grandpa") || s.contains("koro") || s.contains("grandfather") { return "grandpa" }
        if s.contains("aunty") || s.contains("auntie") { return "aunty" }
        if s.contains("uncle") { return "uncle" }
        if s.contains("dad") || s.contains("father") || s.contains("papa") { return "dad" }
        if s.contains("sister") { return "sister" }
        if s.contains("cousin") || s.contains("cuz") { return "cousin" }
        if s.contains("elder") || s.contains("kaumātua") || s.contains("grand") { return "elder" }
        // Villains, finer first.
        if s.contains("syndicate scientist") || s.contains("gorse scientist") { return "villain_scientist" }
        if s.contains("syndicate leader") || s.contains("gorse leader") || s.contains("boss") && s.contains("gorse") { return "villain_leader" }
        if s.contains("grant marsh") || s.contains("victor thorne") { return "villain" }
        if s.contains("gorse") || s.contains("grunt") || s.contains("syndicate") { return "villain" }
        // Leaders and trainers.
        if s.contains("champion") { return "champion" }
        if s.contains("leader") || s.contains("hēmi") || s.contains("hemi") { return "leader" }
        if s.contains("young trainer") { return "young_trainer" }
        if s.contains("old trainer") || s.contains("veteran trainer") { return "old_trainer" }
        if s.contains("trainer") || s.contains("ranger") || s.contains("tramper") || s.contains("angler") || s.contains("birdwatcher") || s.contains("kayaker") || s.contains("hiker") || s.contains("skier") || s.contains("surfer") || s.contains("photographer") || s.contains("botanist") || s.contains("guide") { return "trainer" }
        // Health and services.
        if s.contains("dentist") || s.contains("dental") { return "dentist" }
        if s.contains("pharmacist") || s.contains("pharmacy") { return "pharmacist" }
        if s.contains("vet") { return "vet" }
        if s.contains("nurse") || s.contains("clinic") || s.contains("doctor") || s.contains("dr ") || s.contains("urolog") || s.contains("radiograph") || s.contains("therapist") || s.contains("hospital") { return "nurse" }
        if s.contains("hairdresser") || s.contains("barber") { return "hairdresser" }
        if s.contains("librarian") || s.contains("library") { return "librarian" }
        if s.contains("teacher") || s.contains("principal") { return "teacher" }
        if s.contains("bus driver") || s.contains("coach driver") { return "bus_driver" }
        if s.contains("ferry") || s.contains("captain") || s.contains("skipper") { return "ferry_captain" }
        if s.contains("police") || s.contains("constable") { return "police_officer" }
        if s.contains("firefighter") || s.contains("fire officer") { return "firefighter" }
        if s.contains("paramedic") || s.contains("ambulance") { return "paramedic" }
        if s.contains("farmer") { return "farmer" }
        if s.contains("fisher") || s.contains("fisherman") || s.contains("fisherwoman") { return "fisher" }
        if s.contains("scientist") || s.contains("researcher") { return "scientist" }
        if s.contains("busker") { return "busker" }
        if s.contains("musician") || s.contains("singer") { return "musician" }
        if s.contains("artist") || s.contains("painter") { return "artist" }
        if s.contains("athlete") || s.contains("swimmer") || s.contains("runner") { return "athlete" }
        if s.contains("barista") || s.contains("café") || s.contains("cafe") { return "cafe_worker" }
        if s.contains("dairy") { return "dairy_worker" }
        if s.contains("market") || s.contains("stall") { return "market_seller" }
        if s.contains("receptionist") { return "receptionist" }
        if s.contains("shopkeeper") || s.contains("checkout") || s.contains("cashier") || s.contains("travel desk") || s.contains("tech desk") || s.contains("wrapper") { return "shopkeeper" }
        if s.contains("neighbour") || s.contains("neighbor") { return "neighbour_woman" }
        if s.contains("radio") || s.contains("announcer") { return "radio_announcer" }
        if s.contains("advert") || s.contains("jingle") { return "advert_voice" }
        if s.contains("charlie") || s.contains("friend") || s.contains("whānau") { return "family" }
        return "npc"
    }
}
