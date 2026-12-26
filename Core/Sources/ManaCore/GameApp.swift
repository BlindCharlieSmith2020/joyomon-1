// SPDX-License-Identifier: GPL-2.0-or-later
// The app shell: the host protocol the iOS layer implements, the screen stack, menus, readers, dialogue and
// text entry. Everything is driven by key events and spoken through the host, so the same logic runs on the
// iPad and iPhone and in unit tests.
import Foundation

public let APP_TITLE = "Joyomon 1: New Zealand and the Pleasures of Life Itself"
public let APP_VERSION = "1.4.17"
public let APP_BUILD = 36

/// One looping sound placed in the world (water, a geyser, a waterfall, a door).
public struct LoopVoice: Equatable {
    public let id: String
    public let key: String
    public let pan: Double
    public let vol: Double
    public init(id: String, key: String, pan: Double, vol: Double) {
        self.id = id; self.key = key; self.pan = pan; self.vol = vol
    }
}

public protocol GameHost: AnyObject {
    func speak(_ text: String, interrupt: Bool)
    /// Speak as a character voice group (see VoiceGroups). Explicitly cast
    /// groups use their installed voice even while VoiceOver is on.
    func speakAs(_ text: String, interrupt: Bool, group: String)
    func installedVoices() -> [InstalledVoice]
    func testCharacterVoice(group: String, sample: String)
    func stopSpeech()
    /// A one-shot sound. pan -1 (left) ... 1 (right).
    func play(_ key: String, pan: Double, vol: Double)
    func music(_ key: String?)
    func ambience(_ key: String?)
    func loops(_ voices: [LoopVoice])
    /// Continuous cardinal wall sonar: the four voices for where the player
    /// stands (gain already includes the player's sonar volume; all-zero or
    /// an empty list means silence). Hosts generate the tones themselves, or
    /// loop the player's own wall_north.wav etc. from the Sounds folder.
    func wallSonar(_ voices: [WallSonarVoice])
    /// A haptic event by name with its pattern (DualSense handles; iPhone uses its own engine, iPad skips).
    func haptic(_ name: String, _ steps: [HStep])
    func triggerProfile(_ kind: String?)
    func applySettings(_ s: Settings)
    /// Which installed voice the built-in voice setting picked, for the settings menu.
    func voiceDescription() -> String
    /// Ask for typed text with an accessible text field. Return false if there is no way to show one.
    func requestText(title: String, message: String, initial: String, done: @escaping (String?) -> Void) -> Bool
    /// Ask for a whole number with an accessible number-pad field. Return false if there is no way to show one.
    func requestNumber(title: String, message: String, initial: String, done: @escaping (String?) -> Void) -> Bool
    /// Push-to-talk voice chat: recognise one spoken line, on-device where available. False = typed fallback.
    func requestVoiceChat(done: @escaping (String?) -> Void) -> Bool
    func speechBackendName() -> String
    func hapticsStateText() -> String
    func soundPacks() -> [String]
    func exportDefaultSounds() -> String
    func reloadSounds() -> String
    func soundsFolderText() -> String
    func previewSound(_ key: String) -> String
    func randomSeed() -> UInt64
}

public extension GameHost {
    /// Hosts without generated tones (tests, other platforms) stay silent.
    func wallSonar(_ voices: [WallSonarVoice]) {}
    /// Hosts without a native number field fall back to the built-in spoken text entry.
    func requestNumber(title: String, message: String, initial: String, done: @escaping (String?) -> Void) -> Bool { false }
    func requestVoiceChat(done: @escaping (String?) -> Void) -> Bool { false }
    func speakAs(_ text: String, interrupt: Bool, group: String) { speak(text, interrupt: interrupt) }
    func installedVoices() -> [InstalledVoice] { [] }
    func testCharacterVoice(group: String, sample: String) { speakAs(sample, interrupt: true, group: group) }
}

// MARK: - screens

open class Screen {
    public unowned let app: GameApp
    public init(_ app: GameApp) { self.app = app }
    open func onShow() {}
    open func key(_ ev: KeyEvent) {}
    open func keyUp(_ ev: KeyEvent) {}
    open func update(_ dt: Double) {}
    open func title() -> String { "" }
    open var context: InputContext { .menu }
}

