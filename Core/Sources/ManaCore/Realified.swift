// SPDX-License-Identifier: GPL-2.0-or-later
// Everything realified (1.4.8): travel, walking pace and the daily
// activities that used to happen instantly now run as staged scenes in
// realistic time — 1 real minute per game minute by default, with stage
// narration, sounds and haptics throughout. Charlie has plenty of time
// to enjoy them; Enter always skips ahead, and Settings, Realistic
// timing, can make the lot quick or instant. Realistic is the default.
//
// Travel sounds are ship-empty import slots (travel_*.wav, amb_bus.wav
// and friends in the Sounds folder); until Charlie supplies his own,
// the app generates physical models: engine and road rumble, rail
// clickety-clack, waves against a hull, cabin air. No sine beeps.
import Foundation

public enum Realified {
    /// Walking pace by timing setting: realistic strides you can feel
    /// heel-toe, quick is the old brisk pace, instant is for testing.
    public static func stepInterval(timing: String, slow: Bool) -> Double {
        let base: Double
        switch timing {
        case "instant": base = 0.16
        case "quick": base = 0.27
        default: base = 0.46
        }
        return slow ? base * 1.55 : base
    }

    /// Car and train minutes derived from the coach time: a car stops
    /// less, a train stops at every station and waits at crossings.
    public static func carMinutes(coachMinutes: Int) -> Int {
        max(30, Int((Double(coachMinutes) * 0.8 / 15).rounded()) * 15)
    }
    public static func trainMinutes(coachMinutes: Int) -> Int {
        max(45, Int((Double(coachMinutes) * 1.1 / 15).rounded()) * 15)
    }

    public static func modeWords(_ mode: String) -> String {
        switch mode {
        case "bus": return "Intercity coach"
        case "car": return "Car"
        case "train": return "Train"
        case "ferry": return "Ferry"
        case "flight": return "Flight"
        default: return mode.capitalizedFirst
        }
    }

    public static func durationText(minutes: Int) -> String {
        if minutes < 60 { return "about \(minutes) minutes" }
        let h = minutes / 60, m = minutes % 60
        if m == 0 { return h == 1 ? "about 1 hour" : "about \(h) hours" }
        return "about \(h) hour\(h == 1 ? "" : "s") \(m) minutes"
    }

    typealias Stage = DailyLife.Stage

