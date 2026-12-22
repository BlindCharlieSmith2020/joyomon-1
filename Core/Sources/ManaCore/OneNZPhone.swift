// SPDX-License-Identifier: GPL-2.0-or-later
// One NZ in-game shop: buy an iPhone 18 Pro with money earned in Joyomon, choose storage, colour and
// plan (outright or interest-free with Phone Dollars), then set it up like the in-game iPad —
// Hello, language, region, Quick Start from the iPad, Face ID, passcode, eSIM, name, Home Screen.
// Monthly plan/phone payments come due every 30 in-game days; trainer battles earn the money.
import Foundation

public enum OneNZ {
    public static let phoneID = "iphone_18_pro"
    public static let storage: [(label: String, price: Int)] = [
        ("256 gigabytes", 2549), ("512 gigabytes", 2949), ("1 terabyte", 3749), ("2 terabytes", 4949)]
    public static let colours = ["Black", "Silver", "Glacier", "Burgundy"]
    /// (label, monthly plan cost, Phone Dollars saving over the term)
    public static let plans: [(label: String, monthly: Int, saving: Int)] = [
        ("One Plan, unlimited data", 88, 500),
        ("Pay Monthly, 25 gigabytes", 73, 250),
        ("Prepay, no monthly plan", 0, 0)]
    public static let deposit = 99
    /// Fictional in-game numbers in the 555 range, never real subscribers.
    public static let characterMobile = "021 555 0147"
    public static let motherMobile = "027 555 0192"

    public static func monthlyPhone(price: Int, saving: Int, term: Int) -> Int {
        max(1, Int((Double(price - deposit - saving) / Double(term)).rounded()))
    }
}

extension GameApp {
    public var hasIPhone: Bool { d.count(OneNZ.phoneID) > 0 }

    func phoneScreen(_ title: String, _ text: String, _ buttons: [(String, () -> Void)], onBack: (() -> Void)? = nil) {
        let items = buttons.map { b in MenuItem(b.0, { [unowned self] in self.popQuiet(); b.1() }) }
        let m = menu(title, items, intro: text)
        m.onBack = { [unowned self] in if let ob = onBack { self.popQuiet(); ob() } else { self.lockDevice("iPhone") } }
        push(m)
    }

    // MARK: One NZ shop

    public func openOneNZ() {
        sfx("shop_bell")
        ambience("amb_shop")
        let balance = d.iphoneBalance
        var buttons: [(String, () -> Void)] = []
        if hasIPhone {
            buttons.append((d.flags.contains("iphone_setup") ? "Open my iPhone 18 Pro" : "Set up my iPhone 18 Pro", { self.openIPhone() }))
            if balance > 0 {
                buttons.append(("Pay off my phone balance, $\(balance)", { self.payPhoneBalance() }))
            }
            buttons.append(("My One NZ account", {
                self.say("One NZ account. Your mobile number is \(self.d.characterMobile.isEmpty ? OneNZ.characterMobile : self.d.characterMobile). Mum Mere's mobile is \(self.d.motherMobile.isEmpty ? OneNZ.motherMobile : self.d.motherMobile). These are fictional in-game numbers. \(self.d.iphonePlan.isEmpty ? "Prepay." : self.d.iphonePlan + ", $\(self.d.iphonePlanMonthly) a month.") Phone balance $\(balance). Next bill day \(self.d.iphoneNextBillDay). Everyday money \(self.d.moneyText), savings $\(self.d.savings).", true)
                self.after(1.0) { self.openOneNZ() }
            }))
        } else {
            buttons.append(("Buy an iPhone 18 Pro", { self.chooseStorage() }))
            buttons.append(("How can I earn the money?", {
                self.say("Trainer battles pay prize money, and Charlie's Gift Centre in the Trading Centre can help you get started. You have $\(self.d.money) in everyday money and $\(self.d.savings) in ASB savings. An iPhone 18 Pro starts at $2,549, or $99 deposit interest-free on a One NZ plan.", true)
                self.after(1.0) { self.openOneNZ() }
            }))
        }
        buttons.append(("Leave One NZ", { self.sfx("door_close"); self.say("Thanks for coming in. Ka kite!", true); self.resumeQuiet() }))
        phoneScreen("One NZ", "Kia ora, welcome to One NZ. The iPhone 18 Pro is here: 6.3-inch ProMotion display, 48 megapixel Fusion camera, A20 Pro chip, and a big leap in battery life. You have $\(d.money) plus $\(d.savings) in savings.", buttons,
                    onBack: { self.sfx("door_close"); self.resumeQuiet() })
    }

