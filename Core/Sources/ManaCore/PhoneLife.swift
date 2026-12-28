// SPDX-License-Identifier: GPL-2.0-or-later
// 1.4.5: in-game phone calls and texts, a full Windows laptop setup with
// Narrator and NVDA, gentle sicknesses with recovery, and Parallel
// Blindness-style description intensity (Gentle / Vivid / Graphic).
import Foundation

public struct PhoneMessage: Codable, Equatable {
    public var contactID: String
    public var incoming: Bool
    public var text: String
    public var day: Int
    public var minutes: Int
    public init(contactID: String, incoming: Bool, text: String, day: Int, minutes: Int) {
        self.contactID = contactID; self.incoming = incoming; self.text = text; self.day = day; self.minutes = minutes
    }
}

public struct PhoneContact: Equatable {
    public let id: String
    public let name: String
    public let number: String
    public let greeting: String
    public let topics: [(String, String)]
    public let textReplies: [String]
    public static func == (a: PhoneContact, b: PhoneContact) -> Bool { a.id == b.id }
}

public enum PhoneContacts {
    public static let all: [PhoneContact] = [
        PhoneContact(id: "Mum", name: "Mum Mere", number: "027 555 0192",
                     greeting: "Kia ora love, it's Mum. Have you eaten? Dinner is at six, and give Akira and Nala a pat from me.",
                     topics: [("Tell Mum about your Joyomon", "Oh, wonderful. Bring them home for a pat and a proper feed."),
                              ("Ask what's for dinner", "Kūmara, greens, and something sweet afterwards if you're good."),
                              ("Say you love her", "I love you too, darling. Always.")],
                     textReplies: ["Love you, darling. Text me when you're home.", "Ka pai. Don't forget to eat and drink.", "Give your Joyomon a pat from Mum."]),
        PhoneContact(id: "Nikau", name: "Nikau", number: "022 555 0143",
                     greeting: "Yo! Nikau here. Race you to the dairy when you're home. Last one there is a rotten kūmara!",
                     topics: [("Challenge Nikau to a battle", "You're on! My team has been training. Well, mostly napping, but still."),
                              ("Ask about school", "School was fine. I traded a shiny card for two biscuits. Best deal ever."),
                              ("Tell a joke", "Ha! That's terrible. Tell Mum, she'll pretend not to laugh.")],
                     textReplies: ["lol classic", "race you home", "bring snacks pls"]),
        PhoneContact(id: "Kingi", name: "Professor Kingi", number: "021 555 0177",
                     greeting: "Kia ora, Professor Kingi speaking. How is your JoyoDex coming along?",
                     topics: [("Ask for research advice", "Observe first, battle second. A Joyomon who trusts you shows you far more."),
                              ("Report a rare sighting", "Fascinating. Note the place, the weather and the time. Science thanks you."),
                              ("Ask about evolution", "Kindness, food, rest and adventure. Evolution is a whole life, not one moment.")],
                     textReplies: ["Excellent observation. Keep notes.", "Ka pai. Science is proud of you.", "Come by the lab when you can."]),
        PhoneContact(id: "Tama", name: "Tama", number: "027 555 0119",
                     greeting: "Tama here. I'm not late, everyone else is early. What's up?",
                     topics: [("Arrange a rematch", "Rematch accepted. This time my team actually listened to me in training."),
                              ("Ask where Tama is", "Somewhere with tall grass and questionable snacks. Living the dream."),
                              ("Encourage Tama", "Hey. Thanks. You're a good rival and a better friend.")],
                     textReplies: ["rematch soon, no excuses", "my team says hi. loudly", "you're alright, you know that?"]),
        PhoneContact(id: "Rewi", name: "Uncle Rewi", number: "021 555 0164",
                     greeting: "Kia ora, Uncle Rewi. Kettle's on if you're passing. How's the adventure?",
                     topics: [("Ask for a story", "When I was your age, a kererū stole my sandwich and looked me dead in the eye."),
                              ("Ask about the garden", "Kūmara are thriving. Come and help harvest when you're home."),
                              ("Say thanks", "Any time, love. Whānau looks after whānau.")],
                     textReplies: ["Kettle's on, love.", "Garden says hi.", "Proud of you."]),
        PhoneContact(id: "Lynkz", name: "NorthAble Lynkz", number: "09 555 0130",
                     greeting: "Kia ora, NorthAble Lynkz. Music, cooking, computers, art, gym and outings today. What sounds good?",
                     topics: [("Ask about computer skills", "Bring your laptop. We'll set up voices, soundfonts and shortcuts together."),
                              ("Ask about the outing", "Accessible van, good kai, and plenty of time. No rushing anyone."),
                              ("Book a day", "Booked in. We'll save you a seat and a cuppa.")],
                     textReplies: ["You're booked in. See you soon!", "Bring your laptop for computer skills.", "Cuppa will be ready."]),
        PhoneContact(id: "OnenZ", name: "One NZ", number: "777",
                     greeting: "Kia ora, One NZ. Your fictional in-game account is in good shape.",
                     topics: [("Check your balance", "Your plan and phone balance are in the One NZ app, with the next bill day."),
                              ("Ask about coverage", "5G in town, 4G on the road, and a friendly signal bar almost everywhere."),
                              ("Thank One NZ", "Ngā mihi. Enjoy your iPhone.")],
                     textReplies: ["One NZ: your account is up to date.", "One NZ: enjoy 5G.", "One NZ: ngā mihi."]),
    ]
    public static func get(_ id: String) -> PhoneContact { all.first { $0.id == id } ?? all[0] }
}

