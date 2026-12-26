// SPDX-License-Identifier: GPL-2.0-or-later
// Looking after yourself and your Joyomon: needs that change as you play, gentle reminders, and the step-by-step
// activities (shower, toilet, basin, wardrobe, kitchen, bed, eating and drinking). Nothing here ever punishes you;
// low needs only slow your walking a little and change what people say.
import Foundation

public struct Needs: Codable, Equatable {
    public var hunger: Double = 75
    public var thirst: Double = 75
    public var energy: Double = 90
    public var hygiene: Double = 60
    public var bladder: Double = 70
    public var mood: Double = 75
    public var outfit: String = "pyjamas"
    public init() {}

    public static let names = ["hunger", "thirst", "energy", "hygiene", "bladder", "mood"]

    public func value(_ n: String) -> Double {
        switch n { case "hunger": return hunger; case "thirst": return thirst; case "energy": return energy; case "hygiene": return hygiene; case "bladder": return bladder; default: return mood }
    }
    public mutating func set(_ n: String, _ v: Double) {
        let c = clampD(v)
        switch n { case "hunger": hunger = c; case "thirst": thirst = c; case "energy": energy = c; case "hygiene": hygiene = c; case "bladder": bladder = c; default: mood = c }
    }
    public mutating func add(_ n: String, _ v: Double) { set(n, value(n) + v) }

    public static func word(_ n: String, _ v: Double) -> String {
        let band = v >= 75 ? 0 : v >= 50 ? 1 : v >= 25 ? 2 : v >= 10 ? 3 : 4
        let words: [String: [String]] = [
            "hunger": ["full", "fine", "a bit peckish", "hungry", "very hungry"],
            "thirst": ["well watered", "fine", "a bit thirsty", "thirsty", "very thirsty"],
            "energy": ["full of beans", "fine", "a bit tired", "tired", "exhausted"],
            "hygiene": ["squeaky clean", "clean enough", "a bit grubby", "grubby", "in need of a good wash"],
            "bladder": ["comfortable", "fine", "could use the toilet soon", "need the toilet", "really need the toilet"],
            "mood": ["happy", "content", "a bit flat", "down", "pretty low"],
        ]
        return words[n]![band]
    }

    public var lowest: (String, Double) { Needs.names.filter { $0 != "mood" }.map { ($0, value($0)) }.min { $0.1 < $1.1 }! }
    /// Walking is a little slower when you really need something.
    public var slow: Bool { lowest.1 < 20 }

    public func statusText() -> String {
        let order = Needs.names.sorted { value($0) < value($1) }
        let parts = order.map { "\(label($0)): \(Needs.word($0, value($0)))" }
        var s = "How you're feeling. " + parts.joined(separator: ". ") + "."
        s += " Wearing \(outfit)."
        let (n, v) = lowest
        if v < 30 { s += " " + Needs.tip(n) }
        return s
    }
    func label(_ n: String) -> String {
        ["hunger": "Food", "thirst": "Drink", "energy": "Energy", "hygiene": "Hygiene", "bladder": "Bathroom", "mood": "Mood"][n]!
    }
    public static func tip(_ n: String) -> String {
        switch n {
        case "hunger": return "Some kai would help. Dairies and cafés sell food, or eat something from your bag."
        case "thirst": return "A drink would help. Try water or L and P from the dairy."
        case "energy": return "A rest would help. Beds are at home and in every Joyomon Clinic."
        case "hygiene": return "A shower would freshen you up. Clinics and your home have bathrooms."
        case "bladder": return "Time to find a toilet. Every clinic, café and your home has one."
        default: return "Doing something nice for yourself or your Joyomon will lift your mood."
        }
    }

    public static let warmOutfits: Set<String> = ["a warm jumper and beanie", "a raincoat and gumboots"]

    /// One step of walking. rate: 1 normal, 0.5 slow, 0 off. cold: the area is cold.
    public mutating func step(rate: Double, cold: Bool) {
        guard rate > 0 else { return }
        let coldF = cold && !Needs.warmOutfits.contains(outfit) ? 1.6 : 1
        hunger = clampD(hunger - 0.07 * rate)
        thirst = clampD(thirst - 0.10 * rate)
        energy = clampD(energy - 0.05 * rate * coldF)
        hygiene = clampD(hygiene - 0.04 * rate)
        bladder = clampD(bladder - 0.09 * rate)
        let target = (hunger + thirst + energy + hygiene + bladder) / 5
        mood = clampD(mood + (target - mood) * 0.004 * rate)
    }
}

public struct ActivityStep {
    public let id: String
    public let label: String
    public let text: String
    public let sound: String?
    public let haptic: String?
    public let after: String?            // step that should be done first
    public let hint: String
    public init(_ id: String, _ label: String, _ text: String, _ sound: String?, _ haptic: String? = nil, after: String? = nil, hint: String = "") {
        self.id = id; self.label = label; self.text = text; self.sound = sound; self.haptic = haptic; self.after = after; self.hint = hint
    }
}

public struct Activity {
    public let id: String
    public let title: String
    public let intro: String
    public let steps: [ActivityStep]
    public let finishLabel: String
    public let required: [String]
}

public enum Activities {
    public static let temps = ["cold", "cool", "warm", "hot"]

    public static let shower = Activity(id: "shower", title: "Shower", intro: "You step into the shower and pull the curtain across.", steps: [
        ActivityStep("on", "Turn on the water", "You turn the tap. Water rushes out, cold at first!", "shower_on", "water"),
        ActivityStep("temp", "Adjust the temperature", "", "water_temp", after: "on", hint: "Turn the water on first."),
        ActivityStep("hair", "Wash your hair", "You massage shampoo into your hair. It smells of mānuka and lemon.", "shampoo", "scrub", after: "on", hint: "The water isn't on yet."),
        ActivityStep("body", "Wash your body", "You lather up the soap and scrub everywhere, even behind your ears.", "scrub", "scrub", after: "on", hint: "The water isn't on yet."),
        ActivityStep("rinse", "Rinse off", "You turn under the water and rinse away every bubble.", "rinse", "water", after: "body", hint: "Wash first, then rinse."),
        ActivityStep("off", "Turn off the water", "You turn the tap off. Drip, drip.", "shower_off", nil, after: "on", hint: "It's already off."),
        ActivityStep("towel", "Dry off with a towel", "You wrap up in a big fluffy towel and rub yourself dry.", "towel", "towel", after: "off", hint: "Turn off the water before you dry off."),
    ], finishLabel: "Step out of the shower", required: ["body", "rinse", "off"])

