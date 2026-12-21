// SPDX-License-Identifier: GPL-2.0-or-later
// The in-game iPad Air (third generation): a realistic first-time setup, the Home Screen, ASB banking, Joyomon Storage,
// Settings with Software Update, and the apps that iPadOS updates add. Everything is spoken and menu-driven.
import Foundation

extension GameApp {
    // MARK: opening the iPad

    public func openIPad() {
        guard hasIPad else { say("You don't have an iPad yet.", true); return }
        if !d.flags.contains("ipad_setup") { ipadSetup(); return }
        sfx("ipad_unlock_press")
        if d.flags.contains("ipad_touchid") {
            haptic("touch_id")
            sfx("ipad_unlock")
            say("You rest your finger on the Home button. Touch ID unlocks your iPad.", true)
            after(0.8) { [unowned self] in self.ipadHome() }
        } else {
            requestText(title: "Enter Passcode", message: "Type your 6-digit iPad passcode.", initial: "") { [unowned self] t in
                guard let t = t else { self.say("You put the iPad away.", true); return }
                if t.filter(\.isNumber) == self.d.ipadPasscode {
                    self.sfx("ipad_unlock"); self.ipadHome()
                } else {
                    self.sfx("ipad_wrong"); self.haptic("ipad_wrong")
                    self.say("Wrong passcode. If you've forgotten it, the tech desk at the Gift Centre can reset your iPad.", true)
                }
            }
        }
    }

    /// One iPad screen: a title, what's on it, and the buttons.
    func ipadScreen(_ title: String, _ text: String, _ buttons: [(String, () -> Void)], onBack: (() -> Void)? = nil) {
        let items = buttons.map { b in MenuItem(b.0, { [unowned self] in self.popQuiet(); b.1() }) }
        let m = menu(title, items, intro: text)
        m.onBack = { [unowned self] in self.popQuiet(); if let ob = onBack { ob() } else { self.say("You press the top button. The screen goes dark.", true); self.sfx("ipad_lock"); self.resumeQuiet() } }
        push(m)
    }

    // MARK: first-time setup, like a real iPad Air (3rd generation) on iPadOS 12

    func ipadSetup() {
        music(nil)
        sfx("ipad_boot")
        say("You hold down the top button. After a moment the Apple logo glows on the screen.", true)
        after(2.5) { [unowned self] in
            self.sfx("ipad_hello")
            self.ipadScreen("Hello", "Hello. Bonjour. Hola. Kia ora. Press the Home button to open. VoiceOver is on, so you can hear everything on the screen.", [
                ("Press the Home button", { self.setupLanguage() })])
        }
    }

    func setupLanguage() {
        sfx("ipad_click")
        ipadScreen("Language", "Choose your language.", [
            ("English", { self.setupRegion() }), ("Français", { self.say("Désolé! This game only speaks English for now. Choosing English.", true); self.after(1.5) { self.setupRegion() } }),
            ("Español", { self.say("Lo siento! This game only speaks English for now. Choosing English.", true); self.after(1.5) { self.setupRegion() } })])
    }

    func setupRegion() {
        sfx("ipad_click")
        ipadScreen("Select Your Country or Region", "Choose where you live.", [
            ("New Zealand", { self.setupQuickStart() }), ("Australia", { self.setupQuickStart() }),
            ("United Kingdom", { self.setupQuickStart() }), ("United States", { self.setupQuickStart() })])
    }

    func setupQuickStart() {
        sfx("ipad_click")
        ipadScreen("Quick Start", "If you have another iPhone or iPad on iOS 11 or later, bring it close to set up this iPad. Or set it up manually.", [
            ("Set Up Manually", { self.setupWiFi() })])
    }

    func setupWiFi() {
        sfx("ipad_click")
        var buttons: [(String, () -> Void)] = ExtrasData.wifiNetworks.map { net in
            (net + ", secure network", { self.joinWiFi(net) })
        }
        buttons.append(("Choose another network", { self.say("No other networks found. Try one of the ones listed.", true); self.after(1.0) { self.setupWiFi() } }))
        ipadScreen("Choose a Wi-Fi Network", "Here are the networks your iPad can see. The tech desk knows the Trading Centre's password.", buttons)
    }