public struct Sickness: Equatable {
    public let id: String
    public let name: String
    public let days: Int
    public let gentle: String
    public let vivid: String
    public let graphic: String
    public let care: String
}

public enum Sicknesses {
    public static let all: [Sickness] = [
        Sickness(id: "cold", name: "A cold", days: 3,
                 gentle: "You have a cold. Your nose is blocked and you feel tired.",
                 vivid: "A cold has moved in: blocked nose, scratchy throat, sneezes arriving like surprise visitors.",
                 graphic: "Your nose is running like a faulty tap, your throat feels raw as sandpaper, and every sneeze rattles your ribs and makes your eyes water. Tissues are now a food group.",
                 care: "Rest, fluids, tissues and kindness. No heroics today."),
        Sickness(id: "flu", name: "The flu", days: 4,
                 gentle: "You have the flu. You feel achy, hot and very tired.",
                 vivid: "The flu has flattened you: aching muscles, chills, a pounding head and energy leaking away.",
                 graphic: "Your muscles ache like you wrestled a fence, chills shiver through you under the blanket, your head throbs with every heartbeat, and even sitting up feels like climbing stairs in wet gumboots.",
                 care: "Bed, fluids, small kai when you can, and let people look after you."),
        Sickness(id: "gastro", name: "Gastroenteritis", days: 2,
                 gentle: "You have gastro. Your tummy is upset and you need rest and fluids.",
                 vivid: "Gastro has your stomach churning and urgent trips to the toilet planned without asking you.",
                 graphic: "Your stomach is churning like a cement mixer full of soup, gurgling loudly, cramping in waves, and sending you hurrying to the toilet with a bucket as your loyal companion.",
                 care: "Small sips often, rest near the toilet, and gentle food only when your tummy settles."),
        Sickness(id: "covid", name: "Covid", days: 5,
                 gentle: "You have Covid. You feel tired, achy and congested, and you are resting at home.",
                 vivid: "Covid has you congested, achy and wiped out, with taste and smell gone strangely quiet.",
                 graphic: "Your nose is stuffed solid, your throat burns, coughs shake your chest, your body aches in places you forgot existed, and kai tastes like cardboard because smell has left the building.",
                 care: "Rest, fluids, fresh air, and keep your distance while you recover. Mum checks in by phone."),
        Sickness(id: "sore_throat", name: "A sore throat", days: 2,
                 gentle: "Your throat is sore and swallowing is uncomfortable.",
                 vivid: "Your throat feels scratchy and swollen, and your voice has gone croaky.",
                 graphic: "Every swallow scrapes like sandpaper, your voice croaks like a frog with a secret, and warm drinks feel like a hug going down.",
                 care: "Warm drinks, rest your voice, and soft kai."),
        Sickness(id: "hay_fever", name: "Hay fever", days: 2,
                 gentle: "Hay fever is making you sneeze with itchy eyes.",
                 vivid: "Pollen has declared war: sneezing fits, itchy eyes and a nose that will not settle.",
                 graphic: "Sneezes explode out of you in volleys, your eyes itch and stream, your nose runs and tickles, and your whole face feels buzzy and swollen.",
                 care: "Tissues, sunglasses outside, and a shower to wash the pollen away."),
        Sickness(id: "migraine", name: "A migraine", days: 1,
                 gentle: "You have a migraine. You need quiet, darkness and rest.",
                 vivid: "A migraine is pounding behind your eyes and ordinary sounds feel too loud.",
                 graphic: "Pain pulses behind your eyes with every heartbeat, light stabs, sounds clang, your stomach rolls, and the only good place in the world is a dark quiet room.",
                 care: "Dark room, quiet, fluids, and sleep. The world can wait."),
        Sickness(id: "tummy_bug", name: "A tummy bug", days: 2,
                 gentle: "Your tummy is sore and unsettled.",
                 vivid: "Your tummy gurgles, cramps and complains about every food idea.",
                 graphic: "Your belly gurgles like drains, wind trumpets warm and shameless, cramps squeeze and release, and the toilet is never far from your thoughts.",
                 care: "Rest, small sips, plain kai when ready, and a hot water bottle."),
    ]
    public static func get(_ id: String) -> Sickness? { all.first { $0.id.lowercased() == id.lowercased() } }
    /// real life, as real life. Richer sensory/body detail,
    /// dignified, no gore and no medical advice.
    public static func ultraDescription(_ s: Sickness) -> String {
        switch s.id.lowercased() {
        case "cold": return "Your nose runs hot and thin, then blocks solid; you breathe through a dry mouth, taste goes dull, sneezes build like a tickle behind your eyes and explode through your whole chest, your throat is raw, your head feels stuffed with wet wool, and tissues pile up damp beside you."
        case "flu": return "Fever makes your skin hot and prickly, then chills rake shivers down your back; sweat soaks your shirt, muscles ache deep in the bone, your head throbs, your stomach turns at food smells, and standing makes the room tilt and your knees feel watery."
        case "gastro": return "Your stomach churns and cramps in hard waves, sour nausea rises into your throat, cold sweat beads on your forehead, your belly gurgles loud enough to hear across the room, and urgent toilet trips leave you shaky, thirsty and wrung out."
        case "covid": return "Congestion packs your head tight, coughs bark from deep in your chest and leave your ribs sore, your throat burns, fever and chills trade places, sweat comes and goes, smell and taste vanish so kai is texture without flavour, and exhaustion sits on you like a wet blanket."
        case "sore_throat": return "Every swallow drags over raw, swollen tissue; your voice croaks and cracks, saliva feels thick, warm drinks soothe for a minute then the scrape returns, and even yawning makes your ears ache."
        case "hay_fever": return "Pollen tickles deep in your nose until sneezes volley out, eyes itch, burn and stream, your face feels puffy and buzzy, your nose runs then blocks, and your head hums with pressure."
        case "migraine": return "Pain hammers behind your eyes in time with your pulse, light feels like needles, ordinary sounds clang through your skull, nausea rolls your stomach, your neck and shoulders lock tight, and quiet darkness is the only mercy."
        default: return "Your belly cramps, gurgles and sloshes, wind builds and trumpets out warm and shameless, nausea comes in waves, cold sweat prickles your skin, and the toilet stays at the front of your mind."
        }
    }
    /// Extreme: Ultra's body detail plus the next layer of that same
    /// sickness — sequence, pressure, temperature, after-effects.
    /// Honest and dignified, no gore, no medical advice.
    public static func extremeDescription(_ s: Sickness) -> String {
        let layer: String
        switch s.id.lowercased() {
        case "cold": layer = "Mucus thickens until blowing your nose squeaks in your ears, one nostril clears while the other seals shut, your upper lip stings from tissues, and a sneeze builds behind your eyes, tickles, retreats, then detonates through your ribs."
        case "flu": layer = "Fever climbs until your eyeballs ache, sweat soaks the pillow, then chills rake you until teeth chatter; every joint protests turning over, and a sip of water lands cold in a stomach that cannot decide about it."
        case "gastro": layer = "Cramps grip, release, and grip harder, sour saliva floods your mouth before each wave, cold sweat prickles your scalp, and after each urgent trip your legs shake and thirst claws at your throat."
        case "covid": layer = "Coughs bark until your ribs and stomach muscles ache, congestion seals one ear with pressure, fever sweat cools then returns, and exhaustion makes lifting a cup feel like lifting a bucket."
        case "sore_throat": layer = "Saliva thickens and must be gathered before swallowing, each swallow drags over swollen tissue into your ears, your voice cracks mid-word, and warm honeyed drink soothes for exactly one minute."
        case "hay_fever": layer = "The tickle starts deep behind your nose, sneezes volley until your ribs ache, eyes itch and stream down your cheeks, and your whole face hums puffy and hot with pressure."
        case "migraine": layer = "Each heartbeat hammers behind your eyes, neck muscles lock into ropes, nausea rises with any movement, and even the blanket's weight and a distant tap drip feel too much."
        default: layer = "Wind builds, shifts, and trumpets out warm; cramps squeeze your belly in waves, gurgles slosh audibly, cold sweat beads your forehead, and relief and urgency trade places without warning."
        }
        return ultraDescription(s) + " " + layer
    }
    public static func description(_ s: Sickness, intensity: String) -> String {
        intensity == "gentle" ? s.gentle : intensity == "vivid" ? s.vivid
            : intensity == "extreme" ? extremeDescription(s)
            : intensity == "ultra" ? ultraDescription(s) : s.graphic
    }
    /// Recovery length by sickness intensity.
    public static func days(_ s: Sickness, intensity: String) -> Int {
        switch intensity {
        case "punishing": return s.days * 2
        case "realistic": return Int((Double(s.days) * 1.5).rounded(.up))
        default: return s.days
        }
    }
}