    /// A whole journey as a staged scene: boarding, leaving town, bumps
    /// and stops along the way, halfway, approaching, arriving. Repeat
    /// sounds and haptics rotate between stages so the road, rails,
    /// sea or sky keep moving under you the whole way.
    public static func travelPlan(mode: String, destination: String,
                                  minutes: Int, strait: String = "Cook Strait") -> DailyLife.Plan {
        switch mode {
        case "car":
            return DailyLife.Plan(kind: "travel_car", title: "Car ride to \(destination)", minutes: minutes, stages: [
                Stage(fraction: 0, title: "Seatbelt on", narration: "You climb into the car, seatbelt clicks home, doors thud shut. The engine wakes with a soft shudder through the seat.", sound: "travel_car_start", haptic: "travel_car", pan: -0.2),
                Stage(fraction: 0.08, title: "Out of town", narration: "Driveway bumps, the drain dip at the end of the drive, then speedbumps one after another as you leave town. Each one lifts you and settles you back.", sound: "travel_speedbump", haptic: "travel_speedbump", pan: 0),
                Stage(fraction: 0.25, title: "Open road", narration: "The road smooths out. Tyres hum, the odd patched crack thumps under the wheels, and the countryside rolls past the window.", sound: "travel_car_road", haptic: "travel_road", pan: 0.2),
                Stage(fraction: 0.45, title: "Bumps and bridges", narration: "A rough patch rattles through the seat, then bridge joints go thump-thump, thump-thump under you.", sound: "travel_bump", haptic: "travel_bump", pan: -0.15),
                Stage(fraction: 0.6, title: "Halfway stop", narration: "Halfway. You pull in for a stretch, a drink and fresh air, then climb back in and roll on.", sound: "travel_stop", haptic: "travel_stop", pan: 0),
                Stage(fraction: 0.8, title: "Nearly there", narration: "Traffic lights, roundabouts, more speedbumps. The town is close now; you can feel the slowing and turning.", sound: "travel_speedbump", haptic: "travel_speedbump", pan: 0.15),
                Stage(fraction: 0.95, title: "Arriving", narration: "One last bump into the car park, engine off, seatbelt click. You unfold yourself out of the seat, stiff and happy.", sound: "travel_car_stop", haptic: "travel_stop", pan: 0),
            ], repeatSound: "travel_car_road", repeatHaptic: "travel_road",
               ambience: "amb_car", repeatInterval: 4.0,
               repeatSounds: ["travel_car_road", "travel_bump", "travel_car_road", "travel_speedbump"],
               repeatHaptics: ["travel_road", "travel_bump", "travel_road", "travel_speedbump"] )
        case "train":
            return DailyLife.Plan(kind: "travel_train", title: "Train ride to \(destination)", minutes: minutes, stages: [
                Stage(fraction: 0, title: "All aboard", narration: "You find your seat as the doors sigh shut. A whistle, a jolt, and the train leans into motion, clickety-clack building under the floor.", sound: "travel_train_start", haptic: "travel_train", pan: -0.2),
                Stage(fraction: 0.12, title: "Leaving the station", narration: "Points clatter under the wheels, the carriage sways side to side, and the town slides away behind you.", sound: "travel_train_rails", haptic: "travel_rails", pan: 0),
                Stage(fraction: 0.3, title: "Through the countryside", narration: "Clickety-clack, clickety-clack, a steady heartbeat through the seat. Level crossings ding past, bridges boom hollow underneath.", sound: "travel_train_rails", haptic: "travel_rails", pan: 0.2),
                Stage(fraction: 0.5, title: "Station stop", narration: "Brakes squeal gently, the train sighs to a stop, doors open and close, and off you sway again.", sound: "travel_train_stop", haptic: "travel_stop", pan: 0),
                Stage(fraction: 0.7, title: "Tunnels and cuttings", narration: "The sound closes in through a cutting, roars through a short tunnel, then opens out to birds and wind again.", sound: "travel_train_tunnel", haptic: "travel_train", pan: -0.15),
                Stage(fraction: 0.88, title: "Slowing down", narration: "The clickety-clack stretches out as you slow, points clatter, and the platform slides alongside.", sound: "travel_train_stop", haptic: "travel_rails", pan: 0.1),
                Stage(fraction: 0.97, title: "Arriving", narration: "A final gentle jolt, doors sigh open, and you step down onto the platform, legs still humming with the rails.", sound: "travel_train_stop", haptic: "travel_stop", pan: 0),
            ], repeatSound: "travel_train_rails", repeatHaptic: "travel_rails",
               ambience: "amb_train", repeatInterval: 3.5,
               repeatSounds: ["travel_train_rails", "travel_train_rails", "travel_bump"],
               repeatHaptics: ["travel_rails", "travel_rails", "travel_bump"] )
        case "ferry":
            return DailyLife.Plan(kind: "travel_ferry", title: "Ferry to \(destination)", minutes: minutes, stages: [
                Stage(fraction: 0, title: "Up the gangway", narration: "The ferry horn sounds as you walk up the gangway. The deck hums under your feet and gulls wheel overhead.", sound: "ferry_horn", haptic: "travel_ferry", pan: -0.2),
                Stage(fraction: 0.08, title: "Casting off", narration: "Ropes splash, the engines deepen, and the wharf slides away. The whole ship leans gently into the turn.", sound: "travel_ferry_leave", haptic: "travel_ferry", pan: 0),
                Stage(fraction: 0.25, title: "Out on \(strait)", narration: "Waves slap the hull in a slow rhythm. You rise, you settle, you rise again. Sea air and diesel and salt.", sound: "travel_ferry_waves", haptic: "travel_waves", pan: 0.2),
                Stage(fraction: 0.45, title: "Dolphins", narration: "A pod of dolphins races beside the bow, and everyone crowds the rail. The ship rolls gently through their playground.", sound: "travel_ferry_waves", haptic: "travel_waves", pan: -0.2),
                Stage(fraction: 0.62, title: "Halfway across", narration: "Halfway. A cup of tea in the lounge, the deck humming through your shoes, the coast a rumour behind you.", sound: "travel_ferry_lounge", haptic: "travel_ferry", pan: 0),
                Stage(fraction: 0.82, title: "Land ahead", narration: "The far coast grows. The engines ease, the roll calms, and gulls come out to meet you.", sound: "travel_ferry_waves", haptic: "travel_waves", pan: 0.15),
                Stage(fraction: 0.96, title: "Berthing", narration: "A deep horn, a gentle bump against the wharf, ropes and gangway. You walk ashore with sea legs.", sound: "ferry_horn", haptic: "travel_stop", pan: 0),
            ], repeatSound: "travel_ferry_waves", repeatHaptic: "travel_waves",
               ambience: "amb_ferry", repeatInterval: 5.0,
               repeatSounds: ["travel_ferry_waves", "travel_ferry_lounge", "travel_ferry_waves"],
               repeatHaptics: ["travel_waves", "travel_ferry", "travel_waves"] )
        case "flight":
            return DailyLife.Plan(kind: "travel_flight", title: "Flight to \(destination)", minutes: minutes, stages: [
                Stage(fraction: 0, title: "Boarding", narration: "You board the small plane, find your seat, seatbelt click. The cabin smells of coffee and adventure.", sound: "travel_flight_board", haptic: "travel_flight", pan: -0.2),
                Stage(fraction: 0.1, title: "Taxi and take-off", narration: "Bumps along the taxiway, a turn, then the engines roar and the ground falls away. Your stomach stays behind for a moment, then catches up.", sound: "plane_ride", haptic: "travel_takeoff", pan: 0),
                Stage(fraction: 0.3, title: "Climbing", narration: "Ears pop as you climb through a layer of cloud, bumpy for a minute, then smooth and bright above it all.", sound: "travel_flight_cabin", haptic: "travel_turbulence", pan: 0.2),
                Stage(fraction: 0.55, title: "Cruising", narration: "Mountains, rivers and coastline slide past below. Aotearoa looks beautiful from up here. The cabin hums a steady lullaby.", sound: "travel_flight_cabin", haptic: "travel_flight", pan: 0),
                Stage(fraction: 0.75, title: "A little turbulence", narration: "A patch of bumpy air rattles the cups and your seat. The pilot sounds cheerful about it, so you are too.", sound: "travel_flight_cabin", haptic: "travel_turbulence", pan: -0.15),
                Stage(fraction: 0.9, title: "Descending", narration: "Ears pop again on the way down. The ground grows details: roads, roofs, a river shining.", sound: "travel_flight_cabin", haptic: "travel_flight", pan: 0.1),
                Stage(fraction: 0.97, title: "Touchdown", narration: "A gentle thump, tyres chirp, brakes hum, and you taxi in with that landed grin.", sound: "travel_flight_land", haptic: "travel_landing", pan: 0),
            ], repeatSound: "travel_flight_cabin", repeatHaptic: "travel_flight",
               ambience: "amb_flight", repeatInterval: 5.0,
               repeatSounds: ["travel_flight_cabin", "travel_flight_cabin", "travel_bump"],
               repeatHaptics: ["travel_flight", "travel_turbulence", "travel_flight"] )
        default: // bus / intercity coach
            return DailyLife.Plan(kind: "travel_bus", title: "Coach ride to \(destination)", minutes: minutes, stages: [
                Stage(fraction: 0, title: "Climbing aboard", narration: "You climb the coach steps, find a window seat, and settle in. The door sighs shut and the big engine rumbles up through the floor.", sound: "travel_bus_start", haptic: "travel_bus", pan: -0.2),
                Stage(fraction: 0.08, title: "Out of town", narration: "Speedbumps lift and settle the whole coach, one, two, three, then the road opens and the town falls behind.", sound: "travel_speedbump", haptic: "travel_speedbump", pan: 0),
                Stage(fraction: 0.25, title: "Farmland and bush", narration: "The coach winds through farmland and bush. Patches and cracks thump under the wheels; your Joyomon peer out of the window.", sound: "bus_ride", haptic: "travel_road", pan: 0.2),
                Stage(fraction: 0.42, title: "A rough stretch", narration: "A rough patch of road rattles the luggage racks and bounces you in your seat. Everyone laughs at the biggest bump.", sound: "travel_bump", haptic: "travel_bump", pan: -0.15),
                Stage(fraction: 0.58, title: "Rest stop", narration: "The coach pulls in for a rest stop: stretch, toilet, a pie if you're lucky. Then the driver calls everyone back aboard.", sound: "travel_stop", haptic: "travel_stop", pan: 0),
                Stage(fraction: 0.78, title: "Rolling on", narration: "Bridge joints thump-thump under you, the road hums, and you doze a little with your head against the cool window.", sound: "bus_ride", haptic: "travel_road", pan: 0.15),
                Stage(fraction: 0.94, title: "Arriving", narration: "Traffic lights, roundabouts, one last speedbump, and the coach sighs to a stop. You climb down, stiff-legged and pleased.", sound: "travel_bus_stop", haptic: "travel_stop", pan: 0),
            ], repeatSound: "bus_ride", repeatHaptic: "travel_road",
               ambience: "amb_bus", repeatInterval: 4.0,
               repeatSounds: ["bus_ride", "travel_bump", "bus_ride", "travel_speedbump"],
               repeatHaptics: ["travel_road", "travel_bump", "travel_road", "travel_speedbump"] )
        }
    }

