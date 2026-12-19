// SPDX-License-Identifier: GPL-2.0-or-later
// Apple ID, Face ID, VoiceOver and TTS voice settings, character/device customisation,
// and NorthAble's Lynkz day programme next door to the Trading Centre — all in-game,
// spoken and menu-driven like the iPad. No real accounts or passwords are stored.
import Foundation

extension GameApp {
    func deviceScreen(_ title: String, _ text: String, _ buttons: [(String, () -> Void)], onBack: (() -> Void)? = nil) {
        let items = buttons.map { b in MenuItem(b.0, { [unowned self] in self.popQuiet(); b.1() }) }
        let m = menu(title, items, intro: text)
        m.onBack = { [unowned self] in self.popQuiet(); if let ob = onBack { ob() } else { self.resumeQuiet() } }
        push(m)
    }

    // MARK: Apple ID (shared by iPad and iPhone)

    public func appleIDSetup(device: String, done: @escaping () -> Void) {
        sfx("ipad_click")
        if !d.appleIDEmail.isEmpty {
            deviceScreen("Apple ID", "Signed in as \(d.appleIDEmail). iCloud, App Store and Find My \(device) are on.", [
                ("Continue", { done() }),
                ("Apple ID settings", { self.appleIDSettings(device: device, done: done) })])
            return
        }
        deviceScreen("Apple ID", "Sign in with your Apple ID to use iCloud, the App Store and more on your \(device).", [
            ("Sign in with an existing Apple ID", { self.appleIDSignIn(device: device, done: done) }),
            ("Create a new Apple ID", { self.appleIDCreate(device: device, done: done) }),
            ("Forgot password or don't have an Apple ID?", {
                self.deviceScreen("Apple ID", "You can set up an Apple ID later in Settings.", [
                    ("Set Up Later in Settings", { done() }),
                    ("Create a new Apple ID", { self.appleIDCreate(device: device, done: done) })])
            })])
    }

    func appleIDSignIn(device: String, done: @escaping () -> Void) {
        requestText(title: "Apple ID", message: "Type your Apple ID email address.", initial: "") { [unowned self] t in
            let email = (t ?? "").trimmingCharacters(in: .whitespaces).lowercased()
            guard email.contains("@"), email.contains(".") else {
                self.sfx("ipad_wrong"); self.say("That doesn't look like an email address. Try again.", true)
                self.after(1.0) { self.appleIDSignIn(device: device, done: done) }; return
            }
            self.requestText(title: "Password", message: "Type your Apple ID password. It is never stored by the game.", initial: "") { p in
                guard (p ?? "").count >= 4 else {
                    self.sfx("ipad_wrong"); self.say("Password is too short. Try again.", true)
                    self.after(1.0) { self.appleIDSignIn(device: device, done: done) }; return
                }
                self.say("A verification code was sent to your trusted device. In the game, the code is 1 2 3 4 5 6.", true)
                self.after(1.2) { self.appleIDCode(email: email, device: device, done: done) }
            }
        }
    }

    func appleIDCreate(device: String, done: @escaping () -> Void) {
        requestText(title: "Create Apple ID", message: "Type the email address for your new Apple ID.", initial: "") { [unowned self] t in
            let email = (t ?? "").trimmingCharacters(in: .whitespaces).lowercased()
            guard email.contains("@"), email.contains(".") else {
                self.sfx("ipad_wrong"); self.say("That doesn't look like an email address. Try again.", true)
                self.after(1.0) { self.appleIDCreate(device: device, done: done) }; return
            }
            self.requestText(title: "Create a password", message: "At least 8 characters, with a number. It is never stored by the game.", initial: "") { p in
                let pw = p ?? ""
                guard pw.count >= 8, pw.contains(where: \.isNumber) else {
                    self.sfx("ipad_wrong"); self.say("Your password needs at least 8 characters and a number.", true)
                    self.after(1.0) { self.appleIDCreate(device: device, done: done) }; return
                }
                self.say("We sent a verification code to \(email). In the game, the code is 1 2 3 4 5 6.", true)
                self.after(1.2) { self.appleIDCode(email: email, device: device, done: done) }
            }
        }
    }