public enum PhoneLifeSounds {
    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "Svc_phone_ring", desc: "Phone ringing for an in-game call. Generated unless you supply svc_phone_ring.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Svc_phone_message", desc: "Text message arriving. Generated unless you supply svc_phone_message.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Svc_phone_send", desc: "Text message sending. Generated unless you supply svc_phone_send.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Svc_laptop_keyboard", desc: "Windows laptop keyboard and fan. Generated unless you supply svc_laptop_keyboard.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Svc_laptop_done", desc: "Windows setup finishing chime. Generated unless you supply svc_laptop_done.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Svc_sick_sneeze", desc: "A big sneeze. Generated unless you supply svc_sick_sneeze.wav", loops: false, ext: "Wav"),
        SoundRow(key: "Svc_sick_cough", desc: "Coughing while unwell. Generated unless you supply svc_sick_cough.wav", loops: false, ext: "Wav"),
    ]
}

extension GameApp {
    /// Description intensity: gentle, vivid, graphic, ultra, extreme.
    /// Extreme callers pass their own second concrete layer; without
    /// one it falls back to the Ultra wording rather than inventing a
    /// generic tail.
    public func describe(gentle: String, vivid: String, graphic: String,
                         ultra: String? = nil, extreme: String? = nil) -> String {
        switch set.description_intensity {
        case "gentle": return gentle
        case "vivid": return vivid
        case "extreme": return extreme ?? ultra ?? graphic
        case "ultra": return ultra ?? graphic + " Real life, as real life: every sound, smell, texture and temperature lands in full, your body reporting in honestly from skin to stomach."
        default: return graphic
        }
    }
    public var currentSickness: Sickness? { Sicknesses.get(d.sicknessID) }
    public var sicknessSeverity: Double {
        switch set.sickness_intensity {
        case "punishing": return 2.5
        case "realistic": return 1.6
        default: return 1.0
        }
    }
    public var sicknessCareNeeded: Int {
        self.set.sickness_intensity == "punishing" ? 5 : self.set.sickness_intensity == "realistic" ? 4 : 3
    }
    public func sicknessText() -> String {
        guard let s = currentSickness else { return "No sickness. You feel well." }
        let consequence = set.sickness_intensity == "punishing"
            ? "Punishing sickness: walking is slower and shakier, hunger, thirst, energy and mood drain faster, Joyomon care is harder, and pushing through long activities or services can cause a relapse and add a recovery day. Rest, fluids, gentle kai, a nice Optislim, and kindness from people genuinely help. No game over, ever."
            : set.sickness_intensity == "realistic"
            ? "Realistic sickness: it lasts longer and drains energy and mood more. Rest, fluids and gentle kai help."
            : "Nothing is punished; rest is the quest."
        return "\(Sicknesses.description(s, intensity: set.description_intensity)) \(s.care) About \(d.sicknessDaysLeft) \(d.sicknessDaysLeft == 1 ? "day" : "Days") of recovery left. \(consequence)"
    }
    /// Per-step sickness drain while walking. Punishing sickness is real
    /// life: needs fall faster, Joyomon care gets harder, and every so
    /// often a shaky haptic and cough/sneeze remind you.
    public func applySicknessStep() {
        guard let s = currentSickness, set.sickness_intensity != "gentle" else { return }
        let k = set.sickness_intensity == "punishing" ? 1.0 : 0.5
        d.needs.add("energy", -0.10 * k)
        d.needs.add("thirst", -0.06 * k)
        d.needs.add("hunger", -0.04 * k)
        d.needs.add("mood", -0.05 * k)
        if set.sickness_intensity == "punishing" {
            for c in d.team {
                c.happy = clampD(c.happy - 0.03)
                c.energy = clampD(c.energy - 0.04)
            }
            if d.steps % 25 == 0 {
                haptic("optislim_grimace")
                sfx(s.id == "cold" || s.id == "hay_fever" ? "svc_sick_sneeze" : "Svc_sick_cough", vol: 0.7)
            }
        }
    }
    /// Pushing through while punishingly sick risks relapse.
    @discardableResult
    public func sicknessStrain(_ amount: Int, reason: String) -> String {
        guard currentSickness != nil, set.sickness_intensity == "punishing" else { return "" }
        d.sicknessStrain += amount
        if d.sicknessStrain >= 3 {
            d.sicknessStrain = 0
            d.sicknessDaysLeft += 1
            d.needs.add("energy", -18); d.needs.add("mood", -10); d.needs.add("thirst", -10)
            sfx("svc_sick_cough"); haptic("optislim_grimace")
            save()
            return " Relapse: \(reason) was pushing through, and your body has sent the invoice. One more recovery day. Rest, fluids, gentle kai or a nice Optislim, and let people be kind to you."
        }
        save()
        return " Your body is keeping score: strain \(d.sicknessStrain) of 3 before a relapse. Rest soon."
    }
    public func feelingText() -> String {
        var text = d.needs.statusText()
        if currentSensation != nil { text += " " + sensationStatusText() }
        if currentSickness != nil { text += " " + sicknessText() }
        text += " " + describe(
            gentle: "Your body is doing its best.",
            vivid: "Your stomach, bladder, skin and energy all have opinions, and you are listening to them.",
            graphic: "Your stomach gurgles its commentary, your bladder keeps a timetable, your skin wants washing, your muscles want rest, and your whole body is a noisy, honest, lovable machine.",
            ultra: "Your stomach gurgles and churns, your bladder presses its timetable, sweat and skin and breath and heartbeat all report in, muscles ache or buzz with energy, your mouth tastes of the day, and your whole body is a noisy, honest, lovable machine.",
            extreme: "Your stomach gurgles, churns and settles in waves, bladder pressure builds by degrees, sweat cools where air touches skin, heartbeat thuds in your ears after effort, muscles ache or buzz, your mouth tastes of kai and toothpaste, joints click as you shift, and your whole body reports in honestly, skin to stomach, without a shred of shame.")
        return text
    }