    // MARK: daily activities

    public static func wardrobePlan(outfit: String) -> DailyLife.Plan {
        DailyLife.Plan(kind: "wardrobe", title: "Getting changed", minutes: 5, stages: [
            Stage(fraction: 0, title: "Off with the old", narration: "You pull off your old clothes and drop them in the wash basket. Brr, chilly for a moment.", sound: "clothes", haptic: "towel", pan: -0.2),
            Stage(fraction: 0.4, title: "On with the new", narration: "You wriggle into \(outfit), one leg, one arm at a time, everything the right way round.", sound: "clothes", haptic: "towel", pan: 0.15),
            Stage(fraction: 0.8, title: "Finishing touches", narration: "Zip up, buttons done, a quick smooth-down. Looking sharp.", sound: "zip", haptic: "pat", pan: 0),
        ], repeatSound: "clothes", repeatHaptic: "towel", repeatInterval: 2.5)
    }

    public static func sleepPlan(full: Bool, minutes: Int) -> DailyLife.Plan {
        DailyLife.Plan(kind: full ? "sleep" : "nap",
                       title: full ? "Sleeping until morning" : "Having a nap",
                       minutes: minutes, stages: [
            Stage(fraction: 0, title: "Snuggling down", narration: full ? "You snuggle under the covers, find the cool side of the pillow, and let the day go." : "You lie down, pull the blanket up, and close your eyes for a while.", sound: "bed_lie", haptic: "sleep", pan: -0.15),
            Stage(fraction: 0.2, title: "Drifting off", narration: "Breathing slows. The house ticks and settles around you. Zzz...", sound: "sleep_breath", haptic: "sleep", pan: 0),
            Stage(fraction: 0.5, title: "Deep sleep", narration: "Deep, dreamy sleep. Your Joyomon are curled up nearby, dreaming their own small dreams.", sound: "sleep_breath", haptic: "sleep", pan: 0.1),
            Stage(fraction: 0.85, title: "Nearly morning", narration: full ? "Birds start up outside. Light creeps round the curtains. Nearly time." : "You surface slowly, warm and a bit fuzzy.", sound: full ? "morning_birds" : "sleep_breath", haptic: "sleep", pan: 0),
        ], repeatSound: "sleep_breath", repeatHaptic: "sleep",
           ambience: "amb_sleep", repeatInterval: 6.0)
    }


