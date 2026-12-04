// SPDX-License-Identifier: GPL-2.0-or-later
// Settings and save data, stored as JSON in Application Support.
import Foundation

public struct Volumes: Codable, Equatable {
    public var master = 1.0
    public var music = 0.6
    public var sfx = 0.9
    public var ambience = 0.6
    public var voices = 0.9
    public init() {}
    public subscript(_ k: String) -> Double {
        switch k { case "master": return master; case "music": return music; case "sfx": return sfx; case "ambience": return ambience; case "voices": return voices; default: return 1 }
    }
}

public struct Settings: Codable, Equatable {
    public var volumes = Volumes()
    public var speech = "auto"            // auto, voiceover, voice
    public var speech_rate = 0
    public var haptics = true
    public var device_haptics = true
    public var haptic_strength = "medium"
    public var haptic_triggers = false
    public var needs = "normal"           // normal, slow, off
    public var care = "normal"
    public var narration = "normal"       // fast, normal, slow, manual
    public var wall_sounds = true
    public var announce_health = true
    public var encounter_rate = "normal"  // low, normal, high
    public var sound_pack = "default"
    public init() {}

    public var needsRate: Double { needs == "off" ? 0 : needs == "slow" ? 0.4 : 1 }
    public var careRate: Double { care == "off" ? 0 : care == "slow" ? 0.4 : 1 }
}

public struct SaveData: Codable {
    public var version = 1
    public var name = "Charlie"
    public var gender = "boy"              // boy, girl, neither
    public var map = "whangarei_home"
    public var x = 2
    public var y = 2
    public var facing = Dir.south
    public var money = 300
    public var team: [Creature] = []
    public var box: [Creature] = []
    public var bag: [String: Int] = [:]
    public var flags: Set<String> = []
    public var beaten: Set<String> = []
    public var seen: Set<String> = []
    public var caught: Set<String> = []
    public var visited: Set<String> = ["whangarei"]
    public var unlocked: Set<String> = []
    public var minutes = 7 * 60 + 30       // time of day
    public var day = 1
    public var needs = Needs()
    public var steps = 0
    public var lastClinic = "whangarei_home"
    public var starter = ""
    public var settings = Settings()
    public var playSeconds = 0.0
    public var started = false
    public var rngSeed: UInt64 = 1
    public init() {}

    public var badges: Int { (1...8).filter { flags.contains("badge\($0)") }.count }
    public var night: Bool { let h = minutes / 60; return h >= 20 || h < 6 }
    public var timeText: String {
        let h = minutes / 60, mm = minutes % 60
        let h12 = h % 12 == 0 ? 12 : h % 12
        return "\(h12):\(mm < 10 ? "0" : "")\(mm) \(h < 12 ? "a m" : "p m"), day \(day)"
    }
    public func count(_ item: String) -> Int { bag[item] ?? 0 }
    public mutating func add(_ item: String, _ n: Int) {
        let v = (bag[item] ?? 0) + n
        bag[item] = v <= 0 ? nil : v
    }
}

public final class SaveStore {
    public let url: URL
    public var d: SaveData
    public init(url: URL) {
        self.url = url
        if let data = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(SaveData.self, from: data) { d = s } else { d = SaveData() }
    }
    public var exists: Bool { FileManager.default.fileExists(atPath: url.path) && d.started }
    @discardableResult public func save() -> Bool {
        let enc = JSONEncoder()
        guard let data = try? enc.encode(d) else { return false }
        return (try? data.write(to: url, options: .atomic)) != nil
    }
}