    public static let toilet = Activity(id: "toilet", title: "Toilet", intro: "You close and lock the door for some privacy. Choose what your body needs: urinating takes three minutes at most, defecating takes ten to fifteen minutes depending on how your body behaves.", steps: [
        ActivityStep("sit", "Lift the lid, lower clothing and sit down", "You lift the lid, lower your clothing and sit. The seat is cool, feet flat, no rushing your body.", "toilet_seat", nil),
        ActivityStep("urinate", "Urinate, about 2 to 3 minutes", "You relax and let your bladder empty in a strong stream, then a trickle, then last drops. Relief spreads through your belly.", "tap_short", "water", after: "sit", hint: "Sit down first."),
        ActivityStep("defecate", "Defecate, about 10 to 15 minutes", "Bowel waves build, wind escapes, you bear down gently and the stool passes in pieces with soft plops and an earthy smell. Then wiping until the paper comes away clean.", "flush", "flush", after: "sit", hint: "Sit down first."),
        ActivityStep("flush", "Flush", "You press the button. The bowl whooshes empty, then refills with clean water.", "flush", "flush", after: "sit", hint: "Use the toilet first."),
        ActivityStep("wash", "Wash your hands", "You run the tap and wash your hands with soap, counting to twenty, between every finger.", "hand_wash", "water"),
        ActivityStep("dry", "Dry your hands", "You dry your hands on the towel, front, back and between the fingers.", "towel", nil, after: "wash", hint: "Wash your hands first."),
    ], finishLabel: "Unlock the door and leave", required: ["sit"])

    public static let teeth = Activity(id: "teeth", title: "Brush your teeth", intro: "You pick up your toothbrush.", steps: [
        ActivityStep("paste", "Squeeze on some toothpaste", "A pea-sized blob of minty toothpaste.", "paste", nil),
        ActivityStep("top", "Brush your top teeth", "Gentle little circles, front and back.", "brush_teeth", "brush", after: "paste", hint: "Toothpaste first!"),
        ActivityStep("bottom", "Brush your bottom teeth", "Round and round, don't forget the back ones.", "brush_teeth", "brush", after: "paste", hint: "Toothpaste first!"),
        ActivityStep("rinse", "Rinse your mouth and the brush", "You rinse with cold water. Minty fresh!", "tap_short", nil, after: "top", hint: "Brush first, then rinse."),
    ], finishLabel: "Put the toothbrush away", required: ["top", "bottom"])

    public static let face = Activity(id: "face", title: "Wash your face", intro: "You lean over the basin.", steps: [
        ActivityStep("tap", "Run the warm tap", "Warm water fills your hands.", "tap_short", "water"),
        ActivityStep("splash", "Splash your face", "Splash! That wakes you up.", "face_splash", "water", after: "tap", hint: "Run the tap first."),
        ActivityStep("dry", "Pat dry with a towel", "You pat your face dry with a soft towel.", "towel", nil, after: "splash", hint: "Splash your face first."),
    ], finishLabel: "Done", required: ["splash"])

    public static let hands = Activity(id: "hands", title: "Wash your hands", intro: "You turn on the tap.", steps: [
        ActivityStep("wash", "Wash with soap", "You scrub your hands with soap for twenty seconds.", "hand_wash", "water"),
        ActivityStep("dry", "Dry your hands", "You dry them on the towel.", "towel", nil, after: "wash", hint: "Wash first."),
    ], finishLabel: "Done", required: ["wash"])

    public static let outfits = ["shorts and a T-shirt", "a hoodie and jeans", "a warm jumper and beanie", "a raincoat and gumboots", "your good clothes", "pyjamas"]

    /// Kitchen food is Optislim now (see Optislim.swift); only drinks remain here.
    public static let kitchen: [(String, Double, Double, String, Int)] = [
        ("A glass of water", 0, 50, "gulp", 3),
        ("A cup of tea", 0, 30, "sip", 10),
    ]
}

