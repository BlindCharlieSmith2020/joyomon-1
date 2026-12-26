// SPDX-License-Identifier: GPL-2.0-or-later
// Extreme graphic narration: a second, action-specific layer above
// Ultra. Charlie asked for Extreme above Ultra on 2026-12-26, with
// "no repeats". Ultra already says what the hands, water, food, tools
// and body are doing; Extreme adds the next concrete layer of that
// same action — pressure changing, sounds arriving in sequence,
// temperature spreading, small after-effects — never a label, never
// a generic sensory tail, and never the same line twice in a scene.
// Worship, medical care, family and creature care stay dignified and
// tender; bodily detail is honest without gore or humiliation.
import Foundation

public enum ExtremeNarration {

    /// Every authored Extreme line, for uniqueness tests.
    public static var allDetails: [String] {
        Array(serviceByTitle.values) + Array(dailyByTitle.values)
            + Array(battleByKind.values) + Array(battleByType.values)
            + Array(cutsceneByCue.values)
    }

    /// Repeated actions move on in words as well as in the body.
    /// Occurrence wording is unique for every pass, so a long scene
    /// cannot cycle back to an earlier line.
    static func progression(title: String, occurrence: Int) -> String {
        guard occurrence > 0 else { return "" }
        let turns = [
            " On this next pass the contact starts more surely, because your body remembers the shape of it.",
            " This time the smaller sounds separate out: breath, fabric, a joint clicking, then the action itself.",
            " A few minutes deeper, warmth has spread further and the first stiffness has stopped arguing.",
            " Your hands need less searching now; pressure lands in the right place on the first try.",
            " The rhythm has changed your breathing, longer out than in, shoulders dropping between efforts.",
            " Sweat, steam or plain body heat has built gradually, making every contact feel closer.",
            " Fatigue shows honestly now in a slower movement and a pause before the next effort.",
            " Near the finish the action feels looser and more complete, with less resistance left in it.",
        ]
        if occurrence <= turns.count { return turns[occurrence - 1] }
        return " Pass \(occurrence + 1) of \(title.lowercased()) is not a replay: your breathing, grip and posture have all shifted since the pass before, and the contact lands differently because of it."
    }

    // MARK: - Services

    public static func serviceDetail(kind: BuildingKind, title: String,
                                     occurrence: Int = 0) -> String {
        let group: String
        switch kind {
        case .cafe, .pub, .food, .dairy, .big, .clothes, .books, .shop: group = "food"
        case .vet, .pet: group = "vet"
        default: group = kind.rawValue
        }
        let base = serviceByTitle["\(group)|\(title)"] ?? serviceByTitle[title]
            ?? serviceFallback(kind: kind, title: title)
        return base + progression(title: title, occurrence: occurrence)
    }

    static func serviceFallback(kind: BuildingKind, title: String) -> String {
        // Title-specific rather than a shared tail: the named action,
        // the place, and the physical sequence around it.
        "For \(title.lowercased()) at the \(kind.rawValue), each contact is warned before it lands, tools change hands with small clicks and rustles, and your weight shifts in the seat as the work moves from one side to the other."
    }

