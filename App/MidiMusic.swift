// SPDX-License-Identifier: GPL-2.0-or-later
// MIDI soundtrack through the player's own SF2 soundfont (ship-empty: nothing bundled).
// AVAudioSequencer + 16 AVAudioUnitSampler channels per deck, two decks for crossfades,
// a master music mixer for volume and ducking under speech. Files come from
// Files > Joyomon > Sounds (soundfont.sf2 + mus_<key>.mid, anywhere in the folder tree).
import AVFoundation

final class MidiMusic {
    private final class Deck {
        let mixer = AVAudioMixerNode()
        /// Only channels the current track uses get a sampler. Two decks of 16
        /// samplers, each holding soundfont presets, was the fattest thing in
        /// the game; inside LiveContainer that memory is the host's.
        var samplers: [Int: AVAudioUnitSampler] = [:]
        var sequencer: AVAudioSequencer?
        var loopWork: DispatchWorkItem?
        var key: String?
        /// channel -> "soundfont|program|bank" already loaded into that sampler.
        /// Reloading a preset from a large SF2 on every track change churns
        /// memory in the sampler audio units; only reload what changed.
        var loadedPresets: [Int: String] = [:]
    }

    private let engine: AVAudioEngine
    let mixer = AVAudioMixerNode()
    private var decks: [Deck] = []
    private var active = 0
    private(set) var currentKey: String?
    private(set) var soundFontURL: URL?
    /// Why the last MIDI attempt fell back to built-in music, for Reload diagnostics.
    private(set) var lastError: String?
    private var baseVolume: Float = 0.6
    private var duckFactor: Float = 1
    private var fadeTimer: Timer?
    private var duckTimer: Timer?
    private(set) var presetLoads = 0
    private(set) var tracksPlayed = 0
    private var trackInfoCache: [String: [(channel: Int, program: Int)]] = [:]

    init(engine: AVAudioEngine) {
        self.engine = engine
        engine.attach(mixer)
        engine.connect(mixer, to: engine.mainMixerNode, format: nil)
        for _ in 0..<2 {
            let deck = Deck()
            engine.attach(deck.mixer)
            engine.connect(deck.mixer, to: mixer, format: nil)
            deck.mixer.outputVolume = 0
            decks.append(deck)
        }
        applyVolume()
    }

    var hasSoundFont: Bool { soundFontURL != nil }

    /// Validate + remember the player's SF2 (RIFF/sfbk header). Returns a spoken error or nil.
    @discardableResult
    func setSoundFont(_ url: URL?) -> String? {
        if url != soundFontURL { decks.forEach { $0.loadedPresets = [:] }; trackInfoCache = [:] }
        guard let url else { soundFontURL = nil; return nil }
        guard let h = try? FileHandle(forReadingFrom: url).read(upToCount: 12),
              h.count == 12, String(bytes: h[0..<4], encoding: .ascii) == "RIFF",
              String(bytes: h[8..<12], encoding: .ascii) == "sfbk"
        else {
            soundFontURL = nil
            return "\(url.lastPathComponent) is not an SF2 soundfont, so MIDI music is off and the built-in music is used."
        }
        soundFontURL = url
        return nil
    }