public struct MenuItem {
    public var label: () -> String
    public var action: (() -> Void)?
    public var adjust: ((Int) -> Void)?
    public var info: (() -> String)?
    public init(_ text: String, _ action: (() -> Void)? = nil, info: (() -> String)? = nil) {
        self.label = { text }; self.action = action; self.info = info
    }
    public init(label: @escaping () -> String, _ action: (() -> Void)? = nil, adjust: ((Int) -> Void)? = nil, info: (() -> String)? = nil) {
        self.label = label; self.action = action; self.adjust = adjust; self.info = info
    }
}

public class MenuScreen: Screen {
    public var items: [MenuItem]
    public var i = 0
    let _title: String
    var intro: String
    public var ctx: InputContext = .menu
    public var onBack: (() -> Void)?
    public var canGoBack = true
    public var onKey: ((KeyEvent) -> Bool)?
    public var builder: (() -> [MenuItem])?
    var shown = false

    public init(_ app: GameApp, _ title: String, _ items: [MenuItem], intro: String = "") {
        self.items = items
        self._title = title
        self.intro = intro
        super.init(app)
    }
    public override func title() -> String { _title }
    public override var context: InputContext { ctx }
    public func label(_ k: Int? = nil) -> String { items.isEmpty ? "Nothing here" : items[k ?? i].label() }
    func speakItem(_ prefix: String = "") {
        guard !items.isEmpty else { app.say(prefix + "Nothing here. Escape goes back.", true); return }
        app.say("\(prefix)\(label()), \(i + 1) of \(items.count)", true)
    }
    public func rebuild() {
        if let b = builder { items = b(); i = min(i, max(0, items.count - 1)) }
    }
    public override func onShow() {
        rebuild()
        let first = !shown
        shown = true
        let pre = first ? "\(_title). " + (intro.isEmpty ? "" : intro + " ") : ""
        speakItem(pre)
    }
    public override func key(_ ev: KeyEvent) {
        if let k = onKey, k(ev) { return }
        let n = items.count
        switch ev.k {
        case .up:
            guard n > 0 else { return }
            if i == 0 { i = n - 1; app.sfx("menu_edge") } else { i -= 1; app.sfx("menu_move") }
            speakItem()
        case .down:
            guard n > 0 else { return }
            if i == n - 1 { i = 0; app.sfx("menu_edge") } else { i += 1; app.sfx("menu_move") }
            speakItem()
        case .home: i = 0; app.sfx("menu_move"); speakItem()
        case .end: i = max(0, n - 1); app.sfx("menu_move"); speakItem()
        case .pageUp: i = max(0, i - 10); app.sfx("menu_move"); speakItem()
        case .pageDown: i = min(max(0, n - 1), i + 10); app.sfx("menu_move"); speakItem()
        case .left, .right:
            guard n > 0 else { return }
            if let adj = items[i].adjust { adj(ev.k == .left ? -1 : 1); app.sfx("menu_toggle"); app.say(label(), true) }
        case .enter, .space:
            guard n > 0 else { app.sfx("menu_edge"); return }
            if let act = items[i].action { app.sfx("menu_select"); act() }
            else if let adj = items[i].adjust { adj(1); app.sfx("menu_toggle"); app.say(label(), true) }
        case .escape:
            guard canGoBack else { app.sfx("menu_edge"); app.say("Please choose one. \(label())", true); return }
            app.sfx("menu_back")
            if let b = onBack { b() } else { app.pop() }
        case .speakCurrent: speakItem()
        case .char("i"):
            if n > 0, let inf = items[i].info { app.say(inf(), true) } else { speakItem() }
        case .f1: app.showHelp()
        case .ctrl: app.host?.stopSpeech()
        case .char(let c) where c.isLetter && c != "i":
            // Jump to the next item starting with that letter.
            guard n > 0 else { return }
            for d in 1...n {
                let k = (i + d) % n
                if items[k].label().lowercased().first == c { i = k; app.sfx("menu_move"); speakItem(); return }
            }
        default: break
        }
    }
}