    static let serviceByTitle: [String: String] = [
        "Arriving": "The door seal peels open with a soft suck, outside air slides past your ankles, then the latch clicks and the room tone closes around your ears.",
        "Checking in": "A keyboard rattles, a mouse clicks twice, and your appointment is read back while the chair legs scrape a short arc across the floor.",
        "Settling in": "Cushion foam sighs under your thighs, your heels find the floor, and the strap of your bag presses a familiar line against your shin.",
        "Finishing up": "A lid snaps, a drawer rolls shut, paper slides into a folder, and the last instrument ticks against the tray as it cools.",
        "Payment": "Your card taps with a flat plastic knock, the terminal chirps approval, and warm receipt paper curls against your fingertips.",
        "Thanking and leaving": "A palm meets yours, fingers squeeze once, the door handle turns under your hand, and pavement grit crunches under your first outdoor step.",
        "Warm oil": "Oil pools warm in the therapist's palms first, then spreads in a shining sheet; the first stroke pushes a slow wave of heat ahead of it.",
        "Shoulders": "Pressure sinks in, holds while the knot pulses, then eases off so blood rushes back with a hot, tingling flush toward your neck.",
        "Neck": "Fingertips walk the tight cords beside your spine, each tiny release letting your head turn a fraction further without catching.",
        "Upper back": "Heel-of-hand strokes roll the muscles over your ribs; you feel each rib edge pass beneath the pressure like rungs under a blanket.",
        "Lower back": "Broad thumbs circle the dimples above your hips, and the ache blooms, peaks, then drains down into your legs as warmth.",
        "Arms": "Forearm muscles are squeezed and rolled toward the elbow, tendons shifting under skin, until your fingers uncurl by themselves.",
        "Hands": "Each knuckle is circled, the webbing between fingers stretched gently, and your palm lines are traced by firm, slow thumbs.",
        "Legs": "Calf muscle is lifted away from the bone and kneaded; a crampy spot twitches, softens, and leaves the whole leg heavy.",
        "Feet": "The arch is pressed until it flexes, heel pad squeezed, and each toe joint given a tiny, satisfying wiggle in its socket.",
        "Scalp": "Fingertips drag slowly from hairline to crown, skin moving over bone, and a shiver runs from your ears down both arms.",
        "Resting": "Oil cools on your skin under the blanket, your pulse thuds in your fingertips, and the table vinyl creaks each time you breathe deeply.",
        "Cape on": "The cape's weight settles over your knees, its hem brushes your shins, and the neck snap pinches the tissue strip into place.",
        "Hair washed": "Warm water floods your ears, shampoo slicks between fingers, and fingernails rake slow furrows that make your scalp tingle.",
        "Rinsing": "Foam slides down your neck in cool ribbons, the spray pulses against your crown, and clean hair clings in heavy ropes.",
        "Combing": "Comb teeth chatter through wet strands, a tangle resists then releases, and droplets flick onto your cheeks and cape.",
        "First snips": "Each scissor bite closes with a metallic tick you feel in your teeth, and severed hair lands whisper-light on your shoulders.",
        "Sides": "The comb lifts hair against its growth, blades skim close, and cool air reaches skin that has been covered for weeks.",
        "Top": "Sections are pulled taut between fingers, cut ends spring free, and your head feels lighter with every pass.",
        "Fringe and edges": "Clipper teeth vibrate through your jaw, loose hairs prickle your ears, and the neckline edge feels crisp under a fingertip.",
        "Drying": "Hot air buffets your ears, brush bristles pull at the roots, and damp strands turn silky as steam lifts off them.",
        "Final check": "Your palm reads the new shape slowly, fingertips finding the taper, the crown swirl, and the clean line above each ear.",
        "Brushing off": "Bristles sweep your collar, stray hairs tickle inside your shirt, and the cape shakes out with a crackle of static.",
        "Chair reclines": "The backrest sinks, leg rest rises, and your stomach gives a small lurch as the room tilts and your feet leave the floor.",
        "Bib on": "The clip chain clicks behind your neck, paper rasps against your chin, and glasses arms hook cool over your ears.",
        "First look": "The mirror handle rests against your lip while its cold face explores, tooth enamel clicking faintly at every contact.",
        "Mirror check": "Your tongue keeps trying to help and is gently moved aside; saliva pools until the suction clears it with a slurp.",
        "Cleaning": "The ultrasonic tip sings through bone, tartar chips grit between teeth, and spray mists your chin despite the suction.",
        "Rinse": "Water swirls grit around your mouth, you spit, and your tongue immediately tours the newly smooth backs of your teeth.",
        "Suction": "The tube's pull tugs your cheek inward, air whistles at its edge, and the whoosh stops abruptly each time it lifts away.",
        "Polishing": "Paste grit crunches, then squeaks, then vanishes; the rubber cup buzzes against your gums and mint floods your nose.",
        "Bite check": "The paper crinkles, your jaw grinds left and right, and one high spot announces itself with a sharper click than the rest.",
        "Advice": "You nod with a mouth still tasting of mint and metal, lips dry at the corners, while the next appointment is tapped into the computer.",
        "Chair rises": "Blood returns to your legs in a warm rush, the room levels out, and your teeth feel polished enough to squeak against your tongue.",
        "Sitting down": "The chair arm meets your hand first, cushion compresses, and your cane handle knocks softly against the wall as you park it.",
        "Talking it through": "Your voice catches on the hard part, a tissue box slides closer, and the keyboard pauses while you find the exact words.",
        "Blood pressure": "Velcro rips, fabric tightens until your fingertips tingle, then pressure bleeds away and your pulse thumps back into your hand.",
        "Listening": "The chestpiece presses, lifts, presses again lower; your breath fogs the quiet between heartbeats the clinician is counting.",
        "Checking": "A fingertip clip pinches and warms, the thermometer beeps twice, and a watch second hand ticks through the pulse count.",
        "Examination": "Warned hands press, release, and press again nearby; you breathe out on the tender spot and say exactly where it bites.",
        "Results": "Paper turns, a pen underlines one number, and the meaning is given slowly enough for the worry to drain out of your shoulders.",
        "Plan agreed": "Dates are repeated, a phone number is spelled digit by digit, and your own words for the plan are written down verbatim.",
        "Summary": "The printer warms and hums, pages land in order, and the summary is folded once so your thumb finds the crease at home.",
        "Standing up": "Chair legs scrape, your knees unlock one at a time, and the offered elbow is there under your hand only if you choose it.",
        "At the counter": "Your forearm rests on the cool counter edge while bottles clink behind glass and a printer chatters somewhere out of sight.",
        "Checking the script": "Boxes are tapped in turn as each name, strength and quantity is spoken; a mismatch would stop the tapping immediately.",
        "Counting": "The spatula flicks tablets into rows, their clicks speeding up, then the whole counted pile rattles into the bottle neck.",
        "Labelling": "Adhesive labels peel with a sticky whisper, wrap the bottle, and are smoothed flat under a thumb while directions are read.",
        "Tactile marker": "The raised dot presses into the plastic with a tiny click, placed beside the cap ridge where your thumb lands first.",
        "Questions": "A leaflet unfolds with a crackle, the warning section is found by touch, and the answer is repeated at half speed.",
        "Bagging up": "Bottles settle against each other, the bag handles twist around your fingers, and the receipt is tucked where it will not escape.",
        "Menu read aloud": "Pages turn, specials are described with their prices, and kitchen steam carries garlic, coffee and baking past your table.",
        "Ordering": "A pen scratches, your choices are echoed back, and the order ticket tears free with a zip before it reaches the kitchen.",
        "Preparing": "Milk shrieks under steam, a spoon rings against ceramic, and your cup is set on its saucer with a porcelain chime.",
        "food|Arriving": "Steam brushes your face, the plate's heat radiates through the table edge, and cutlery is placed where your fingers expect it.",
        "First taste": "Salt hits the sides of your tongue first, heat blooms at the back of your throat, and you breathe out slowly through your nose.",
        "Eating and drinking": "Fork tines scrape the plate's curve, bites shrink the mound by feel, and condensation from the glass wets your fingertips.",
        "food|Checking in": "Footsteps pause beside your chair, a water jug glugs as your glass is topped up, and the question waits for your real answer.",
        "Last of it": "The spoon chases the final sauce around the bowl, the cup gives up its last warm mouthful, and cutlery rests with a clink.",
        "Paying": "Coins land warm in your palm one by one, notes are folded into your hand separately, and the till drawer slams its spring shut.",
        "Changing": "Locker metal rings, shoes thud onto the bench, and your clothes go in by touch in the order you will need them again.",
        "Warm-up": "Ankles circle, knees lift, arms swing wide; joints click, breath deepens, and blood starts thumping in your ears.",
        "First exercise": "Hands are placed on the equipment grips, the count begins, and the first repetitions feel easier than the last two.",
        "Second exercise": "A fresh muscle group burns, sweat beads at your hairline, and the instructor's voice moves around you correcting angles.",
        "Water break": "The bottle cap cracks its seal, cold water gulps down your throat, and your heartbeat slows against your ribs.",
        "Main set": "Repetitions stack until muscles tremble, breath comes in short pulls, and the final count lands like a finish line.",
        "Cool-down": "Stretches pull to a trembling edge and hold there; exhaling lets the muscle give another centimetre each time.",
        "Shower and change": "Sweat rinses off in salty rivulets, dry clothes slide over damp skin, and worked muscles hum pleasantly as you dress.",
        "Being welcomed": "A handshake, a guided walk, door frames counted under your trailing hand, and the toilet door handle placed in your palm.",
        "Finding your place": "Chair back, armrest, cushion edge: your hand maps the seat before your weight trusts it, bag tucked against your ankles.",
        "Beginning": "Chairs settle, a cough echoes off the ceiling, and the first voice arrives clear enough to locate in the room.",
        "The main part": "Voices move and return, footsteps cross the floor, laughter or silence rolls through the audience in a wave you can feel.",
        "A quiet moment": "Breathing, fabric, a distant door latch: the building's smallest sounds step forward while nobody asks anything of you.",
        "The best part": "The room reacts around you, applause or laughter hitting your chest, and your own grin arrives before you decide to smile.",
        "Wrapping up": "Chairs scrape back, conversations restart at full volume, and your name is called across the room with a goodbye attached.",
        "Leaving": "Your cane finds the same door frame, the same step down, and outside air replaces the room's warmth on your face.",
        "Room tour by touch": "Bed corner, bathroom handle, kettle switch, phone keypad: each object is placed under your hand and its distance counted aloud.",
        "Unpacking": "Drawers roll open, clothes fold into a fixed order, charger pins find the socket, and the room becomes a map your hands trust.",
        "Shower": "Unfamiliar taps turn the wrong way first, water pressure surprises your shoulders, and steam erases the bathroom's edges.",
        "lodging|Resting": "The mattress springs answer differently from home, corridor footsteps pass and fade, and your travelling muscles finally unclench.",
        "Sleeping": "Plumbing ticks behind the wall, a lift hums far away, and you surface twice before the strange bed feels like yours.",
        "Morning shower": "Hotel soap smells of citrus and somebody else's luxury; hot water wakes your skin while the extractor fan rattles overhead.",
        "Breakfast": "Toast pops, coffee pours, cutlery rings on plates, and options are described while your chair is guided to the table edge.",
        "Checking out": "The bill is read line by line, key card slides across the counter, and the door sensor chimes you back into the street.",
        "On the table": "Claws tick on steel, a treat crunches, and your hand rests where your Joyomon can lean its whole weight against you.",
        "vet|Listening": "The stethoscope moves rib by rib while findings are narrated; a nervous heartbeat slows under your steady palm.",
        "Checking teeth": "Lips lift, gums are pressed and spring back pink, and breath, tartar and loose teeth are reported without alarm.",
        "Feeling joints": "Each leg bends and straightens, paws flex, and a flinch or a relaxed sigh tells the vet where the story is.",
        "Weighing": "The scale beeps, claws shift for balance, and the number is read with whether it is up, down or exactly right.",
        "vet|Advice": "Food amounts are measured in your hand, medicine timing is repeated, and warning signs are listed slowly for your questions.",
        "Treat and goodbye": "Collar tags jingle, a whole-body shake rattles ears and fur, and your Joyomon pulls happily toward the door.",
        "Explaining": "The sequence is laid out in order, durations included, and you are asked what would make each part easier before it begins.",
        "Tools ready": "Metal, plastic, paper and fabric are named as they are set down, each with its own small sound on the bench.",
        "The work begins": "First contact lands exactly where promised, tools hum or click into rhythm, and your body stops bracing for surprises.",
        "Halfway check": "Work pauses, progress is described honestly, and anything taking longer than expected is admitted before you have to ask.",
        "Final touches": "Last adjustments are checked by touch and by asking, tools set down in order, and nothing is declared finished until you agree it feels finished.",
        "The detailed part": "Movements shrink to millimetres, breath is held and released, and explanations arrive before every new touch or sound.",
        "Shelves by touch": "Dust and paper smell rise as spines shift, and a loose book thumps back into line.",
        "Choosing a book": "The chosen cover's embossing catches your thumb as the decision lands.",
        "Issuing at desk": "Receipt paper curls warm against your fingers as the last beep sounds.",
        "Due dates read aloud": "Your phone buzzes with the email before the librarian finishes speaking.",
        "Bagging books": "Bag handles bite gently into your palm under the satisfying weight.",
        "Tactile exhibit": "Fingertips slow over tool marks, reading the maker's hand in every groove.",
        "Audio guide": "A button click pauses the voice; room tone rushes back into both ears.",
        "Host story": "Someone gasps at the twist, and the host pauses to let it land.",
        "Hands on history": "Weight passes from hand to hand, each person exclaiming at the heft.",
        "Quiet gallery": "Your own breathing becomes the loudest exhibit in the room.",
        "Audio description headset": "Cable brushes your collar as you turn toward a voice on stage.",
        "Lights down": "Programmes stop rustling one by one until silence is complete.",
        "First act": "A door slams on stage and the whole audience flinches together.",
        "Interval": "Cold drink condensation wets your fingers while chatter swirls past.",
        "Second act": "A held silence stretches, then laughter breaks it like a wave.",
        "Applause": "Palms sting pleasantly, cheers rise, and seats flip as people stand.",
        "Office sign-in": "Badge clip snaps onto your shirt, plastic cool against fabric.",
        "Classroom sounds": "A chair topples, giggles erupt, teacher restores order kindly.",
        "Teacher greeting": "Small hands wave, voices chorus hello, warmth fills the doorway.",
        "Playground": "A ball bounces past your feet and is chased down laughing.",
        "Hall echo": "A dropped book booms like a drum in the high ceiling.",
        "Questions answered": "Pen scratches notes as each answer is checked back with you.",
        "Talk and listening": "A scripture page turns in a wave across the seated rows.",
        "Path under cane": "Cane tip finds the grass edge again and the route straightens.",
        "Bench rest": "Sun warmth spreads across your knees while leaves whisper above.",
        "Birdsong": "A tūī answers itself from two trees, clicks echoing between.",
        "Toilet block": "Flush roars, hands scrubbed with soap, door unlocked to fresh air.",
        "Picnic table": "Duck feet patter closer, hopeful quacks rising at every wrapper sound.",
        "Fresh air stretch": "Shoulders crack softly, lungs fill, head clears.",
        "Doorstep greeting": "A hug or handshake lands warmly, shoes left by the door.",
        "Hallway guided": "Carpet gives way to lino, marking kitchen from hall underfoot.",
        "Kettle on": "Steam curls past your face as the switch clicks off.",
        "Cuppa and biscuits": "Biscuit crumbs gather on the saucer, tea cooling to perfect.",
        "Stories": "Laughter rolls around the table and someone tops up your cup.",
        "Toilet shown": "Lock turns under your fingers, tested twice, privacy assured.",
        "Identity checked": "Keyboard rattles, then your name is read back correctly.",
        "Forms read aloud": "A clause is re-read slowly until you nod understanding.",
        "Numbers explained": "Totals are repeated digit by digit, then written large.",
        "Signature guided": "Pen glides, signature lands inside the line, witness confirms.",
        "Receipt printed": "Warm receipt folds into your pocket, reference number noted.",
        "Device handed over": "Case clicks open on the bench, device settled on a mat.",
        "Fault described": "The technician nods along, typing your exact words.",
        "Diagnosis": "A final beep confirms it; the explanation follows immediately.",
        "Tools and parts": "Magnetic tray ticks as each screw finds its place.",
        "Repair under way": "A connector clicks home and the device wakes with a chime.",
        "Testing together": "Your thumb finds each button working, relief spreading.",
    ]

