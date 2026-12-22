// SPDX-License-Identifier: GPL-2.0-or-later
// Maunu Kingdom Hall, 1 Armstrong Avenue: the gate, the hall door and
// the foyer alarm all use Charlie's code, 1998. Entry is a fully spoken
// keypad: choose digits with Up and Down, or type them on a keyboard.
// Every key has its own sound slot and haptic; Charlie's own recordings
// replace the generated fallbacks. Other Kingdom Halls are untouched.
import Foundation

public enum MaunuGate {
    public static let code = "1998"
    public static let placeName = "Kingdom Hall, 1 Armstrong Avenue"

    /// Only the Armstrong Avenue hall (Maunu and Onerahi congregations)
    /// has this gate. Matching the street address keeps every other
    /// Kingdom Hall in the game open as before.
    public static func isArmstrongAvenue(name: String, what: String = "") -> Bool {
        let t = (name + " " + what).lowercased()
        return t.contains("kingdom hall") && t.contains("1 armstrong avenue")
    }

    public enum Stage: CaseIterable {
        case gate, door, foyerAlarm

        public var title: String {
            switch self {
            case .gate: return "Maunu Kingdom Hall gate keypad"
            case .door: return "Maunu Kingdom Hall door keypad"
            case .foyerAlarm: return "Maunu Kingdom Hall foyer alarm keypad"
            }
        }
        public var prompt: String {
            switch self {
            case .gate:
                return "You are at the locked gate of the Kingdom Hall at 1 Armstrong Avenue, shared by the Maunu and Onerahi congregations. Enter the four-digit gate code. Choose digits with Up and Down and press Enter, or type the digits. Backspace deletes, Escape steps back."
            case .door:
                return "The gate swings open and you walk through to the hall door. Its keypad wants the same four-digit code."
            case .foyerAlarm:
                return "The door unlocks. Just inside the foyer, the alarm panel is beeping gently. Enter the same four-digit code to disarm it."
            }
        }
        public var successText: String {
            switch self {
            case .gate: return "Gate unlocked."
            case .door: return "Door unlocked."
            case .foyerAlarm: return "Foyer alarm disarmed. Welcome in."
            }
        }
        public var successSound: String {
            switch self {
            case .gate: return "svc_maunu_gate_open"
            case .door: return "svc_maunu_door_unlock"
            case .foyerAlarm: return "svc_maunu_alarm_disarm"
            }
        }
        public var successHaptic: String {
            switch self {
            case .gate: return "maunu_gate_open"
            case .door: return "maunu_door_unlock"
            case .foyerAlarm: return "maunu_alarm_disarm"
            }
        }
    }

    public static func digitSound(_ digit: Character) -> String { "svc_keypad_\(digit)" }

    public static var catalogueRows: [SoundRow] {
        var rows = (0...9).map {
            SoundRow(key: "svc_keypad_\($0)",
                     desc: "Maunu Kingdom Hall keypad, digit \($0). Generated unless you supply svc_keypad_\($0).wav",
                     loops: false, ext: "wav")
        }
        rows += [
            SoundRow(key: "svc_keypad_prompt", desc: "Maunu Kingdom Hall keypad asking for the code. Generated unless you supply svc_keypad_prompt.wav", loops: false, ext: "wav"),
            SoundRow(key: "svc_keypad_wrong", desc: "Maunu Kingdom Hall keypad, wrong code. Generated unless you supply svc_keypad_wrong.wav", loops: false, ext: "wav"),
            SoundRow(key: "svc_keypad_clear", desc: "Maunu Kingdom Hall keypad, code cleared. Generated unless you supply svc_keypad_clear.wav", loops: false, ext: "wav"),
            SoundRow(key: "svc_keypad_cancel", desc: "Maunu Kingdom Hall keypad dismissed. Generated unless you supply svc_keypad_cancel.wav", loops: false, ext: "wav"),
            SoundRow(key: "svc_maunu_gate_open", desc: "Maunu Kingdom Hall Armstrong Avenue gate unlocking and swinging open. Generated unless you supply svc_maunu_gate_open.wav", loops: false, ext: "wav"),
            SoundRow(key: "svc_maunu_door_unlock", desc: "Maunu Kingdom Hall door unlocking and opening. Generated unless you supply svc_maunu_door_unlock.wav", loops: false, ext: "wav"),
            SoundRow(key: "svc_maunu_alarm_disarm", desc: "Maunu Kingdom Hall foyer alarm disarming. Generated unless you supply svc_maunu_alarm_disarm.wav", loops: false, ext: "wav"),
        ]
        return rows
    }
}