    func chooseStorage() {
        phoneScreen("iPhone 18 Pro, storage", "Choose your storage. Prices include GST.", OneNZ.storage.map { s in
            ("\(s.label), $\(s.price)", { self.chooseColour(storage: s.label, price: s.price) })
        } + [("Back", { self.openOneNZ() })], onBack: { self.openOneNZ() })
    }

    func chooseColour(storage: String, price: Int) {
        phoneScreen("iPhone 18 Pro, colour", "Choose a colour for your \(storage) iPhone 18 Pro.", OneNZ.colours.map { c in
            (c, { self.choosePayment(storage: storage, price: price, colour: c) })
        } + [("Back", { self.chooseStorage() })], onBack: { self.chooseStorage() })
    }

    func choosePayment(storage: String, price: Int, colour: String) {
        var buttons: [(String, () -> Void)] = []
        let total = d.money + d.savings
        buttons.append(("Pay outright, $\(price)" + (total >= price ? "" : ", you need $\(price - total) more"), {
            guard total >= price else {
                self.sfx("menu_edge")
                self.say("You need $\(price - total) more. Win trainer battles for prize money, or choose interest-free with a $99 deposit.", true)
                self.after(1.0) { self.choosePayment(storage: storage, price: price, colour: colour) }
                return
            }
            self.completePurchase(storage: storage, price: price, colour: colour, plan: OneNZ.plans[2], term: 0)
        }))
        for plan in OneNZ.plans.prefix(2) {
            for term in [24, 36] {
                let monthly = OneNZ.monthlyPhone(price: price, saving: plan.saving, term: term)
                buttons.append(("\(plan.label), $\(plan.monthly) a month: $99 deposit, then $\(monthly) a month for \(term) months, save $\(plan.saving) with Phone Dollars", {
                    guard self.d.money + self.d.savings >= OneNZ.deposit else {
                        self.sfx("menu_edge"); self.say("You need the $99 deposit first.", true)
                        self.after(1.0) { self.choosePayment(storage: storage, price: price, colour: colour) }
                        return
                    }
                    self.completePurchase(storage: storage, price: price, colour: colour, plan: plan, term: term)
                }))
            }
        }
        buttons.append(("Back", { self.chooseColour(storage: storage, price: price) }))
        phoneScreen("Paying for your iPhone", "\(colour), \(storage), $\(price). Interest-free needs a $99 deposit. Phone Dollars savings spread over the term. Your first monthly bill is due in 30 in-game days.", buttons,
                    onBack: { self.chooseColour(storage: storage, price: price) })
    }

    func spend(_ amount: Int) {
        let fromMoney = min(d.money, amount)
        d.money -= fromMoney
        d.savings -= amount - fromMoney
    }

    func completePurchase(storage: String, price: Int, colour: String, plan: (label: String, monthly: Int, saving: Int), term: Int) {
        if term == 0 {
            spend(price)
            d.iphoneBalance = 0
        } else {
            spend(OneNZ.deposit)
            d.iphoneBalance = price - OneNZ.deposit - plan.saving
        }
        d.add(OneNZ.phoneID, 1)
        d.iphoneStorage = storage
        d.iphoneColour = colour
        d.iphonePlan = plan.monthly == 0 ? "" : plan.label
        d.iphonePlanMonthly = plan.monthly
        d.iphoneTermMonths = term
        d.iphoneNextBillDay = d.day + 30
        d.characterMobile = OneNZ.characterMobile
        d.motherMobile = OneNZ.motherMobile
        d.flags.insert("iphone_owned")
        save()
        sfx("shop_till"); haptic("door")
        let bill = term == 0 ? "Paid in full." : "$99 deposit paid. $\(OneNZ.monthlyPhone(price: price, saving: plan.saving, term: term)) a month for the phone, plus $\(plan.monthly) for your plan, first bill on day \(d.iphoneNextBillDay)."
        say("Sold! Your \(colour) iPhone 18 Pro, \(storage), is in a One NZ bag with a USB-C cable. \(bill) You have $\(d.money) left. Shall we set it up like your iPad?", true)
        after(1.2) { [unowned self] in
            self.phoneScreen("Your new iPhone", "Set it up now, like the iPad, or later from the game menu.", [
                ("Set up my iPhone 18 Pro now", { self.iphoneSetup() }),
                ("Later", { self.sfx("shop_bag"); self.resumeQuiet() })],
                onBack: { self.resumeQuiet() })
        }
    }