    // MARK: toilet body behaviour (Charlie, 2026-12-27)
    //
    // Urination is a short visit: two minutes, three at most when the
    // bladder is properly full. Defecation is never rushed into the
    // old generic five/eight minutes: ten minutes when the body is
    // cooperating, up to fifteen when it is dry, firm, slow or
    // cramping in waves. Urinating during a defecation visit happens
    // inside that same sitting, so the total stays 10-15, not 13-18.
    public static func urinationMinutes(bladder: Double = 30) -> Int {
        bladder <= 40 ? 3 : 2
    }
    public static func defecationMinutes(thirst: Double = 75,
                                         hunger: Double = 75,
                                         sicknessID: String = "") -> Int {
        if sicknessID.lowercased() == "gastro" { return 15 }
        if thirst < 25 { return 14 }          // dry body, firm stool, slow going
        if thirst < 45 || hunger < 25 { return 12 }
        return 10
    }
    public static func toiletBehaviourWords(minutes: Int, sicknessID: String = "") -> String {
        if sicknessID.lowercased() == "gastro" {
            return "your body is cramping in waves, so this takes the full \(minutes) minutes"
        }
        switch minutes {
        case 10: return "your body cooperates, so this takes about 10 minutes"
        case 12: return "your body is a bit slow today, so this takes about 12 minutes"
        case 14: return "your body is dry and the stool is firm, so this takes about 14 minutes"
        default: return "your body needs its full \(minutes) minutes"
        }
    }

