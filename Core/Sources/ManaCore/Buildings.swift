// SPDX-License-Identifier: GPL-2.0-or-later
// Every building enterable, with its real services inside (1.3.9).
//
// Audit before this change: named businesses from OpenStreetMap already had interiors
// (1,003 entrances, 3,745 interior maps), but most staff only chatted — a hairdresser
// could not cut hair, a massage clinic could not give a massage — and plain houses
// ('h' squares) and some landmark buildings (NorthAble, Whangārei Central Library,
// Tūranga, Okara Shopping Centre, Charlie's Bakery...) could not be entered at all.
//
// Now: staff in every interior offer the services that place really provides (bookable
// through the same appointments system as Doctor Conlin Locke / hospital / Tai Massage),
// and any house, landmark building, park or marae without its own interior opens a
// generated interior on the spot — one reusable map, re-dressed per building, so
// thousands of houses do not mean thousands of maps in memory. Outdoor landmarks that
// are not buildings (memorials, statues, lookouts, views) stay outside, described
// properly, with a sit-and-reflect service when you interact with them. Access is
// stated honestly per place: a house may have a step and a handrail, a library is
// step-free with a hearing loop, and so on.
import Foundation

public enum BuildingKind: String {
    case house, park, marae, library, museum, worship, school, kindy, hall, theatre
    case lodging, sports, health, doctor, hospital, dental, pharmacy, vet, hair, massage
    case bank, civic, office, cafe, pub, food, dairy, big, clothes, books, tech, pet
    case workshop, shop, landmark
}

public enum Buildings {
    /// Words that mean "not a building you go inside" — memorials, views, statues.
    static let outdoorOnly = ["memorial", "statue", "lookout", "view to", "mural", "cul-de-sac",
                              "parked car", "gift posters", "sculptures", "sign:", "capital sign",
                              "road to the orchards", "river mouth", "giant gumboot", "historic place",
                              "historic hilltop", "mount stewart", "centre of new zealand walk",
                              "dc-3", "aeroplane", "redoubt", "te awanui", "bay explorer"]
    static let parkWords = ["park", "reserve", "domain", "gardens", "beach", "recreation ground",
                            "secret garden", "stadium", "botanic", "cathedral square", "marina",
                            "hot water rock pools", "sports ground"]

    public static func kind(name: String, what: String = "", intro: String = "") -> BuildingKind {
        let t = (name + " " + what + " " + intro).lowercased()
        func has(_ ws: [String]) -> Bool { ws.contains { t.contains($0) } }
        if has(["marae"]) { return .marae }
        if has(["hospital"]) { return .hospital }
        if has(["medical centre", "doctor", "gp ", "health centre"]) { return .doctor }
        if has(["dental", "dentist", "orthodont"]) { return .dental }
        if has(["pharmacy", "chemist"]) { return .pharmacy }
        if has(["veterinary", "vet clinic", "vet "]) { return .vet }
        if has(["massage", "reflexology"]) { return .massage }
        if has(["hairdresser", "barber", "beauty salon", "nail", "tattoo"]) { return .hair }
        if has(["library", "tūranga"]) { return .library }
        if has(["museum", "gallery", "claphams", "art gallery"]) { return .museum }
        if has(["kingdom hall", "church", "cathedral", "chapel", "mosque", "temple"]) { return .worship }
        if has(["kindergarten", "childcare", "preschool"]) { return .kindy }
        if has(["school", "college", "university", "campus", "tutoring"]) { return .school }
        if has(["theatre", "cinema", "baycourt", "arts centre", "events venue"]) { return .theatre }
        if has(["hotel", "motel", "hostel", "backpackers", "guest house", "apartments", "lodge"]) { return .lodging }
        if has(["gym", "sports centre", "fitness", "swimming pool", "bowling", "dance studio", "dojo", "martial arts"]) { return .sports }
        if has(["physio", "optometrist", "hearing clinic", "audiolog", "podiatrist", "counselling",
                "clinic", "health service", "northable", "disability support", "rest home", "nursing"]) { return .health }
        if has(["bank", "post shop", "post office", "money exchange"]) { return .bank }
        if has(["police", "fire station", "council", "courthouse", "townhall", "public building",
                "bus station", "railway station", "visitor centre", "information centre"]) { return .civic }
        if has(["café", "cafe", "restaurant", "takeaway", "coffee"]) { return .cafe }
        if has(["pub", "bar ", "tavern", "nightclub"]) { return .pub }
        if has(["dairy", "convenience"]) { return .dairy }
        if has(["bakery", "butcher", "greengrocer", "deli", "fruit and vegetable", "seafood",
                "confectionery", "chocolate", "ice cream", "health food", "supermarket"]) {
            return t.contains("supermarket") ? .big : .food
        }
        if has(["shopping centre", "department store", "hardware", "furniture", "garden centre",
                "warehouse", "variety store"]) { return .big }
        if has(["clothing", "shoe shop", "op shop", "second-hand", "bag shop"]) { return .clothes }
        if has(["bookshop", "stationery", "newsagent"]) { return .books }
        if has(["phone shop", "electronics", "computer", "games shop", "internet café", "appliance"]) { return .tech }
        if has(["pet shop"]) { return .pet }
        if has(["workshop", "car repair", "tyre", "bicycle", "bike shop", "motorbike", "car yard", "craft"]) { return .workshop }
        if has(["community centre", "social club", "clubhouse", "hall", "market hall"]) { return .hall }
        if has(["office", "law firm", "accountant", "real estate", "insurance", "employment",
                "architect", "charity", "organisation", "travel agent", "print shop", "courier"]) { return .office }
        if has(parkWords) { return .park }
        if has(outdoorOnly) { return .landmark }
        if has(["shop", "store", "florist", "jewellery", "gift", "toy", "music shop", "sports shop",
                "outdoor shop", "laundromat", "dry cleaner", "petrol station", "bottle store",
                "vape", "lotto", "pawn", "art shop", "fabric", "homeware", "kitchen shop",
                "cosmetics", "perfumery", "wine shop"]) { return .shop }
        return .house
    }

