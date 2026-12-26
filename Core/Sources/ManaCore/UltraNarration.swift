// SPDX-License-Identifier: GPL-2.0-or-later
// Concrete sensory narration for graphic/ultra/extreme description intensity.
//
// Charlie, 2026-12-25: ultra mode had "no real descriptions, just
// repetitives" — generic tails about smells/textures/heartbeat being
// noticeable, appended to every stage. This file replaces those tails
// with what is actually happening in that specific action: what hands,
// water, food, tools, rooms and bodies are doing, what it smells and
// sounds like, and how it changes over the minutes it takes. No line
// here names the intensity setting; the setting is chosen in Settings,
// the scene itself is simply described.
import Foundation

public enum UltraNarration {

    /// How much concrete detail to add for an intensity. Ultra gets the
    /// full detail on every stage; graphic gets it on alternate stages;
    /// vivid gets the first sentence only; gentle gets none.
    public static func decorate(_ narration: String, detail: String,
                                intensity: String, index: Int,
                                extremeDetail: String = "") -> String {
        switch intensity {
        case "extreme":
            // Extreme is Ultra's concrete action detail plus a second
            // action-specific layer (ExtremeNarration), never a label
            // or a shared tail.
            return extremeDetail.isEmpty ? narration + " " + detail
                : narration + " " + detail + " " + extremeDetail
        case "ultra":
            return narration + " " + detail
        case "graphic":
            return index % 2 == 0 ? narration + " " + detail : narration
        case "vivid":
            let first = detail.split(separator: ".", maxSplits: 1).first.map(String.init) ?? detail
            return narration + " " + first + "."
        default:
            return narration
        }
    }

    /// When the same action comes round again in one scene (another
    /// bite, another rinse), say how it has moved on instead of
    /// repeating the first description word for word.
    static func progression(occurrence: Int) -> String {
        guard occurrence > 0 else { return "" }
        let turns = [
            " It feels different this time round: your body has settled into the rhythm of it.",
            " By now the first strangeness has worn off and you notice smaller things instead.",
            " Minutes in, your breathing is slower and your shoulders have dropped.",
            " This pass is easier than the first; your hands know where everything is.",
            " Warmth has built up gradually, the way it does when nothing is rushed.",
            " You are well into it now, and the sounds around you have become familiar.",
            " The effort shows in small ways: a deeper breath, a shift of weight, a quiet sigh.",
            " Nearer the end, everything feels looser, warmer and more finished than at the start.",
        ]
        return turns[min(occurrence - 1, turns.count - 1)]
    }

    // MARK: - Services (BuildingSounds)

    public static func serviceDetail(kind: BuildingKind, title: String,
                                     occurrence: Int = 0) -> String {
        // Some titles mean different things in different places
        // ("Arriving" at a café table vs at the front door).
        let group: String
        switch kind {
        case .cafe, .pub, .food, .dairy, .big, .clothes, .books, .shop: group = "food"
        case .vet, .pet: group = "vet"
        default: group = kind.rawValue
        }
        let base = serviceByTitle["\(group)|\(title)"] ?? serviceByTitle[title]
            ?? serviceByKind(kind, title: title)
        return base + progression(occurrence: occurrence)
    }