/// One spoken keypad. Digits are menu items for switch/controller use and
/// direct keyboard keys for typing; progress is spoken after every key.
public final class KeypadScreen: Screen {
    public let stage: MaunuGate.Stage
    public private(set) var entered = ""
    var i = 0
    let done: (Bool) -> Void

    public init(_ app: GameApp, stage: MaunuGate.Stage, done: @escaping (Bool) -> Void) {
        self.stage = stage
        self.done = done
        super.init(app)
    }

    public override func title() -> String { stage.title }

    var labels: [String] {
        (0...9).map { "Digit \($0)" } + ["Backspace, delete last digit", "Clear code", "Cancel and step back"]
    }

    func speakItem(prefix: String = "") {
        app.say("\(prefix)\(labels[i]), \(i + 1) of \(labels.count). \(progressText())", true)
    }
    func progressText() -> String {
        entered.isEmpty ? "No digits entered yet." : "\(entered.count) of 4 digits entered."
    }

    public override func onShow() {
        app.sfx("svc_keypad_prompt")
        app.haptic("keypad_prompt")
        speakItem(prefix: "\(stage.title). \(stage.prompt) ")
    }

    public func pressDigit(_ digit: Character) {
        guard digit.isNumber, entered.count < 4 else { return }
        entered.append(digit)
        app.sfx(MaunuGate.digitSound(digit))
        app.haptic("keypad_key")
        if entered.count < 4 {
            app.say("\(digit) entered. \(progressText())", true)
            return
        }
        if entered == MaunuGate.code {
            app.sfx(stage.successSound)
            app.haptic(stage.successHaptic)
            app.popQuiet()
            done(true)
        } else {
            entered = ""
            app.sfx("svc_keypad_wrong")
            app.haptic("keypad_wrong")
            app.say("That code was not accepted. The keypad clears itself. Try again, or press Escape to step back. \(progressText())", true)
        }
    }

    public func backspace() {
        guard let last = entered.last else {
            app.sfx("menu_edge")
            app.say("Nothing to delete. \(progressText())", true)
            return
        }
        entered.removeLast()
        app.sfx("svc_keypad_clear")
        app.haptic("keypad_clear")
        app.say("\(last) deleted. \(progressText())", true)
    }

    public func clear() {
        entered = ""
        app.sfx("svc_keypad_clear")
        app.haptic("keypad_clear")
        app.say("Code cleared. \(progressText())", true)
    }

    public func cancel() {
        app.sfx("svc_keypad_cancel")
        app.haptic("keypad_cancel")
        app.popQuiet()
        done(false)
    }

    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .up:
            i = i == 0 ? labels.count - 1 : i - 1
            app.sfx("menu_move"); speakItem()
        case .down:
            i = i == labels.count - 1 ? 0 : i + 1
            app.sfx("menu_move"); speakItem()
        case .home:
            i = 0; app.sfx("menu_move"); speakItem()
        case .end:
            i = labels.count - 1; app.sfx("menu_move"); speakItem()
        case .enter, .space:
            if i < 10 { pressDigit(Character(String(i))) }
            else if i == 10 { backspace() }
            else if i == 11 { clear() }
            else { cancel() }
        case .escape:
            cancel()
        case .backspace:
            backspace()
        case .speakCurrent:
            speakItem()
        case .char(let c) where c.isNumber:
            pressDigit(c)
        case .char("c"):
            clear()
        case .f1:
            app.say("\(stage.prompt) \(progressText()) Up and Down choose a digit, Enter presses it. Typing digits works too. Backspace deletes the last digit, C clears the code, Escape cancels and steps back.", true)
        case .ctrl:
            app.host?.stopSpeech()
        default:
            break
        }
    }
}

extension GameApp {
    /// Gate, then door, then foyer alarm — the same code three times.
    /// Cancelling at any stage steps back outside; leaving the hall is
    /// always free, and the gate locks behind you for next time.
    public func openMaunuGate(at p: P, stageIndex: Int = 0) {
        let stages = MaunuGate.Stage.allCases
        guard stageIndex < stages.count else {
            _ = enterBuilding(at: p, maunuUnlocked: true)
            return
        }
        let stage = stages[stageIndex]
        push(KeypadScreen(self, stage: stage) { [weak self] ok in
            guard let self else { return }
            if ok {
                self.say(stage.successText, true)
                self.after(0.9) { [weak self] in
                    self?.openMaunuGate(at: p, stageIndex: stageIndex + 1)
                }
            } else {
                self.say("You step back from the \(stage == .gate ? "gate" : stage == .door ? "door" : "foyer alarm panel"). The Kingdom Hall at 1 Armstrong Avenue stays locked.", true)
                self.resumeQuiet()
            }
        })
    }
}