    /// Can you walk into this square? Houses, parks, marae and landmark buildings yes;
    /// memorials, statues and views no — they are explored from outside.
    public static func enterable(name: String, what: String = "") -> Bool {
        kind(name: name, what: what) != .landmark
    }

    public static func access(_ kind: BuildingKind) -> String {
        switch kind {
        case .house: return "A private home: there may be a step at the front door with a handrail, and the resident will guide you in, describe the rooms, and show you the toilet. Support person and guide dog welcome."
        case .park: return "Step-free paths from the footpath, seats with backs, an accessible toilet block, drinking fountain, and shade. Staff or locals can guide you to the best spots."
        case .marae: return "Visited by invitation: you are welcomed at the gate, shoes come off at the wharenui door, and seating, accessible toilet and a quiet corner are provided. Support person and guide dog welcome; a host will guide you throughout."
        case .library, .museum, .theatre, .civic, .hall, .school:
            return "Step-free entrance with automatic doors, lifts where there are floors, accessible toilets, hearing loop, large-print and braille signs, quiet room, support person and guide dog welcome, and staff happy to guide you and describe everything aloud."
        case .doctor, .hospital, .health, .dental, .pharmacy:
            return ServiceCatalogue.doctorAccess
        case .worship:
            return "Step-free entrance, accessible toilet, hearing loop, large-print songbooks and programmes, quiet room for parents and anyone who needs it, support person and guide dog welcome, and attendants who will find you a seat and guide you."
        case .lodging:
            return "Step-free reception, accessible rooms with roll-in showers on the ground floor, accessible toilet, large-print information, support person and guide dog welcome, and staff who will guide you to your room and describe it."
        case .sports:
            return "Step-free entry, accessible changing rooms and toilets, hoist and ramp into the pool where there is one, tactile markers on equipment, support person and guide dog welcome, and instructors who describe every movement aloud."
        default:
            return ServiceCatalogue.shopAccess
        }
    }

    static func slug(_ s: String) -> String {
        String(s.lowercased().map { $0.isLetter || $0.isNumber ? $0 : "_" }).prefix(40).description
    }

