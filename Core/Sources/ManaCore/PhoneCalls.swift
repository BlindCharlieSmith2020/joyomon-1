// SPDX-License-Identifier: GPL-2.0-or-later
// Phone keypad and calls from anyone. Charlie supplied three real
// numbers in chat for Raumanga Medical Centre, his own mobile, and the
// district nurses with an extension. They belong only in the constants
// below (game code/contacts), never in reports, tests or memory. The
// subagent implementing this did not have the values in its inherited
// context, so the constants are empty placeholders for the parent agent
// to fill from Charlie's message before pushing; contacts remain
// callable from Contacts either way, and dialling matches once filled.
import Foundation

public enum SuppliedNumbers {
    public static let raumangaMedicalCentre = "094387161"
    public static let charlieMobile = "02108442930"
    public static let districtNurses = "094304101"
    public static let districtNursesExtension = "60960"
}

public enum PhoneDial {
    public static func digitsOnly(_ s: String) -> String { s.filter { $0.isNumber } }

    public static let extraContacts: [PhoneContact] = [
        PhoneContact(id: "michael", name: "Michael", number: "027 555 0107",
                     greeting: "Hey Charlie, Michael here. I made you an Optislim. It is... a surprise flavour. Again.",
                     topics: [("Ask about the Optislim", "It said chocolate on the pack. What it tastes like is between you and the shake."),
                              ("Arrange housework day", "Monday, Tuesday, Wednesday, I will be there. Sheets, shower, the works."),
                              ("Thank Michael", "Any time, cousin. That is what whānau is for.")],
                     textReplies: ["on my way cousin", "shake is in the fridge. good luck", "see you monday"]),
        PhoneContact(id: "treena", name: "Aunty Treena", number: "021 555 0128",
                     greeting: "Kia ora love, Aunty Treena. Medications are measured, and I can drive you to the hall or the shops.",
                     topics: [("Ask for a lift", "Of course love. Kingdom Hall or shops, just say when."),
                              ("Ask about medications", "Morning and night bottles are all measured out for you."),
                              ("Thank Aunty Treena", "You are welcome, love. We look after each other in this house.")],
                     textReplies: ["lift whenever you need, love", "medications are ready", "see you at home"]),
        PhoneContact(id: "basil", name: "Uncle Basil", number: "022 555 0136",
                     greeting: "Basil here. Front yard is looking tidy, if I do say so myself.",
                     topics: [("Ask about the yard", "Cleaned it up. Murray helped, mostly by laughing."),
                              ("Chat", "Good to hear your voice, Charlie.")],
                     textReplies: ["yard is tidy", "see you in the kitchen"]),
        PhoneContact(id: "chemist_warehouse", name: "Chemist Warehouse", number: "09 555 0144",
                     greeting: "Kia ora, Chemist Warehouse. The Optislim department is stocked: chocolate, vanilla, strawberry, banana, coffee and caramel.",
                     topics: [("Ask about Optislim stock", "Sachets and boxes of seven and fourteen, all on the shelf. Michael has not been near them, promise."),
                              ("Ask about opening hours", "Open late, seven days. Come on in.")],
                     textReplies: ["Optislim is in stock", "See you in store"]),
        PhoneContact(id: "whangarei_hospital", name: "Whangārei Hospital", number: "09 555 0155",
                     greeting: "Kia ora, Whangārei Hospital. Emergency Department is on the ground floor, open twenty-four hours. How can we help?",
                     topics: [("Ask about an appointment", "Outpatients, orthotics, neurology and more are booked through Services. We will guide you from the main entrance."),
                              ("Ask about parking", "Main public car park near the main entrance, with thirty-three accessible parks and a bus stop on Maunu Road.")],
                     textReplies: ["Whangārei Hospital: appointment reminder", "Whangārei Hospital: we look forward to seeing you"]),
        PhoneContact(id: "raumanga_medical", name: "Raumanga Medical Centre", number: SuppliedNumbers.raumangaMedicalCentre,
                     greeting: "Kia ora, Raumanga Medical Centre. How can we help today?",
                     topics: [("Book an appointment", "Booked in. We will look after you, and Doctor Locke sends his regards."),
                              ("Ask about a prescription", "Your prescription is ready to collect, labelled in large print."),
                              ("Ask for sickness help", "Rest, fluids, and ring us again if you feel worse. A nurse can check in by phone.")],
                     textReplies: ["Raumanga Medical Centre: appointment reminder", "Raumanga Medical Centre: prescription ready"]),
        PhoneContact(id: "district_nurses", name: "District Nurses", number: SuppliedNumbers.districtNurses,
                     greeting: "Kia ora, district nurses. We can arrange a home visit, wound care, or a check-in call.",
                     topics: [("Arrange a nurse visit", "Booked. A district nurse will visit at home and ring before arriving."),
                              ("Ask for sickness help", "Small sips, rest, and we will check on you again tomorrow. You are not on your own."),
                              ("Thank the nurses", "You are very welcome, Charlie. That is what we are here for.")],
                     textReplies: ["District nurses: visit booked", "District nurses: checking in, how are you feeling?"]),
        PhoneContact(id: "kingdom_hall", name: "Kingdom Hall brothers and sisters", number: "09 555 0166",
                     greeting: "Kia ora Charlie, lovely to hear from you. Meeting times, ministry arrangements, or a lift to Waipapa by albatross?",
                     topics: [("Ask about the meeting", "Songs, public talk, Watchtower study, and tea afterwards. A seat is saved for you and your Joyomon."),
                              ("Arrange ministry", "Ministry group is arranged, with someone to work with you and plenty of encouragement.")],
                     textReplies: ["See you at the meeting", "Ministry group arranged, encouragement included"]),
        PhoneContact(id: "charlie_own", name: "My own mobile", number: SuppliedNumbers.charlieMobile,
                     greeting: "You have reached Charlie. He is probably out adventuring with his Joyomon. Leave a message after the beep.",
                     topics: [("Leave yourself a message", "Beep. Future Charlie, you are doing great. Love, present Charlie.")],
                     textReplies: ["Note to self: you are doing great."]),
    ]