    // MARK: - Daily life

    public static func dailyDetail(family: String, title: String,
                                   occurrence: Int = 0) -> String {
        let base = dailyByTitle["\(family)|\(title)"] ?? dailyByTitle[title]
            ?? dailyFallback(family: family, title: title)
        return base + progression(title: title, occurrence: occurrence)
    }

    static func dailyFallback(family: String, title: String) -> String {
        "For \(title.lowercased()), your hands check position before each movement, the \(family) sounds change as the action progresses, and your breathing marks the effort more honestly than the clock."
    }

    static let dailyByTitle: [String: String] = [
        "Unwrapping": "The seal gives with a tearing hiss, crumbs or steam escape, and your fingertips learn the shape before your mouth does.",
        "First bite": "Crust or skin breaks, filling floods in hotter than the outside, and your tongue sorts salt, fat, acid and heat in one rush.",
        "Chewing": "Molars grind in circles, saliva thins the mouthful, and crunching reverberates through your skull with every bite.",
        "Swallowing": "Your throat ripples, the mouthful slides down in a warm column, and your stomach receives it with a soft internal thud.",
        "Next bite": "This bite carries more filling and less edge; you rotate what remains by touch so the best part is not lost.",
        "A sip alongside": "Liquid sluices crumbs from your teeth, cools or warms your throat, and resets your palate for the next flavour.",
        "Stomach settling": "Hunger pangs fade from a shout to a murmur, warmth spreads under your ribs, and your shoulders drop as you eat.",
        "Last bites": "Fingertips gather crumbs, the final piece is chewed slowly, and your tongue checks every corner for anything missed.",
        "Settling in": "Bite, chew, swallow, breathe: the rhythm locks in, smells settle around you, and the food's weight in your hand keeps shrinking.",
        "Halfway": "Half the weight is gone, your stomach has stopped clenching, and flavour now arrives as pleasure rather than rescue.",
        "Lifting the cup": "Heat or cold seeps through the wall of the cup, liquid sloshes against the rim, and both hands steady it if it is full.",
        "Smelling": "Steam curls into your nostrils or cold vapour prickles them, carrying the drink's whole character before the first sip.",
        "First sip": "Liquid coats your tongue, temperature registers at the back of your throat, and bubbles or bitterness make your eyes blink.",
        "Next sip": "Slower now, tasting properly; thirst retreats from your mouth first, then from deeper down where it actually lived.",
        "Setting it down": "The base knocks softly on the table exactly inside the space your hand remembers, handle turned to your preferred side.",
        "Last drop": "You tip the cup fully back, the final mouthful slides home, and the empty vessel lands lighter than your hand expected.",
        "Drinking": "Swallow follows swallow, throat muscles rippling, dryness retreating from lips to tongue to the back of your mouth.",
        "Nearly finished": "The last sips are warmer or flatter, the cup rings hollow when set down, and thirst has become a memory.",
        "Water on": "Pipes knock, air sputters, then the spray bursts out cold enough to make you step back before it warms.",
        "Temperature": "Mixer turns a fraction at a time, your hand tests the stream, and steam begins curling around your face and shoulders.",
        "Temperature just right": "Water drums on your crown and shoulders, runs in rivulets down your spine, and your whole skin sighs at the heat.",
        "Wet hair": "Hair plasters flat, streams pour over your ears, droplets hang from your nose and chin, and the roar fills your head.",
        "Shampoo": "Gel slicks between fingers, foam builds in crackling bubbles, and fingernails rake your scalp until it tingles everywhere.",
        "Washing your hair": "Bubbles slide down your neck, foam pops beside your ears, and fingertips work the hairline, crown and nape in turn.",
        "Scrubbing": "The flannel rasps over arms, chest, back and legs, soap slick everywhere, hard-to-reach places getting deliberate extra passes.",
        "Washing everywhere": "Lather reaches behind ears, between toes, under arms; steam thickens your breathing and skin squeaks under the cloth.",
        "Rinsing hair": "Head tipped back, water sheets through strands until it runs clear and hair squeaks clean between finger and thumb.",
        "Rinsing everywhere": "You turn slowly under the spray, bubbles spiralling around your feet, skin left pink, squeaky and steaming.",
        "Rinsing off": "Last soap swirls down the drain, you linger extra breaths under the heat, and droplets keep falling from your elbows.",
        "Water off": "The tap squeaks shut, roar collapses into dripping, steam hangs in the quiet, and cool air finds your wet back.",
        "Water off, towel time": "Drips tick from the shower head, your hand finds the towel by memory, and rough warmth wraps you before chill arrives.",
        "Towelling": "Terry cloth drags over head, back and legs, skin tingling pink, bathroom smelling of soap, steam and clean cotton.",
        "Packet opening": "The sachet tears with a crisp rip, powder puffs into the air, and the claimed flavour smells stronger than it will taste.",
        "Powder pouring": "Powder falls in a dusty stream, grit coats your fingertips, and a sweet cloud settles on the bench around the shaker.",
        "Water pouring": "Cold water splashes powder into sludge, bubbles rise through it, and the shaker's weight changes in your hand.",
        "Lid clicking": "Threads engage, the lid clicks shut, and you squeeze-test the seal because a leaking shaker is a disaster learned once.",
        "Shaking": "The mixing ball rattles, sloshing thickens as powder dissolves, and your arms and shoulders do honest work.",
        "Texture check": "A cautious taste rolls over your tongue: smooth or lumpy, thin or porridge, verdict written on your face instantly.",
        "Drinking on": "Thick mouthfuls coat your throat, stomach filling with heavy, settling fullness, flavour lingering after every swallow.",
        "Last mouthful": "The final thick swallow, then water swirled in the shaker so dried shake never gets the chance to smell dreadful.",
        "Boarding": "Your cane finds the step edge, handrail lands under your palm, and warm fuel-and-people air closes around you.",
        "Sitting down": "Seat fabric holds the last passenger's warmth, bag settles against your legs, cane parked where your hand expects it.",
        "Setting off": "Engine note rises through the floor, vibration climbs your shoes, and your body sways as the first corner turns.",
        "On the way": "Road noise rolls underneath, stops and starts mark the route, and turns are counted by sway, sound and memory.",
        "A bump or stop": "Brakes sigh, doors hiss, footsteps shuffle, doors thump shut, and acceleration presses you gently into the seat.",
        "Traffic lights": "Brakes bite, indicators tick for turning cars, pedestrian beeps hurry across, then engines rise together on green.",
        "Nearly there": "Turns grow familiar, speed bleeds off, and you gather bag and cane so standing up needs no rushing.",
        "Arriving": "Doors open onto street air, your cane finds the kerb, and traffic sounds rebuild your map of where you are.",
        "Approaching": "You slow down, talk softly, hand held low; warm breath and whiskers investigate your fingers before trust is given.",
        "First touch": "Fur, feathers or scales meet your palm, body heat comes through, and a heartbeat thumps against your hand.",
        "The care itself": "Brush, cloth or hands work gently, loose hair and dust come away, and your Joyomon leans its weight into you.",
        "Reaction": "Happy sounds, wiggles, tail thumps or wing flutters deliver the verdict without a single visual word needed.",
        "care|Finishing": "A final pat, a check by touch that everything is done, and a whole-body shake announces refreshed dignity.",
        "Lying down": "Mattress takes your weight, blanket arranges over your legs, pillow punches into shape, and the day's aches fade in order.",
        "Breathing slows": "Breaths lengthen, house timbers tick as they cool, and sounds from other rooms retreat behind the blanket's warmth.",
        "Drifting": "Thoughts loosen and slide sideways; dream fragments arrive as voices, weather and feelings rather than pictures.",
        "Deep sleep": "Muscles slacken, breathing deepens and evens, and an occasional dream twitch runs through a hand or foot.",
        "Waking": "You surface warm and fuzzy, mouth dry, joints clicking as you stretch, morning sounds naming the hour before any clock.",
        "Getting ready": "Everything is laid out in reach and in order, hands working without hunting, nothing rushed and nothing missing.",
        "The main part": "Water, fabric, skin and tools change sound and texture as you go, each step announced by feel before it finishes.",
        "Checking": "You check by touch and honest self-report, adjust what needs adjusting, and carry on without pretending.",
        "Finishing touches": "Last small jobs done properly, everything returned to its place, and you pause to enjoy it being finished.",
        "Beginning": "Hands learn the shape of the task, first movements tentative, then surer as the pattern reveals itself.",
        "Continuing": "Rhythm settles in, small sounds mark progress, and your breathing falls into time with the work.",
        "Finishing": "Checked by touch, put away properly, hands empty and satisfied: a small job finished well.",
        // Travel plan stages
        "Seatbelt on": "Webbing slides across your chest, tongue clicks into the buckle, and the belt's tension settles over your hips.",
        "Out of town": "Driveway dip, drain grate, speedbumps in sequence: each lifts your stomach, then sets you back into the seat.",
        "Open road": "Tyre hum steadies, patched cracks thump under the wheels, and wind pressure builds against the window beside your ear.",
        "Bumps and bridges": "Rough seal rattles your teeth, then bridge joints answer thump-thump, thump-thump through the seat frame.",
        "Halfway stop": "Doors open to fresh air, legs unfold stiffly, a drink and a stretch reset your body before the road resumes.",
        "All aboard": "Doors sigh shut, a whistle sounds, the carriage jolts, and clickety-clack builds under the floorboards.",
        "Leaving the station": "Points clatter beneath the wheels, the carriage sways side to side, and platform sounds fall away behind you.",
        "Through the countryside": "Rail joints keep a steady heartbeat through your seat, crossings ding past, and bridges boom hollow underneath.",
        "Station stop": "Brakes squeal, the train sighs level, doors open to platform air, then close and sway you back into motion.",
        "Tunnels and cuttings": "Sound closes in through the cutting, roars in the tunnel, then opens to wind and birdsong again.",
        "Slowing down": "Clickety-clack stretches longer between beats, points clatter, and the platform slides alongside your window.",
        "Up the gangway": "The gangway flexes under your shoes, handrail cold in your palm, ferry deck humming through your feet.",
        "Casting off": "Ropes splash, engines deepen into a throb, and the wharf's sounds slide sideways as the ship turns.",
        "Halfway across": "Tea warms your hands in the lounge, deck vibration hums through your shoes, and the roll stays slow and kind.",
        "Dolphins": "Excited voices crowd the rail, splashes arc beside the bow, and the ship rolls gently through their playground.",
        "Land ahead": "Engines ease, the roll calms, gulls cry closer, and harbour sounds begin replacing open-water wind.",
        "Berthing": "A deep horn, a gentle bump against the wharf, ropes creak taut, and your legs keep rolling on solid ground.",
        "Taxi and take-off": "Taxiway bumps, a turn, engines roar through your chest, and your stomach stays behind before catching up.",
        "Climbing": "Ears pop in stages, cloud turbulence rattles the cabin, then smooth air and engine hum take over.",
        "Cruising": "The cabin hums a steady lullaby, seat fabric warms, and described coastline slides far below your feet.",
        "A little turbulence": "Bumpy air rattles cups and seat frames, your stomach lifts and drops, and the pilot's cheer steadies everyone.",
        "Descending": "Ears pop again, engine note drops, and ground detail returns in the narration: roads, roofs, a shining river.",
        "Touchdown": "Tyres chirp, brakes hum, your body pitches gently forward, and taxi bumps carry you toward the terminal.",
        "Climbing aboard": "Coach steps rise under your cane, the aisle narrows past seat backs, and the door sighs shut behind you.",
        "Farmland and bush": "The coach winds and leans, patches thump under wheels, and your Joyomon press noses toward the window.",
        "A rough stretch": "Luggage racks rattle, your seat bounces you, and everyone laughs at the biggest bump in the road.",
        "Rest stop": "Fresh air, a stretch, toilet, maybe a pie; then the driver's call gathers everyone back up the steps.",
        "Rolling on": "Bridge joints thump beneath you, road hum returns, and your head finds the cool window for a doze.",
        // Wardrobe, sleep, care
        "Off with the old": "Clothes peel away, skin goosebumps in the cool air, and the wash basket receives each item by touch.",
        "On with the new": "One leg, one arm at a time, seams checked by fingertip so everything faces the right way round.",
        "Snuggling down": "Covers pull up to your chin, the pillow's cool side finds your cheek, and the day is deliberately let go.",
        "Drifting off": "Breathing slows, house sounds retreat, and the blanket's weight anchors you as sleep takes hold.",
        "Nearly morning": "Birds start outside, curtain edges lighten, and your body surfaces slowly through warm, fuzzy layers.",
        "Dinner is served": "The bowl knocks down, sniffing investigates, then enthusiastic eating begins with tail, wings or whole self wagging.",
        "Munching away": "Crunching, licking and happy focus fill the room; the bowl slides a little with every eager push.",
        "All gone": "The bowl is licked clean in circles, a hopeful face lifts toward you, just in case seconds exist.",
        "Fresh water": "The tap runs cold over your fingers, bowl fills and settles, and drinking begins before you straighten up.",
        "Lap, lap, lap": "Tongue laps rhythmically, ears twitch with every swallow, and droplets splash the mat around the bowl.",
        "Thirst quenched": "A last lap, a head shake spraying droplets, and a satisfied sigh from a thoroughly watered friend.",
        "Brush out": "Brush bristles flex under your thumb, your Joyomon leans in early, and loose fluff starts drifting free.",
        "Brushing": "Long strokes follow the lie of the coat, tangles ease out, and melting relaxation spreads under your hand.",
        "Smart as paint": "A final polish behind the ears, coat lying smooth, and pride radiates from the freshly groomed result.",
        "Warm water": "Water runs warm over your wrist first, splashes erupt on entry, and most of them land on you.",
        "Scrub-a-dub": "Bubbles climb to chin height, gentle scrubbing works through the coat, and splashing turns theatrical.",
        "Rinse and towel": "Bubbles rinse away, towel wraps tight, one enormous shake follows, then dignity is restored.",
        "Ready?": "The flax ball squeaks in your hand, a crouch wiggles with anticipation, and attention locks on completely.",
        "Chase!": "The toss arcs, paws or wings scramble after it, corners skid, and the prize returns triumphant.",
        "Tug and tumble": "Friendly tugging, a tumble, panting laughter-equivalent sounds, and a flop down pleased with everything.",
        "Curling up": "Two turns round, nose tucked toward tail or wing, and the warm spot accepts the whole curled shape.",
        "Fast asleep": "Soft snoring, one paw twitching after dream-butterflies, breathing slow and even against the blanket.",
        "Waking up": "A long stretch, a wide yawn, joints and feathers or fur rearranging, and refreshed eyes or ears find you.",
        "A gentle pat": "Your palm lands softly, warmth comes through the coat, and your friend leans its weight into your hand.",
        "Nuzzle": "A nuzzle presses into your palm, a happy sigh follows, and closeness needs no further translation.",
        // Personal care
        "Relief": "Pressure eases, your bladder sends its thank-you note, and shoulders drop as the urgency leaves your body.",
        "Wash and dry": "Flush roars, soap foams between fingers for a count of twenty, and the towel drinks the last droplets.",
        "Top teeth": "Brush circles gently, mint foam builds, and back molars get the same attention as the easy front teeth.",
        "Bottom teeth": "Round and round the lower row, tongue tasting mint, brush buzzing against enamel and gumline.",
        "Rinse": "Cold water swirls, you spit, and your tongue tours smooth teeth tasting of mint and clean.",
        "Splash!": "Water hits your face in a cold slap, drips run down your chin, and wakefulness arrives all at once.",
        "Pat dry": "The towel pats rather than rubs, skin left fresh and slightly tingling, basin dripping behind you.",
        "Soap and scrub": "Soap slicks palms, backs, between fingers and under nails, twenty seconds counted by the scrubbing itself.",
        "Rinse and dry": "Bubbles sluice away, towel friction warms your hands, and clean skin squeaks faintly as fingers flex.",
        "Handing them over": "Nurse Ana receives your Joyomon with practised hands, the healing machine hums awake, and you listen from the counter.",
        "Healing": "Warm chimes, machine hum, occasional happy squeaks from the back room while healing does its quiet work.",
        "Nearly done": "The machine winds down, paws patter, somebody shakes themselves all over, and reunion is moments away.",
        // Kingdom Hall meeting: dignified and tender
        "Greeting": "Attendants shake your hand in the foyer, ask where you would like to sit, and walk at your pace, not theirs.",
        "Finding a seat": "Chair backs pass under your hand down the aisle, hearing loop settles, songbook rests ready on your lap.",
        "Singing": "Piano and voices surround you, pages turn together, and harmony vibrates through the chair into your back.",
        "Prayer": "Heads bow, breathing softens, a child whispers in the mothers' room, and quiet holds the whole hall kindly.",
        "Public talk": "The microphone carries clearly through the hearing loop, scriptures are read aloud, pens scratch notes around you.",
        "Watchtower study": "Paragraphs read, hands rise, answers come from across the auditorium, and each person is thanked by name.",
        "Ministry arrangements": "Groups, times, cleaning roster and lifts home are announced from the noticeboard, nobody left guessing.",
        "Cleaning and tea": "Chairs stack, vacuum hums, the urn boils, and tea and biscuits arrive with unhurried conversation.",
        // Albatross
        "Calling the albatross": "Your call carries, huge wings tilt overhead, and she circles down to bow her head for your climb.",
        "Climbing on": "Warm feathers compress under you, wings settle either side, and a gentle beak clack checks you are ready.",
        "Take-off": "Wingbeats whoosh, each lifting you higher, wind fills your face, and your stomach flutters happily.",
        "Coastline below": "Surf, bays and headlands are described as they pass, salt wind and sun warm across your back.",
        "Thermal": "Wings lock wide, circling upward without a flap, the world turning slowly and peacefully below.",
        "Banking": "One wing dips, your body leans with hers, wind sings louder over feathers, then levels smooth as silk.",
        "Coming down": "She spirals gently, wingbeats slowing, ground sounds growing detail as the landing green approaches.",
        "Landing": "Feet skim grass, a soft thump, wings fold like great sails, and you climb down wobbly-legged and grinning.",
        // Optislim plan stages
        "Choosing the maker": "The teleporter hums awake, servings are counted from your bag, and the maker is named before anything shakes.",
        "Teleporting in": "The teleporter sings, sparkles crackle, and pop: a cold shaker arrives with condensation beading its sides.",
        "Opening the sachet": "Kitchen bench, torn sachet, powdery smell escaping, and Optislim declared the kai without apology.",
        "Your first mouthful": "Cold thickness coats your tongue, flavour lands honestly, and your face delivers its verdict before words.",
        "Finished": "Full stomach, rinsed shaker, flavour lingering, and gratitude or brave survival depending on the maker.",
        "care|Warm water": "Your wrist reads the temperature in fractions, steam curls around your forearm, and the first splash lands warm across your shirt.",
        "care|Waking up": "Stretch, yawn, shake: joints click in sequence, breath deepens, and sleep leaves the body from nose to tail.",
        "Finding the spot": "Grass blades bend under investigating feet, old scents are read and dismissed, and the chosen place gets a final approving sniff.",
        "Settling to go": "Weight shifts backward, flanks tense, tail or wings lift clear, and concentration narrows to one bodily task.",
        "Defecating": "Push, pause, push: droppings land in soft thuds, earthy smell rises, a small shudder runs through the body, and relief follows immediately.",
        "Cleaning up": "Bag rustle, knot pulled tight, scoop scraping litter clean, bin lid clanking, then soap foam working between your fingers.",
        "care|Toilet": "Circling tightens, belly works, droppings land with soft thuds, a relief sigh follows, and clean-up leaves no trace but soap smell.",
        "Sniffing dinner": "Each sniff pulls scent deeper, nostrils or sensory pits flaring, and saliva starts before the first bite is even taken.",
        "First mouthfuls": "Chewing reverberates through the skull, throat muscles ripple on the swallow, and the next bite is already being lined up.",
        "Chewing rhythm": "Crunch, chew, swallow, breathe: the sequence repeats with small variations as softer and firmer pieces take turns.",
        "Bowl nudging": "Each nudge rings a slightly different note as the bowl empties, until the scrape becomes the loudest sound left.",
        "Licking the corners": "The tongue flattens, curls and sweeps again, polishing the bowl until only food smell and a clean shine remain.",
        "Full-belly sigh": "The belly feels rounder and heavier, digestion gurgles faintly, and eyelids droop as warmth gathers there.",
        "Bowl set down": "The bowl's knock, the slosh settling flat, and the first sniff of clean water arrive in that order.",
        "First laps": "Each lap flicks a fine spray; ears twitch with the swallowing and the water level begins its slow fall.",
        "Drinking deeply": "Cool water travels down in audible gulps, thirst retreating from mouth to belly as the draughts lengthen.",
        "Droplets flying": "Droplets tick against the bowl rim and floor at different pitches, a tiny rainstorm around one thirsty Joyomon.",
        "Bowl checked": "The refill changes the sound from hollow to full, and your Joyomon returns for a slower, satisfied drink.",
        "Watered and bright": "A final swallow, a tongue sweeping the lips clean, and the whole body shakes off the last of the thirst.",
        "Coat checked by hand": "Your fingertips read the coat like a map: smooth here, matted there, warm skin beneath, heartbeat steady under the ribs.",
        "Behind the ears": "Bristles whisper against skin, an ear flicks at a ticklish pass, then settles as the stroke finds its rhythm.",
        "Along the back": "Each stroke ends with a soft flick of the brush; the spine relaxes under the pressure, vertebra by vertebra.",
        "Tangles easing": "Your fingers tease the mat apart in tiny movements, brush teeth catching, freeing, catching less, until they glide.",
        "Loose fluff gathered": "Static makes stray hairs cling to your sleeves; you pick them off one by one while the coat lies smoother behind you.",
        "Coat lying smooth": "Individual hairs or feather barbs settle into place under your fingers, and the whole coat feels ordered and alive.",
        "Testing the water": "Too hot, then too cool, then just right: your wrist reads each change before the splashing even begins.",
        "Wetting the coat": "Dry fluff collapses into heavy wet ropes; your fingers work water down to the skin where the dirt actually lives.",
        "Soap through the coat": "Foam crackles beside ears, slicks between toes, and lifts grey water out of places the brush never reached.",
        "Belly and paws washed": "Mud softens and rinses from between the toes, claws click against the tub, and the belly skin feels warm and clean.",
        "Drying the ears": "You find the last damp patches by touch, behind ears and under the chin, and rub until the towel comes away dry.",
        "Shake and settle": "The shake travels nose to tail in a visible wave you feel through your hands, ending with a tail-tip flick and dignity restored.",
        "Crouch and wiggle": "The wiggle builds through hips and shoulders, a whine or chirp of impatience escaping before the throw.",
        "Eyes on the toy": "A fake throw draws a flinch and a scramble; the real throw releases all that stored energy at once.",
        "Corner skid": "Momentum carries the body wide, shoulder brushing the wall, before powerful legs haul it back on line.",
        "Toy caught": "Saliva-damp fabric lands in your palm, tail or wings beating the air while you wind up again.",
        "Friendly wrestling": "Warm weight pins your arm, breath puffs against your cheek, then a deliberate flop invites you to win.",
        "Panting flop": "Panting eases breath by breath, muscles trembling pleasantly, and a head rests heavy and happy on your foot.",
        "Palm warmth": "Skin, coat and heartbeat settle into one rhythm; your fingers feel each breath lift and fall.",
        "Leaning in": "Muscles soften under your palm, a sigh vibrates through ribs and into your wrist, and neither of you moves away.",
        "Happy sigh": "The sigh ends in a small contented sound, and your hand keeps its slow rhythm without being asked.",
        "Close together": "Your Joyomon's heartbeat, your own pulse in your fingertips, and the small sounds of settling fill the pause.",
        "Blanket nest": "The nest holds body heat quickly; nose or beak tucks toward tail or wing as the circling slows.",
        "Settling breath": "Exhales lengthen until the pause between breaths feels like part of the sleep itself.",
        "Dream twitches": "The twitches come in waves, chasing something wonderful through a dream you can feel but not see.",
        "Soft snores": "One snore catches, a sleepy grunt rearranges the head, and the rhythm resumes deeper than before.",
        "Long stretch": "The stretch travels the whole body, trembling at its furthest reach before releasing into a shake.",
        "Bright-eyed shake": "The shake rattles from nose to tail, sleep falling away with it, energy visibly refilled.",
        "Sniffing the ground": "Each sniff is assessed and rejected or approved; the chosen place gets one final, deliberate investigation.",
        "Circling once": "The circle tightens, steps shorten, and the hindquarters begin to lower with unmistakable purpose.",
        "Privacy given": "Your Joyomon glances back once, sees you respectfully looking elsewhere, and relaxes into the moment.",
        "Belly working": "Effort, pause, effort again: the whole body concentrates, tail lifting clear, until the pressure begins to move.",
        "Droppings landing": "The last piece lands, the smell is honest and animal, and the body gives a small shudder of completion.",
        "Relief sigh": "Tension drains from the flanks, breathing deepens, and bright eyes return: business concluded, dignity intact.",
        "Bag and scoop": "The bag's rustle, the scoop's scrape, the bin lid's clank: the unglamorous sounds of a responsible trainer.",
        "Hands washed": "Soap smell replaces earthy smell, skin squeaks clean, and you check your Joyomon's bottom is clean too.",
        // Pet care single-stage titles
        "Feed": "Dinner lands with a bowl knock, sniffing turns to enthusiastic eating, and the bowl ends licked clean.",
        "Water": "Fresh water laps rhythmically, ears twitch with swallows, and a head shake sprays the final droplets.",
        "Groom": "Brush strokes follow the coat, loose fluff drifts, and your pet melts under the steady attention.",
        "Bathe": "Warm water, bubbles to the chin, theatrical splashing, then towel, shake, and dignity restored.",
        "Play": "The toy arcs, chase skids round corners, tug-of-war tumbles, and panting happiness flops down beside you.",
        "Pat": "Your palm lands softly, warmth comes through, and your pet leans its whole weight into your hand.",
        "Rest": "Two turns, a curl into the warm spot, soft snoring, and one paw twitching after dream-butterflies.",
        "Privacy and clothing": "Elbows find knees, spine curls, abdominal pressure gathers low and heavy, and the first bowel wave rolls through.",
        "Bowel waves building": "Each wave squeezes harder than the last, rectum stretching, wind slipping out between cramps, sweat prickling your forehead.",
        "Last pieces and relief": "The sphincter closes slowly, belly deflates, and a shiver of relief runs from scalp to toes.",
        "Wiping clean": "Paper comes away brown, then streaked, then clean; skin stings faintly where you wiped most, then settles.",
        "Flush and handwash": "The trap gulps, cistern hisses refill, soap foam turns grey then white, and towel fibres catch on damp knuckles.",
        "Sitting and waiting": "Pelvic floor relaxes, nothing moves, and the cold seat slowly becomes merely a seat.",
        "Giving up gracefully": "Blood rushes back into compressed thighs, pins and needles fading as you stand.",
        "Urinating": "The stream's pitch changes as the bowl fills, splash-back mist cools your skin, and bladder pressure drains to zero.",
        "Stream tapering": "Abdominal muscles squeeze the final drops out one by one, each splash smaller than the last.",
        "Wipe, flush, wash": "Paper drops, clothing snaps back, flush roars, soap squeaks, towel dries: the whole sequence under three minutes.",
        "Wash basket drop": "Elastic leaves red lines that fade, skin cools, and the heap smells faintly of the day just lived.",
        "Legs into clothing": "Knees bend, heels stamp down, waistband snaps over hips with a soft elastic slap.",
        "Arms and shoulders": "Fabric drags over elbows, neckline pops over your head, hair resettles in static wisps.",
        "Fastenings checked": "Zip pull travels tooth by tooth, button edges click through holes, belt holes counted by fingertip.",
        "Smooth-down check": "Palms read wrinkles like braille, flattening each ridge until cloth lies quiet.",
        "Ready to go": "Weight shifts shoe to shoe, pockets patted in order, and the day can start.",
        "Lock checked": "Bolt metal is cold, the click travels through your wrist, and the room becomes yours alone.",
        "Clothing lowered": "Cool air raises goosebumps, fabric bunches at ankles, and you shuffle back until calves touch porcelain.",
        "Seat contact": "Thighs spread, weight settles through sitting bones, and the cold fades in a spreading warm patch.",
        "Bladder releases": "The first surge is almost painful with relief, stream hammering water, belly unclenching in layers.",
        "Stream drumming": "Echoes bounce tile to tile, ammonia stings your nose, and the bowl water turns pale yellow and foamy.",
        "Trickle and drops": "You lean forward, squeeze, wait, squeeze again, until silence proves the bladder empty.",
        "Paper wipe": "Paper texture drags, folds, wipes again, then falls silently into yellow water.",
        "Flush vortex": "The vortex drags paper down, trap gulps air, and refill water burbles back to level.",
        "Wind escapes": "Gas trumpets against porcelain, smell blooms, and your belly visibly softens.",
        "Bowel wave": "Cramps grip, release, grip harder; toes curl against the floor and breath hisses through teeth.",
        "Bearing down": "Face heats, veins stand, stool stretches you wide and begins its slow, inevitable exit.",
        "Stool passing": "Each piece breaks with a soft snap, plops, splashes your skin with cold droplets, smell overwhelming then familiar.",
        "Pause and breathe": "Sweat cools on your forehead, heart slows, and the next wave gathers deep in your pelvis.",
        "Final pieces": "Softer stool slides out almost without pushing, rectum empties, and lightness floods your abdomen.",
        "Paper checking": "Brown smears shrink wipe by wipe until paper stays white and skin feels clean, not merely wiped.",
        "Clothing restored": "Waistband over hips, shirt tucked, hands already reaching for soap before the lock.",
        "Waiting quietly": "Cistern drips count the seconds, thighs numb slightly, body refusing every invitation.",
        "False alarm": "Standing brings pins and needles, clothing restored, door unlocked, nothing lost but a minute.",
        "Paste on brush": "Paste gleams, mint vapour rises, and the first bristle contact spreads it in a cold smear.",
        "Front teeth circles": "Foam drips toward your chin, enamel squeaks, and mint fire spreads over gums.",
        "Back molars": "Cheek stretches, brush bangs the last tooth, and trapped food grit loosens.",
        "Gum line": "Gums tingle, tiny blood taste where you pressed hard, plaque line scrubbed away.",
        "Tongue scrub": "Coating lifts in a pale film, gag reflex threatens, then taste turns clean.",
        "Spit and rinse": "Foam splatters porcelain, cold water shocks mint-hot mouth, teeth feel polished glass.",
        "Tap running warm": "Steam dampens your face before water touches it, pipes ticking as they heat.",
        "Hands cupped": "Water weight pulls palms down, leaks tickle wrists, surface trembling.",
        "First splash": "Droplets fly into hair and ears, breath catches, skin wakes all at once.",
        "Rubbing clean": "Fingertips find oily nose creases, jawline stubble or smoothness, eyelids squeezed shut.",
        "Second splash": "Rinse water runs grey then clear, chin dripping a steady thread into the basin.",
        "Towel pat dry": "Towel presses, lifts, presses again; face emerges warm, pink and wide awake.",
        "Tap and soap": "Soap bar slicks and threatens to escape, foam mounting white and fragrant.",
        "Palms and backs": "Foam squeaks louder as grease lifts, hands sliding faster over each other.",
        "Between fingers": "Webs stretch, knuckles crack softly, foam reaches places water alone never does.",
        "Nails and wrists": "Nail edges scrape palms clean, wrist foam forms soapy bracelets.",
        "Rinse clear": "Bubbles race the drain, skin squeaks under fingertips, water finally runs transparent.",
        "Dry thoroughly": "Towel twists between fingers, damp patches vanish, hands smell of soap and cotton.",
        "Counter check-in": "Claws click the counter, names are called, and worried eyes follow Nurse Ana.",
        "Through to healing room": "Door seal sighs, hum deepens, and warm medicinal air escapes past your face.",
        "Warm healing light": "Heat pulses through the wall into your palm, chimes harmonising, bodies sighing.",
        "Happy squeaks": "Chirps multiply, tails thump, and a joyful shake rattles the healing room door.",
        "Machine winding down": "Hum spirals down, chimes ring once more, latch clicks open.",
        "Team returned": "They mob your legs, warm, bouncy, coats gleaming under your hands.",
        "Attendant greeting": "Palm warmth, a squeeze, an elbow offered, pace matched without a word.",
        "Seat found by touch": "Cushion sighs, cane rests against your knee, songbook settles heavy and familiar.",
        "Songbook opened": "Page edges whisper, piano bass notes vibrate through shoe soles.",
        "Voices around you": "Harmony presses against your back through the chair, breaths synchronised.",
        "Talk settling in": "Loop clarity puts the speaker inside your ear, scriptures landing one by one.",
        "Comments from the floor": "Microphone feedback chirps once, answers bloom from left, right and behind.",
        "Final song and prayer": "Last chord decays into ceiling, silence holds, heads bow around you.",
        "Tea and conversation": "Steam curls past your face, biscuit softens in tea, laughter nearby.",
        "Leaving": "Goodbyes by name, garden air, ramp descending, encouraged.",
    ]