    /// The real services this place provides, bookable or go-now, at representative NZ prices.
    public static func services(kind: BuildingKind, place: String) -> [GameService] {
        func s(_ id: String, _ name: String, _ cents: Int, _ minutes: Int, _ desc: String, _ outcome: String,
               mood: Double = 7, energy: Double = 0, hygiene: Double = 0) -> GameService {
            GameService(id: "bld_\(slug(place))_\(id)", name: name, place: place, category: "Buildings",
                        cents: cents, minutes: minutes, desc: desc, outcome: outcome,
                        access: access(kind), mood: mood, energy: energy, hygiene: hygiene)
        }
        switch kind {
        case .doctor: return ServiceCatalogue.doctor
        case .hospital: return ServiceCatalogue.hospital
        case .massage:
            if place.lowercased().contains("tai") {
                return ServiceCatalogue.shops.filter { $0.place == "Tai Massage" }
            }
            return [s("massage30", "Massage, 30 minutes", 5500, 30, "Neck, shoulders and back, pressure to suit you.", "Warm hands, quiet music, and knots you did not know you had, gone. You float out.", mood: 14, energy: 6),
                    s("massage60", "Massage, 60 minutes", 8500, 60, "A full hour, full body, pressure to suit you.", "An hour of deep relaxation. Your shoulders drop about ten centimetres.", mood: 18, energy: 10),
                    s("massage90", "Massage, 90 minutes", 12000, 90, "Ninety minutes, head to toe.", "Ninety minutes later you are a new person. Water and a quiet sit before you head out.", mood: 22, energy: 14),
                    s("reflex", "Foot reflexology, 45 minutes", 6500, 45, "Pressure points through the feet.", "Your feet tingle pleasantly and your whole body feels lighter.", mood: 14, energy: 8)]
        case .hair:
            return [s("cut", "Haircut", 4500, 15, "A 15-minute wash, cut and finish, styled how you like it.", "Snip, snip. The stylist describes the result and checks the back with your hand. Sharp!", mood: 12, hygiene: 10),
                    s("trim", "Trim and tidy-up", 3000, 10, "A quick tidy around the edges.", "Neat and tidy in ten minutes.", mood: 9, hygiene: 8),
                    s("wash", "Wash and blow-dry", 4000, 20, "A relaxing wash with a head massage, then a blow-dry.", "Warm water, lovely smells, and hair that behaves itself.", mood: 12, hygiene: 14),
                    s("colour", "Colour or treatment", 9500, 90, "Colour, foils or a deep treatment, patch test first.", "New colour, described shade by shade. You will turn heads.", mood: 14, hygiene: 10)]
        case .dental:
            return [s("check", "Dental check-up and clean", 9500, 55, "Nearly an hour for examination, scale and polish, X-rays if needed.", "The dentist explains each tooth in plain words. Clean, smooth, and a plan you understand.", mood: 8, hygiene: 12),
                    s("filling", "Filling", 22000, 55, "Numbing first, then the filling, checked by bite.", "Numb, drilled, filled, polished. The numbness wears off by afternoon tea.", mood: 6),
                    s("emergency", "Emergency toothache appointment", 12000, 45, "Same-day help for pain, swelling or a broken tooth.", "They find the culprit tooth, settle the pain, and book the proper fix.", mood: 10)]
        case .pharmacy:
            return ServiceCatalogue.shops.filter { $0.id.hasPrefix("chemist_") } +
                [s("script", "Collect a prescription", 500, 10, "Your prescription, labelled in large print if you ask, with the pharmacist talking through each medicine.", "The pharmacist reads the label aloud, checks you know what each tablet is for, and pops them in a bag with a tactile marker.", mood: 8),
                 s("advice", "Ask the pharmacist", 0, 10, "Free advice on medicines, minor illness, and what is safe to take together.", "Sensible, kind advice, and a clear plan for what to do if it does not settle.", mood: 8)]
        case .vet:
            return [s("check", "Pet health check", 7500, 20, "A full check for your pet: weight, teeth, heart, and vaccinations due.", "The vet talks you through every finding by feel and sound. Your pet is pronounced a very good animal.", mood: 10),
                    s("vaccine", "Pet vaccination", 6500, 15, "Annual booster and health check together.", "One quick jab, a treat for bravery, and the record updated.", mood: 8),
                    s("groom", "Grooming and nail clip", 5500, 60, "Wash, brush, nails, and ears checked.", "Your pet comes back smelling wonderful and looking very pleased with itself.", mood: 12, hygiene: 8)]
        case .health:
            return [s("appt", "Appointment here", 6500, 30, "An appointment with the clinician, with your access needs noted in advance.", "You are listened to properly, everything is explained in plain words, and the next steps are agreed together. Summary in large print, braille, audio or email.", mood: 10),
                    s("assess", "Assessment and advice", 0, 30, "A first assessment: what help is available, equipment, funding, and referrals.", "A clear picture of what support exists and how to get it, with forms filled in together.", mood: 10),
                    s("equipment", "Equipment trial and fitting", 0, 45, "Try equipment hands-on: mobility aids, magnifiers, talking devices, orthotics.", "You try everything by touch, adjust it to fit, and take home what works.", mood: 12)]
        case .library:
            return [s("borrow", "Borrow books, audiobooks and large print", 0, 20, "Staff help you choose; audiobooks, large print, braille and e-books on your device.", "A stack of good listening, issued to your card, with due dates read aloud and emailed.", mood: 12),
                    s("computer", "Computer and internet help", 0, 45, "Free computers with screen reader and magnification, and staff who can help.", "Email sent, forms done, and a new trick learned on the computer.", mood: 10),
                    s("print", "Printing, copying and scanning", 200, 10, "Print documents, copy ID, scan letters to email.", "Printed, copied and scanned, with staff reading back anything you need checked.", mood: 7),
                    s("event", "Storytime, book club or class", 0, 60, "Regular free events: storytime, book club, tech classes, author talks.", "Good company and a good story. The librarian saves you a seat near the front.", mood: 14),
                    s("study", "Book a study room", 0, 60, "A quiet room with a table, power points and wifi, bookable free.", "An hour of peace to study, write, or just think.", mood: 9, energy: 4)]
        case .museum:
            return [s("entry", "Look around the exhibitions", 0, 60, "Galleries with tactile exhibits, braille and large-print labels, and seats throughout.", "You explore by touch, sound and description. The host checks in to tell you what is new.", mood: 14),
                    s("audioguide", "Audio guide tour", 500, 45, "A handset audio guide describing every room and key exhibit.", "Room by room, story by story. You come out knowing this place properly.", mood: 14),
                    s("tour", "Guided tour with a host", 1000, 45, "A staff host walks with you, describing and answering questions.", "The best stories are never on the labels. Your host knows them all.", mood: 16)]
        case .worship:
            return [s("sit", "Sit quietly for a while", 0, 20, "A peaceful seat, no pressure, come and go as you please.", "Quiet, calm, and a moment to breathe. An attendant checks you have everything you need.", mood: 12, energy: 6),
                    s("meeting", "Attend a meeting or service", 0, 90, "Songs, a talk, and friendly people. Large-print songbooks and a hearing loop.", "You are welcomed, found a seat, and introduced to people nearby. The talk gives you plenty to think about.", mood: 16),
                    s("chat", "Talk with someone here", 0, 30, "A cup of tea and a chat about life, faith, or getting support.", "A warm cuppa and an unhurried conversation. No pressure, just kindness.", mood: 14)]
        case .marae:
            return [s("welcome", "Be welcomed onto the marae", 0, 45, "A host welcomes you at the gate, explains tikanga, and guides you into the wharenui, shoes off at the door.", "Karanga, whaikōrero, and a warm welcome. You feel the history in the carved posts under your hands.", mood: 18),
                    s("kai", "Share kai in the wharekai", 0, 45, "Food shared after the welcome, with hosts describing every dish.", "Boil-up, rewena bread, and stories around the table. Manaakitanga at its best.", mood: 18, energy: 10),
                    s("learn", "Learn about the marae and its history", 0, 30, "A host shares the history of the marae, the carvings, and the people.", "Names, stories and whakapapa, told where they happened.", mood: 14)]
        case .school:
            return [s("office", "Visit the school office", 0, 15, "Sign in, ask questions, enrolment and uniform information.", "The office manager helps with everything and reads forms aloud.", mood: 8),
                    s("tour", "Look around the school", 0, 30, "A guided walk: classrooms, hall, library, and playground, outside class time.", "You hear the school alive around you and feel the layout underfoot.", mood: 12),
                    s("hall", "Use the school hall", 3000, 60, "Hire the hall for a group, practice, or celebration.", "A big echoing hall, all yours for the hour.", mood: 12)]
        case .kindy:
            return [s("visit", "Visit and meet the teachers", 0, 30, "Look around, meet the kaiako, and hear how the day runs.", "Playdough, songs, and tiny chairs. The teachers explain everything warmly.", mood: 12),
                    s("enrol", "Enrolment chat", 0, 30, "Fees, hours, and settling-in, with forms read aloud.", "All sorted, with a start date and a plan for the first day.", mood: 10)]
        case .hall:
            return [s("group", "Join a group or class here", 500, 60, "Community groups meet here: exercise, craft, music, support groups.", "New people, a new skill, and a cup of tea afterwards.", mood: 16),
                    s("hire", "Hire the hall", 4000, 120, "Two hours for a party, practice, or meeting, kitchen included.", "Your event, your way, with the caretaker showing you the switches and the urn.", mood: 12),
                    s("look", "Look around", 0, 15, "See the hall, stage, kitchen and toilets, and what is on this week.", "The caretaker walks you through and reads the noticeboard aloud.", mood: 8)]
        case .theatre:
            return [s("show", "See a show or film", 1800, 120, "Audio-described performances where available, hearing loop, and staff to guide you to your seat.", "Lights down, story up. The audio description paints every scene, and the applause at the end is thunderous.", mood: 20),
                    s("tickets", "Buy tickets at the box office", 0, 10, "Staff read the programme aloud and find you the best seats for hearing and access.", "Tickets sorted, seats chosen, and the usher knows to expect you.", mood: 10)]
        case .lodging:
            return [s("night", "Stay the night, accessible room", 14500, 720, "An accessible ground-floor room, roll-in shower, breakfast included.", "A comfy bed, a hot shower, and breakfast in the morning. Staff describe the room layout and check on you at night.", mood: 16, energy: 40, hygiene: 20),
                    s("rest", "Rest in the lounge", 0, 30, "Sit in the lounge, charge your phone, use the accessible toilet.", "A quiet half hour off your feet, with a glass of water.", mood: 10, energy: 8)]
        case .sports:
            return [s("session", "Exercise session", 800, 60, "Gym, pool, or class, with instructors describing every movement.", "Heart pumping, muscles warm, and an instructor who checks your form by voice and touch.", mood: 16, energy: -6, hygiene: -6),
                    s("class", "Join a class", 1200, 60, "Yoga, aqua aerobics, dance, martial arts: classes for every level.", "Music, movement, and laughter when the steps go sideways.", mood: 18, energy: -4),
                    s("shower", "Shower and change", 300, 20, "Accessible changing room with shower seat and grab rails.", "Hot shower, clean clothes, ready for the rest of the day.", mood: 10, hygiene: 30)]
        case .bank:
            return [s("counter", "Banking at the counter", 0, 15, "Deposits, withdrawals, statements in large print, and help with forms.", "Everything done and read back to you, with a receipt in large print.", mood: 8),
                    s("advice", "Money advice appointment", 0, 30, "Accounts, savings, loans, and avoiding scams, explained plainly.", "A clear plan for your money, with nothing rushed and everything in writing.", mood: 10),
                    s("post", "Post a parcel or pay a bill", 650, 10, "Parcels weighed and sent, bills paid, stamps and courier bags.", "Parcel on its way, tracking number read aloud and texted to you.", mood: 7)]
        case .civic:
            return [s("counter", "Ask at the front counter", 0, 15, "Rates, permits, parking, local services: staff help and read forms aloud.", "Sorted at the counter, with a reference number and a name to ask for next time.", mood: 8),
                    s("report", "Report something or ask for help", 0, 20, "Lost property, a problem in the street, or advice on who to call.", "Listened to, logged, and given a clear next step.", mood: 9),
                    s("info", "Local information and maps", 0, 10, "What is on, where things are, accessible routes and toilets.", "A pocketful of local knowledge, including the best accessible toilets in town.", mood: 8)]
        case .office:
            return [s("appt", "Appointment here", 0, 30, "Meet the team, with documents read aloud and summaries in your chosen format.", "A professional, unhurried meeting, and everything in writing afterwards.", mood: 9),
                    s("advice", "Ask for advice", 0, 15, "A first chat about what you need and whether they can help.", "Honest advice and a clear idea of costs and next steps.", mood: 8)]
        case .cafe:
            return [s("coffee", "Coffee and something to eat", 1250, 30, "Order at the counter; staff bring it to your table and describe the cabinet.", "A perfect flat white and a warm scone, at a table by the window.", mood: 14, energy: 8),
                    s("lunch", "Lunch here", 2200, 45, "The full menu read aloud, specials included.", "A proper lunch, unhurried, with friendly service.", mood: 16, energy: 12)]
        case .pub:
            return [s("meal", "A pub meal", 2600, 60, "Fish and chips, steak, or the roast of the day, menu read aloud.", "A hearty meal and good company at the next table.", mood: 16, energy: 12),
                    s("drink", "A drink and the quiz or the game", 900, 60, "Soft drinks on tap, quiz night, or the game on the big screen with commentary.", "You join a quiz team and absolutely carry the music round.", mood: 16)]
        case .dairy, .food:
            return [s("shop", "Shop for groceries and treats", 1500, 15, "Staff help you find things and read labels and prices aloud.", "A bag of good things, and the owner remembers your usual.", mood: 10, energy: 6),
                    s("pie", "A hot pie and a drink", 850, 10, "Straight from the pie warmer, with a cold drink.", "Steak and cheese, flaky pastry, eaten outside in the sun. Perfect.", mood: 14, energy: 10)]
        case .big, .shop, .clothes, .books, .tech, .pet:
            return [s("browse", "Browse with a staff member's help", 0, 30, "Staff walk the aisles with you, describing stock, sizes, colours and prices.", "You find exactly what you came for, plus one thing you did not know you needed.", mood: 12),
                    s("buy", "Buy something here", 2500, 15, "Pay at the counter; staff read the total and receipt aloud.", "Bag in hand, receipt in large print, and a friendly goodbye.", mood: 11),
                    s("order", "Order something in", 0, 10, "If it is not in stock, they order it and ring you when it arrives.", "Ordered, with your name and number noted and a call promised.", mood: 9)]
        case .workshop:
            return [s("repair", "Repair or service", 8500, 60, "Diagnosis first, quote before work, loaner or a lift home if it takes a while.", "Fixed properly, old parts shown to you by feel, and the bill explained line by line.", mood: 10),
                    s("quote", "Get a quote", 0, 15, "Tell them the problem; they inspect and quote honestly.", "A straight answer and a fair price, in writing.", mood: 8)]
        case .park:
            return [s("walk", "Walk the paths", 0, 30, "Step-free paths, seats along the way, birdsong overhead.", "Fresh air, birdsong, and the crunch of the path. Your head clears.", mood: 16, energy: 4),
                    s("picnic", "Picnic on the grass", 0, 45, "A shady spot, a rug, and kai from the dairy.", "Sandwiches taste better outside. A duck supervises hopefully.", mood: 16, energy: 8),
                    s("play", "Playground and games", 0, 30, "Swings, slides, and room for a ball game.", "You are never too old for the swings. Fact.", mood: 16),
                    s("toilet", "Urinate in the accessible toilet block", 0, 3, "Accessible toilet with grab rails and room to turn. Urinating takes three minutes at most; defecating is a proper ten-to-fifteen-minute visit at home, a clinic or a café.", "Door locked, bladder emptied in a strong stream, wipe, flush, hands washed with soap. Clean, spacious, and exactly where the sign said.", mood: 6, hygiene: 6)]
        case .house:
            return [s("cuppa", "Come in for a cuppa", 0, 30, "The resident invites you in, describes the house, and puts the kettle on.", "Tea, biscuits, and stories about the street. You are made very welcome.", mood: 16, energy: 8),
                    s("rest", "Rest, toilet and charge your phone", 0, 20, "Sit down, use the toilet, charge your phone, fill your water bottle.", "Refreshed and recharged, literally and otherwise.", mood: 12, energy: 10, hygiene: 8),
                    s("tips", "Ask about the neighbourhood", 0, 15, "Local knowledge: best dairy, quiet streets, who to know.", "You leave knowing the street like a local.", mood: 10)]
        case .landmark:
            return [s("reflect", "Sit and take it in", 0, 15, "A seat nearby, the story of the place read aloud, and time to reflect.", "Quiet, and the weight of the place settles kindly.", mood: 12, energy: 4),
                    s("story", "Hear the story of this place", 0, 10, "What happened here, who it honours, and why it matters.", "Now you know, and you will tell the next person.", mood: 11)]
        }
    }