    /// Play mus_<key>.mid looping, crossfading from the current deck. False = caller falls back to audio.
    @discardableResult
    func play(key: String, midiURL: URL) -> Bool {
        guard let sf = soundFontURL else { lastError = "no soundfont was found"; return false }
        if key == currentKey, decks[active].sequencer?.isPlaying == true { return true }
        let next = 1 - active
        let deck = decks[next]
        stop(deck)
        let seq = AVAudioSequencer(audioEngine: engine)
        do { try seq.load(from: midiURL, options: []) } catch { lastError = "\(midiURL.lastPathComponent) could not be read as a MIDI file"; return false }
        let trackInfo = cachedTrackInfo(midiURL)
        var loaded = 0
        var wanted: [Int: String] = [:]  // channel -> preset identity for this track
        for (i, track) in seq.tracks.enumerated() {
            let info = i < trackInfo.count ? trackInfo[i] : (channel: min(i, 15), program: 0)
            let ch = max(0, min(15, info.channel))
            let sampler = deck.samplers[ch] ?? {
                let sm = AVAudioUnitSampler()
                engine.attach(sm)
                engine.connect(sm, to: deck.mixer, format: nil)
                deck.samplers[ch] = sm
                return sm
            }()
            track.destinationAudioUnit = sampler
            let msb: UInt8 = ch == 9 ? 0x78 : 0x79  // percussion bank vs melodic bank
            let program = max(0, min(127, info.program))
            let identity = "\(sf.path)|\(program)|\(msb)"
            if wanted[ch] == identity { loaded += 1; continue }
            wanted[ch] = identity
            if deck.loadedPresets[ch] == identity { loaded += 1; continue }  // already in the sampler
            do {
                try sampler.loadSoundBankInstrument(at: sf, program: UInt8(program),
                                                              bankMSB: msb, bankLSB: 0)
                deck.loadedPresets[ch] = identity
                presetLoads += 1
                loaded += 1
            } catch { deck.loadedPresets[ch] = nil /* one missing preset must not silence the track */ }
        }
        if loaded == 0 && !seq.tracks.isEmpty {
            lastError = "no instruments could be loaded from \(sf.lastPathComponent)"
            stop(deck); releaseSamplers(deck)
            return false
        }
        seq.prepareToPlay()
        deck.sequencer = seq
        deck.key = key
        seq.currentPositionInBeats = 0
        do { try seq.start() } catch { lastError = "the MIDI player could not start"; stop(deck); releaseSamplers(deck); return false }
        lastError = nil
        tracksPlayed += 1
        scheduleLoop(deck)
        let old = decks[active]
        active = next
        currentKey = key
        crossfade(from: old, to: deck)
        return true
    }

