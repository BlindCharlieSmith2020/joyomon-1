// SPDX-License-Identifier: GPL-2.0-or-later
// 1.4.19: random sensations through the day. Joyomon Charlie's body reports
// in at unpredictable moments — dystonia, UTI feelings, hay fever, fatigue,
// hunger and plenty of ordinary or pleasant sensations too. Respectful and
// concrete at every description intensity, never a repeated label or tail,
// with care choices in How you're feeling and full opt-outs in Settings.
// This is fictional in-game narration, not medical advice.
import Foundation

public struct SensationCare: Equatable {
    public let id: String
    public let label: String
    public let minutes: Int
    public let reliefMinutes: Int
    public let needDeltas: [(String, Double)]
    public let text: String
    public static func == (a: SensationCare, b: SensationCare) -> Bool { a.id == b.id }
}

public struct DaySensation: Equatable {
    public let id: String
    public let name: String
    /// Dystonia / UTI family: separately switchable in Settings.
    public let condition: Bool
    public let weight: Double
    public let duration: ClosedRange<Int>      // game minutes
    public let gentle: String
    public let vivid: String
    public let graphic: [String]               // rotating concrete onsets
    public let ultraLayers: [String]           // next concrete layer
    public let extremeLayers: [String]         // sequence / after-effect layer
    public let easing: [String]
    public let careIDs: [String]
    public let onset: [(String, Double)]
    public let stepDrain: [(String, Double)]
    public let sound: String
    public let haptic: String
    public static func == (a: DaySensation, b: DaySensation) -> Bool { a.id == b.id }
}

public enum DaySensations {
    public static let careActions: [SensationCare] = [
        SensationCare(id: "rest_sit", label: "Sit or lie down and rest for 20 minutes", minutes: 20, reliefMinutes: 55,
                      needDeltas: [("energy", 10), ("mood", 5)],
                      text: "You find a seat, lower yourself down carefully, let your shoulders drop and breathe out slowly while the world carries on around you."),
        SensationCare(id: "shift_stretch", label: "Shift position and gently stretch for 10 minutes", minutes: 10, reliefMinutes: 45,
                      needDeltas: [("energy", 3), ("mood", 5)],
                      text: "You shift your weight, uncurl what has curled, roll your shoulders, flex your fingers and toes, and give tight muscles a different job to do."),
        SensationCare(id: "warm_drink", label: "Have a warm drink slowly", minutes: 15, reliefMinutes: 40,
                      needDeltas: [("thirst", 28), ("mood", 6), ("bladder", -6)],
                      text: "Warmth spreads from the cup into your hands, steam touches your face, and each slow sip settles a little further down."),
        SensationCare(id: "cool_drink", label: "Drink cool water", minutes: 8, reliefMinutes: 40,
                      needDeltas: [("thirst", 35), ("mood", 4), ("bladder", -8)],
                      text: "Cool water fills your mouth, slides down your throat and lands cold and welcome in your stomach."),
        SensationCare(id: "toilet", label: "Find a toilet and take your time", minutes: 12, reliefMinutes: 70,
                      needDeltas: [("bladder", 55), ("mood", 8), ("hygiene", 4)],
                      text: "Privacy, a locked door, clothing lowered, sitting down and no rushing your body at all. Relief is allowed to take its own time."),
        SensationCare(id: "snack", label: "Eat a snack slowly", minutes: 15, reliefMinutes: 55,
                      needDeltas: [("hunger", 32), ("energy", 7), ("mood", 6)],
                      text: "You eat slowly enough to taste it: first bite, chew, swallow, stomach receiving the news with grateful gurgles."),
        SensationCare(id: "fresh_air", label: "Fresh air, shade and a quiet sit", minutes: 20, reliefMinutes: 50,
                      needDeltas: [("mood", 10), ("energy", 4)],
                      text: "Air moves across your face, shade cools your skin, and ordinary sounds — birds, traffic, somebody laughing far off — put the day back in proportion."),
        SensationCare(id: "wash_face", label: "Wash your face and hands", minutes: 10, reliefMinutes: 50,
                      needDeltas: [("hygiene", 18), ("mood", 6), ("energy", 4)],
                      text: "Water over your hands, then your face: cool on hot skin, soap between every finger, a towel patting you dry and human again."),
        SensationCare(id: "quiet_dark", label: "Quiet, dim rest for 30 minutes", minutes: 30, reliefMinutes: 75,
                      needDeltas: [("energy", 16), ("mood", 7)],
                      text: "You find the quietest, dimmest corner you can, close your eyes and let sounds shrink to a soft distance."),
        SensationCare(id: "support", label: "Text someone kind and ask for company", minutes: 10, reliefMinutes: 45,
                      needDeltas: [("mood", 14), ("energy", 3)],
                      text: "You send an honest text. The reply comes back warm and ordinary, and being known about makes the sensation smaller."),
        SensationCare(id: "doctor", label: "Choose an in-game doctor or clinic service", minutes: 20, reliefMinutes: 90,
                      needDeltas: [("mood", 8), ("energy", 4)],
                      text: "In the game, you choose a doctor or clinic service from Services and let Joyomon's people look after Joyomon Charlie for a while."),
        SensationCare(id: "wait", label: "Wait it out gently for 15 minutes", minutes: 15, reliefMinutes: 35,
                      needDeltas: [("mood", 3)],
                      text: "You do nothing heroic. You breathe, notice the sensation change by degrees, and let time do its slow work."),
    ]
    public static func care(_ id: String) -> SensationCare? { careActions.first { $0.id == id } }

    private static func s(_ id: String, _ name: String, condition: Bool = false, weight: Double = 1,
                          duration: ClosedRange<Int>, gentle: String, vivid: String,
                          graphic: [String], ultra: [String], extreme: [String], easing: [String],
                          care: [String], onset: [(String, Double)] = [], drain: [(String, Double)] = [],
                          sound: String = "Svc_sick_cough", haptic: String = "optislim_grimace") -> DaySensation {
        DaySensation(id: id, name: name, condition: condition, weight: weight, duration: duration,
                     gentle: gentle, vivid: vivid, graphic: graphic, ultraLayers: ultra,
                     extremeLayers: extreme, easing: easing, careIDs: care, onset: onset,
                     stepDrain: drain, sound: sound, haptic: haptic)
    }