    public static func services(for map: GameMap) -> [GameService] {
        let staff = map.npcs["1"]?.what ?? ""
        let k = kind(name: map.name, what: staff, intro: map.intro ?? "")
        return services(kind: k, place: map.name)
    }
}

extension GameApp {
    /// Services inside the building you are standing in, offered by its staff.
    public func openBuildingServices(done: @escaping () -> Void = {}) {
        let kind = Buildings.kind(name: currentMap.name, what: currentMap.npcs["1"]?.what ?? "", intro: currentMap.intro ?? "")
        sfx(BuildingSounds.action(kind)); ambience(BuildingSounds.ambience(kind))
        let services = Buildings.services(for: currentMap)
        let items = services.map { svc in
            MenuItem(label: { svc.label }, { [unowned self] in self.openService(svc) },
                     info: { "\(svc.desc) Access: \(svc.access)" })
        } + [MenuItem("Just looking, thanks", { [unowned self] in self.popQuiet(); self.resumeQuiet(); done() })]
        let m = menu("Services at \(currentMap.name)", items,
                     intro: "Book a time or go now. \(services.first?.access ?? "") You have \(d.moneyText). I describes a service and its access.")
        m.onBack = { [unowned self] in self.popQuiet(); self.resumeQuiet(); done() }
        push(m)
    }