/// Eating, drinking, showering, Joyomon care, personal care, travel,
/// sleep and every other staged scene, in the same full realistic time
/// as services (1.4.15): realistic is 1 real minute per game minute,
/// shorter is 1 real second per game minute, quick about a quarter of
/// shorter, instant finishes straight away. One Settings timing choice
/// governs the lot; walking pace is separate and never takes hours.
public enum DailyLife {
    public struct Stage: Equatable {
        public let fraction: Double
        public let title: String
        public let narration: String
        public let sound: String
        public let haptic: String
        public let pan: Double
    }
    public struct Plan: Equatable {
        public let kind: String          // eat, drink, shower, travel, care...
        public let title: String
        public let minutes: Int          // game minutes it takes
        public let stages: [Stage]
        public let repeatSound: String
        public let repeatHaptic: String
        /// Looping place/vehicle ambience under the scene, if any.
        public let ambience: String?
        /// Seconds between gentle repeat sounds/haptics between stages.
        public let repeatInterval: Double
        /// Rotating repeat sounds/haptics (bumps, stops, waves, snips...).
        /// Empty means just repeatSound/repeatHaptic.
        public let repeatSounds: [String]
        public let repeatHaptics: [String]
        /// Kept for source compatibility with older plan definitions.
        /// Since 1.4.15 realistic scenes are uncapped full real time,
        /// exactly like services, so this no longer shortens anything.
        public let realisticCap: Double
        public init(kind: String, title: String, minutes: Int, stages: [Stage],
                    repeatSound: String, repeatHaptic: String,
                    ambience: String? = nil, repeatInterval: Double = 3.0,
                    repeatSounds: [String] = [], repeatHaptics: [String] = [],
                    realisticCap: Double = 120) {
            self.kind = kind; self.title = title; self.minutes = minutes
            self.stages = stages; self.repeatSound = repeatSound
            self.repeatHaptic = repeatHaptic; self.ambience = ambience
            self.repeatInterval = repeatInterval
            self.repeatSounds = repeatSounds; self.repeatHaptics = repeatHaptics
            self.realisticCap = realisticCap
        }
        /// Real seconds this scene occupies: the one shared scale.
        /// Realistic (the default, including existing saves that never
        /// chose otherwise) is 1 real minute per game minute, so a
        /// 15-minute shower takes 15 real minutes and bathing a Joyomon
        /// takes 20. Shorter/quick/instant only when Charlie chose them.
        public func seconds(timing: String) -> Double {
            BuildingSounds.serviceSeconds(gameMinutes: minutes, timing: timing)
        }
        /// Gentle gap between repeat sounds/haptics, scaled to the span
        /// so long full-real-time scenes stay alive without frantic
        /// looping: every 30 seconds in a shower, every minute on a
        /// long journey or through the night.
        public func effectiveRepeatInterval(timing: String) -> Double {
            let span = seconds(timing: timing)
            if span >= 3600 { return max(repeatInterval, 60) }
            if span >= 900 { return max(repeatInterval, 30) }
            if span >= 300 { return max(repeatInterval, 15) }
            return repeatInterval
        }
    }