    public static let all: [DaySensation] = [
        s("dystonia_leg_spasm", "a dystonia spasm in your right leg", condition: true, weight: 1.25, duration: 25...110,
          gentle: "Your right leg tightens with a dystonia spasm. You can pause and rest whenever you like.",
          vivid: "Dystonia grabs your right leg: calf and thigh tighten, toes curl, and each step needs negotiating.",
          graphic: ["Your right calf knots hard, toes clawing inside your shoe, thigh pulling like a rope being winched tighter with every step.",
                    "A dystonia spasm twists through your right leg, knee wanting to lock, foot turning in, muscles throbbing and stabbing in waves.",
                    "Your right leg stiffens from hip to heel, hamstring humming with strain, each stride landing heavier and less willing than the last."],
          ultra: ["Sweat prickles along your shin, the shoe feels a size too small around curled toes, and your cane takes more of your weight while the spasm pulses, eases a fraction, then grips again.",
                  "Pain travels in a hot line behind your knee, your sock twists against tight skin, and stopping lets you feel the muscle jump and flutter under your palm.",
                  "Your breathing shortens around the effort, hip and back join the argument, and the leg trembles each time you trust it with your weight."],
          extreme: ["First the toes curl, then the calf locks, then the thigh hauls the whole leg inward; you stand still, hand pressed to the knot, feeling it throb against your fingers until the worst wave spends itself.",
                    "The spasm builds in pulses — tighten, burn, release a breath, tighten harder — until your heel lifts of its own accord and you lean on your cane, waiting for the muscle to remember how to let go.",
                    "Every step becomes a negotiation: plant the cane, test the leg, feel the pull climb from foot to hip, shift your weight, and only then move, sweat cooling on your forehead between strides."],
          easing: ["The knot in your right leg loosens by degrees, toes uncurling inside your shoe, until walking feels like walking again.",
                   "Your right leg lets go in stages — calf softening, knee bending freely, foot landing flat — and relief makes you grin."],
          care: ["rest_sit", "shift_stretch", "warm_drink", "support", "wait"],
          onset: [("energy", -7), ("mood", -6)], drain: [("energy", -0.035), ("mood", -0.02)]),
        s("dystonia_hip_vice", "dystonia squeezing your hip", condition: true, weight: 1.1, duration: 30...130,
          gentle: "Dystonia is squeezing your hip and making walking harder. Rest is a good choice.",
          vivid: "Your hip feels caught in a slow vice, dystonia tightening with every stride.",
          graphic: ["Dystonia clamps your hip like a titanium vice, each step grinding pressure deep into the joint until your whole side aches.",
                    "Your hip and lower back lock together, muscles hauling sideways, so your stride shortens and your cane plants harder to keep you level.",
                    "A deep dystonic squeeze settles in your hip, throbbing with your heartbeat, turning standing still into work."],
          ultra: ["Heat builds under your waistband, sweat dampens your back, and shifting weight sends a bright ache from hip to ribs before it settles to a heavy throb.",
                  "Your glute and thigh join in, trembling with effort, while your free hand presses the sore place as if holding the joint together by kindness.",
                  "Breath catches at the top of each step, trousers pull against tight skin, and sitting makes the pressure change shape rather than vanish."],
          extreme: ["The vice turns one notch per stride: pressure, grind, throb, then a sharper stab as your weight lands, until you stop, lean, breathe and feel the muscles flutter without releasing.",
                    "Hip, back and thigh pull in three directions at once, your pelvis tilting, cane arm aching from compensating, sweat running between your shoulder blades.",
                    "You count steps between rests, each landing sending a deep pulse through the joint, each pause letting the squeeze ebb just enough to try the next few metres."],
          easing: ["The vice around your hip unwinds slowly, stride lengthening again, back and thigh remembering they are on your side.",
                   "Hip pressure drains away in waves until standing feels ordinary — which, today, feels wonderful."],
          care: ["rest_sit", "shift_stretch", "warm_drink", "support", "doctor"],
          onset: [("energy", -8), ("mood", -7)], drain: [("energy", -0.04), ("mood", -0.025)]),
        s("dystonia_hand_curl", "dystonia curling your hand", condition: true, weight: 0.9, duration: 20...90,
          gentle: "Your hand is curling with dystonia. You can rest it and stretch gently.",
          vivid: "Dystonia curls your fingers inward, making your grip awkward and sore.",
          graphic: ["Your fingers curl into a tight fist you did not ask for, nails pressing your palm, forearm burning with the effort of holding on.",
                    "Dystonia twists your wrist and hooks your fingers, so your cane grip feels clumsy and your knuckles ache.",
                    "Your hand cramps around nothing, thumb tucked hard across your palm, tendons standing out like cords."],
          ultra: ["Sweat makes your palm slippery inside the fist, each finger joint throbs, and prising them open one by one feels like untying wet knots.",
                  "The ache climbs from knuckles to elbow, your shoulder hikes up to help, and shaking the hand out only buys a few loose seconds.",
                  "Skin stretches tight over curled fingers, pulse thumps in your fingertips, and resting the hand flat becomes a small project."],
          extreme: ["Index finger hooks first, then the rest fold in sequence, wrist turning, forearm corded, until you brace the hand against your thigh and coax each finger straight against its will.",
                    "The curl tightens in pulses, nails denting your palm, grip failing then clamping, while your other hand massages the forearm in slow circles.",
                    "You set the cane down, press the fist open against a wall, feel tendons creak and tremble, and hold it there breathing until the spasm loses interest."],
          easing: ["Your fingers uncurl one by one, knuckles aching pleasantly, grip returning to its usual trustworthy self.",
                   "The hand opens, shakes itself loose, and flexes wide — five fingers, all reporting for duty again."],
          care: ["shift_stretch", "rest_sit", "warm_drink", "wait"],
          onset: [("mood", -5), ("energy", -4)], drain: [("mood", -0.015)]),
        s("dystonia_neck_shoulder", "dystonia pulling your neck and shoulder", condition: true, weight: 0.85, duration: 25...100,
          gentle: "Your neck and shoulder are tight with dystonia. A rest may help.",
          vivid: "Dystonia hauls one shoulder toward your ear and twists your neck stiff.",
          graphic: ["Your shoulder climbs toward your ear and stays there, neck muscles roping tight, head pulled stubbornly to one side.",
                    "Dystonia knots the muscles between neck and shoulder blade, sending a deep ache up into your jaw and down your arm.",
                    "Your upper back locks in a crooked brace, each turn of your head dragging against tight, burning muscle."],
          ultra: ["Heat and sweat gather under your collar, the knot pulses when you press it, and your ear and jaw ache from being pulled out of line.",
                  "Your arm feels heavy and tingly, shoulder blade grinding with each breath, while the other side works overtime to keep you level.",
                  "A headache brews behind one eye as neck muscles haul, release a fraction, then haul again."],
          extreme: ["The pull builds until your chin points where you did not aim it, shoulder burning, breath shallow, fingers digging into the knot to feel it jump and throb.",
                    "Neck, jaw and shoulder blade lock as one crooked unit; turning to listen becomes a whole-body turn, sweat cooling along your spine.",
                    "Spasm pulses travel from skull to shoulder tip, each wave leaving the muscles trembling and the ache deeper than before."],
          easing: ["Your shoulder drops back where it belongs, neck turning freely again, the knot melting into ordinary tiredness.",
                   "The pull releases in stages — jaw unclenching, shoulder lowering, head straightening — and the world lines up again."],
          care: ["rest_sit", "shift_stretch", "warm_drink", "quiet_dark", "support"],
          onset: [("energy", -6), ("mood", -6)], drain: [("energy", -0.025), ("mood", -0.02)]),
        s("uti_urgency", "UTI urgency", condition: true, weight: 1.15, duration: 45...180,
          gentle: "UTI feelings are making you need the toilet urgently and often. Toilets, water and rest are good in-game choices.",
          vivid: "UTI urgency keeps arriving like a fire alarm: sudden, insistent, and back again minutes after you go.",
          graphic: ["Your bladder screams for the toilet, you go, and ten minutes later it screams again, pressure building low in your belly with barely anything to show for it.",
                    "Urgency hits in waves that stop you mid-stride, thighs pressed together, belly tight, planning your route entirely around the next toilet.",
                    "Every drink, every bump in the path, every thought of running water sends a fresh urgent signal from your bladder."],
          ultra: ["Pressure pulses low and hot in your pelvis, sweat prickles your forehead, and relief after going lasts only until the next wave gathers.",
                  "Your belly feels tender and full even when your bladder is nearly empty, and sitting down makes the urge spike all over again.",
                  "You shift from foot to foot, cane tapping impatiently, while urgency climbs from background nag to full emergency in seconds."],
          extreme: ["The wave arrives without warning: bladder clamping, belly aching, breath held, legs hurrying; afterwards only a trickle, a burn, and the knowledge it will demand again soon.",
                    "Urgency builds, crests, eases just enough to fool you, then returns stronger, so the whole day becomes toilet-to-toilet navigation.",
                    "Each trip ends with shaky relief and a tender, unsettled feeling low in your body, while thirst and caution argue about every sip."],
          easing: ["The urgent waves space out and soften, your bladder behaving like a reasonable organ again, and you stop mapping every toilet in town.",
                   "Urgency fades to an ordinary signal you can answer in your own time. Freedom tastes sweet."],
          care: ["toilet", "cool_drink", "rest_sit", "doctor", "support"],
          onset: [("bladder", -28), ("mood", -7), ("energy", -5)], drain: [("bladder", -0.09), ("mood", -0.025)]),
        s("uti_burning", "UTI burning and belly ache", condition: true, weight: 1.0, duration: 60...240,
          gentle: "UTI feelings are causing burning when you wee and a sore lower belly. Rest, water, toilets and an in-game doctor are choices.",
          vivid: "Weeing burns, your lower belly aches, and UTI feelings colour the whole day.",
          graphic: ["Each wee starts with a hot sting that makes you hiss through your teeth, ending in dribbles while your lower belly throbs.",
                    "Burning, urgency and a tender ache low in your pelvis travel together, so even sitting comfortably takes arranging.",
                    "Your bladder feels raw and cross, every trip to the toilet a small ordeal of sting, trickle and shaky relief."],
          ultra: ["Cold sweat beads while you wait for the stream, the burn peaks then fades to a raw tingle, and your belly stays tender to touch.",
                  "Thirst argues with dread: drinking helps you feel better and guarantees another burning trip, so each sip is a brave decision.",
                  "A dull ache sits behind your pubic bone, sharpening when you cough, laugh or step off a kerb."],
          extreme: ["You sit, breathe, relax — then the first drops burn like nettle juice, muscles clamping against it, stream stuttering while your toes curl on the cold floor.",
                    "Afterwards the raw feeling lingers, urgency already rebuilding, belly tender, body tired from bracing against its own plumbing.",
                    "The cycle repeats: pressure, hurry, burn, trickle, ache — until rest and time finally break its rhythm."],
          easing: ["The burn fades to a tingle, then to nothing, and an ordinary wee feels like a small celebration.",
                   "Your belly settles, urgency calms, and your body stops complaining about its plumbing."],
          care: ["toilet", "cool_drink", "rest_sit", "doctor", "support"],
          onset: [("bladder", -22), ("mood", -8), ("energy", -7)], drain: [("bladder", -0.06), ("energy", -0.03), ("mood", -0.025)]),
        s("hay_fever_burst", "a hay fever burst", weight: 1.0, duration: 30...120,
          gentle: "Hay fever is making you sneeze with itchy eyes.",
          vivid: "Pollen attacks: sneezing volleys, streaming eyes and a tickling nose.",
          graphic: ["Sneezes explode in volleys that rattle your ribs, eyes itch and stream, and your nose runs like a faulty tap.",
                    "Your face feels puffy and buzzy, sinuses humming with pressure, every breath tickling toward the next sneeze.",
                    "Itchy eyes, a dripping nose and a throat that tickles — hay fever has moved into your whole head."],
          ultra: ["The tickle builds deep behind your nose, retreats, then detonates; tears run down your cheeks and your upper lip stings from tissues.",
                  "One nostril blocks solid while the other drips, ears pop when you blow your nose, and your head throbs with pressure.",
                  "Sweat and tears mix on your face, sneezes leave your stomach muscles aching, and bright light makes your eyes water more."],
          extreme: ["Tickle, gasp, sneeze, sneeze, sneeze — ribs aching, eyes streaming, nose flooding — then a shaky breath before the next volley loads.",
                    "You blow your nose until your ears squeak, dab streaming eyes, and feel pollen tickle start again at the back of your throat.",
                    "Your whole face hums hot and swollen, sneezes arriving faster than tissues, until washing your face finally breaks the spell."],
          easing: ["The sneezing volleys space out, eyes drying, nose settling, and the air smells like air again.",
                   "Hay fever retreats, leaving only a tender nose and a pocketful of tissues as evidence."],
          care: ["wash_face", "cool_drink", "rest_sit", "fresh_air"],
          onset: [("mood", -5), ("energy", -4)], drain: [("mood", -0.015)], sound: "Svc_sick_sneeze"),
        s("fatigue_wave", "a wave of fatigue", weight: 1.1, duration: 40...160,
          gentle: "A wave of tiredness has arrived. Rest would be kind.",
          vivid: "Fatigue rolls over you: heavy eyelids, yawns and legs that want to sit down.",
          graphic: ["Tiredness floods your limbs, eyelids drooping, yawns stretching your jaw, brain running on treacle.",
                    "Your legs feel poured full of wet sand, shoulders slumping, every step costing more than the last.",
                    "Brain battery low: thoughts arrive slowly, sounds feel far away, and a chair looks like paradise."],
          ultra: ["Your eyes sting with tiredness, neck aches from holding your head up, and yawns come in chains that water your eyes.",
                  "Sweat cools on your back as energy drains, stomach hollow, mood dipping with every heavy step.",
                  "You blink slowly, cane taps dragging, and sitting down for a minute feels like a holiday."],
          extreme: ["Yawns stretch until your jaw clicks, eyelids sink mid-step, legs tremble with effort, and rest stops being a preference and becomes a plan.",
                    "Fatigue sits on your chest and behind your eyes, thoughts fogging, body begging horizontally while the day insists on vertical.",
                    "Each stride is negotiated with heavy limbs, breath sighing out, until a seat and closed eyes restore you by degrees."],
          easing: ["Energy seeps back, eyelids lifting, legs remembering their spring, thoughts clearing like morning fog.",
                   "The tired wave passes and you feel like yourself again, ready for the next stretch."],
          care: ["rest_sit", "quiet_dark", "snack", "cool_drink"],
          onset: [("energy", -14), ("mood", -5)], drain: [("energy", -0.05)], sound: "sleep_breath", haptic: "sleep"),
        s("hunger_pang", "hunger pangs", weight: 1.0, duration: 30...120,
          gentle: "Your tummy is rumbling. Some kai would help.",
          vivid: "Hunger gnaws and gurgles, and every food smell in town finds you.",
          graphic: ["Your stomach gurgles like a drain, cramps with emptiness, and dreams loudly of pies.",
                    "Hunger makes you shaky and snappy, belly hollow, mouth watering at imaginary chips.",
                    "Your tummy rumbles through conversations, acid churning, energy dipping with every gurgle."],
          ultra: ["Saliva floods at food smells, stomach folds on itself with audible complaints, and your head feels light.",
                  "Cold sweat and shakiness join the hollow ache, while your brain helpfully lists every dairy in Whangārei.",
                  "Each gurgle echoes in your ribs, hunger cramps squeeze and release, and patience runs thin."],
          extreme: ["Gurgle, cramp, watery mouth, shaky hands — hunger stages a full protest until the first bite silences it in stages.",
                    "Your stomach churns sour and empty, mood dropping, steps slowing, every café smell a delicious torment.",
                    "The hollow ache pulses with your heartbeat, and thinking about anything except kai becomes advanced mathematics."],
          easing: ["Hunger settles into background, stomach quiet, energy and patience returning together.",
                   "Your tummy stops its commentary and the day feels manageable again."],
          care: ["snack", "warm_drink", "rest_sit"],
          onset: [("hunger", -16), ("mood", -5), ("energy", -5)], drain: [("hunger", -0.05)], sound: "chew", haptic: "eat"),
        s("thirst_dry", "a dry, thirsty mouth", weight: 0.95, duration: 25...100,
          gentle: "Your mouth is dry. A drink would help.",
          vivid: "Thirst coats your mouth and throat, and water sounds wonderful.",
          graphic: ["Your tongue sticks to the roof of your mouth, lips dry and cracking, throat scratchy with every swallow.",
                    "Thirst makes your head ache dully, saliva thick, and every tap sound like music.",
                    "Your mouth tastes of dust, breath hot, body quietly demanding water in capital letters."],
          ultra: ["Swallowing takes effort, your voice croaks, and sweat drying salt-tight on your skin reminds you what you are losing.",
                  "A headache pulses behind your eyes while your stomach sloshes emptily, craving cold water.",
                  "Lips sting, tongue feels swollen, and thinking about L and P makes your mouth water painfully."],
          extreme: ["Dry mouth, thick saliva, scratchy throat, dull headache — thirst layers itself until the first cold gulp feels like rain.",
                    "You lick cracked lips, swallow with a click, and feel energy drain with every hot breath.",
                    "Your body keeps score in headaches and heaviness until water finally answers every complaint at once."],
          easing: ["Your mouth feels human again, throat soothed, headache fading as hydration returns.",
                   "Thirst retreats and your voice, head and energy all come back online."],
          care: ["cool_drink", "warm_drink", "fresh_air"],
          onset: [("thirst", -18), ("energy", -5)], drain: [("thirst", -0.05)], sound: "gulp", haptic: "water"),
        s("headache_pressure", "a headache", weight: 0.8, duration: 40...150,
          gentle: "You have a headache. Quiet and rest may help.",
          vivid: "Pressure builds behind your eyes and ordinary sounds feel too loud.",
          graphic: ["Pain pulses behind your eyes with every heartbeat, neck tight, stomach queasy at strong smells.",
                    "Your head throbs in a band from temple to temple, light stabbing, jaw clenched.",
                    "A dull hammering settles in your skull, making concentration feel like wading through mud."],
          ultra: ["Each step jolts the ache, ears ring faintly, and sweat prickles your scalp while nausea rolls in waves.",
                  "Your neck and shoulders lock into ropes, eyes aching, and quiet darkness sounds like luxury.",
                  "Heartbeat thuds in your temples, mouth dry, body begging for stillness."],
          extreme: ["Throb, throb, throb — light needles, sounds clang, nausea rises when you move, until dim quiet slowly turns the volume down.",
                    "Pain spikes with every kerb and cough, jaw aching from clenching, breath shallow against the pressure.",
                    "Your whole head feels too full, pulse hammering, thoughts scattering until rest gathers them again."],
          easing: ["The hammering fades to a dull memory, light and sound becoming friendly again.",
                   "Headache pressure drains away and your thoughts clear."],
          care: ["quiet_dark", "cool_drink", "rest_sit", "wash_face"],
          onset: [("energy", -8), ("mood", -7)], drain: [("mood", -0.02)]),
        s("back_scapula_ache", "an aching back and shoulder blades", weight: 0.9, duration: 35...140,
          gentle: "Your back and shoulder blades ache. Rest and stretching may help.",
          vivid: "Your back and scapulae throb, and every posture is a compromise.",
          graphic: ["Pain burns between your shoulder blades, lower back stiff, each twist sending a hot line down your spine.",
                    "Your scapulae ache like someone parked a brick there, neck and ribs joining the complaint.",
                    "Back muscles knot and throb, standing straight takes effort, and sitting is only differently uncomfortable."],
          ultra: ["Sweat gathers along your spine, the knot pulses under your fingers, and breathing deeply stretches sore ribs.",
                  "Ache radiates into your arms, shoulders hiking toward your ears, while shifting weight trades one pain for another.",
                  "Your cane arm and back argue about who works hardest, both losing, both throbbing."],
          extreme: ["The ache builds from dull to stabbing between your shoulder blades, breath catching, until lying flat lets muscles unclench in stages.",
                    "Every step jars your back, scapulae burning, neck stiff, sweat cooling on your skin between rests.",
                    "You stretch, twist, press the knot, breathe into it — and feel it soften by stubborn degrees."],
          easing: ["Your back unclenches, shoulder blades settling, posture returning without a fight.",
                   "The ache fades to ordinary tiredness and movement feels easy again."],
          care: ["rest_sit", "shift_stretch", "warm_drink", "support"],
          onset: [("energy", -7), ("mood", -6)], drain: [("energy", -0.03)]),
        s("sweaty_overheat", "feeling hot and sweaty", weight: 0.85, duration: 25...100,
          gentle: "You feel hot and sweaty. Shade and water would be nice.",
          vivid: "Heat and sweat make your clothes stick and your face flush.",
          graphic: ["Sweat runs down your back, shirt sticking, face hot, hair damp at the edges.",
                    "You feel cooked: flushed skin, prickling sweat, clothes clinging in all the wrong places.",
                    "Heat shimmers off the footpath and through you, sweat beading, energy leaking away."],
          ultra: ["Sweat stings your eyes, salt tightens on your skin as it dries, and your heart thumps with the effort of cooling you.",
                  "Underarms and waistband stay damp, chafing with each step, while shade feels like a cold drink for your whole body.",
                  "Your face throbs hot, breath warm, and every breeze is treasured like money."],
          extreme: ["Sweat soaks, drips, stings and chafes in sequence, clothes plastered, head pounding, until shade and water restore you layer by layer.",
                    "Heat builds until your skin prickles everywhere, sweat running into your eyes, steps slowing to a trudge.",
                    "You fan yourself with anything handy, feeling steam rise off your own body, dreaming of a shower."],
          easing: ["You cool down, sweat drying, skin comfortable, energy returning with the breeze.",
                   "The heat lets go and your clothes stop sticking to you. Bliss."],
          care: ["fresh_air", "cool_drink", "wash_face", "rest_sit"],
          onset: [("thirst", -10), ("hygiene", -8), ("energy", -6)], drain: [("thirst", -0.04)], sound: "water_temp", haptic: "water"),
        s("shiver_chill", "shivering with cold", weight: 0.8, duration: 25...100,
          gentle: "You feel cold and shivery. Warmth would help.",
          vivid: "Chills rake through you and your teeth want to chatter.",
          graphic: ["Shivers run down your spine in waves, goosebumps prickling, fingers numb and clumsy.",
                    "Cold seeps through your clothes, muscles tensing, jaw aching from not chattering.",
                    "Your body shakes itself warm in bursts, nose running, ears stinging with cold."],
          ultra: ["Numb fingers fumble your cane grip, breath puffs visible, and muscles ache from constant tensing.",
                  "Chills climb from feet to scalp, skin hypersensitive, while your stomach feels hollow with cold.",
                  "You hunch into yourself, shoulders at your ears, dreaming of soup and blankets."],
          extreme: ["Shiver, clench, shiver harder — teeth chattering, hands useless, whole body vibrating until warmth finally reaches your core.",
                    "Cold bites through every layer, joints stiff, nose streaming, steps quickening toward shelter.",
                    "Goosebumps, numb toes, aching jaw: the full cold collection, until a warm drink starts the thaw from inside."],
          easing: ["Warmth returns to fingers and toes, shivering stops, and your body unclenches.",
                   "The chill passes and comfortable feels like a superpower."],
          care: ["warm_drink", "rest_sit", "snack", "fresh_air"],
          onset: [("energy", -6), ("mood", -5)], drain: [("energy", -0.03)]),
        s("stomach_gurgle_wind", "a gurgly, windy tummy", weight: 0.9, duration: 20...90,
          gentle: "Your tummy is gurgly and windy. It will settle.",
          vivid: "Your belly gurgles, cramps lightly and produces shameless wind.",
          graphic: ["Your stomach gurgles like drains, wind trumpeting warm and shameless, cramps squeezing and releasing.",
                    "Gas bubbles shift and pop through your belly, audible commentary on everything you ate.",
                    "Your tummy sloshes and churns, wind escaping in cheerful bursts, waistband feeling too tight."],
          ultra: ["Pressure builds, shifts, and releases with a trumpet, belly tender, sweat prickling while you pretend it was the chair.",
                  "Gurgles echo in your ribs, cramps wave through, and relief after each escape is brief and glorious.",
                  "Your stomach feels inflated, burps and wind competing, clothes pressing on a drum-tight belly."],
          extreme: ["Build, gurgle, cramp, trumpet — the cycle repeats with comic timing, belly deflating by degrees until peace returns.",
                    "Wind shifts painfully around corners inside you, each release loosening your waistband and your dignity in equal measure.",
                    "Your tummy performs a full orchestra: slosh, pop, rumble, blast, then a satisfied settling."],
          easing: ["Your tummy settles quiet and comfortable, waistband friendly again.",
                   "The gurgles fade and your belly behaves itself."],
          care: ["wait", "warm_drink", "toilet", "fresh_air"],
          onset: [("mood", -3), ("hunger", -5)], drain: [], sound: "chew", haptic: "eat"),
        s("itchy_skin", "itchy skin", weight: 0.7, duration: 20...80,
          gentle: "Your skin feels itchy. A wash may help.",
          vivid: "Itches bloom and migrate, demanding scratches you try to ration.",
          graphic: ["Itches erupt across your back and arms, skin prickling, nails leaving pink trails.",
                    "Your scalp, neck and waistband all itch at once, sweat making it worse.",
                    "A maddening itch settles between your shoulder blades, exactly where fingers cannot reach."],
          ultra: ["Scratching brings hot relief then fiercer itching, skin tender, clothes rubbing raw places.",
                  "Itches migrate as you chase them, prickling like tiny insects, mood fraying.",
                  "Sweat and heat feed the itch, your skin flushed where nails have been."],
          extreme: ["Itch, scratch, relief, worse itch — the cycle spins until cool water and clean skin break it.",
                    "Your whole back prickles, unreachable and insistent, until a wall corner becomes your best friend.",
                    "Nails, knuckles, desperate rubbing: itch demands tribute from every body part in turn."],
          easing: ["The itching fades, skin calm, hands finally allowed to rest.",
                   "Your skin settles and you forget it entirely — the highest praise."],
          care: ["wash_face", "cool_drink", "fresh_air", "wait"],
          onset: [("mood", -4), ("hygiene", -5)], drain: [("mood", -0.01)], sound: "scrub", haptic: "scrub"),
        s("brain_fog", "brain fog", weight: 0.8, duration: 30...120,
          gentle: "Your thoughts feel foggy. Rest and water may help.",
          vivid: "Brain fog slows your thoughts and words hide just out of reach.",
          graphic: ["Thoughts arrive through treacle, words hiding, memory dropping stitches mid-sentence.",
                    "Your brain feels stuffed with cotton wool, concentration slipping off everything.",
                    "Fog between you and the world: sounds muffled, decisions heavy, names evaporating."],
          ultra: ["Eyelids heavy, head dull, you reread the same thought three times while your body asks for water and rest.",
                  "Frustration builds as simple choices take effort, mood dipping with each lost word.",
                  "Your head hums with pressure, thoughts scattering like startled birds."],
          extreme: ["Fog thickens until even familiar routes need care, words vanish mid-thought, and only rest, kai and quiet clear it by degrees.",
                    "You stand still, cane planted, letting the fog thin before trusting your next decision.",
                    "Brain battery flashing red, memory at 2.24 bits, until food and rest reboot the system."],
          easing: ["The fog lifts, thoughts sharpening, words returning to their shelves.",
                   "Your brain clears and the day makes sense again."],
          care: ["rest_sit", "snack", "cool_drink", "quiet_dark"],
          onset: [("energy", -8), ("mood", -6)], drain: [("energy", -0.025)], sound: "sleep_breath", haptic: "sleep"),
        s("warm_glow", "a warm, good feeling", weight: 0.9, duration: 30...120,
          gentle: "You feel warm and good. Enjoy it.",
          vivid: "A warm glow spreads through you: relaxed muscles, easy breath, good mood.",
          graphic: ["Warmth loosens your shoulders, breath deepens, and your body hums contentedly like a cat in sun.",
                    "Energy and calm arrive together, steps springy, skin comfortable, heart light.",
                    "You feel pleasantly alive: muscles loose, stomach settled, mood bright."],
          ultra: ["Sun or kind words warm you through, sweat absent, breath slow, every sense reporting good news.",
                  "Your joints move easily, head clear, appetite healthy, and the cane taps a cheerful rhythm.",
                  "Contentment sits in your chest like warm soup, radiating to fingers and toes."],
          extreme: ["Glow builds layer by layer — loose shoulders, deep breath, springy stride, clear head — until you catch yourself smiling at nothing.",
                    "Your body feels tuned and kind today, each step easy, each sound pleasant, gratitude bubbling up unasked.",
                    "Warmth, energy and calm braid together, and even ordinary footpath feels like a good place to be."],
          easing: ["The glow settles into ordinary contentment, still warm around the edges.",
                   "You carry the good feeling onward, a little of it staying in reserve."],
          care: ["fresh_air", "snack", "support", "wait"],
          onset: [("mood", 12), ("energy", 8)], drain: [("mood", 0.02)], sound: "jin_heal", haptic: "heal"),
        s("spring_in_step", "a spring in your step", weight: 0.75, duration: 25...100,
          gentle: "You feel energetic and light on your feet.",
          vivid: "Energy surges: springy steps, clear head, ready for anything.",
          graphic: ["Your legs feel strong and willing, stride lengthening, cane tapping a confident rhythm.",
                    "Energy fizzes through you, breath easy, muscles eager rather than aching.",
                    "You walk like the day is yours, posture tall, mood climbing with each step."],
          ultra: ["Heart thumps happily, sweat light and clean, joints smooth, thoughts quick and bright.",
                  "Your body feels coordinated and kind, balance sure, cane barely needed for confidence.",
                  "Appetite, energy and humour all report for duty together."],
          extreme: ["Spring builds stride by stride until you are nearly bouncing, breath deep, grin wide, body and day in perfect agreement.",
                    "Energy layers over calm, muscles warm and loose, each kerb and corner handled with flair.",
                    "You feel unstoppable in the kindest way: strong legs, clear head, happy heart."],
          easing: ["The spring settles into steady energy, still plenty for the road ahead.",
                   "You slow to a contented pace, keeping some bounce in reserve."],
          care: ["fresh_air", "snack", "support", "wait"],
          onset: [("energy", 14), ("mood", 10)], drain: [("energy", 0.02)], sound: "level_up", haptic: "level_up"),
        s("calm_breath", "calm, easy breathing", weight: 0.7, duration: 25...100,
          gentle: "Your breathing feels calm and easy.",
          vivid: "Breath slows and deepens, shoulders dropping, mind quieting.",
          graphic: ["Each breath fills you fully and leaves slowly, chest loose, heart steady.",
                    "Calm spreads from your lungs outward, muscles unclenching in sequence.",
                    "You breathe like the air is kind today, deep and unhurried."],
          ultra: ["Cool air in, warm air out, ribs expanding freely, pulse slowing to a contented thump.",
                  "Your jaw unclenches, hands loosen, and sounds arrive soft-edged and pleasant.",
                  "Breath and heartbeat settle into an easy rhythm that carries your steps."],
          extreme: ["Breath by breath, tension drains from scalp to toes, until calm feels like a place you live rather than visit.",
                    "Inhale gathers the good of the day, exhale releases the rest, body and mind agreeing at last.",
                    "Deep, slow, complete breaths stack into real peace, shoulders down, heart light."],
          easing: ["Calm stays with you as ordinary breathing, a quiet reserve for later.",
                   "You carry the easy breath onward into the day."],
          care: ["fresh_air", "wait", "support", "warm_drink"],
          onset: [("mood", 10), ("energy", 5)], drain: [("mood", 0.015)], sound: "sleep_breath", haptic: "heal"),
    ]

