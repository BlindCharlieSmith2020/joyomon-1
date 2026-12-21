// SPDX-License-Identifier: GPL-2.0-or-later
// DoorDash, Noel Leeming, Trade Me, Messenger and Facebook on in-game
// phone and iPad, plus iOS/iPadOS beta updates with file sizes and App
// Store app updates with file sizes. All fictional in-game content, no
// real accounts or credentials. Every action described; sonar paused.
import Foundation

public enum DeviceApps {
    public struct AppInfo: Equatable {
        public let id: String
        public let name: String
        public let sizeMB: Double
        public let updateSizeMB: Double
        public var sizeText: String { String(format: "%.0f MB", sizeMB) }
        public var updateSizeText: String { String(format: "%.0f MB", updateSizeMB) }
    }

    public static let apps: [AppInfo] = [
        AppInfo(id: "doordash", name: "DoorDash", sizeMB: 212, updateSizeMB: 48),
        AppInfo(id: "noel_leeming", name: "Noel Leeming", sizeMB: 96, updateSizeMB: 22),
        AppInfo(id: "trade_me", name: "Trade Me", sizeMB: 118, updateSizeMB: 31),
        AppInfo(id: "messenger", name: "Messenger", sizeMB: 184, updateSizeMB: 57),
        AppInfo(id: "facebook", name: "Facebook", sizeMB: 296, updateSizeMB: 74),
    ]

    public struct BetaUpdate: Equatable {
        public let platform: String
        public let version: String
        public let build: String
        public let sizeGB: Double
        public let notes: String
        public var sizeText: String { String(format: "%.2f GB", sizeGB) }
        public var label: String { "\(platform) \(version) beta, build \(build), \(sizeText)" }
    }

    public static let betaUpdates: [BetaUpdate] = [
        BetaUpdate(platform: "iOS", version: "27.1", build: "24B5001a", sizeGB: 7.84,
                   notes: "New VoiceOver voices, faster rotor, haptics for notifications, and a beta bug where the torch sometimes needs two tries. Rollback available."),
        BetaUpdate(platform: "iPadOS", version: "27.1", build: "24B5001a", sizeGB: 8.12,
                   notes: "Stage Manager improvements, new accessibility shortcuts, and a beta bug with split-screen rotation. Rollback available."),
        BetaUpdate(platform: "iOS", version: "27.2", build: "24C5002b", sizeGB: 6.47,
                   notes: "Battery improvements, new sounds, and smoother scrolling with VoiceOver."),
        BetaUpdate(platform: "iPadOS", version: "27.2", build: "24C5002b", sizeGB: 6.93,
                   notes: "Keyboard shortcuts, window tiling, and kinder update prompts."),
    ]

    public static func storageCheck(freeGB: Double, neededGB: Double) -> String {
        freeGB >= neededGB
            ? String(format: "Storage check passed: %.2f GB free, update needs %.2f GB.", freeGB, neededGB)
            : String(format: "Storage full, and that is okay: %.2f GB free but the update needs %.2f GB. Delete a big app or old downloads, or skip this beta. Nothing is broken and VoiceOver keeps working.", freeGB, neededGB)
    }

    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "app_doordash_arrive", desc: "DoorDash dasher arriving. Generated unless you supply app_doordash_arrive.wav", loops: false, ext: "wav"),
        SoundRow(key: "app_checkout", desc: "App checkout success. Generated unless you supply app_checkout.wav", loops: false, ext: "wav"),
        SoundRow(key: "app_message_pop", desc: "Messenger message pop. Generated unless you supply app_message_pop.wav", loops: false, ext: "wav"),
        SoundRow(key: "app_update_download", desc: "Software update downloading. Generated unless you supply app_update_download.wav", loops: true, ext: "wav"),
        SoundRow(key: "app_update_done", desc: "Software update installed, VoiceOver back. Generated unless you supply app_update_done.wav", loops: false, ext: "wav"),
    ]
}