    /// Charlie's own toilet visit, named honestly: urination,
    /// defecation, both in one sitting, or sitting and not needing to
    /// go after all. Every stage says what the body is actually doing.
    public static func toiletPlan(kind: String = "urination",
                                  bladder: Double = 30,
                                  thirst: Double = 75,
                                  hunger: Double = 75,
                                  sicknessID: String = "") -> DailyLife.Plan {
        switch kind {
        case "defecation", "both":
            let minutes = defecationMinutes(thirst: thirst, hunger: hunger,
                                            sicknessID: sicknessID)
            let behaviour = toiletBehaviourWords(minutes: minutes, sicknessID: sicknessID)
            let wee = kind == "both"
                ? " Your bladder lets go first, a strong stream drumming into the water, then the pressure moves lower."
                : ""
            return DailyLife.Plan(kind: "toilet_defecation",
                                  title: "Defecating, about \(minutes) minutes",
                                  minutes: minutes, stages: [
                Stage(fraction: 0, title: "Privacy and clothing",
                      narration: "You lock the door, lower your clothing, and sit. The seat is cool against your skin, feet flat, elbows on knees. \(behaviour.capitalizedFirst).\(wee)",
                      sound: "toilet_seat", haptic: "towel", pan: -0.15),
                Stage(fraction: 0.22, title: "Bowel waves building",
                      narration: "Pressure builds low in your belly. Your bowel moves in slow waves, wind escapes warm and shameless, and your body tells you plainly that stool is on its way.",
                      sound: "tap_short", haptic: "water", pan: 0.1),
                Stage(fraction: 0.45, title: "Defecating",
                      narration: "You bear down gently, breathe out, and the stool passes in firm pieces that plop into the water one after another. Earthy smell rises around you, your belly cramps, eases, then cramps again for the next piece.",
                      sound: "flush", haptic: "flush", pan: 0),
                Stage(fraction: 0.7, title: "Last pieces and relief",
                      narration: "A final push, a last soft piece, then the pressure is gone. Your belly feels hollow and light, your shoulders drop, and relief spreads through your whole body.",
                      sound: "tap_short", haptic: "water", pan: -0.1),
                Stage(fraction: 0.86, title: "Wiping clean",
                      narration: "You fold the paper, wipe front to back, check the paper, fold again and wipe until it comes away clean. Clothing back up, everything settled where it belongs.",
                      sound: "towel", haptic: "towel", pan: 0.15),
                Stage(fraction: 0.95, title: "Flush and handwash",
                      narration: "You flush and hear the bowl empty and refill. Then soap, twenty seconds of scrubbing between every finger, rinse, and dry hands on the towel.",
                      sound: "hand_wash", haptic: "water", pan: 0),
            ], repeatSound: "tap_short", repeatHaptic: "water", repeatInterval: 4.0)
        case "none":
            return DailyLife.Plan(kind: "toilet_none",
                                  title: "Sitting, then not needing to go",
                                  minutes: 1, stages: [
                Stage(fraction: 0, title: "Sitting and waiting",
                      narration: "You sit, relax, and wait. Your bladder stays quiet and your bowel sends no signal at all. False alarm.",
                      sound: "toilet_seat", haptic: "towel", pan: -0.1),
                Stage(fraction: 0.7, title: "Giving up gracefully",
                      narration: "Nothing is coming. Clothing back up, a quick handwash anyway, and out you go, dignity intact.",
                      sound: "hand_wash", haptic: "water", pan: 0.1),
            ], repeatSound: "tap_short", repeatHaptic: "water", repeatInterval: 2.0)
        default: // urination, three minutes maximum
            let minutes = urinationMinutes(bladder: bladder)
            return DailyLife.Plan(kind: "toilet_urination",
                                  title: "Urinating, about \(minutes) minutes",
                                  minutes: minutes, stages: [
                Stage(fraction: 0, title: "Privacy and clothing",
                      narration: "You lock the door, lower your clothing, and sit. The seat is cool, your bladder is pressing hard, and there is no point pretending otherwise.",
                      sound: "toilet_seat", haptic: "towel", pan: -0.15),
                Stage(fraction: 0.3, title: "Urinating",
                      narration: "You relax and the urine streams out in a strong, drumming flow, splashing into the water below. The pressure in your belly melts away second by second.",
                      sound: "tap_short", haptic: "water", pan: 0.1),
                Stage(fraction: 0.62, title: "Stream tapering",
                      narration: "The stream weakens to a trickle, stops, then squeezes out a few last drops. Your bladder is empty and your whole body unclenches.",
                      sound: "tap_short", haptic: "water", pan: -0.05),
                Stage(fraction: 0.82, title: "Wipe, flush, wash",
                      narration: "A quick wipe with folded paper, clothing back up, flush whooshing the bowl clear, then soap and twenty seconds of hand scrubbing, rinse and dry.",
                      sound: "flush", haptic: "flush", pan: 0.15),
            ], repeatSound: "tap_short", repeatHaptic: "water", repeatInterval: 2.0)
        }
    }