    // MARK: - Battles

    /// Authored battle-event layers. Actor/target/move names and the
    /// occurrence count are woven in by battleDetail, so the same event
    /// later in one battle is described as it has moved on, never as a
    /// replay of the first wording.
    static let battleByKind: [String: String] = [
        "trainerStart": "Footsteps stop opposite you, a pod clicks open, and the challenge lands in your chest before the first call rings out.",
        "wildStart": "Grass, water or shadow parts around it; its breathing, footfalls and call place it in front of you before you choose a move.",
        "sendOut": "The pod opens with a bright snap, paws or wings find the ground, and a whole body shakes itself ready.",
        "switchOut": "A grateful call answers yours, footsteps retreat, and the pod light folds your partner safely away.",
        "switchIn": "Fresh feet hit the ground at a run, breath already quick, eyes or ears locked on the opponent.",
        "miss": "Air whistles past ears and feathers; the dodge scuffs dust or grass where a solid hit was expected.",
        "immune": "The attack washes over without purchase, like rain on oiled feathers, and the target does not even flinch.",
        "crit": "The blow finds the one unguarded angle; breath bursts out, legs buckle for a heartbeat, then catch again.",
        "superHit": "Impact drives through guard and stance alike, skidding feet backward and ringing through ribs and ground.",
        "weakHit": "The hit lands but sheds most of its force on the way in, a thud rather than a crash, stance barely shifting.",
        "plainHit": "Contact thuds home, breath grunts out, and both Joyomon reset their footing in the dust of the exchange.",
        "endured": "Knees dip, vision swims, then loyalty hauls the body upright for one more turn beside you.",
        "sleeping": "Breathing slows to a deep, even rhythm, ears twitching at dream sounds while the battle waits around it.",
        "woke": "Eyes snap open, head lifts, and the whole body comes back online in one startled shake.",
        "stunned": "Static crawls over skin and feathers; muscles lock, unlock, and refuse the command to move.",
        "flinched": "The startle runs nose to tail faster than thought, feet rooted for the one moment that mattered.",
        "confused": "Steps veer sideways, head swings at sounds that are not there, and balance argues with itself.",
        "confusionSelf": "A wild swing connects with its own shoulder; the yelp of surprise is half pain, half embarrassment.",
        "snappedOut": "The head shake clears in stages, gaze steadies, and footing becomes trustworthy again.",
        "lowCare": "Hunger, tiredness or a full bladder speaks louder than your voice; the need is honest and comes first.",
        "noMoves": "Every practised technique is spent, so what remains is raw heart, heaving flanks and refusal to quit.",
        "statusScorched": "Heat bites and lingers, singed smell rising while the burn keeps stinging after the flames die.",
        "statusPoisoned": "The poison seeps in with a cold ache, stomach churning as the toxin begins its slow work.",
        "statusStunned": "Crackling static locks joints in place, tiny shocks jumping muscle to muscle without permission.",
        "statusAsleep": "Eyelids droop mid-stance, knees soften, and sleep pulls the whole body down into dreaming.",
        "statusAlready": "The existing problem already has its grip; the new attempt slides off a body with no room for more.",
        "confuseApplied": "The world tilts for it: sounds arrive from the wrong side and its own feet become untrustworthy.",
        "statUp": "Posture straightens, breathing deepens, and confidence visibly rebuilds the stance from the ground up.",
        "statDown": "Shoulders sag under the pressure, steps shorten, and the earlier confidence drains out of the stance.",
        "statLimit": "The body has reached its honest limit; pushing further only makes muscles tremble in place.",
        "healMove": "Warmth spreads from belly to ears, wounds ease, breathing steadies, and colour returns to the stance.",
        "drain": "Energy streams back along the attack, the user's flanks filling out as the target sags.",
        "recoil": "The effort rebounds through the user's own joints, a jolt from shoulder to hip that costs real health.",
        "restMove": "Curled tight, breathing deep and slow, the body knits itself whole while sleep stands guard.",
        "typeChange": "Feathers, scales and scent shift together; even its call sounds different in its own throat.",
        "itemHeal": "Medicine tastes bitter, then warmth blooms through the belly and pain loosens its grip joint by joint.",
        "itemRevive": "A gasp, a blink, wobbling legs finding the ground: back from fainting with dignity mostly intact.",
        "itemCure": "The fever, toxin or static drains away, head clears, and a full-body shake throws off the last of it.",
        "podThrow": "The pod spins through the air, button clicking, light bursting open around the startled Joyomon.",
        "podWobble1": "The pod rocks once on the ground, light pulsing at its seam while something inside decides.",
        "podWobble2": "A second, slower rock; the clicking button holds, and your held breath starts to ache.",
        "podWobble3": "The third wobble is barely a tremble, the pod settling into stillness grain by grain.",
        "caught": "The click is final and kind; inside, a tired Joyomon curls up safe, and your heart thumps with relief.",
        "breakout": "Light bursts, the pod springs open, and the Joyomon lands shaking itself free, wild and unpersuaded.",
        "runSuccess": "Feet pound, grass whips your legs, and the wild call fades behind you into ordinary bush sounds.",
        "runFail": "It cuts across your path in a rush of wings or paws; escape closes like a door in your face.",
        "faintFoe": "Legs fold gently, breathing slows to rest, and the fainted Joyomon is safe, just spent.",
        "faintMe": "Your partner sinks down trusting you to catch the moment; you are already kneeling beside it.",
        "xp": "Experience settles like warmth after exercise, muscles remembering every exchange of the battle.",
        "levelUp": "Growth surges through bone and muscle, stance taller, call stronger, energy crackling at the edges.",
        "learnMove": "The new technique clicks into place in muscle memory, practised once in the air with delight.",
        "victory": "Battle noise drains away, your Joyomon turns to you panting and proud, and the quiet feels earned.",
        "defeat": "The last of your team rests; defeat tastes of dust and lessons, and healing comes before pride.",
        "encourage": "Kind words cross the battlefield like a hand offered; even fainted, it hears that it did well.",
        "recruit": "It gets up, shakes off the battle, and chooses you: footsteps coming closer, trust offered freely.",
        "hurtPoison": "Poison pulses through the belly in a cold wave, legs trembling as health drains away.",
        "hurtScorch": "The scorch flares with every movement, singed skin stinging fresh as heat bites again.",
        "trainerDefeated": "The trainer lowers their pods with a rueful laugh, respect replacing rivalry across the quiet field.",
        "nextFoe": "Another pod clicks, fresh footsteps land, and the battle finds its second wind.",
        "alreadyFull": "Health is already brimming; the offered healing washes over a body with nowhere to put it.",
        "nothingChanged": "The attempted change finds nothing to grip and dissolves, leaving the battle exactly as it was.",
        "cantRun": "The trainer's stance and the rules of the challenge close every exit; this battle finishes properly.",
        "cantCatch": "Another trainer's partner looks to its own person; the pod stays in your hand, unthrown.",
        "trainerLose": "The words come with a rueful smile and an offered handshake, defeat turning into respect before your eyes.",
        "cantUse": "The item stays unused; some things simply cannot help in the middle of a battle.",
    ]