    func payPhoneBalance() {
        let balance = d.iphoneBalance
        guard d.money + d.savings >= balance else {
            sfx("menu_edge"); say("You need $\(balance - d.money - d.savings) more to pay it off. Trainer battles earn prize money.", true)
            after(1.0) { self.openOneNZ() }; return
        }
        spend(balance); d.iphoneBalance = 0; save()
        sfx("shop_till")
        say("Paid off. Your iPhone 18 Pro is all yours, no phone balance. Your plan continues until you change it.", true)
        after(1.0) { self.openOneNZ() }
    }

    /// Monthly One NZ bill, called as in-game days pass.
    public func oneNZBillIfDue() {
        guard hasIPhone, d.iphonePlanMonthly > 0 || d.iphoneBalance > 0, d.day >= d.iphoneNextBillDay else { return }
        let phonePart = d.iphoneBalance > 0 && d.iphoneTermMonths > 0
            ? min(d.iphoneBalance, max(1, Int((Double(d.iphoneBalance) / Double(max(1, d.iphoneTermMonths))).rounded()))) : 0
        let bill = d.iphonePlanMonthly + phonePart
        d.iphoneNextBillDay = d.day + 30
        if d.iphoneTermMonths > 0 { d.iphoneTermMonths -= 1 }
        if d.money + d.savings >= bill {
            spend(bill); d.iphoneBalance -= phonePart; save()
            sfx("money")
            say("One NZ bill: $\(bill) paid. Phone balance $\(d.iphoneBalance). Next bill day \(d.iphoneNextBillDay).", false)
        } else {
            save()
            say("One NZ bill of $\(bill) is due, but you don't have enough yet. Win trainer battles to earn prize money, then visit One NZ in the game menu.", false)
        }
    }

    // MARK: iPhone setup, like the iPad

    public func openIPhone() {
        guard hasIPhone else { openOneNZ(); return }
        if !d.flags.contains("iphone_setup") { iphoneSetup(); return }
        sfx("ipad_unlock_press")
        if d.flags.contains("iphone_faceid") {
            haptic("touch_id"); sfx("ipad_unlock")
            say("Face ID recognises you. Your iPhone unlocks.", true)
            after(0.8) { [unowned self] in self.iphoneHome() }
        } else {
            requestText(title: "Enter Passcode", message: "Type your 6-digit iPhone passcode.", initial: "") { [unowned self] t in
                guard let t = t else { self.say("You put the iPhone away.", true); return }
                if t.filter(\.isNumber) == self.d.iphonePasscode { self.sfx("ipad_unlock"); self.iphoneHome() }
                else { self.sfx("ipad_wrong"); self.haptic("ipad_wrong"); self.say("Wrong passcode.", true) }
            }
        }
    }

    func iphoneSetup() {
        music(nil); sfx("ipad_boot")
        say("You hold the side button. The Apple logo appears on your new iPhone 18 Pro.", true)
        after(2.5) { [unowned self] in
            self.sfx("ipad_hello")
            self.phoneScreen("Hello", "Hello. Bonjour. Hola. Kia ora. Swipe up to open. VoiceOver is on: triple-click the side button any time to turn it on or off.", [
                ("Swipe up to open", { self.iphoneLanguage() })])
        }
    }

    func iphoneLanguage() {
        sfx("ipad_click")
        phoneScreen("Language", "Choose your language.", [
            ("English", { self.iphoneRegion() }),
            ("Te reo Māori", { self.say("VoiceOver can speak te reo Māori. The game menus stay in English for now.", true); self.after(1.2) { self.iphoneRegion() } })])
    }

    func iphoneRegion() {
        sfx("ipad_click")
        phoneScreen("Select Your Country or Region", "Choose where you live.", [
            ("New Zealand", { self.iphoneQuickStart() }), ("Australia", { self.iphoneQuickStart() })])
    }