    func appleIDCode(email: String, device: String, done: @escaping () -> Void) {
        requestText(title: "Verification Code", message: "Type the 6-digit code.", initial: "") { [unowned self] t in
            guard (t ?? "").filter(\.isNumber) == "123456" else {
                self.sfx("ipad_wrong"); self.haptic("ipad_wrong")
                self.say("That code isn't right. Hint: in the game it is 1 2 3 4 5 6.", true)
                self.after(1.0) { self.appleIDCode(email: email, device: device, done: done) }; return
            }
            self.d.appleIDEmail = email
            self.d.flags.insert("apple_id_setup")
            self.save(); self.sfx("ipad_welcome")
            self.say("Signed in to iCloud as \(email). Find My \(device), iCloud Backup, Photos and Keychain are on.", true)
            self.after(1.4) { done() }
        }
    }

    public func appleIDSettings(device: String, done: @escaping () -> Void) {
        func toggle(_ name: String, _ flag: String) -> (String, () -> Void) {
            ("\(name), \(d.flags.contains(flag) ? "on" : "off")", {
                if self.d.flags.contains(flag) { self.d.flags.remove(flag) } else { self.d.flags.insert(flag) }
                self.save(); self.sfx("menu_toggle"); self.appleIDSettings(device: device, done: done)
            })
        }
        for f in ["icloud_backup", "icloud_photos", "icloud_keychain", "find_my"] where !d.flags.contains("apple_id_seen_\(f)") {
            d.flags.insert(f); d.flags.insert("apple_id_seen_\(f)")
        }
        deviceScreen("Apple ID", d.appleIDEmail.isEmpty ? "Not signed in." : "\(d.appleIDEmail). iCloud storage: 38 of 50 gigabytes used.", [
            ("Name, Phone Numbers, Email", { self.say("\(self.d.name). \(self.d.appleIDEmail). One NZ number verified.", true); self.after(0.8) { self.appleIDSettings(device: device, done: done) } }),
            ("Password and Security", { self.say("Two-factor authentication is on. Trusted device: this \(device).", true); self.after(0.8) { self.appleIDSettings(device: device, done: done) } }),
            ("Payment and Shipping", { self.say("ASB Visa debit ending in 4 2 4 2. Shipping address: 7 Totara Place, Whangārei.", true); self.after(0.8) { self.appleIDSettings(device: device, done: done) } }),
            toggle("iCloud Backup", "icloud_backup"),
            toggle("iCloud Photos", "icloud_photos"),
            toggle("iCloud Keychain", "icloud_keychain"),
            toggle("Find My \(device)", "find_my"),
            ("Media and Purchases", { self.say("App Store, Music and Books use \(self.d.appleIDEmail).", true); self.after(0.8) { self.appleIDSettings(device: device, done: done) } }),
            (d.appleIDEmail.isEmpty ? "Sign in" : "Sign Out", {
                if self.d.appleIDEmail.isEmpty { self.appleIDSetup(device: device, done: done) }
                else {
                    self.d.appleIDEmail = ""; self.d.flags.remove("apple_id_setup"); self.save()
                    self.say("Signed out. Your apps and data stay on this \(device).", true)
                    self.after(0.8) { self.appleIDSettings(device: device, done: done) }
                }
            }),
            ("Back", { done() })], onBack: { done() })
    }

    // MARK: Face ID, realistic prompts

