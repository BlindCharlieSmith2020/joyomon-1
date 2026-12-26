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
        case .library:
            middles = [("Being welcomed", "The librarian greets you and orients you: desk, shelves, seats, toilets, exit."),
                       ("Shelves by touch", "You trail the shelves, spines and braille labels under your fingertips."),
                       ("Choosing a book", "Titles and blurbs are read aloud until one grabs you properly."),
                       ("Issuing at desk", "Your card is scanned and each item beeps as it is issued."),
                       ("Due dates read aloud", "Due dates are read aloud and emailed, large print if you want it."),
                       ("Bagging books", "Books and audiobooks are bagged in the order you will unpack them."),
                       ("Wrapping up", "The librarian checks you have everything and points you to the door."),
                       ("Leaving", "Automatic doors sigh open and street sounds return.")]
        case .museum:
            middles = [("Being welcomed", "A host welcomes you and describes the galleries, seats and toilets."),
                       ("Tactile exhibit", "Your hands explore a tactile exhibit while its story is told."),
                       ("Audio guide", "The audio guide describes each room, object by object, at your pace."),
                       ("Host story", "The host tells the story behind the label, the human part history books skip."),
                       ("Hands on history", "Replica tools and materials pass through your hands, weight and texture first."),
                       ("Quiet gallery", "A quiet gallery moment: floorboards, distant voices, time to take it in."),
                       ("Wrapping up", "The host sums up the highlights and answers your questions."),
                       ("Leaving", "You are guided back through the foyer to the door.")]
        case .theatre:
            middles = [("Being welcomed", "An usher greets you, checks your ticket and offers an arm."),
                       ("Seat found by touch", "Seat backs guide your hand down the row to your cushion."),
                       ("Audio description headset", "The headset is fitted and tested, description voice clear in one ear."),
                       ("Lights down", "House lights dip, audience hushes, and the curtain rises."),
                       ("First act", "Voices, music and described action build the story around you."),
                       ("Interval", "Interval chatter, a stretch, a drink, toilets pointed out clearly."),
                       ("Second act", "The story tightens, audience gasping and laughing as one body."),
                       ("Applause", "Applause crashes around you and the cast takes their bows, described aloud."),
                       ("Leaving", "The usher guides you out past the foyer crowd to the door.")]
        case .school, .kindy:
            middles = [("Office sign-in", "You sign in at the office and are given a visitor badge by touch."),
                       ("Classroom sounds", "Young voices, chairs, pencils and a teacher calling the roll."),
                       ("Teacher greeting", "The kaiako greets you and introduces the class by name."),
                       ("Playground", "Playground noise: balls, skipping ropes, shrieks of delight."),
                       ("Hall echo", "The hall echoes with footsteps, a piano, and stacked chairs."),
                       ("Questions answered", "Your questions are answered plainly, forms read aloud if needed."),
                       ("Wrapping up", "Thanks and goodbyes at the office, badge handed back."),
                       ("Leaving", "You are guided to the gate, bell ringing behind you.")]
        case .worship, .marae, .hall:
            middles = [("Being welcomed", "You are welcomed at the door, oriented, and offered an arm to your seat."),
                       ("Finding your place", "Chair backs guide your hand, cushion found, cane tucked within reach."),
                       ("Singing", "Voices rise around you and your own joins the middle of the sound."),
                       ("Prayer", "Heads bow, breathing softens, and quiet holds the room kindly."),
                       ("Talk and listening", "The talk is delivered clearly, scriptures or stories read aloud."),
                       ("Comments from the floor", "Voices answer from across the room, each thanked warmly."),
                       ("Tea and conversation", "Kettle, cups, biscuits and unhurried conversation after."),
                       ("Leaving", "Goodbyes at the door and a guided walk back to the gate.")]
        case .park, .landmark:
            middles = [("Path under cane", "Your cane reads the path: gravel, grass edge, roots and smooth concrete."),
                       ("Bench rest", "You find a bench, sit, and let birdsong and leaves do the talking."),
                       ("Birdsong", "Tūī, bellbird and sparrows layer their calls over distant traffic."),
                       ("Toilet block", "The accessible toilet block is pointed out; urinating there takes three minutes at most."),
                       ("Picnic table", "A picnic table, kai unpacked by touch, ducks supervising hopefully."),
                       ("Fresh air stretch", "You stand, stretch, and breathe in grass, trees and open sky."),
                       ("Wrapping up", "Rubbish bagged, belongings checked by hand, path found again."),
                       ("Leaving", "Gate, footpath, street sounds: back to town refreshed.")]
        case .house:
            middles = [("Doorstep greeting", "The door opens, a warm greeting, and you are guided over the step."),
                       ("Hallway guided", "Hallway, lounge, kitchen and toilet are pointed out as you walk."),
                       ("Kettle on", "The kettle fills, clicks on, and begins its rising song."),
                       ("Cuppa and biscuits", "Tea poured, biscuits described, cup placed where your hand expects it."),
                       ("Stories", "Stories about the street, the family and the neighbourhood flow easily."),
                       ("Toilet shown", "You are shown the toilet and basin, grab rail and lock explained."),
                       ("Wrapping up", "Cups cleared, thanks given, coats and cane gathered."),
                       ("Leaving", "Goodbyes at the door and a guided walk to the footpath.")]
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
        case .bank, .civic, .office:
            middles = [("At the counter", "You reach the counter, give your name, and settle your bag by your leg."),
                       ("Identity checked", "Your identity is checked and the account or record is found."),
                       ("Forms read aloud", "Every form is read aloud before anything is signed."),
                       ("Numbers explained", "Balances, fees and dates are explained slowly, twice if you ask."),
                       ("Signature guided", "Your hand is guided to the signature line, or the raised dot on the keypad."),
                       ("Receipt printed", "The receipt prints and is read back to you in full."),
                       ("Questions", "Your questions are answered plainly, with a reference number to take away."),
                       ("Standing up", "You stand, gather your things, and are guided back to the door.")]
        case .tech, .workshop:
            middles = [("Device handed over", "You hand over the device and describe the fault in your own words."),
                       ("Fault described", "The technician repeats the fault back and asks what changed."),
                       ("Diagnosis", "Tests run, beeps and clicks, and the cause is found and explained."),
                       ("Tools and parts", "Tools and replacement parts are laid out and named as they are picked up."),
                       ("Repair under way", "Screws, clips and connectors come apart and go back together in order."),
                       ("Testing together", "You test it together, button by button, until it behaves."),
                       ("Advice", "Care advice and warranty details are talked through plainly."),
                       ("Standing up", "Device back in your hands, receipt read aloud, guided to the door.")]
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
        // Concrete, action-specific detail (UltraNarration): what the
        // hands, water, tools, food and room are actually doing in
        // this stage. No generic sensory tails, no intensity label —
        // Charlie: "no real descriptions, just repetitives".
        let sounds = [checkIn(kind), detail(kind), action(kind)]
        var titleCount: [String: Int] = [:]
        return actions.enumerated().map { i, action in
            let occ = titleCount[action.0, default: 0]
            titleCount[action.0] = occ + 1
            return ServiceStage(fraction: actions.count <= 1 ? 0 : Double(i) / Double(actions.count),
                         title: action.0,
                         narration: UltraNarration.decorate(
                            action.1,
                            detail: UltraNarration.serviceDetail(kind: kind, title: action.0, occurrence: occ),
                            intensity: intensity, index: i,
                            extremeDetail: ExtremeNarration.serviceDetail(kind: kind, title: action.0, occurrence: occ)),
                         sound: sounds[i % sounds.count],
                         pan: [-0.25, 0.0, 0.25, 0.0][i % 4])
        }
    }

    public static func servicePlan(_ svc: GameService, kind: BuildingKind, timing: String, intensity: String = "graphic", verbosity: String = "every_action") -> ServicePlan {
        let seconds = serviceSeconds(gameMinutes: svc.minutes, timing: timing)
        if verbosity == "every_action" {
            return ServicePlan(seconds: seconds, stages: actionSequence(svc, kind: kind, intensity: intensity))
        }
        // Stage summaries: a spread of the real actions, with the
        // same concrete detail, rather than alternating two generic
        // main/detail lines for the whole service. Long full-real-time
        // services get more landmarks; short ones get five.
        let all = actionSequence(svc, kind: kind, intensity: intensity)
        let wanted = seconds >= 900 ? 10 : 5
        guard all.count > wanted else { return ServicePlan(seconds: seconds, stages: all) }
        var picked: [ServiceStage] = []
        for i in 0..<wanted {
            let idx = i * (all.count - 1) / (wanted - 1)
            let stage = all[idx]
            if picked.last?.title != stage.title { picked.append(stage) }
        }
        return ServicePlan(seconds: seconds, stages: picked)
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