    func iphoneQuickStart() {
        sfx("ipad_click")
        if hasIPad && d.flags.contains("ipad_setup") {
            phoneScreen("Quick Start", "Your iPad, \(d.ipadName.isEmpty ? "iPad" : d.ipadName), is nearby. Bring it close to copy your settings, VoiceOver voice, Wi-Fi and Apple ID, just like setting up the iPad.", [
                ("Set up from my iPad", {
                    self.sfx("ipad_wifi")
                    self.say("A pattern appears on the iPhone. You point the iPad camera at it. Your settings and VoiceOver voice copy across.", true)
                    self.after(2.0) { self.iphoneFaceID() }
                }),
                ("Set Up Without Another Device", { self.iphoneWiFi() })])
        } else {
            phoneScreen("Quick Start", "Set up manually, like the iPad.", [
                ("Set Up Without Another Device", { self.iphoneWiFi() })])
        }
    }

    func iphoneWiFi() {
        sfx("ipad_click")
        phoneScreen("Choose a Wi-Fi Network", "Your iPhone can see these networks.", [
            ("Totara Place Trading Centre, secure network", {
                self.sfx("ipad_wifi"); self.say("Connected. Your iPhone is activating with One NZ.", true)
                self.after(1.8) { self.iphoneFaceID() }
            }),
            ("Use mobile data instead", {
                self.say("One NZ mobile data connected. Your iPhone is activating.", true)
                self.after(1.8) { self.iphoneFaceID() }
            })])
    }

    func iphoneFaceID() {
        sfx("ipad_click")
        phoneScreen("Face ID", "Face ID lets you unlock your iPhone with a glance, instead of Touch ID on the iPad.", [
            ("Continue", { self.faceIDEnrol(0) { self.iphonePasscode() } }),
            ("Set Up Face ID Later", { self.iphonePasscode() })])
    }

    func iphonePasscode() {
        requestText(title: "Create a Passcode", message: "Type a 6-digit passcode for your iPhone.", initial: "") { [unowned self] t in
            let code = (t ?? "").filter(\.isNumber)
            guard code.count == 6 else {
                self.sfx("ipad_wrong"); self.say("Your passcode needs to be 6 digits.", true)
                self.after(1.0) { self.iphonePasscode() }; return
            }
            self.requestText(title: "Re-enter Your Passcode", message: "Type the same 6 digits again.", initial: "") { t2 in
                guard (t2 ?? "").filter(\.isNumber) == code else {
                    self.sfx("ipad_wrong"); self.say("Passcodes did not match. Try again.", true)
                    self.after(1.0) { self.iphonePasscode() }; return
                }
                self.d.iphonePasscode = code
                self.iphoneESIM()
            }
        }
    }

    func iphoneESIM() {
        sfx("ipad_click")
        phoneScreen("Mobile Service", "One NZ has prepared an eSIM for your number, \(d.characterMobile.isEmpty ? OneNZ.characterMobile : d.characterMobile). No plastic SIM card needed. Mum Mere, \(d.motherMobile.isEmpty ? OneNZ.motherMobile : d.motherMobile), is already in your contacts.", [
            ("Activate One NZ eSIM", {
                self.sfx("ipad_wifi")
                self.say("eSIM activated. One NZ, 5G, full signal. Your plan: \(self.d.iphonePlan.isEmpty ? "Prepay" : self.d.iphonePlan).", true)
                self.after(1.8) { self.appleIDSetup(device: "iPhone") { self.iphoneAppsData() } }
            }),
            ("Set Up Later in Settings", { self.appleIDSetup(device: "iPhone") { self.iphoneAppsData() } })])
    }

    func iphoneAppsData() {
        sfx("ipad_click")
        phoneScreen("Apps and Data", "Bring your apps and data across, like the iPad setup.", [
            ("Transfer from iPad", {
                self.say("ASB, Joyomon Storage, JoyoDex and your detectors copy across. This may take a few minutes.", true)
                self.after(2.0) { self.iphoneName() }
            }),
            ("Set Up as New iPhone", { self.iphoneName() })])
    }