    public static func get(_ id: String) -> DaySensation? { all.first { $0.id == id } }

    public static func interval(frequency: String, rng: inout RNG) -> Int {
        switch frequency {
        case "low": return rng.int(240, 420)
        case "frequent": return rng.int(35, 90)
        case "off": return Int.max / 4
        default: return rng.int(90, 210)   // normal
        }
    }

    /// Weighted random choice, bent by context and needs, avoiding the
    /// most recent sensations so the day never repeats itself.
    public static func choose(rng: inout RNG, recent: [String], includeConditions: Bool,
                              indoor: Bool, night: Bool, warmth: Double, needs: Needs) -> DaySensation {
        var pool = all.filter { includeConditions || !$0.condition }
        let fresh = pool.filter { !recent.suffix(6).contains($0.id) }
        if fresh.count >= 6 { pool = fresh }
        let weights = pool.map { item -> Double in
            var w = item.weight
            switch item.id {
            case "hunger_pang": w *= needs.hunger < 35 ? 3.2 : needs.hunger < 55 ? 1.7 : 0.55
            case "thirst_dry": w *= needs.thirst < 35 ? 3.2 : needs.thirst < 55 ? 1.7 : 0.55
            case "fatigue_wave", "brain_fog": w *= (needs.energy < 35 ? 3.0 : needs.energy < 55 ? 1.6 : 0.7) * (night ? 1.6 : 1)
            case "uti_urgency", "uti_burning": w *= needs.bladder < 35 ? 2.2 : 1.0
            case "hay_fever_burst": w *= indoor ? 0.35 : warmth > 0.55 ? 1.8 : 0.8
            case "sweaty_overheat": w *= warmth > 0.65 ? 2.2 : warmth < 0.35 ? 0.25 : 0.9
            case "shiver_chill": w *= warmth < 0.4 ? 2.4 : warmth > 0.7 ? 0.25 : 0.9
            case "dystonia_leg_spasm", "dystonia_hip_vice": w *= needs.energy < 45 ? 1.7 : 1.1
            case "warm_glow", "spring_in_step", "calm_breath": w *= needs.mood < 40 ? 0.7 : 1.15
            default: break
            }
            return max(0.05, w)
        }
        return pool[rng.weighted(weights)]
    }

