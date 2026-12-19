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
    private var loopNodes: [String: AVAudioPlayerNode] = [:]
    private var loopPlaying: Set<String> = []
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
    var midiUrls: [String: URL] = [:]
    private(set) var midi: MidiMusic!
    private(set) var musicKey: String?
    private(set) var ambKey: String?
    var volumes = Volumes()
    private(set) var ok = false

    init() {
        for _ in 0..<12 { pool.append(AVAudioPlayerNode()) }
        for n in pool { attach(n) }
        for k in ["loop_water", "loop_geyser", "loop_waterfall", "loop_door"] {
            let n = AVAudioPlayerNode()
            loopNodes[k] = n
            attach(n)
        }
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
        music(m); ambience(a)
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
        stopAll()
        urls = newUrls
        buffers = [:]; bufferOrder = []
        lazyCache = [:]; lazyOrder = []
        var failed = [String]()
        for (key, url) in newUrls {
            if (try? AVAudioFile(forReading: url)) == nil { failed.append(key) }
        }
        return failed.sorted()
    }

    func replace(_ key: String, _ url: URL) -> Bool {
        urls[key] = url
        lazyCache[key] = nil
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
            guard let victim = bufferOrder.first(where: { $0 != keep && !loopPlaying.contains($0) }) else { break }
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
        for k in Array(buffers.keys) where !loopPlaying.contains(k) { buffers[k] = nil }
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
        guard let buf = buffer(key) else { return }
        var node: AVAudioPlayerNode?
        for k in 0..<pool.count {
            let n = pool[(poolNext + k) % pool.count]
            if !n.isPlaying { node = n; poolNext = (poolNext + k + 1) % pool.count; break }
        }
        if node == nil { node = pool[poolNext]; poolNext = (poolNext + 1) % pool.count }
        let n = node!
        n.stop()
        n.volume = Float(min(1, gain(key) * vol))
        n.pan = Float(max(-1, min(1, pan)))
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
        if let k = key, let u = urls[k], let pl = try? AVAudioPlayer(contentsOf: u) {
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
        if let k = key, let u = urls[k], let pl = try? AVAudioPlayer(contentsOf: u) {
            pl.numberOfLoops = -1
            ambPlayer = pl
            refreshVolumes()
            pl.play()
        }
    }

    func refreshVolumes() {
        musicPlayer?.volume = Float(volumes.master * volumes.music)
        midi.setBaseVolume(Float(volumes.master * volumes.music))
        ambPlayer?.volume = Float(volumes.master * volumes.ambience * 0.8)
    }

    func loops(_ voices: [LoopVoice]) {
        guard ok, engine.isRunning else { return }
        let want = Dictionary(uniqueKeysWithValues: voices.map { ($0.key, $0) })
        for (k, n) in loopNodes {
            if let v = want[k] {
                n.volume = Float(min(1, gain(k) * v.vol))
                n.pan = Float(v.pan)
                if !loopPlaying.contains(k), let b = buffer(k) {
                    n.scheduleBuffer(b, at: nil, options: [.loops], completionHandler: nil)
                    n.play()
                    loopPlaying.insert(k)
                }
            } else if loopPlaying.contains(k) {
                n.stop()
                loopPlaying.remove(k)
            }
        }
    }

    func stopAll() {
        musicPlayer?.stop(); musicPlayer = nil
        ambPlayer?.stop(); ambPlayer = nil
        midi.stop()
        musicKey = nil; ambKey = nil
        for (_, n) in loopNodes { n.stop() }
        loopPlaying = []
        for n in pool { n.stop() }
    }
}
