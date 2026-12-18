// SPDX-License-Identifier: GPL-2.0-or-later
// Sound: AVAudioEngine with a pool of player nodes for effects and calls (with pan), one music track, one
// ambience loop and a few looping sounds placed in the world. Short sounds are loaded up front; music and
// ambience are decoded when first needed and a few are kept in memory.
import AVFoundation
import UIKit
import ManaCore

final class AudioEngine {
    let engine = AVAudioEngine()
    let format = AVAudioFormat(standardFormatWithSampleRate: 22050, channels: 1)!
    private var pool: [AVAudioPlayerNode] = []
    private var poolNext = 0
    private let musicNode = AVAudioPlayerNode()
    private let ambNode = AVAudioPlayerNode()
    private var loopNodes: [String: AVAudioPlayerNode] = [:]
    private var loopPlaying: Set<String> = []
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var lazyCache: [String: AVAudioPCMBuffer] = [:]
    private var lazyOrder: [String] = []
    /// Decoded music/ambience is big: a 3-minute track is ~16 MB as float PCM.
    /// A count-only cache (the old "keep 6") could hold ~90 MB beside a large
    /// SF2 and the preloaded effects, which is how the game died after a while
    /// of playing (jetsam). Budget by bytes, keep only a few, never evict what
    /// is playing.
    static let lazyByteBudget = 28 * 1024 * 1024
    static let lazyMaxEntries = 4
    private(set) var memoryWarnings = 0
    var urls: [String: URL] = [:]
    var midiUrls: [String: URL] = [:]
    private(set) var midi: MidiMusic!
    private(set) var musicKey: String?
    private(set) var ambKey: String?
    var volumes = Volumes()
    private(set) var ok = false

    init() {
        for _ in 0..<24 { pool.append(AVAudioPlayerNode()) }
        for n in pool { attach(n) }
        attach(musicNode)
        attach(ambNode)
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

    /// Load the short sounds now. Returns the keys that failed (music and ambience are checked by opening them).
    func load(_ newUrls: [String: URL]) -> [String] {
        stopAll()
        urls = newUrls
        lazyCache = [:]; lazyOrder = []
        var failed = [String]()
        var newBuf = [String: AVAudioPCMBuffer]()
        for (key, url) in newUrls {
            if Self.isLazy(key) {
                if (try? AVAudioFile(forReading: url)) == nil { failed.append(key) }
                continue
            }
            guard let b = Self.readMono(url, format: format) else { failed.append(key); continue }
            newBuf[key] = b
        }
        buffers = newBuf
        return failed.sorted()
    }

    func replace(_ key: String, _ url: URL) -> Bool {
        urls[key] = url
        lazyCache[key] = nil
        if Self.isLazy(key) { return (try? AVAudioFile(forReading: url)) != nil }
        guard let b = Self.readMono(url, format: format) else { return false }
        buffers[key] = b
        return true
    }

    static func bytes(_ b: AVAudioPCMBuffer) -> Int { Int(b.frameLength) * 4 }  // mono float32

    var lazyBytes: Int { lazyCache.values.reduce(0) { $0 + Self.bytes($1) } }

    func buffer(_ key: String) -> AVAudioPCMBuffer? {
        if let b = buffers[key] { return b }
        if let b = lazyCache[key] {
            // Touch: most-recently-used goes last.
            lazyOrder.removeAll { $0 == key }
            lazyOrder.append(key)
            return b
        }
        guard let u = urls[key], let b = Self.readMono(u, format: format) else { return nil }
        lazyCache[key] = b
        lazyOrder.append(key)
        evictLazy(keeping: key)
        return b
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
        for k in Array(lazyCache.keys) where k != musicKey && k != ambKey { lazyCache[k] = nil }
        lazyOrder = lazyOrder.filter { lazyCache[$0] != nil }
    }

    /// Spoken by Reload sounds, so a crash-after-a-while can be diagnosed by ear.
    func diagnosticsText() -> String {
        let bufMB = buffers.values.reduce(0) { $0 + Self.bytes($1) } / 1_048_576
        let lazyMB = lazyBytes / 1_048_576
        var s = "Memory: game using about \(Self.footprintMB()) megabytes. Short sounds \(buffers.count) loaded, \(bufMB) megabytes. Music and ambience cache \(lazyCache.count) tracks, \(lazyMB) megabytes."
        s += " " + midi.diagnosticsText()
        if memoryWarnings > 0 { s += " iOS sent \(memoryWarnings) memory warning\(memoryWarnings == 1 ? "" : "s") this session; caches were trimmed each time." }
        return s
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
            musicNode.stop()
            refreshVolumes()
            return
        }
        midi.stop()
        musicNode.stop()
        if let k = key, let b = buffer(k) {
            refreshVolumes()
            musicNode.scheduleBuffer(b, at: nil, options: [.loops], completionHandler: nil)
            musicNode.play()
        }
    }

    /// Duck music (MIDI and audio) under speech.
    func duckMusic(_ on: Bool) {
        midi.duck(on)
        musicNode.volume = Float(volumes.master * volumes.music) * (on ? 0.35 : 1)
    }

    func ambience(_ key: String?) {
        guard ok, engine.isRunning else { ambKey = key; return }
        if key == ambKey { refreshVolumes(); return }
        ambKey = key
        ambNode.stop()
        if let k = key, let b = buffer(k) {
            refreshVolumes()
            ambNode.scheduleBuffer(b, at: nil, options: [.loops], completionHandler: nil)
            ambNode.play()
        }
    }

    func refreshVolumes() {
        musicNode.volume = Float(volumes.master * volumes.music)
        midi.setBaseVolume(Float(volumes.master * volumes.music))
        ambNode.volume = Float(volumes.master * volumes.ambience * 0.8)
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
        musicNode.stop(); ambNode.stop(); midi.stop()
        musicKey = nil; ambKey = nil
        for (_, n) in loopNodes { n.stop() }
        loopPlaying = []
        for n in pool { n.stop() }
    }
}