    func joinWiFi(_ net: String) {
        guard net == ExtrasData.wifiNetworks.first else {
            say("You don't know the password for \(net). Try the Trading Centre network.", true)
            after(1.0) { [unowned self] in self.setupWiFi() }
            return
        }
        requestText(title: "Enter the password for \"\(net)\"", message: "Type the Wi-Fi password.", initial: "") { [unowned self] t in
            guard let t = t, t.trimmingCharacters(in: .whitespaces).lowercased() == ExtrasData.wifiPassword else {
                self.sfx("ipad_wrong")
                self.say("Unable to join the network. Incorrect password. The tech desk in the Gift Centre can tell you the password.", true)
                self.after(1.5) { self.setupWiFi() }
                return
            }
            self.sfx("ipad_wifi")
            self.say("Connected to \(net). Your iPad is activating. This may take a few minutes.", true)
            self.after(2.0) { self.setupPrivacy() }
        }
    }

    func setupPrivacy() {
        sfx("ipad_click")
        ipadScreen("Data and Privacy", "This icon appears when an Apple feature asks to use your personal information.", [("Continue", { self.setupTouchID() })])
    }

    func setupTouchID() {
        sfx("ipad_click")
        ipadScreen("Touch ID", "Use your fingerprint instead of your passcode to unlock your iPad.", [
            ("Continue", { self.touchIDScan(0) }),
            ("Set Up Touch ID Later", { self.say("You can set up Touch ID later in Settings.", true); self.after(1.0) { self.setupPasscode() } })])
    }

    func touchIDScan(_ n: Int) {
        if n == 0 { say("Place your finger on the Home button. Lift and rest your finger repeatedly.", true) }
        if n == 6 { say("Adjust your grip. Place the edges of your fingertip on the sensor.", true) }
        if n >= 10 {
            sfx("touch_id_done"); haptic("touch_id")
            d.flags.insert("ipad_touchid")
            ipadScreen("Touch ID", "Complete. Touch ID is ready.", [("Continue", { self.setupPasscode() })])
            return
        }
        ipadScreen("Touch ID", n == 0 ? "Rest your finger on the Home button." : "Lift your finger, then rest it again. \(10 - n) to go.", [
            ("Rest finger on the Home button", { self.sfx("touch_id_tick"); self.haptic("touch_id"); self.touchIDScan(n + 1) })])
    }

    func setupPasscode() {
        requestText(title: "Create a Passcode", message: "Type a 6-digit passcode. You'll need it to unlock your iPad.", initial: "") { [unowned self] t in
            let code = (t ?? "").filter(\.isNumber)
            guard code.count == 6 else {
                self.sfx("ipad_wrong"); self.say("Your passcode needs to be 6 digits.", true)
                self.after(1.0) { self.setupPasscode() }
                return
            }
            self.requestText(title: "Re-enter Your Passcode", message: "Type the same 6 digits again.", initial: "") { t2 in
                guard (t2 ?? "").filter(\.isNumber) == code else {
                    self.sfx("ipad_wrong"); self.say("Passcodes did not match. Try again.", true)
                    self.after(1.0) { self.setupPasscode() }
                    return
                }
                self.d.ipadPasscode = code
                self.sfx("ipad_click")
                self.ipadScreen("Apps and Data", "Restore or transfer your apps and data to this iPad.", [
                    ("Set Up as New iPad", { self.setupAppleID() }),
                    ("Restore from iCloud Backup", { self.say("No backups found. Setting up as a new iPad.", true); self.after(1.5) { self.setupAppleID() } })])
            }
        }
    }

    func setupAppleID() {
        appleIDSetup(device: "iPad") { [unowned self] in self.setupTerms() }
    }

    func setupTerms() {
        sfx("ipad_click")
        ipadScreen("Terms and Conditions", "Apple's terms are very long. In short: be kind to your iPad.", [
            ("Agree", { self.ask("iOS Terms and Conditions. Do you agree?", yes: "Agree", no: "Cancel") { yes in if yes { self.setupExpress() } else { self.setupTerms() } } })])
    }

