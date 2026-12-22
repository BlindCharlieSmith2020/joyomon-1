// SPDX-License-Identifier: GPL-2.0-or-later
// Kindness Detector (1.4.15): a playful, fictional in-game iPhone app.
// It scans the people actually present on Charlie's current map, finds the
// kindness in every one of them, and lets him keep a persistent
// "To be protected people" list. It never labels anyone unkind and makes
// no real-world claims: readings are deterministic game flavour derived
// from each person's name, role and dialogue.
import Foundation

/// One person Charlie has chosen to protect, saved in the phone.
public struct ProtectedPerson: Codable, Equatable {
    public var name: String
    public var firstDetectedAt: String   // map/place name
    public var day: Int
    public var timeText: String
    public var kindnessNote: String
    public init(name: String, firstDetectedAt: String, day: Int, timeText: String, kindnessNote: String) {
        self.name = name; self.firstDetectedAt = firstDetectedAt
        self.day = day; self.timeText = timeText; self.kindnessNote = kindnessNote
    }
    public var summary: String {
        "\(name). First detected at \(firstDetectedAt), \(timeText). \(kindnessNote)"
    }
}

public enum KindnessDetector {
    public static let listTitle = "To be protected people"
    /// Manhattan steps. The whole current area, generously, so a hall,
    /// shop or street full of people all register.
    public static let scanRadius = 24

    public struct Detection: Equatable {
        public let name: String
        public let what: String
        public let at: P
        public let distance: Int
        public let bearing: String
        public let reading: Int          // 78...100, kindness only
        public let reason: String
        public var placeText: String {
            distance == 0 ? "right here" : "\(plural(distance, "step")) \(bearing)"
        }
        public var label: String {
            "\(name), \(placeText), kindness reading \(reading) percent"
        }
        public var detail: String {
            "\(name), \(what). \(placeText). Kindness reading \(reading) percent. \(reason)"
        }
    }

    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "svc_kindness_scan", desc: "Kindness Detector scanning, a gentle rising chime. Generated unless you supply svc_kindness_scan.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_kindness_found", desc: "Kindness Detector found a selfless person, warm resolving chime. Generated unless you supply svc_kindness_found.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_kindness_added", desc: "Person added to To be protected people, soft happy tick. Generated unless you supply svc_kindness_added.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_kindness_empty", desc: "Kindness Detector found nobody nearby, kind low note. Generated unless you supply svc_kindness_empty.wav", loops: false, ext: "wav"),
    ]

    /// Stable across runs and devices (never Swift's randomised hashValue).
    static func stableHash(_ text: String) -> Int {
        var h = 5381
        for scalar in text.lowercased().unicodeScalars {
            h = ((h &* 33) &+ Int(scalar.value)) & 0x3fffffff
        }
        return h
    }

    static func dialogueText(_ npc: NPC) -> String {
        var parts: [String] = []
        func walk(_ acts: [Act]) {
            for act in acts {
                switch act {
                case .say(let s), .narrate(let s): parts.append(s)
                case .line(_, let s): parts.append(s)
                case .ifFlag(_, let a, let b): walk(a); walk(b)
                case .choice(_, let options): for (_, a) in options { walk(a) }
                default: break
                }
            }
        }
        for talk in npc.talks { walk(talk.acts) }
        return parts.joined(separator: " ")
    }

    public static func reading(name: String, what: String, dialogue: String) -> Int {
        let base = 78 + stableHash(name + "|" + what) % 18   // 78...95
        let text = (name + " " + what + " " + dialogue).lowercased()
        var bonus = 0
        for word in ["help", "welcome", "thank", "please", "care", "love", "kind",
                     "encourag", "look after", "kia ora", "free", "gift", "heal"]
        where text.contains(word) { bonus += 1 }
        return min(100, base + min(5, bonus))
    }

    public static func reason(name: String, what: String, dialogue: String) -> String {
        let text = (name + " " + what + " " + dialogue).lowercased()
        if text.contains("mum") || text.contains("mother") || text.contains("aunty") || text.contains("uncle") {
            return "Family kindness detected: the sort of person who makes sure you have eaten, then asks again just in case."
        }
        if text.contains("nurse") || text.contains("doctor") || text.contains("clinic") || text.contains("hospital") {
            return "Caring-for-people kindness detected: gentle hands, patient words, and time made for whoever needs it."
        }
        if text.contains("professor") || text.contains("teacher") || text.contains("school") {
            return "Teaching kindness detected: knowledge shared freely, with encouragement for every learner."
        }
        if text.contains("shop") || text.contains("counter") || text.contains("checkout") || text.contains("cafe") || text.contains("café") {
            return "Everyday kindness detected: a warm greeting, patience in the queue, and help offered before it is asked for."
        }
        if text.contains("help") || text.contains("welcome") || text.contains("thank") {
            return "Helpful kindness detected: their own words give them away, in the nicest possible way."
        }
        let pool = [
            "Quiet selflessness detected: the kind of person who holds the door, checks you are all right, and means it.",
            "Warm-hearted altruism detected: they would share their last biscuit and insist you take the bigger half.",
            "Gentle kindness detected: a listening ear, a ready smile, and time for other people.",
            "Selfless streak detected: first to volunteer, last to take any credit.",
            "Kindness all through: the detector is fairly sure this one looks after people just because they can.",
        ]
        return pool[stableHash(name + "|" + what) % pool.count]
    }

    public static func detection(name: String, what: String, dialogue: String, at: P, from pos: P) -> Detection {
        let hit = Beacon.hit(name: name, at: at, from: pos)
        return Detection(name: name, what: what, at: at, distance: hit.distance,
                         bearing: hit.bearing,
                         reading: reading(name: name, what: what, dialogue: dialogue),
                         reason: reason(name: name, what: what, dialogue: dialogue))
    }
}