    public static func text(_ item: DaySensation, intensity: String, occurrence: Int) -> String {
        let n = max(0, occurrence)
        switch intensity {
        case "gentle": return item.gentle
        case "vivid": return item.vivid
        case "ultra":
            return item.graphic[n % item.graphic.count] + " " + item.ultraLayers[(n + 1) % item.ultraLayers.count]
        case "extreme":
            return item.graphic[n % item.graphic.count] + " " + item.ultraLayers[(n + 1) % item.ultraLayers.count]
                + " " + item.extremeLayers[(n + 2) % item.extremeLayers.count]
        default:
            return item.graphic[n % item.graphic.count]
        }
    }

    public static func easingText(_ item: DaySensation, occurrence: Int) -> String {
        item.easing[max(0, occurrence) % item.easing.count]
    }
}

extension GameApp {
    public var absoluteMinutes: Int { d.day * 1440 + d.minutes }
    public var currentSensation: DaySensation? { DaySensations.get(d.sensationID) }
    public var sensationRemaining: Int { max(0, d.sensationEndsAt - absoluteMinutes) }

    public func sensationStatusText() -> String {
        guard let item = currentSensation else {
            return set.random_sensations == "off"
                ? "Random day sensations are off in Settings."
                : "No particular sensation right now. Your body is reporting in quietly."
        }
        let occ = max(0, (d.sensationCounts[item.id] ?? 1) - 1)
        return "Right now: \(item.name). "
            + DaySensations.text(item, intensity: set.description_intensity, occurrence: occ)
            + " About \(sensationRemaining) game minutes left if you just carry on; care choices in How you're feeling can ease it sooner."
    }