    public func faceIDSettings(done: @escaping () -> Void) {
        func toggle(_ name: String, _ flag: String, _ note: String) -> (String, () -> Void) {
            ("\(name), \(d.flags.contains(flag) ? "on" : "off")", {
                if self.d.flags.contains(flag) { self.d.flags.remove(flag) } else { self.d.flags.insert(flag) }
                self.save(); self.sfx("menu_toggle"); self.say(note, true)
                self.after(0.8) { self.faceIDSettings(done: done) }
            })
        }
        for f in ["faceid_unlock", "faceid_store", "faceid_autofill", "faceid_attention"] where !d.flags.contains("seen_\(f)") {
            d.flags.insert(f); d.flags.insert("seen_\(f)")
        }
        deviceScreen("Face ID and Passcode", d.flags.contains("iphone_faceid")
                     ? "Face ID is set up. Position your face in the frame to make changes."
                     : "Face ID is not set up yet.", [
            ("Set Up Face ID", { self.faceIDEnrol(0, done: done) }),
            ("Set Up an Alternate Appearance", { self.faceIDEnrol(0, done: done) }),
            toggle("iPhone Unlock", "faceid_unlock", "Face ID will unlock your iPhone."),
            toggle("iTunes and App Store", "faceid_store", "Face ID will confirm App Store purchases. Double-click the side button to confirm."),
            toggle("Password AutoFill", "faceid_autofill", "Face ID will fill in saved passwords."),
            toggle("Require Attention for Face ID", "faceid_attention", "Face ID checks that your eyes are open and looking at the iPhone."),
            toggle("Attention Aware Features", "faceid_aware", "The screen dims when you're not looking at it."),
            ("Reset Face ID", {
                self.d.flags.remove("iphone_faceid"); self.save(); self.sfx("ipad_wrong")
                self.say("Face ID has been reset. Your passcode still works.", true)
                self.after(0.8) { self.faceIDSettings(done: done) }
            }),
            ("Change Passcode", { self.say("Enter your old passcode, then choose a new 6-digit passcode in iPhone setup.", true); self.after(0.8) { self.faceIDSettings(done: done) } }),
            ("Back", { done() })], onBack: { done() })
    }

    func faceIDEnrol(_ n: Int, done: @escaping () -> Void) {
        let prompts = [
            "Position your face in the frame. Move your head slowly to complete the circle.",
            "First Face ID scan complete. Move your head slowly to complete the circle again.",
            "Face ID is now set up. Use Face ID to unlock your iPhone, authorise purchases, and sign in to apps."]
        if n >= 2 {
            sfx("touch_id_done"); haptic("touch_id"); d.flags.insert("iphone_faceid"); save()
            deviceScreen("Face ID", prompts[2], [("Done", { done() })])
            return
        }
        deviceScreen("Face ID", prompts[n], [
            ("Move head in a circle", { self.sfx("touch_id_tick"); self.haptic("touch_id"); self.faceIDEnrol(n + 1, done: done) }),
            ("Face ID is not available, try again later", {
                self.sfx("ipad_wrong")
                self.say("Face ID couldn't see your face. Hold the iPhone a little further away, with nothing covering your face.", true)
                self.after(1.0) { self.faceIDEnrol(n, done: done) }
            })])
    }

    // MARK: VoiceOver settings and TTS voices