    /// Outdoor landmarks: sit, reflect, hear the story — explored from outside.
    public func openLandmarkServices(at p: P) {
        sfx(BuildingSounds.action(.landmark))
        let place = currentMap.placeAt[p]
        let name = place?.name ?? currentMap.name
        let services = Buildings.services(kind: .landmark, place: name)
        let items = services.map { svc in
            MenuItem(label: { svc.label }, { [unowned self] in self.openService(svc) },
                     info: { "\(svc.desc) Access: \(svc.access)" })
        } + [MenuItem("Keep exploring", { [unowned self] in self.popQuiet(); self.resumeQuiet() })]
        push(menu(name, items, intro: "\(place?.what ?? name). \(Buildings.access(.landmark))"))
    }

    /// Walk into a house, landmark building, park or marae that has no interior of its
    /// own: dress the one reusable visit map as that place and go in. The way out
    /// returns you to the exact square you were standing on.
    @discardableResult
    public func enterBuilding(at p: P, maunuUnlocked: Bool = false) -> Bool {
        let m = currentMap
        guard !m.indoor, let visit = World.maps["building_visit"] else { return false }
        let place = m.placeAt[p]
        let name = place?.name ?? (m.tile(p) == "Y" ? "the building" : "a house on \(m.name)")
        let what = place?.what ?? ""
        let kind = Buildings.kind(name: name, what: what)
        if !maunuUnlocked && MaunuGate.isArmstrongAvenue(name: name, what: what) {
            openMaunuGate(at: p)
            return true
        }
        guard kind != .landmark else {
            say("\(what.isEmpty ? name : what). This one is explored from outside. Press Enter to hear more and sit a while.", true)
            return false
        }
        let street = m.streetTown?.street(at: pos) ?? m.name
        let hostNames = ["Aroha", "Mere", "Hemi", "Priya", "Sione", "Ngaire", "Kiri", "Ana", "Wiremu", "Hana"]
        let host = hostNames[abs(name.hashValue) % hostNames.count]
        visit.name = kind == .house ? "A house on \(street)" : name
        visit.ground = kind == .park ? "grass" : kind == .marae || kind == .worship ? "carpet" : "wood"
        visit.music = m.music
        visit.ambience = BuildingSounds.ambience(kind)
        visit.intro = introText(kind: kind, name: name, what: what, street: street)
        visit.warps = [Warp(m.id, 0, "the way out to \(street)", at: pos)]
        visit.fixtures = fixtures(kind: kind)
        visit.npcs = [
            "1": NPC(host, "\(host), \(hostRole(kind))", [Talk([
                .say(greeting(kind: kind, name: name, host: host)),
                .choice("What would you like to do here?", [
                    ("Use the services here", [.custom("building_services")]),
                    ("Just looking around, thanks", [.say("Of course. Take your time, and sing out if you need anything.")]),
                ]),
            ])]),
            "2": NPC("Visitor", "another visitor", [Talk([.say(visitorLine(kind))])]),
        ]
        d.buildingReturnMap = m.id
        d.buildingReturnX = pos.x
        d.buildingReturnY = pos.y
        d.buildingReturnName = visit.name
        warp(to: "building_visit", index: 0, via: name)
        return true
    }