    /// One concrete layer per attacking type: what that energy does to
    /// air, ground, feathers, scales and breathing as it lands.
    static let battleByType: [String: String] = [
        "plain": "Muscle and momentum do the work: feet skid, breath grunts out, and the ground takes the overflow.",
        "bush": "Leaves and vines crackle and whip, sap-sweet smell bursting as green force wraps and squeezes.",
        "water": "Water slams and sheets away in spray, soaking feathers to the skin and drumming the ground hollow.",
        "volcanic": "Heat rolls ahead of the blow, singeing smell rising, embers pattering down around scrambling feet.",
        "stone": "Stone grinds and thuds with quarry weight, grit spraying, the impact travelling up through every bone.",
        "earth": "The ground itself heaves, soil bursting upward, balance stolen from feet that trusted the earth.",
        "sky": "Wind tears past ears and feathers, pressure slamming sideways before the strike even arrives.",
        "song": "The note resonates in ribs and skull, harmonics stacking until the air itself seems to ring.",
        "night": "Darkness thickens around the strike, sound swallowed, then the hit arrives out of the hush.",
        "frost": "Cold bites through coat to skin, breath fogging, ice crystals crackling across feathers and ground.",
        "critter": "Legs, jaws and wings blur in a chitinous rush, tiny impacts arriving faster than they can be counted.",
        "storm": "Static lifts every feather before the crack; ozone stings the nose and muscles jump with the charge.",
        "ancient": "Deep-time weight lands like a falling cliff of years, dust of ages puffing from the impact.",
        "steam": "Scalding vapour billows and clings, hissing on cool ground, sulphur sharp at the back of the throat.",
        "encouraging": "Kindness lands with surprising force, warmth blooming in the chest even as the blow drives home.",
    ]

