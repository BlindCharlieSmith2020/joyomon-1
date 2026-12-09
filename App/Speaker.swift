// SPDX-License-Identifier: GPL-2.0-or-later
// Speech: VoiceOver announcements (queued unless interrupting) when VoiceOver is on, otherwise the built-in voice.
import AVFoundation
import UIKit

final class Speaker: NSObject {
    private let synth = AVSpeechSynthesizer()
    var mode = "auto"          // auto, voiceover, voice
    var rate = 0               // -10 ... 10
    /// auto, nz_female, nz_male, mi_female, mi_male (see Settings.voice)
    var voiceChoice = "auto" { didSet { if voiceChoice != oldValue { chosen = nil; picked = false } } }
    private var chosen: AVSpeechSynthesisVoice?
    private var picked = false

    /// The best installed voice for the choice: te reo Maori (mi) or New Zealand English (en-NZ) first, then the
    /// nearest English accents, preferring premium and enhanced (more human-sounding) voices of the chosen gender.
    /// Apple decides which voices exist; more can be downloaded in Settings, Accessibility, Spoken Content, Voices.
    var voice: AVSpeechSynthesisVoice? {
        if picked { return chosen }
        picked = true
        guard voiceChoice != "auto" else { chosen = AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode()); return chosen }
        let wantMale = voiceChoice.hasSuffix("_male")
        let langs = voiceChoice.hasPrefix("mi") ? ["mi-NZ", "mi", "en-NZ", "en-AU", "en-GB", "en-IE"] : ["en-NZ", "en-AU", "en-GB", "en-IE", "en-ZA"]
        func score(_ v: AVSpeechSynthesisVoice) -> Int? {
            guard let li = langs.firstIndex(where: { v.language == $0 || v.language.hasPrefix($0 + "-") }) else { return nil }
            var s = (langs.count - li) * 100
            switch v.quality { case .premium: s += 30; case .enhanced: s += 20; default: break }
            if v.gender == (wantMale ? .male : .female) { s += 50 } else if v.gender != .unspecified { s -= 50 }
            if v.voiceTraits.contains(.isNoveltyVoice) { s -= 1000 }
            return s
        }
        chosen = AVSpeechSynthesisVoice.speechVoices().compactMap { v in score(v).map { (v, $0) } }.max { $0.1 < $1.1 }?.0
        return chosen
    }

    var voiceDescription: String {
        guard let v = voice else { return "No matching voice is installed, so the system voice is used." }
        let q = v.quality == .premium ? "premium" : v.quality == .enhanced ? "enhanced" : "standard"
        var s = "Using \(v.name), \(v.language), \(q) quality."
        if voiceChoice.hasPrefix("mi") && !v.language.hasPrefix("mi") { s += " No te reo M\u{0101}ori voice is installed on this device, so this is the nearest English voice." }
        else if voiceChoice.hasPrefix("nz") && v.language != "en-NZ" { s += " No New Zealand English voice is installed, so this is the nearest accent." }
        return s
    }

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
            if let v = voice { u.voice = v }
            synth.speak(u)
        }
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
    }
}