    // MARK: sickness and recovery

    /// Called after sleeping. Returns text to append to the wake-up line.
    public func sicknessAfterSleep(full: Bool) -> String {
        guard full, set.sickness_frequency != "off" else { return "" }
        if let s = currentSickness {
            d.sicknessDaysLeft -= 1
            let sev = sicknessSeverity
            d.needs.add("energy", -8 * sev); d.needs.add("mood", -4 * sev)
            d.needs.add("thirst", -6 * sev); d.needs.add("hunger", -4 * sev)
            if d.sicknessDaysLeft <= 0 {
                d.sicknessID = ""; d.sicknessDaysLeft = 0; d.sicknessCare = 0; d.sicknessStrain = 0
                d.needs.add("mood", 12); d.needs.add("energy", 10)
                save()
                return " Good news: \(s.name) has passed. You feel like yourself again, hungry for breakfast and adventure."
            }
            save()
            return " " + sicknessText()
        }
        let chance = set.sickness_frequency == "low" ? 0.05 : 0.12
        if Double(rng.int(0, 999)) / 1000.0 < chance {
            let s = Sicknesses.all[rng.int(0, Sicknesses.all.count - 1)]
            d.sicknessID = s.id; d.sicknessDaysLeft = Sicknesses.days(s, intensity: set.sickness_intensity)
            d.sicknessCare = 0; d.sicknessStrain = 0
            d.needs.add("energy", -15 * sicknessSeverity); d.needs.add("mood", -8 * sicknessSeverity)
            d.needs.add("thirst", -6 * sicknessSeverity)
            sfx(s.id == "cold" || s.id == "hay_fever" ? "svc_sick_sneeze" : "Svc_sick_cough")
            save()
            return " Oh no. " + sicknessText() + " Open How you're feeling for recovery choices, or text Mum."
        }
        // A friendly incoming text some mornings.
        if hasIPhone, d.flags.contains("iphone_setup"), rng.int(0, 99) < 35 {
            let c = PhoneContacts.all[rng.int(0, 5)]
            let reply = c.textReplies[rng.int(0, c.textReplies.count - 1)]
            d.phoneMessages.append(PhoneMessage(contactID: c.id, incoming: true, text: reply, day: d.day, minutes: d.minutes))
            if d.phoneMessages.count > 120 { d.phoneMessages.removeFirst(d.phoneMessages.count - 120) }
            sfx("svc_phone_message")
            save()
            return " Your iPhone buzzes: a text from \(c.name). Open iPhone, then Messages."
        }
        return ""
    }