/// Read a list of lines, one at a time.
public final class Reader: Screen {
    let lines: [String]
    var i = 0
    let _title: String
    public init(_ app: GameApp, _ title: String, _ lines: [String]) { self.lines = lines.isEmpty ? ["Nothing to read."] : lines; self._title = title; super.init(app) }
    public override func title() -> String { _title }
    public override func onShow() { app.say("\(_title). \(lines[i]) Up and Down read more.", true) }
    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .down, .right, .enter, .space:
            if i < lines.count - 1 { i += 1; app.sfx("menu_move"); app.say(lines[i], true) } else { app.sfx("menu_edge"); app.say("End. \(lines[i]) Escape goes back.", true) }
        case .up, .left:
            if i > 0 { i -= 1; app.sfx("menu_move"); app.say(lines[i], true) } else { app.sfx("menu_edge"); app.say(lines[i], true) }
        case .home: i = 0; app.say(lines[i], true)
        case .end: i = lines.count - 1; app.say(lines[i], true)
        case .escape: app.sfx("menu_back"); app.pop()
        case .speakCurrent, .char("r"): app.say(lines[i], true)
        case .ctrl: app.host?.stopSpeech()
        default: break
        }
    }
}

/// Spoken dialogue and narration, one line at a time. Enter (or a double tap) goes on.
public final class DialogScreen: Screen {
    public let lines: [(String?, String)]
    var i = 0
    let done: () -> Void
    public init(_ app: GameApp, _ lines: [(String?, String)], done: @escaping () -> Void) { self.lines = lines; self.done = done; super.init(app) }
    public override var context: InputContext { .dialog }
    public override func title() -> String { "Talking" }
    func text(_ k: Int) -> String {
        let (who, t) = lines[k]
        return who.map { "\($0): \(t)" } ?? t
    }
    public override func onShow() { if i < lines.count { speakLine() } }
    func speakLine() { app.sayDialogue(caption: text(i), spoken: lines[i].1, speaker: lines[i].0) }
    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .enter, .space, .escape, .down, .right:
            i += 1
            if i >= lines.count {
                app.popQuiet()
                done()
            } else { app.sfx("dialog_next"); speakLine() }
        case .speakCurrent, .char("r"), .up, .left: speakLine()
        case .ctrl: app.host?.stopSpeech()
        case .f1: app.showHelp()
        default: break
        }
    }
}

/// A fallback text field when the host can't show one: type letters, Backspace deletes, Enter finishes.
public final class TextEntryScreen: Screen {
    let prompt: String
    var text: String
    let done: (String?) -> Void
    public init(_ app: GameApp, prompt: String, initial: String, done: @escaping (String?) -> Void) {
        self.prompt = prompt; self.text = initial; self.done = done; super.init(app)
    }
    public override func title() -> String { prompt }
    public override func onShow() { app.say("\(prompt) Type, then press Enter. Escape cancels." + (text.isEmpty ? "" : " Now: \(text)."), true) }
    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .char(let c):
            if text.count < 12 { let ch = ev.shift ? Character(c.uppercased()) : c; text.append(ch); app.say(String(ch), true) }
        case .space: if text.count < 12 && !text.isEmpty { text.append(" "); app.say("space", true) }
        case .backspace: if let l = text.last { text.removeLast(); app.say("\(l) deleted", true) }
        case .enter: app.popQuiet(); done(text)
        case .escape: app.popQuiet(); done(nil)
        case .speakCurrent: app.say(text.isEmpty ? "Empty. \(prompt)" : text, true)
        default: break
        }
    }
}

// MARK: - the app

public final class GameApp {
    public weak var host: GameHost?
    public let store: SaveStore
    public var stack: [Screen] = []
    public private(set) var caption = APP_TITLE
    public private(set) var history: [String] = []
    let pad = PadMapper()
    public var now = 0.0
    /// 1.3.0: quieter repeats of footsteps in echoey rooms (time, sound, volume).
    var echoes: [(Double, String, Double)] = []
    public var rng: RNG
    var currentMusic: String?
    var currentAmb: String?
    /// For tests: when set, battles and other timed narration move on instantly.
    public var instant = false
    var lastBumpText = ""
    var lastBumpTime = 0.0
    var pendingFace: P?
    /// Native text/number alerts do not push a Screen, so count them as
    /// pause-like interaction too. Nested prompts must all finish before
    /// navigation audio can resume.
    var hostPromptDepth = 0
    /// Explicit Settings/Learn sonar previews may sound while paused;
    /// when the last preview ends the gate silences sonar again.
    var navigationAudioPreviewDepth = 0
    /// Set when a quiet pop lands back on exploration. Resuming on the
    /// next update tick avoids a blip if the callback immediately opens
    /// another dialogue or menu in the same call stack.
    var navigationAudioResumePending = false
    var lastTriggerProfile: String?
    var lastStreet: String?
    var lastStreetName: String?
    var lastTile: Character = "."