    public func voiceOverSettings(done: @escaping () -> Void) {
        func toggle(_ name: String, _ flag: String) -> (String, () -> Void) {
            ("\(name), \(d.flags.contains(flag) ? "on" : "off")", {
                if self.d.flags.contains(flag) { self.d.flags.remove(flag) } else { self.d.flags.insert(flag) }
                self.save(); self.sfx("menu_toggle"); self.voiceOverSettings(done: done)
            })
        }
        deviceScreen("VoiceOver", "VoiceOver is on. Triple-click the side button to turn it on or off. Explore the settings:", [
            ("Speech", { self.ttsVoiceSettings(done: { self.voiceOverSettings(done: done) }) }),
            ("Speaking rate, \(set.speech_rate)", {
                self.deviceScreen("Speaking Rate", "Faster or slower?", [
                    ("Faster", { self.set.speech_rate = min(10, self.set.speech_rate + 1); self.save(); self.say("Speaking rate \(self.set.speech_rate). The quick brown kiwi jumps over the lazy tuatara.", true); self.after(0.8) { self.voiceOverSettings(done: done) } }),
                    ("Slower", { self.set.speech_rate = max(-10, self.set.speech_rate - 1); self.save(); self.say("Speaking rate \(self.set.speech_rate).", true); self.after(0.8) { self.voiceOverSettings(done: done) } }),
                    ("Back", { self.voiceOverSettings(done: done) })])
            }),
            ("Rotor", {
                self.say("Rotor items: Characters, Words, Lines, Headings, Links, Buttons, Form Controls, Speech Rate, Volume, Punctuation, Language. Turn two fingers like a dial to choose, flick up or down to move.", true)
                self.after(1.0) { self.voiceOverSettings(done: done) }
            }),
            ("Verbosity", {
                self.deviceScreen("Verbosity", "How much VoiceOver says.", [
                    ("Punctuation, some", { self.say("Punctuation: some. Full stops and commas are spoken as pauses.", true); self.after(0.8) { self.voiceOverSettings(done: done) } }),
                    ("Capital letters, speak pitch change", { self.say("Capital letters raise the pitch.", true); self.after(0.8) { self.voiceOverSettings(done: done) } }),
                    ("Hints, on", { self.say("Hints say things like: double tap to open.", true); self.after(0.8) { self.voiceOverSettings(done: done) } }),
                    ("Back", { self.voiceOverSettings(done: done) })])
            }),
            toggle("Sounds", "vo_sounds"),
            toggle("Haptics", "vo_haptics"),
            toggle("Braille display, Orbit Reader 40 connected", "vo_braille"),
            ("Gestures practice", {
                self.say("Flick right: next item. Flick left: previous. Double tap: activate. Two-finger swipe down: read all. Two-finger tap: stop speaking. Three-finger swipe up or down: scroll. Scrub with two fingers: go back.", true)
                self.after(1.0) { self.voiceOverSettings(done: done) }
            }),
            ("Back", { done() })], onBack: { done() })
    }

    public func ttsVoiceSettings(done: @escaping () -> Void) {
        let voices: [(id: String, name: String)] = [
            ("auto", "Default, your device's usual voice"),
            ("nz_female", "Karen, New Zealand English female"),
            ("nz_male", "Daniel, New Zealand English male"),
            ("mi_female", "Aroha, te reo Māori female"),
            ("mi_male", "Wiremu, te reo Māori male")]
        var buttons: [(String, () -> Void)] = voices.map { v in
            ("\(v.name)\(set.voice == v.id ? ", selected" : "")", {
                self.set.voice = v.id; self.save(); self.sfx("ipad_click")
                self.host?.speak("Kia ora, I'm \(v.name). VoiceOver is ready.", interrupt: false)
                self.say("Voice set to \(v.name).", true)
                self.after(1.0) { self.ttsVoiceSettings(done: done) }
            })
        }
        buttons.append(("Classic voices, Milktoast, Choirboy, Colossus and friends", {
            self.say("Classic TTS voices live in your real VoiceOver voice list. In the game, pick Karen, Daniel, Aroha or Wiremu above, and the speaking rate in VoiceOver settings.", true)
            self.after(1.0) { self.ttsVoiceSettings(done: done) }
        }))
        buttons.append(("Back", { done() }))
        deviceScreen("Speech, Voices", "Choose the VoiceOver voice. It speaks a sample straight away.", buttons, onBack: { done() })
    }

    // MARK: Character and device customisation