    public static var allContacts: [PhoneContact] { PhoneContacts.all + extraContacts }

    public enum Outcome: Equatable {
        case contact(PhoneContact)
        case ownVoicemail
        case voicemail, wrongNumber, busy, disconnected, ringingNoAnswer
    }

    public static func outcome(dialled: String, extension ext: String = "", ownNumber: String = SuppliedNumbers.charlieMobile) -> Outcome {
        let digits = digitsOnly(dialled)
        if digits.isEmpty { return .disconnected }
        if !ownNumber.isEmpty && digits == digitsOnly(ownNumber) { return .ownVoicemail }
        for contact in allContacts where !contact.number.isEmpty && digitsOnly(contact.number) == digits {
            if contact.id == "district_nurses" && !SuppliedNumbers.districtNursesExtension.isEmpty
                && digitsOnly(ext) != digitsOnly(SuppliedNumbers.districtNursesExtension) {
                return .voicemail
            }
            return contact.id == "charlie_own" ? .ownVoicemail : .contact(contact)
        }
        // Deterministic realistic outcomes for unknown numbers.
        let hash = digits.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        switch hash % 5 {
        case 0: return .voicemail
        case 1: return .wrongNumber
        case 2: return .busy
        case 3: return .disconnected
        default: return .ringingNoAnswer
        }
    }

    public static let callerPool: [String] = [
        "Mum Mere", "Nikau", "Michael", "Aunty Treena", "Uncle Basil", "Professor Kingi", "Tama",
        "Uncle Rewi", "Chemist Warehouse", "Whangārei Hospital", "Raumanga Medical Centre",
        "District Nurses", "Kingdom Hall brothers and sisters", "NorthAble Lynkz", "One NZ",
        "Noel Leeming", "Forget Me Not Adult Daycare Centre", "a friendly neighbour",
        "the dairy owner", "a towns-person you helped once",
    ]