    public static func battleDetail(kind: String, actor: String = "",
                                    target: String = "", move: Move? = nil,
                                    occurrence: Int = 0) -> String {
        var base: String
        if kind == "move", let m = move {
            let typeLayer = battleByType[m.type.rawValue] ?? battleByType["plain"]!
            let how = m.cat == .physical ? "body behind it, feet driving through the ground"
                : m.cat == .special ? "energy gathering until the air around it hums"
                : "stance, breath and intent doing the work before any contact"
            base = "\(actor) commits to \(m.name) with \(how). \(m.desc) \(typeLayer)"
            if !target.isEmpty { base += " \(target) braces, breath held, as it arrives." }
        } else {
            base = battleByKind[kind] ?? battleByKind["plainHit"]!
            if !actor.isEmpty && !target.isEmpty && ["plainHit", "superHit", "weakHit", "crit"].contains(kind) {
                base = "\(target) takes it from \(actor): " + base.prefix(1).lowercased() + base.dropFirst()
            }
        }
        return base + battleProgression(kind: kind, occurrence: occurrence)
    }

    static func battleProgression(kind: String, occurrence: Int) -> String {
        guard occurrence > 0 else { return "" }
        let turns = [
            " This time the footing is surer, the lesson of the first exchange already in the muscles.",
            " Now fatigue shows in the breathing, and every movement costs a little more than before.",
            " The battlefield itself has changed: scuffed ground, scattered feathers, dust hanging in the air.",
            " Anticipation sharpens both sides; the feint before the real effort is almost audible.",
            " Sweat, spray or static has built up, making each contact land closer and rawer.",
            " Deeper into the battle, heartbeats thud through ribs between every exchange.",
            " The rhythm is known now, so the variation, when it comes, lands twice as hard.",
            " Near the end, reserves are spent honestly and what remains is pure heart.",
        ]
        if occurrence <= turns.count { return turns[occurrence - 1] }
        return " Exchange \(occurrence + 1) of this kind is no replay: health, footing, breathing and nerve have all shifted since the last one."
    }

