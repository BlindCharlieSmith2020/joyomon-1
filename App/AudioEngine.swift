// SPDX-License-Identifier: GPL-2.0-or-later
// Sound: AVAudioEngine with a pool of player nodes for effects and calls (with pan), one music track, one
// ambience loop and a few looping sounds placed in the world. Short sounds are loaded up front; music and
// ambience are decoded when first needed and a few are kept in memory.
import AVFoundation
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
    var urls: [String: URL] = [:]
    private(set) var musicKey: String?
    private(set) var ambKey: String?
    var volumes = Volumes()
    private(set) var ok = false

    init() {
        for _ in 0..<24 { pool.append(AVAudioPlayerNode()) }
        for n in pool { attach(n) }
        attach(musicNode)
        attach(ambNode)
        for k in ["loop_water", "loop_geyser", "loop_waterfall", "loop_door", "wall_north", "wall_south", "wall_west", "wall_east", "land", "water"] {
            let n = AVAudioPlayerNode()
            loopNodes[k] = n
            attach(n)
        }
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            self?.restart()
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

    func buffer(_ key: String) -> AVAudioPCMBuffer? {
        if let b = buffers[key] { return b }
        if let b = lazyCache[key] { return b }
        guard let u = urls[key], let b = Self.readMono(u, format: format) else { return Self.generatedSonar(key, format: format) }
        lazyCache[key] = b
        lazyOrder.append(key)
        // Keep the music and ambience that are playing, and a few recent ones.
        while lazyOrder.count > 6 {
            let old = lazyOrder.removeFirst()
            if old != musicKey && old != ambKey { lazyCache[old] = nil } else { lazyOrder.append(old) ; if lazyOrder.count > 12 { break } }
        }
        return b
    }

    static func readMono(_ url: URL, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let src = file.processingFormat
        let frames = AVAudioFrameCount(file.length)
        guard frames > 0, let inBuf = AVAudioPCMBuffer(pcmFormat: src, frameCapacity: frames) else { return nil }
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
        musicNode.stop()
        if let k = key, let b = buffer(k) {
            refreshVolumes()
            musicNode.scheduleBuffer(b, at: nil, options: [.loops], completionHandler: nil)
            musicNode.play()
        }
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
        musicNode.stop(); ambNode.stop()
        musicKey = nil; ambKey = nil
        for (_, n) in loopNodes { n.stop() }
        loopPlaying = []
        for n in pool { n.stop() }
    }
}

extension AudioEngine {
    /// Generated cardinal sonar (Charlie's wall_*.wav / land.wav / water.wav in Sounds override).
    static func generatedSonar(_ key: String, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let spec: [String: (Double, Double, Double)] = ["wall_north": (220, 5.6, 0.5), "wall_south": (146.83, 3.8, 0.5),
            "wall_west": (440, 9.0, 0.42), "wall_east": (880, 9.1, 0.4), "land": (10200, 0, 0.12), "water": (1150, 0.37, 0.16)]
        guard let (freq, am, amp) = spec[key] else { return nil }
        let sr = format.sampleRate, frames = AVAudioFrameCount(sr * 2)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames), let ch = buf.floatChannelData else { return nil }
        buf.frameLength = frames
        var last = 0.0, seed: UInt64 = 88172645463325252
        for i in 0..<Int(frames) {
            let t = Double(i) / sr
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let white = Double(Int64(bitPattern: seed >> 11)) / Double(Int64.max)
            last = (last + 0.02 * white) / 1.02
            let wobble = am > 0 ? 0.84 + 0.16 * sin(2 * Double.pi * am * t) : 1
            let tone = sin(2 * Double.pi * freq * t)
            ch[0][i] = Float(amp * wobble * (key == "land" ? white * 0.7 : 0.72 * tone + 0.28 * last * 3))
        }
        return buf
    }
}