    public init(store: SaveStore, host: GameHost?) {
        self.store = store
        self.host = host
        rng = RNG(seed: host?.randomSeed() ?? 12345)
    }

    public var d: SaveData {
        get { store.d }
        set { store.d = newValue }
    }
    public var set: Settings {
        get { store.d.settings }
        set { store.d.settings = newValue }
    }

    public func launch() {
        ensureOptislimStarterStock()
        host?.applySettings(set)
        push(titleMenu())
    }

    // MARK: basics

    public func say(_ text: String, _ interrupt: Bool = true) {
        guard !text.isEmpty else { return }
        caption = text
        history.append(text)
        if history.count > 120 { history.removeFirst(history.count - 120) }
        host?.speak(text, interrupt: interrupt)
    }

    /// Dialogue speech routed to the speaker's cast voice group.
    public func sayAs(_ text: String, speaker: String?, _ interrupt: Bool = true) {
        sayDialogue(caption: text, spoken: text, speaker: speaker, interrupt)
    }
    /// Caption keeps "Name: line" for the screen/history, while a character
    /// voice speaks only its own line. Narration (speaker nil) stays narrator.
    public func sayDialogue(caption captionText: String, spoken: String, speaker: String?, _ interrupt: Bool = true) {
        guard !spoken.isEmpty else { return }
        caption = captionText
        history.append(captionText)
        if history.count > 120 { history.removeFirst(history.count - 120) }
        host?.speakAs(spoken, interrupt: interrupt, group: VoiceGroups.group(forSpeaker: speaker, playerName: d.name))
    }

    public func sfx(_ key: String, pan: Double = 0, vol: Double = 1) {
        host?.play(key, pan: pan, vol: vol)
    }

    public func haptic(_ name: String?) {
        guard let n = name, set.haptics || set.device_haptics else { return }
        let s = HapticPatterns.strengths[set.haptic_strength] ?? 1.25
        let steps = HapticPatterns.named(n).map { HStep(t: $0.t, d: $0.d, lo: min(1, $0.lo * s), hi: min(1, $0.hi * s), sharp: $0.sharp) }
        if !steps.isEmpty { host?.haptic(n, steps) }
    }

    public func hapticSteps(_ name: String, _ steps: [HStep]) {
        guard set.haptics || set.device_haptics else { return }
        let s = HapticPatterns.strengths[set.haptic_strength] ?? 1.25
        host?.haptic(name, steps.map { HStep(t: $0.t, d: $0.d, lo: min(1, $0.lo * s), hi: min(1, $0.hi * s), sharp: $0.sharp) })
    }

    /// Settings preview: handle thumps left then right, then each adaptive-trigger feel in turn,
    /// with spoken cues to squeeze L2 and R2 slowly. Restores the exploring profile at the end.
    public func dualSensePreview() {
        say("DualSense PS5 advanced haptics test. \(host?.hapticsStateText() ?? "") First the handles: left, then right, then both.", true)
        haptic("shake_left")
        after(0.7) { [weak self] in self?.haptic("shake_right") }
        after(1.4) { [weak self] in self?.say("Advanced haptics: rain sweeping from your left hand to your right.", true); self?.haptic("advanced_rain") }
        after(2.6) { [weak self] in self?.say("A wave rolling through both handles.", true); self?.haptic("advanced_wave") }
        after(3.9) { [weak self] in self?.say("A deep heartbeat in the handles.", true); self?.haptic("advanced_heart") }
        let stages: [(Double, String, String)] = [
            (5.6, "pod", "Now squeeze R2 slowly: a hard wall part-way down, like throwing a pod. L2 has steady resistance."),
            (9.0, "battle", "Battle: squeeze both triggers slowly. Resistance rises the further you pull."),
            (12.4, "struggle", "Struggle: keep holding both triggers. They buzz hard."),
            (15.4, "gravel", "Gravel: a finer, faster buzz under both triggers."),
            (18.4, "mud", "Mud: heavy steady resistance on both triggers."),
        ]
        for (delay, kind, text) in stages {
            after(delay) { [weak self] in
                guard let self else { return }
                self.host?.triggerProfile(kind)
                self.say(text, true)
                self.haptic("bump")
            }
        }
        after(21.6) { [weak self] in
            guard let self else { return }
            self.lastTriggerProfile = nil
            self.host?.triggerProfile(nil)
            self.say("Test finished. Triggers are back to gentle exploring resistance. If you felt no wall or buzz, check Settings: DualSense adaptive triggers on, controller haptics on, and that this controller is the one connected.", true)
        }
    }