    static let serviceByTitle: [String: String] = [
        // Shared opening/closing
        "Arriving": "The door sighs shut behind you, cutting the street noise off. Inside air smells different straight away, and your cane finds the counter edge, a chair leg, then clear floor.",
        "Checking in": "Your name is found on the list, keys tap, and a chair is pulled out for you. You park your bag against your leg where your hand can check it without thinking.",
        "Settling in": "You shift until the seat takes your weight evenly, coat and bag stowed, feet flat. The room's small sounds sort themselves out: a clock, a fan, somebody moving in the next room.",
        "Finishing up": "Tools are put down one by one, a final check is done by touch and by asking you, and the chair creaks as you get ready to stand.",
        "Payment": "The eftpos machine beeps, you find the raised dot on the five key by touch, and the receipt printer chatters out its little paper tongue.",
        "Thanking and leaving": "Hands are shaken, the door is held, and street air hits your face again — cooler, louder, smelling of rain or hot pavement depending on the day.",
        // Massage
        "Warm oil": "The oil is warmed first, so it lands as heat rather than a cold shock, smelling faintly of lavender. It slicks across your skin and the first glide is almost frictionless.",
        "Shoulders": "Thumbs press into the trapezius knots either side of your neck; each knot resists, then gives with a deep ache that fades into warmth. Your jaw unclenches without you deciding to.",
        "Neck": "Your head is cradled and turned a few degrees at a time. The stretch runs from behind your ear down into your shoulder blade, and you hear your own breathing slow.",
        "Upper back": "Palms travel from spine to shoulder blades in long strokes, skin warming under the friction. A tight band across the middle back crackles faintly as it lets go.",
        "Lower back": "Slow pressure either side of the spine, never on it. The ache is deep and good; your stomach gurgles as your whole middle relaxes.",
        "Arms": "Each arm is lifted, supported and worked from shoulder to wrist. Muscles you forgot you had announce themselves, then quieten.",
        "Hands": "Your palm is opened flat, thumbs pressing the fleshy pads, each finger drawn out gently. Tingling runs to your fingertips as blood moves back in.",
        "Legs": "Calves first: squeezing up towards the knee, finding the sore spots from walking. The table creaks softly each time weight shifts.",
        "Feet": "Thumbs walk the arch of your foot, pressing the ball and heel. Toes are circled one by one; your whole leg twitches, then melts.",
        "Scalp": "Fingertips make slow circles through your hair, nails barely grazing. Goosebumps run down your arms and your ears ring faintly with relaxation.",
        "Resting": "The blanket is tucked back over you and the therapist steps away. Your heartbeat is loud in your ears, the room smells of oil and clean linen, and nobody hurries you up.",
        // Hair
        "Cape on": "The cape settles cool and light over your shoulders, fastened with a snap at the neck. A strip of tissue tucks inside the collar to catch stray hairs.",
        "Hair washed": "You lean back into the basin, its curve cold against your neck, then warm water pours over your scalp. Shampoo foams up smelling of coconut, fingertips scrubbing in circles.",
        "Rinsing": "Water runs from forehead to nape in a warm sheet, carrying the foam away. The basin gurgles, and your hair squeaks faintly when fingers run through it clean.",
        "Combing": "A wide comb draws through wet hair in sections, tugging gently at tangles. Water drips from the ends onto the cape with soft ticks.",
        "First snips": "Scissors open and close in a crisp rhythm right behind your ears — snip, snip, pause — and cut hair tickles as it slides down the cape.",
        "Sides": "The comb lifts, scissors work up the sides, and fingertips check the length by feel. Your ears feel suddenly cooler where hair used to cover them.",
        "Top": "Hair is lifted between two fingers and cut above them, section after section. Little offcuts dust your forehead and get brushed away.",
        "Fringe and edges": "Clippers buzz around your ears and neckline, vibrating against the bone. The edge feels clean and sharp when you run a finger along it later.",
        "Drying": "The dryer roars warm against your scalp while a round brush pulls sections smooth. The smell of warm hair fills the air around the chair.",
        "Final check": "Your own hand travels over the shape — back, sides, top — while the stylist describes the finish. No long bits, no surprises.",
        "Brushing off": "A soft brush sweeps your neck and shoulders, and the cape comes off with a shake. Loose hairs still itch faintly inside your collar.",
        // Dental
        "Chair reclines": "The chair motor hums and you tip backwards, feet rising, until you are nearly lying down. The light swings over with a click, bright even through closed eyelids.",
        "Bib on": "A paper bib is clipped around your neck, crinkling, and tinted glasses settle on your nose. The tray beside you clinks with metal instruments.",
        "First look": "Gloved fingers ease your cheek aside; a small mirror taps tooth to tooth with tiny metallic clicks while numbers are called to the nurse.",
        "Mirror check": "The mirror goes right to the back molars, cold metal against your tongue. You taste latex and mint from the gloves.",
        "Cleaning": "The scaler buzzes in short bursts, vibrating through your jawbone, scraping tartar away in gritty flakes. Water sprays and the suction slurps it up.",
        "Rinse": "You sit up enough to swill pinkish water and spit into the swirling bowl. Your mouth tastes of metal, mint and clean.",
        "Suction": "The suction tube hooks inside your cheek, pulling air and water with a whoosh. Your cheek sucks in against it until it is moved.",
        "Polishing": "A rubber cup spins gritty paste over each tooth; it starts sandy, then the tooth surface turns glassy smooth under your tongue.",
        "Bite check": "Coloured paper between your teeth, bite down, grind side to side. The marks show where the bite lands heavy.",
        "Advice": "The dentist talks you through it with the chair half-raised: what was done, what to watch, when to come back. Your lips feel stretched and dry.",
        "Chair rises": "The chair hums you upright again and the room tilts back to level. Your mouth tingles, teeth feeling strangely smooth and new.",
        // Doctor / health / hospital
        "Sitting down": "The chair is found by touch, bag at your feet, cane hooked where it will not trip anyone. Paper sheeting crinkles under you if it is an examination couch.",
        "Talking it through": "You tell it in your own order while keys tap quietly. Being listened to without interruption lowers your shoulders more than you expected.",
        "Blood pressure": "The cuff wraps snug around your upper arm and inflates until your pulse thuds against it, then sighs down in stages while numbers are read aloud.",
        "Listening": "The stethoscope disc is cold through your shirt at first, then warms. You breathe in and out on request, chest rising under the pressure.",
        "Checking": "A thermometer beeps under your tongue or in your ear, a clip squeezes your fingertip and glows, and your pulse is counted against a watch.",
        "Examination": "Hands press, tap and listen, always warned first. Tender spots make you flinch and say so; that information matters and is written down.",
        "Results": "Numbers are translated into plain words: what is normal, what is not, what it means for you. Time is left for the questions that arrive slowly.",
        "Plan agreed": "The plan is built with you, not handed down: medicines, follow-ups, who rings whom, and what should make you seek help sooner.",
        "Summary": "The summary is prepared in your chosen format and read back, so nothing important lives only on a screen you cannot see.",
        "Standing up": "You stand slowly, let any dizziness pass, collect bag and cane by touch, and are guided to the door with a hand offered, not grabbed.",
        // Pharmacy
        "At the counter": "The counter edge meets your hand, a bell or a voice greets you, and your name is asked. Shelves behind smell of soap, vitamins and cardboard.",
        "Checking the script": "Each item is checked against the list aloud, strengths and quantities repeated, so a mistake has nowhere to hide.",
        "Counting": "Tablets click onto a counting tray, spatula flicking them into fives. The rattle tells you roughly how many before the number is said.",
        "Labelling": "The label printer whirs; dosage instructions are read slowly, morning and night, with food or without, exactly as printed.",
        "Tactile marker": "A raised dot or rubber band goes on the bag or bottle, placed where your thumb will find it at home in the dark.",
        "Questions": "You ask about side effects and timing; answers come plainly, with the important warnings repeated twice.",
        "Bagging up": "Bottles knock together in the paper bag, receipt folded on top. The bag's weight in your hand matches what you expected.",
        // Cafe / food / shops
        "Menu read aloud": "Specials first, then the menu, prices included. Smells from the kitchen — coffee, baking, something frying — argue their own case.",
        "Ordering": "Your order is repeated back word for word, milk and sugar and size, so what arrives is what you asked for.",
        "Preparing": "The espresso machine screams steam into milk, cups clink on saucers, and your name or table number is called over the noise.",
        "food|Arriving": "A plate or cup is set down with a soft ceramic knock, and its position is described: cup handle at three o'clock, plate straight in front of you.",
        "First taste": "Heat, salt, sweetness or bitterness lands all at once. Steam carries the smell up as you lean in, and the first mouthful is always the most honest.",
        "Eating and drinking": "Cutlery finds edges by touch, bites are sized by feel, and conversation or quiet fills the gaps. The cup gets lighter each time you lift it.",
        "food|Checking in": "Staff pause at the table: everything all right, anything else needed. You are asked, not assumed about.",
        "Last of it": "The last bite is scraped together, the last sip is mostly foam or dregs, and you sit a moment with the satisfied heaviness of it.",
        "Paying": "Till keys clatter, the total is read aloud before you pay, and change is counted into your palm coin by coin.",
        // Sports
        "Changing": "Locker door clangs, your things go in by touch in a set order — shoes below, bag above — so they can be found again without sight.",
        "Warm-up": "Marching on the spot, arms circling, joints loosening with small clicks. Your heart rate climbs and breathing deepens.",
        "First exercise": "The movement is described, your hands are placed where they should be, and repetitions are counted aloud so you never lose the number.",
        "Second exercise": "A different muscle group burns this time. Sweat starts at your hairline; the instructor corrects your form with a word, not a grab.",
        "Water break": "Cold water gulps down, breathing slows, and you report honestly how the body feels — good tired, or warning-sign tired.",
        "Main set": "Repetitions stack up, muscles trembling near the end of each set. Encouragement is specific: two more, nearly there, last one.",
        "Cool-down": "Stretches are held while breathing out slowly; tight places ease by degrees. The floor mat is cool through your clothes.",
        "Shower and change": "Hot water over worked muscles, soap, then dry clothes that feel wonderful. That good tired glow follows you out the door.",
        // Library / museum / theatre / worship / hall / park / house
        "Being welcomed": "Doors, seats, toilets and exits are pointed out in words and by a guided walk, so the room has a map in your head before anything starts.",
        "Finding your place": "Your seat is found by hand — backrest, armrest, cushion — and your bag goes under it where your feet can guard it.",
        "Beginning": "Voices settle, a hush or a bell marks the start, and the room's acoustics tell you its size: echo, carpet, high ceiling.",
        "The main part": "It unfolds in sound: voices near and far, movement you can track by ear, description filling the gaps your eyes would have covered.",
        "A quiet moment": "Nothing is asked of you. You listen to the building itself — breathing, fabric, a distant door — and simply be there.",
        "The best part": "The bit everyone will talk about afterwards lands, and the room reacts around you: laughter, gasps, applause rolling like weather.",
        "Wrapping up": "Thanks are said, chairs scrape, conversations restart at full volume, and goodbyes are aimed at you by name.",
        "Leaving": "You are guided back the way you came, cane sweeping familiar ground now, everything accounted for before the door.",
        // Lodging
        "Room tour by touch": "Bed edge, bathroom door, kettle, phone, light switches — each is put under your hand in turn, with distances counted in steps.",
        "Unpacking": "Clothes go in drawers in a fixed order, toiletries line the basin, chargers find sockets. The room becomes navigable by memory.",
        "Shower": "Strange taps, learned by touch: which way is hot, how the shower head angles. Steam fills the little bathroom and the mirror fogs.",
        "lodging|Resting": "The bed is firmer or softer than home, the building ticks and murmurs through walls, and your body decides it can stop travelling now.",
        "Sleeping": "Unfamiliar night sounds — corridor footsteps, a distant lift, plumbing — wake you briefly, then sleep takes you again.",
        "Morning shower": "Hot water, hotel soap smelling of somebody else's idea of luxury, and the day starts whether you are ready or not.",
        "Breakfast": "Options are described, plates are carried for you, and coffee arrives hot. Other guests murmur over toast and news.",
        "Checking out": "The bill is read aloud line by line, key handed back, and transport is confirmed before you step outside.",
        // Vet / pet
        "On the table": "Your Joyomon is settled on the steel table, claws scrabbling a little, a treat given for bravery. The room smells of disinfectant and other animals.",
        "vet|Listening": "The stethoscope moves over ribs while the vet narrates: heart strong, lungs clear. Your Joyomon leans against your hand for reassurance.",
        "Checking teeth": "Lips are lifted, teeth tapped and counted. Breath, tartar and gum colour are all reported in plain words.",
        "Feeling joints": "Each leg is flexed and extended, joints felt for swelling or pain. A flinch is noted; a relaxed sigh is noted too.",
        "Weighing": "Onto the scales, a beep, and the number is read aloud with what it means — up, down, or just right.",
        "vet|Advice": "Food, exercise, medicine and warning signs are talked through slowly, with time for your questions.",
        "Treat and goodbye": "A final treat crunches, collar tags jingle, and your Joyomon shakes itself all over, glad to be done.",
        // Default service
        "Explaining": "What will happen is explained in order, with how long each part takes, so there are no surprise touches or noises.",
        "Tools ready": "Tools and materials are laid out and named as they are picked up; you can hear the difference between metal, plastic and paper.",
        "The work begins": "The first real sounds of the job start — tapping, humming, clicking — and your body settles into being looked after.",
        "Halfway check": "Work pauses; progress is described honestly, including anything that is taking longer than expected.",
        "The detailed part": "This is the fiddly bit, done slowly. Small sounds, careful movements, and explanations before anything touches you.",
        "Shelves by touch": "Book spines bump under fingertips, braille labels raised and readable, shelf ends marking each bay.",
        "Choosing a book": "Blurbs are read, covers described, and the chosen book's weight settles into your hands.",
        "Issuing at desk": "Scanner beeps, card taps, and each issued item is named as it lands in your bag.",
        "Due dates read aloud": "Dates are spoken slowly, repeated, and sent to your phone before you leave the desk.",
        "Bagging books": "Books stack spine-to-spine so the bag hangs balanced from your shoulder.",
        "Tactile exhibit": "Cold bronze, carved wood or woven flax under your palms, edges and textures telling the story.",
        "Audio guide": "The guide voice sits in one ear while the real room sounds continue in the other.",
        "Host story": "The host's voice drops for the good part, and the room leans in with you.",
        "Hands on history": "Replica weight, worn handles and rough fibres pass hand to hand around the group.",
        "Quiet gallery": "Floorboards creak, a distant door closes, and the exhibits rest in silence around you.",
        "Audio description headset": "Earpiece settles, volume is checked, and the describer's voice tests clear and close.",
        "Lights down": "Audience rustle dies, a hush spreads, and the first note or line lands in darkness.",
        "First act": "Actors' voices place them left, right, near and far; description fills the visual gaps.",
        "Interval": "Chairs flip, chatter blooms, ice-cream wrappers crackle, toilets are pointed out.",
        "Second act": "Tension tightens the room's breathing; laughter and gasps arrive as one wave.",
        "Applause": "Clapping crashes, feet stamp, and bows are described as the cast lines up.",
        "Office sign-in": "Pen, badge clip and a friendly voice; the sign-in book is guided under your hand.",
        "Classroom sounds": "Pencils scratch, chairs scrape, young voices answer the roll one by one.",
        "Teacher greeting": "The kaiako's handshake, names of helpers, and the class greeting you together.",
        "Playground": "Balls bounce, ropes slap asphalt, and delight shrieks from every corner.",
        "Hall echo": "Footsteps boom in the high space, piano notes hang, chairs stack with clatters.",
        "Questions answered": "Answers come plainly, forms read aloud, nothing assumed or rushed.",
        "Talk and listening": "The speaker's voice carries clearly, pages turn, and the room listens together.",
        "Path under cane": "Cane tip reads gravel crunch, grass softness, root bumps and smooth concrete in turn.",
        "Bench rest": "Bench slats under thighs, sun or shade on your face, leaves moving overhead.",
        "Birdsong": "Tūī clicks and whistles, bellbird chimes, sparrows chatter underneath.",
        "Toilet block": "Grab rails, room to turn, lock, flush and handwash: three minutes at most for urinating.",
        "Picnic table": "Rough timber, kai unwrapped by touch, ducks quacking their hopeful supervision.",
        "Fresh air stretch": "Arms up, spine lengthening, grass and tree smell filling your lungs.",
        "Doorstep greeting": "Door opens on warm house air, cooking smells and a welcoming voice.",
        "Hallway guided": "Walls, door frames and carpet changes map the house under your trailing hand.",
        "Kettle on": "Water roars into the kettle, switch clicks, rising hiss builds to the boil.",
        "Cuppa and biscuits": "Cup warmth in both hands, biscuit snap, tea taste exactly right.",
        "Stories": "Voices around the table, laughter, and the street's history retold.",
        "Toilet shown": "Lock, grab rail, basin and towel are placed under your hand in order.",
        "Identity checked": "Card edges, keyboard taps, and your details read back for confirmation.",
        "Forms read aloud": "Paper rustles, each clause read, pauses left for your questions.",
        "Numbers explained": "Figures are spoken digit by digit, then as totals, until they make sense.",
        "Signature guided": "A finger rests at the line's start; your signature flows from there.",
        "Receipt printed": "Printer chatters, warm paper curls, and every line is read back.",
        "Device handed over": "The device leaves your hands, weight and case described as received.",
        "Fault described": "You describe the fault; the technician repeats it back accurately.",
        "Diagnosis": "Test beeps, fan noise, keyboard taps, then the cause explained plainly.",
        "Tools and parts": "Screwdrivers, spudgers and parts are named as they are laid in a row.",
        "Repair under way": "Screws tick into a tray, clips pop, connectors click home one by one.",
        "Testing together": "Buttons pressed in turn, sounds checked, your hands confirming the fix.",
    ]