    private func scheduleLoop(_ deck: Deck) {
        guard let seq = deck.sequencer else { return }
        let beats = seq.tracks.map { $0.lengthInBeats }.max() ?? 0
        guard beats > 0 else { return }
        let seconds = seq.seconds(forBeats: beats)
        guard seconds > 0.5 else { return }
        let work = DispatchWorkItem { [weak self, weak deck] in
            guard let self, let deck, deck.sequencer === seq, deck.key != nil else { return }
            seq.currentPositionInBeats = 0
            try? seq.start()
            self.scheduleLoop(deck)
        }
        deck.loopWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    private func crossfade(from old: Deck, to new: Deck) {
        fadeTimer?.invalidate()
        let steps = 16
        var step = 0
        let oldStart = old.mixer.outputVolume
        fadeTimer = Timer.scheduledTimer(withTimeInterval: 0.8 / Double(steps), repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            step += 1
            let t = Float(step) / Float(steps)
            new.mixer.outputVolume = t
            old.mixer.outputVolume = oldStart * (1 - t)
            if step >= steps {
                timer.invalidate()
                self.fadeTimer = nil
                new.mixer.outputVolume = 1
                if old !== new { self.stop(old); self.releaseSamplers(old) }
            }
        }
    }

    private func stop(_ deck: Deck) {
        deck.loopWork?.cancel()
        deck.loopWork = nil
        deck.sequencer?.stop()
        deck.sequencer = nil
        deck.key = nil
        deck.mixer.outputVolume = 0
        // AVAudioUnitSampler has no stop(): silence explicitly per channel
        // (sampler index == MIDI channel) with all-sound-off + all-notes-off,
        // then stop every note so nothing rings into the next track.
        // All-sound-off + all-notes-off per channel is enough; the old extra
        // 128 stopNote calls per channel (2,048 audio-unit calls per stop, on
        // the main thread, at every track change) were pure churn.
        for (channel, sampler) in deck.samplers {
            let ch = UInt8(channel)
            sampler.sendController(120, withValue: 0, onChannel: ch)  // all sound off
            sampler.sendController(123, withValue: 0, onChannel: ch)  // all notes off
        }
    }

    /// Detach and drop a deck's samplers so their soundfont preset samples
    /// actually leave memory. There is no unload API; releasing the audio
    /// unit is the only way. The next track recreates only its channels.
    private func releaseSamplers(_ deck: Deck) {
        for (_, sampler) in deck.samplers { engine.detach(sampler) }
        deck.samplers = [:]
        deck.loadedPresets = [:]
    }

    func stop() {
        fadeTimer?.invalidate()
        fadeTimer = nil
        decks.forEach { stop($0); releaseSamplers($0) }
        currentKey = nil
    }

    /// Memory warning: the inactive deck's presets go immediately.
    func trimForMemoryWarning() {
        for (i, deck) in decks.enumerated() where i != active {
            stop(deck)
            releaseSamplers(deck)
        }
    }

    func setBaseVolume(_ v: Float) { baseVolume = v; applyVolume() }

    /// Duck under speech: ramp the music mixer, never hard-cut.
    func duck(_ on: Bool) {
        duckTimer?.invalidate()
        let target: Float = on ? 0.35 : 1
        let start = duckFactor
        let duration = on ? 0.15 : 0.4
        let steps = 10
        var step = 0
        duckTimer = Timer.scheduledTimer(withTimeInterval: duration / Double(steps), repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            step += 1
            self.duckFactor = start + (target - start) * Float(step) / Float(steps)
            self.applyVolume()
            if step >= steps { timer.invalidate(); self.duckTimer = nil }
        }
    }

    private func applyVolume() { mixer.outputVolume = baseVolume * duckFactor }

    func diagnosticsText() -> String {
        let presets = decks.reduce(0) { $0 + $1.loadedPresets.count }
        let samplerCount = decks.reduce(0) { $0 + $1.samplers.count }
        let sfMB = soundFontURL.flatMap { (try? FileManager.default.attributesOfItem(atPath: $0.path))?[.size] as? NSNumber }.map { $0.intValue / 1_048_576 } ?? 0
        return "MIDI: \(tracksPlayed) tracks played this session, \(presetLoads) soundfont presets loaded, \(presets) held in \(samplerCount) samplers. Soundfont file \(sfMB) megabytes; a smaller soundfont leaves more headroom."
    }

    private func cachedTrackInfo(_ url: URL) -> [(channel: Int, program: Int)] {
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        let stamp = "\(url.path)|\((attrs?[.size] as? NSNumber)?.intValue ?? 0)|\((attrs?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0)"
        if let hit = trackInfoCache[stamp] { return hit }
        let info = Self.trackInfo(in: url)
        if trackInfoCache.count > 32 { trackInfoCache = [:] }
        trackInfoCache[stamp] = info
        return info
    }

    /// Minimal Standard MIDI File scan: per track, the first channel used and its first
    /// program change. Handles running status, meta and sysex events. Mid-track program
    /// changes are a follow-up (v1 preset = first program change per channel).
    static func trackInfo(in url: URL) -> [(channel: Int, program: Int)] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let b = [UInt8](data)
        func u32(_ i: Int) -> Int { (Int(b[i]) << 24) | (Int(b[i + 1]) << 16) | (Int(b[i + 2]) << 8) | Int(b[i + 3]) }
        var i = 0
        var out: [(channel: Int, program: Int)] = []
        while i + 8 <= b.count {
            let type = String(bytes: b[i..<(i + 4)], encoding: .ascii) ?? ""
            let length = u32(i + 4)
            let start = i + 8
            let end = min(b.count, start + length)
            if type == "MTrk" {
                var channel: Int? = nil
                var programs: [Int: Int] = [:]
                var p = start
                var running: UInt8 = 0
                func vlq() -> Int {
                    var v = 0
                    while p < end {
                        let c = b[p]; p += 1
                        v = (v << 7) | Int(c & 0x7F)
                        if c & 0x80 == 0 { break }
                    }
                    return v
                }
                while p < end {
                    _ = vlq()  // delta time
                    guard p < end else { break }
                    var status = b[p]
                    if status & 0x80 != 0 { p += 1; if status < 0xF0 { running = status } }
                    else { status = running }
                    if status == 0xFF {  // meta
                        guard p < end else { break }
                        p += 1
                        let len = vlq()
                        p = min(end, p + len)
                    } else if status == 0xF0 || status == 0xF7 {  // sysex
                        let len = vlq()
                        p = min(end, p + len)
                    } else if status >= 0x80 && status < 0xF0 {
                        let kind = status & 0xF0
                        let ch = Int(status & 0x0F)
                        if channel == nil { channel = ch }
                        let dataBytes = (kind == 0xC0 || kind == 0xD0) ? 1 : 2
                        if kind == 0xC0, p < end, programs[ch] == nil { programs[ch] = Int(b[p]) }
                        p = min(end, p + dataBytes)
                    } else { break }
                }
                let ch = channel ?? min(out.count, 15)
                out.append((channel: ch, program: programs[ch] ?? 0))
            }
            i = start + length
            if length < 0 { break }
        }
        return out
    }
}