    /// Every-action narration: expand a plan's broad stages into each
    /// distinct action, in order, with no duplicate consecutive lines.
    /// At shorter paces the same sequence compresses proportionally;
    /// stage_summaries keeps the broad stages only.
    /// Action-specific care sub-stages (Charlie, 2026-12-26): feeding,
    /// washing, grooming, playing, defecation and the rest each get
    /// their own concrete actions, never one generic care sequence.
    static func careSubActions(kind: String) -> [(String, String, String, String)] {
        let action = kind.hasPrefix("care_pet_") ? String(kind.dropFirst(9))
            : kind.hasPrefix("care_") ? String(kind.dropFirst(5)) : kind
        switch action {
        case "feed":
            return [("Sniffing dinner", "Your Joyomon sniffs the food carefully, nose working over every part of the meal.", "feed_munch", "eat"),
                    ("First mouthfuls", "The first mouthfuls go down eagerly, with happy eating sounds.", "feed_munch", "eat"),
                    ("Chewing rhythm", "A steady chewing rhythm settles in, bite after bite.", "feed_munch", "eat"),
                    ("Bowl nudging", "The bowl gets nudged across the floor as your Joyomon chases the last pieces.", "bowl_lap", "eat"),
                    ("Licking the corners", "A tongue works round every corner of the bowl, hunting missed scraps.", "bowl_lap", "pat"),
                    ("Full-belly sigh", "Your Joyomon sighs with a full belly and settles close beside you.", "happy_chirp", "pat")]
        case "water":
            return [("Bowl set down", "You set the filled bowl down where your Joyomon can reach it easily.", "tap_short", "water"),
                    ("First laps", "The first laps are quick and thirsty.", "bowl_lap", "water"),
                    ("Drinking deeply", "Drinking settles into longer, deeper draughts.", "bowl_lap", "water"),
                    ("Droplets flying", "A head shake sends droplets flying in every direction.", "bowl_lap", "water"),
                    ("Bowl checked", "You check the water level by touch and top it up.", "tap_short", "water"),
                    ("Watered and bright", "Your Joyomon lifts a wet chin, thirst thoroughly quenched.", "happy_chirp", "pat")]
        case "groom":
            return [("Coat checked by hand", "Your hand travels slowly over the coat first, finding tangles, dust and tender spots.", "groom_brush", "brush"),
                    ("Behind the ears", "The brush works gently behind the ears and around the head.", "groom_brush", "brush"),
                    ("Along the back", "Long strokes follow the back from shoulders to tail or wing-tips.", "groom_brush", "brush"),
                    ("Tangles easing", "You ease each tangle out slowly, holding the base so it never pulls.", "groom_brush", "brush"),
                    ("Loose fluff gathered", "You gather the loose fluff and shed feathers into a small pile.", "groom_brush", "pat"),
                    ("Coat lying smooth", "A final hand-check finds the coat smooth, clean and lying properly.", "pat", "pat")]
        case "bathe":
            return [("Testing the water", "You test the water on your wrist before your Joyomon goes anywhere near it.", "tap_short", "water"),
                    ("Wetting the coat", "Warm water soaks through the coat, darkening and flattening it.", "bathe_splash", "water"),
                    ("Soap through the coat", "Gentle soap foams through the coat under your scrubbing hands.", "scrub", "scrub"),
                    ("Belly and paws washed", "You wash the belly, legs and paws with particular care.", "scrub", "scrub"),
                    ("Drying the ears", "The towel dries ears, face and the folds where water hides.", "towel", "towel"),
                    ("Shake and settle", "One enormous shake, then your clean Joyomon settles against you.", "towel", "pat")]
        case "play":
            return [("Crouch and wiggle", "Your Joyomon crouches, wiggling with anticipation.", "toy_toss", "pat"),
                    ("Eyes on the toy", "Attention locks onto the toy, tracking your smallest movement.", "toy_toss", "pat"),
                    ("Corner skid", "The chase skids round a corner, claws or feet scrabbling for grip.", "toy_toss", "eat"),
                    ("Toy caught", "The toy is caught and carried back in triumph.", "happy_chirp", "pat"),
                    ("Friendly wrestling", "A friendly wrestle rolls you both into a laughing heap.", "toy_toss", "pat"),
                    ("Panting flop", "Play ends in a panting, pleased flop beside you.", "happy_chirp", "pat")]
        case "pat":
            return [("Palm warmth", "Your palm rests warm and steady where your Joyomon likes it best.", "pat", "pat"),
                    ("Leaning in", "Your Joyomon leans its weight into your hand.", "pat", "pat"),
                    ("Happy sigh", "A long happy sigh answers the patting.", "happy_chirp", "pat"),
                    ("Close together", "You sit close together a while, in no hurry at all.", "pat", "pat")]
        case "rest":
            return [("Blanket nest", "You arrange the blanket into a nest and your Joyomon burrows in.", "bed_lie", "sleep"),
                    ("Settling breath", "Breathing settles, longer and slower with every minute.", "sleep_breath", "sleep"),
                    ("Dream twitches", "Dream twitches run through paws, wings or tail.", "sleep_breath", "sleep"),
                    ("Soft snores", "Soft snores keep time from the warm nest.", "sleep_breath", "sleep"),
                    ("Long stretch", "Waking begins with a long, luxurious stretch.", "happy_chirp", "pat"),
                    ("Bright-eyed shake", "A whole-body shake finishes the rest, bright-eyed and ready.", "happy_chirp", "pat")]
        case "toilet":
            return [("Sniffing the ground", "Your Joyomon sniffs the ground in widening arcs, reading every smell, bladder and bowel both making their needs known.", "pat", "grass_rustle"),
                    ("Circling once", "One slow circle, a squat, a stand, another circle the other way, then the position is chosen and the tail lifts clear.", "pat", "grass_rustle"),
                    ("Privacy given", "You turn away and give privacy, lead loose, voice quiet, while urine patters onto the ground in a steaming stream.", "pat", "pat"),
                    ("Belly working", "The belly muscles work in waves, breath held, back arched, then released in a grunt of effort as the first dropping crowns.", "pat", "pat"),
                    ("Droppings landing", "Droppings pass piece by piece and land with soft thuds, earthy smell rising strong enough to make your eyes water.", "pat", "grass_rustle"),
                    ("Relief sigh", "A sigh of relief, a shudder from nose to tail, and a scratch of the ground to finish, scattering earth over the evidence.", "happy_chirp", "pat"),
                    ("Bag and scoop", "You bag or scoop every warm dropping, feel the weight through the bag, knot it tight, and bin it properly.", "hand_wash", "towel"),
                    ("Hands washed", "You wash your hands with soap, counting to twenty.", "hand_wash", "water")]
        default:
            return [("Approaching", "You approach slowly, talking softly so there are no surprises.", "pat", "pat"),
                    ("First touch", "First touch: warmth, fur, feathers or scales under your hand.", "pat", "pat"),
                    ("The care itself", "The care itself, done gently and thoroughly.", "groom_brush", "pat"),
                    ("Reaction", "Your Joyomon reacts: sounds, wiggles and happy movements.", "pat", "pat"),
                    ("Finishing", "Finishing touches and a final pat.", "pat", "pat")]
        }
    }
    public static func actionStages(plan: Plan, intensity: String = "graphic",
                                    verbosity: String = "every_action") -> [Stage] {
        let family0 = plan.kind.hasPrefix("travel_") || plan.kind == "albatross_flight" ? "travel"
            : plan.kind.hasPrefix("care_") ? "care"
            : plan.kind == "nap" ? "sleep"
            : plan.kind
        if verbosity != "every_action" {
            // Stage summaries still get real, action-specific detail
            // at graphic/ultra — not a generic sensory tail.
            var seenTitles: [String: Int] = [:]
            return plan.stages.enumerated().map { i, stage in
                let occ = seenTitles[stage.title, default: 0]
                seenTitles[stage.title] = occ + 1
                return Stage(fraction: stage.fraction, title: stage.title,
                             narration: UltraNarration.decorate(
                                stage.narration,
                                detail: UltraNarration.dailyDetail(family: family0, title: stage.title, occurrence: occ),
                                intensity: intensity, index: i,
                                extremeDetail: ExtremeNarration.dailyDetail(family: family0, title: stage.title, occurrence: occ)),
                             sound: stage.sound, haptic: stage.haptic, pan: stage.pan)
            }
        }
        let sub: [(String, String, String, String)]
        // Plan kinds carry suffixes (travel_bus, care_bathe, nap...);
        // match the family so every action is described specifically.
        let family = family0
        switch family {
        case "eat":
            sub = [("Unwrapping", "You unwrap it; the smell reaches you first.", "wrapper", "eat"),
                   ("First bite", "First bite: texture, temperature and flavour all at once.", "chew", "eat"),
                   ("Chewing", "You chew properly, jaw working, flavour spreading.", "chew", "eat"),
                   ("Swallowing", "You swallow; warmth travels down to your stomach.", "gulp", "eat"),
                   ("Next bite", "Next bite, a little different from the last.", "chew", "eat"),
                   ("A sip alongside", "A sip of drink alongside clears your mouth.", "sip", "water"),
                   ("Stomach settling", "Your stomach settles, grumbling happily instead of hungrily.", "chew", "eat"),
                   ("Last bites", "The last bites, savoured properly.", "chew", "eat")]
        case "drink":
            sub = [("Lifting the cup", "You lift the cup carefully, feeling its weight and warmth or coolness.", "sip", "water"),
                   ("Smelling", "You smell it before the first sip.", "sip", "water"),
                   ("First sip", "First sip coats your mouth and throat.", "gulp", "water"),
                   ("Swallowing", "You swallow; coolness or warmth spreads through you.", "gulp", "water"),
                   ("Next sip", "Another sip, slower this time.", "sip", "water"),
                   ("Setting it down", "You set the cup down exactly where your hand expects it.", "sip", "water"),
                   ("Last drop", "The last drop. Ahh.", "gulp", "water")]
        case "shower":
            sub = [("Water on", "Water rushes out, cold at first, then warming.", "shower_on", "water"),
                   ("Temperature", "You adjust the temperature until it is just right.", "water_temp", "water"),
                   ("Wet hair", "Water soaks your hair flat against your head.", "rinse", "water"),
                   ("Shampoo", "Shampoo massaged into your scalp, bubbles everywhere.", "shampoo", "scrub"),
                   ("Scrubbing", "Soap lathered up; you scrub arms, chest, back and legs.", "scrub", "scrub"),
                   ("Rinsing hair", "Rinsing your hair until the water runs clear.", "rinse", "water"),
                   ("Rinsing everywhere", "You turn under the water and rinse away every bubble.", "rinse", "water"),
                   ("Water off", "Tap off. Drip, drip, steam rising.", "shower_off", "water"),
                   ("Towelling", "A big fluffy towel rubs you dry, head to toes.", "towel", "towel")]
        case "optislim", "optislim_teleporter":
            sub = [("Packet opening", "The Optislim packet tears open with a crisp rip.", "optislim_sachet", "optislim_shake"),
                   ("Powder pouring", "Powder pours into the shaker in a soft dusty stream.", "optislim_sachet", "optislim_shake"),
                   ("Water pouring", "Cold water pours in over the powder.", "gulp", "water"),
                   ("Lid clicking", "The lid clicks shut, sealed tight.", "optislim_shake", "optislim_shake"),
                   ("Shaking", "Shake shake shake, the shaker rattling in both hands.", "optislim_shake", "optislim_shake"),
                   ("Texture check", "You check the texture with a cautious first taste.", "optislim_gulp_nice", "optislim_happy"),
                   ("First sip", "First proper sip: flavour and texture announce themselves.", "optislim_gulp_nice", "optislim_happy"),
                   ("Swallowing", "You swallow; the shake coats your mouth and throat.", "gulp", "water"),
                   ("Drinking on", "Sip by sip, your stomach filling and settling.", "optislim_gulp_nice", "optislim_happy"),
                   ("Last mouthful", "The last mouthful, then the shaker is rinsed.", "gulp", "water")]
        case "travel":
            sub = [("Boarding", "You board and are shown to your seat.", "travel_stop", "travel"),
                   ("Sitting down", "You sit, bag stowed, cane where your hand expects it.", "travel_stop", "travel"),
                   ("Setting off", "The engine rises and you pull away, body swaying gently.", "travel_road", "travel_road"),
                   ("On the way", "Road, rail or water sounds roll underneath you.", "travel_road", "travel_road"),
                   ("A bump or stop", "A bump, a stop, doors and voices, then moving again.", "travel_bump", "travel_bump"),
                   ("Traffic lights", "Traffic lights: cars brake to a stop on red, indicators click for turning traffic, then engines rise as the light goes green. Pedestrian beeps tick fast for the crossing.", "svc_traffic_brake", "travel_bump"),
                   ("Nearly there", "Slowing and turning; the destination is close.", "travel_stop", "travel"),
                   ("Arriving", "You arrive, stand, gather your things and step out.", "travel_stop", "travel")]
        case "care":
            sub = careSubActions(kind: plan.kind)
        case "wardrobe":
            sub = [("Wash basket drop", "Old clothes come off and drop into the wash basket, skin prickling in the cool air.", "clothes", "towel"),
                   ("Legs into clothing", "One leg, then the other, fabric sliding up over knees and hips.", "clothes", "towel"),
                   ("Arms and shoulders", "Arms find sleeves, shoulders shrug the top into place, seams checked by touch.", "clothes", "towel"),
                   ("Fastenings checked", "Zip pulled, buttons counted through their holes, waistband settled straight.", "zip", "pat"),
                   ("Smooth-down check", "Palms smooth everything down front and back, hunting twists, tags and inside-out seams.", "clothes", "pat"),
                   ("Ready to go", "One last tug, one last check, and you are dressed properly for the day.", "zip", "pat")]
        case "toilet_urination":
            sub = [("Lock checked", "Your fingers find the lock, turn it, and test the handle. Private. Nobody is walking in.", "door_open", "pat"),
                   ("Clothing lowered", "Waistband down, clothing clear, cool air on skin as you back up to the bowl.", "clothes", "towel"),
                   ("Seat contact", "The seat meets your skin, cold enough to make you hiss, then warming under you.", "toilet_seat", "towel"),
                   ("Bladder releases", "You breathe out, relax your pelvic floor, and the first hot stream bursts free.", "tap_short", "water"),
                   ("Stream drumming", "Urine drums and splashes into the bowl water, ammonia smell rising, pressure draining away.", "tap_short", "water"),
                   ("Trickle and drops", "The flow thins to a trickle, pauses, then a few last drops fall. You wait for the final one.", "tap_short", "water"),
                   ("Paper wipe", "Folded paper wipes once, twice, then clothing comes back up and settles into place.", "towel", "towel"),
                   ("Flush vortex", "The flush roars, the bowl empties in a vortex, and clean water rushes back in.", "flush", "flush")]
        case "toilet_defecation":
            sub = [("Lock checked", "Your fingers find the lock, turn it, and test the handle. Private for as long as your body needs.", "door_open", "pat"),
                   ("Clothing lowered", "Waistband down, clothing clear of the bowl, feet planted flat and knees apart.", "clothes", "towel"),
                   ("Seat contact", "The seat meets your skin, cold at first, then warming as your weight settles and your belly begins to work.", "toilet_seat", "towel"),
                   ("Wind escapes", "Wind escapes first, warm and shameless, carrying the earthy warning of what is coming.", "tap_short", "water"),
                   ("Bowel wave", "A cramp wave rolls through your belly, squeezes, then eases. You breathe through it and wait for the next.", "tap_short", "water"),
                   ("Bearing down", "You lean forward, elbows on knees, bear down gently and feel the stool begin to move.", "flush", "flush"),
                   ("Stool passing", "Firm pieces pass one after another, plopping into the water, smell rising thick around you.", "flush", "flush"),
                   ("Pause and breathe", "You sit back, breathe, and let your body gather itself. Rushing only makes it slower.", "tap_short", "water"),
                   ("Final pieces", "One more wave, one more push, softer pieces follow, and the pressure finally empties out of you.", "flush", "flush"),
                   ("Paper checking", "Fold, wipe, check the paper. Fold, wipe, check again, until it comes away clean.", "towel", "towel"),
                   ("Clothing restored", "Clothing back up, waistband straight, hands washed with soap before you touch the lock.", "hand_wash", "water"),
                   ("Flush vortex", "The flush roars everything away, the bowl refills clean, and the smell fades behind you.", "flush", "flush")]
        case "toilet_none":
            sub = [("Lock checked", "Lock turned and tested, clothing lowered, seat cold under you.", "toilet_seat", "towel"),
                   ("Waiting quietly", "You relax and wait. Bladder quiet, bowel quiet, nothing but the cistern dripping.", "tap_short", "water"),
                   ("False alarm", "False alarm. Clothing up, hands washed, out you go.", "hand_wash", "water")]
        case "teeth":
            sub = [("Paste on brush", "A pea-sized blob of minty paste lands on the bristles, smelling sharp and clean.", "paste", "brush"),
                   ("Front teeth circles", "Small circles over the front teeth, foam building, mint flooding your mouth.", "brush_teeth", "brush"),
                   ("Back molars", "The brush reaches the back molars, scrubbing the chewing surfaces where food hides.", "brush_teeth", "brush"),
                   ("Gum line", "Bristles angle into the gum line, gentle and thorough, top jaw then bottom.", "brush_teeth", "brush"),
                   ("Tongue scrub", "A quick scrub of your tongue, and the morning taste is gone.", "brush_teeth", "brush"),
                   ("Spit and rinse", "You spit foam into the basin, rinse with cold water, and run your tongue over smooth teeth.", "tap_short", "water")]
        case "face":
            sub = [("Tap running warm", "The tap runs, cold then warm, steam curling up into your face.", "tap_short", "water"),
                   ("Hands cupped", "You cup your hands and fill them, water leaking between your fingers.", "face_splash", "water"),
                   ("First splash", "Splash! Warm water hits your face, runs down your chin and wakes every nerve.", "face_splash", "water"),
                   ("Rubbing clean", "Palms rub cheeks, forehead, nose and chin, loosening sleep and yesterday.", "face_splash", "water"),
                   ("Second splash", "Another double handful rinses everything clear, dripping from your jaw.", "face_splash", "water"),
                   ("Towel pat dry", "The towel pats, never rubs, until your face is dry and tingling fresh.", "towel", "towel")]
        case "hands":
            sub = [("Tap and soap", "Warm water over your hands, then soap worked into a lather between your palms.", "hand_wash", "water"),
                   ("Palms and backs", "Palm to palm, then backs of hands, soap foam squeaking against skin.", "hand_wash", "water"),
                   ("Between fingers", "Fingers interlaced, scrubbing every web and knuckle, thumbs twisted clean one by one.", "hand_wash", "water"),
                   ("Nails and wrists", "Fingertips scrub opposite palms, wrists get their turn, twenty seconds counted honestly.", "hand_wash", "water"),
                   ("Rinse clear", "Rinse water carries the foam away until your hands squeak clean.", "tap_short", "water"),
                   ("Dry thoroughly", "The towel dries palms, backs and between every finger. Clean hands, properly done.", "towel", "towel")]
        case "clinic_heal":
            sub = [("Counter check-in", "Your team is checked in at the counter, names read aloud, condition noted.", "clinic_counter", "heal"),
                   ("Through to healing room", "Nurse Ana carries them through, and the healing machine hums awake behind the door.", "clinic_counter", "heal"),
                   ("Warm healing light", "Warm light and gentle chimes wash over each Joyomon in turn, wounds closing, energy returning.", "heal_hp", "heal"),
                   ("Happy squeaks", "Happy squeaks and pattering paws from the back room tell you it is working.", "happy_chirp", "pat"),
                   ("Machine winding down", "The hum winds down, the chimes settle, and the door opens again.", "heal_hp", "heal"),
                   ("Team returned", "Your team comes back bright-eyed and bouncing, checked over by your hands one by one.", "happy_chirp", "pat")]
        case "kingdom_hall_meeting":
            sub = [("Attendant greeting", "An attendant greets you by name, offers an arm, and describes the foyer as you walk.", "door_open", "pat"),
                   ("Seat found by touch", "Your hand finds the seat back, then the cushion, cane tucked where your hand expects it.", "pat", "pat"),
                   ("Songbook opened", "The large-print songbook opens, pages found, and the introduction begins to play.", "page_turn", "pat"),
                   ("Voices around you", "Voices rise around you in harmony, and your own voice joins the middle of the sound.", "happy_chirp", "pat"),
                   ("Talk settling in", "The speaker's voice settles into its rhythm, scriptures read aloud, pages turning through the hall.", "page_turn", "pat"),
                   ("Comments from the floor", "Microphones travel the aisles, comments come from every direction, heads turn toward each voice.", "pat", "pat"),
                   ("Final song and prayer", "The final song swells, then quiet for the closing prayer, heads bowed around you.", "happy_chirp", "pat"),
                   ("Tea and conversation", "Chairs scrape, kettle boils, and conversation blooms around a hot cup in both hands.", "sip", "water")]
        case "sleep":
            sub = [("Lying down", "You lie down and arrange the blanket and pillow.", "sleep_breath", "sleep"),
                   ("Breathing slows", "Breathing slows; the house ticks and settles.", "sleep_breath", "sleep"),
                   ("Drifting", "Drifting in and out, dreams arriving in sounds and feelings.", "sleep_breath", "sleep"),
                   ("Deep sleep", "Deep sleep; your body does its quiet repair work.", "sleep_breath", "sleep"),
                   ("Waking", "You surface slowly, warm and a bit fuzzy, and stretch.", "morning_birds", "pat")]
        default:
            sub = [("Beginning", "You begin, step by step.", plan.repeatSound, plan.repeatHaptic),
                   ("Continuing", "Continuing, sounds and textures changing as you go.", plan.repeatSound, plan.repeatHaptic),
                   ("Checking", "A quick check of how it is going.", plan.repeatSound, plan.repeatHaptic),
                   ("Finishing", "Finishing touches, done properly.", plan.repeatSound, plan.repeatHaptic)]
        }
        // Concrete, action-specific detail (UltraNarration), never a
        // generic sensory tail and never the intensity label: Charlie
        // heard "no real descriptions, just repetitives" (2026-12-25).
        // Extreme/Ultra describe every stage; graphic alternates; vivid is
        // one sentence; gentle adds nothing. Repeated actions get a
        // progression line instead of the same words again.
        var out: [Stage] = []
        var seen = Set<String>()
        var titleCount: [String: Int] = [:]
        var tick = 0
        func add(_ stage: Stage) {
            // No narration line repeats within one scene.
            guard seen.insert(stage.narration).inserted else { return }
            out.append(stage)
        }
        func decorated(_ narration: String, title: String) -> String {
            let occ = titleCount[title, default: 0]
            titleCount[title] = occ + 1
            defer { tick += 1 }
            return UltraNarration.decorate(
                narration,
                detail: UltraNarration.dailyDetail(family: family, title: title, occurrence: occ),
                intensity: intensity, index: tick,
                extremeDetail: ExtremeNarration.dailyDetail(family: family, title: title, occurrence: occ))
        }
        var subIndex = 0
        for (i, stage) in plan.stages.enumerated() {
            add(Stage(fraction: stage.fraction, title: stage.title,
                      narration: decorated(stage.narration, title: stage.title),
                      sound: stage.sound, haptic: stage.haptic, pan: stage.pan))
            let nextFraction = i + 1 < plan.stages.count ? plan.stages[i + 1].fraction : 1.0
            // Each sub-action is used once, spread across the broad
            // stages: cycling back to the start would repeat titles
            // and put wiping before defecating.
            let remainingStages = plan.stages.count - i
            let remainingSub = sub.count - subIndex
            let count = remainingSub <= 0 ? 0
                : max(1, Int((Double(remainingSub) / Double(remainingStages)).rounded(.up)))
            for j in 0..<count {
                let action = sub[subIndex]; subIndex += 1
                let fraction = stage.fraction + (nextFraction - stage.fraction) * Double(j + 1) / Double(count + 1)
                add(Stage(fraction: fraction, title: action.0,
                          narration: decorated(action.1, title: action.0),
                          sound: action.2, haptic: action.3,
                          pan: [-0.2, 0.2, 0.0][(i + j) % 3]))
            }
        }
        return out.sorted { $0.fraction < $1.fraction }
    }

