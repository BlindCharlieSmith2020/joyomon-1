// SPDX-License-Identifier: GPL-2.0-or-later
// Manamon-style cardinal wall sonar (mechanics from Charlie's Manamon 2 recording and sonar WAVs;
// generated tones only, Charlie's own wall_north/east/south/west.wav in Sounds override ship-empty).
import Foundation

public enum Sonar {
    public static let tones: [(dir: Dir, key: String, freq: Double, pan: Double, rms: Double, am: Double)] = [
        (.north, "wall_north", 220, 0, 1.0, 5.6),
        (.south, "wall_south", 146.83, 0, 1.0, 3.8),
        (.west, "wall_west", 440, -0.85, 0.83, 9.0),
        (.east, "wall_east", 880, 0.85, 0.8, 9.1),
    ]
    /// Ray-cast distance to first solid tile in a cardinal direction (1 = adjacent).
    public static func wallDistance(map: GameMap, at pos: P, dir: Dir, maxRange: Int = 20) -> Int {
        for d in 1...maxRange {
            let p = P(pos.x + dir.delta.x * d, pos.y + dir.delta.y * d)
            if p.x < 0 || p.y < 0 || p.x >= map.width || p.y >= map.height { return d }
            if GameMap.solid.contains(map.tile(p)) { return d }
        }
        return maxRange + 1
    }
    public static func gain(distance: Int, range: Int, volume: Double, rms: Double) -> Double {
        guard distance <= range else { return 0 }
        return volume * 0.5 * rms / pow(Double(max(1, distance)), 0.8)
    }
    public static func voices(map: GameMap, at pos: P, range: Int, volume: Double) -> [LoopVoice] {
        tones.compactMap { t in
            let d = wallDistance(map: map, at: pos, dir: t.dir)
            let g = gain(distance: d, range: range, volume: volume, rms: t.rms)
            return g > 0.001 ? LoopVoice(id: t.key, key: t.key, pan: t.pan, vol: g) : nil
        }
    }
    public static func summary(map: GameMap, at pos: P, facing: Dir, range: Int) -> String {
        func one(_ dir: Dir) -> String {
            let d = wallDistance(map: map, at: pos, dir: dir)
            return d > range ? "beyond \(range) steps" : "\(d) \(d == 1 ? "step" : "steps")"
        }
        return "Facing \(facing.rawValue). Sonar walls: north \(one(.north)), east \(one(.east)), south \(one(.south)), west \(one(.west))."
    }
}
