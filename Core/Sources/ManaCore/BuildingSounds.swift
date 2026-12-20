// SPDX-License-Identifier: GPL-2.0-or-later
// Building and service sounds: every building kind has its own ambience
// loop and service-action earcon. All new keys are ship-empty import slots:
// put e.g. amb_library.wav or svc_cafe_steam.wav in Sounds to replace the
// generated fallback; with no file the app synthesises a gentle version.
import Foundation

public enum BuildingSounds {
    public static func ambience(_ kind: BuildingKind) -> String {
        switch kind {
        case .house: return "amb_home"
        case .park, .landmark: return "amb_park"
        case .marae: return "amb_marae"
        case .library: return "amb_library"
        case .museum: return "amb_museum"
        case .worship: return "amb_worship"
        case .school, .kindy: return "amb_school"
        case .hall: return "amb_hall"
        case .theatre: return "amb_theatre"
        case .lodging: return "amb_lodging"
        case .sports: return "amb_gym"
        case .health, .doctor: return "amb_clinic"
        case .hospital: return "amb_hospital"
        case .dental: return "amb_dental"
        case .pharmacy: return "amb_pharmacy"
        case .vet, .pet: return "amb_vet"
        case .hair: return "amb_hair_salon"
        case .massage: return "amb_massage"
        case .bank: return "amb_bank"
        case .civic: return "amb_civic"
        case .office: return "amb_office"
        case .cafe: return "amb_cafe"
        case .pub: return "amb_pub"
        case .food, .dairy: return "amb_food_shop"
        case .tech: return "amb_tech_shop"
        case .workshop: return "amb_workshop"
        case .big, .clothes, .books, .shop: return "amb_shop"
        }
    }

    /// The sound of the service itself being used here.
    public static func action(_ kind: BuildingKind) -> String {
        switch kind {
        case .house: return "svc_house_kettle"
        case .park, .landmark: return "svc_park_birds"
        case .marae: return "svc_marae_welcome"
        case .library: return "svc_library_page"
        case .museum: return "svc_museum_guide"
        case .worship: return "svc_worship_bell"
        case .school, .kindy: return "svc_school_bell"
        case .hall: return "svc_hall_chairs"
        case .theatre: return "svc_theatre_curtain"
        case .lodging: return "svc_lodging_key"
        case .sports: return "svc_gym_whistle"
        case .health, .doctor: return "clinic_counter"
        case .hospital: return "svc_hospital_monitor"
        case .dental: return "svc_dental_chair"
        case .pharmacy: return "svc_pharmacy_bottle"
        case .vet, .pet: return "svc_vet_check"
        case .hair: return "svc_hair_scissors"
        case .massage: return "svc_massage_calm"
        case .bank: return "svc_bank_counter"
        case .civic: return "svc_civic_counter"
        case .office: return "svc_office_keyboard"
        case .cafe: return "svc_cafe_steam"
        case .pub: return "svc_pub_glasses"
        case .food, .dairy, .big, .clothes, .books, .shop: return "shop_till"
        case .tech: return "svc_tech_scanner"
        case .workshop: return "svc_workshop_tools"
        }
    }

    public static func done(_ kind: BuildingKind) -> String { "svc_done_\(kind.rawValue)" }

    public static func kind(forService svc: GameService) -> BuildingKind {
        let t = (svc.id + " " + svc.name + " " + svc.place + " " + svc.category).lowercased()
        if t.contains("tai massage") || t.contains("massage") { return .massage }
        if t.contains("chemist") || t.contains("pharmacy") || t.contains("pharmacist") { return .pharmacy }
        if t.contains("noel") || t.contains("one nz") || t.contains("phone repair") || t.contains("tech") { return .tech }
        if t.contains("cafe") || t.contains("café") || t.contains("coffee") { return .cafe }
        if t.contains("clinic_groom") || t.contains("joyomon clinic") { return .health }
        if t.contains("vet") || t.contains("groomer") { return .vet }
        if t.contains("hospital") || t.hasPrefix("hosp_") || t.contains(" hosp_") { return .hospital }
        if t.contains("doctor") || t.contains("locke") || t.hasPrefix("doc_") { return .doctor }
        if t.contains("dental") || t.contains("dentist") { return .dental }
        if t.contains("hair") || t.contains("barber") { return .hair }
        if t.contains("northable") || t.contains("physio") || t.contains("podiatrist") || t.contains("optometrist") { return .health }
        if t.contains("bank") || t.contains("post") { return .bank }
        if t.contains("library") { return .library }
        if t.contains("gym") || t.contains("exercise") || t.contains("pool") { return .sports }
        if t.contains("dairy") || t.contains("delivery") { return .dairy }
        if t.contains("dry clean") || t.contains("laundry") || t.contains("repair") || t.contains("locksmith") || t.contains("shoe") { return .workshop }
        return Buildings.kind(name: svc.place, what: svc.name, intro: svc.category)
    }