    /// How long food really takes: a biscuit is minutes, fish and chips
    /// is a proper sit-down feed.
    public static func foodMinutes(id: String, hunger: Double) -> Int {
        switch id {
        case "fish_chips": return 25
        case "pie", "sandwich": return 12
        case "pavlova", "muffin", "scone", "kumara_chips", "sausage_sizzle": return 10
        case "chocolate_bar", "afghan": return 3
        case "hokey_pokey", "feijoas", "lolly_cake", "chips_packet": return 5
        default: return hunger >= 40 ? 20 : hunger >= 25 ? 12 : hunger >= 15 ? 8 : 5
        }
    }
    /// Drinks: water goes down fast, a flat white is savoured.
    public static func drinkMinutes(id: String) -> Int {
        switch id {
        case "water_bottle": return 3
        case "flat_white", "flat_white_large", "hot_chocolate", "coffee_jar", "tea_box": return 15
        case "lp", "orange_juice", "milk": return 5
        default: return 5
        }
    }

    public static func eating(name: String, minutes: Int, crunchy: Bool = false) -> Plan {
        let bite = crunchy ? "crunch" : "chew"
        return Plan(kind: "eat", title: "Eating \(name)", minutes: minutes, stages: [
            Stage(fraction: 0, title: "First bite", narration: "You unwrap the \(name) and take the first bite. Flavour everywhere.", sound: "wrapper", haptic: "eat", pan: -0.2),
            Stage(fraction: 0.3, title: "Settling in", narration: "Bite by bite, chewing properly, enjoying it. No rush.", sound: bite, haptic: "eat", pan: 0.15),
            Stage(fraction: 0.6, title: "Halfway", narration: "Halfway through. Your stomach stops grumbling and starts purring.", sound: bite, haptic: "eat", pan: -0.15),
            Stage(fraction: 0.85, title: "Last bites", narration: "The last bites are the best. You savour them.", sound: bite, haptic: "eat", pan: 0.1),
        ], repeatSound: bite, repeatHaptic: "eat")
    }

