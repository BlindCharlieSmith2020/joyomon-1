// SPDX-License-Identifier: GPL-2.0-or-later
// Haptic patterns, all our own design. A step is (start ms, duration ms, low, high): low is the weighty left
// handle of the DualSense, high the sharp right handle. The iOS layer plays them on the DualSense handles and on an
// iPhone's Taptic Engine; devices without a motor (like the iPad Air) skip them quietly.
import Foundation

public struct HStep: Equatable {
    public let t: Int
    public let d: Int
    public let lo: Double
    public let hi: Double
    /// Fine texture: 0 is a deep soft thud, 1 is a sharp tick. Nil lets the player derive it from lo/hi.
    public let sharp: Double?
    public init(t: Int, d: Int, lo: Double, hi: Double, sharp: Double? = nil) {
        self.t = t; self.d = d; self.lo = lo; self.hi = hi; self.sharp = sharp
    }
}

func c01(_ v: Double) -> Double { max(0, min(1, v)) }
func HS(_ t: Double, _ d: Double, _ lo: Double, _ hi: Double, _ sharp: Double? = nil) -> HStep { HStep(t: Int(t), d: max(1, Int(d)), lo: c01(lo), hi: c01(hi), sharp: sharp.map(c01)) }
func ramp(_ t: Double, _ d: Double, _ lo0: Double, _ lo1: Double, _ hi0: Double, _ hi1: Double, _ step: Double = 20) -> [HStep] {
    let n = max(1, Int(d / step))
    return (0..<n).map { i in
        let f = (Double(i) + 0.5) / Double(n)
        return HS(t + Double(i) * step, step, lo0 + (lo1 - lo0) * f, hi0 + (hi1 - hi0) * f)
    }
}

public enum HapticPatterns {
    public static let strengths: [String: Double] = ["low": 0.45, "medium": 0.75, "high": 1.0]
    public static let surfaces = ["grass", "tallgrass", "gravel", "sand", "wood", "tile", "carpet", "snow", "mud", "water", "concrete", "rock", "metal", "ramp", "driveway", "footpath", "kerb"]

    static func surface(_ s: String, _ n: Int) -> [HStep] {
        switch s {
        case "grass": return [HS(0, 50, 0.22, 0.06)] + ramp(50, 80, 0.06, 0, 0.22, 0.04, 20)
        case "tallgrass": return ramp(0, 200, 0.10, 0.04, 0.30, 0.10, 25)
        case "gravel": return (0..<6).map { i in HS(Double(i * 24), 14, 0.12 + 0.05 * Double((i + n) % 3), 0.45 + 0.08 * Double((i * 5 + n) % 3), 0.9) }
        case "sand": return ramp(0, 150, 0.30, 0.06, 0.05, 0.14, 30)
        case "wood": return [HS(0, 40, 0.65, 0.12), HS(55, 35, 0.15, 0.28)]
        case "tile": return [HS(0, 22, 0.22, 0.70, 0.95), HS(26, 18, 0.05, 0.22, 0.8)]
        case "carpet": return [HS(0, 80, 0.15, 0.02, 0.05)]
        case "snow": return [HS(0, 40, 0.32, 0.22), HS(50, 30, 0.08, 0.50)] + ramp(85, 60, 0, 0, 0.30, 0.10, 30)
        case "mud": return [HS(0, 60, 0.55, 0.02)] + ramp(60, 120, 0.45, 0.15, 0, 0, 40) + [HS(195, 45, 0.12, 0.32)]
        case "water": return [HS(0, 35, 0.25, 0.70), HS(45, 30, 0.12, 0.45), HS(95, 40, 0.28, 0.18), HS(150, 30, 0.10, 0.25)]
        case "rock": return [HS(0, 55, 0.75, 0.15), HS(70, 25, 0.10, 0.35)]
        case "metal": return [HS(0, 30, 0.35, 0.95, 1.0), HS(40, 120, 0.05, 0.45, 0.85), HS(170, 80, 0.0, 0.2, 0.7)]
        case "ramp": return [HS(0, 70, 0.6, 0.1), HS(80, 40, 0.15, 0.3)]
        case "driveway": return [HS(0, 30, 0.3, 0.45), HS(35, 25, 0.1, 0.25)]
        case "footpath": return [HS(0, 26, 0.28, 0.42, 0.65), HS(30, 14, 0.05, 0.16, 0.9)]   // paving slab, then the joint
        case "kerb": return [HS(0, 34, 0.5, 0.55, 0.8), HS(42, 60, 0.18, 0.12, 0.3)]       // kerb edge, then the drop
        default: return [HS(0, 38, 0.55, 0.40), HS(38, 28, 0.12, 0.10)]
        }
    }