    public static func checkIn(_ kind: BuildingKind) -> String { "svc_\(kind.rawValue)_checkin" }
    public static func detail(_ kind: BuildingKind) -> String { "svc_\(kind.rawValue)_detail" }

    /// Real seconds a service occupies. "Realistic" is about one real
    /// second per game minute (a 60-minute massage really takes about a
    /// minute), capped so an overnight stay is a scene, not a sentence.
    /// Charlie can always skip ahead, or choose quick/instant in Settings.
    public static func serviceSeconds(gameMinutes: Int, timing: String) -> Double {
        let m = max(1, gameMinutes)
        switch timing {
        case "instant": return 0
        case "quick": return min(30, max(4, Double(m) / 4.0))
        default: return min(120, max(8, Double(m)))
        }
    }

    public struct ServiceStage: Equatable {
        public let fraction: Double
        public let title: String
        public let narration: String
        public let sound: String
        public let pan: Double
    }

    public struct ServicePlan: Equatable {
        public let seconds: Double
        public let stages: [ServiceStage]
    }

    /// A believable little scene: arrive and check in, settle, the service
    /// itself in two movements, then finishing up. Sounds repeat gently
    /// between stages over the building ambience.
    public static func servicePlan(_ svc: GameService, kind: BuildingKind, timing: String) -> ServicePlan {
        let main = mainStageText(kind)
        let detailText = detailStageText(kind)
        let stages = [
            ServiceStage(fraction: 0.0, title: "Checking in",
                         narration: "You check in at \(svc.place). Staff greet you by name, confirm what you need, and guide you to where you need to be.",
                         sound: checkIn(kind), pan: -0.25),
            ServiceStage(fraction: 0.18, title: "Settling in",
                         narration: settleText(kind),
                         sound: detail(kind), pan: 0.25),
            ServiceStage(fraction: 0.42, title: "Under way",
                         narration: main,
                         sound: action(kind), pan: 0),
            ServiceStage(fraction: 0.68, title: "Halfway and more",
                         narration: detailText,
                         sound: detail(kind), pan: -0.2),
            ServiceStage(fraction: 0.88, title: "Finishing up",
                         narration: "Nearly done. The last touches are finished, everything is explained aloud, and you are guided back towards the counter.",
                         sound: action(kind), pan: 0.2),
        ]
        return ServicePlan(seconds: serviceSeconds(gameMinutes: svc.minutes, timing: timing), stages: stages)
    }

    static func settleText(_ kind: BuildingKind) -> String {
        switch kind {
        case .massage: return "You settle onto the warm table. Quiet music, a blanket tucked around you, and the therapist checks the pressure you like."
        case .hair: return "You settle into the chair, cape fastened, while the stylist talks through exactly what you would like."
        case .dental: return "You settle into the dental chair. It tips gently back, and the dentist explains each step before it happens."
        case .cafe, .pub, .food, .dairy: return "You are shown to a seat, the menu and specials are read aloud, and your order goes in."
        case .sports: return "You change, warm up gently, and the instructor describes the session and checks how your body feels today."
        case .theatre: return "An usher guides you to your seat. The audience settles, programmes rustle, and the house lights dip."
        case .lodging: return "Reception shows you the room by touch: bed, bathroom, kettle, phone, and how everything works."
        case .park, .landmark: return "You find a good spot, settle in, and let the place sounds wash over you."
        case .house: return "You are welcomed in, shown where to sit, and the kettle goes on."
        case .doctor, .hospital, .health: return "You are called through, shown where to sit, and given time to say what you need in your own words."
        default: return "You settle in while staff get everything ready and explain what will happen."
        }
    }