    public static func drinking(name: String, minutes: Int, fizzy: Bool = false, hot: Bool = false) -> Plan {
        let sipSound = hot ? "sip" : "gulp"
        return Plan(kind: "drink", title: "Drinking \(name)", minutes: minutes, stages: [
            Stage(fraction: 0, title: "First sip", narration: fizzy ? "The lid hisses, bubbles rush up, and the first cold sip fizzes all the way down." : hot ? "Warmth spreads from the first careful sip. Eeffoc heaven." : "Cool and clean, the first long drink goes straight where it is needed.", sound: fizzy ? "fizz_open" : sipSound, haptic: "water", pan: -0.2),
            Stage(fraction: 0.35, title: "Drinking", narration: "Sip by sip, feeling more human with every mouthful.", sound: sipSound, haptic: "water", pan: 0.15),
            Stage(fraction: 0.7, title: "Nearly finished", narration: "Nearly gone. Thirst is a memory now.", sound: sipSound, haptic: "water", pan: -0.1),
            Stage(fraction: 0.9, title: "Last drop", narration: "The last drop. Ahh.", sound: "gulp", haptic: "water", pan: 0),
        ], repeatSound: sipSound, repeatHaptic: "water")
    }

    /// A proper 15-minute shower, every stage sounded and felt.
    public static let showerPlan = Plan(kind: "shower", title: "Shower", minutes: 15, stages: [
        Stage(fraction: 0, title: "Water on", narration: "You step in, pull the curtain across, and turn on the water. Cold at first, then lovely and warm.", sound: "shower_on", haptic: "water", pan: -0.25),
        Stage(fraction: 0.15, title: "Temperature just right", narration: "You adjust the temperature until it is perfect, and stand under the warm rain a moment.", sound: "water_temp", haptic: "water", pan: 0.2),
        Stage(fraction: 0.3, title: "Washing your hair", narration: "Shampoo massaged in, smelling of mānuka and lemon, bubbles everywhere.", sound: "shampoo", haptic: "scrub", pan: -0.15),
        Stage(fraction: 0.5, title: "Washing everywhere", narration: "Soap lathered up, scrubbing everywhere, even behind your ears.", sound: "scrub", haptic: "scrub", pan: 0.15),
        Stage(fraction: 0.75, title: "Rinsing off", narration: "You turn under the water and rinse away every bubble, squeaky clean.", sound: "rinse", haptic: "water", pan: -0.1),
        Stage(fraction: 0.9, title: "Water off, towel time", narration: "Tap off. Drip, drip. You wrap up in a big fluffy towel and rub yourself dry.", sound: "towel", haptic: "towel", pan: 0.1),
    ], repeatSound: "rinse", repeatHaptic: "water")
}