    /// DualSense service haptics: building/stage pattern scaled by the
    /// Settings intensity, plus the matching adaptive-trigger feel.
    public func serviceHaptic(kind: BuildingKind, stage: Int, done: Bool = false, repeatPulse: Bool = false) {
        guard set.service_haptic_intensity > 0 else { return }
        let intensity = set.service_haptic_intensity * (repeatPulse ? 0.55 : 1.0)
        let steps = done ? ServiceHaptics.donePattern(kind: kind, intensity: intensity)
                         : ServiceHaptics.pattern(kind: kind, stage: stage, intensity: intensity)
        hapticSteps("service_\(kind.rawValue)_\(done ? "done" : "stage\(stage)")", steps)
        if set.haptic_triggers { host?.triggerProfile(ServiceHaptics.triggerKind(kind)) }
    }

    public func music(_ key: String?) {
        if key == currentMusic { return }
        currentMusic = key
        host?.music(key)
    }
    public func ambience(_ key: String?) {
        if key == currentAmb { return }
        currentAmb = key
        host?.ambience(key)
    }

    /// Pause-like state (1.4.12): navigation audio — cardinal wall,
    /// land/water sonar and every looped beacon/world loop — plays only
    /// while the explore screen itself is on top. Dialogue, menus,
    /// shops, services, phone/Windows, keypads, battles and staged
    /// scenes are all non-explore screens, so this one gate covers them
    /// and nested screens cannot resume early. Music, ambience, voices,
    /// earcons and explicit previews are deliberately not gated.
    public var navigationAudioActive: Bool {
        hostPromptDepth == 0 && stack.last is ExploreScreen
    }

    public func push(_ s: Screen) {
        if !(s is ExploreScreen) {
            // No stale held direction, auto-walk path or footstep echo
            // may carry on behind dialogue or a menu.
            explore?.releaseHeld()
            echoes = []
        }
        stack.append(s)
        if navigationAudioActive {
            navigationAudioResumePending = false
        } else {
            navigationAudioResumePending = false
            silenceNavigationAudio()
        }
        s.onShow()
    }
    public func pop() {
        if !stack.isEmpty { stack.removeLast() }
        if let top = stack.last {
            if navigationAudioActive {
                navigationAudioResumePending = false
            } else {
                navigationAudioResumePending = false
                silenceNavigationAudio()
            }
            top.onShow()
        } else { push(titleMenu()) }
    }
    /// Remove the top screen without re-announcing the one below (used when a callback takes over).
    public func popQuiet() {
        if !stack.isEmpty { stack.removeLast() }
        if navigationAudioActive {
            // Defer to the next update tick: callbacks often pop one
            // screen only to push dialogue/a menu immediately, and that
            // must not produce even a blip of sonar/beacons.
            navigationAudioResumePending = true
        } else {
            navigationAudioResumePending = false
            silenceNavigationAudio()
        }
    }
    public func replaceTop(_ s: Screen) {
        popQuiet()
        push(s)
    }
    public func resumeTop() {
        if navigationAudioActive {
            navigationAudioResumePending = false
        } else {
            navigationAudioResumePending = false
            silenceNavigationAudio()
        }
        stack.last?.onShow()
    }

    public var topTitle: String { stack.last?.title() ?? APP_TITLE }
    public var explore: ExploreScreen? { stack.first { $0 is ExploreScreen } as? ExploreScreen }