    // MARK: - Cutscenes

    /// Concrete scene layers keyed by what the line is actually about.
    /// The speaker and the line's own content choose the layer; the
    /// occurrence count keeps a long scene from ever replaying wording.
    static let cutsceneByCue: [String: String] = [
        "welcome": "A handshake or a guided elbow, door sounds behind you, and a voice placing itself in the room so you can face it.",
        "home": "Kettle, floorboards and familiar smells wrap the words; home announces itself through every sense at once.",
        "mum": "Her voice carries the smile in it, hands busy with kai or washing while love does its ordinary work.",
        "lab": "Glass, gentle machinery hum and young Joyomon calls layer behind the words, each sound placed in the room.",
        "starter": "Small feet shuffle, calls answer each other, and choosing becomes listening with your whole body.",
        "badge": "The badge is cool and solid in your palm, its edges memorised by your thumb before it goes away safe.",
        "gym": "Chalk dust, wooden floors and training sounds echo off high walls while the challenge is laid down.",
        "battleChallenge": "Footsteps square up opposite you, a pod clicks in a hand, and your partner presses warm against your leg.",
        "rival": "Tama's grin is audible, shoes bouncing with energy he cannot keep still, friendship and rivalry in one voice.",
        "egg": "The egg is warm and fragile in both hands, your fingers spread to cradle its whole curve.",
        "ranger": "Boots on the track, radio crackle, and a ranger's steady voice taking charge of the moment.",
        "harbour": "Gulls cry, ropes creak against bollards, and harbour water slaps the wharf piles below the words.",
        "cages": "Cage doors clang open one by one, wings burst upward, and freed calls scatter across the harbour sky.",
        "geyser": "Steam hisses and sulphur stings your nose while hot ground ticks and bubbles beneath the boardwalk.",
        "drill": "The drill's rumble dies in stages, metal ticking as it cools, geothermal steam reclaiming the quiet.",
        "mountain": "Thin cold air, wind worrying your jacket, and gravel shifting under boots on the sacred slope.",
        "waterfront": "Harbour wind tugs at coats and hair, gulls wheeling overhead, city noise rolling behind the confrontation.",
        "boat": "The boat's engine deepens, wake slaps the hull, and harbour sounds slide away astern.",
        "ferry": "Deck vibration hums through your shoes, sea air fills your lungs, and gulls escort the crossing.",
        "seals": "Seal barks echo off wet rocks, surf booms in the gullies, and salt spray mists your face.",
        "shore": "Waves drag shingle with a rattling sigh, foam hissing around rocks as the tide works.",
        "eagle": "Wingbeats whoosh overhead like slow sails, cliff echoes throwing the great cry back and forth.",
        "net": "Net cords snap and sing through the air, then fall slack as the trap fails.",
        "kiwi": "A kiwi call pierces the night bush, then another answers, and the whole forest seems to listen.",
        "moa": "Ferns brush aside, huge feet press the earth softly, and an ancient calm fills the hidden valley.",
        "aurora": "Cold night air, breath fogging, and the southern lights described while the island sleeps around you.",
        "credits": "Music carries the names, your Joyomon settle warm against you, and the journey replays in sounds and smells.",
        "thanks": "Gratitude lands with a handshake or a hug, voices warm, nobody rushing the moment away.",
        "gift": "Wrapping crackles, ribbon slides, and the gift's weight and shape are learned by hand before it is named.",
        "heal": "The healing machine hums its kind tune, pods click in and out, and rested calls answer brighter.",
        "clinic": "Clean smells, soft beeps and Nurse Ana's unhurried voice make the clinic feel safe before anything happens.",
        "travel": "Timetables are read aloud, tickets tap the counter, and the journey assembles itself in sounds and times.",
        "shop": "Till chimes, shelves and counters mapped by hand, prices spoken clearly before anything is chosen.",
        "food": "Kai smells arrive first: hot pastry, coffee, baking, and your stomach answers before your mouth does.",
        "villain": "A yellow jacket rustles, boots shift on gravel, and menace tries to sound bigger than it is.",
        "syndicate": "The Syndicate name tightens the air; your Joyomon presses closer and the bush sounds go quiet.",
        "town": "Street sounds rebuild the town around the words: traffic, birds, doors, distant voices greeting each other.",
        "track": "Boots on packed earth, bush closing in green and damp, birdsong marking the way ahead.",
        "river": "River water talks over stones beside the path, cool air rising off its surface onto your face.",
        "volcano": "Warm ground, sulphur on the wind, and the mountain's slow breathing under every word.",
        "island": "Sea on every side, wind in the trees, and island quiet wrapping the conversation.",
        "phone": "The phone warms against your ear, voice close enough to hear breath and smile between words.",
        "meeting": "Chairs, songbooks and kind voices settle around you, the hall's acoustics carrying every word clearly.",
        "prayer": "Heads bow, breathing softens, and quiet holds the room like a held hand.",
        "song": "Voices rise together, harmony vibrating through chair backs and ribs alike.",
        "hospital": "Monitors beep softly, trolley wheels roll past, and staff voices keep the ward calm and explained.",
        "doctor": "Paper, keyboard and a clinician's careful voice; results given slowly enough to truly hear.",
        "weather": "Wind, rain or sun makes itself felt on skin and jacket while the words describe what is coming.",
        "night": "Night bush sounds layer up: ruru, insects, distant surf, and cool air pooling around your ankles.",
        "morning": "Birds start up outside, kettle clicks on, and morning light warms one side of your face.",
        "farewell": "A hug or handshake held a beat longer, footsteps receding, and the door sound that ends the visit.",
        "question": "The question hangs in the air with a held breath; you can hear the asker waiting, hopeful.",
        "exclaim": "The exclamation bursts out with a laugh or a gasp, energy spilling into the room around it.",
        "narration": "The scene settles around the words: ground underfoot, air on skin, and the place making its own sounds.",
        "dialogue": "Voice, breath and small movements place the speaker in front of you as the words land.",
    ]

