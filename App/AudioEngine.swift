// SPDX-License-Identifier: GPL-2.0-or-later
// Sound: AVAudioEngine with a pool of player nodes for effects and calls (with pan), one music track, one
// ambience loop and a few looping sounds placed in the world. Short sounds decode on demand; music and
// ambience stream from file. Nothing is preloaded wholesale: LiveContainer guests share the host
// app's memory limit, so every decoded buffer here is byte-budgeted and evictable.
import AVFoundation
import UIKit
import os
import ManaCore

final class AudioEngine {
    let engine = AVAudioEngine()
    let format = AVAudioFormat(standardFormatWithSampleRate: 22050, channels: 1)!
    private var pool: [AVAudioPlayerNode] = []
    private var poolNext = 0
    /// Music and ambience stream through AVAudioPlayer (loops = -1): minutes
    /// of audio never become decoded PCM in RAM, which is the whole point
    /// inside LiveContainer's shared memory limit.
    private var musicPlayer: AVAudioPlayer?
    private var ambPlayer: AVAudioPlayer?
    private var ambNode: AVAudioPlayerNode?
    private var musicNode: AVAudioPlayerNode?
    private var musicGeneratedKey: String?
    private var ambGeneratedKey: String?
    private var loopNodes: [String: AVAudioPlayerNode] = [:]
    private var loopPlaying: Set<String> = []
    private var loopVoiceKeys: [String: String] = [:]
    // Cardinal wall sonar: one generated-tone source node and one player node
    // (for the player's own wall_north.wav etc.) per direction. Ship-empty:
    // no sonar file is bundled; with no custom file the tone is generated.
    private var sonarPlayers: [String: AVAudioPlayerNode] = [:]
    private var sonarPlaying: Set<String> = []
    private var sonarCustomPlaying: Set<String> = []
    private var sonarGenerated: [String: AVAudioPCMBuffer] = [:]
    /// Imported wall_*.wav buffers with a head/tail crossfade baked in, so
    /// scheduling them with `.loops` has no end-to-start click or gap even
    /// when the player's file was not itself cut as a perfect loop.
    private var sonarLoopBuffers: [String: AVAudioPCMBuffer] = [:]
    private var lastSonar: [WallSonarVoice] = []
    /// Short sounds decode on first use into a small LRU cache. Preloading all
    /// ~340 of them held ~23 MB before a note of MIDI played; inside
    /// LiveContainer the guest shares the host's jetsam limit, so that
    /// headroom matters more than instant first play of a rare call.
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var bufferOrder: [String] = []
    static let bufferByteBudget = 6 * 1024 * 1024
    /// Jingles only: music and ambience stream from file, so a
    /// 3-minute track no longer becomes ~16 MB of float PCM in a cache.
    private var lazyCache: [String: AVAudioPCMBuffer] = [:]
    private var lazyOrder: [String] = []
    static let lazyByteBudget = 4 * 1024 * 1024
    static let lazyMaxEntries = 3

    private(set) var memoryWarnings = 0
    var urls: [String: URL] = [:]
    /// Keys supplied by the player (personal pack / Sounds folder), as
    /// opposed to bundled files: a supplied generic door_open.wav stands in
    /// for per-building door slots, a bundled one does not.
    var customKeys: Set<String> = []
    var midiUrls: [String: URL] = [:]
    private(set) var midi: MidiMusic!
    private(set) var musicKey: String?
    private(set) var ambKey: String?
    var volumes = Volumes()
    private(set) var ok = false