    /// After loading a save made inside a generated building, re-dress it.
    public func restoreBuildingVisit() {
        guard d.map == "building_visit", let visit = World.maps["building_visit"],
              !d.buildingReturnMap.isEmpty else { return }
        visit.name = d.buildingReturnName.isEmpty ? "Inside a building" : d.buildingReturnName
        visit.warps = [Warp(d.buildingReturnMap, 0, "the way out",
                            at: P(d.buildingReturnX, d.buildingReturnY))]
        if visit.npcs.isEmpty {
            visit.npcs = ["1": NPC("Host", "the host here", [Talk([
                .say("Kia ora, welcome back."),
                .choice("What would you like to do here?", [
                    ("Use the services here", [.custom("building_services")]),
                    ("Just looking around, thanks", [.say("Of course. Take your time.")]),
                ]),
            ])])]
        }
        visit.intro = "You are inside \(visit.name). The way out is behind you."
    }

    func hostRole(_ kind: BuildingKind) -> String {
        switch kind {
        case .house: return "the resident"
        case .park: return "a local enjoying the park"
        case .marae: return "your host on the marae"
        case .library: return "the librarian"
        case .museum: return "the host at the front desk"
        case .worship: return "an attendant by the door"
        case .school, .kindy: return "the office manager"
        case .lodging: return "the receptionist"
        default: return "the person at the front counter"
        }
    }