    /// One footfall: the left foot leans on the left handle, the right foot on the right handle.
    public static func footstep(_ s: String, foot: Int, n: Int) -> [HStep] {
        let (lw, hw) = foot == 0 ? (1.0, 0.55) : (0.55, 1.0)
        return surface(s, n).map { HS(Double($0.t), Double($0.d), $0.lo * lw, $0.hi * hw, $0.sharp) }
    }

    /// 1.3.0: patterns made by tools/rides.py (every Rainbow's End ride, the zoo animals), bundled as GameData/haptics13.json.
    public static let extra: [String: [HStep]] = {
        guard let url = Bundle.module.url(forResource: "haptics13", withExtension: "json", subdirectory: "GameData") ?? Bundle.module.url(forResource: "haptics13", withExtension: "json"),
              let data = try? Data(contentsOf: url), let o = try? JSONSerialization.jsonObject(with: data) as? [String: [[Double]]] else { return [:] }
        return o.mapValues { $0.compactMap { $0.count == 4 ? HStep(t: Int($0[0]), d: Int($0[1]), lo: $0[2], hi: $0[3]) : nil } }
    }()

    public static func named(_ name: String) -> [HStep] {
        switch name {
        case "bump": return [HS(0, 60, 0.7, 0.3)]
        case "door": return [HS(0, 40, 0.35, 0.2), HS(120, 60, 0.5, 0.1)]
        case "encounter":   // a rising heartbeat that ends in a jolt
            return [HS(0, 70, 0.6, 0.1), HS(140, 60, 0.4, 0.05), HS(420, 70, 0.7, 0.15), HS(560, 60, 0.45, 0.05), HS(800, 160, 0.9, 0.9)]
        case "legend":
            return ramp(0, 1200, 0.1, 1.0, 0.0, 0.6, 40) + [HS(1250, 300, 1.0, 1.0)]
        case "hit_foe": return [HS(0, 50, 0.15, 0.75), HS(60, 40, 0.05, 0.3)]
        case "hit_foe_big": return [HS(0, 80, 0.4, 1.0), HS(90, 60, 0.15, 0.6), HS(170, 50, 0.05, 0.3)]
        case "hit_me": return [HS(0, 90, 0.8, 0.15), HS(100, 60, 0.3, 0.05)]
        case "hit_me_big": return [HS(0, 140, 1.0, 0.45), HS(150, 90, 0.5, 0.15), HS(260, 60, 0.2, 0.05)]
        case "faint_foe": return ramp(0, 600, 0.5, 0.0, 0.6, 0.0, 40)
        case "faint_me": return ramp(0, 900, 0.9, 0.0, 0.3, 0.0, 50)
        case "pod_throw": return ramp(0, 250, 0.05, 0.2, 0.6, 0.1, 25) + [HS(280, 50, 0.6, 0.4)]
        case "shake_left": return [HS(0, 90, 0.7, 0.0), HS(110, 60, 0.3, 0.0)]
        case "shake_right": return [HS(0, 90, 0.0, 0.7), HS(110, 60, 0.0, 0.3)]
        case "caught": return [HS(0, 60, 0.9, 0.9), HS(150, 40, 0.0, 0.6), HS(250, 40, 0.0, 0.6), HS(350, 300, 0.4, 0.8)]
        case "breakout": return [HS(0, 160, 1.0, 0.8), HS(170, 100, 0.3, 0.6)]
        case "level_up": return [HS(0, 60, 0.2, 0.6), HS(100, 60, 0.3, 0.7), HS(200, 60, 0.4, 0.8), HS(300, 200, 0.5, 1.0)]
        case "evolve": return ramp(0, 2000, 0.0, 0.8, 0.1, 1.0, 50) + [HS(2050, 400, 1.0, 1.0)]
        case "heal": return ramp(0, 600, 0.1, 0.3, 0.3, 0.1, 50)
        case "stun_me": return (0..<5).map { HS(Double($0 * 40), 20, 0.2, 0.8) }
        case "type_change": return [HS(0, 80, 0.4, 0.0), HS(80, 80, 0.0, 0.4), HS(160, 80, 0.4, 0.0), HS(240, 80, 0.0, 0.4)]
        case "item": return [HS(0, 50, 0.3, 0.5), HS(120, 80, 0.4, 0.7)]
        case "badge": return [HS(0, 100, 0.6, 0.6), HS(200, 100, 0.7, 0.7), HS(400, 400, 0.9, 1.0)]
        case "water": return (0..<8).map { HS(Double($0 * 45), 30, 0.08, 0.25 + 0.1 * Double($0 % 2)) }
        case "scrub": return (0..<6).map { HS(Double($0 * 70), 50, 0.25, 0.15) }
        case "towel": return ramp(0, 500, 0.2, 0.05, 0.1, 0.02, 50)
        case "flush": return ramp(0, 900, 0.5, 0.05, 0.4, 0.05, 50)
        case "brush": return (0..<10).map { HS(Double($0 * 50), 30, 0.05, 0.4) }
        case "pat": return [HS(0, 80, 0.3, 0.05), HS(250, 80, 0.3, 0.05)]
        case "eat": return [HS(0, 40, 0.3, 0.2), HS(200, 40, 0.3, 0.2), HS(400, 40, 0.3, 0.2)]
        case "sleep": return ramp(0, 1500, 0.3, 0.0, 0.0, 0.0, 100)
        case "travel": return ramp(0, 1500, 0.1, 0.4, 0.05, 0.1, 50) + ramp(1500, 1500, 0.4, 0.05, 0.1, 0.0, 50)
        case "near": return [HS(0, 30, 0.0, 0.3)]
        case "grass_rustle": return ramp(0, 160, 0.05, 0.02, 0.35, 0.05, 20)
        // Up and over a speed bump: a lift, the hump under your feet, and a firm step down.
        case "speed_bump": return ramp(0, 160, 0.2, 0.7, 0.05, 0.2, 20) + [HS(170, 60, 0.9, 0.3)] + ramp(240, 140, 0.6, 0.15, 0.2, 0.05, 20) + [HS(400, 70, 1.0, 0.5)]
        case "metal_step": return [HS(0, 35, 0.4, 1.0), HS(45, 160, 0.05, 0.55), HS(220, 120, 0.0, 0.25)]
        case "ramp": return ramp(0, 300, 0.15, 0.45, 0.05, 0.15, 30)
        case "corner": return [HS(0, 60, 0.5, 0.0), HS(90, 60, 0.0, 0.5)]
        case "driveway": return [HS(0, 40, 0.25, 0.4), HS(120, 40, 0.25, 0.4)]
        case "street": return [HS(0, 25, 0.0, 0.35), HS(60, 25, 0.0, 0.25)]
        case "kerb": return [HS(0, 40, 0.55, 0.6), HS(55, 70, 0.2, 0.15), HS(140, 40, 0.35, 0.4)]
        case "trade": return [HS(0, 200, 0.3, 0.6), HS(250, 200, 0.6, 0.3), HS(500, 300, 0.8, 0.8)]
        // 1.2.0
        case "encourage": return [HS(0, 60, 0.2, 0.6), HS(120, 60, 0.2, 0.7), HS(240, 160, 0.4, 0.9)]
        case "gift_open": return [HS(0, 30, 0.1, 0.5), HS(60, 30, 0.1, 0.5), HS(140, 200, 0.5, 0.7)]
        case "touch_id": return [HS(0, 25, 0.0, 0.8)]
        case "ipad_wrong": return [HS(0, 50, 0.6, 0.2), HS(90, 50, 0.6, 0.2), HS(180, 50, 0.6, 0.2)]
        case "asb_transfer": return [HS(0, 40, 0.2, 0.6), HS(110, 80, 0.3, 0.8)]
        case "detector_ping": return [HS(0, 40, 0.1, 0.9), HS(300, 40, 0.1, 0.6)]
        case "item_found": return [HS(0, 60, 0.4, 0.8), HS(120, 60, 0.4, 0.9), HS(240, 220, 0.6, 1.0)]
        case "bp_cuff": return ramp(0, 1500, 0.1, 0.7, 0.0, 0.0, 40) + [HS(1550, 400, 0.2, 0.0)]
        case "sensor_stick": return [HS(0, 30, 0.2, 0.4), HS(300, 30, 0.2, 0.4), HS(600, 30, 0.2, 0.4)]
        case "bladder_scan": return [HS(0, 600, 0.05, 0.25)]
        default: return extra[name] ?? [HS(0, 40, 0.3, 0.3)]
        }
    }

