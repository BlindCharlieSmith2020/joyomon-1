// SPDX-License-Identifier: GPL-2.0-or-later
// Speech: VoiceOver announcements (queued unless interrupting) when VoiceOver is on, otherwise the built-in voice.
import AVFoundation
import UIKit
import ManaCore

final class Speaker: NSObject {
    private let synth = AVSpeechSynthesizer()
    var mode = "auto"          // auto, voiceover, voice
    var rate = 0               // -10 ... 10
    /// auto, nz_female, nz_male, mi_female, mi_male (see Settings.voice)
    var voiceChoice = "auto" { didSet { if voiceChoice != oldValue { chosen = nil; picked = false } } }
    private var chosen: AVSpeechSynthesisVoice?
    var characterVoices: [String: VoiceProfile] = [:]
    private var picked = false
    // Installed-voice enumeration is slow with 60+ voices and the picker
    // asks per slot (78 slots), so cache it briefly: long enough for a
    // whole casting session, short enough that voices downloaded in
    // Settings appear without restarting the game.
    private var cachedVoices: [InstalledVoice] = []
    private var cachedVoiceIDs: [String] = []
    private var cachedAt = Date.distantPast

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

    /// Every installed system voice, provider voices included, NZ/AU/GB
    /// English first, then by language and name.
    func installedVoices() -> [InstalledVoice] {
        if !cachedVoices.isEmpty && Date().timeIntervalSince(cachedAt) < 120 { return cachedVoices }
        func rank(_ language: String) -> Int {
            switch language { case "en-NZ": return 0; case "en-AU": return 1; case "en-GB": return 2; case "mi-NZ", "mi": return 3; default: return language.hasPrefix("en") ? 4 : 5 }
        }
        cachedVoices = AVSpeechSynthesisVoice.speechVoices()
            .sorted { a, b in
                let ra = rank(a.language), rb = rank(b.language)
                if ra != rb { return ra < rb }
                if a.language != b.language { return a.language < b.language }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
            .map { v in InstalledVoice(identifier: v.identifier, name: v.name, language: v.language,
                                       quality: v.quality == .premium ? "premium" : v.quality == .enhanced ? "enhanced" : "standard") }
        cachedVoiceIDs = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") || $0.language.hasPrefix("mi") }
            .filter { !$0.voiceTraits.contains(.isNoveltyVoice) }
            .sorted { $0.identifier < $1.identifier }
            .map(\.identifier)
        cachedAt = Date()
        return cachedVoices
    }

    private func profile(for group: String) -> VoiceProfile {
        if let p = characterVoices[group], p.isExplicit { return p }
        if group == "narrator" { return characterVoices[group] ?? VoiceProfile() }
        // Uncast characters get their own automatic installed voice. They
        // never inherit an explicitly cast narrator such as Ivy.
        let narratorID = characterVoices["narrator"]?.identifier ?? ""
        _ = installedVoices()   // fills the cache; dialogue must not re-enumerate per line
        let ids = cachedVoiceIDs
        var automatic = VoiceProfile.automatic(group: group, installedIdentifiers: ids, narratorIdentifier: narratorID)
        if let saved = characterVoices[group] {
            // Pitch 1.0 in an uncast profile means untouched, so a child's
            // young automatic pitch survives speed/volume adjustments.
            if saved.pitch != 1.0 { automatic.pitch = saved.pitch }
            automatic.rateOffset = saved.rateOffset; automatic.volume = saved.volume; automatic.effect = saved.effect; automatic.effectAmount = saved.effectAmount
        }
        return automatic
    }
    private func resolveVoice(_ profile: VoiceProfile) -> AVSpeechSynthesisVoice? {
        if profile.identifier == "system" { return AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode()) }
        if !profile.identifier.isEmpty {
            if let v = AVSpeechSynthesisVoice(identifier: profile.identifier) { return v }
            // Cast voice was removed: fall back to the narrator choice, loudly in Settings.
            return voice
        }
        return voice
    }
    private func speakSynth(_ text: String, interrupt: Bool, profile: VoiceProfile) {
        if interrupt { synth.stopSpeaking(at: .immediate) }
        let u = AVSpeechUtterance(string: text)
        let base = AVSpeechUtteranceDefaultSpeechRate
        let r = base + Float(rate + profile.rateOffset) * 0.04
        u.rate = max(AVSpeechUtteranceMinimumSpeechRate, min(AVSpeechUtteranceMaximumSpeechRate, r))
        u.pitchMultiplier = Float(min(2.0, max(0.5, profile.pitch)))
        u.volume = Float(min(1.0, max(0.0, profile.volume)))
        if let v = resolveVoice(profile) { u.voice = v }
        synth.speak(u)
    }

    func speak(_ text: String, interrupt: Bool) { speakAs(text, interrupt: interrupt, group: "narrator") }

    func speakAs(_ text: String, interrupt: Bool, group: String) {
        guard !text.isEmpty else { return }
        let p = profile(for: group)
        // Cast and automatic character voices always speak through the
        // synthesizer, even while VoiceOver is on. Only narrator/menu speech
        // follows the Speech setting, so VoiceOver cannot suppress dialogue.
        if group != "narrator" || p.isExplicit || !usingVoiceOver {
            speakSynth(text, interrupt: interrupt, profile: p)
        } else {
            if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
            let s = NSAttributedString(string: text, attributes: [.accessibilitySpeechQueueAnnouncement: NSNumber(value: !interrupt)])
            UIAccessibility.post(notification: .announcement, argument: s)
        }
    }

    /// Test always uses the synthesizer so the cast voice itself is heard.
    func testVoice(group: String, sample: String) {
        speakSynth(sample, interrupt: true, profile: profile(for: group))
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
    }
}