    public func openRecovery() {
        guard let s = currentSickness else { say("You feel well. No recovery needed. Ka pai!", true); return }
        let items = [
            MenuItem("Rest in bed for an hour", { [unowned self] in self.recoveryAction("You rest under warm covers, drifting in and out of sleep while your body does its quiet repair work.", energy: 18, mood: 6, minutes: 60) }),
            MenuItem("Drink water and a warm drink", { [unowned self] in self.recoveryAction("Small sips, then a warm drink held in both hands. Your throat and tummy thank you.", energy: 4, mood: 6, minutes: 15, thirst: 35) }),
            MenuItem("Eat gentle kai", { [unowned self] in self.recoveryAction("Plain, gentle kai, eaten slowly. No rush, no forcing it.", energy: 8, mood: 6, minutes: 30, hunger: 30) }),
            MenuItem("Fresh air and a short sit outside", { [unowned self] in self.recoveryAction("Fresh air on your face, birdsong, and a short sit. The world feels kinder.", energy: 2, mood: 10, minutes: 20) }),
            MenuItem("Text Mum Mere that you're unwell", { [unowned self] in
                self.sendText(to: PhoneContacts.get("mum"), text: "Kia ora Mum, I have \(s.name). I'm resting and drinking fluids. Love you.")
                self.say("Mum replies straight away: Poor love. Rest, fluids, and I'm bringing soup. No arguments.", true)
                self.recoveryProgress()
            }),
            MenuItem("How am I doing?", { [unowned self] in self.say(self.sicknessText(), true) }),
        ]
        push(menu("Recovery: \(s.name)", items, intro: sicknessText()))
    }
    func recoveryAction(_ text: String, energy: Double, mood: Double, minutes: Int, thirst: Double = 0, hunger: Double = 0) {
        passTime(minutes)
        let scale = set.sickness_intensity == "punishing" ? 0.65 : set.sickness_intensity == "realistic" ? 0.85 : 1.0
        d.sicknessStrain = max(0, d.sicknessStrain - 1)
        d.needs.add("energy", energy * scale); d.needs.add("mood", mood * scale)
        if thirst > 0 { d.needs.add("thirst", thirst) }
        if hunger > 0 { d.needs.add("hunger", hunger) }
        say(text + " " + describe(gentle: "You feel a little better.",
                                  vivid: "Warmth spreads through you and the worst edges soften.",
                                  graphic: "Your breathing slows, your shoulders drop, your stomach settles its grumbling, and your whole aching body sighs with relief.",
                                  ultra: "Your breathing slows, sweat cools on your skin, your stomach unclenches its churn, aches ebb from your muscles, and your whole wrung-out body sighs with relief.",
                                  extreme: "Breath lengthens, sweat cools and dries salt-tight on your skin, your stomach unclenches in small releasing waves, aches drain from muscles joint by joint, your head clears by degrees, and your wrung-out body sighs itself back toward ordinary."), true)
        recoveryProgress()
    }
    func recoveryProgress() {
        d.sicknessCare += 1
        if d.sicknessCare >= sicknessCareNeeded, currentSickness != nil {
            d.sicknessCare = 0
            d.sicknessDaysLeft -= 1
            if d.sicknessDaysLeft <= 0 {
                let name = currentSickness?.name ?? "sickness"
                d.sicknessID = ""; d.sicknessDaysLeft = 0; d.sicknessStrain = 0
                d.needs.add("mood", 14)
                say("That did it. \(name) has passed. You feel like yourself again!", true)
            } else {
                say("All that care is working. About \(d.sicknessDaysLeft) \(d.sicknessDaysLeft == 1 ? "day" : "Days") of recovery left.", true)
            }
        }
        save()
    }