    static func serviceByKind(_ kind: BuildingKind, title: String) -> String {
        // Concrete per-place detail for any stage without its own entry,
        // varied by title so two stages never share a tail.
        let pools: [BuildingKind: [String]] = [
            .massage: ["The table is warm through the sheet, and quiet music sits under the sound of slow breathing.",
                       "Oil-slick hands glide, pause on a knot, and wait for the muscle to surrender."],
            .hair: ["Hairdryers roar and stop around the salon, and the air smells of shampoo and warm hair.",
                    "Cut hair tickles your neck despite the cape, and scissors keep up their snip-snip rhythm."],
            .dental: ["The suction slurps, instruments clink on the tray, and your jaw aches from staying open.",
                      "Mint, latex and metal flavours mix while the light stays bright through your eyelids."],
            .cafe: ["Cups clink, milk steams, and coffee smell wraps around your table.",
                    "Chairs scrape and conversation hums while your drink cools to drinking temperature."],
            .hospital: ["Monitors beep in the background, trolleys roll past the door, and curtains swish on their rails.",
                        "Antiseptic smell, squeaky floors, and staff explaining each step before it happens."],
        ]
        if let pool = pools[kind] {
            return pool[(title.hashValue & Int.max) % pool.count]
        }
        return "The room's own sounds carry on around you — doors, voices, footsteps — while this part is done carefully and explained as it goes."
    }