/// What happens when you care for a Joyomon. Returns the reaction text and the effect.
public enum Care {
    public static func feed(_ c: Creature, food: FoodKind) -> (String, Bool) {
        if !c.sp.diet.contains(food) {
            let likes = joinAnd(c.sp.diet.sorted { $0.rawValue < $1.rawValue }.map { $0.rawValue })
            return ("\(c.name) sniffs it and turns away. \(c.sp.name) prefer \(likes).", false)
        }
        let wasLow = c.hunger < 50
        c.hunger = min(100, c.hunger + 45)
        c.happy = min(100, c.happy + 6)
        c.bond = min(100, c.bond + (wasLow ? 2 : 0.5))
        let how: String
        switch food {
        case .nectar: how = "dips \(c.their) brush-tipped tongue into the nectar and drinks it up"
        case .insects: how = "snaps up the insects one by one"
        case .fruit: how = "gulps down the berries"
        case .seeds: how = "pecks at the seeds"
        case .leaves: how = "munches the leafy greens"
        case .fish: how = "swallows the fish head first"
        case .worms: how = "slurps up the worms"
        case .krill: how = "gobbles the krill"
        case .meat: how = "tears into the meat"
        }
        return ("\(c.name) \(how). \(c.hunger >= 95 ? "\(c.they.capitalized) looks completely full." : "Yum!")", true)
    }