    // MARK: phone calls and texts

    public func openPhoneApp() {
        let unread = d.phoneMessages.filter { $0.incoming }.count
        phoneScreen("Phone", "My number: \(d.characterMobile.isEmpty ? OneNZ.characterMobile : d.characterMobile), One NZ. Fictional in-game numbers. \(unread) texts received so far.", [
            ("Keypad, dial a number", { self.openDialPad() }),
            ("Contacts, call or text", { self.openContacts() }),
            ("To be protected people", { self.protectedPeopleList() }),
            ("Recent and missed calls", { self.say(self.recentCallsText(), true); self.openPhoneApp() }),
            ("Voicemail", { self.say(self.voicemailText(), true); self.openPhoneApp() }),
            ("Someone rings me, call from anyone", { self.incomingCall() }),
            ("Cyber attack drill, start when I choose", { self.cyberAttackDrill() }),
            ("Messages", { self.openMessages() }),
            ("Call Mum Mere", { self.callContact(PhoneContacts.get("mum")) }),
            ("Text Mum Mere", { self.openThread(PhoneContacts.get("mum")) }),
            ("Back to the Home Screen", { self.iphoneHome() })], onBack: { self.iphoneHome() })
    }
    public func openContacts() {
        let items = PhoneDial.allContacts.map { c in
            MenuItem("\(c.name)\(c.number.isEmpty ? "" : ", \(c.number)")", { [unowned self] in
                self.phoneScreen(c.name, "\(c.name), \(c.number). Fictional in-game number.", [
                    ("Call \(c.name)", { self.callContact(c) }),
                    ("Text \(c.name)", { self.openThread(c) }),
                    ("Back to Contacts", { self.openContacts() })], onBack: { self.openContacts() })
            })
        }
        push(menu("Contacts", items, intro: "Choose a contact, then call or text. Every contact speaks in their cast character voice."))
    }
    public func callContact(_ c: PhoneContact) {
        sfx("svc_phone_ring")
        say(describe(gentle: "Calling \(c.name).",
                     vivid: "Ring ring. The phone buzzes softly against your ear while \(c.name) answers.",
                     graphic: "Ring ring, ring ring. The phone is warm against your ear, your heart does a happy little thump, and then \(c.name)'s voice arrives close and clear.",
                     ultra: "Ring ring, ring ring against your ear, phone warm in your palm, heart thumping happily, breath held, then \(c.name)'s voice arrives close, clear and familiar.",
                     extreme: "The ringtone buzzes through the phone body into your cheekbone, warm glass presses your ear, your thumb finds the answer button by its edge, heart thumping, and \(c.name)'s voice lands close enough to hear breath and smile in it."), true)
        after(1.2) { [unowned self] in
            self.dialog([(c.name, c.greeting), (d.name, "Kia ora! It's me.")]) { [unowned self] in self.callTopics(c) }
        }
    }
    func callTopics(_ c: PhoneContact) {
        var buttons: [(String, () -> Void)] = c.topics.map { topic in
            (topic.0, { [unowned self] in
                self.dialog([(d.name, topic.0 + "."), (c.name, topic.1)]) { [unowned self] in
                    self.d.needs.add("mood", 4); self.passTime(5); self.save(); self.callTopics(c)
                }
            })
        }
        buttons.append(("Say goodbye and hang up", { [unowned self] in
            self.dialog([(c.name, "Ka kite anō. Love you, take care."), (nil, "Click. The call ends and the room feels warmer for it.")]) { [unowned self] in self.openPhoneApp() }
        }))
        phoneScreen("Call with \(c.name)", "You're talking with \(c.name). Choose what to say, or hang up.", buttons, onBack: { self.openPhoneApp() })
    }
    public func openMessages() {
        let items = PhoneDial.allContacts.map { c in
            let thread = d.phoneMessages.filter { $0.contactID == c.id }
            let last = thread.last.map { ($0.incoming ? "\(c.name): " : "You: ") + $0.text } ?? "No texts yet"
            return MenuItem("\(c.name). \(last)", { [unowned self] in self.openThread(c) })
        }
        push(menu("Messages", items, intro: "Choose a conversation. Texts are saved in your game."))
    }
    public func openThread(_ c: PhoneContact) {
        let thread = d.phoneMessages.filter { $0.contactID == c.id }
        let history = thread.isEmpty ? "No texts yet with \(c.name)." :
            thread.suffix(8).map { ($0.incoming ? "\(c.name): " : "You: ") + $0.text }.joined(separator: " ")
        phoneScreen("Messages, \(c.name)", history, [
            ("Send a kind text", { self.sendText(to: c, text: "Kia ora \(c.name), thinking of you. Hope your day is going well!"); self.openThread(c) }),
            ("Send an adventure update", { self.sendText(to: c, text: "Adventure update: my Joyomon and I are doing great. Day \(self.d.day), \(self.d.badges) badges!"); self.openThread(c) }),
            ("Write my own text", { self.composeText(c) }),
            ("Read the whole conversation", { self.say(thread.isEmpty ? "No texts yet." : thread.map { ($0.incoming ? "\(c.name): " : "You: ") + $0.text }.joined(separator: " "), true); self.after(0.8) { self.openThread(c) } }),
            ("Call \(c.name) instead", { self.callContact(c) }),
            ("Back to Messages", { self.openMessages() })], onBack: { self.openMessages() })
    }
    func composeText(_ c: PhoneContact) {
        requestText(title: "Text \(c.name)", message: "Write your text message.", initial: "") { [unowned self] t in
            let text = (t ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty { self.say("No text sent.", true); self.openThread(c); return }
            self.sendText(to: c, text: String(text.prefix(240)))
            self.openThread(c)
        }
    }
    public func sendText(to c: PhoneContact, text: String) {
        sfx("svc_phone_send")
        d.phoneMessages.append(PhoneMessage(contactID: c.id, incoming: false, text: text, day: d.day, minutes: d.minutes))
        let lower = text.lowercased()
        let reply: String
        if lower.contains("sick") || lower.contains("unwell") || lower.contains("flu") || lower.contains("cold") || lower.contains("covid") {
            reply = c.id == "mum" ? "Poor love. Rest, fluids, and I'm bringing soup. No arguments." : "Oh no, rest up. Fluids and sleep. We're thinking of you."
        } else if lower.contains("love") {
            reply = "Love you too. Always."
        } else if lower.contains("battle") || lower.contains("badge") {
            reply = "Ka pai! Champion behaviour. Tell me everything later."
        } else {
            reply = c.textReplies[(d.phoneMessages.count + d.day) % c.textReplies.count]
        }
        d.phoneMessages.append(PhoneMessage(contactID: c.id, incoming: true, text: reply, day: d.day, minutes: d.minutes))
        if d.phoneMessages.count > 120 { d.phoneMessages.removeFirst(d.phoneMessages.count - 120) }
        d.needs.add("mood", 3); passTime(2); save()
        sfx("svc_phone_message")
        say("Message sent to \(c.name). \(c.name) replies: \(reply)", true)
    }

    // MARK: Windows laptop setup and desktop

    public func windowsLaptop() {
        guard d.count("windows_laptop") > 0 else { openNoelLeeming(); return }
        if !d.flags.contains("windows_setup_done") { windowsSetupStep(0); return }
        windowsDesktop()
    }
    func windowsSetupStep(_ step: Int) {
        let model = d.laptopModel.isEmpty ? "Windows laptop" : d.laptopModel
        sfx("svc_laptop_keyboard", vol: 0.7)
        switch step {
        case 0:
            phoneScreen("Windows setup", describe(
                gentle: "You open your \(model) and press the power button. Windows 11 setup begins.",
                vivid: "The lid lifts with a soft creak, the power button clicks under your finger, the fan whirs awake, and Windows 11 setup begins.",
                graphic: "The cool aluminium lid lifts, hinges sighing, the power button clicks satisfyingly, the fan breathes warm air over your hands, keys feel crisp under your fingertips, and Windows 11 wakes with a cheerful chime."),
                [("Turn on Narrator, Control Windows Enter", { self.say("Narrator on. Welcome to Windows. I'll guide you through setup.", true); self.windowsSetupStep(1) }),
                 ("Continue without Narrator for now", { self.windowsSetupStep(1) })])
        case 1:
            phoneScreen("Windows setup, language and region", "Narrator reads every choice. Choose your language, region and keyboard.",
                [("English New Zealand, Māori keyboard available", { self.say("English New Zealand selected. Te reo Māori macrons are ready when you need them.", true); self.windowsSetupStep(2) }),
                 ("English United States", { self.windowsSetupStep(2) })])
        case 2:
            phoneScreen("Windows setup, Wi-Fi", "Choose a Wi-Fi network. Setup checks for updates while you listen to the fan settle.",
                [("Home Wi-Fi", { self.sfx("ipad_wifi"); self.say("Connected. Checking for updates. Updates found and installing in the background.", true); self.after(1.2) { self.windowsSetupStep(3) } }),
                 ("Skip for now", { self.windowsSetupStep(3) })])
        case 3:
            phoneScreen("Windows setup, account", "Sign in with a Microsoft account, or use a local account. Your files stay yours either way.",
                [("Microsoft account", { self.say("Signed in. OneDrive, mail and settings will follow you.", true); self.windowsSetupStep(4) }),
                 ("Local account, \(d.name)", { self.say("Local account created for \(self.d.name). Simple and private.", true); self.windowsSetupStep(4) })])
        case 4:
            requestText(title: "Create a PIN", message: "Type a 4 to 6 digit Windows PIN.", initial: "") { [unowned self] t in
                let pin = (t ?? "").filter { $0.isNumber }
                if pin.count < 4 { self.say("PIN needs at least 4 digits. Try again.", true); self.after(0.8) { self.windowsSetupStep(4) }; return }
                self.d.flags.insert("windows_pin_set"); self.save()
                self.say("PIN created. Windows Hello is ready.", true)
                self.windowsSetupStep(5)
            }
        case 5:
            phoneScreen("Windows setup, accessibility", "Choose your screen reader. Narrator is built in. NVDA is free and powerful. You can use both.",
                [("Install NVDA and make it my main screen reader", { self.d.laptopReader = "NVDA"; self.say("NVDA downloading, installing, rising tones. NVDA is now your main screen reader. Control Alt N starts it any time.", true); self.windowsSetupStep(6) }),
                 ("Keep Narrator as my main screen reader", { self.d.laptopReader = "Narrator"; self.say("Narrator stays main. Control Windows Enter turns it on and off.", true); self.windowsSetupStep(6) }),
                 ("Both, NVDA daily and Narrator as backup", { self.d.laptopReader = "NVDA and Narrator"; self.say("Both installed and ready. NVDA daily, Narrator whenever you need it.", true); self.windowsSetupStep(6) })])
        case 6:
            phoneScreen("Windows setup, voices and soundfonts", "Your TTS voices and soundfonts can live here too, ready for Joyomon, music and reading.",
                [("Set up voices and soundfonts", { self.say("Voices chosen, soundfont folder created, MIDI ready. Soundfonts are the best.", true); self.windowsSetupStep(7) }),
                 ("Do this later", { self.windowsSetupStep(7) })])
        default:
            d.flags.insert("windows_setup_done"); save()
            sfx("svc_laptop_done")
            phoneScreen("Welcome to Windows", "\(model) is ready. \(d.laptopReader.isEmpty ? "NVDA" : d.laptopReader) is speaking, the desktop is calm, and your files, voices and soundfonts are waiting.",
                [("Go to the desktop", { self.windowsDesktop() })])
        }
    }
    func windowsDesktop() {
        let model = d.laptopModel.isEmpty ? "Windows laptop" : d.laptopModel
        let reader = d.laptopReader.isEmpty ? "NVDA" : d.laptopReader
        let items = [
            MenuItem("\(reader), screen reader settings", { [unowned self] in self.say("\(reader) settings. Voice, rate, pitch, punctuation and braille display options. \(reader == "Narrator" ? "Control Windows Enter toggles Narrator." : "Control Alt N starts NVDA.")", true) }),
            MenuItem("Switch main screen reader", { [unowned self] in
                self.d.laptopReader = reader == "NVDA" ? "Narrator" : reader == "Narrator" ? "NVDA and Narrator" : "NVDA"
                self.save(); self.say("Main screen reader: \(self.d.laptopReader).", true); self.windowsDesktop()
            }),
            MenuItem("File Explorer, documents and soundfonts", { [unowned self] in self.sfx("svc_laptop_keyboard"); self.say("File Explorer. Documents, Joyomon saves, voices, MIDIs and soundfonts, all in tidy folders.", true) }),
            MenuItem("Mail and messages", { [unowned self] in self.say("Mail. Mum Mere says dinner is at six. NorthAble Lynkz confirms computer skills. Professor Kingi sent research notes.", true) }),
            MenuItem("Browser", { [unowned self] in self.say("Browser open. Headings, links and landmarks all labelled. The web, navigable by ear.", true) }),
            MenuItem("Joyomon and music studio", { [unowned self] in self.say("Joyomon, your MIDIs and your soundfont are here. Music through your own instruments.", true) }),
            MenuItem("Windows Update", { [unowned self] in self.say("Windows Update. Checking. You are up to date, and \(reader) kept talking the whole time.", true) }),
            MenuItem("Redo Windows setup", { [unowned self] in self.d.flags.remove("windows_setup_done"); self.save(); self.windowsSetupStep(0) }),
            MenuItem("Shut down the laptop", { [unowned self] in self.popQuiet(); self.say(describe(gentle: "Shutting down. The laptop clicks off.",
                                                                                                     vivid: "Shutting down. The fan winds down, the keys cool, and the lid closes with a soft click.",
                                                                                                     graphic: "Shutting down. The fan sighs to silence, warm air fades from the vents, the hinge creaks gently, and the lid closes over the keys with a deeply satisfying click.",
                                                                                                     ultra: "Shutting down. Fan sighs down through its pitches, warm vent air fades on your hands, keys cool, hinge creaks, and the lid meets the base with a soft, final click.",
                                                                                                     extreme: "Shutting down. The fan winds down pitch by pitch, warm air thins across your wrists, keycaps cool under resting fingertips, hinge resistance gives in stages, and the lid closes over the keyboard with a deep, satisfying, magnetic click."), true); self.resumeQuiet() }),
        ]
        push(menu(model, items, intro: "Windows 11 desktop. \(reader) is running. Battery 100 percent. It's \(d.timeText)."))
    }
}