extension GameApp {
    func deviceAppMenu(device: String, back: @escaping () -> Void) {
        silenceSonar()
        var items = DeviceApps.apps.map { app in
            MenuItem("\(app.name), \(app.sizeText)", { [unowned self] in self.openDeviceApp(app.id, device: device, back: back) })
        }
        items.append(MenuItem("App Store updates, with file sizes", { [unowned self] in self.appStoreUpdates(device: device, back: back) }))
        items.append(MenuItem("Software Update and betas, with file sizes", { [unowned self] in self.betaUpdates(device: device, back: back) }))
        items.append(MenuItem("Back to Home Screen", { back() }))
        let m = menu("\(device) apps", items, intro: "DoorDash, Noel Leeming, Trade Me, Messenger and Facebook, fully VoiceOver friendly in-game. Every action described, sonar paused while you use apps.")
        m.onBack = { back() }
        push(m)
    }

    public func openDeviceApp(_ id: String, device: String = "iPhone", back: (() -> Void)? = nil) {
        silenceSonar()
        let home: () -> Void = back ?? { [unowned self] in self.resumeQuiet() }
        switch id {
        case "doordash": doorDash(device: device, back: home)
        case "noel_leeming": noelLeemingApp(device: device, back: home)
        case "trade_me": tradeMe(device: device, back: home)
        case "messenger": messengerApp(device: device, back: home)
        case "facebook": facebookApp(device: device, back: home)
        default: say("That app is not installed.", true)
        }
    }

    func appScreen(_ title: String, _ intro: String, _ buttons: [(String, () -> Void)], back: @escaping () -> Void) {
        var items = buttons.map { MenuItem($0.0, $0.1) }
        items.append(MenuItem("Back", { back() }))
        let m = menu(title, items, intro: intro)
        m.onBack = { back() }
        push(m)
    }

    func doorDash(device: String, back: @escaping () -> Void) {
        appScreen("DoorDash", "DoorDash on \(device). Fully accessible with VoiceOver, just how you love it. Restaurants and shops near you, menus, cart and checkout with prices in dollars and cents.",
                  [("Browse restaurants", { [unowned self] in
                      self.appScreen("DoorDash restaurants", "Burger Barn, Sushi Whare, Pizza Palace, and Chemist Warehouse for Optislim. Choose one to see the menu.",
                                     [("Burger Barn menu", { [unowned self] in self.doorDashOrder(item: "Burger combo", cents: 1899, device: device, back: back) }),
                                      ("Chemist Warehouse, Optislim sachets", { [unowned self] in self.doorDashOrder(item: "Optislim chocolate sachet", cents: 449, device: device, back: back) })], back: back)
                  }),
                   ("Track my order", { [unowned self] in self.say("No order on its way right now. Order something yummy and tracking stages will be spoken: preparing, dasher picked up, on the way, arriving, delivered.", true); self.doorDash(device: device, back: back) })], back: back)
    }

    func doorDashOrder(item: String, cents: Int, device: String, back: @escaping () -> Void) {
        let price = MoneyText.format(cents: cents)
        appScreen("DoorDash cart", "\(item), \(price). Delivery fee $3.99. Total \(MoneyText.format(cents: cents + 399)).",
                  [("Checkout and pay \(MoneyText.format(cents: cents + 399))", { [unowned self] in
                      guard self.d.spendCents(cents + 399) else {
                          self.say("Not enough money for that order yet. Your cart is saved, kindly, for later.", true); self.doorDash(device: device, back: back); return
                      }
                      self.sfx("app_checkout"); self.haptic("encourage")
                      self.say("Order placed. Preparing your \(item). Dasher picked it up. On the way, turning into your street. Arriving now, knock knock at the door.", true)
                      self.sfx("app_doordash_arrive")
                      if item.contains("Optislim") { self.d.add("optislim_chocolate_serving", 1) }
                      self.d.needs.add("hunger", 25); self.d.needs.add("mood", 10); self.passTime(35); self.save()
                      self.say("Delivered. \(item) is at your door, still warm. Enjoy every bite. DoorDash, five hundred percent accessible.", true)
                      self.doorDash(device: device, back: back)
                  })], back: back)
    }