    public static func carePlan(action: String, name: String,
                                hunger: Double = 80, thirst: Double = 80) -> DailyLife.Plan {
        switch action {
        case "feed":
            return DailyLife.Plan(kind: "care_feed", title: "Feeding \(name)", minutes: 10, stages: [
                Stage(fraction: 0, title: "Dinner is served", narration: "You put \(name)'s food down. Sniff, sniff, then enthusiastic eating.", sound: "feed_munch", haptic: "eat", pan: -0.15),
                Stage(fraction: 0.5, title: "Munching away", narration: "\(name) munches happily, tail going, entirely focused on dinner.", sound: "feed_munch", haptic: "eat", pan: 0.15),
                Stage(fraction: 0.9, title: "All gone", narration: "The bowl is licked clean. \(name) looks up at you, just in case.", sound: "bowl_lap", haptic: "pat", pan: 0),
            ], repeatSound: "feed_munch", repeatHaptic: "eat", repeatInterval: 2.5)
        case "water":
            return DailyLife.Plan(kind: "care_water", title: "Water for \(name)", minutes: 3, stages: [
                Stage(fraction: 0, title: "Fresh water", narration: "You fill the bowl with fresh water and set it down. \(name) comes straight over.", sound: "tap_short", haptic: "water", pan: -0.15),
                Stage(fraction: 0.45, title: "Lap, lap, lap", narration: "\(name) drinks and drinks, ears twitching with every lap.", sound: "bowl_lap", haptic: "water", pan: 0.1),
                Stage(fraction: 0.9, title: "Thirst quenched", narration: "A last lap, a shake of the head, droplets everywhere. Much better.", sound: "bowl_lap", haptic: "pat", pan: 0),
            ], repeatSound: "bowl_lap", repeatHaptic: "water", repeatInterval: 2.5)
        case "groom":
            return DailyLife.Plan(kind: "care_groom", title: "Grooming \(name)", minutes: 15, stages: [
                Stage(fraction: 0, title: "Brush out", narration: "You get the brush out. \(name) leans in before you've even started.", sound: "groom_brush", haptic: "brush", pan: -0.15),
                Stage(fraction: 0.4, title: "Brushing", narration: "Long gentle strokes. Loose fluff drifts away and \(name) melts a little.", sound: "groom_brush", haptic: "brush", pan: 0.15),
                Stage(fraction: 0.8, title: "Smart as paint", narration: "A final polish behind the ears. \(name) looks very smart indeed.", sound: "groom_brush", haptic: "pat", pan: 0),
            ], repeatSound: "groom_brush", repeatHaptic: "brush", repeatInterval: 2.5)
        case "bathe":
            return DailyLife.Plan(kind: "care_bathe", title: "Bathing \(name)", minutes: 20, stages: [
                Stage(fraction: 0, title: "Warm water", narration: "You run warm water and lift \(name) in. Splashes everywhere, mostly on you.", sound: "bathe_splash", haptic: "water", pan: -0.2),
                Stage(fraction: 0.4, title: "Scrub-a-dub", narration: "Gentle scrubbing, bubbles up to \(name)'s chin. The splashing gets theatrical.", sound: "scrub", haptic: "scrub", pan: 0.15),
                Stage(fraction: 0.75, title: "Rinse and towel", narration: "You rinse away the bubbles and wrap \(name) in a fluffy towel. One big shake, then dignity restored.", sound: "rinse", haptic: "towel", pan: 0),
            ], repeatSound: "bathe_splash", repeatHaptic: "water", repeatInterval: 3.0)
        case "play":
            return DailyLife.Plan(kind: "care_play", title: "Playing with \(name)", minutes: 15, stages: [
                Stage(fraction: 0, title: "Ready?", narration: "You hold up the flax ball. \(name) crouches, wiggling, eyes locked on.", sound: "toy_toss", haptic: "pat", pan: -0.2),
                Stage(fraction: 0.35, title: "Chase!", narration: "You toss it and \(name) chases it down, again and again, skidding round corners.", sound: "toy_toss", haptic: "eat", pan: 0.2),
                Stage(fraction: 0.75, title: "Tug and tumble", narration: "A friendly tug-of-war, a tumble, and \(name) flops down panting and pleased.", sound: "happy_chirp", haptic: "pat", pan: 0),
            ], repeatSound: "toy_toss", repeatHaptic: "pat", repeatInterval: 3.0)
        case "rest":
            return DailyLife.Plan(kind: "care_rest", title: "\(name) resting", minutes: 30, stages: [
                Stage(fraction: 0, title: "Curling up", narration: "\(name) turns round twice and curls up in a warm spot.", sound: "bed_lie", haptic: "sleep", pan: -0.1),
                Stage(fraction: 0.4, title: "Fast asleep", narration: "Soft snoring. One paw twitches, chasing dream-butterflies.", sound: "sleep_breath", haptic: "sleep", pan: 0.1),
                Stage(fraction: 0.9, title: "Waking up", narration: "\(name) stretches long, yawns wide, and wakes up refreshed.", sound: "happy_chirp", haptic: "pat", pan: 0),
            ], repeatSound: "sleep_breath", repeatHaptic: "sleep",
               ambience: "amb_sleep", repeatInterval: 5.0)
        case "toilet":
            // Defecation, 10-15 minutes by body behaviour: a dry,
            // thirsty Joyomon passes firm droppings slowly; a
            // well-watered one is done at the quick end. Never the
            // old rushed eight minutes.
            let minutes = defecationMinutes(thirst: thirst, hunger: hunger)
            return DailyLife.Plan(kind: "care_toilet",
                                  title: "Toilet break for \(name), about \(minutes) minutes",
                                  minutes: minutes, stages: [
                Stage(fraction: 0, title: "Finding the spot", narration: "You lead \(name) to a suitable private spot and wait without rushing. \(name)'s body will take about \(minutes) minutes over this, and that is exactly how long it gets.", sound: "pat", haptic: "grass_rustle", pan: -0.15),
                Stage(fraction: 0.25, title: "Settling to go", narration: "\(name) circles, sniffs, squats, stands, circles again, then settles into position, tail clear, belly working, concentrating hard.", sound: "pat", haptic: "grass_rustle", pan: 0.1),
                Stage(fraction: 0.5, title: "Defecating", narration: "\(name) urinates first in a pattering stream, then bears down. Droppings pass in pieces with soft thuds, earthy smell rising, while you look away and praise quietly.", sound: "pat", haptic: "grass_rustle", pan: 0),
                Stage(fraction: 0.72, title: "Last pieces and relief", narration: "A last strain, a last piece, a whole-body shudder of relief. \(name) scratches the ground, shakes, and looks enormously pleased with life.", sound: "happy_chirp", haptic: "pat", pan: -0.1),
                Stage(fraction: 0.88, title: "Cleaning up", narration: "You bag or scoop every dropping, check \(name) is clean underneath, knot and bin the bag, then wash your hands with soap, counting to twenty.", sound: "hand_wash", haptic: "water", pan: 0.15),
            ], repeatSound: "pat", repeatHaptic: "grass_rustle", repeatInterval: 3.0)
        default: // pat
            return DailyLife.Plan(kind: "care_pat", title: "Patting \(name)", minutes: 3, stages: [
                Stage(fraction: 0, title: "A gentle pat", narration: "You give \(name) a gentle pat. \(name) leans into your hand.", sound: "pat", haptic: "pat", pan: -0.1),
                Stage(fraction: 0.55, title: "Nuzzle", narration: "\(name) nuzzles your hand and sighs happily. You're very close.", sound: "happy_chirp", haptic: "pat", pan: 0.1),
            ], repeatSound: "pat", repeatHaptic: "pat", repeatInterval: 2.0)
        }
    }