    /// Occurrence counts for Extreme cutscene layers, so a line heard
    /// again in a later scene is never worded identically.
    var extremeCutsceneCounts: [String: Int] = [:]

    /// Every cutscene goes through dialog(): story scripts, trainer
    /// intros, new game, credits, clinic/travel/custom scenes and
    /// phone scenes. In Extreme each line gains its own concrete
    /// layer chosen by speaker and content, occurrence-counted.
    public func dialog(_ lines: [(String?, String)], then: @escaping () -> Void = {}) {
        if lines.isEmpty { then(); return }
        var shown = lines
        if set.description_intensity == "extreme" {
            shown = lines.enumerated().map { i, line in
                let key = (line.0 ?? "") + "|" + line.1
                let occ = extremeCutsceneCounts[key, default: 0]
                extremeCutsceneCounts[key] = occ + 1
                let layer = ExtremeNarration.cutsceneDetail(speaker: line.0, text: line.1,
                                                            index: i, total: lines.count,
                                                            occurrence: occ)
                return (line.0, line.1 + " " + layer)
            }
        }
        push(DialogScreen(self, shown, done: then))
    }

    /// Extreme layer for spoken script beats outside dialog()
    /// (rewards, badges, unlocks, stamps, service outcomes).
    public func extremeBeat(_ text: String, speaker: String? = nil) -> String {
        guard set.description_intensity == "extreme" else { return text }
        let key = "beat|" + (speaker ?? "") + "|" + text
        let occ = extremeCutsceneCounts[key, default: 0]
        extremeCutsceneCounts[key] = occ + 1
        return text + " " + ExtremeNarration.cutsceneDetail(speaker: speaker, text: text,
                                                            occurrence: occ)
    }

    public func menu(_ title: String, _ items: [MenuItem], intro: String = "", ctx: InputContext = .menu, canGoBack: Bool = true, onBack: (() -> Void)? = nil) -> MenuScreen {
        let m = MenuScreen(self, title, items, intro: intro)
        m.ctx = ctx
        m.canGoBack = canGoBack
        m.onBack = onBack
        return m
    }

    /// Yes or no question.
    public func ask(_ q: String, yes: String = "Yes", no: String = "No", ctx: InputContext = .menu, _ answer: @escaping (Bool) -> Void) {
        let m = MenuScreen(self, q, [], intro: "")
        m.ctx = ctx
        m.items = [MenuItem(yes, { [unowned self] in self.popQuiet(); answer(true) }), MenuItem(no, { [unowned self] in self.popQuiet(); answer(false) })]
        m.onBack = { [unowned self] in self.popQuiet(); answer(false) }
        push(m)
    }

    /// Typed text through the host's accessible text field, or the built-in fallback.
    public func requestText(title: String, message: String, initial: String, _ done: @escaping (String?) -> Void) {
        sfx("text_prompt")
        hostPromptDepth += 1
        silenceNavigationAudio()
        if let h = host, h.requestText(title: title, message: message, initial: initial, done: { [weak self] t in
            guard let self else { done(t); return }
            self.hostPromptDepth = max(0, self.hostPromptDepth - 1)
            done(t)
            if self.navigationAudioActive {
                self.navigationAudioResumePending = true
            } else {
                self.navigationAudioResumePending = false
                self.silenceNavigationAudio()
            }
        }) {
            say("\(title). \(message)", true)
            return
        }
        hostPromptDepth = max(0, hostPromptDepth - 1)
        push(TextEntryScreen(self, prompt: "\(title). \(message)", initial: initial, done: done))
    }