    func greeting(kind: BuildingKind, name: String, host: String) -> String {
        switch kind {
        case .house: return "Kia ora! I'm \(host). Come in, come in. Mind the step, there's a handrail on your left. Kettle's just boiled."
        case .park: return "Kia ora! Lovely day for it. I'm \(host). The paths are step-free and the seats are in the shade."
        case .marae: return "Nau mai, haere mai. I'm \(host). Welcome. I'll guide you in; shoes off at the wharenui door, and there's seating inside."
        case .library: return "Kia ora, welcome to \(name)! I'm \(host). Audiobooks and large print are just over there, and I can help with computers too."
        case .museum: return "Kia ora, welcome to \(name)! I'm \(host). Entry is free, and I can lend you the audio guide."
        default: return "Kia ora, welcome to \(name)! I'm \(host). How can I help today?"
        }
    }

    func visitorLine(_ kind: BuildingKind) -> String {
        switch kind {
        case .park: return "Best seat in the park, this one. Sun in the morning, shade by lunch."
        case .library: return "The new audiobooks just came in. Brilliant selection."
        case .house: return "Kia ora! Just visiting. The biscuits here are famous on this street."
        case .marae: return "It's a special place, this. Take your time."
        default: return "Kia ora! I come here all the time. They look after you here."
        }
    }