    public static func caller(rng: inout RNG) -> String { rng.pick(callerPool) }

    public static let catalogueRows: [SoundRow] =
        (0...9).map { SoundRow(key: "svc_dtmf_\($0)", desc: "Phone keypad DTMF tone, digit \($0). Generated unless you supply svc_dtmf_\($0).wav", loops: false, ext: "wav") }
        + [SoundRow(key: "svc_phone_busy", desc: "Phone busy tone. Generated unless you supply svc_phone_busy.wav", loops: false, ext: "wav"),
           SoundRow(key: "svc_phone_disconnected", desc: "Phone disconnected tone. Generated unless you supply svc_phone_disconnected.wav", loops: false, ext: "wav"),
           SoundRow(key: "svc_phone_voicemail", desc: "Voicemail beep. Generated unless you supply svc_phone_voicemail.wav", loops: false, ext: "wav")]
}

extension GameApp {
    public func openDialPad(entered: String = "", ext: String = "", enteringExtension: Bool = false) {
        silenceSonar()
        let shown = entered.isEmpty ? "no number yet" : entered
        var items: [MenuItem] = (0...9).map { digit in
            MenuItem("\(digit)", { [unowned self] in
                self.sfx("svc_dtmf_\(digit)"); self.haptic("keypad_key")
                if enteringExtension { self.openDialPad(entered: entered, ext: ext + String(digit), enteringExtension: true) }
                else { self.openDialPad(entered: entered + String(digit), ext: ext) }
            })
        }
        items.append(MenuItem("Backspace", { [unowned self] in
            self.sfx("svc_keypad_clear"); self.haptic("keypad_clear")
            if enteringExtension { self.openDialPad(entered: entered, ext: String(ext.dropLast()), enteringExtension: true) }
            else { self.openDialPad(entered: String(entered.dropLast()), ext: ext) }
        }))
        items.append(MenuItem("Clear", { [unowned self] in self.sfx("svc_keypad_clear"); self.openDialPad() }))
        items.append(MenuItem(enteringExtension ? "Extension entered: \(ext.isEmpty ? "none" : ext). Back to number" : "Enter extension",
                              { [unowned self] in self.openDialPad(entered: entered, ext: ext, enteringExtension: !enteringExtension) }))
        items.append(MenuItem("Call \(shown)\(ext.isEmpty ? "" : ", extension \(ext)")",
                              { [unowned self] in self.dialNumber(entered, extension: ext) }))
        items.append(MenuItem("Recent calls", { [unowned self] in self.say(self.recentCallsText(), true); self.openDialPad(entered: entered, ext: ext) }))
        items.append(MenuItem("Contacts", { [unowned self] in self.openContacts() }))
        items.append(MenuItem("Back to Phone", { [unowned self] in self.openPhoneApp() }))
        let m = menu("Phone keypad", items,
                     intro: "Dial pad. Number so far: \(shown)\(ext.isEmpty ? "" : ", extension \(ext)"). \(enteringExtension ? "Entering extension digits now." : "Choose digits; each key plays its DTMF tone.") Backspace, clear, extension, then Call.")
        m.onBack = { [unowned self] in self.openPhoneApp() }
        push(m)
    }