    init() {
        for _ in 0..<12 { pool.append(AVAudioPlayerNode()) }
        for n in pool { attach(n) }
        // World/beacon loop nodes are created per source id in loops():
        // several people, doors and objects can sing at once, each with
        // its own pan and volume, Manamon-style.
        for dir in Dir.allCases {
            let key = WallSonar.key(dir)
            let player = AVAudioPlayerNode()
            player.pan = Float(WallSonar.pan(dir))
            sonarPlayers[key] = player
            attach(player)
        }
        let generatedAmbience = AVAudioPlayerNode()
        ambNode = generatedAmbience
        attach(generatedAmbience)
        let generatedMusic = AVAudioPlayerNode()
        musicNode = generatedMusic
        attach(generatedMusic)
        midi = MidiMusic(engine: engine)
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            self?.restart()
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.memoryWarnings += 1
            self.purgeCaches()
            self.midi.trimForMemoryWarning()
        }
    }

    func restart() {
        start()
        let m = musicKey, a = ambKey
        musicKey = nil; ambKey = nil
        loopPlaying = []
        loopVoiceKeys = [:]
        sonarCustomPlaying = []
        music(m); ambience(a)
        wallSonar(lastSonar)
    }

    private func attach(_ n: AVAudioPlayerNode) {
        engine.attach(n)
        engine.connect(n, to: engine.mainMixerNode, format: format)
    }

    func start() {
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? s.setActive(true)
        if !engine.isRunning {
            engine.prepare()
            do { try engine.start(); ok = true } catch { ok = false }
        } else { ok = true }
    }

    static func isLazy(_ key: String) -> Bool { key.hasPrefix("mus_") || key.hasPrefix("amb_") || key.hasPrefix("jin_") }

    /// Register sound URLs without decoding them. Returns keys whose files
    /// cannot even be opened; decoding happens on first play, into the LRU.
    func load(_ newUrls: [String: URL]) -> [String] {
        let keepSonar = lastSonar
        stopAll()
        urls = newUrls
        buffers = [:]; bufferOrder = []
        sonarCustomPlaying = []
        sonarLoopBuffers = [:]
        lastSonar = keepSonar
        lazyCache = [:]; lazyOrder = []
        var failed = [String]()
        for (key, url) in newUrls {
            if (try? AVAudioFile(forReading: url)) == nil { failed.append(key) }
        }
        wallSonar(lastSonar)
        return failed.sorted()
    }

    func replace(_ key: String, _ url: URL) -> Bool {
        urls[key] = url
        lazyCache[key] = nil
        sonarLoopBuffers[key] = nil
        if Self.isLazy(key) { return (try? AVAudioFile(forReading: url)) != nil }
        buffers[key] = nil
        bufferOrder.removeAll { $0 == key }
        return (try? AVAudioFile(forReading: url)) != nil
    }

    static func bytes(_ b: AVAudioPCMBuffer) -> Int { Int(b.frameLength) * 4 }  // mono float32

    var lazyBytes: Int { lazyCache.values.reduce(0) { $0 + Self.bytes($1) } }

    func buffer(_ key: String) -> AVAudioPCMBuffer? {
        if let b = buffers[key] {
            bufferOrder.removeAll { $0 == key }
            bufferOrder.append(key)
            return b
        }
        if let b = lazyCache[key] {
            lazyOrder.removeAll { $0 == key }
            lazyOrder.append(key)
            return b
        }
        guard let u = urls[key], let b = Self.readMono(u, format: format) else { return nil }
        if Self.isLazy(key) {
            lazyCache[key] = b
            lazyOrder.append(key)
            evictLazy(keeping: key)
        } else {
            buffers[key] = b
            bufferOrder.append(key)
            evictBuffers(keeping: key)
        }
        return b
    }

    private func evictBuffers(keeping keep: String) {
        var bytes = buffers.values.reduce(0) { $0 + Self.bytes($1) }
        while bytes > Self.bufferByteBudget {
            guard let victim = bufferOrder.first(where: { $0 != keep && !loopVoiceKeys.values.contains($0) }) else { break }
            bufferOrder.removeAll { $0 == victim }
            if let b = buffers[victim] { bytes -= Self.bytes(b) }
            buffers[victim] = nil
        }
    }

    private func evictLazy(keeping keep: String? = nil) {
        // Evict least-recently-used first, but never what is playing or just loaded.
        while lazyCache.count > Self.lazyMaxEntries || lazyBytes > Self.lazyByteBudget {
            guard let victim = lazyOrder.first(where: { $0 != musicKey && $0 != ambKey && $0 != keep }) else { break }
            lazyOrder.removeAll { $0 == victim }
            lazyCache[victim] = nil
        }
    }

    /// Memory warning: drop every decoded track except the music and ambience
    /// actually playing. They re-decode on next use.
    func purgeCaches() {
        lazyCache = [:]; lazyOrder = []
        // A scheduled sonar buffer is retained by its player node; dropping
        // our cache reference is safe and frees the crossfaded copy.
        sonarLoopBuffers = [:]
        for k in Array(buffers.keys) where !loopVoiceKeys.values.contains(k) { buffers[k] = nil }
        bufferOrder = bufferOrder.filter { buffers[$0] != nil }
    }

    /// Spoken by Reload sounds, so a crash-after-a-while can be diagnosed by ear.
    /// Headroom is os_proc_available_memory: how much more this process may
    /// use before iOS kills it. Inside LiveContainer that is the host's limit,
    /// shared with LiveContainer itself, which is why it can bite sooner than
    /// a real install.
    func diagnosticsText() -> String {
        let bufMB = buffers.values.reduce(0) { $0 + Self.bytes($1) } / 1_048_576
        let lazyMB = lazyBytes / 1_048_576
        var s = "Memory: game using about \(Self.footprintMB()) megabytes, with about \(Self.headroomMB()) megabytes of headroom before iOS would kill it. \(Self.hostText()) Short sounds cached \(buffers.count), \(bufMB) megabytes. Jingle cache \(lazyCache.count), \(lazyMB) megabytes. Music and ambience stream from file."
        s += " " + midi.diagnosticsText()
        if memoryWarnings > 0 { s += " iOS sent \(memoryWarnings) memory warning\(memoryWarnings == 1 ? "" : "s") this session; caches were trimmed each time." }
        return s
    }

    static func headroomMB() -> Int { Int(os_proc_available_memory() / 1_048_576) }

    /// Best-effort: a LiveContainer guest's main bundle is not Joyomon's own.
    static func hostText() -> String {
        let id = Bundle.main.bundleIdentifier ?? ""
        let path = Bundle.main.bundlePath
        if id != "nz.charlie.manamon3aotearoa" || path.lowercased().contains("livecontainer") {
            return "Running inside LiveContainer, so the memory limit is LiveContainer's, shared with the host app."
        }
        return "Running as a real install, with its own memory limit."
    }

    static func footprintMB() -> Int {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return 0 }
        return Int(info.resident_size / 1_048_576)
    }

    static func readMono(_ url: URL, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let src = file.processingFormat
        let frames = AVAudioFrameCount(file.length)
        // Refuse absurd files (a huge custom replacement must not OOM the game
        // while decoding): 12 minutes at the file's own rate is far beyond any
        // sound or track in the game.
        guard frames > 0, Double(frames) / src.sampleRate <= 720, let inBuf = AVAudioPCMBuffer(pcmFormat: src, frameCapacity: frames) else { return nil }
        do { try file.read(into: inBuf) } catch { return nil }
        if src.sampleRate == format.sampleRate && src.channelCount == 1 && src.commonFormat == .pcmFormatFloat32 { return inBuf }
        guard let conv = AVAudioConverter(from: src, to: format) else { return nil }
        let cap = AVAudioFrameCount(Double(frames) * format.sampleRate / src.sampleRate) + 1024
        guard let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: cap) else { return nil }
        var fed = false
        var err: NSError?
        let status = conv.convert(to: out, error: &err) { _, st in
            if fed { st.pointee = .endOfStream; return nil }
            fed = true
            st.pointee = .haveData
            return inBuf
        }
        if status == .error || out.frameLength == 0 { return nil }
        return out
    }

    func gain(_ key: String) -> Double { volumes.master * volumes[SoundCatalog.category(key)] }

    func play(_ key: String, pan: Double, vol: Double) {
        guard ok, engine.isRunning else { return }
        if key.hasPrefix("amb_") { ambience(key); return }
        if key.hasPrefix("mus_") { music(key); return }
        let buf: AVAudioPCMBuffer
        if let b = buffer(key) { buf = b }
        else if WallSonar.slotKeys.contains(key), let b = Self.generatedSonarBuffer(key, format: format) { buf = b }
        else if key.hasPrefix("bump_"), let b = Self.generatedBumpBuffer(key, format: format) { buf = b }
        else if key.hasPrefix("loop_"), let b = Self.generatedBeaconBuffer(key, format: format) { buf = b }
        else if key.hasPrefix("travel_") || key == "sleep_breath", let b = Self.generatedTravelBuffer(key, format: format) { buf = b }
        else if key.hasPrefix("optislim_"), let b = Self.generatedOptislimBuffer(key, format: format) { buf = b }
        else if key.hasPrefix("door_"), key != "door_open", key != "door_close",
                customKeys.contains(key.hasSuffix("_close") ? "door_close" : "door_open"),
                let b = buffer(key.hasSuffix("_close") ? "door_close" : "door_open") { buf = b }
        else if key.hasPrefix("step_") || key.hasPrefix("env_") || key.hasPrefix("door_"), let b = Self.generatedBeyondRealisticBuffer(key, format: format) { buf = b }
        else if key.hasPrefix("svc_") || key.hasPrefix("amb_") || key.hasPrefix("pet_") || ["cyber_attack","mind_motif","gorse_alarm","silence_stolen"].contains(key), let b = Self.generatedBuildingBuffer(key, format: format) { buf = b }
        else { return }
        var node: AVAudioPlayerNode?
        for k in 0..<pool.count {
            let n = pool[(poolNext + k) % pool.count]
            if !n.isPlaying { node = n; poolNext = (poolNext + k + 1) % pool.count; break }
        }
        if node == nil { node = pool[poolNext]; poolNext = (poolNext + 1) % pool.count }
        let n = node!
        n.stop()
        n.volume = Float(min(1, gain(key) * vol))
        var usePan = pan
        if key == "wall_west" { usePan = -1 } else if key == "wall_east" { usePan = 1 }
        n.pan = Float(max(-1.0, min(1.0, usePan)))
        n.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
        n.play()
    }

    func music(_ key: String?) {
        guard ok, engine.isRunning else { musicKey = key; return }
        if key == musicKey { refreshVolumes(); return }
        musicKey = key
        // Custom MIDI through the player's own SF2 wins; anything else falls back to audio.
        if let k = key, let mid = midiUrls[k.lowercased()], midi.play(key: k, midiURL: mid) {
            musicPlayer?.stop(); musicPlayer = nil
            refreshVolumes()
            return
        }
        midi.stop()
        musicPlayer?.stop(); musicPlayer = nil
        musicNode?.stop(); musicGeneratedKey = nil
        if let k = key, urls[k] == nil, let node = musicNode,
           let b = Self.generatedBuildingBuffer(k, format: format, loop: true) {
            // 1.4.16 villain/kindness themes ship empty: generated loop
            // until Charlie supplies mus_villain_cyber.wav etc. or MIDI.
            musicGeneratedKey = k
            node.scheduleBuffer(b, at: nil, options: [.loops], completionHandler: nil)
            refreshVolumes()
            node.play()
        } else if let k = key, let u = urls[k], let pl = try? AVAudioPlayer(contentsOf: u) {
            pl.numberOfLoops = -1
            musicPlayer = pl
            refreshVolumes()
            pl.play()
        }
    }

    /// Duck music (MIDI and audio) under speech.
    func duckMusic(_ on: Bool) {
        midi.duck(on)
        musicPlayer?.volume = Float(volumes.master * volumes.music) * (on ? 0.35 : 1)
    }

    func ambience(_ key: String?) {
        guard ok, engine.isRunning else { ambKey = key; return }
        if key == ambKey { refreshVolumes(); return }
        ambKey = key
        ambPlayer?.stop(); ambPlayer = nil
        ambNode?.stop(); ambGeneratedKey = nil
        if let k = key, let u = urls[k], let pl = try? AVAudioPlayer(contentsOf: u) {
            pl.numberOfLoops = -1
            ambPlayer = pl
            refreshVolumes()
            pl.play()
        } else if let k = key, k.hasPrefix("amb_"), let node = ambNode,
                  let b = Self.isTravelAmbience(k)
                    ? Self.generatedTravelBuffer(k, format: format, loop: true)
                    : Self.generatedBuildingBuffer(k, format: format, loop: true) {
            // Ship-empty building ambience: generated loop until Charlie
            // supplies e.g. amb_library.wav in the Sounds folder.
            ambGeneratedKey = k
            node.scheduleBuffer(b, at: nil, options: [.loops], completionHandler: nil)
            refreshVolumes()
            node.play()
        }
    }

    func refreshVolumes() {
        musicPlayer?.volume = Float(volumes.master * volumes.music)
        midi.setBaseVolume(Float(volumes.master * volumes.music))
        ambPlayer?.volume = Float(volumes.master * volumes.ambience * 0.8)
        ambNode?.volume = Float(min(1.0, volumes.master * volumes.ambience * 0.55))
        musicNode?.volume = Float(min(1.0, volumes.master * volumes.music * 0.55))
    }

    /// Continuous spatial loops, one player node per source id, so every
    /// nearby person, door, chest, healing place, shop and object sings
    /// from its own direction at its own distance volume. Imported loop
    /// files get the same head/tail crossfade as wall sonar, so repeats
    /// have no gap or click; ship-empty beacon slots use generated loops.
    func loops(_ voices: [LoopVoice]) {
        guard ok, engine.isRunning else { return }
        var want: [String: LoopVoice] = [:]
        for v in voices { want[v.id] = v }
        for (id, n) in loopNodes {
            if let v = want[id] {
                n.volume = Float(min(1, gain(v.key) * v.vol))
                n.pan = Float(max(-1.0, min(1.0, v.pan)))
                if !loopPlaying.contains(id) || loopVoiceKeys[id] != v.key {
                    var b: AVAudioPCMBuffer? = nil
                    if urls[v.key] != nil, let raw = buffer(v.key) { b = seamlessImportedSonarLoop(v.key, raw) }
                    if b == nil, v.key.hasPrefix("loop_door_"), customKeys.contains("loop_door"),
                       let raw = buffer("loop_door") { b = seamlessImportedSonarLoop("loop_door", raw) }
                    if b == nil { b = Self.generatedBeaconBuffer(v.key, format: format) }
                    if let b = b {
                        n.stop()
                        n.scheduleBuffer(b, at: nil, options: [.loops], completionHandler: nil)
                        n.play()
                        loopPlaying.insert(id)
                        loopVoiceKeys[id] = v.key
                    }
                }
            } else if loopPlaying.contains(id) {
                n.stop()
                loopPlaying.remove(id)
                loopVoiceKeys[id] = nil
            }
        }
        for v in voices where loopNodes[v.id] == nil {
            let n = AVAudioPlayerNode()
            loopNodes[v.id] = n
            attach(n)
        }
        if voices.contains(where: { !loopPlaying.contains($0.id) }) {
            // Newly attached nodes join on this same call.
            loops(voices)
            return
        }
        // Keep the node cache bounded as the player crosses maps.
        if loopNodes.count > 32 {
            for (id, n) in loopNodes where want[id] == nil && loopNodes.count > 24 {
                n.stop()
                engine.detach(n)
                loopNodes[id] = nil
                loopPlaying.remove(id)
                loopVoiceKeys[id] = nil
            }
        }
    }

    /// Continuous cardinal wall sonar. Gain arrives with the player's sonar
    /// volume already applied; master and sfx volumes apply here, with
    /// headroom so four tones together stay gentle. A custom wall_*.wav in
    /// the Sounds folder loops instead of the generated tone for that
    /// direction; removing it and reloading brings the generated tone back.
    /// Both routes are seamless: generated buffers contain an exact whole
    /// number of sine cycles with no edge fade, and imported files get a
    /// head/tail crossfade baked in before `.loops` scheduling, so there is
    /// no nanosecond gap, dip or click between repeats.
    func wallSonar(_ voices: [WallSonarVoice]) {
        lastSonar = voices
        guard ok, engine.isRunning else { return }
        let want = Dictionary(uniqueKeysWithValues: voices.map { ($0.key, $0) })
        for dir in Dir.allCases {
            let key = WallSonar.key(dir)
            let v = want[key]
            let rawGain: Double = (v?.gain ?? 0.0) * volumes.master * volumes.sfx
            let g: Double = min(1.0, rawGain) * 0.55 // Manamon wall tones are prominent, not background (measured 2026-12-30); old 0.35 buried them
            if let player = sonarPlayers[key] {
                player.volume = Float(g)
                player.pan = Float(v?.pan ?? WallSonar.pan(dir))
                if g > 0.001 {
                    if !sonarCustomPlaying.contains(key) {
                        var b: AVAudioPCMBuffer? = nil
                        if urls[key] != nil, let raw = buffer(key) { b = seamlessImportedSonarLoop(key, raw) }
                        if b == nil { b = generatedSonarLoop(key) }
                        if let b = b {
                            player.stop()
                            player.scheduleBuffer(b, at: nil, options: [.loops], completionHandler: nil)
                            player.play()
                            sonarCustomPlaying.insert(key)
                        }
                    }
                } else if sonarCustomPlaying.contains(key) {
                    player.stop()
                    sonarCustomPlaying.remove(key)
                }
            }
            if g > 0.001 { sonarPlaying.insert(key) } else { sonarPlaying.remove(key) }
        }
    }

    func stopSonar() {
        lastSonar = []
        for (_, player) in sonarPlayers { player.stop() }
        sonarPlaying = []
        sonarCustomPlaying = []
    }

    /// Looping generated tone buffer for a direction, cached per key.
    func generatedSonarLoop(_ key: String) -> AVAudioPCMBuffer? {
        if let b = sonarGenerated[key] { return b }
        let b = Self.generatedSonarBuffer(key, format: format, seamlessLoop: true)
        if let b = b { sonarGenerated[key] = b }
        return b
    }

    /// Bake a linear head/tail crossfade into an imported wall tone.
    ///
    /// For a source of N frames and a fade of X frames the result is N-X
    /// frames: its first X frames crossfade from the source tail
    /// [N-X, N) into the source head [0, X), and the rest is the source
    /// body [X, N-X). The wrap is then sample-continuous by construction —
    /// the last output sample is source[N-X-1] and the first is source[N-X],
    /// its exact successor — while the crossfade hides whatever jump the
    /// file's own end-to-start join would have made. Linear weights keep a
    /// phase-aligned tone at constant amplitude through the fade. The
    /// result is cached and scheduled with `.loops`, so repeats are
    /// back-to-back with no scheduling gap.
    func seamlessImportedSonarLoop(_ key: String, _ raw: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        if let b = sonarLoopBuffers[key] { return b }
        let total: Int = Int(raw.frameLength)
        let fade: Int = WallSonar.importedCrossfadeFrameCount(frameCount: total, sampleRate: format.sampleRate)
        guard fade > 0, total > fade * 2,
              let srcData = raw.floatChannelData,
              let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(total - fade)),
              let outData = out.floatChannelData else { return raw }
        let src = srcData[0]
        let dst = outData[0]
        let outCount: Int = total - fade
        out.frameLength = AVAudioFrameCount(outCount)
        for i in 0..<outCount {
            if i < fade {
                let progress: Double = Double(i) / Double(fade)
                let tail: Double = Double(src[total - fade + i]) * (1.0 - progress)
                let head: Double = Double(src[i]) * progress
                dst[i] = Float(tail + head)
            } else {
                dst[i] = src[i]
            }
        }
        sonarLoopBuffers[key] = out
        return out
    }

    /// Generated buffer for a ship-empty sonar slot. With `seamlessLoop` a
    /// wall tone is an exact whole number of sine cycles with no edge fade,
    /// so `.loops` repeats it phase-continuously — no gap, dip or click.
    /// Without it (the Preview sounds one-shot) the tone keeps soft edges,
    /// land is a high hiss and water is bubbly chirps. Written with explicit
    /// Double types and one simple loop for Xcode's Swift 5 language mode.
    static func generatedSonarBuffer(_ key: String, format: AVAudioFormat, seamlessLoop: Bool = false) -> AVAudioPCMBuffer? {
        let sampleRate: Double = format.sampleRate
        var frequency: Double = 0.0
        switch key {
        case "wall_north": frequency = 220.0
        case "wall_south": frequency = 146.83
        case "wall_west": frequency = 440.0
        case "wall_east": frequency = 880.0
        default: frequency = 0.0
        }
        var loopSpec: SeamlessSonarLoop? = nil
        if seamlessLoop && frequency > 0.0 {
            loopSpec = WallSonar.seamlessLoop(frequency: frequency, sampleRate: sampleRate)
        }
        let frameCount: Int = loopSpec?.frameCount ?? Int(sampleRate * 1.2)
        let frames: AVAudioFrameCount = AVAudioFrameCount(frameCount)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        guard let channelData = buf.floatChannelData else { return nil }
        let data = channelData[0]
        buf.frameLength = frames
        var seed: UInt64 = 0x9E3779B97F4A7C15
        var lastNoise: Double = 0.0
        var phase: Double = 0.0
        for i in 0..<frameCount {
            let t: Double = Double(i) / sampleRate
            var edge: Double = min(t, 1.2 - t) / 0.08
            if edge > 1.0 { edge = 1.0 }
            if edge < 0.0 { edge = 0.0 }
            var value: Double = 0.0
            if let spec = loopSpec {
                // Manamon's wall tones are not pure sine: Charlie's own
                // wall_*.wav files measure as a detuned pair about
                // +/-1.4 percent around the nominal pitch (north peaks at
                // 217 and 223 Hz), giving the slow chorus wobble. Two
                // whole-cycle sines detuned by whole cycles keep the loop
                // seamless while sounding like Manamon, not a test tone.
                edge = 1.0
                let detune: Int = max(2, Int((Double(spec.cycles) * 0.0136).rounded()))
                let a: Double = sin(2.0 * Double.pi * Double(spec.cycles - detune) * Double(i) / Double(frameCount))
                let b: Double = sin(2.0 * Double.pi * Double(spec.cycles + detune) * Double(i) / Double(frameCount))
                value = (a + b) * 0.32
            } else if frequency > 0.0 {
                phase += 2.0 * Double.pi * frequency / sampleRate
                let wobble: Double = 0.85 + 0.15 * sin(2.0 * Double.pi * frequency * 0.027 * t)
                value = sin(phase) * 0.5 * wobble
            } else if key == "land" {
                seed ^= seed << 13
                seed ^= seed >> 7
                seed ^= seed << 17
                let noise: Double = Double(Int64(bitPattern: seed)) / Double(Int64.max)
                value = (noise - lastNoise) * 0.18
                lastNoise = noise
            } else {
                let bubble: Double = (t * 3.0).truncatingRemainder(dividingBy: 1.0)
                let chirpFrequency: Double = 300.0 + 700.0 * bubble
                phase += 2.0 * Double.pi * chirpFrequency / sampleRate
                value = sin(phase) * 0.35 * sin(Double.pi * bubble)
            }
            data[i] = Float(value * edge)
        }
        return buf
    }


    /// Generated Manamon-style beacon loops (ship-empty slots). Each kind
    /// has its own unmistakable signature over a four-second seamless loop:
    /// person murmur, door latch and knock, chest sparkle, healing bell,
    /// shop bell and till, object tick. Charlie's loop_npc.wav etc.
    /// replace any of them.
    static func generatedBeaconBuffer(_ key: String, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate: Double = format.sampleRate
        let seconds: Double = 4.0
        let frameCount: Int = Int(sampleRate * seconds)
        let fadeFrames: Int = Int(sampleRate * 0.4)
        let totalFrames: Int = frameCount + fadeFrames
        let frames: AVAudioFrameCount = AVAudioFrameCount(frameCount)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channelData = buf.floatChannelData else { return nil }
        let data = channelData[0]
        buf.frameLength = frames
        let k: String = key.lowercased()
        var seed: UInt64 = 0xA0761D6478BD642F
        var lowNoise: Double = 0.0
        var lastNoise: Double = 0.0
        var values: [Double] = [Double](repeating: 0.0, count: totalFrames)
        func pulse(_ t: Double, _ start: Double, _ duration: Double,
                   _ frequency: Double, _ amplitude: Double) -> Double {
            let local: Double = t - start
            if local < 0.0 || local > duration { return 0.0 }
            let attack: Double = min(1.0, local / 0.01)
            return sin(2.0 * Double.pi * frequency * local) * amplitude * attack * exp(-local * 7.0)
        }
        func gate(_ t: Double, _ start: Double, _ duration: Double) -> Double {
            let local: Double = t - start
            if local < 0.0 || local > duration { return 0.0 }
            return sin(Double.pi * local / duration)
        }
        for i in 0..<totalFrames {
            let t: Double = Double(i) / sampleRate
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            let noise: Double = Double(Int64(bitPattern: seed)) / Double(Int64.max)
            lowNoise += 0.06 * (noise - lowNoise)
            let highNoise: Double = noise - lastNoise
            lastNoise = noise
            var value: Double = 0.0
            switch k {
            case _ where k.hasPrefix("loop_door_"):
                // This building's own door beacon (1.4.20 wide pattern):
                // two-octave fifths pitch ladder, 1-4 pulses, rhythm and
                // timbre family per kind. Quarter-tone neighbours were
                // imperceptible; these signatures are meant to be learned.
                let kindName = String(k.dropFirst("loop_door_".count))
                let kind = BuildingKind.allCasesForSounds.first { $0.rawValue == kindName } ?? .shop
                let index = BuildingKind.allCasesForSounds.firstIndex(of: kind) ?? 0
                let semis = Double(BuildingDoorSounds.beaconSemitones(kind))
                let base = 440.0 * pow(2.0, semis / 12.0)
                let pulses = BuildingDoorSounds.beaconPulses(kind)
                let spacing = [0.62, 0.42, 0.30, 0.22][pulses - 1]
                let family = index % 5
                for groupStart in [0.15] { // one clear ding group per 4 s loop, Manamon-like; two busy groups sounded like a pattern machine
                    for n in 0..<pulses {
                        let start = groupStart + Double(n) * spacing
                        let step = [1.0, 1.5, 0.75, 2.0][n % 4]
                        value += highNoise * 0.08 * gate(t, start, 0.03)
                        value += pulse(t, start + 0.04, 0.32, 120.0 + Double(family) * 45.0, family == 1 ? 0.38 : 0.20)
                        value += pulse(t, start + 0.10, 0.85, base * step, 0.16)
                        if family == 2 { value += pulse(t, start + 0.16, 0.7, base * step * 2.0, 0.09) }
                        if family == 3 { value += pulse(t, start + 0.22, 0.9, base * step * 0.5, 0.12) }
                        if family == 4 { value += lowNoise * 0.22 * gate(t, start, 0.28) }
                    }
                }
                case "loop_npc":
                // Friendly murmur: two soft voice-like tones breathing.
                let breath: Double = 0.55 + 0.45 * sin(2.0 * Double.pi * 0.5 * t)
                value += sin(2.0 * Double.pi * 196.0 * t) * 0.10 * breath
                value += sin(2.0 * Double.pi * 294.0 * t + 0.7) * 0.07 * breath
                value += lowNoise * 0.16 * breath
                value += pulse(t, 0.4, 0.5, 392.0, 0.08)
                value += pulse(t, 2.4, 0.5, 330.0, 0.08)
            case "loop_door":
                // Latch tick, wooden knock, soft chime, twice per loop.
                for start in [0.2, 2.2] {
                    value += highNoise * 0.30 * gate(t, start, 0.05)
                    value += pulse(t, start + 0.08, 0.35, 180.0, 0.30)
                    value += pulse(t, start + 0.30, 0.8, 659.0, 0.12)
                    value += pulse(t, start + 0.55, 0.8, 880.0, 0.09)
                }
                value += lowNoise * 0.04
            case "loop_chest":
                // Treasure sparkle arpeggio with coin ticks.
                for (index, start) in [0.2, 0.55, 0.9, 1.25, 2.2, 2.55, 2.9, 3.25].enumerated() {
                    let freq: Double = [1318.0, 1568.0, 2093.0, 2637.0][index % 4]
                    value += pulse(t, start, 0.55, freq, 0.14)
                    value += highNoise * 0.10 * gate(t, start, 0.04)
                }
            case "loop_healing":
                // Warm bell over a slow breathing swell.
                let swell: Double = 0.55 + 0.45 * sin(2.0 * Double.pi * 0.25 * t)
                value += sin(2.0 * Double.pi * 262.0 * t) * 0.08 * swell
                value += sin(2.0 * Double.pi * 392.0 * t) * 0.05 * swell
                value += pulse(t, 0.3, 1.8, 523.0, 0.16)
                value += pulse(t, 2.3, 1.8, 659.0, 0.13)
                value += lowNoise * 0.05 * swell
            case "loop_shop":
                // Shop bell, scanner beep and coin ticks.
                for start in [0.2, 2.2] {
                    value += pulse(t, start, 0.7, 1175.0, 0.16)
                    value += pulse(t, start + 0.45, 0.25, 1568.0, 0.12)
                    value += pulse(t, start + 0.85, 0.18, 2093.0, 0.10)
                    value += highNoise * 0.12 * gate(t, start + 1.05, 0.05)
                    value += highNoise * 0.10 * gate(t, start + 1.18, 0.05)
                }
                value += lowNoise * 0.05
            case "loop_reality_portal":
                // Warm portal shimmer: slow breathing chord with a rising
                // chime, unmistakably not a door, healing bell or shop bell.
                let swell: Double = 0.55 + 0.45 * sin(2.0 * Double.pi * 0.25 * t)
                value += sin(2.0 * Double.pi * 330.0 * t) * 0.07 * swell
                value += sin(2.0 * Double.pi * 495.0 * t + 0.6) * 0.05 * swell
                value += sin(2.0 * Double.pi * 660.0 * t + 1.2) * 0.035 * swell
                value += pulse(t, 0.2, 1.4, 880.0, 0.10)
                value += pulse(t, 1.1, 1.4, 1108.0, 0.08)
                value += pulse(t, 2.2, 1.4, 1318.0, 0.07)
                value += lowNoise * 0.05 * swell
            case "loop_object":
                // Quiet wooden/metal tick, twice per loop.
                for start in [0.5, 2.5] {
                    value += pulse(t, start, 0.30, 240.0, 0.22)
                    value += pulse(t, start + 0.12, 0.35, 980.0, 0.10)
                    value += highNoise * 0.08 * gate(t, start, 0.04)
                }
            default:
                return nil
            }
            values[i] = max(-0.82, min(0.82, value))
        }
        for i in 0..<fadeFrames {
            let a: Double = Double(i) / Double(fadeFrames)
            values[i] = values[i] * a + values[frameCount + i] * (1.0 - a)
        }
        for i in 0..<frameCount { data[i] = Float(values[i]) }
        return buf
    }

    /// Generated material bump earcons (ship-empty slots): stone thuds low,
    /// wood knocks, metal clangs, glass tinkles, a person is a soft thump.
    static func generatedBumpBuffer(_ key: String, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate: Double = format.sampleRate
        let frameCount: Int = Int(sampleRate * 0.35)
        let frames: AVAudioFrameCount = AVAudioFrameCount(frameCount)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        guard let channelData = buf.floatChannelData else { return nil }
        let data = channelData[0]
        buf.frameLength = frames
        var frequency: Double = 110.0
        switch key {
        case "bump_stone": frequency = 90.0
        case "bump_wood": frequency = 180.0
        case "bump_metal": frequency = 620.0
        case "bump_glass": frequency = 1560.0
        case "bump_person": frequency = 120.0
        case "bump_tree": frequency = 140.0
        case "bump_water": frequency = 320.0
        default: frequency = 110.0
        }
        var decayRate: Double = 22.0
        if key == "bump_metal" || key == "bump_glass" { decayRate = 14.0 }
        var phase: Double = 0.0
        for i in 0..<frameCount {
            let t: Double = Double(i) / sampleRate
            phase += 2.0 * Double.pi * frequency / sampleRate
            let decay: Double = exp(-t * decayRate)
            data[i] = Float(sin(phase) * 0.55 * decay)
        }
        return buf
    }

    /// Generated Optislim sounds (ship-empty slots): sachet tear, shaker
    /// rattle, teleporter charge/arrival sweeps, happy gulps and Michael
    /// grimaces. Charlie's own optislim_*.wav replaces any of them.
    static func generatedOptislimBuffer(_ key: String, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let k = key.lowercased()
        let seconds = k.contains("teleporter") ? 2.2 : k.contains("shake") ? 1.8 : 1.4
        let frames = AVAudioFrameCount(sampleRate * seconds)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channelData = buf.floatChannelData else { return nil }
        let data = channelData[0]
        buf.frameLength = frames
        var seed: UInt64 = 0x6f707469736c696d
        var lowNoise = 0.0
        var phase = 0.0
        func gate(_ t: Double, _ start: Double, _ duration: Double) -> Double {
            let local = t - start
            if local < 0 || local > duration { return 0 }
            return sin(Double.pi * local / duration)
        }
        func pulse(_ t: Double, _ start: Double, _ duration: Double, _ frequency: Double, _ amp: Double) -> Double {
            let local = t - start
            if local < 0 || local > duration { return 0 }
            return sin(2 * Double.pi * frequency * local) * amp * min(1, local / 0.01) * exp(-local * 6)
        }
        for i in 0..<Int(frames) {
            let t = Double(i) / sampleRate
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            let noise = Double(Int64(bitPattern: seed)) / Double(Int64.max)
            lowNoise += 0.12 * (noise - lowNoise)
            var value = 0.0
            if k.contains("sachet") {
                value += noise * 0.5 * gate(t, 0.05, 0.45)
                value += noise * 0.3 * gate(t, 0.65, 0.35)
                value += pulse(t, 0.5, 0.3, 1800, 0.12)
            } else if k.contains("shake") {
                let burst = max(0, sin(2 * Double.pi * 3.2 * t))
                value += noise * 0.42 * burst * burst * gate(t, 0, 1.7)
                value += lowNoise * 0.25 * gate(t, 0, 1.7)
            } else if k.contains("charge") {
                let f = 320 + 1500 * min(1, t / 1.7)
                phase += 2 * Double.pi * f / sampleRate
                value += sin(phase) * 0.22 * gate(t, 0, 2.0)
                value += pulse(t, 1.55, 0.5, 1568, 0.18)
                value += pulse(t, 1.75, 0.5, 2093, 0.14)
            } else if k.contains("arrive") {
                let f = 1900 - 1200 * min(1, t / 0.8) + (t > 0.8 ? 500 * min(1, (t - 0.8) / 0.7) : 0)
                phase += 2 * Double.pi * f / sampleRate
                value += sin(phase) * 0.24 * gate(t, 0, 1.8)
                value += pulse(t, 0.82, 0.35, 220, 0.35) // pop
                value += pulse(t, 1.0, 0.8, 1046, 0.18)
                value += pulse(t, 1.25, 0.8, 1318, 0.16)
                value += pulse(t, 1.5, 0.8, 1568, 0.14)
            } else if k.contains("grimace") {
                let f = 420 - 180 * min(1, t / 1.1) + 35 * sin(2 * Double.pi * 9 * t)
                phase += 2 * Double.pi * f / sampleRate
                value += (sin(phase) * 0.3 + sin(phase * 2) * 0.12) * gate(t, 0, 1.3)
                value += lowNoise * 0.18 * gate(t, 0.25, 0.8)
            } else if k.contains("empty") {
                value += pulse(t, 0.05, 0.35, 196, 0.32)
                value += pulse(t, 0.5, 0.45, 164, 0.32)
            } else { // gulp_nice / happy
                for (index, start) in [0.05, 0.42, 0.79].enumerated() {
                    value += pulse(t, start, 0.32, 520 - Double(index) * 70, 0.26)
                    value += pulse(t, start + 0.08, 0.25, 880 + Double(index) * 180, 0.10)
                }
                if k.contains("happy") {
                    value += pulse(t, 1.0, 0.6, 1046, 0.16)
                    value += pulse(t, 1.18, 0.6, 1318, 0.14)
                }
            }
            data[i] = Float(max(-0.82, min(0.82, value)))
        }
        return buf
    }


    /// Beyond-realistic generated strides, layers and life sounds (1.4.18,
    /// ship-empty slots). Original procedural physical models, no samples:
    /// clothing rustle, heel strike, sole roll, surface grains and toe-off
    /// for footpath, kerb, asphalt, puddle, leaves and ice; a cane tap for
    /// hard ground; birds, cicadas, traffic, a distant dog, wind, leaves,
    /// rain patter and an indoor clock. A supplied file (personal pack,
    /// Sounds folder or sound-map.txt) always wins: buffer(key) is checked
    /// before this generator in play().
    static func generatedBeyondRealisticBuffer(_ key: String, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let k = key.lowercased()
        let isEnv = k.hasPrefix("env_")
        let seconds = isEnv ? (k.contains("traffic") || k.contains("cicadas") || k.contains("wind") ? 2.6 : 1.8)
                            : k.hasPrefix("door_") ? 1.15
                            : (k.contains("puddle") || k.contains("leaves") ? 0.52 : 0.42) // contact ~0.35 s + decay; longer smears into next stride at 0.46 s pace
        let frames = AVAudioFrameCount(sampleRate * seconds)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channelData = buf.floatChannelData else { return nil }
        let data = channelData[0]
        buf.frameLength = frames
        // Deterministic per-variant seed: version 3 always sounds like version 3.
        var seed: UInt64 = 0x9e3779b97f4a7c15
        for byte in k.utf8 { seed = (seed ^ UInt64(byte)) &* 0xbf58476d1ce4e5b9; seed ^= seed >> 27 }
        func rnd() -> Double {
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            return Double(Int64(bitPattern: seed)) / Double(Int64.max)
        }
        func gate(_ t: Double, _ start: Double, _ duration: Double) -> Double {
            let local = t - start
            if local < 0 || local > duration { return 0 }
            return sin(Double.pi * local / duration)
        }
        func pulse(_ t: Double, _ start: Double, _ duration: Double, _ frequency: Double, _ amp: Double, decay: Double = 18) -> Double {
            let local = t - start
            if local < 0 || local > duration { return 0 }
            return sin(2 * Double.pi * frequency * local) * amp * min(1, local / 0.004) * exp(-local * decay)
        }
        // Grain schedule (gravel-like ticks, leaf crackles, rain drops).
        var grains: [(Double, Double)] = []
        let grainCount = k.contains("leaves") && !isEnv ? 26 : k.contains("rain") ? 60 : k.contains("puddle") ? 18 : 10
        for _ in 0..<grainCount { grains.append((abs(rnd()) * seconds * 0.85, 0.25 + abs(rnd()) * 0.75)) }
        var low = 0.0, low2 = 0.0, phase = 0.0
        for i in 0..<Int(frames) {
            let t = Double(i) / sampleRate
            let noise = rnd()
            low += 0.10 * (noise - low)
            low2 += 0.015 * (noise - low2)
            let high = noise - low
            let mid = low - low2
            var v = 0.0
            if isEnv {
                switch k {
                case "env_bird_chirp":
                    for (start, f0) in [(0.08, 3100.0), (0.42, 3600.0), (0.78, 2900.0)] {
                        let local = t - start
                        if local >= 0 && local < 0.22 {
                            let f = f0 + 900 * sin(Double.pi * local / 0.22)
                            phase += 2 * Double.pi * f / sampleRate
                            v += sin(phase) * 0.16 * gate(t, start, 0.22)
                        }
                    }
                    v += high * 0.015 * gate(t, 0, seconds) // faint air
                case "env_cicadas":
                    let swell = gate(t, 0, seconds)
                    v += high * 0.20 * swell * (0.55 + 0.45 * sin(2 * Double.pi * 13 * t))
                    v += pulse(t, 0, seconds, 5200, 0.03, decay: 0.4) * swell
                case "env_distant_traffic":
                    let swell = gate(t, 0.15, 2.3)
                    v += low2 * 1.5 * swell + mid * 0.35 * swell
                    v += pulse(t, 0.7, 1.2, 72, 0.10, decay: 1.2) * swell
                case "env_distant_dog":
                    for start in [0.1, 0.48, 1.05] {
                        v += pulse(t, start, 0.24, 340, 0.30, decay: 9) + pulse(t, start, 0.24, 680, 0.14, decay: 11)
                        v += mid * 0.30 * gate(t, start, 0.2)
                    }
                case "env_wind_gust":
                    let swell = gate(t, 0, seconds)
                    v += (low * 0.9 + mid * 0.5) * swell * (0.7 + 0.3 * sin(2 * Double.pi * 0.7 * t))
                case "env_leaves_rustle":
                    v += high * 0.22 * gate(t, 0.05, 1.5) * (0.5 + 0.5 * sin(2 * Double.pi * 2.3 * t + 1))
                    for (start, amp) in grains where t >= start && t < start + 0.03 {
                        v += high * 0.25 * amp * exp(-(t - start) * 90)
                    }
                case "env_rain_patter":
                    v += high * 0.05 * gate(t, 0, seconds)
                    for (start, amp) in grains where t >= start && t < start + 0.05 {
                        v += pulse(t, start, 0.05, 1400 + amp * 1600, 0.10 * amp, decay: 70)
                    }
                default: // env_indoor_clock
                    for start in stride(from: 0.05, to: seconds - 0.1, by: 0.5) {
                        v += pulse(t, start, 0.06, 2100, 0.10, decay: 55)
                    }
                    v += pulse(t, 0, seconds, 100, 0.035, decay: 0.3) * gate(t, 0, seconds)
                }
            } else if k.hasPrefix("door_") {
                // One building's door, opening or closing. Character by kind:
                // shops and cafes ring a bell, hospitals and big stores slide,
                // halls and worship echo, houses creak, banks clunk heavy,
                // libraries hush. Original procedural model, no samples.
                let closing = k.hasSuffix("_close")
                let slide = ["hospital", "big", "health", "doctor", "dental", "pharmacy", "bank", "civic", "office", "tech"].contains { k.contains($0) }
                let bell = ["shop", "cafe", "dairy", "food", "clothes", "books", "pet", "hair", "pub"].contains { k.contains($0) }
                let echoey = ["hall", "worship", "marae", "theatre", "museum", "school", "kindy", "sports"].contains { k.contains($0) }
                let heavy = ["bank", "civic", "workshop", "lodging", "library"].contains { k.contains($0) }
                var kindSeed: UInt64 = 0
                for byte in k.utf8 { kindSeed = kindSeed &* 31 &+ UInt64(byte) }
                let knock = (heavy ? 105.0 : 165.0) + Double(kindSeed % 5) * 14.0
                if slide {
                    v += mid * 0.5 * gate(t, 0.05, 0.75)                 // sliding panel
                    v += high * 0.10 * gate(t, 0.05, 0.75)
                    v += pulse(t, closing ? 0.78 : 0.08, 0.25, 880, 0.07, decay: 12) // soft chime
                    if closing { v += pulse(t, 0.84, 0.2, knock, 0.30, decay: 22) }  // seal thump
                } else {
                    v += pulse(t, 0.04, 0.12, 1500, 0.14, decay: 45)    // latch/handle
                    let creakLocal = t - 0.12
                    if creakLocal >= 0 && creakLocal < 0.55 {
                        phase += 2 * Double.pi * ((closing ? 300.0 : 240.0) + 90 * sin(2 * Double.pi * 5 * creakLocal)) / sampleRate
                        v += sin(phase) * (heavy ? 0.05 : 0.09) * gate(t, 0.12, 0.55) // hinge creak
                    }
                    v += mid * 0.22 * gate(t, 0.12, 0.55)                // door swing air
                    if bell && !closing {
                        v += pulse(t, 0.30, 0.7, 1568, 0.16, decay: 7)   // shop bell
                        v += pulse(t, 0.42, 0.6, 2093, 0.10, decay: 8)
                    }
                    if echoey {
                        v += pulse(t, 0.45, 0.6, knock, 0.14, decay: 6)  // room echo knock
                        v += pulse(t, 0.68, 0.5, knock * 1.5, 0.07, decay: 7)
                    }
                    if closing {
                        v += pulse(t, 0.72, 0.3, knock, heavy ? 0.55 : 0.40, decay: 16) // shut
                        v += pulse(t, 0.80, 0.12, 1700, 0.12, decay: 50)                // latch click
                    } else {
                        v += pulse(t, 0.70, 0.25, knock, 0.18, decay: 20) // meets the stop
                    }
                }
            } else if k.contains("layer_cloth") {
                v += high * 0.20 * gate(t, 0.02, 0.34) + mid * 0.12 * gate(t, 0.08, 0.3)
            } else if k.contains("layer_cane") {
                v += pulse(t, 0.03, 0.3, 1250, 0.34, decay: 26) + pulse(t, 0.03, 0.3, 2500, 0.14, decay: 34)
                v += high * 0.18 * gate(t, 0.03, 0.05)
            } else {
                // Heel-toe stride shared by every surface, then surface character.
                // Heel strike, weight roll, toe-off inside one contact:
                // heel at 20 ms with body thump, roll 50-220 ms, toe-off
                // scuff at 260 ms, then swing silence before next stride.
                v += pulse(t, 0.02, 0.28, 74, 0.52, decay: 16)         // heel weight/body
                v += pulse(t, 0.02, 0.10, 210, 0.22, decay: 42)        // heel edge tick
                v += high * 0.07 * gate(t, 0.0, 0.22)                  // approach scuff
                v += mid * 0.34 * gate(t, 0.05, 0.20)                  // sole roll
                v += low * 0.30 * gate(t, 0.04, 0.24)                  // weight through foot
                v += high * 0.16 * gate(t, 0.24, 0.10)                 // toe-off scuff
                v += pulse(t, 0.26, 0.14, 130, 0.18, decay: 26)        // toe-off
                if k.contains("footpath") {
                    v += pulse(t, 0.05, 0.2, 240, 0.30, decay: 30)
                    v += pulse(t, 0.21, 0.08, 1900, 0.10, decay: 60)   // slab joint tick
                    v += high * 0.16 * gate(t, 0.05, 0.25)
                } else if k.contains("kerb") {
                    v += pulse(t, 0.04, 0.2, 210, 0.34, decay: 26)     // edge
                    v += high * 0.08 * gate(t, 0.16, 0.14)             // the drop, air
                    v += pulse(t, 0.31, 0.25, 95, 0.48, decay: 18)     // landing
                } else if k.contains("asphalt") {
                    v += high * 0.24 * gate(t, 0.05, 0.36)             // tar-seal grit
                    v += pulse(t, 0.36, 0.14, 700, 0.06, decay: 30)    // slight stick peel
                    for (start, amp) in grains where t >= start && t < start + 0.025 {
                        v += high * 0.30 * amp * exp(-(t - start) * 110)
                    }
                } else if k.contains("puddle") {
                    v += mid * 0.55 * gate(t, 0.04, 0.3)               // splash body
                    v += high * 0.30 * gate(t, 0.05, 0.42)
                    for (start, amp) in grains where t >= start && t < start + 0.09 {
                        v += pulse(t, start, 0.09, 900 + amp * 1500, 0.13 * amp, decay: 42) // droplets
                    }
                    v += pulse(t, 0.42, 0.18, 480, 0.10, decay: 20)    // wet sole peel
                } else if k.contains("leaves") {
                    v += high * 0.26 * gate(t, 0.04, 0.45)
                    for (start, amp) in grains where t >= start && t < start + 0.04 {
                        v += high * 0.42 * amp * exp(-(t - start) * 75) // dry crackles
                    }
                } else if k.contains("ice") {
                    let local = t - 0.08
                    if local >= 0 && local < 0.3 {
                        phase += 2 * Double.pi * (1500 + 500 * sin(2 * Double.pi * 7 * local)) / sampleRate
                        v += sin(phase) * 0.10 * gate(t, 0.08, 0.3)    // squeak
                    }
                    for (start, amp) in grains.prefix(6) where t >= start && t < start + 0.05 {
                        v += pulse(t, start, 0.05, 2600 + amp * 1200, 0.12 * amp, decay: 65) // tiny cracks
                    }
                    v += high * 0.12 * gate(t, 0.1, 0.32)              // skid hiss
                }
            }
            data[i] = Float(max(-0.85, min(0.85, v)))
        }
        return buf
    }

    /// Generated building/service sounds and ambience (ship-empty slots).
    /// These are small physical models rather than plain earcons: filtered
    /// noise for steam, water, fabric and room tone; short resonant pulses
    /// for cups, bottles, tools, keys and bells; beeps for monitors and
    /// scanners; chirps for birds; and slow swells for massage and quiet
    /// rooms. Charlie's own wav for any key replaces the generated version.
    static func generatedBuildingBuffer(_ key: String, format: AVAudioFormat, loop: Bool = false) -> AVAudioPCMBuffer? {
        let sampleRate: Double = format.sampleRate
        // Keypad keys are short beeps, not 2.6-second scenes; the gate
        // swing is the one long Maunu sound.
        let keypadSeconds: Double? = key.hasPrefix("svc_keypad_") && key.last?.isNumber == true ? 0.35
            : key == "svc_keypad_wrong" ? 0.8
            : key == "svc_keypad_prompt" || key == "svc_keypad_clear" || key == "svc_keypad_cancel" ? 0.7
            : key == "svc_maunu_gate_open" ? 2.2
            : key == "svc_maunu_door_unlock" || key == "svc_maunu_alarm_disarm" ? 1.5
            : nil
        let seconds: Double = loop ? 8.0 : (keypadSeconds ?? 2.6)
        let frameCount: Int = Int(sampleRate * seconds)
        let fadeFrames: Int = loop ? Int(sampleRate * 0.6) : 0
        let totalFrames: Int = frameCount + fadeFrames
        let frames: AVAudioFrameCount = AVAudioFrameCount(frameCount)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channelData = buf.floatChannelData else { return nil }
        let data = channelData[0]
        buf.frameLength = frames
        let k: String = key.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { k.contains($0) } }
        let isCafe = has(["cafe", "steam", "coffee"])
        let isHair = has(["hair", "scissors"])
        let isDental = has(["dental"])
        let isMedical = has(["hospital", "monitor", "doctor", "health", "clinic"])
        let isPharmacy = has(["pharmacy", "bottle", "chemist"])
        let isMassage = has(["massage"])
        let isGym = has(["gym", "sports", "whistle"])
        let isLibrary = has(["library", "museum", "books", "page", "guide"])
        let isCounter = has(["bank", "civic", "office", "keyboard", "counter", "checkin", "laptop", "phone", "message", "sick"])
        let isTech = has(["tech", "scanner"])
        let isWorkshop = has(["workshop", "tools"])
        let isVet = has(["vet", "pet"])
        let isTheatre = has(["theatre", "curtain"])
        let isBell = has(["bell", "worship", "school", "kindy"])
        let isPark = has(["park", "landmark", "birds"])
        let isHouse = has(["house", "home", "kettle", "lodging"])
        let isShop = has(["shop", "food", "dairy", "pub", "glasses", "till", "big", "clothes"])
        let isDone = has(["done", "booking_chime"])
        let isKeypad = has(["keypad", "maunu"])
        let isDetail = has(["detail"])
        var hash: UInt64 = 1469598103934665603
        for byte in k.utf8 { hash ^= UInt64(byte); hash &*= 1099511628211 }
        let base: Double = 196.0 * pow(2.0, Double(hash % 12) / 12.0)
        var seed: UInt64 = hash | 1
        var lowNoise: Double = 0.0
        var lastNoise: Double = 0.0
        var values: [Double] = [Double](repeating: 0.0, count: totalFrames)

        func pulse(_ t: Double, _ start: Double, _ duration: Double,
                   _ frequency: Double, _ amplitude: Double) -> Double {
            let local: Double = t - start
            if local < 0.0 || local > duration { return 0.0 }
            let attack: Double = min(1.0, local / 0.008)
            return sin(2.0 * Double.pi * frequency * local) * amplitude * attack * exp(-local * 9.0)
        }
        func gate(_ t: Double, _ start: Double, _ duration: Double) -> Double {
            let local: Double = t - start
            if local < 0.0 || local > duration { return 0.0 }
            return sin(Double.pi * local / duration)
        }

        for i in 0..<totalFrames {
            let t: Double = Double(i) / sampleRate
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            let noise: Double = Double(Int64(bitPattern: seed)) / Double(Int64.max)
            lowNoise += 0.08 * (noise - lowNoise)
            let highNoise: Double = noise - lastNoise
            lastNoise = noise
            var value: Double = 0.0

            // Room tone and distant voices: the floor every place stands on.
            let roomAmp: Double = loop ? 0.16 : 0.05
            value += lowNoise * roomAmp
            if loop && !isPark && !isMassage {
                let murmurAM: Double = 0.5 + 0.5 * sin(2.0 * Double.pi * 0.37 * t + Double(hash % 7))
                value += (sin(2.0 * Double.pi * base * t) * 0.035
                          + sin(2.0 * Double.pi * base * 1.47 * t + 1.3) * 0.025
                          + sin(2.0 * Double.pi * base * 2.13 * t + 2.1) * 0.016) * murmurAM
            }

            // Occasional place events, baked into ambience and action alike.
            let eventTimes: [Double] = loop ? [0.7, 2.3, 4.1, 5.8, 7.2] : [0.15, 0.75, 1.35, 1.95]
            for (index, start) in eventTimes.enumerated() {
                let shift: Double = Double((hash >> UInt64(index * 5)) % 40) / 100.0
                let at: Double = start + shift
                if isCafe || isShop {
                    value += pulse(t, at, 0.35, 2350.0 + Double(index) * 170.0, 0.16) // cup / glass clink
                    value += pulse(t, at + 0.05, 0.25, 3550.0, 0.07)
                }
                if isPharmacy || isVet {
                    value += pulse(t, at, 0.18, 2900.0 + Double(index) * 220.0, 0.13) // bottle / collar tags
                    value += pulse(t, at + 0.09, 0.14, 3400.0, 0.09)
                }
                if isLibrary {
                    value += highNoise * 0.20 * gate(t, at, 0.55) // page turn
                }
                if isCounter || isTech {
                    value += pulse(t, at, 0.10, 1750.0, 0.10) // key / scanner
                    value += pulse(t, at + 0.13, 0.10, 2050.0, 0.08)
                }
                if isWorkshop {
                    value += pulse(t, at, 0.45, 720.0 + Double(index) * 90.0, 0.20) // metal tap
                    value += pulse(t, at, 0.30, 1880.0, 0.10)
                }
                if isGym {
                    value += pulse(t, at, 0.35, 92.0, 0.34) // ball bounce
                }
                if isHouse {
                    value += pulse(t, at, 0.30, 2100.0, 0.10) // cup on saucer
                    value += pulse(t, at + 0.4, 0.20, 240.0, 0.12) // wooden knock
                }
                if isPark {
                    // Bird chirp: a quick downward sweep.
                    let local: Double = t - at
                    if local >= 0.0 && local < 0.28 {
                        let f: Double = 3400.0 - 1500.0 * local
                        value += sin(2.0 * Double.pi * f * local) * 0.13 * gate(t, at, 0.28)
                    }
                }
            }

            // Continuous service machinery and textures.
            if isCafe {
                let steamGate: Double = max(0.0, sin(2.0 * Double.pi * 0.45 * t)) 
                value += highNoise * 0.16 * steamGate * steamGate // espresso steam
                value += lowNoise * 0.10
            }
            if isHair {
                // Scissor snips in pairs, over a soft dryer wash.
                let snipPhase: Double = t.truncatingRemainder(dividingBy: 0.42)
                if snipPhase < 0.035 || (snipPhase > 0.11 && snipPhase < 0.145) {
                    value += highNoise * 0.34
                }
                value += lowNoise * 0.20 * (0.65 + 0.35 * sin(2.0 * Double.pi * 0.3 * t))
            }
            if isDental {
                let burst: Double = max(0.0, sin(2.0 * Double.pi * 0.55 * t))
                let drillFreq: Double = 1450.0 + 260.0 * sin(2.0 * Double.pi * 7.0 * t)
                value += sin(2.0 * Double.pi * drillFreq * t) * 0.075 * burst * burst
                value += highNoise * 0.035 * burst
            }
            if isMedical {
                let beepPhase: Double = t.truncatingRemainder(dividingBy: 0.86)
                if beepPhase < 0.11 {
                    value += sin(2.0 * Double.pi * 880.0 * t) * 0.11 * gate(t, t - beepPhase, 0.11)
                }
                value += lowNoise * 0.05
            }
            if isPharmacy {
                let rattle: Double = max(0.0, sin(2.0 * Double.pi * 1.7 * t))
                value += highNoise * 0.07 * rattle * rattle
            }
            if isMassage {
                let swell: Double = 0.55 + 0.45 * sin(2.0 * Double.pi * 0.16 * t)
                value += sin(2.0 * Double.pi * 98.0 * t) * 0.10 * swell
                value += sin(2.0 * Double.pi * 147.0 * t) * 0.06 * swell
                value += lowNoise * 0.07 * swell // fabric and hands
            }
            if isGym && !loop {
                let whistleGate: Double = gate(t, 0.12, 0.5) + gate(t, 2.0, 0.45)
                value += sin(2.0 * Double.pi * (2250.0 + 180.0 * sin(2.0 * Double.pi * 28.0 * t)) * t) * 0.10 * whistleGate
            }
            if isCounter || isTech {
                let keyPhase: Double = t.truncatingRemainder(dividingBy: 0.23)
                if keyPhase < 0.025 { value += highNoise * 0.16 }
                value += sin(2.0 * Double.pi * 120.0 * t) * 0.025 // printer / computer hum
            }
            if isWorkshop {
                let burst: Double = max(0.0, sin(2.0 * Double.pi * 0.4 * t + 1.0))
                value += sin(2.0 * Double.pi * 520.0 * t) * 0.05 * burst * burst
                value += highNoise * 0.06 * burst
            }
            if isTheatre {
                let applause: Double = max(0.0, sin(2.0 * Double.pi * 0.28 * t))
                value += highNoise * 0.10 * applause * applause
                value += lowNoise * 0.12 * gate(t, 0.1, 1.4) // curtain
            }
            if isBell && !loop {
                for (index, ratio) in [1.0, 2.02, 2.74, 3.76].enumerated() {
                    value += pulse(t, 0.08, 2.2, base * 2.0 * ratio, 0.20 / Double(index + 1))
                }
            }
            if isHouse && !loop {
                let kettle: Double = gate(t, 0.5, 1.5)
                value += sin(2.0 * Double.pi * (1500.0 + 500.0 * min(1.0, max(0.0, t - 0.5))) * t) * 0.045 * kettle
            }
            if isDone {
                // A gentle resolving chime over the place sounds.
                value += pulse(t, 0.08, 1.1, base * 2.0, 0.20)
                value += pulse(t, 0.38, 1.1, base * 2.5, 0.18)
                value += pulse(t, 0.68, 1.4, base * 3.0, 0.18)
            }
            if isDetail {
                value *= 0.82 // the detailed middle sits a little closer and softer
            }
            if isKeypad {
                // Maunu Kingdom Hall keypad and locks. Each digit has its
                // own pitch, rising with the number, over a plastic key
                // click; wrong is two low buzzes, unlocks resolve upward,
                // the gate adds a metal swing and latch, and the foyer
                // alarm disarms with three bright beeps.
                if let last = k.last, last.isNumber, let digit = Int(String(last)) {
                    let f = 620.0 + Double(digit) * 65.0
                    value += pulse(t, 0.02, 0.30, f, 0.34)
                    value += pulse(t, 0.02, 0.18, f * 2.0, 0.10)
                    value += highNoise * 0.22 * gate(t, 0.0, 0.035)
                } else if k.contains("wrong") {
                    value += pulse(t, 0.03, 0.32, 196.0, 0.36)
                    value += pulse(t, 0.34, 0.38, 174.0, 0.36)
                    value += highNoise * 0.08 * gate(t, 0.03, 0.65)
                } else if k.contains("prompt") {
                    value += pulse(t, 0.03, 0.30, 880.0, 0.28)
                    value += pulse(t, 0.30, 0.34, 1174.0, 0.28)
                } else if k.contains("clear") || k.contains("cancel") {
                    value += pulse(t, 0.03, 0.28, 740.0, 0.26)
                    value += pulse(t, 0.26, 0.34, 523.0, 0.26)
                    value += highNoise * 0.16 * gate(t, 0.0, 0.04)
                } else if k.contains("gate_open") {
                    value += pulse(t, 0.03, 0.30, 784.0, 0.30)
                    value += pulse(t, 0.26, 0.34, 1046.0, 0.30)
                    value += highNoise * 0.30 * gate(t, 0.55, 0.08) // latch
                    value += lowNoise * 0.55 * gate(t, 0.65, 1.25)  // gate swinging
                    value += pulse(t, 1.05, 0.9, 392.0, 0.16)       // frame ring
                    value += highNoise * 0.24 * gate(t, 1.95, 0.09) // gate settles
                } else if k.contains("door_unlock") {
                    value += pulse(t, 0.03, 0.30, 784.0, 0.30)
                    value += pulse(t, 0.26, 0.34, 1046.0, 0.30)
                    value += highNoise * 0.34 * gate(t, 0.55, 0.07) // bolt
                    value += lowNoise * 0.42 * gate(t, 0.70, 0.65)  // door opening
                } else if k.contains("alarm_disarm") {
                    value += pulse(t, 0.03, 0.28, 1046.0, 0.30)
                    value += pulse(t, 0.30, 0.28, 1318.0, 0.30)
                    value += pulse(t, 0.57, 0.45, 1568.0, 0.32)
                }
            }
            values[i] = max(-0.82, min(0.82, value))
        }
        if loop && fadeFrames > 0 {
            // Bake the tail into the head so the loop wraps seamlessly.
            for i in 0..<fadeFrames {
                let a: Double = Double(i) / Double(fadeFrames)
                values[i] = values[i] * a + values[frameCount + i] * (1.0 - a)
            }
        }
        for i in 0..<frameCount { data[i] = Float(values[i]) }
        return buf
    }

    static func isTravelAmbience(_ key: String) -> Bool {
        ["amb_bus", "amb_car", "amb_train", "amb_ferry", "amb_flight",
         "amb_sleep", "amb_clinic"].contains(key.lowercased())
    }

    /// Generated travel and sleep sounds (ship-empty slots): physical
    /// filtered-noise models, never sine beeps. Engines are low rumble
    /// with uneven firing, roads are tyre noise with bump thumps, rails
    /// click in pairs, waves swell and slap, cabin air hisses softly,
    /// and sleep is slow breathing. Charlie's own travel_*.wav or
    /// amb_bus.wav in the Sounds folder replaces any of them.
    static func generatedTravelBuffer(_ key: String, format: AVAudioFormat, loop: Bool = false) -> AVAudioPCMBuffer? {
        let sampleRate: Double = format.sampleRate
        let seconds: Double = loop ? 8.0 : 2.8
        let frameCount: Int = Int(sampleRate * seconds)
        let fadeFrames: Int = loop ? Int(sampleRate * 0.6) : 0
        let totalFrames: Int = frameCount + fadeFrames
        let frames: AVAudioFrameCount = AVAudioFrameCount(frameCount)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channelData = buf.floatChannelData else { return nil }
        let data = channelData[0]
        buf.frameLength = frames
        let k: String = key.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { k.contains($0) } }
        let isBus = has(["bus"])
        let isCar = has(["car"])
        let isTrain = has(["train"])
        let isFerry = has(["ferry"])
        let isFlight = has(["flight"])
        let isSleep = has(["sleep"])
        let isClinic = has(["clinic"])
        let isBump = k == "travel_bump"
        let isSpeedbump = k == "travel_speedbump"
        let isStop = k == "travel_stop" || has(["_stop"])
        let isStart = has(["_start", "board", "leave"])

        var hash: UInt64 = 1469598103934665603
        for byte in k.utf8 { hash ^= UInt64(byte); hash &*= 1099511628211 }
        var seed: UInt64 = hash | 1
        var lowNoise: Double = 0.0
        var midNoise: Double = 0.0
        var lastNoise: Double = 0.0
        var values: [Double] = [Double](repeating: 0.0, count: totalFrames)

        func burst(_ t: Double, _ start: Double, _ duration: Double) -> Double {
            let local: Double = t - start
            if local < 0.0 || local > duration { return 0.0 }
            return sin(Double.pi * local / duration)
        }

        for i in 0..<totalFrames {
            let t: Double = Double(i) / sampleRate
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            let noise: Double = Double(Int64(bitPattern: seed)) / Double(Int64.max)
            lowNoise += 0.035 * (noise - lowNoise)      // engine / hull / body
            midNoise += 0.22 * (noise - midNoise)       // road / air / water
            let highNoise: Double = noise - lastNoise   // grit / clicks / spray
            lastNoise = noise
            var value: Double = 0.0
            // Journey envelope: starts gather speed, stops ease down.
            var travelGate: Double = 1.0
            if !loop && isStart { travelGate = min(1.0, 0.25 + t / 1.6) }
            if !loop && isStop { travelGate = max(0.12, 1.0 - t / 2.4) }

            if isBus || isCar {
                // Uneven engine firing under tyre noise; a coach is deeper
                // and rattlier than a car.
                let firing: Double = 0.72 + 0.28 * sin(2.0 * Double.pi * (isBus ? 23.0 : 31.0) * t)
                value += lowNoise * (isBus ? 0.85 : 0.55) * firing
                value += midNoise * (isBus ? 0.34 : 0.42)
                value += highNoise * 0.05
                if isBus { value += highNoise * 0.10 * burst(t, 0.9, 0.08) }  // luggage rack rattle
                if isStart {
                    value += highNoise * 0.35 * burst(t, 0.05, 0.10)          // door / seatbelt
                    value += lowNoise * 0.8 * burst(t, 0.25, 0.5)             // engine waking
                }
                if isStop { value += highNoise * 0.22 * burst(t, 1.9, 0.25) } // brake sigh (noise)
            }
            if isTrain {
                value += lowNoise * 0.55
                value += midNoise * 0.22
                // Clickety-clack: pairs of rail-joint clicks.
                let railPhase: Double = t.truncatingRemainder(dividingBy: 0.84)
                if railPhase < 0.035 || (railPhase > 0.16 && railPhase < 0.195) {
                    value += highNoise * 0.55
                    value += lowNoise * 0.45
                }
                if k.contains("tunnel") { value += midNoise * 0.55 + lowNoise * 0.5 }
                if isStop { value += highNoise * 0.16 * burst(t, 0.4, 1.6) }  // brake squeal wash
                if isStart { value += highNoise * 0.30 * burst(t, 0.1, 0.3) } // doors and jolt
            }
            if isFerry {
                let swell: Double = 0.55 + 0.45 * sin(2.0 * Double.pi * 0.14 * t)
                value += lowNoise * 0.75                              // engines through the deck
                value += midNoise * 0.38 * swell                      // waves along the hull
                value += highNoise * 0.10 * swell * swell             // spray
                if k.contains("lounge") { value += midNoise * 0.16 }  // cups and murmur wash
                if k.contains("leave") { value += highNoise * 0.25 * burst(t, 0.3, 0.8) }
            }
            if isFlight {
                value += lowNoise * 0.42                              // engines far below
                value += midNoise * 0.30                              // cabin air
                value += highNoise * 0.045
                if k.contains("land") {
                    value += lowNoise * 1.4 * burst(t, 0.35, 0.35)    // touchdown thump
                    value += highNoise * 0.40 * burst(t, 0.35, 0.10) // tyre chirp (noise)
                }
                if isStart { value += highNoise * 0.28 * burst(t, 0.08, 0.08) } // seatbelt click
            }
            if isSleep {
                // Slow breaths: filtered noise swelling in and out.
                let breath: Double = 0.5 + 0.5 * sin(2.0 * Double.pi * 0.16 * t - Double.pi / 2.0)
                value += midNoise * 0.34 * breath * breath
                value += lowNoise * 0.20
            }
            if isClinic {
                value += lowNoise * 0.22
                value += midNoise * 0.10
                value += highNoise * 0.06 * burst(t, 1.2, 0.4)
            }
            if isBump || isSpeedbump {
                // Up, over, down: two axle thumps, speedbump slower/bigger.
                let gap: Double = isSpeedbump ? 0.62 : 0.34
                let size: Double = isSpeedbump ? 1.25 : 0.9
                value += lowNoise * size * burst(t, 0.25, isSpeedbump ? 0.55 : 0.34)
                value += midNoise * 0.45 * size * burst(t, 0.25, 0.30)
                value += lowNoise * size * burst(t, 0.25 + gap, isSpeedbump ? 0.55 : 0.34)
                value += midNoise * 0.40 * size * burst(t, 0.25 + gap, 0.30)
                value += highNoise * 0.14 * burst(t, 0.25 + gap, 0.12)  // suspension creak
            }
            if k == "travel_stop" {
                value += lowNoise * 0.55 * travelGate
                value += midNoise * 0.28 * travelGate
                value += highNoise * 0.25 * burst(t, 1.7, 0.35)
            }
            values[i] = max(-0.82, min(0.82, value * travelGate))
        }
        if loop && fadeFrames > 0 {
            for i in 0..<fadeFrames {
                let a: Double = Double(i) / Double(fadeFrames)
                values[i] = values[i] * a + values[frameCount + i] * (1.0 - a)
            }
        }
        for i in 0..<frameCount { data[i] = Float(values[i]) }
        return buf
    }

    func stopAll() {
        musicPlayer?.stop(); musicPlayer = nil
        ambPlayer?.stop(); ambPlayer = nil
        ambNode?.stop(); ambGeneratedKey = nil
        midi.stop()
        musicKey = nil; ambKey = nil
        for (_, n) in loopNodes { n.stop() }
        loopPlaying = []
        loopVoiceKeys = [:]
        stopSonar()
        for n in pool { n.stop() }
    }
}