    func noelLeemingApp(device: String, back: @escaping () -> Void) {
        appScreen("Noel Leeming", "Noel Leeming on \(device). Departments: phones, laptops, TVs, appliances, gaming. Prices, stock, click-and-collect or delivery. Tash is at checkout.",
                  [("Browse laptops", { [unowned self] in self.say("Windows laptops from $899.00, in stock at Whangārei. Screen reader friendly setup help in store. Tash says kia ora and can reserve one for click-and-collect.", true); self.noelLeemingApp(device: device, back: back) }),
                   ("Browse gaming, DualSense controllers", { [unowned self] in self.say("DualSense controller, $119.00, in stock. Haptics, adaptive triggers, and Tash will price-match with a smile.", true); self.noelLeemingApp(device: device, back: back) }),
                   ("Click-and-collect my order", { [unowned self] in self.sfx("app_checkout"); self.say("Order reserved for click-and-collect. Tash will have it at the counter with your name read aloud when you arrive.", true); self.noelLeemingApp(device: device, back: back) })], back: back)
    }

    func tradeMe(device: String, back: @escaping () -> Void) {
        appScreen("Trade Me", "Trade Me on \(device). Fictional in-game listings, no real account needed. Browse, search, watchlist, bid or buy now, seller messages, courier delivery.",
                  [("Browse listings", { [unowned self] in self.say("Listings: talking clock, $25.00, buy now. Soundfont collection on disc, $40.00, three bids. Braille display case, $15.00, watchlisted by you.", true); self.tradeMe(device: device, back: back) }),
                   ("Bid on the soundfont collection", { [unowned self] in self.sfx("app_checkout"); self.say("Bid placed, you are winning. Seller messages you: kia ora, courier is booked if you win. Auction closes tonight, and we will tell you either way, kindly.", true); self.tradeMe(device: device, back: back) }),
                   ("My watchlist", { [unowned self] in self.say("Watchlist: braille display case, talking clock, and a very interesting retro tablet. Prices spoken, no surprises.", true); self.tradeMe(device: device, back: back) })], back: back)
    }

    func messengerApp(device: String, back: @escaping () -> Void) {
        appScreen("Messenger", "Messenger on \(device). Chats with anyone: family, friends, congregation, townspeople. Michael is always on Messenger.",
                  [("Chat with Michael", { [unowned self] in
                      self.sfx("app_message_pop")
                      self.dialog([("Michael", "Hey cousin, I am always on Messenger. Optislim is in the fridge. It is a surprise flavour again."),
                                   (self.d.name, "Michael. What have you done to that shake?"),
                                   ("Michael", "Made it with love. And... other things.")]) { [unowned self] in self.messengerApp(device: device, back: back) }
                  }),
                   ("Chat with Aunty Treena", { [unowned self] in self.say("Aunty Treena: medications ready, lift whenever you need, love. You reply with thanks and a heart.", true); self.messengerApp(device: device, back: back) }),
                   ("Messenger call with Mum Mere", { [unowned self] in self.callContact(PhoneContacts.get("mum")) })], back: back)
    }

    func facebookApp(device: String, back: @escaping () -> Void) {
        appScreen("Facebook", "Facebook on \(device). Fictional in-game feed, groups and Marketplace. No real account, no real people's private data.",
                  [("News feed", { [unowned self] in self.say("Feed: NorthAble Lynkz posted about music day. A friend shared a soundfont video. The congregation picnic photos are described aloud, every one. Reactions: love, love, love.", true); self.facebookApp(device: device, back: back) }),
                   ("Groups", { [unowned self] in self.say("Groups: Blind and Low Vision NZ community, audiogame fans, soundfont lovers. New posts read aloud, comments kind.", true); self.facebookApp(device: device, back: back) }),
                   ("Marketplace", { [unowned self] in self.say("Marketplace near Whangārei: talking microwave, $60.00. Retro iPad mini, $80.00. Sellers message back politely, pickup described step by step.", true); self.facebookApp(device: device, back: back) }),
                   ("Post an update", { [unowned self] in self.sfx("app_message_pop"); self.say("Posted: Having a great day with my Joyomon. Comments arrive: ka pai, love this, give them a pat from us.", true); self.d.needs.add("mood", 6); self.save(); self.facebookApp(device: device, back: back) })], back: back)
    }

