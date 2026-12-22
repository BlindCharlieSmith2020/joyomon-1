// SPDX-License-Identifier: GPL-2.0-or-later
// The one screen: a top bar of buttons (Menu, Help, Repeat), the last message, and the game area.
// It owns the game, runs the frame loop, reads the keyboard and controller, and is the game's host.
import UIKit
import GameController
import AVFoundation
import Speech
import ManaCore

final class GameViewController: UIViewController, GameHost, UITextFieldDelegate {
    private var app: GameApp!
    private let speaker = Speaker()
    private let audio = AudioEngine()
    private lazy var sounds = SoundManager(audio: audio)
    private let haptics = Haptics()
    private let surface = GameSurfaceView()
    private let caption = UILabel()
    private let titleLabel = UILabel()
    private var link: CADisplayLink?
    private var lastFrame: CFTimeInterval = 0
    private var pad: GCController?
    private var heldKeys: [UIKeyboardHIDUsage: KeyEvent] = [:]
    private var lastCaption = ""
    private var textOpen = false
    private var voiceEngine: AVAudioEngine?
    private var voiceRequest: SFSpeechAudioBufferRecognitionRequest?
    private var voiceTask: SFSpeechRecognitionTask?
    private var voiceDone: ((String?) -> Void)?

    // MARK: setup

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let back = button("Menu", hint: "Same as Escape: opens the game menu, or goes back.") { [weak self] in self?.tapKey(KeyEvent(.escape)) }
        let help = button("Help", hint: "Same as F1: controls and help.") { [weak self] in self?.tapKey(KeyEvent(.f1)) }
        let repeatB = button("Repeat", hint: "Says the current item or message again.") { [weak self] in self?.tapKey(KeyEvent(.speakCurrent)) }
        let bar = UIStackView(arrangedSubviews: [back, help, repeatB])
        bar.axis = .horizontal
        bar.distribution = .fillEqually
        bar.spacing = 8

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.textColor = .white
        titleLabel.accessibilityTraits = .header
        titleLabel.adjustsFontForContentSizeCategory = true
        caption.font = .preferredFont(forTextStyle: .body)
        caption.textColor = UIColor(white: 0.9, alpha: 1)
        caption.numberOfLines = 4
        caption.adjustsFontForContentSizeCategory = true
        caption.accessibilityLabel = "Last message"
        caption.accessibilityTraits = .updatesFrequently