    /// Called on every exploration step. Schedules, starts, reminds once,
    /// drains a little, and eases sensations. Menus, dialogue, services and
    /// battles are pause-like: nothing starts or announces behind them,
    /// because this only runs while walking in exploration.
    public func checkDaySensations() {
        guard set.random_sensations != "off" else { return }
        let now = absoluteMinutes
        if let item = currentSensation {
            if (!set.dystonia_uti_sensations && item.condition) {
                clearSensation(scheduleNext: true); return
            }
            if now >= d.sensationEndsAt {
                let occ = max(0, (d.sensationCounts[item.id] ?? 1) - 1)
                clearSensation(scheduleNext: true)
                d.needs.add("mood", 4)
                sfx("jin_heal", vol: 0.55); haptic("heal")
                say(DaySensations.easingText(item, occurrence: occ), false)
                save(); return
            }
            for (need, delta) in item.stepDrain { d.needs.add(need, delta) }
            if !d.sensationReminded, sensationRemaining <= max(10, (d.sensationEndsAt - d.sensationStartedAt) / 2) {
                d.sensationReminded = true
                say("Still with you: \(item.name), about \(sensationRemaining) game minutes to go. Care choices are in How you're feeling.", false)
                save()
            }
            return
        }
        if d.sensationNextAt == 0 {
            // First sensation of a save arrives soon enough to be felt,
            // not instantly on the first step of the new build.
            d.sensationNextAt = now + rng.int(18, 55)
            save(); return
        }
        guard now >= d.sensationNextAt else { return }
        startSensation(DaySensations.choose(rng: &rng, recent: d.sensationHistory,
                                            includeConditions: set.dystonia_uti_sensations,
                                            indoor: currentMap.indoor, night: d.night,
                                            warmth: currentMap.warmth, needs: d.needs))
    }