    public static func cutsceneDetail(speaker: String?, text: String,
                                      index: Int = 0, total: Int = 1,
                                      occurrence: Int = 0) -> String {
        let cue = cutsceneCue(speaker: speaker, text: text)
        var base = cutsceneByCue[cue] ?? cutsceneByCue["dialogue"]!
        if let who = speaker, !who.isEmpty, cue == "dialogue" || cue == "question" || cue == "exclaim" {
            base = "\(who) is right there as it is said: " + base.prefix(1).lowercased() + base.dropFirst()
        }
        // Position in the scene changes the layer: openings establish,
        // middles deepen, closings settle. Combined with occurrence,
        // no two lines of one cutscene share wording.
        let beat: String
        if total > 1 && index == 0 { beat = " The scene opens around you, place and people arranging themselves by sound and touch." }
        else if total > 1 && index == total - 1 { beat = " The scene settles as it closes, last sounds lingering before ordinary life resumes." }
        else if index > 0 { beat = " The moment deepens rather than repeats: breathing, footing and attention have all shifted since the last line." }
        else { beat = "" }
        var out = base + beat
        if occurrence > 0 {
            out += " Heard again in this scene, it lands differently: your body remembers the first time, and the details around it have moved on (pass \(occurrence + 1))."
        }
        return out
    }

    static func cutsceneCue(speaker: String?, text: String) -> String {
        let t = text.lowercased()
        let who = (speaker ?? "").lowercased()
        func has(_ words: [String]) -> Bool { words.contains { t.contains($0) || who.contains($0) } }
        if has(["credits", "the end of the story", "thank you for playing"]) { return "credits" }
        if has(["moa"]) { return "moa" }
        if has(["pouākai", "pouakai", "great eagle", "eagle"]) { return "eagle" }
        if has(["kiwi egg", "egg"]) { return "egg" }
        if has(["kiwi call", "kiwi"]) && has(["call", "night", "hear"]) { return "kiwi" }
        if has(["cage"]) { return "cages" }
        if has(["drill"]) { return "drill" }
        if has(["net"]) { return "net" }
        if has(["seal"]) { return "seals" }
        if has(["aurora", "southern lights", "glowing skies"]) { return "aurora" }
        if has(["badge"]) { return "badge" }
        if has(["gorse syndicate", "syndicate"]) { return "syndicate" }
        if has(["victor", "stacey", "grant marsh", "grunt", "yellow jacket"]) { return "villain" }
        if has(["tama"]) { return "rival" }
        if has(["mum", "mere", "my darling", "hug"]) { return "mum" }
        if has(["professor kingi", "anahera", "lab"]) { return "lab" }
        if has(["choose", "starter", "seven young"]) { return "starter" }
        if has(["ranger"]) { return "ranger" }
        if has(["geyser", "geothermal", "sulphur", "mud pool"]) { return "geyser" }
        if has(["volcan", "cone", "erupt"]) { return "volcano" }
        if has(["maunga", "mountain", "summit", "tongariro"]) { return "mountain" }
        if has(["harbour", "wharf"]) { return "harbour" }
        if has(["waterfront"]) { return "waterfront" }
        if has(["ferry", "cook strait", "foveaux"]) { return "ferry" }
        if has(["boat", "ship", "sail"]) { return "boat" }
        if has(["shore", "beach", "surf", "coast"]) { return "shore" }
        if has(["river", "waikato"]) { return "river" }
        if has(["track", "trail", "bush"]) { return "track" }
        if has(["island", "rakiura", "stewart"]) { return "island" }
        if has(["gym", "gym leader"]) { return "gym" }
        if has(["battle", "challenge you", "let's see", "shall we"]) { return "battleChallenge" }
        if has(["clinic", "nurse ana"]) { return "clinic" }
        if has(["heal", "rested", "fighting fit"]) { return "heal" }
        if has(["hospital", "ward"]) { return "hospital" }
        if has(["doctor", "results", "blood pressure"]) { return "doctor" }
        if has(["kingdom hall", "meeting", "watchtower", "ministry"]) { return "meeting" }
        if has(["prayer", "pray"]) { return "prayer" }
        if has(["sing", "song"]) { return "song" }
        if has(["gift", "present", "unwrap"]) { return "gift" }
        if has(["travel desk", "coach", "flight", "fly", "ticket"]) { return "travel" }
        if has(["shop", "dairy", "buy", "price", "till"]) { return "shop" }
        if has(["pie", "coffee", "kai", "breakfast", "lunch", "dinner"]) { return "food" }
        if has(["phone", "ring me", "call me"]) { return "phone" }
        if has(["rain", "wind", "storm", "sunny", "cold", "warm"]) { return "weather" }
        if has(["night", "dark", "stars"]) { return "night" }
        if has(["mōrena", "morning", "wake up"]) { return "morning" }
        if has(["ka kite", "goodbye", "haere rā", "see you"]) { return "farewell" }
        if has(["thank", "kia ora rawa", "grateful"]) { return "thanks" }
        if has(["welcome", "kia ora"]) { return "welcome" }
        if has(["home", "house", "bedroom", "kitchen"]) { return "home" }
        if speaker == nil { return "narration" }
        if text.contains("?") { return "question" }
        if text.contains("!") { return "exclaim" }
        return "dialogue"
    }

    /// Evolution beats, each with its own layer.
    public static func evolutionDetail(kind: String, name: String, occurrence: Int = 0) -> String {
        let lines: [String: String] = [
            "opening": "Light and warmth pour off \(name), body stretching and reshaping, call rising in pitch as the change takes hold.",
            "cancelPrompt": "The shimmer holds its breath around \(name); your voice, steady and kind, is the anchor either way.",
            "cancelled": "The light settles back into the familiar shape, \(name) shaking itself out, relieved and entirely itself.",
            "complete": "New size, new strength, new call: \(name) tests the changed body with a stretch that cracks every joint happily.",
            "newCall": "The new call rings out deeper and surer, echoing off the surroundings while \(name) listens to itself, delighted.",
            "typeChange": "Scent, texture and energy shift together; \(name) feels different under your hand and proud of it.",
            "learned": "The new move is tried once in the air, muscle memory clicking into place with a pleased chirp.",
        ]
        let base = lines[kind] ?? lines["opening"]!
        return occurrence > 0 ? base + " This time the change carries the memory of every battle and kindness that led here." : base
    }

    /// Service start/finish layers, so even instant services and the
    /// outcome line carry Extreme detail, not only the staged middle.
    public static func serviceOutcomeDetail(kind: BuildingKind, name: String, place: String) -> String {
        "Leaving \(place) after \(name), your body reports the difference honestly: breathing, posture, skin and mood all shifted from when you arrived, bag and cane back in hand, door sounds closing behind you."
    }
}