extension GameApp {
    /// Everyone visible on the current map within scan range, nearest first.
    public func kindnessDetections() -> [KindnessDetector.Detection] {
        let m = currentMap
        var found: [KindnessDetector.Detection] = []
        for (c, p) in m.npcPositions {
            guard let npc = m.npcs[c], npcVisible(npc) else { continue }
            let d = KindnessDetector.detection(name: npc.name, what: npc.what,
                                               dialogue: KindnessDetector.dialogueText(npc),
                                               at: p, from: pos)
            if d.distance <= KindnessDetector.scanRadius { found.append(d) }
        }
        return found.sorted {
            $0.distance != $1.distance ? $0.distance < $1.distance : $0.name < $1.name
        }
    }

    public func isProtected(_ name: String) -> Bool {
        d.protectedPeople.contains { $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }

    /// Adds one detected person. Returns false when already on the list.
    @discardableResult
    public func addProtected(_ detection: KindnessDetector.Detection) -> Bool {
        guard !isProtected(detection.name) else { return false }
        d.protectedPeople.append(ProtectedPerson(
            name: detection.name,
            firstDetectedAt: currentMap.name,
            day: d.day,
            timeText: d.timeText,
            kindnessNote: "Kindness reading \(detection.reading) percent. \(detection.reason)"))
        save()
        return true
    }

    func openKindnessDetector() {
        silenceSonar()
        sfx("svc_kindness_scan", vol: 0.7)
        let count = d.protectedPeople.count
        phoneScreen("Kindness Detector",
                    "A playful in-game detector for altruists and selfless people nearby. It only ever finds kindness; nobody is labelled unkind. You are at \(currentMap.name). \(KindnessDetector.listTitle): \(plural(count, "person", "people")) so far.",
                    [("Scan the area for altruists", { self.kindnessScan() }),
                     ("View \(KindnessDetector.listTitle), \(plural(count, "person", "people"))", { self.protectedPeopleList() }),
                     ("Scan myself", { self.kindnessSelfScan() }),
                     ("Back to the Home Screen", { self.iphoneHome() })],
                    onBack: { self.iphoneHome() })
    }

    func kindnessScan() {
        silenceSonar()
        sfx("svc_kindness_scan")
        haptic("kindness_scan")
        let found = kindnessDetections()
        guard !found.isEmpty else {
            sfx("svc_kindness_empty")
            phoneScreen("Kindness Detector",
                        "Scanning \(currentMap.name). Listening for kind hearts, 25 percent. 50 percent. 75 percent. 100 percent. Nobody else is nearby just now, and that is all right: the detector found no one to add here. Try a busier place, a shop, a hall, a clinic waiting room, or somewhere family and friends gather, then scan again.",
                        [("Scan again", { self.kindnessScan() }),
                         ("View \(KindnessDetector.listTitle)", { self.protectedPeopleList() }),
                         ("Back to Kindness Detector", { self.openKindnessDetector() }),
                         ("Back to the Home Screen", { self.iphoneHome() })],
                        onBack: { self.openKindnessDetector() })
            return
        }
        sfx("svc_kindness_found")
        haptic("kindness_found")
        var buttons: [(String, () -> Void)] = found.map { person in
            let suffix = isProtected(person.name) ? ", already in \(KindnessDetector.listTitle)" : ""
            return ("\(person.label)\(suffix)", { self.kindnessPerson(person) })
        }
        buttons.append(("Add all detected to \(KindnessDetector.listTitle)", { self.addAllProtected(found) }))
        buttons.append(("View \(KindnessDetector.listTitle)", { self.protectedPeopleList() }))
        buttons.append(("Scan again", { self.kindnessScan() }))
        buttons.append(("Back to Kindness Detector", { self.openKindnessDetector() }))
        buttons.append(("Back to the Home Screen", { self.iphoneHome() }))
        let nearest = found[0]
        phoneScreen("Kindness Detector results",
                    "Scanning \(currentMap.name). Listening for kind hearts, 25 percent. 50 percent. 75 percent. 100 percent. Warning, altruism detected. \(plural(found.count, "selfless person", "selfless people")) nearby, nearest first. Nearest is \(nearest.name), \(nearest.placeText), kindness reading \(nearest.reading) percent. Choose a person to hear why, and to add them to \(KindnessDetector.listTitle).",
                    buttons, onBack: { self.openKindnessDetector() })
    }

    func kindnessPerson(_ person: KindnessDetector.Detection) {
        let already = isProtected(person.name)
        phoneScreen(person.name,
                    "\(person.detail)\(already ? " \(person.name) is already in \(KindnessDetector.listTitle), safe and sound." : "") Please look after yourself for once, you beautiful person you.",
                    [(already ? "\(person.name) is already protected" : "Add \(person.name) to \(KindnessDetector.listTitle)",
                      { self.addProtectedAndReport(person) }),
                     ("View \(KindnessDetector.listTitle)", { self.protectedPeopleList() }),
                     ("Back to scan results", { self.kindnessScan() }),
                     ("Back to the Home Screen", { self.iphoneHome() })],
                    onBack: { self.kindnessScan() })
    }

    func addProtectedAndReport(_ person: KindnessDetector.Detection) {
        if addProtected(person) {
            sfx("svc_kindness_added"); haptic("kindness_added")
            say("\(person.name) added to \(KindnessDetector.listTitle). \(plural(d.protectedPeople.count, "person", "people")) protected so far. They will be looked after.", true)
        } else {
            say("\(person.name) is already in \(KindnessDetector.listTitle). No duplicates; one warm place on the list each.", true)
        }
        protectedPeopleList()
    }

    func addAllProtected(_ found: [KindnessDetector.Detection]) {
        var added: [String] = []
        for person in found where addProtected(person) { added.append(person.name) }
        if added.isEmpty {
            say("Everyone detected is already in \(KindnessDetector.listTitle). \(plural(d.protectedPeople.count, "person", "people")) protected so far.", true)
        } else {
            sfx("svc_kindness_added"); haptic("kindness_added")
            say("Added \(added.joined(separator: ", ")) to \(KindnessDetector.listTitle). \(plural(d.protectedPeople.count, "person", "people")) protected so far. Every one of them will be looked after.", true)
        }
        protectedPeopleList()
    }

    func kindnessSelfScan() {
        sfx("svc_kindness_found"); haptic("kindness_found")
        let me = KindnessDetector.detection(
            name: d.name, what: "you, the one holding the iPhone",
            dialogue: "help welcome thank care love kind encourag gift",
            at: pos, from: pos)
        phoneScreen("Kindness Detector, self scan",
                    "Scanning you. 25 percent. 50 percent. 75 percent. 100 percent. Warning, altruism detected, please look after yourself for once, you beautiful person you. Kindness reading \(me.reading) percent, right here. The detector insists you count too.",
                    [(isProtected(me.name) ? "You are already protected" : "Add myself to \(KindnessDetector.listTitle)",
                      { self.addProtectedAndReport(me) }),
                     ("View \(KindnessDetector.listTitle)", { self.protectedPeopleList() }),
                     ("Back to Kindness Detector", { self.openKindnessDetector() }),
                     ("Back to the Home Screen", { self.iphoneHome() })],
                    onBack: { self.openKindnessDetector() })
    }

    func protectedPeopleList() {
        silenceSonar()
        let people = d.protectedPeople
        var buttons: [(String, () -> Void)] = people.map { person in
            ("\(person.name), first detected at \(person.firstDetectedAt)", { self.protectedPersonDetail(person.name) })
        }
        if !people.isEmpty {
            buttons.append(("Clear \(KindnessDetector.listTitle)", { self.confirmClearProtected() }))
        }
        buttons.append(("Scan the area for altruists", { self.kindnessScan() }))
        buttons.append(("Back to Kindness Detector", { self.openKindnessDetector() }))
        buttons.append(("Back to the Home Screen", { self.iphoneHome() }))
        phoneScreen(KindnessDetector.listTitle,
                    people.isEmpty
                        ? "Nobody here yet. When the Kindness Detector finds a selfless person nearby, add them and they will be kept safe on this list, with where and when you first detected them."
                        : "\(plural(people.count, "person", "people")) to be protected. Choose a name to hear their kindness note, or to remove them. This list is saved in your phone and stays between visits.",
                    buttons, onBack: { self.openKindnessDetector() })
    }

    func protectedPersonDetail(_ name: String) {
        guard let person = d.protectedPeople.first(where: { $0.name == name }) else {
            protectedPeopleList(); return
        }
        phoneScreen(person.name, person.summary,
                    [("Remove \(person.name) from \(KindnessDetector.listTitle)", { self.removeProtected(person.name) }),
                     ("Back to \(KindnessDetector.listTitle)", { self.protectedPeopleList() }),
                     ("Back to the Home Screen", { self.iphoneHome() })],
                    onBack: { self.protectedPeopleList() })
    }

    func removeProtected(_ name: String) {
        d.protectedPeople.removeAll { $0.name == name }
        save()
        say("\(name) removed from \(KindnessDetector.listTitle). \(plural(d.protectedPeople.count, "person", "people")) remain. They are still a kind person; the list just has one fewer name.", true)
        protectedPeopleList()
    }

    func confirmClearProtected() {
        phoneScreen("Clear \(KindnessDetector.listTitle)?",
                    "This removes all \(plural(d.protectedPeople.count, "person", "people")) from \(KindnessDetector.listTitle). The people themselves stay kind; only the list is cleared. Are you sure?",
                    [("Yes, clear \(KindnessDetector.listTitle)", {
                        self.d.protectedPeople = []
                        self.save()
                        self.say("\(KindnessDetector.listTitle) cleared. Scan somewhere busy whenever you are ready to begin again.", true)
                        self.protectedPeopleList()
                     }),
                     ("No, keep everyone protected", { self.protectedPeopleList() })],
                    onBack: { self.protectedPeopleList() })
    }
}