    public func startSensation(_ item: DaySensation) {
        let now = absoluteMinutes
        let occurrence = d.sensationCounts[item.id] ?? 0
        d.sensationCounts[item.id] = occurrence + 1
        d.sensationHistory.append(item.id)
        if d.sensationHistory.count > 24 { d.sensationHistory.removeFirst(d.sensationHistory.count - 24) }
        d.sensationID = item.id
        d.sensationStartedAt = now
        d.sensationEndsAt = now + rng.int(item.duration.lowerBound, item.duration.upperBound)
        d.sensationReminded = false
        d.sensationCareDone = 0
        for (need, delta) in item.onset { d.needs.add(need, delta) }
        sfx(item.sound, vol: 0.75); haptic(item.haptic)
        var text = DaySensations.text(item, intensity: set.description_intensity, occurrence: occurrence)
        if d.sensationHistory.count <= 2 {
            text += " Open How you're feeling for care choices, or change Random day sensations in Settings."
        }
        say(text, false)
        save()
    }

    func clearSensation(scheduleNext: Bool) {
        d.sensationID = ""
        d.sensationStartedAt = 0
        d.sensationEndsAt = 0
        d.sensationReminded = false
        d.sensationCareDone = 0
        d.sensationNextAt = scheduleNext && set.random_sensations != "off"
            ? absoluteMinutes + DaySensations.interval(frequency: set.random_sensations, rng: &rng) : 0
    }