    // MARK: - Daily life (LifeSim)

    public static func dailyDetail(family: String, title: String,
                                   occurrence: Int = 0) -> String {
        let base = dailyByTitle["\(family)|\(title)"] ?? dailyByTitle[title]
            ?? dailyByFamily(family, title: title)
        return base + progression(occurrence: occurrence)
    }

    static let dailyByTitle: [String: String] = [
        // Eating
        "Unwrapping": "The wrapper crackles and tears, and the smell escapes all at once — that first breath tells you if it is fresh, hot, or both.",
        "First bite": "Teeth break the surface, texture gives way, and flavour floods in. Temperature registers on your tongue before taste does.",
        "Chewing": "Your jaw works in a steady rhythm, food breaking down, saliva doing its quiet chemistry. Crunching echoes inside your own head.",
        "Swallowing": "The mouthful slides down, throat muscles rippling, and a warm weight arrives in your stomach.",
        "Next bite": "This bite is different — more filling, less crust, a hotter centre. You adjust your grip by touch so nothing escapes.",
        "A sip alongside": "Cold or hot liquid washes the mouthful down and resets your taste buds for the next bite.",
        "Stomach settling": "The hollow ache eases. Your stomach gurgles, then quietens, and hunger stops shouting over everything else.",
        "Last bites": "Crumbs are gathered by fingertip, the final piece is smaller than you hoped, and you chew it slowly to make it last.",
        "Settling in": "You find your rhythm: bite, chew, swallow, breathe. The food's smell settles around you like a small weather system.",
        "Halfway": "Half gone, measured by weight in your hand. Your stomach has stopped grumbling and started purring instead.",
        // Drinking
        "Lifting the cup": "The cup's weight and temperature tell you how full it is before it reaches your lips. You lift with both hands if it is hot.",
        "Smelling": "Steam or cold vapour carries the smell up: coffee, tea, juice, or plain clean water.",
        "First sip": "Liquid coats your tongue and throat; if it is fizzy, bubbles prickle your nose and make your eyes water slightly.",
        "Next sip": "Slower this time, tasting properly. Thirst retreats a little further with each swallow.",
        "Setting it down": "The cup lands with a soft knock exactly where your hand left the space for it, handle turned the way you like.",
        "Last drop": "You tip the cup right back for the final mouthful, then set it down empty with a satisfied sigh.",
        "Drinking": "Sip by sip the dryness leaves your mouth and throat, and your whole body feels more human.",
        "Nearly finished": "The cup is light now, the last sips warmer or flatter than the first, and thirst is a memory.",
        // Shower
        "Water on": "The pipes knock, then water bursts out cold enough to make you flinch, warming by degrees until steam starts to rise.",
        "Temperature": "You turn the mixer a fraction at a time, testing with your hand, until the water is hot without scalding. Steam thickens around your face.",
        "Temperature just right": "The water drums on your shoulders and runs down your back in warm rivulets. You stand there a moment just enjoying it.",
        "Wet hair": "Water soaks your hair flat, streams over your ears, and drips off your nose. The shower's roar fills your head.",
        "Shampoo": "Shampoo foams between your fingers, smelling of mānuka and lemon, and you massage it into your scalp with both hands, nails scratching gently.",
        "Washing your hair": "Bubbles slide down your neck and shoulders. Your scalp tingles where fingertips have worked, and foam crackles softly near your ears.",
        "Scrubbing": "Soap lathers slick over arms, chest, back and legs; the flannel rasps pleasantly over skin. Hard-to-reach places get extra attention.",
        "Washing everywhere": "Lather everywhere, even behind your ears and between your toes. Steam makes breathing feel thick and warm.",
        "Rinsing hair": "You tip your head back and let water sheet through your hair until it runs clear and squeaks between your fingers.",
        "Rinsing everywhere": "You turn slowly under the spray, rinsing every bubble away. Skin feels squeaky and new, and the drain gurgles below.",
        "Rinsing off": "Last of the soap swirls away around your feet. You linger under the hot water a few breaths longer than necessary.",
        "Water off": "The tap squeaks shut, the roar stops, and sudden quiet arrives with dripping and steam. Cool air finds your wet skin.",
        "Water off, towel time": "Drip, drip from the shower head. You reach for the towel by memory and wrap up before the chill gets in.",
        "Towelling": "The big towel rubs rough and warm over your head, back and legs. Skin tingles pink, and the bathroom smells of soap and steam.",
        // Optislim
        "Packet opening": "The sachet tears with a crisp rip and a puff of powdery smell — chocolate, vanilla, or whatever this one claims to be.",
        "Powder pouring": "Powder streams into the shaker in a soft dusty fall, some of it escaping onto your fingers, gritty and sweet-smelling.",
        "Water pouring": "Cold water splashes over the powder, turning it to sludge at the bottom before the lid goes on.",
        "Lid clicking": "The lid clicks shut and you check the seal with a squeeze, because a leaking shaker is a disaster you only need once.",
        "Shaking": "Shake shake shake — the ball inside rattles, your arms work, and the sloshing thickens as powder dissolves.",
        "Texture check": "A cautious first taste: smooth or lumpy, thin or porridge-thick. Your face delivers the verdict before words do.",
        "Drinking on": "Sip by sip the shake goes down, coating your mouth, stomach filling with a heavy, settling fullness.",
        "Last mouthful": "The final thick mouthful, then water swirled in the shaker to rinse it, because dried shake smells dreadful by tomorrow.",
        // Travel
        "Boarding": "The step up is found with your cane, a handrail is put under your hand, and the vehicle's warm, fuel-and-people smell closes around you.",
        "Sitting down": "The seat is found by touch, bag stowed against your legs, cane where your hand expects it. The seat fabric is warm from the last passenger.",
        "Setting off": "The engine note rises, the floor vibrates through your shoes, and your body sways as the vehicle pulls away and turns the first corner.",
        "On the way": "Road noise rolls underneath, stops and starts mark the route, and you count turns and landmarks by sound and sway.",
        "A bump or stop": "Brakes sigh, doors hiss open, footsteps and voices shuffle, then the doors thump shut and you are moving again.",
        "Traffic lights": "Cars brake to a stop on red, indicators click for turning traffic, then engines rise as the light goes green. Pedestrian beeps tick fast for the crossing.",
        "Nearly there": "The vehicle slows, turns are familiar now, and you gather your bag and cane ready to stand without rushing.",
        "Arriving": "Doors open onto street air and noise. You step down carefully, cane finding the kerb, and orient yourself by sound.",
        // Care
        "Approaching": "You approach slowly, talking softly, hand held low to be sniffed. Warm breath and whiskers investigate your fingers.",
        "First touch": "Fur, feathers or scales under your palm, body heat coming through. A heartbeat thumps fast or slow depending on the creature.",
        "The care itself": "Brush, cloth or hands work gently and thoroughly; loose hair or dust comes away, and your Joyomon leans into the attention.",
        "Reaction": "Happy sounds, wiggles, a tail thumping or wings fluttering — the verdict is clear without a word of it being visual.",
        "care|Finishing": "A final pat, a check by touch that everything is done, and your Joyomon shakes itself, refreshed.",
        "Dinner is served": "The bowl knocks down, food smell blooms, and your Joyomon arrives at a run, skidding to a stop at the bowl.",
        "Munching away": "Crunching and happy eating sounds fill the room; the bowl slides a little with every eager mouthful.",
        "All gone": "The bowl is licked in circles until it shines, then a hopeful face lifts toward you in case seconds exist.",
        "Fresh water": "The tap runs cold over your fingers, the bowl fills and settles, and drinking begins before you straighten up.",
        "Lap, lap, lap": "Tongue laps rhythmically, ears twitching with every swallow, droplets splashing the mat around the bowl.",
        "Thirst quenched": "A last lap, a head shake spraying droplets, and a satisfied sigh from a thoroughly watered friend.",
        "Brush out": "Brush bristles flex under your thumb, your Joyomon leans in early, and loose fluff starts drifting free.",
        "Brushing": "Long strokes follow the lie of the coat, tangles ease out, and melting relaxation spreads under your hand.",
        "Smart as paint": "A final polish behind the ears, coat lying smooth, and pride radiates from the freshly groomed result.",
        "care|Warm water": "Water runs warm over your wrist first, splashes erupt on entry, and most of them land on you.",
        "Scrub-a-dub": "Bubbles climb to chin height, gentle scrubbing works through the coat, and splashing turns theatrical.",
        "Rinse and towel": "Bubbles rinse away, the towel wraps tight, one enormous shake follows, then dignity is restored.",
        "Ready?": "The flax ball squeaks in your hand, a crouch wiggles with anticipation, and attention locks on completely.",
        "Chase!": "The toss arcs, feet or wings scramble after it, corners skid, and the prize returns triumphant.",
        "Tug and tumble": "Friendly tugging, a tumble, panting happy sounds, and a flop down pleased with everything.",
        "Curling up": "Two turns round, nose tucked toward tail or wing, and the warm spot accepts the whole curled shape.",
        "Fast asleep": "Soft snoring, one paw twitching after dream-butterflies, breathing slow and even against the blanket.",
        "care|Waking up": "A long stretch, a wide yawn, joints and feathers or fur rearranging, and refreshed attention finds you.",
        "A gentle pat": "Your palm lands softly, warmth comes through the coat, and your friend leans its weight into your hand.",
        "Nuzzle": "A nuzzle presses into your palm, a happy sigh follows, and closeness needs no further translation.",
        "Finding the spot": "You lead your Joyomon to a suitable private spot: grass, tray or clinic corner, and wait without rushing.",
        "Settling to go": "Circling, sniffing, then the settle: hindquarters lower, tail lifts clear, breathing concentrates.",
        "Defecating": "Droppings pass in firm pieces with soft thuds, earthy smell rising; you look away and praise quietly.",
        "Cleaning up": "Bag knotted or tray scooped, bin lid clanks, hands washed with soap, and the spot left clean.",
        "care|Feed": "Dinner lands with a bowl knock, sniffing turns to enthusiastic eating, and the bowl ends licked clean.",
        "care|Water": "Fresh water laps rhythmically, ears twitch with swallows, and a head shake sprays the final droplets.",
        "care|Groom": "Brush strokes follow the coat, loose fluff drifts, and your pet melts under the steady attention.",
        "care|Bathe": "Warm water, bubbles to the chin, theatrical splashing, then towel, shake, and dignity restored.",
        "care|Play": "The toy arcs, chase skids round corners, tug-of-war tumbles, and panting happiness flops down beside you.",
        "care|Pat": "Your palm lands softly, warmth comes through, and your pet leans its whole weight into your hand.",
        "care|Rest": "Two turns, a curl into the warm spot, soft snoring, and one paw twitching after dream-butterflies.",
        "care|Toilet": "A private spot, circling, droppings passed with dignity, clean-up done properly and hands washed.",
        "Sniffing dinner": "Warm food smells rise first; whiskers, ears or antennae angle toward the bowl while a hopeful sound escapes.",
        "First mouthfuls": "Teeth, beak or jaws work through the texture, crumbs or juice escaping at the corners before a tongue retrieves them.",
        "Chewing rhythm": "Jaw muscles flex under your resting hand, breaths slip in between mouthfuls, and the bowl shifts with each eager push.",
        "Bowl nudging": "Ceramic or metal scrapes softly, feet brace for leverage, and your hand steadies the bowl without interrupting.",
        "Licking the corners": "Wet licking sounds circle the rim, pause, then return to one stubborn patch until it finally gives way.",
        "Full-belly sigh": "Warmth radiates through the flank under your palm, breathing slows, and a small burp or contented chirp slips out.",
        "Bowl set down": "Water sloshes against the sides, a few cold droplets land on your fingers, and eager feet hurry closer.",
        "First laps": "Tongue or beak dips and lifts, ripples knock the bowl edge, and swallows follow in rapid succession.",
        "Drinking deeply": "Throat muscles ripple under your hand, breaths pause between swallows, and the bowl grows lighter by feel.",
        "Droplets flying": "Cold specks land on your hands and face, the mat darkens with splashes, and drinking resumes undeterred.",
        "Bowl checked": "Your fingertip finds the surface lower than expected; the jug glugs and fresh water swirls the remainder clear.",
        "Watered and bright": "Droplets drip from whiskers or beak, breathing is easy, and bright attention returns to you.",
        "Coat checked by hand": "Fur, feathers or scales pass under your palm in changing textures; a flinch or a lean tells you where to be careful.",
        "Behind the ears": "Short strokes loosen dust and loose hair; eyes half-close and the head tilts to give you the better angle.",
        "Along the back": "The coat parts and settles in waves, loose fluff lifting free and drifting down to the floor.",
        "Tangles easing": "A knot resists, loosens fibre by fibre, then releases; your Joyomon sighs instead of flinching.",
        "Loose fluff gathered": "Soft handfuls compress between your fingers, smelling of warm animal and dust, ready for the bin.",
        "Coat lying smooth": "Your palm glides without catching, skin warm beneath, and your Joyomon turns to present the other side hopefully.",
        "Testing the water": "Warmth spreads over the thin skin of your wrist, steam curls up, and the tap adjusts by fractions.",
        "Wetting the coat": "Water runs in rivulets over shoulders and back, dripping from belly, tail and chin in steady streams.",
        "Soap through the coat": "Bubbles build and pop against your fingers, the smell turning clean and mild as lather reaches the skin.",
        "Belly and paws washed": "Each paw is lifted, pads and between-toe grit scrubbed gently, while your Joyomon balances against your arm.",
        "Drying the ears": "Terry cloth presses into each crease, your Joyomon shakes mid-dry, and droplets patter across the floor.",
        "Shake and settle": "Water flies in a fine arc, the coat stands up in damp spikes, and a happy sigh follows the effort.",
        "Crouch and wiggle": "Weight shifts paw to paw, breath quickens, and every muscle points at the toy in your hand.",
        "Eyes on the toy": "Head turns with your hand, ears or antennae angled forward, body coiled like a spring.",
        "Corner skid": "A slide, a bump against furniture, then recovery and acceleration, toy squeaking as it is seized.",
        "Toy caught": "Proud footsteps return, the toy drops at your feet, and hopeful eyes or nudges ask for another throw.",
        "Friendly wrestling": "Paws push without claws, play-growls or chirps stay soft, and your Joyomon checks your face between tumbles.",
        "Panting flop": "Sides heave, tongue or beak open, heartbeat thudding fast under your hand before it slows.",
        "Palm warmth": "Body heat comes through coat or feathers, and the breathing under your hand slows to match yours.",
        "Leaning in": "The lean grows heavier as trust takes over, head turning to guide your fingers to the exact spot.",
        "Happy sigh": "Eyes close, ears relax, and the whole body goes pleasantly heavy against you.",
        "Close together": "Warmth is shared between you, breathing synchronised, the room quiet around the two of you.",
        "Blanket nest": "Fabric rustles, a warm hollow forms, and circling feet pat the bedding into exactly the right shape.",
        "Settling breath": "Your hand rises and falls on the flank, each breath deeper than the one before.",
        "Dream twitches": "A foot paddles, an ear flicks at dream sounds, and a muffled squeak escapes without waking.",
        "Soft snores": "Snore, pause, snore: the blanket rises and falls, and the room feels safer for the sound.",
        "Long stretch": "Front legs reach, back arches, toes or wing-tips spread, and joints click softly in sequence.",
        "Bright-eyed shake": "Ears flap, coat or feathers resettle, and alert attention returns to you and the room.",
        "Sniffing the ground": "Nose or sensory organs sweep the grass, tray or corner, checking scents before committing.",
        "Circling once": "Feet shuffle through grass or litter, tail or wings adjusting balance as the body turns.",
        "Privacy given": "Birdsong, wind or room tone fills the pause; no rushing, no fuss, just patient waiting.",
        "Belly working": "Flanks tense and ease under the coat, a small grunt or sigh marking each push.",
        "Droppings landing": "Firm pieces drop one by one into grass or litter; you note the healthy consistency without a word of fuss.",
        "Relief sigh": "Hind feet kick grass or litter backward in the ancient ceremony, then a proud shake follows.",
        "Bag and scoop": "Warmth through the bag, the knot pulled tight, litter or grass left clean behind you.",
        "Hands washed": "Lather works between fingers and under nails, rinses clear, and the towel finishes the job.",
        // Sleep
        "Lying down": "The mattress takes your weight, blanket is pulled up and arranged, pillow punched into shape. The day's aches announce themselves, then fade.",
        "Breathing slows": "Breaths lengthen, the house ticks and settles, and sounds from other rooms get further away.",
        "Drifting": "Thoughts loosen and slide; dream fragments arrive as sounds and feelings rather than pictures.",
        "Deep sleep": "Your body does its quiet repair work: muscles slack, breathing deep and even, the occasional dream twitch.",
        "Waking": "You surface slowly, warm and fuzzy, mouth dry, and stretch until joints click. Morning sounds tell you the time before any clock does.",
        // Generic daily
        "Getting ready": "Everything is laid out in reach and in order, so your hands can work without hunting. Nothing is rushed.",
        "The main part": "Sounds and textures change as you go — water, fabric, skin, tools — each step announced by feel before it is finished.",
        "Checking": "You check by touch and by asking yourself honestly how it is going, then adjust and carry on.",
        "Finishing touches": "The last small jobs are done properly, everything put back where it belongs, and you enjoy it being finished.",
        "Beginning": "You begin step by step, hands learning the shape of the task as you go.",
        "Continuing": "The rhythm of it settles in; small sounds mark progress better than any clock.",
        "Finishing": "Done properly, checked by touch, and put away. A small job finished well.",
        "Privacy and clothing": "The lock clicks, the room smells faintly of disinfectant and paper, and the seat takes your weight with a small creak.",
        "Bowel waves building": "Your abdomen tightens and releases in slow peristaltic waves, each one pushing stool lower and making the urge harder to ignore.",
        "Last pieces and relief": "The final pieces drop with softer plops, your sphincter relaxes, and the hollow lightness spreads up through your ribs.",
        "Wiping clean": "Paper drags over skin, folds catch what is left, and each check comes away cleaner until there is nothing to see or feel.",
        "Flush and handwash": "Water roars, porcelain gurgles, then soap foam squeaks between your fingers and the towel leaves your hands dry and smelling clean.",
        "Sitting and waiting": "The cistern drips, the seat warms under you, and your body stays stubbornly quiet.",
        "Giving up gracefully": "Clothing rustles back into place, the lock turns, and fresh air meets you at the door.",
        "Urinating": "Hot urine leaves your body in a steady arc, drumming the bowl water and sending up a sharp ammonia smell.",
        "Stream tapering": "The flow pulses weaker, stops, starts once more, and the last drops fall with tiny splashes.",
        "Wipe, flush, wash": "Paper, clothing, flush, soap and towel follow in a practised sequence, each sound distinct in the tiled room.",
        "Wash basket drop": "Fabric lands in a soft heap, elastic snaps free, and cool air moves over bare skin.",
        "Legs into clothing": "Toes find leg holes, fabric bunches at the knees, then slides smooth over thighs and hips.",
        "Arms and shoulders": "Sleeves swallow your arms, the neckline settles, and shoulder seams are tugged into line by touch.",
        "Fastenings checked": "Zip teeth mesh one by one, buttons pop through holes, and the waistband sits level all round.",
        "Smooth-down check": "Palms travel chest, belly and back, flattening wrinkles and finding the one twisted seam.",
        "Ready to go": "Shoes, pockets checked, collar straight: dressed, comfortable and ready for the street.",
        "Lock checked": "The bolt slides home with a metallic click and the handle refuses to turn. Privacy secured.",
        "Clothing lowered": "Buttons and waistband give way, fabric pools clear of the bowl, and skin meets cool bathroom air.",
        "Seat contact": "Cold porcelain-plastic bites for a second, then body heat wins and the seat feels ordinary.",
        "Bladder releases": "Pelvic muscles let go and the held-back pressure surges out all at once.",
        "Stream drumming": "Splashing echoes off tile and porcelain, droplets misting, smell rising sharp and unmistakable.",
        "Trickle and drops": "Dribble, pause, dribble: your bladder squeezes out its last millilitres before you dare stand.",
        "Paper wipe": "Folded paper presses, wipes, folds again, and drops into the bowl without a sound.",
        "Flush vortex": "Water crashes in, spins everything down the trap, then the cistern refills with a long hiss.",
        "Wind escapes": "Gas bubbles out warm and noisy, carrying the first earthy warning of stool behind it.",
        "Bowel wave": "A cramp rolls from belly to back passage, squeezes hard, then melts away and leaves you waiting.",
        "Bearing down": "Abdominal muscles brace, breath pushes down, and the stool stretches the opening as it starts to pass.",
        "Stool passing": "Piece after piece breaks free, plops, splashes faintly, and the smell thickens until your nose adjusts.",
        "Pause and breathe": "You sit upright, breathe slowly, wipe sweat from your forehead, and let the next wave build.",
        "Final pieces": "Softer stool follows the firm pieces, then mucus-slick last fragments, then nothing but relief.",
        "Paper checking": "Each wipe is inspected by feel and smell, paper folded to a clean face until it stays clean.",
        "Clothing restored": "Waistband up, fastenings done, shirt smoothed, and soap already waiting at the basin.",
        "Waiting quietly": "Drips, pipes and your own breathing fill the minute while your body decides against it.",
        "False alarm": "No stream, no stool, no drama: just a locked door, a cold seat and a handwash.",
        "Paste on brush": "Mint paste sits in a glossy ribbon, smell sharp enough to clear your nose.",
        "Front teeth circles": "Foam whitens your lips, bristles squeak over enamel, and mint burns pleasantly.",
        "Back molars": "The brush head bumps cheeks and tongue reaching the last molars, scrubbing grooves clean.",
        "Gum line": "Bristles massage the gum edge in tiny strokes, loosening plaque where teeth meet flesh.",
        "Tongue scrub": "The brush drags over your tongue, coating lifting, taste turning from stale to mint.",
        "Spit and rinse": "Foam splatters the basin, cold water swishes, and your tongue glides over glass-smooth teeth.",
        "Tap running warm": "Pipes knock, water temperature climbs, and steam begins to fog the mirror you cannot see.",
        "Hands cupped": "Water pools in your palms, leaking in bright threads between fingers.",
        "First splash": "Warm water slaps your face, runs into ears and collar, and shocks sleep out of your skin.",
        "Rubbing clean": "Palms circle cheeks and forehead, fingertips work around nose and jaw, skin squeaking.",
        "Second splash": "Clean water sheets off your chin, carrying soap and sleep-grime into the basin.",
        "Towel pat dry": "Towel fibres drink the droplets, face left warm, pink and tingling.",
        "Tap and soap": "Soap slicks your palms, foam building white between fingers under warm water.",
        "Palms and backs": "Hands slide over each other, foam squeaking, every surface coated.",
        "Between fingers": "Interlaced fingers saw back and forth, webs and knuckles scrubbed thoroughly.",
        "Nails and wrists": "Nail tips rake opposite palms, thumbs rotate in fists, wrists get soapy cuffs.",
        "Rinse clear": "Foam spirals down the drain until skin squeaks and water runs clear.",
        "Dry thoroughly": "The towel works between each finger, leaving hands warm, dry and faintly soap-scented.",
        "Counter check-in": "Names, levels and condition are read aloud while your team waits, tails thumping the counter.",
        "Through to healing room": "The door sighs, machine hum rises, and disinfectant-and-warm-fur smell drifts out.",
        "Warm healing light": "Chimes layer over the hum, warmth pulses through the wall, and small bodies relax.",
        "Happy squeaks": "Squeaks turn to chirps, paws scrabble happily, and someone shakes all over.",
        "Machine winding down": "Pitch falls, chimes space out, and the healing room door latch clicks.",
        "Team returned": "Warm bodies press against your legs, coats smooth, breathing easy, energy back.",
        "Attendant greeting": "A warm handshake, your name remembered, an offered elbow at exactly your pace.",
        "Seat found by touch": "Chair backs guide your hand, cushion dips, songbook weight lands on your lap.",
        "Songbook opened": "Pages fan, print is large, and the piano introduction rolls through the floor.",
        "Voices around you": "Harmony surrounds you, breaths taken together, your voice carried in the middle.",
        "Talk settling in": "Hearing loop clarity, scripture pages turning in a soft wave, pens scratching notes.",
        "Comments from the floor": "The microphone travels hand to hand, answers arriving from every side of the hall.",
        "Final song and prayer": "The last chord rings in the ceiling, then stillness holds for prayer.",
        "Tea and conversation": "Urn steam, biscuit crumbs, cup warmth in both hands, conversation blooming.",
        "Off with the old": "Old clothes peel away, skin prickles, and the wash basket receives the day.",
        "On with the new": "Fresh fabric slides over skin, seams found by touch, everything right way round.",
        "Snuggling down": "Blanket weight settles, pillow cool against your cheek, body sinking into the mattress.",
        "Drifting off": "Breathing lengthens, house sounds fade, and sleep pulls you under in stages.",
        "Nearly morning": "Birdsong threads through curtains, bladder nudges, and the blanket feels too warm.",
        "Relief": "Pressure gone, belly light, shoulders dropping as you breathe out slowly.",
        "Wash and dry": "Soap, scrub, rinse, towel: hands clean enough to eat with, smelling of soap.",
        "Top teeth": "Upper teeth get small circles front and back, foam building minty and thick.",
        "Bottom teeth": "Lower teeth and tongue-side surfaces are scrubbed until they squeak.",
        "Rinse": "Cold water swishes, spit splatters, mint freshness floods your mouth.",
        "Warm water": "Warm water fills cupped hands, steam curling up past your chin.",
        "Splash!": "Water hits your face in a warm slap and runs down your neck.",
        "Pat dry": "Towel pats cheeks and forehead until skin is dry and awake.",
        "Soap and scrub": "Foam squeaks between palms, fingers, thumbs and wrists for twenty honest seconds.",
        "Rinse and dry": "Rinse water carries foam away, towel leaves hands dry between every finger.",
        "Handing them over": "Warm bodies leave your arms, Nurse Ana's voice reassuring, machine hum starting.",
        "Healing": "Chimes and warm light do their work behind the door, squeaks growing happier.",
        "Nearly done": "The hum fades, paws patter, and someone shakes themselves all over.",
        "Greeting": "Handshakes and names, your preferred seat asked about, never assumed.",
        "Finding a seat": "Chair backs under your trailing hand, cushion taking your weight, loop clear.",
        "Singing": "Piano chords vibrate through the floor and voices rise on every side.",
        "Prayer": "Breathing softens around you and quiet feels held, kind and unhurried.",
        "Public talk": "Scriptures read clearly through the loop, pages turning, notes being taken.",
        "Watchtower study": "Answers come from across the hall and each person is thanked by name.",
        "Ministry arrangements": "Groups, times and lifts home are announced so nobody is left guessing.",
        "Cleaning and tea": "Chairs stack, vacuum hums, urn boils, biscuits arrive with conversation.",
        "Leaving": "Goodbyes in the foyer, ramp under your cane, gate clicking behind you.",
    ]