    func appStoreUpdates(device: String, back: @escaping () -> Void) {
        let list = DeviceApps.apps.map { "\($0.name) update, \($0.updateSizeText)" }.joined(separator: ". ")
        appScreen("App Store updates", "Updates available on \(device), every file size spoken. \(list).",
                  [("Update all apps", { [unowned self] in
                      self.sfx("app_update_download")
                      self.say("Downloading updates with spoken progress. \(list). Installing. Done, all apps updated, VoiceOver never left.", true)
                      self.sfx("app_update_done"); self.appStoreUpdates(device: device, back: back)
                  })], back: back)
    }

    func betaUpdates(device: String, back: @escaping () -> Void) {
        let platform = device.lowercased().contains("ipad") ? "iPadOS" : "iOS"
        let updates = DeviceApps.betaUpdates.filter { $0.platform == platform }
        var buttons: [(String, () -> Void)] = updates.map { update in
            (update.label, { [unowned self] in self.betaDetail(update, device: device, back: back) })
        }
        buttons.append(("Beta channel: developer and public beta", { [unowned self] in
            self.say("Beta updates are on. Developer beta arrives first, public beta a little later. You can turn betas off any time and roll back, kindly, with no data lost.", true)
            self.betaUpdates(device: device, back: back)
        }))
        appScreen("Software Update, \(platform) betas", "Settings, Software Update on \(device). Beta channel on. Every update shows version, build, release notes and file size.",
                  buttons, back: back)
    }

    func betaDetail(_ update: DeviceApps.BetaUpdate, device: String, back: @escaping () -> Void) {
        appScreen(update.label, "\(update.label). Release notes: \(update.notes) \(DeviceApps.storageCheck(freeGB: 24.5, neededGB: update.sizeGB))",
                  [("Download and install, \(update.sizeText)", { [unowned self] in self.installBeta(update, device: device, back: back) }),
                   ("Check storage with a nearly full device", { [unowned self] in
                       self.say(DeviceApps.storageCheck(freeGB: 2.1, neededGB: update.sizeGB), true)
                       self.betaDetail(update, device: device, back: back)
                   }),
                   ("Roll back to stable", { [unowned self] in
                       self.sfx("app_update_done")
                       self.say("Rolling back to stable \(update.platform). Restarting. VoiceOver is back first, all your voices, files and saves exactly where you left them.", true)
                       self.betaUpdates(device: device, back: back)
                   })], back: back)
    }

    func installBeta(_ update: DeviceApps.BetaUpdate, device: String, back: @escaping () -> Void) {
        sfx("app_update_download"); haptic("pat")
        let totalMB = update.sizeGB * 1024
        say("Downloading \(update.label). 25 percent, \(Int(totalMB * 0.75)) MB remaining. 50 percent, \(Int(totalMB * 0.5)) MB remaining. 75 percent, \(Int(totalMB * 0.25)) MB remaining. 100 percent, download complete. Preparing update. Verifying update. Installing, progress bar spoken. Restarting \(device). Apple logo, progress bar, then VoiceOver is back first, before anything else.", true)
        passTime(45)
        sfx("app_update_done"); haptic("encourage")
        d.needs.add("mood", 8); save()
        say("Update complete: \(update.label). New features to explore: \(update.notes) If a beta bug bites, rollback is in Software Update, kindly, with nothing lost.", true)
        betaUpdates(device: device, back: back)
    }
}