    func setupExpress() {
        sfx("ipad_click")
        ipadScreen("Express Settings", "Location Services, Analytics and Siri suggestions use the usual settings. You can change them later in Settings.", [
            ("Continue", { self.setupUpdates() }), ("Customise Settings", { self.setupUpdates() })])
    }

    func setupUpdates() {
        sfx("ipad_click")
        ipadScreen("Keep Your iPad Up to Date", "Install iPadOS updates when they come out. Each one adds new apps and features.", [
            ("Continue", { self.setupScreenTime() }), ("Install Updates Manually", { self.setupScreenTime() })])
    }

    func setupScreenTime() {
        sfx("ipad_click")
        ipadScreen("Screen Time", "Get weekly reports about your screen time.", [
            ("Continue", { self.setupName() }), ("Set Up Later in Settings", { self.setupName() })])
    }

    func setupName() {
        requestText(title: "Name Your iPad", message: "Give your iPad a name, or leave it empty.", initial: "\(d.name)'s iPad") { [unowned self] t in
            let n = (t ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            self.d.ipadName = String((n.isEmpty ? "\(self.d.name)'s iPad" : n).prefix(30))
            self.sfx("ipad_welcome")
            self.d.flags.insert("ipad_setup")
            self.d.ipadCheckedDay = self.d.day
            self.save()
            self.ipadScreen("Welcome to iPad", "\(self.d.ipadName) is ready.", [("Press the Home button to get started", { self.ipadHome() })])
        }
    }

    // MARK: Home Screen

    func ipadHome() {
        // A new iPadOS version comes out every couple of in-game days.
        let available = updateAvailable
        var apps: [(String, () -> Void)] = [
            ("ASB, banking app", { self.asbApp() }),
            ("Joyomon Storage", { self.ipadStorage() }),
            ("Settings" + (available ? ", 1 update available" : ""), { self.ipadSettings() }),
            ("DoorDash, Noel Leeming, Trade Me, Messenger, Facebook", { self.deviceAppMenu(device: "iPad", back: { self.ipadHome() }) }),
        ]
        if ipadHas("manamon_detector") { apps.append(("Joyomon Detector", { self.manamonDetector() })) }
        if ipadHas("item_detector") { apps.append(("Item Detector", { self.itemDetector() })) }
        if ipadHas("needs_widget") { apps.append(("How You're Feeling widget", { self.say(self.d.needs.statusText(), true); self.after(0.5) { self.ipadHome() } })) }
        if ipadHas("dex_app") { apps.append(("JoyoDex", { self.openDex() })) }
        if ipadHas("clinic_finder") { apps.append(("Maps, Clinic Finder", { self.clinicFinder() })) }
        apps.append(("Lock the iPad", { self.sfx("ipad_lock"); self.say("Click. The screen goes dark.", true); self.resumeQuiet() }))
        let os = ExtrasData.ipadOS[d.ipadOS].version
        ipadScreen("\(d.ipadName.isEmpty ? "iPad" : d.ipadName), Home Screen", "iPadOS \(os). It's \(d.timeText)." + (available ? " A software update is available." : ""), apps)
    }

    var updateAvailable: Bool {
        d.ipadOS < Extras.latestOS && d.day - d.ipadCheckedDay >= ExtrasData.updateEveryDays
    }

    // MARK: Settings and Software Update

    func ipadSettings() {
        sfx("ipad_click")
        let os = ExtrasData.ipadOS[d.ipadOS]
        ipadScreen("Settings", "General, Software Update, and About.", [
            ("Software Update", { self.softwareUpdate() }),
            ("Software Update and iPadOS betas, with file sizes", { self.betaUpdates(device: "iPad", back: { self.ipadSettings() }) }),
            ("About", { self.say("Name: \(self.d.ipadName). Model: iPad Air, third generation. Software version: iPadOS \(os.version). Capacity: 64 gigabytes. Wi-Fi: \(ExtrasData.wifiNetworks[0]).", true); self.after(0.5) { self.ipadSettings() } }),
            ("Apple ID, " + (d.appleIDEmail.isEmpty ? "not signed in" : d.appleIDEmail), { self.appleIDSettings(device: "iPad") { self.ipadSettings() } }),
            ("Accessibility, VoiceOver and TTS voices", { self.voiceOverSettings { self.ipadSettings() } }),
            ("Customise character and devices", { self.customiseCharacter { self.ipadSettings() } }),
            ("Back to the Home Screen", { self.ipadHome() })], onBack: { self.ipadHome() })
    }

    func softwareUpdate() {
        sfx("ipad_click")
        guard updateAvailable else {
            let os = ExtrasData.ipadOS[d.ipadOS].version
            let more = d.ipadOS >= Extras.latestOS ? " This iPad Air can't run newer versions of iPadOS." : " Check again in a day or two."
            ipadScreen("Software Update", "iPadOS \(os). Your software is up to date.\(more)", [("Back", { self.ipadSettings() })], onBack: { self.ipadSettings() })
            return
        }
        let next = ExtrasData.ipadOS[d.ipadOS + 1]
        ipadScreen("Software Update", "iPadOS \(next.version). \(next.notes)", [
            ("Download and Install", { self.installUpdate() }), ("Later", { self.ipadSettings() })], onBack: { self.ipadSettings() })
    }

    func installUpdate() {
        let next = d.ipadOS + 1
        guard next <= Extras.latestOS else { ipadHome(); return }
        sfx("ipad_download")
        say("Downloading. Preparing update. Verifying update.", true)
        after(3.0) { [unowned self] in
            self.sfx("ipad_boot")
            self.passTime(30)
            self.say("Your iPad restarts, shows the Apple logo and a progress bar, and after a while it's back.", true)
            self.after(3.0) {
                self.d.ipadOS = next
                self.d.ipadCheckedDay = self.d.day
                self.save()
                self.sfx("update_done")
                let v = ExtrasData.ipadOS[next]
                self.ipadScreen("iPadOS \(v.version)", "Update complete. \(v.notes)", [("Go to the Home Screen", { self.ipadHome() })])
            }
        }
    }

    // MARK: ASB

    func asbApp() {
        sfx("asb_open")
        if !d.flags.contains("asb_setup") {
            ipadScreen("ASB", "Welcome to ASB Mobile Banking. Your accounts are already linked. Let's set a 4-digit PIN to log in.", [
                ("Set a PIN", {
                    self.requestText(title: "Create your ASB PIN", message: "Type 4 digits.", initial: "") { t in
                        let pin = (t ?? "").filter(\.isNumber)
                        guard pin.count == 4 else { self.sfx("ipad_wrong"); self.say("Your PIN needs to be 4 digits.", true); self.after(1.0) { self.asbApp() }; return }
                        self.d.flags = self.d.flags.filter { !$0.hasPrefix("asb_pin_") }
                        self.d.flags.insert("asb_pin_\(pin)")
                        self.d.flags.insert("asb_setup")
                        self.save()
                        self.say("PIN set. You're logged in.", true)
                        self.after(1.0) { self.asbAccounts() }
                    }
                })], onBack: { self.ipadHome() })
            return
        }
        requestText(title: "ASB", message: "Enter your 4-digit PIN.", initial: "") { [unowned self] t in
            let pin = (t ?? "").filter(\.isNumber)
            guard self.d.flags.contains("asb_pin_\(pin)") else {
                self.sfx("ipad_wrong"); self.say("That PIN isn't right. The tech desk can reset your iPad if you're stuck.", true)
                self.after(1.0) { self.ipadHome() }
                return
            }
            self.asbAccounts()
        }
    }

    func asbAccounts() {
        sfx("asb_open")
        ipadScreen("ASB, Accounts", "Everyday account, Streamline: $\(d.money). Savings Plus: $\(d.savings). Total: $\(d.money + d.savings).", [
            ("Transfer from Streamline to Savings Plus", { self.asbTransfer(toSavings: true) }),
            ("Transfer from Savings Plus to Streamline", { self.asbTransfer(toSavings: false) }),
            ("Log out", { self.say("You've logged out of ASB.", true); self.after(0.8) { self.ipadHome() } })], onBack: { self.ipadHome() })
    }

    func asbTransfer(toSavings: Bool) {
        let from = toSavings ? d.money : d.savings
        requestText(title: "Transfer", message: "How many dollars? You have $\(from) in \(toSavings ? "Streamline" : "Savings Plus").", initial: "") { [unowned self] t in
            guard let n = Int((t ?? "").filter(\.isNumber)), n > 0 else { self.say("Transfer cancelled.", true); self.after(0.8) { self.asbAccounts() }; return }
            guard n <= from else { self.sfx("ipad_wrong"); self.say("Insufficient funds. You only have $\(from).", true); self.after(1.0) { self.asbAccounts() }; return }
            if toSavings { self.d.money -= n; self.d.savings += n } else { self.d.savings -= n; self.d.money += n }
            self.save()
            self.sfx("asb_transfer"); self.haptic("asb_transfer")
            self.say("Transfer successful. $\(n) moved to \(toSavings ? "Savings Plus" : "Streamline").", true)
            self.after(1.0) { self.asbAccounts() }
        }
    }

    // MARK: Joyomon Storage, detectors and maps

    func ipadStorage() {
        sfx("ipad_click")
        openStorage()
    }

    func manamonDetector() {
        sfx("detector_ping"); haptic("detector_ping")
        let m = currentMap
        let pro = ipadHas("detector_pro")
        let now = m.encounters.filter { $0.time == 0 || ($0.time == 2) == d.night } + m.waterEnc.filter { $0.time == 0 || ($0.time == 2) == d.night }
        var text: String
        if now.isEmpty { text = "No wild Joyomon detected around \(m.name)." }
        else {
            var seen = Set<String>()
            let list = now.filter { seen.insert($0.species).inserted }.map { e -> String in
                let sp = Dex.get(e.species)
                let name = d.seen.contains(e.species) ? sp.name : "an unknown Joyomon"
                var s = name
                if pro { s += ", levels \(e.minL) to \(e.maxL)" + (d.caught.contains(e.species) ? "" : ", not caught yet") }
                return s
            }
            text = "Wild Joyomon detected around \(m.name) right now: " + list.joined(separator: "; ") + "."
        }
        ipadScreen("Joyomon Detector", text, [("Back to the Home Screen", { self.ipadHome() })], onBack: { self.ipadHome() })
    }

    func itemDetector() {
        let m = currentMap
        var text = "Nothing detected. Hidden items are only found outdoors."
        if let p = hiddenSpot(m) {
            if d.flags.contains(hiddenFlag) { text = "You've already found today's hidden item here. Try again tomorrow or somewhere else." }
            else {
                sfx("detector_ping"); haptic("detector_ping")
                let pro = ipadHas("detector_pro")
                let dist = abs(p.x - pos.x) + abs(p.y - pos.y)
                text = "Beep. Something is hidden \(directionText(from: pos, to: p))." + (pro ? " That's about \(Int((Double(dist) * (m.streetTown?.metres ?? 2)).rounded())) metres." : "") + " Walk onto the spot to pick it up."
            }
        }
        ipadScreen("Item Detector", text, [("Scan again", { self.itemDetector() }), ("Back to the Home Screen", { self.ipadHome() })], onBack: { self.ipadHome() })
    }

    func clinicFinder() {
        let m = currentMap
        var text = "Maps can't find a clinic from here. Try from a town's streets."
        if let st = m.streetTown, let i = st.doors.firstIndex(where: { $0.to == "clinic" }) {
            text = "The Joyomon Clinic is \(directionText(from: pos, to: st.doors[i].p)), \(st.doors[i].name)."
        }
        ipadScreen("Maps", text, [("Back to the Home Screen", { self.ipadHome() })], onBack: { self.ipadHome() })
    }
}