    func introText(kind: BuildingKind, name: String, what: String, street: String) -> String {
        let access = Buildings.access(kind)
        switch kind {
        case .house:
            return "A lived-in house on \(street): hallway, lounge with a comfy chair, kitchen bench, bookcase, and a toilet and basin off the hall. \(access) The way out is behind you."
        case .park:
            return "\(what.isEmpty ? name : what). Paths, grass, seats, a picnic table and a toilet block. \(access) The way out is behind you."
        case .marae:
            return "\(what.isEmpty ? name : what). You are welcomed at the gate and guided in. \(access) The way out is behind you."
        default:
            return "\(what.isEmpty ? name : what). Inside: a front counter, seating, shelves and rooms to explore, and staff who can help. \(access) The way out is behind you."
        }
    }

    func fixtures(kind: BuildingKind) -> [Character: (name: String, text: String)] {
        switch kind {
        case .house:
            return ["L": ("the toilet", "The toilet, with a grab rail beside it."),
                    "K": ("the basin", "The bathroom basin. You wash your hands."),
                    "A": ("the kitchen table", "The kitchen table. You sit for a moment."),
                    "O": ("the couch", "A comfy couch. You sink in for a moment."),
                    "J": ("the bookcase", "A bookcase full of books and family photos, described to you one by one."),
                    "G": ("the kitchen bench", "The kitchen bench, with the kettle still warm."),
                    "R": ("a desk", "A small desk with a computer and a talking clock."),
                    "Z": ("the hallway table", "A hallway table with keys, mail, and a bowl of mints.")]
        case .park:
            return ["L": ("the accessible toilet block", "The accessible toilet block, spacious with grab rails."),
                    "K": ("the drinking fountain", "A drinking fountain. Cold, fresh water."),
                    "A": ("a picnic table", "A picnic table in the shade. You sit for a moment."),
                    "O": ("a park bench", "A park bench with a back and armrests. You sit and listen to the birds."),
                    "J": ("an information board", "An information board, with a tactile map of the paths."),
                    "G": ("the playground", "The playground: swings, a slide, and very serious negotiations over the seesaw."),
                    "R": ("a barbecue", "A public barbecue, free to use. Someone's sausages smell amazing."),
                    "Z": ("the noticeboard", "A noticeboard with community notices, read aloud to you.")]
        default:
            return ["L": ("the accessible toilet", "The accessible toilet, with grab rails and room to turn."),
                    "K": ("the basin", "The basin. You wash your hands."),
                    "A": ("a table", "A table. You sit for a moment."),
                    "O": ("a row of chairs", "A row of chairs. You sit for a moment."),
                    "J": ("a bookcase", "A bookcase, with large-print and braille labels."),
                    "G": ("shelves", "Shelves. You run your hand along them."),
                    "R": ("a desk", "A desk with a computer and a phone."),
                    "Z": ("the front counter", "The front counter, with a hearing loop sign and a bell.")]
        }
    }
}
