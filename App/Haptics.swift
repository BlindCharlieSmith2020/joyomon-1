// SPDX-License-Identifier: GPL-2.0-or-later
// Haptics: the DualSense handles through GCController haptics (low = left handle, soft and deep; high = right
// handle, sharp), Core Haptics on an iPhone, and the adaptive triggers. Devices without a motor
// (like most iPads) are skipped quietly.
import CoreHaptics
import GameController
import ManaCore

final class Haptics {
    var enabled = true
    var deviceEnabled = true
    var triggersEnabled = true
    var triggerStrength = 1.0
    private var currentTriggerKind: String?

    private var leftEngine: CHHapticEngine?
    private var rightEngine: CHHapticEngine?
    private var bothEngine: CHHapticEngine?
    private weak var controller: GCController?
    private var deviceEngine: CHHapticEngine?
    let deviceSupports = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    init() {
        if deviceSupports {
            deviceEngine = try? CHHapticEngine()
            deviceEngine?.isAutoShutdownEnabled = true
            deviceEngine?.resetHandler = { [weak self] in try? self?.deviceEngine?.start() }
            try? deviceEngine?.start()
        }
    }

    func attach(_ c: GCController?) {
        leftEngine?.stop(); rightEngine?.stop(); bothEngine?.stop()
        leftEngine = nil; rightEngine = nil; bothEngine = nil
        controller = c
        if let c {
            c.playerIndex = .index1
            let col = TriggerProfile.light(nil)
            c.light?.color = GCColor(red: Float(col.red), green: Float(col.green), blue: Float(col.blue))
        }
        guard let h = c?.haptics else { return }
        let locs = h.supportedLocalities
        if locs.contains(.leftHandle) && locs.contains(.rightHandle) {
            leftEngine = h.createEngine(withLocality: .leftHandle)
            rightEngine = h.createEngine(withLocality: .rightHandle)
        } else {
            bothEngine = h.createEngine(withLocality: .default)
        }
        for e in [leftEngine, rightEngine, bothEngine].compactMap({ $0 }) {
            e.isAutoShutdownEnabled = false
            e.resetHandler = { [weak e] in try? e?.start() }
            try? e.start()
        }
        // Apply the current profile to a controller connected mid-game (previously nothing was
        // set until the next surface or battle change, so it felt like plain triggers).
        trigger(currentTriggerKind)
    }

    var isDualSense: Bool { controller?.extendedGamepad is GCDualSenseGamepad }

    var controllerReady: Bool { leftEngine != nil || bothEngine != nil }
    var controllerName: String { controller?.vendorName ?? "controller" }

    func stateText() -> String {
        var parts = [String]()
        if !enabled { parts.append("controller haptics off") }
        else if controllerReady { parts.append("\(controllerName) haptics ready") } else if controller != nil { parts.append("\(controllerName) has no haptics") } else { parts.append("no controller connected") }
        if controller != nil {
            parts.append(isDualSense ? (triggersEnabled ? "DualSense adaptive triggers on: squeeze L2 and R2" : "DualSense adaptive triggers off in Settings")
                                     : "not a DualSense, so no adaptive triggers")
        }
        if deviceSupports { parts.append(deviceEnabled ? "this iPhone vibrates too" : "iPhone vibration off") } else { parts.append("this device has no vibration motor, so only the controller is used") }
        return parts.joined(separator: ", ") + "."
    }

    private func events(_ steps: [HStep], pick: (HStep) -> Double, sharp: Float) -> [CHHapticEvent] {
        steps.compactMap { s in
            let v = pick(s)
            guard v > 0.01 else { return nil }
            return CHHapticEvent(eventType: .hapticContinuous,
                                 parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(min(1, v))),
                                              CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(s.sharp ?? Double(sharp)))],
                                 relativeTime: Double(s.t) / 1000, duration: max(0.01, Double(s.d) / 1000))
        }
    }

    private func mixed(_ steps: [HStep]) -> [CHHapticEvent] {
        steps.compactMap { s in
            let v = max(s.lo, s.hi)
            guard v > 0.01 else { return nil }
            let sh = Float(s.sharp ?? (s.hi / max(0.0001, s.lo + s.hi)))
            return CHHapticEvent(eventType: .hapticContinuous,
                                 parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(min(1, v))),
                                              CHHapticEventParameter(parameterID: .hapticSharpness, value: sh)],
                                 relativeTime: Double(s.t) / 1000, duration: max(0.01, Double(s.d) / 1000))
        }
    }

    private func run(_ engine: CHHapticEngine?, _ evs: [CHHapticEvent]) {
        guard let e = engine, !evs.isEmpty, let p = try? CHHapticPattern(events: evs, parameters: []) else { return }
        do {
            let player = try e.makePlayer(with: p)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            try? e.start()
            if let player = try? e.makePlayer(with: p) { try? player.start(atTime: CHHapticTimeImmediate) }
        }
    }

    /// Steps are already scaled by the strength setting in the game.
    func play(_ name: String, _ steps: [HStep]) {
        if enabled {
            if leftEngine != nil {
                run(leftEngine, events(steps, pick: { $0.lo }, sharp: 0.25))
                run(rightEngine, events(steps, pick: { $0.hi }, sharp: 0.75))
            } else if bothEngine != nil {
                run(bothEngine, mixed(steps))
            }
        }
        // The iPhone's own motor: skip footsteps (too busy in the hand), keep everything else.
        if deviceEnabled && deviceSupports && name != "step" {
            run(deviceEngine, mixed(steps))
        }
    }

    func stopAll() {
        for e in [leftEngine, rightEngine, bothEngine].compactMap({ $0 }) {
            e.stop(completionHandler: nil)
            try? e.start()
        }
        trigger(nil)
    }

    func trigger(_ kind: String?) {
        currentTriggerKind = kind
        if let controller {
            let col = TriggerProfile.light(triggersEnabled ? kind : nil)
            controller.light?.color = GCColor(red: Float(col.red), green: Float(col.green), blue: Float(col.blue))
        }
        guard let ds = controller?.extendedGamepad as? GCDualSenseGamepad else { return }
        let (l, r) = triggersEnabled ? TriggerProfile.profile(kind, strength: triggerStrength) : (.off, .off)
        set(ds.leftTrigger, l)
        set(ds.rightTrigger, r)
    }

    func reapplyTrigger() { trigger(currentTriggerKind) }

    private func set(_ t: GCDualSenseAdaptiveTrigger, _ m: TriggerProfile.Mode) {
        switch m {
        case .off: t.setModeOff()
        case .resistance(let s): t.setModeFeedbackWithStartPosition(0.1, resistiveStrength: Float(min(1, s)))
        case .weapon(let start, let end, let s):
            t.setModeWeaponWithStartPosition(Float(start), endPosition: Float(end), resistiveStrength: Float(min(1, s)))
        case .slope(let start, let end, let from, let to):
            t.setModeSlopeFeedback(startPosition: Float(start), endPosition: Float(end),
                                                    startStrength: Float(min(1, from)), endStrength: Float(min(1, to)))
        case .vibration(let a, let f):
            t.setModeVibrationWithStartPosition(0.1, amplitude: Float(min(1, a)), frequency: Float(min(1, f)))
        }
    }
}
