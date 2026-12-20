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

    public static let toilet = Activity(id: "toilet", title: "Toilet", intro: "You close the door for some privacy.", steps: [
        ActivityStep("sit", "Lift the lid and sit down", "You lift the lid and sit down. You take your time.", "toilet_seat", nil),
        ActivityStep("flush", "Flush", "You press the button. Whoosh!", "flush", "flush", after: "sit", hint: "Use the toilet first."),
        ActivityStep("wash", "Wash your hands", "You run the tap and wash your hands with soap, counting to twenty.", "hand_wash", "water"),
        ActivityStep("dry", "Dry your hands", "You dry your hands on the towel.", "towel", nil, after: "wash", hint: "Wash your hands first."),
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

    public static let kitchen: [(String, Double, Double, String, Int)] = [
        ("Weet-Bix with cold milk", 40, 10, "crunch", 10),
        ("Toast with butter and Marmite", 35, 0, "crunch", 8),
        ("A banana", 20, 5, "chew", 3),
        ("A glass of water", 0, 50, "gulp", 3),
        ("A cup of tea", 0, 30, "sip", 10),
    ]
}

/// Eating, drinking and showering as staged, realistic-time scenes, like
/// services: about a real second per game minute on realistic timing,
/// stage sounds and haptics throughout, Enter skips ahead. Quick and
/// instant follow the same Settings timing choice as services.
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
        /// Longest realistic scene, in real seconds. Daily life caps at
        /// two minutes; a ferry crossing Charlie wants to savour caps at
        /// five. Quick is always a quarter, capped at 30 seconds.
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
        public func seconds(timing: String) -> Double {
            switch timing {
            case "instant": return 0
            case "quick": return min(30, max(3, Double(minutes) / 4.0))
            default: return min(realisticCap, Double(max(1, minutes)))
            }
        }
    }

    /// How long food really takes: a biscuit is minutes, fish and chips
    /// is a proper sit-down feed.
    public static func foodMinutes(id: String, hunger: Double) -> Int {
        switch id {
        case "fish_chips": return 25
        case "pie", "sandwich": return 15
        case "pavlova", "muffin", "scone", "kumara_chips", "sausage_sizzle": return 10
        case "hokey_pokey", "feijoas", "lolly_cake", "afghan", "chocolate_bar", "chips_packet": return 5
        default: return hunger >= 40 ? 20 : hunger >= 25 ? 12 : hunger >= 15 ? 8 : 5
        }
    }
    /// Drinks: water goes down fast, a flat white is savoured.
    public static func drinkMinutes(id: String) -> Int {
        switch id {
        case "water_bottle": return 5
        case "flat_white", "flat_white_large", "hot_chocolate", "coffee_jar", "tea_box": return 15
        default: return 10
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