    /// A spoken number-entry dialog: the host's accessible number pad where it has one, otherwise the
    /// built-in text entry. Empty, non-numeric or out-of-range answers are explained and asked again;
    /// cancelling calls back with nil. Commas and spaces in the number are fine ("1,000").
    public func requestNumber(title: String, message: String, initial: Int = 1, range: ClosedRange<Int>, _ done: @escaping (Int?) -> Void) {
        sfx("text_prompt")
        let answer: (String?) -> Void = { [weak self] t in
            guard let self else { return }
            guard let t else { done(nil); return }
            let trimmed = t.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleaned = trimmed.filter { $0.isNumber }
            let onlyNumberChars = trimmed.allSatisfy { $0.isNumber || $0 == "," || $0 == " " }
            if onlyNumberChars, let n = Int(cleaned), range.contains(n) {
                done(n)
            } else {
                self.sfx("menu_edge")
                self.say("Please enter a whole number from \(range.lowerBound) to \(range.upperBound).", true)
                self.after(1.2) { [weak self] in
                    self?.requestNumber(title: title, message: message, initial: initial, range: range, done)
                }
            }
        }
        hostPromptDepth += 1
        silenceNavigationAudio()
        if let h = host, h.requestNumber(title: title, message: message, initial: "\(initial)", done: { [weak self] t in
            guard let self else { answer(t); return }
            self.hostPromptDepth = max(0, self.hostPromptDepth - 1)
            answer(t)
            if self.navigationAudioActive {
                self.navigationAudioResumePending = true
            } else {
                self.navigationAudioResumePending = false
                self.silenceNavigationAudio()
            }
        }) {
            say("\(title). \(message)", true)
            return
        }
        hostPromptDepth = max(0, hostPromptDepth - 1)
        push(TextEntryScreen(self, prompt: "\(title). \(message)", initial: "\(initial)", done: answer))
    }

    public func showHelp() { push(Reader(self, "Controls and help", HELP_LINES)) }

    public func fill(_ text: String) -> String {
        let g = d.gender
        var s = text.replacingOccurrences(of: "{p}", with: d.name)
        s = s.replacingOccurrences(of: "{they}", with: g == "boy" ? "he" : g == "girl" ? "she" : "they")
        s = s.replacingOccurrences(of: "{them}", with: g == "boy" ? "him" : g == "girl" ? "her" : "them")
        s = s.replacingOccurrences(of: "{their}", with: g == "boy" ? "his" : g == "girl" ? "her" : "their")
        s = s.replacingOccurrences(of: "{kid}", with: g == "boy" ? "boy" : g == "girl" ? "girl" : "darling")
        s = s.replacingOccurrences(of: "{sib}", with: g == "boy" ? "brother" : g == "girl" ? "sister" : "sibling")
        s = s.replacingOccurrences(of: "{rival}", with: "Tama")
        return s
    }

    public func save() {
        d.started = true
        store.save()
    }

    // MARK: input

    public var context: InputContext { stack.last?.context ?? .menu }

    public func keyDown(_ ev: KeyEvent) { stack.last?.key(ev) }
    public func keyUp(_ ev: KeyEvent) { stack.last?.keyUp(ev) }

    public func gesture(_ g: Gesture) {
        for (down, k) in GestureMapper.keys(for: g, ctx: context) {
            if down { keyDown(k) } else { keyUp(k) }
        }
    }

    public func padState(buttons: Set<String>, axes: [String: Double]) {
        for (down, k) in pad.update(now: now, ctx: context, buttons: buttons, axes: axes) {
            if down { keyDown(k) } else { keyUp(k) }
        }
    }

    public func padDisconnected() {
        for (_, k) in pad.releaseAll() { keyUp(k) }
    }

    public func update(dt: Double, now: Double) {
        self.now = now
        if !echoes.isEmpty {
            let due = echoes.filter { $0.0 <= now }
            echoes.removeAll { $0.0 <= now }
            for e in due { sfx(e.1, vol: e.2) }
        }
        if d.started && explore != nil { d.playSeconds += dt }
        if navigationAudioActive && navigationAudioResumePending {
            navigationAudioResumePending = false
            updateLoops()
        }
        stack.last?.update(dt)
    }

    public func interrupted() {
        for (_, k) in pad.releaseAll() { keyUp(k) }
        explore?.releaseHeld()
        if d.started { store.save() }
    }

    func changeVolume(_ which: String, _ delta: Double) {
        var v = set.volumes
        func clamp(_ x: Double) -> Double { ((max(0.0, min(1.0, x))) * 100).rounded() / 100 }
        switch which {
        case "master": v.master = clamp(v.master + delta)
        case "music": v.music = clamp(v.music + delta)
        case "sfx": v.sfx = clamp(v.sfx + delta)
        case "ambience": v.ambience = clamp(v.ambience + delta)
        default: v.voices = clamp(v.voices + delta)
        }
        set.volumes = v
        host?.applySettings(set)
        store.save()
    }
}
