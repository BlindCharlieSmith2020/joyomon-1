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

    /// Real seconds a staged scene occupies: the one shared scale for
    /// services, showering, Joyomon care, personal care, eating,
    /// drinking, travel and sleep. Charlie chose full real time:
    /// realistic is 1 real minute per game minute (60 real seconds per
    /// game minute), with no cap, so a 15-minute haircut or shower takes
    /// 15 real minutes, bathing a Joyomon 20, a 60-minute massage or nap
    /// 1 real hour, and a long journey or night's sleep its true span.
    /// Shorter (1 real second per game minute), Quick and Instant remain
    /// escape hatches, and Enter always skips ahead. Walking pace is
    /// separate and never takes hours.
    public static func serviceSeconds(gameMinutes: Int, timing: String) -> Double {
        let m = max(1, gameMinutes)
        switch timing {
        case "instant": return 0
        case "quick": return min(30, max(4, Double(m) / 4.0))
        case "shorter": return Double(m) // old pace: 1 real second per game minute
        default: return Double(m) * 60.0
        }
    }

    /// Spoken real duration: "45 real seconds", "15 real minutes",
    /// "1 real hour", "1 real hour 50 real minutes".
    public static func realDurationText(seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        if total < 90 { return "\(total) real second\(total == 1 ? "" : "s")" }
        let minutes = Int((Double(total) / 60.0).rounded())
        if minutes < 60 { return "\(minutes) real minute\(minutes == 1 ? "" : "s")" }
        let hours = minutes / 60, rest = minutes % 60
        if rest == 0 { return "\(hours) real hour\(hours == 1 ? "" : "s")" }
        return "\(hours) real hour\(hours == 1 ? "" : "s") \(rest) real minute\(rest == 1 ? "" : "s")"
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
        /// Gentle gap between repeat sounds/haptics, scaled to the scene:
        /// a two-hour service must not loop every five seconds.
        public var repeatInterval: Double {
            if seconds >= 3600 { return 60 }
            if seconds >= 900 { return 30 }
            if seconds >= 300 { return 15 }
            return 5
        }
    }

    /// A believable little scene: arrive and check in, settle, the service
    /// itself in two movements, then finishing up. Sounds repeat gently
    /// between stages over the building ambience.
    /// Every distinct action in a service, in order, for every-action
    /// narration. Detail level follows description intensity.
    public static func actionSequence(_ svc: GameService, kind: BuildingKind, intensity: String = "graphic") -> [ServiceStage] {
        let middles: [(String, String)]
        switch kind {
        case .massage:
            middles = [("Warm oil", "Warm oil is poured and rubbed between hands."),
                       ("Shoulders", "Hands work slowly over your shoulders, finding the tight knots."),
                       ("Neck", "Your neck is eased gently, head supported and turned with care."),
                       ("Upper back", "Long strokes travel down your upper back, pressure checked aloud."),
                       ("Lower back", "Your lower back gets slow, deep work; you breathe out and melt."),
                       ("Arms", "Each arm is massaged from shoulder to fingertips."),
                       ("Hands", "Your hands are opened, pressed and stretched finger by finger."),
                       ("Legs", "Your legs are worked from calf to thigh, one side then the other."),
                       ("Feet", "Your feet are pressed and circled, toes gently stretched."),
                       ("Scalp", "Fingertips circle your scalp; your whole head tingles."),
                       ("Resting", "You rest under the blanket while the room stays quiet around you.")]
        case .hair:
            middles = [("Cape on", "The cape is fastened snugly around your neck."),
                       ("Hair washed", "Warm water runs over your hair; shampoo is massaged into your scalp."),
                       ("Rinsing", "The shampoo is rinsed away in a warm waterfall."),
                       ("Combing", "Your hair is combed through, section by section."),
                       ("First snips", "Scissors snip carefully at the back, shaping the outline."),
                       ("Sides", "The sides are trimmed and checked by touch and mirror."),
                       ("Top", "The top is cut and textured, little snips all over."),
                       ("Fringe and edges", "Edges are tidied around your ears and neckline."),
                       ("Drying", "The dryer blows warm while a brush lifts and shapes your hair."),
                       ("Final check", "You feel the shape with your own hand while the stylist describes it."),
                       ("Brushing off", "Loose hairs are brushed from your neck and shoulders.")]
        case .dental:
            middles = [("Chair reclines", "The dental chair tips gently back and the light swings over you."),
                       ("Bib on", "A bib is clipped on and protective glasses settled."),
                       ("First look", "The dentist looks tooth by tooth, calling out what they see."),
                       ("Mirror check", "A small mirror taps gently around your back teeth."),
                       ("Cleaning", "Cleaning instruments scrape and polish in short careful bursts."),
                       ("Rinse", "You rinse and spit into the little swirling bowl."),
                       ("Suction", "The suction tube whooshes away water and bubbles."),
                       ("Polishing", "Polish is spun over each tooth, gritty then smooth."),
                       ("Bite check", "You bite down on coloured paper to check the contact points."),
                       ("Advice", "The dentist explains what was done and what to watch for."),
                       ("Chair rises", "The chair rises and you sit up slowly, mouth tingling clean.")]
        case .doctor, .health, .hospital:
            middles = [("Sitting down", "You sit and settle, bag and cane placed where you can reach them."),
                       ("Talking it through", "You describe what is wrong in your own words; notes are typed."),
                       ("Blood pressure", "A cuff wraps your arm, squeezes, then slowly releases."),
                       ("Listening", "A stethoscope, cold at first, listens to your chest and back."),
                       ("Checking", "Temperature, pulse and oxygen are checked one by one."),
                       ("Examination", "The sore or worrying part is examined gently and explained."),
                       ("Results", "Results are read aloud in plain words, with time for questions."),
                       ("Plan agreed", "You agree the plan together: what happens next and who to ring."),
                       ("Summary", "A summary is prepared in your chosen format."),
                       ("Standing up", "You stand slowly, gather your things, and are guided out.")]
        case .pharmacy:
            middles = [("At the counter", "You reach the counter and give your name."),
                       ("Checking the script", "The pharmacist checks each item on the list with you."),
                       ("Counting", "Tablets are counted on a tray, clicking softly."),
                       ("Labelling", "Labels print and are read aloud, dosage by dosage."),
                       ("Tactile marker", "A tactile marker is added so you can tell the bag apart at home."),
                       ("Questions", "You ask your questions; answers come slowly and clearly."),
                       ("Bagging up", "Everything is bagged with the receipt on top.")]
        case .cafe, .pub, .food, .dairy, .big, .clothes, .books, .shop:
            middles = [("Menu read aloud", "The menu and specials are read aloud, with prices."),
                       ("Ordering", "You order; the order is repeated back to check it."),
                       ("Preparing", "Machines hiss, cups clink, and your order is made."),
                       ("Arriving", "Your order arrives at the table, placed where your hand expects it."),
                       ("First taste", "The first taste: temperature, flavour and texture all land."),
                       ("Eating and drinking", "You take your time, bite by bite and sip by sip."),
                       ("Checking in", "Staff check whether you need anything else."),
                       ("Last of it", "You finish the last of it, unhurried."),
                       ("Paying", "You pay at the counter; the till chimes and change is counted aloud.")]
        case .sports:
            middles = [("Changing", "You change and stow your things in a locker you can find again."),
                       ("Warm-up", "A gentle warm-up: marching, circling arms, loosening joints."),
                       ("First exercise", "The first exercise is described, counted, and checked."),
                       ("Second exercise", "The second exercise works a different muscle group."),
                       ("Water break", "Water, breathing, and a check on how your body feels."),
                       ("Main set", "The main set: repetitions counted aloud, form corrected kindly."),
                       ("Cool-down", "A cool-down stretch, slow and thorough."),
                       ("Shower and change", "You shower, change, and feel that good tired glow.")]
        case .library, .museum, .theatre, .school, .kindy, .worship, .marae, .hall, .park, .landmark, .house:
            middles = [("Being welcomed", "You are welcomed and oriented: doors, seats, toilets, exits."),
                       ("Finding your place", "You are guided to your place and settle in."),
                       ("Beginning", "It begins: voices, sounds and the shape of the room around you."),
                       ("The main part", "The main part unfolds, described and shared as it happens."),
                       ("A quiet moment", "A quiet moment to simply listen and be there."),
                       ("The best part", "The best part, saved for near the end."),
                       ("Wrapping up", "It wraps up with thanks, chat, and people saying goodbye."),
                       ("Leaving", "You are guided back to the door, everything accounted for.")]
        case .lodging:
            middles = [("Room tour by touch", "The room is shown by touch: bed, bathroom, kettle, phone."),
                       ("Unpacking", "You unpack and arrange everything where your hands expect it."),
                       ("Shower", "A hot shower washes the travel away."),
                       ("Resting", "You rest on the bed, listening to the building settle."),
                       ("Sleeping", "You sleep, waking now and then to unfamiliar kind sounds."),
                       ("Morning shower", "A morning shower, hot and waking."),
                       ("Breakfast", "Breakfast smells and tastes; staff describe the options."),
                       ("Checking out", "You check out, pay, and are guided to your transport.")]
        case .vet, .pet:
            middles = [("On the table", "Your Joyomon is settled on the table with a treat for bravery."),
                       ("Listening", "The vet listens to heart and lungs, narrating each finding."),
                       ("Checking teeth", "Teeth and mouth are checked gently."),
                       ("Feeling joints", "Legs and joints are felt and flexed one by one."),
                       ("Weighing", "Your Joyomon is weighed; the number is read aloud."),
                       ("Advice", "Care advice is talked through in plain words."),
                       ("Treat and goodbye", "A final treat, collar tags jingling, and goodbye.")]
        default:
            middles = [("Sitting down", "You sit and settle while staff get everything ready."),
                       ("Explaining", "What will happen is explained step by step."),
                       ("Tools ready", "Tools and materials are laid out, each named as it is picked up."),
                       ("The work begins", "The work begins, sounds and textures changing as it goes."),
                       ("Halfway check", "A halfway check: how it is going, what remains."),
                       ("The detailed part", "The detailed part, done slowly and carefully."),
                       ("Final touches", "Final touches are finished and checked."),
                       ("Standing up", "You stand, gather your things, and are guided back.")]
        }
        var actions: [(String, String)] = [
            ("Arriving", "You arrive at \(svc.place); the door opens and the sounds of the place wash over you."),
            ("Checking in", "You check in. Staff greet you by name, confirm \(svc.name), and guide you to where you need to be."),
            ("Settling in", settleText(kind)),
        ]
        actions += middles
        actions += [
            ("Finishing up", "Nearly done. The last touches are finished and everything is explained aloud."),
            ("Payment", svc.cents == 0 ? "No payment today; this one is free." : "You pay \(svc.priceText); the till chimes and your balance is read aloud."),
            ("Thanking and leaving", "You thank everyone, gather your things, and head for the door, guided as far as you want."),
        ]
        let suffixes: [String]
        switch intensity {
        case "gentle": suffixes = [""]
        case "vivid": suffixes = [" Sounds, smells and textures are clear around you.",
                                  " You can hear and feel each small part of it."]
        case "ultra": suffixes = [" Ultra graphic, real life: skin, breath, heartbeat, stomach sounds, smells, temperatures and every ache or pleasure land in full.",
                                  " Ultra graphic: every texture, temperature, gurgle, shiver and sweat bead reports in honestly.",
                                  " Ultra graphic, as real life: your whole body is listening, feeling and responding."]
        default: suffixes = [" Rich sensory detail: sounds, smells, textures and temperatures all around you.",
                             " Your body notices everything: warmth, pressure, breath and heartbeat.",
                             " Funny, honest body detail in every small movement."]
        }
        let sounds = [checkIn(kind), detail(kind), action(kind)]
        return actions.enumerated().map { i, action in
            ServiceStage(fraction: actions.count <= 1 ? 0 : Double(i) / Double(actions.count),
                         title: action.0,
                         narration: action.1 + suffixes[i % suffixes.count],
                         sound: sounds[i % sounds.count],
                         pan: [-0.25, 0.0, 0.25, 0.0][i % 4])
        }
    }

    public static func servicePlan(_ svc: GameService, kind: BuildingKind, timing: String, intensity: String = "graphic", verbosity: String = "every_action") -> ServicePlan {
        let mainBase = mainStageText(kind)
        let detailBase = detailStageText(kind)
        let seconds = serviceSeconds(gameMinutes: svc.minutes, timing: timing)
        if verbosity == "every_action" {
            return ServicePlan(seconds: seconds, stages: actionSequence(svc, kind: kind, intensity: intensity))
        }
        let ultra = intensity == "ultra"
            ? " Ultra graphic, real life: smells, textures, temperatures, chair creaks, skin, breath, stomach sounds and every small ache or pleasure land in full."
            : ""
        let main = mainBase + ultra
        let detailText = detailBase + ultra
        if seconds >= 900 {
            // Long full-real-time service: narration spread every tenth of
            // the span, alternating the main and detail textures, so a
            // 15-minute haircut, an hour's massage or a 4-hour service
            // stays alive and kind the whole way through.
            let middles = [
                ("Settling in", settleText(kind), detail(kind)),
                ("Under way", main, action(kind)),
                ("The unhurried middle", detailText, detail(kind)),
                ("Still being looked after", main, action(kind)),
                ("Halfway", detailText, detail(kind)),
                ("Deep into it now", main, action(kind)),
                ("No rush at all", detailText, detail(kind)),
                ("The home stretch begins", main, action(kind)),
            ]
            var longStages = [ServiceStage(fraction: 0.0, title: "Checking in",
                narration: "You check in at \(svc.place). Staff greet you by name, confirm what you need, and guide you to where you need to be. This one runs in full real time; Enter skips ahead whenever you like.",
                sound: checkIn(kind), pan: -0.25)]
            for (i, middle) in middles.enumerated() {
                longStages.append(ServiceStage(fraction: Double(i + 1) / 10.0, title: middle.0,
                    narration: middle.1, sound: middle.2, pan: [-0.2, 0.2, 0.0, -0.15, 0.15][i % 5]))
            }
            longStages.append(ServiceStage(fraction: 0.9, title: "Finishing up",
                narration: "Nearly done. The last touches are finished, everything is explained aloud, and you are guided back towards the counter.",
                sound: action(kind), pan: 0.2))
            return ServicePlan(seconds: seconds, stages: longStages)
        }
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
        return ServicePlan(seconds: seconds, stages: stages)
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