    public func customiseCharacter(done: @escaping () -> Void) {
        func pick(_ title: String, _ options: [String], _ apply: @escaping (String) -> Void) {
            deviceScreen(title, "Choose one.", options.map { o in (o, { apply(o); self.save(); self.sfx("menu_toggle"); self.customiseCharacter(done: done) }) }
                         + [("Back", { self.customiseCharacter(done: done) })])
        }
        deviceScreen("Customise \(d.name)", "\(d.name), \(d.outfitColour) outfit, \(d.caneColour) cane, \(d.hatStyle), \(d.backpackStyle) backpack.", [
            ("Change my name", {
                self.requestText(title: "Your name", message: "Type your name.", initial: self.d.name) { t in
                    let n = (t ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    if !n.isEmpty { self.d.name = String(n.prefix(20)); self.save() }
                    self.customiseCharacter(done: done)
                }
            }),
            ("Pronouns, \(d.gender)", { pick("Pronouns", ["boy", "girl", "neither"], { self.d.gender = $0 }) }),
            ("Outfit colour, \(d.outfitColour)", { pick("Outfit colour", ["blue", "green", "red", "purple", "black", "yellow", "teal"], { self.d.outfitColour = $0 }) }),
            ("Cane colour, \(d.caneColour)", { pick("Cane colour", ["white and red", "black", "blue", "rainbow", "glow in the dark"], { self.d.caneColour = $0 }) }),
            ("Hat, \(d.hatStyle)", { pick("Hat", ["no hat", "cap", "beanie", "sun hat", "gumboot-shaped hat"], { self.d.hatStyle = $0 }) }),
            ("Backpack, \(d.backpackStyle)", { pick("Backpack", ["plain", "kiwi print", "pāua shell shine", "high-vis"], { self.d.backpackStyle = $0 }) }),
            ("Device customisation", { self.customiseDevices(done: { self.customiseCharacter(done: done) }) }),
            ("Back", { done() })], onBack: { done() })
    }

    public func customiseDevices(done: @escaping () -> Void) {
        func pick(_ title: String, _ options: [String], _ apply: @escaping (String) -> Void) {
            deviceScreen(title, "Choose one. It applies to both iPhone and iPad.", options.map { o in (o, { apply(o); self.save(); self.sfx("menu_toggle"); self.say("\(title): \(o).", true); self.after(0.6) { self.customiseDevices(done: done) } }) }
                         + [("Back", { self.customiseDevices(done: done) })])
        }
        deviceScreen("Device Customisation", "Wallpaper \(d.wallpaper), ringtone \(d.ringtone), \(d.darkMode ? "dark" : "light") mode, text \(d.textSize).", [
            ("Wallpaper, \(d.wallpaper)", { pick("Wallpaper", ["Whangārei Falls", "pāua shell", "night sky", "kiwi feather", "plain black"], { self.d.wallpaper = $0 }) }),
            ("Ringtone, \(d.ringtone)", { pick("Ringtone", ["Opening", "tūī song", "classic phone bell", "marimba"], { self.d.ringtone = $0; self.sfx("ipad_hello") }) }),
            ("Dark Mode, \(d.darkMode ? "on" : "off")", { self.d.darkMode.toggle(); self.save(); self.customiseDevices(done: done) }),
            ("Text size, \(d.textSize)", { pick("Text size", ["small", "default", "large", "extra large"], { self.d.textSize = $0 }) }),
            ("Bold Text, \(d.flags.contains("bold_text") ? "on" : "off")", {
                if self.d.flags.contains("bold_text") { self.d.flags.remove("bold_text") } else { self.d.flags.insert("bold_text") }
                self.save(); self.customiseDevices(done: done)
            }),
            ("Haptic strength, \(set.haptic_strength)", { pick("Haptic strength", ["light", "medium", "strong"], { self.set.haptic_strength = $0 }) }),
            ("VoiceOver and TTS voices", { self.voiceOverSettings(done: { self.customiseDevices(done: done) }) }),
            ("Back", { done() })], onBack: { done() })
    }

    // MARK: NorthAble and the Lynkz day programme

    public func openNorthAble() {
        sfx("shop_bell")
        let joined = d.flags.contains("lynkz_joined")
        deviceScreen("NorthAble", "Kia ora, welcome to NorthAble, next door to the Trading Centre in the same building — mind the speed bump in the floor as you come in. We support disabled people and whānau across Te Tai Tokerau.", [
            ("Enquire about Lynkz, day programme for young disabled people", { self.lynkzEnquiry() }),
            ("What is Lynkz?", {
                self.say("Lynkz is NorthAble's day programme for young disabled people. Music, cooking, computers and tech, art, sports, outings around Whangārei, and life skills — with support workers who get it. Weekdays, transport can be arranged.", true)
                self.after(1.0) { self.openNorthAble() }
            }),
            ("Other NorthAble services", {
                self.say("Needs assessment and service coordination, equipment and housing modifications, mobility parking permits, and information and advice. One door, lots of help.", true)
                self.after(1.0) { self.openNorthAble() }
            }),
            joined ? ("Go to today's Lynkz session", { self.lynkzSession() }) : ("Join Lynkz", { self.lynkzJoin() }),
            ("Leave NorthAble", { self.sfx("door_close"); self.say("Ka kite! Mind the speed bump on your way out.", true); self.resumeQuiet() })],
            onBack: { self.sfx("door_close"); self.resumeQuiet() })
    }

    func lynkzEnquiry() {
        deviceScreen("Lynkz Enquiry", "What would you like to know?", [
            ("Who can come?", { self.say("Young disabled people, roughly school-leaving age and up. Bring your whānau or support person to look around first if you like.", true); self.after(1.0) { self.lynkzEnquiry() } }),
            ("What happens each day?", { self.say("Morning karakia and planning, then your choice: music and soundfonts, cooking kai, computer and phone skills, art, gym and sports, or an outing. Lunch together, then more of what you love.", true); self.after(1.0) { self.lynkzEnquiry() } }),
            ("How do I get there?", { self.say("We're next door to the Trading Centre, same building, over the speed bump in the floor. Lynkz transport can pick you up in Whangārei, or the bus stops on Raumanga Valley Road.", true); self.after(1.0) { self.lynkzEnquiry() } }),
            ("What does it cost?", { self.say("Funding usually comes through your disability support package. NorthAble helps with the paperwork — no one is turned away for asking.", true); self.after(1.0) { self.lynkzEnquiry() } }),
            ("Accessibility", { self.say("Step-free entry and ramp, accessible toilets, quiet room, large print and braille labels, and staff who know VoiceOver and TalkBack.", true); self.after(1.0) { self.lynkzEnquiry() } }),
            ("Join Lynkz", { self.lynkzJoin() }),
            ("Back", { self.openNorthAble() })], onBack: { self.openNorthAble() })
    }

    func lynkzJoin() {
        if d.flags.contains("lynkz_joined") { lynkzSession(); return }
        d.flags.insert("lynkz_joined"); save(); sfx("gift_open"); haptic("encourage")
        say("You're in! Lynkz starts tomorrow, and every weekday after. Come through the NorthAble door, over the speed bump, and choose your activity. Your Joyomon are welcome too.", true)
        after(1.2) { self.openNorthAble() }
    }

    func lynkzSession() {
        deviceScreen("Lynkz Today", "Kia ora \(d.name)! Choose today's activity.", [
            ("Music and soundfonts", { self.lynkzDo("You make beats and try every soundfont instrument. The room sounds amazing.", mood: 20) }),
            ("Cooking kai", { self.lynkzDo("You cook lunch with the group: wraps, fruit salad, and eeffoc for the grown-ups.", mood: 15, hunger: 40) }),
            ("Phones and computers", { self.lynkzDo("You help a friend set up VoiceOver on their phone. Tech desk hero!", mood: 18) }),
            ("Art and crafts", { self.lynkzDo("You make a pāua-shell picture for the Lynkz wall.", mood: 15) }),
            ("Sports and gym", { self.lynkzDo("Goalball practice. You score twice, listening for the bells in the ball.", mood: 18) }),
            ("Outing to the Town Basin", { self.lynkzDo("Ice creams by the marina, seagulls supervised, nobody's chips stolen. Almost.", mood: 20, hunger: 15) }),
            ("Back", { self.openNorthAble() })], onBack: { self.openNorthAble() })
    }

    func lynkzDo(_ text: String, mood: Double, hunger: Double = 0) {
        passTime(120)
        d.needs.add("mood", mood)
        if hunger > 0 { d.needs.add("hunger", hunger) }
        save(); sfx("happy_chirp"); haptic("encourage")
        say(text + " Two hours fly by. See you at Lynkz tomorrow!", true)
        after(1.2) { self.resumeQuiet() }
    }
}