        let top = UIStackView(arrangedSubviews: [bar, titleLabel, caption])
        top.axis = .vertical
        top.spacing = 6
        top.translatesAutoresizingMaskIntoConstraints = false
        surface.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(top)
        view.addSubview(surface)
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            top.topAnchor.constraint(equalTo: g.topAnchor, constant: 8),
            top.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 12),
            top.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -12),
            bar.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            surface.topAnchor.constraint(equalTo: top.bottomAnchor, constant: 8),
            surface.leadingAnchor.constraint(equalTo: g.leadingAnchor),
            surface.trailingAnchor.constraint(equalTo: g.trailingAnchor),
            surface.bottomAnchor.constraint(equalTo: g.bottomAnchor),
        ])
        surface.onGesture = { [weak self] gst in self?.app.gesture(gst); self?.refreshUI() }

        audio.start()
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let store = SaveStore(url: support.appendingPathComponent("manamon3-save.json"))
        sounds.pack = store.d.settings.sound_pack
        let problem = sounds.load()
        app = GameApp(store: store, host: self)
        app.launch()
        if let p = problem { app.say(p, false) }
        if let r = sounds.previousSessionReport { app.say(r, false) }
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.sounds.heartbeat() }
        if sounds.movedOldCopies > 0 {
            app.say("The built-in sounds have been updated. \(sounds.movedOldCopies) old cop\(sounds.movedOldCopies == 1 ? "y" : "ies") of the earlier built-in sounds in your Sounds folder would have hidden them, so they were moved to the folder \(SoundMigration.backupFolderName).", false)
        }

        NotificationCenter.default.addObserver(self, selector: #selector(padConnected), name: .GCControllerDidConnect, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(padGone), name: .GCControllerDidDisconnect, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(audioInterrupted(_:)), name: AVAudioSession.interruptionNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(resignActive), name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(becameActive), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(voiceOverChanged), name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
        GCController.startWirelessControllerDiscovery(completionHandler: nil)
        padConnected()

        link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link?.add(to: .main, forMode: .common)
        refreshUI()
    }

    private func button(_ title: String, hint: String, _ action: @escaping () -> Void) -> UIButton {
        var cfg = UIButton.Configuration.filled()
        cfg.title = title
        let b = UIButton(configuration: cfg, primaryAction: UIAction { _ in action() })
        b.accessibilityHint = hint
        return b
    }

    private func tapKey(_ k: KeyEvent) {
        app.keyDown(k); app.keyUp(k)
        refreshUI()
    }

    override var canBecomeFirstResponder: Bool { true }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
    }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }

    // MARK: frame loop

    @objc private func frame(_ l: CADisplayLink) {
        let now = l.timestamp
        let dt = lastFrame == 0 ? 0 : min(0.1, now - lastFrame)
        lastFrame = now
        if textOpen { return }
        pollPad()
        app.update(dt: dt, now: now)
        refreshUI()
    }

    private func refreshUI() {
        guard let app = app else { return }
        if app.caption != lastCaption {
            lastCaption = app.caption
            caption.text = app.caption
        }
        let t = app.topTitle
        if titleLabel.text != t { titleLabel.text = t }
        let onMap = app.stack.last is ExploreScreen
        let grid = onMap ? app.currentMap.rows : nil
        let pos = onMap ? app.pos : nil
        if surface.player != pos || (surface.grid == nil) != (grid == nil) || (grid != nil && surface.grid?.count != grid?.count) {
            surface.grid = grid
            surface.player = pos
            surface.setNeedsDisplay()
        }
    }

    // MARK: keyboard

    private func keyEvent(_ key: UIKey) -> KeyEvent? {
        let shift = key.modifierFlags.contains(.shift)
        switch key.keyCode {
        case .keyboardUpArrow: return KeyEvent(.up, shift: shift)
        case .keyboardDownArrow: return KeyEvent(.down, shift: shift)
        case .keyboardLeftArrow: return KeyEvent(.left, shift: shift)
        case .keyboardRightArrow: return KeyEvent(.right, shift: shift)
        case .keyboardReturnOrEnter, .keypadEnter: return KeyEvent(.enter, shift: shift)
        case .keyboardSpacebar: return KeyEvent(.space, shift: shift)
        case .keyboardEscape: return KeyEvent(.escape, shift: shift)
        case .keyboardDeleteOrBackspace: return KeyEvent(.backspace, shift: shift)
        case .keyboardHome: return KeyEvent(.home, shift: shift)
        case .keyboardEnd: return KeyEvent(.end, shift: shift)
        case .keyboardF1, .keyboardTab: return KeyEvent(.f1, shift: shift)
        case .keyboardPageUp: return KeyEvent(.pageUp, shift: shift)
        case .keyboardPageDown: return KeyEvent(.pageDown, shift: shift)
        case .keyboardLeftControl, .keyboardRightControl: return KeyEvent(.ctrl, shift: shift)
        case .keyboardOpenBracket: return KeyEvent.ch("[", shift: shift)
        case .keyboardCloseBracket: return KeyEvent.ch("]", shift: shift)
        default:
            if key.modifierFlags.contains(.command) { return nil }
            guard let c = key.charactersIgnoringModifiers.lowercased().first, c.isLetter || c.isNumber || "/?,.-=[]".contains(c) else { return nil }
            return KeyEvent.ch(c, shift: shift)
        }
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var handled = false
        for p in presses {
            guard !textOpen, let k = p.key, let ev = keyEvent(k) else { continue }
            if heldKeys[k.keyCode] != nil { continue }
            heldKeys[k.keyCode] = ev
            app.keyDown(ev)
            handled = true
        }
        if handled { refreshUI() } else { super.pressesBegan(presses, with: event) }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var handled = false
        for p in presses {
            guard let k = p.key, let ev = heldKeys.removeValue(forKey: k.keyCode) else { continue }
            app.keyUp(ev)
            handled = true
        }
        if !handled { super.pressesEnded(presses, with: event) }
    }

    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        pressesEnded(presses, with: event)
    }

    private func releaseAllKeys() {
        for (_, ev) in heldKeys { app.keyUp(ev) }
        heldKeys = [:]
    }

    // MARK: controller

    @objc private func padConnected() {
        let c = GCController.controllers().first { $0.extendedGamepad is GCDualSenseGamepad } ?? GCController.controllers().first { $0.extendedGamepad != nil }
        guard c !== pad else { return }
        pad = c
        haptics.attach(c)
        if let g = c?.extendedGamepad {
            for b in [g.buttonMenu, g.buttonOptions, g.buttonHome].compactMap({ $0 }) { b.preferredSystemGestureState = .disabled }
            if let ds = g as? GCDualSenseGamepad { ds.touchpadButton.preferredSystemGestureState = .disabled }
            app?.say("\(c?.vendorName ?? "Controller") connected. \(haptics.stateText())", false)
        }
    }

    @objc private func padGone() {
        if let p = pad, !GCController.controllers().contains(where: { $0 === p }) {
            pad = nil
            haptics.attach(nil)
            app.padDisconnected()
            app.say("Controller disconnected.", false)
            padConnected()
        }
    }

    private func pollPad() {
        guard let g = pad?.extendedGamepad else { return }
        var b = Set<String>()
        func add(_ name: String, _ btn: GCControllerButtonInput?) { if btn?.isPressed == true { b.insert(name) } }
        add("a", g.buttonA); add("b", g.buttonB); add("x", g.buttonX); add("y", g.buttonY)
        add("l1", g.leftShoulder); add("r1", g.rightShoulder)
        add("l3", g.leftThumbstickButton); add("r3", g.rightThumbstickButton)
        add("start", g.buttonMenu); add("back", g.buttonOptions)
        add("up", g.dpad.up); add("down", g.dpad.down); add("left", g.dpad.left); add("right", g.dpad.right)
        if let ds = g as? GCDualSenseGamepad { add("touchpad", ds.touchpadButton) }
        let axes: [String: Double] = [
            "lx": Double(g.leftThumbstick.xAxis.value), "ly": -Double(g.leftThumbstick.yAxis.value),
            "rx": Double(g.rightThumbstick.xAxis.value), "ry": -Double(g.rightThumbstick.yAxis.value),
            "l2": Double(g.leftTrigger.value), "r2": Double(g.rightTrigger.value),
        ]
        app.padState(buttons: b, axes: axes)
    }

    // MARK: app life

    @objc private func resignActive() {
        releaseAllKeys()
        surface.reset()
        app.interrupted()
        haptics.stopAll()
    }

    @objc private func becameActive() {
        audio.start()
        becomeFirstResponder()
    }

    @objc private func audioInterrupted(_ n: Notification) {
        guard let raw = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt, let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        if type == .began { app.interrupted() } else { audio.restart() }
    }

    @objc private func voiceOverChanged() {
        app.say("Speech now uses \(speaker.backendName).", true)
    }

    // MARK: GameHost

    private var duckGeneration = 0
    private var duckSpeechEnabled = false
    func speak(_ text: String, interrupt: Bool) { speakAs(text, interrupt: interrupt, group: "narrator") }
    func speakAs(_ text: String, interrupt: Bool, group: String) {
        speaker.speakAs(text, interrupt: interrupt, group: group)
        guard duckSpeechEnabled else { return }
        audio.duckMusic(true)
        duckGeneration += 1
        let gen = duckGeneration
        // VoiceOver speech cannot be observed, so unduck after an estimated speaking time.
        let seconds = max(1.0, Double(text.count) / 15.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            if self?.duckGeneration == gen { self?.audio.duckMusic(false) }
        }
    }
    func stopSpeech() { speaker.stop(); duckGeneration += 1; audio.duckMusic(false) }
    func play(_ key: String, pan: Double, vol: Double) { audio.play(key, pan: pan, vol: vol) }
    func music(_ key: String?) { audio.music(key) }
    func ambience(_ key: String?) { audio.ambience(key) }
    func loops(_ voices: [LoopVoice]) { audio.loops(voices) }
    func wallSonar(_ voices: [WallSonarVoice]) { audio.wallSonar(voices) }
    func haptic(_ name: String, _ steps: [HStep]) { haptics.play(name, steps) }
    func triggerProfile(_ kind: String?) { haptics.trigger(kind) }

    func voiceDescription() -> String { speaker.voiceDescription }
    func installedVoices() -> [InstalledVoice] { speaker.installedVoices() }
    func testCharacterVoice(group: String, sample: String) { speaker.testVoice(group: group, sample: sample) }
    func applySettings(_ s: Settings) {
        audio.volumes = s.volumes
        audio.refreshVolumes()
        speaker.mode = s.speech
        speaker.voiceChoice = s.voice
        speaker.rate = s.speech_rate
        speaker.characterVoices = s.character_voices
        duckSpeechEnabled = s.duck_speech
        if !s.duck_speech { duckGeneration += 1; audio.duckMusic(false) }
        haptics.enabled = s.haptics
        haptics.deviceEnabled = s.device_haptics
        haptics.triggersEnabled = s.haptic_triggers
        haptics.triggerStrength = min(1, HapticPatterns.strengths[s.haptic_strength] ?? 1)
        haptics.reapplyTrigger()
        if !s.haptics && !s.device_haptics { haptics.stopAll() }
        if s.sound_pack.lowercased() != sounds.pack.lowercased() {
            sounds.pack = s.sound_pack
            if app != nil { _ = sounds.load() }
        }
    }

    /// An accessible text field in an alert: works with VoiceOver, the on-screen keyboard (hold a vowel for its
    /// macron, or use the Māori keyboard) and a Bluetooth keyboard.
    func requestText(title: String, message: String, initial: String, done: @escaping (String?) -> Void) -> Bool {
        presentEntry(title: title, message: message, initial: initial, numeric: false, done: done)
    }

    /// The same accessible alert with a number pad, for entering how many of something.
    func requestNumber(title: String, message: String, initial: String, done: @escaping (String?) -> Void) -> Bool {
        presentEntry(title: title, message: message, initial: initial, numeric: true, done: done)
    }

    private func presentEntry(title: String, message: String, initial: String, numeric: Bool, done: @escaping (String?) -> Void) -> Bool {
        releaseAllKeys()
        textOpen = true
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addTextField { tf in
            tf.text = initial
            tf.placeholder = numeric ? "Number" : "Type here"
            tf.accessibilityLabel = title
            tf.accessibilityHint = numeric ? "Enter a whole number, then choose Done. Cancel goes back." : nil
            tf.keyboardType = numeric ? .numberPad : .default
            tf.autocapitalizationType = numeric ? .none : .words
            tf.autocorrectionType = .no
            tf.spellCheckingType = .no
            tf.returnKeyType = .done
            tf.clearButtonMode = .whileEditing
            if numeric { tf.selectAll(nil) }
        }
        let finish: (String?) -> Void = { [weak self] t in
            self?.textOpen = false
            self?.becomeFirstResponder()
            done(t)
            self?.refreshUI()
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in finish(nil) })
        let ok = UIAlertAction(title: "Done", style: .default) { [weak alert] _ in finish(alert?.textFields?.first?.text ?? "") }
        alert.addAction(ok)
        alert.preferredAction = ok
        present(alert, animated: true) {
            // Select the starting value so typing a number replaces it instead of appending to it.
            if numeric { alert.textFields?.first?.selectAll(nil) }
        }
        return true
    }


    /// Push-to-talk voice chat (1.4.16): one spoken line, recognised
    /// on-device where the recogniser supports it. Permissions and
    /// failures are loud; typed chat always remains available.
    func requestVoiceChat(done: @escaping (String?) -> Void) -> Bool {
        releaseAllKeys()
        voiceDone = done
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self else { return }
                guard status == .authorized else {
                    self.app.say(VoiceChat.speechRecognitionDeniedMessage, true)
                    self.finishVoiceChat(nil); return
                }
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        guard granted else {
                            self.app.say(VoiceChat.microphoneDeniedMessage, true)
                            self.finishVoiceChat(nil); return
                        }
                        self.beginVoiceRecognition()
                    }
                }
            }
        }
        return true
    }

    private func finishVoiceChat(_ text: String?) {
        voiceTask?.cancel(); voiceTask = nil
        voiceRequest?.endAudio(); voiceRequest = nil
        voiceEngine?.inputNode.removeTap(onBus: 0)
        voiceEngine?.stop(); voiceEngine = nil
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        audio.start()
        let done = voiceDone; voiceDone = nil
        becomeFirstResponder()
        done?(text)
        refreshUI()
    }

    private func beginVoiceRecognition() {
        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-NZ"))
            ?? SFSpeechRecognizer(locale: Locale(identifier: "en-AU"))
            ?? SFSpeechRecognizer()
        guard let recognizer, recognizer.isAvailable else {
            app.say(VoiceChat.speechRecognitionUnavailableMessage, true)
            finishVoiceChat(nil); return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let engine = AVAudioEngine()
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            if recognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = true
            }
            voiceEngine = engine; voiceRequest = request
            let input = engine.inputNode
            input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { [weak self] buffer, _ in
                self?.voiceRequest?.append(buffer)
            }
            engine.prepare()
            try engine.start()
            app.say(recognizer.supportsOnDeviceRecognition
                    ? "Listening on this device. Speak now."
                    : "Listening. Speak now.", true)
            var finished = false
            voiceTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self, !finished else { return }
                if let result, result.isFinal {
                    finished = true
                    self.finishVoiceChat(result.bestTranscription.formattedString)
                } else if error != nil {
                    finished = true
                    self.app.say(VoiceChat.speechRecognitionUnavailableMessage, true)
                    self.finishVoiceChat(nil)
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
                guard let self, !finished, self.voiceDone != nil else { return }
                finished = true
                self.voiceRequest?.endAudio()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                    guard let self, self.voiceDone != nil else { return }
                    self.app.say("I did not catch that. Try push to talk again, or type.", true)
                    self.finishVoiceChat(nil)
                }
            }
        } catch {
            app.say(VoiceChat.microphoneUnavailableMessage + " \(error.localizedDescription)", true)
            finishVoiceChat(nil)
        }
    }

    func speechBackendName() -> String { speaker.backendName }
    func hapticsStateText() -> String { haptics.stateText() }
    func soundPacks() -> [String] { sounds.packs() }
    func exportDefaultSounds() -> String { sounds.exportDefaults() }
    func reloadSounds() -> String { sounds.reload() }
    func soundsFolderText() -> String { sounds.folderText() }

    func previewSound(_ key: String) -> String {
        if key.hasPrefix("mus_") || key.hasPrefix("amb_") {
            let wasM = audio.musicKey, wasA = audio.ambKey
            if key.hasPrefix("mus_") { audio.music(key) } else { audio.ambience(key) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
                guard let self = self else { return }
                if key.hasPrefix("mus_") { if self.audio.musicKey == key { self.audio.music(wasM) } } else if self.audio.ambKey == key { self.audio.ambience(wasA) }
            }
        } else {
            audio.play(key, pan: 0, vol: 1)
        }
        return sounds.describe(key)
    }

    func randomSeed() -> UInt64 { UInt64.random(in: 1...UInt64.max) }
}