    static func mainStageText(_ kind: BuildingKind) -> String {
        switch kind {
        case .massage: return "Warm hands work slowly over tired muscles. The room is quiet apart from soft music and unhurried breathing."
        case .hair: return "Water, shampoo, careful snipping, then the dryer. The stylist keeps up a friendly chat and describes the shape as it comes together."
        case .dental: return "The chair hums, instruments are explained before they are used, and the work proceeds in short, careful bursts with rests."
        case .pharmacy: return "Bottles rattle softly, labels print, and the pharmacist checks each medicine with you, one by one."
        case .doctor, .health: return "Questions, listening, checking, and plain-words explanations. Nothing is rushed, and you are asked what matters most to you."
        case .hospital: return "Monitors beep softly, trolleys roll past, and staff explain each test and result as it comes."
        case .vet, .pet: return "A gentle examination, treats for bravery, collar tags jingling, and every finding talked through."
        case .cafe: return "The espresso machine steams and hisses, cups clink, and your order arrives hot at the table."
        case .pub: return "Glasses clink, the kitchen calls orders, and conversation hums around your table."
        case .sports: return "Music, movement, counted repetitions, and an instructor describing every step and checking your form."
        case .library: return "Pages turn, keyboards tap, and the librarian helps you find exactly the right listening."
        case .museum: return "Room by room, exhibit by exhibit, with tactile pieces to explore and stories behind every label."
        case .theatre: return "The curtain rises. Audio description paints the scene while the audience laughs, gasps and applauds around you."
        case .school, .kindy: return "Bells, footsteps, young voices, and staff who make sure you know where everything is."
        case .worship: return "Singing, a talk, and quiet reflection, with attendants checking you have everything you need."
        case .marae: return "Welcome, stories, and kai shared, with hosts guiding and describing throughout."
        case .bank, .civic, .office: return "Keyboard taps, a printer hums, forms are read aloud, and each step is checked back with you."
        case .tech: return "Scanners beep, keyboards tap, and the technician talks you through every setting they change."
        case .workshop: return "Tools clink, a drill whirs in bursts, and the repair is explained part by part."
        case .lodging: return "A hot shower, a comfortable bed, and the quiet sounds of the building settling for the night."
        case .park, .landmark: return "Birdsong, leaves, distant voices, and fresh air. Time moves at exactly the right speed out here."
        case .house: return "The kettle sings, cups are poured, and conversation flows easily around the table."
        case .hall: return "Chairs scrape, people greet each other, and the group gets under way."
        case .big, .clothes, .books, .shop, .food, .dairy: return "Aisles, shelves, labels read aloud, and a basket slowly filling with exactly what you came for."
        }
    }

    static func detailStageText(_ kind: BuildingKind) -> String {
        switch kind {
        case .massage: return "Deeper work on the tight spots now. Knots you did not know you had begin to let go."
        case .hair: return "Final shaping, a check of the back with your own hand, and a last brush-through."
        case .dental: return "A rinse, a bite check, and the dentist describes exactly what was done and what to watch for."
        case .pharmacy: return "Dosage times are talked through slowly, with a tactile marker on the bag so you can tell it apart at home."
        case .doctor, .health, .hospital: return "The plan is agreed together: what happens next, who to ring, and a summary in your chosen format."
        case .cafe, .pub, .food, .dairy: return "You take your time over the last of it. Nobody hurries you, and staff check whether you need anything else."
        case .sports: return "A cool-down stretch, water, and that good tired feeling spreading through your muscles."
        case .library, .museum, .theatre: return "The best part, saved for near the end. You make a mental note to tell someone about this."
        case .lodging: return "Morning sounds: a shower, breakfast smells, and reception checking how you slept."
        case .bank, .civic, .office, .tech, .workshop: return "Receipts, reference numbers and next steps are read aloud and sent in your chosen format."
        default: return "The unhurried middle of it, where you can simply enjoy being looked after."
        }
    }

    public static var catalogueRows: [SoundRow] {
        var seen = Set<String>()
        var rows: [SoundRow] = []
        func add(_ key: String, _ desc: String, _ loops: Bool) {
            guard seen.insert(key).inserted else { return }
            rows.append(SoundRow(key: key, desc: desc, loops: loops, ext: "wav"))
        }
        for kind in BuildingKind.allCasesForSounds {
            add(ambience(kind), "Background inside a \(kind.rawValue) building. Generated unless you supply \(ambience(kind)).wav", true)
            add(action(kind), "Using the service in a \(kind.rawValue) building. Generated unless you supply \(action(kind)).wav", false)
            add(done(kind), "Finished using the service in a \(kind.rawValue) building. Generated unless you supply \(done(kind)).wav", false)
            add(checkIn(kind), "Checking in for a service in a \(kind.rawValue) building. Generated unless you supply \(checkIn(kind)).wav", false)
            add(detail(kind), "The detailed middle of a service in a \(kind.rawValue) building. Generated unless you supply \(detail(kind)).wav", false)
        }
        add("svc_booking_chime", "Booking an appointment. Generated unless you supply svc_booking_chime.wav", false)
        add("svc_booking_cancel", "Cancelling an appointment. Generated unless you supply svc_booking_cancel.wav", false)
        return rows
    }
}

extension BuildingKind {
    public static var allCasesForSounds: [BuildingKind] {
        [.house, .park, .marae, .library, .museum, .worship, .school, .kindy, .hall, .theatre,
         .lodging, .sports, .health, .doctor, .hospital, .dental, .pharmacy, .vet, .hair, .massage,
         .bank, .civic, .office, .cafe, .pub, .food, .dairy, .big, .clothes, .books, .tech, .pet,
         .workshop, .shop, .landmark]
    }
}