    func iphoneName() {
        requestText(title: "Name Your iPhone", message: "Give your iPhone a name, or leave it empty.", initial: "\(d.name)'s iPhone") { [unowned self] t in
            let n = (t ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            self.d.iphoneName = String((n.isEmpty ? "\(self.d.name)'s iPhone" : n).prefix(30))
            self.sfx("ipad_welcome")
            self.d.flags.insert("iphone_setup")
            self.save()
            self.phoneScreen("Welcome to iPhone", "\(self.d.iphoneName) is ready. VoiceOver is on, Face ID is set, and One NZ 5G is connected.", [
                ("Swipe up to get started", { self.iphoneHome() })])
        }
    }

    func iphoneHome() {
        var apps: [(String, () -> Void)] = [
            ("Phone, calls and contacts, my number \(d.characterMobile.isEmpty ? OneNZ.characterMobile : d.characterMobile)", { self.openPhoneApp() }),
            ("Messages, texts with contacts", { self.openMessages() }),
            ("ASB, banking app", { self.say("ASB. Everyday $\(self.d.money). Savings Plus $\(self.d.savings).", true); self.after(0.8) { self.iphoneHome() } }),
            ("Joyomon Storage", { self.ipadStorage() }),
            ("One NZ app", { self.openOneNZ() }),
            ("DoorDash, Noel Leeming, Trade Me, Messenger, Facebook", { self.deviceAppMenu(device: "iPhone", back: { self.iphoneHome() }) }),
            ("Kindness Detector", { self.openKindnessDetector() }),
            ("Settings", { self.iphoneSettings() }),
            ("Lock the iPhone", { self.lockDevice("iPhone") })]
        if ipadHas("manamon_detector") { apps.insert(("Joyomon Detector", { self.manamonDetector() }), at: 4) }
        phoneScreen("\(d.iphoneName.isEmpty ? "iPhone" : d.iphoneName), Home Screen",
                    "It's \(d.timeText). \(installedOSText(device: "iPhone")). One NZ 5G. Battery 100 percent.", apps)
    }

    func iphonePhoneApp() {
        let mine = d.characterMobile.isEmpty ? OneNZ.characterMobile : d.characterMobile
        let mum = d.motherMobile.isEmpty ? OneNZ.motherMobile : d.motherMobile
        phoneScreen("Phone", "My number: \(mine), One NZ. Fictional in-game numbers.", [
            ("Call Mum Mere, \(mum)", { self.sfx("ipad_click"); self.say("Calling Mum Mere on \(mum). Ring ring. Kia ora love, it's Mum. Dinner is at six, and give Akira and Nala a pat from me.", true); self.after(1.2) { self.iphonePhoneApp() } }),
            ("Text Mum Mere, \(mum)", { self.say("Message sent to Mum Mere on \(mum): Kia ora Mum, my new iPhone works. Love you.", true); self.after(1.0) { self.iphonePhoneApp() } }),
            ("Contacts", { self.say("Contacts. Mum Mere, \(mum). Professor Kingi. Uncle Rewi. NorthAble Lynkz. One NZ, 777.", true); self.after(1.0) { self.iphonePhoneApp() } }),
            ("Back to the Home Screen", { self.iphoneHome() })], onBack: { self.iphoneHome() })
    }

    func iphoneSettings() {
        phoneScreen("Settings", "\(d.iphoneName), iPhone 18 Pro, \(d.iphoneColour), \(d.iphoneStorage). \(installedOSText(device: "iPhone")). One NZ 5G.", [
            ("Apple ID, " + (d.appleIDEmail.isEmpty ? "not signed in" : d.appleIDEmail), { self.appleIDSettings(device: "iPhone") { self.iphoneSettings() } }),
            ("Face ID and Passcode", { self.faceIDSettings { self.iphoneSettings() } }),
            ("Accessibility, VoiceOver and TTS voices", { self.voiceOverSettings { self.iphoneSettings() } }),
            ("Customise character and devices", { self.customiseCharacter { self.iphoneSettings() } }),
            ("Mobile, One NZ", { self.openOneNZ() }),
            ("Software Update and iOS betas, with file sizes", { self.betaUpdates(device: "iPhone", back: { self.iphoneSettings() }) }),
            ("About", { self.say("Name: \(self.d.iphoneName). Model: iPhone 18 Pro. Storage: \(self.d.iphoneStorage). Software version: \(self.installedOSText(device: "iPhone")). Colour: \(self.d.iphoneColour). Wallpaper: \(self.d.wallpaper). Ringtone: \(self.d.ringtone).", true); self.after(0.8) { self.iphoneSettings() } }),
            ("Back to the Home Screen", { self.iphoneHome() })], onBack: { self.iphoneHome() })
    }
}