    public static let patternNames = ["bump", "door", "encounter", "legend", "hit_foe", "hit_foe_big", "hit_me", "hit_me_big", "faint_foe", "faint_me",
                                      "pod_throw", "shake_left", "shake_right", "caught", "breakout", "level_up", "evolve", "heal", "stun_me",
                                      "type_change", "item", "badge", "water", "scrub", "towel", "flush", "brush", "pat", "eat", "sleep", "travel", "near", "grass_rustle", "speed_bump", "metal_step", "ramp", "corner", "driveway", "street", "kerb", "trade",
                                      "encourage", "gift_open", "touch_id", "ipad_wrong", "asb_transfer", "detector_ping", "item_found", "bp_cuff", "sensor_stick", "bladder_scan"]
}

public enum TriggerProfile {
    public enum Mode: Equatable {
        case off
        case resistance(Double)
        case weapon(start: Double, end: Double, strength: Double)
        case slope(start: Double, end: Double, from: Double, to: Double)
        case vibration(amplitude: Double, frequency: Double)
    }
    /// PS5-style adaptive trigger feel for a moment in the game: a wall of resistance for a pod throw,
    /// a rising slope climbing a ramp, buzzing triggers in a struggle, ground texture underfoot.
    public static func profile(_ kind: String?, strength: Double) -> (Mode, Mode) {
        let s = c01(strength)
        switch kind {
        case "battle": return (.slope(start: 0.15, end: 0.9, from: 0.15 + 0.2 * s, to: 0.45 + 0.4 * s),
                               .slope(start: 0.15, end: 0.9, from: 0.25 + 0.25 * s, to: 0.55 + 0.45 * s))
        case "pod": return (.off, .weapon(start: 0.35, end: 0.75, strength: 0.55 + 0.45 * s))
        case "struggle": return (.vibration(amplitude: 0.45, frequency: 0.35), .vibration(amplitude: 0.65, frequency: 0.5))
        case "mud": return (.resistance(0.45 * s + 0.2), .resistance(0.45 * s + 0.2))
        case "snow": return (.slope(start: 0.1, end: 0.85, from: 0.1, to: 0.5 * s + 0.2),
                             .slope(start: 0.1, end: 0.85, from: 0.1, to: 0.5 * s + 0.2))
        case "tallgrass": return (.vibration(amplitude: 0.25, frequency: 0.18), .vibration(amplitude: 0.25, frequency: 0.18))
        case "gravel": return (.vibration(amplitude: 0.3, frequency: 0.65), .vibration(amplitude: 0.3, frequency: 0.65))
        case "sand": return (.resistance(0.3 * s + 0.12), .resistance(0.3 * s + 0.12))
        case "water": return (.vibration(amplitude: 0.2, frequency: 0.12), .vibration(amplitude: 0.2, frequency: 0.12))
        case "ramp": return (.slope(start: 0.1, end: 0.95, from: 0.15, to: 0.65 * s + 0.25),
                             .slope(start: 0.1, end: 0.95, from: 0.15, to: 0.65 * s + 0.25))
        case "kerb": return (.weapon(start: 0.2, end: 0.45, strength: 0.5), .weapon(start: 0.2, end: 0.45, strength: 0.5))
        default: return (.off, .off)
        }
    }
    /// Light bar colour for a moment: calm teal exploring, red in battle, amber throwing a pod.
    public static func light(_ kind: String?) -> (red: Double, green: Double, blue: Double) {
        switch kind {
        case "battle": return (1.0, 0.15, 0.1)
        case "pod": return (1.0, 0.65, 0.1)
        case "struggle": return (1.0, 0.3, 0.6)
        case "heal": return (0.2, 1.0, 0.45)
        default: return (0.1, 0.75, 0.7)
        }
    }
}