    public func dialNumber(_ number: String, extension ext: String = "") {
        silenceSonar()
        let label = ext.isEmpty ? number : "\(number) extension \(ext)"
        d.recentCalls.append("Day \(d.day): dialled \(label)")
        if d.recentCalls.count > 50 { d.recentCalls.removeFirst(d.recentCalls.count - 50) }
        save()
        switch PhoneDial.outcome(dialled: number, extension: ext) {
        case .contact(let contact):
            say("Dialling \(contact.name). Ring ring, ring ring.", true)
            callContact(contact)
        case .ownVoicemail:
            sfx("svc_phone_voicemail"); haptic("pat")
            say("Ring ring. You have reached Charlie. He is probably out adventuring with his Joyomon. Leave a message after the beep. Beep. Future Charlie, you are doing great. Love, present Charlie. You hang up, grinning at your own echo.", true)
            d.needs.add("mood", 6); save(); openPhoneApp()
        case .voicemail:
            sfx("svc_phone_voicemail")
            say("Ring ring, ring ring. Voicemail: please leave a message after the tone. Beep. You leave a kind message and hang up.", true)
            openPhoneApp()
        case .wrongNumber:
            say("Ring ring. Hello? Sorry, wrong number, but have a lovely day anyway. Click. A friendly wrong number.", true)
            openPhoneApp()
        case .busy:
            sfx("svc_phone_busy")
            say("Beep beep beep. The number is busy. You can try again later, or text instead.", true)
            openPhoneApp()
        case .disconnected:
            sfx("svc_phone_disconnected")
            say("The number you have dialled is not connected. Please check the number and try again.", true)
            openPhoneApp()
        case .ringingNoAnswer:
            sfx("svc_phone_ring")
            say("Ring ring, ring ring, ring ring. No answer. You hang up and leave it for another time.", true)
            openPhoneApp()
        }
    }

    public func recentCallsText() -> String {
        if d.recentCalls.isEmpty && d.missedCalls.isEmpty { return "No recent calls yet." }
        return "Recent calls. " + (d.recentCalls.suffix(10) + d.missedCalls.suffix(10)).joined(separator: ". ") + "."
    }

    /// A call from anyone: any contact, service or towns-person.
    public func incomingCall(from caller: String? = nil) {
        guard set.incoming_call_frequency != "off" else {
            say("Incoming calls are off in Settings, so the phone stays quiet.", true); return
        }
        let who = caller ?? PhoneDial.caller(rng: &rng)
        silenceSonar()
        sfx("svc_phone_ring"); haptic("encourage")
        let items: [MenuItem] = [
            MenuItem("Answer call from \(who)", { [unowned self] in
                if let contact = PhoneDial.allContacts.first(where: { $0.name == who }) {
                    self.callContact(contact)
                } else {
                    self.dialog([(who, "Kia ora Charlie, it's \(who). Just ringing to say hello, encourage you, and see how you and your Joyomon are doing."),
                                 (self.d.name, "Kia ora! Lovely to hear from you.")]) { [unowned self] in
                        self.d.needs.add("mood", 8); self.passTime(5); self.save(); self.openPhoneApp()
                    }
                }
            }),
            MenuItem("Decline politely", { [unowned self] in
                self.d.missedCalls.append("Day \(self.d.day): declined call from \(who)")
                self.say("You decline politely. \(who) can text or ring again later.", true); self.save(); self.openPhoneApp()
            }),
            MenuItem("Send to voicemail", { [unowned self] in
                self.d.missedCalls.append("Day \(self.d.day): missed call from \(who)")
                self.d.voicemails.append("Day \(self.d.day), \(who): Kia ora Charlie, just ringing to encourage you. Ring back when you can. Love and blessings.")
                self.sfx("svc_phone_voicemail")
                self.say("Sent to voicemail. \(who) leaves a kind message you can play back in Phone.", true); self.save(); self.openPhoneApp()
            }),
            MenuItem("Text back instead", { [unowned self] in
                self.d.missedCalls.append("Day \(self.d.day): texted back \(who)")
                self.say("You text \(who): Kia ora, sorry I missed your call, thinking of you. They reply with a smile.", true)
                self.d.needs.add("mood", 4); self.save(); self.openPhoneApp()
            }),
        ]
        let m = menu("Incoming call", items, intro: "Incoming call from \(who). Caller ID spoken, ringtone playing. Answer, decline, send to voicemail, or text back. Sonar and beacons are paused during the call.")
        push(m)
    }

    public func voicemailText() -> String {
        d.voicemails.isEmpty ? "No voicemail messages." : "Voicemail. " + d.voicemails.suffix(10).joined(separator: " ")
    }
}