    public func openFeeling() {
        var items: [MenuItem] = []
        items.append(MenuItem("How am I doing, full report", { [unowned self] in self.say(self.feelingText(), true) }))
        if let item = currentSensation {
            for careID in item.careIDs {
                guard let care = DaySensations.care(careID) else { continue }
                items.append(MenuItem("\(care.label), for \(item.name)", { [unowned self] in self.sensationCare(care) }))
            }
        }
        if currentSickness != nil {
            items.append(MenuItem("Recovery choices for \(currentSickness!.name)", { [unowned self] in self.openRecovery() }))
        }
        items.append(MenuItem(label: { [unowned self] in
            "Random day sensations: \(self.set.random_sensations). Dystonia and UTI sensations: \(self.set.dystonia_uti_sensations ? "on" : "off"). Change in Settings"
        }, { [unowned self] in self.openSettings() }))
        let title = currentSensation.map { "How you're feeling, \($0.name)" }
            ?? currentSickness.map { "How you're feeling, recovering from \($0.name)" }
            ?? "How you're feeling"
        push(menu(title, items, intro: feelingText()))
    }

    public func sensationCare(_ care: SensationCare) {
        guard let item = currentSensation else { say("That sensation has already eased. Ka pai.", true); return }
        passTime(care.minutes)
        for (need, delta) in care.needDeltas { d.needs.add(need, delta) }
        d.sensationCareDone += 1
        d.sensationEndsAt -= care.reliefMinutes
        sfx("jin_heal", vol: 0.6); haptic("heal")
        if absoluteMinutes >= d.sensationEndsAt || d.sensationCareDone >= 3 {
            let occ = max(0, (d.sensationCounts[item.id] ?? 1) - 1)
            clearSensation(scheduleNext: true)
            d.needs.add("mood", 6)
            say(care.text + " " + DaySensations.easingText(item, occurrence: occ), true)
        } else {
            say(care.text + " \(item.name.capitalizedFirst) is still with you, about \(sensationRemaining) game minutes to go, but it has loosened its grip.", true)
        }
        save()
    }
}