    public static func water(_ c: Creature) -> String {
        c.thirst = 100
        c.happy = min(100, c.happy + 3)
        c.bond = min(100, c.bond + 0.5)
        return "\(c.name) drinks from the bowl. Lap, lap, lap."
    }
    public static func groom(_ c: Creature) -> String {
        c.clean = min(100, c.clean + 35)
        c.happy = min(100, c.happy + 6)
        c.bond = min(100, c.bond + 1)
        return "You gently brush \(c.name). \(c.they.capitalized) leans into the brush and looks very smart."
    }
    public static func bathe(_ c: Creature) -> String {
        c.clean = 100
        c.happy = min(100, c.happy + (c.types.contains(.water) ? 10 : 3))
        c.bond = min(100, c.bond + 1)
        if c.types.contains(.water) { return "\(c.name) splashes about in the tub, having the time of \(c.their) life." }
        if c.types.contains(.volcanic) { return "\(c.name) isn't keen on water, so you give \(c.them) a quick, warm sponge bath. Squeaky clean." }
        return "You bathe \(c.name) in warm water and dry \(c.them) with a towel. Fresh as a daisy."
    }
    /// Toilet break: defecation (and a wee) with privacy and dignity,
    /// clean-up done properly, hands washed. Honest, never humiliating.
    public static func toilet(_ c: Creature) -> String {
        c.clean = min(100, c.clean + 10)
        c.happy = min(100, c.happy + 6)
        c.bond = min(100, c.bond + 0.5)
        return "\(c.name) urinates, then defecates piece by piece with dignity while you look away. You bag every dropping, check \(c.them) clean underneath, bin the bag and wash your hands with soap. Belly empty, body light, much more comfortable now."
    }
    public static func play(_ c: Creature) -> String {
        c.happy = min(100, c.happy + 15)
        c.energy = max(0, c.energy - 5)
        c.bond = min(100, c.bond + 2)
        return "You toss the flax ball and \(c.name) chases it, again and again. What fun!"
    }
    public static func pat(_ c: Creature) -> String {
        c.happy = min(100, c.happy + 8)
        c.bond = min(100, c.bond + 1)
        if c.bond >= 70 { return "You give \(c.name) a gentle pat. \(c.they.capitalized) nuzzles your hand. You're very close." }
        return "You give \(c.name) a gentle pat. \(c.they.capitalized) seems to like it."
    }
    public static func rest(_ c: Creature) -> String {
        c.energy = min(100, c.energy + 30)
        return "\(c.name) curls up for a rest and wakes up refreshed."
    }

    public static func step(_ c: Creature, rate: Double) {
        guard rate > 0 else { return }
        c.hunger = max(0, c.hunger - 0.05 * rate)
        c.thirst = max(0, c.thirst - 0.07 * rate)
        c.clean = max(0, c.clean - 0.03 * rate)
        c.energy = min(100, c.energy + 0.01 * rate)
        let target = (c.hunger + c.thirst + c.clean + c.energy) / 4
        c.happy = max(0, min(100, c.happy + (target - c.happy) * 0.003 * rate))
    }
}

extension Creature {
    public var them: String { gender == "female" ? "her" : gender == "male" ? "him" : "it" }
}