    /// The bit after choosing each bathroom step: the activity itself
    /// taking its real minutes, sounded and felt.
    public static func activityPlan(id: String) -> DailyLife.Plan {
        switch id {
        case "toilet":
            return toiletPlan(kind: "urination", bladder: 30)
        case "teeth":
            return DailyLife.Plan(kind: "teeth", title: "Brushing your teeth", minutes: 3, stages: [
                Stage(fraction: 0, title: "Top teeth", narration: "Gentle little circles, front and back, minty foam building.", sound: "brush_teeth", haptic: "brush", pan: -0.15),
                Stage(fraction: 0.45, title: "Bottom teeth", narration: "Round and round the bottom ones, don't forget the back.", sound: "brush_teeth", haptic: "brush", pan: 0.15),
                Stage(fraction: 0.85, title: "Rinse", narration: "You rinse with cold water and spit. Minty fresh, smooth teeth.", sound: "tap_short", haptic: "water", pan: 0),
            ], repeatSound: "brush_teeth", repeatHaptic: "brush", repeatInterval: 2.0)
        case "face":
            return DailyLife.Plan(kind: "face", title: "Washing your face", minutes: 2, stages: [
                Stage(fraction: 0, title: "Warm water", narration: "Warm water fills your hands over the basin.", sound: "tap_short", haptic: "water", pan: -0.1),
                Stage(fraction: 0.5, title: "Splash!", narration: "Splash! That wakes you right up, drips down your chin.", sound: "face_splash", haptic: "water", pan: 0.1),
                Stage(fraction: 0.85, title: "Pat dry", narration: "You pat your face dry with a soft towel, fresh-faced.", sound: "towel", haptic: "towel", pan: 0),
            ], repeatSound: "face_splash", repeatHaptic: "water", repeatInterval: 2.0)
        default: // hands
            return DailyLife.Plan(kind: "hands", title: "Washing your hands", minutes: 1, stages: [
                Stage(fraction: 0, title: "Soap and scrub", narration: "You scrub your hands with soap for twenty seconds, between every finger.", sound: "hand_wash", haptic: "water", pan: -0.1),
                Stage(fraction: 0.7, title: "Rinse and dry", narration: "Rinse away the bubbles, dry on the towel. Clean hands.", sound: "towel", haptic: "towel", pan: 0.1),
            ], repeatSound: "hand_wash", repeatHaptic: "water", repeatInterval: 2.0)
        }
    }