    static func dailyByFamily(_ family: String, title: String) -> String {
        let pools: [String: [String]] = [
            "eat": ["Flavour, temperature and texture change from bite to bite; your stomach fills by degrees.",
                    "Chewing echoes in your head, and the smell of the food stays with you between bites."],
            "drink": ["Each swallow cools or warms your throat, and the cup grows lighter in your hand.",
                      "Thirst retreats sip by sip; you can feel it in your mouth, then your whole body."],
            "shower": ["Steam thickens, water drums on skin, and soap smell fills the small room.",
                       "Hot water runs in rivulets, skin tingles pink, and the drain gurgles below."],
            "travel": ["The vehicle sways and vibrates, stops and starts marking the route by feel.",
                       "Engine, brakes and doors tell the story of the journey without a window."],
            "care": ["Warmth and heartbeat come through your hand; your Joyomon settles under the attention.",
                     "Small happy sounds and movements answer every gentle thing you do."],
            "sleep": ["Breathing slows, the house settles, and the blanket's weight keeps you anchored.",
                      "Dreams arrive in sound and feeling while your body repairs itself quietly."],
        ]
        if let pool = pools[family] {
            return pool[(title.hashValue & Int.max) % pool.count]
        }
        return "Your hands, ears and nose track every step of it, and the minutes pass at their real pace."
    }
}
