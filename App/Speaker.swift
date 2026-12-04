// SPDX-License-Identifier: GPL-2.0-or-later
// Speech: VoiceOver announcements (queued unless interrupting) when VoiceOver is on, otherwise the built-in voice.
import AVFoundation
import UIKit

final class Speaker: NSObject {
    private let synth = AVSpeechSynthesizer()
    var mode = "auto"          // auto, voiceover, voice
    var rate = 0               // -10 ... 10

    override init() {
        super.init()
        synth.usesApplicationAudioSession = true
    }

    var usingVoiceOver: Bool {
        switch mode {
        case "voice": return false
        case "voiceover": return UIAccessibility.isVoiceOverRunning
        default: return UIAccessibility.isVoiceOverRunning
        }
    }

    var backendName: String { usingVoiceOver ? "VoiceOver" : "built-in voice" }

    func speak(_ text: String, interrupt: Bool) {
        guard !text.isEmpty else { return }
        if usingVoiceOver {
            if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
            let s = NSAttributedString(string: text, attributes: [.accessibilitySpeechQueueAnnouncement: NSNumber(value: !interrupt)])
            UIAccessibility.post(notification: .announcement, argument: s)
        } else {
            if interrupt { synth.stopSpeaking(at: .immediate) }
            let u = AVSpeechUtterance(string: text)
            let base = AVSpeechUtteranceDefaultSpeechRate
            let r = base + Float(rate) * 0.04
            u.rate = max(AVSpeechUtteranceMinimumSpeechRate, min(AVSpeechUtteranceMaximumSpeechRate, r))
            if let v = AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode()) { u.voice = v }
            synth.speak(u)
        }
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
    }
}