    public static func clinicHealPlan(teamCount: Int) -> DailyLife.Plan {
        DailyLife.Plan(kind: "clinic_heal", title: "Clinic healing", minutes: 5 + 5 * max(1, teamCount), stages: [
            Stage(fraction: 0, title: "Handing them over", narration: "Nurse Ana takes your \(teamCount == 1 ? "Joyomon" : "\(teamCount) Joyomon") through to the healing room. You hear the soft hum of the machine start up.", sound: "clinic_counter", haptic: "heal", pan: -0.15),
            Stage(fraction: 0.35, title: "Healing", narration: "Warm light, gentle chimes, and the occasional happy squeak from the back room.", sound: "heal_hp", haptic: "heal", pan: 0.15),
            Stage(fraction: 0.75, title: "Nearly done", narration: "The machine winds down. Paws patter, someone shakes themselves all over.", sound: "happy_chirp", haptic: "pat", pan: 0),
        ], repeatSound: "heal_hp", repeatHaptic: "heal",
           ambience: "amb_clinic", repeatInterval: 3.5)
    }

    /// Ship-empty travel and sleep sound slots. Charlie's own files
    /// replace the generated physical models one for one.
    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "amb_bus", desc: "Inside the intercity coach: engine, road and luggage racks. Generated unless you supply amb_bus.wav", loops: true, ext: "wav"),
        SoundRow(key: "amb_car", desc: "Inside a car on the open road. Generated unless you supply amb_car.wav", loops: true, ext: "wav"),
        SoundRow(key: "amb_train", desc: "Inside a train carriage, clickety-clack and sway. Generated unless you supply amb_train.wav", loops: true, ext: "wav"),
        SoundRow(key: "amb_ferry", desc: "On the ferry: engines, waves and gulls. Generated unless you supply amb_ferry.wav", loops: true, ext: "wav"),
        SoundRow(key: "amb_flight", desc: "Inside a plane cabin. Generated unless you supply amb_flight.wav", loops: true, ext: "wav"),
        SoundRow(key: "amb_sleep", desc: "Quiet bedroom at night. Generated unless you supply amb_sleep.wav", loops: true, ext: "wav"),
        SoundRow(key: "amb_clinic", desc: "Joyomon Clinic healing room. Generated unless you supply amb_clinic.wav", loops: true, ext: "wav"),
        SoundRow(key: "travel_bus_start", desc: "Coach door sighs shut, engine rumbles up. Generated unless you supply travel_bus_start.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_bus_stop", desc: "Coach brakes sigh to a stop. Generated unless you supply travel_bus_stop.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_car_start", desc: "Car doors thud, seatbelt click, engine wakes. Generated unless you supply travel_car_start.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_car_road", desc: "Tyres humming on the open road. Generated unless you supply travel_car_road.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_car_stop", desc: "Car pulls in, engine off, seatbelt click. Generated unless you supply travel_car_stop.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_train_start", desc: "Train doors, whistle and first jolt. Generated unless you supply travel_train_start.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_train_rails", desc: "Clickety-clack over rail joints. Generated unless you supply travel_train_rails.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_train_stop", desc: "Train brakes squeal into a station. Generated unless you supply travel_train_stop.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_train_tunnel", desc: "Train roaring through a tunnel. Generated unless you supply travel_train_tunnel.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_ferry_leave", desc: "Ferry casting off, ropes and engines. Generated unless you supply travel_ferry_leave.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_ferry_waves", desc: "Waves slapping the ferry hull. Generated unless you supply travel_ferry_waves.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_ferry_lounge", desc: "Ferry lounge: cups, murmur and deck hum. Generated unless you supply travel_ferry_lounge.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_flight_board", desc: "Boarding a plane, seatbelt click. Generated unless you supply travel_flight_board.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_flight_cabin", desc: "Plane cabin hum and air. Generated unless you supply travel_flight_cabin.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_flight_land", desc: "Touchdown thump and tyre chirp. Generated unless you supply travel_flight_land.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_bump", desc: "A bump in the road through the seat. Generated unless you supply travel_bump.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_speedbump", desc: "Up and over a speedbump in a vehicle. Generated unless you supply travel_speedbump.wav", loops: false, ext: "wav"),
        SoundRow(key: "travel_stop", desc: "Pulling in for a rest stop. Generated unless you supply travel_stop.wav", loops: false, ext: "wav"),
        SoundRow(key: "sleep_breath", desc: "Slow sleeping breaths. Generated unless you supply sleep_breath.wav", loops: false, ext: "wav"),
    ]
}
