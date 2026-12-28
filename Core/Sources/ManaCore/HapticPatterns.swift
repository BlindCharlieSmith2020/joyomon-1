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
    public static let strengths: [String: Double] = ["low": 0.6, "medium": 0.9, "high": 1.25]
    public static let surfaces = ["grass", "tallgrass", "gravel", "sand", "wood", "tile", "carpet", "snow", "mud", "water", "concrete", "rock", "metal", "ramp", "driveway", "footpath", "kerb", "asphalt", "puddle", "leaves", "ice"]

    static func surface(_ s: String, _ n: Int) -> [HStep] {
        // Each surface has its own rhythm, sharpness and length, not just its own volume:
        // gravel is many sharp ticks, carpet one soft pad, wood a hollow double thump,
        // metal a clang that rings, mud a suck and pop. Alternating feet lean left/right.
        switch s {
        case "grass": return ramp(0, 90, 0.45, 0.08, 0.10, 0.35, 15) + [HS(95, 50, 0.08, 0.30, 0.45)]       // soft swish
        case "tallgrass": return ramp(0, 260, 0.18, 0.05, 0.65, 0.12, 20) + [HS(270, 60, 0.05, 0.35, 0.6)] // long brush past legs
        case "gravel": return (0..<9).map { (i: Int) -> HStep in HS(Double(i * 22), 13, 0.25 + 0.12 * Double((i + n) % 3), 0.75 + 0.1 * Double((i * 5 + n) % 3), 0.95) } // crunching ticks
        case "sand": return ramp(0, 200, 0.65, 0.10, 0.08, 0.30, 25)                                          // sinking shuffle
        case "wood": return [HS(0, 45, 0.95, 0.18, 0.25), HS(60, 40, 0.30, 0.55, 0.45), HS(115, 70, 0.18, 0.08, 0.2)] // hollow boards
        case "tile": return [HS(0, 20, 0.30, 1.0, 1.0), HS(24, 16, 0.08, 0.45, 0.9), HS(70, 50, 0.02, 0.18, 0.85)]     // sharp click + ring
        case "carpet": return [HS(0, 110, 0.38, 0.03, 0.03)]                                                  // one soft pad, nothing sharp
        case "snow": return [HS(0, 45, 0.55, 0.40, 0.55), HS(50, 35, 0.15, 0.85, 0.8)] + ramp(90, 80, 0.05, 0, 0.55, 0.08, 20) // crunch then squeak
        case "mud": return [HS(0, 80, 0.85, 0.03, 0.08)] + ramp(80, 160, 0.70, 0.18, 0.02, 0.02, 40) + [HS(255, 35, 0.20, 0.75, 0.7)] // suck... pop
        case "water": return [HS(0, 35, 0.35, 0.95, 0.85), HS(45, 30, 0.15, 0.65, 0.8), HS(90, 28, 0.30, 0.45, 0.75), HS(135, 45, 0.12, 0.55, 0.7), HS(195, 30, 0.05, 0.30, 0.65)] // splash droplets
        case "rock": return [HS(0, 60, 1.0, 0.25, 0.35), HS(75, 30, 0.20, 0.55, 0.6)]                        // hard single thump
        case "metal": return [HS(0, 28, 0.45, 1.0, 1.0), HS(36, 150, 0.08, 0.65, 0.9), HS(200, 110, 0.0, 0.30, 0.8)] // clang that rings on
        case "ramp": return ramp(0, 180, 0.35, 0.85, 0.10, 0.35, 30) + [HS(190, 45, 0.55, 0.20, 0.4)]         // rising effort uphill
        case "driveway": return (0..<5).map { (i: Int) -> HStep in HS(Double(i * 30), 16, 0.45, 0.65, 0.8) }                  // coarse grit, fewer ticks than gravel
        case "footpath": return [HS(0, 28, 0.50, 0.70, 0.75), HS(34, 16, 0.10, 0.35, 0.95), HS(85, 20, 0.25, 0.30, 0.7)] // slab, joint tick, slab
        case "kerb": return [HS(0, 38, 0.75, 0.80, 0.85), HS(50, 80, 0.25, 0.15, 0.3), HS(145, 45, 0.55, 0.50, 0.7)]   // edge, drop, landing
        case "asphalt": return (0..<6).map { (i: Int) -> HStep in HS(Double(i * 24), 15, 0.55, 0.55 + 0.08 * Double((i + n) % 3), 0.8) } // tar-seal grit
        case "puddle": return [HS(0, 30, 0.30, 1.0, 0.9), HS(40, 26, 0.12, 0.70, 0.85), HS(80, 24, 0.25, 0.50, 0.8), HS(130, 60, 0.10, 0.25, 0.6)] // splash and droplets
        case "leaves": return (0..<8).map { (i: Int) -> HStep in HS(Double(i * 26), 18, 0.18, 0.78 + 0.10 * Double((i * 3 + n) % 3), 0.7) } // dry crackle
        case "ice": return [HS(0, 25, 0.20, 1.0, 1.0)] + ramp(30, 150, 0.05, 0.30, 0.85, 0.10, 25) // crack, then skid
        default: return [HS(0, 45, 0.85, 0.60, 0.55), HS(50, 35, 0.20, 0.15, 0.4)]                            // concrete: firm and plain
        }
    }

    /// One footfall: the left foot leans on the left handle, the right foot on the right handle.
    public static func footstep(_ s: String, foot: Int, n: Int) -> [HStep] {
        let (lw, hw) = foot == 0 ? (1.0, 0.55) : (0.55, 1.0)
        // 1.35x: surface patterns were too gentle to tell apart through the handles.
        return surface(s, n).map { HS(Double($0.t), Double($0.d), $0.lo * lw * 1.35, $0.hi * hw * 1.35, $0.sharp) }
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
        // Maunu Kingdom Hall keypad: a sharp key tick, a double buzz for
        // wrong, then gate swing, door latch and alarm disarm resolving.
        case "keypad_prompt": return [HS(0, 35, 0.15, 0.75, 0.95), HS(160, 35, 0.15, 0.75, 0.95)]
        case "keypad_key": return [HS(0, 28, 0.25, 0.9, 1.0), HS(45, 22, 0.05, 0.35, 0.9)]
        case "keypad_clear": return [HS(0, 30, 0.45, 0.45, 0.8), HS(90, 45, 0.25, 0.2, 0.6)]
        case "keypad_cancel": return [HS(0, 45, 0.55, 0.25, 0.6), HS(110, 70, 0.35, 0.1, 0.4)]
        case "keypad_wrong": return [HS(0, 70, 0.85, 0.35, 0.7), HS(130, 70, 0.85, 0.35, 0.7), HS(260, 110, 0.95, 0.5, 0.6)]
        case "maunu_gate_open": return [HS(0, 45, 0.3, 0.9, 0.95), HS(120, 45, 0.35, 0.95, 0.95)] + ramp(260, 900, 0.75, 0.15, 0.35, 0.08, 45) + [HS(1250, 90, 0.85, 0.4, 0.5)]
        case "maunu_door_unlock": return [HS(0, 40, 0.35, 0.9, 0.95), HS(130, 55, 0.7, 0.45, 0.7), HS(280, 80, 0.85, 0.3, 0.5)] + ramp(450, 650, 0.45, 0.08, 0.15, 0.03, 50)
        case "maunu_alarm_disarm": return [HS(0, 40, 0.2, 0.85, 0.95), HS(170, 40, 0.25, 0.9, 0.95), HS(340, 60, 0.35, 0.95, 0.9), HS(520, 180, 0.55, 0.7, 0.6)]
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
        case "stun_me": return (0..<5).map { (i: Int) -> HStep in HS(Double(i * 40), 20, 0.2, 0.8) }
        case "type_change": return [HS(0, 80, 0.4, 0.0), HS(80, 80, 0.0, 0.4), HS(160, 80, 0.4, 0.0), HS(240, 80, 0.0, 0.4)]
        case "item": return [HS(0, 50, 0.3, 0.5), HS(120, 80, 0.4, 0.7)]
        // Kindness Detector: a gentle sweep, a warm found-heartbeat, a soft added tick.
        case "kindness_scan": return ramp(0, 700, 0.05, 0.30, 0.10, 0.55, 50)
        case "kindness_found": return [HS(0, 90, 0.45, 0.25, 0.35), HS(220, 90, 0.45, 0.25, 0.35), HS(440, 220, 0.35, 0.55, 0.45)]
        case "kindness_added": return [HS(0, 55, 0.25, 0.65, 0.7), HS(150, 130, 0.35, 0.45, 0.5)]
        case "badge": return [HS(0, 100, 0.6, 0.6), HS(200, 100, 0.7, 0.7), HS(400, 400, 0.9, 1.0)]
        case "water": return (0..<8).map { (i: Int) -> HStep in HS(Double(i * 45), 30, 0.08, 0.25 + 0.1 * Double(i % 2)) }
        case "scrub": return (0..<6).map { (i: Int) -> HStep in HS(Double(i * 70), 50, 0.25, 0.15) }
        case "towel": return ramp(0, 500, 0.2, 0.05, 0.1, 0.02, 50)
        case "flush": return ramp(0, 900, 0.5, 0.05, 0.4, 0.05, 50)
        case "brush": return (0..<10).map { (i: Int) -> HStep in HS(Double(i * 50), 30, 0.05, 0.4) }
        case "pat": return [HS(0, 80, 0.3, 0.05), HS(250, 80, 0.3, 0.05)]
        case "eat": return [HS(0, 40, 0.3, 0.2), HS(200, 40, 0.3, 0.2), HS(400, 40, 0.3, 0.2)]
        case "sleep": return ramp(0, 1500, 0.3, 0.0, 0.0, 0.0, 100)
        case "travel": return ramp(0, 1500, 0.1, 0.4, 0.05, 0.1, 50) + ramp(1500, 1500, 0.4, 0.05, 0.1, 0.0, 50)
        // Realified travel: the vehicle moving under you. Road rumble is
        // low and uneven, a bump is a lift and a landing, a speedbump is
        // slower and bigger, rails click in pairs, waves roll, and
        // turbulence shakes both handles at once.
        case "travel_road": return ramp(0, 900, 0.28, 0.42, 0.10, 0.18, 45) + [HS(420, 45, 0.55, 0.30, 0.5)] + ramp(900, 700, 0.42, 0.25, 0.18, 0.08, 45)
        case "travel_bump": return ramp(0, 180, 0.25, 0.75, 0.10, 0.35, 30) + [HS(190, 70, 0.95, 0.55, 0.55)] + ramp(280, 260, 0.55, 0.15, 0.25, 0.05, 40)
        case "travel_speedbump": return ramp(0, 420, 0.20, 0.85, 0.05, 0.30, 35) + [HS(440, 110, 1.0, 0.45, 0.4)] + ramp(580, 420, 0.80, 0.18, 0.30, 0.05, 35) + [HS(1030, 80, 0.85, 0.40, 0.5)]
        case "travel_bus": return ramp(0, 1200, 0.15, 0.55, 0.05, 0.20, 60) + ramp(1200, 900, 0.55, 0.35, 0.20, 0.12, 60)
        case "travel_car": return [HS(0, 60, 0.45, 0.65, 0.7), HS(180, 50, 0.35, 0.45, 0.6)] + ramp(320, 900, 0.12, 0.45, 0.05, 0.18, 50)
        case "travel_train": return ramp(0, 700, 0.20, 0.55, 0.15, 0.40, 50) + (0..<6).map { (i: Int) -> HStep in HS(750 + Double(i * 190), 45, 0.45, 0.70, 0.8) }
        case "travel_rails": return (0..<8).map { (i: Int) -> HStep in HS(Double(i * 210), 42, i % 2 == 0 ? 0.55 : 0.35, i % 2 == 0 ? 0.75 : 0.55, 0.85) }
        case "travel_ferry": return ramp(0, 1100, 0.18, 0.55, 0.05, 0.18, 70) + ramp(1100, 1100, 0.55, 0.20, 0.18, 0.05, 70)
        case "travel_waves": return ramp(0, 800, 0.15, 0.70, 0.05, 0.25, 60) + [HS(830, 90, 0.80, 0.40, 0.35)] + ramp(950, 800, 0.65, 0.15, 0.25, 0.05, 60)
        case "travel_flight": return ramp(0, 1400, 0.22, 0.38, 0.10, 0.20, 70)
        case "travel_takeoff": return ramp(0, 900, 0.20, 0.95, 0.10, 0.55, 45) + ramp(900, 700, 0.95, 0.35, 0.55, 0.20, 50)
        case "travel_turbulence": return [HS(0, 80, 0.75, 0.65, 0.6), HS(150, 60, 0.45, 0.85, 0.7), HS(300, 90, 0.90, 0.55, 0.6), HS(470, 60, 0.55, 0.80, 0.7), HS(620, 110, 0.80, 0.70, 0.55)]
        case "travel_landing": return [HS(0, 90, 1.0, 0.70, 0.6)] + ramp(120, 800, 0.75, 0.20, 0.45, 0.08, 50)
        case "travel_stop": return ramp(0, 700, 0.55, 0.12, 0.25, 0.05, 50) + [HS(760, 70, 0.50, 0.35, 0.5)]
        case "near": return [HS(0, 30, 0.0, 0.3, 0.9)]
        // Advanced-haptics showcase: transient rain sweeping left to right,
        // a rolling wave through both handles, then a deep heartbeat. Short
        // sharp steps render as transients, long ones as shaped bodies.
        case "advanced_rain": return (0..<16).map { i in
            let f = Double(i) / 15
            return HS(Double(i * 55), 18, 0.9 * (1 - f), 0.9 * f, 0.95)
        }
        case "advanced_wave": return ramp(0, 500, 0.05, 1.0, 1.0, 0.05, 25) + ramp(500, 500, 1.0, 0.05, 0.05, 1.0, 25)
        case "advanced_heart": return [HS(0, 90, 1.0, 0.25, 0.2), HS(150, 70, 0.75, 0.15, 0.2),
                                       HS(520, 90, 1.0, 0.25, 0.2), HS(670, 70, 0.75, 0.15, 0.2),
                                       HS(1040, 220, 1.0, 0.6, 0.35)]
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
        case "optislim_shake": return (0..<10).map { (i: Int) -> HStep in HS(Double(i * 70), 38, i % 2 == 0 ? 0.55 : 0.2, i % 2 == 0 ? 0.2 : 0.55, 0.8) }
        case "optislim_teleporter": return ramp(0, 700, 0.05, 0.75, 0.75, 0.05, 35) + [HS(760, 90, 0.9, 0.9), HS(900, 180, 0.45, 0.45)]
        case "optislim_grimace": return [HS(0, 90, 0.75, 0.25), HS(130, 90, 0.25, 0.75), HS(260, 120, 0.8, 0.3), HS(430, 160, 0.35, 0.65)]
        case "optislim_happy": return [HS(0, 60, 0.25, 0.55), HS(140, 60, 0.4, 0.7), HS(280, 180, 0.55, 0.85)]
        case "scales_step_on": return [HS(0, 150, 0.5, 0.5), HS(200, 100, 0.4, 0.4)]
        case "scales_done": return [HS(0, 120, 0.7, 0.8), HS(180, 120, 0.7, 0.8)]
        case "albatross_wingbeat": return ramp(0, 900, 0.1, 0.85, 0.85, 0.1, 60)
        case "albatross_wind": return ramp(0, 1200, 0.25, 0.45, 0.45, 0.25, 80)
        case "albatross_bank": return ramp(0, 1000, 0.8, 0.15, 0.15, 0.8, 70)
        case "albatross_land": return [HS(0, 120, 0.6, 0.6), HS(200, 220, 0.85, 0.85), HS(480, 160, 0.4, 0.4)]
        default: return extra[name] ?? [HS(0, 40, 0.3, 0.3)]
        }
    }

    public static let patternNames = ["bump", "door", "encounter", "legend", "hit_foe", "hit_foe_big", "hit_me", "hit_me_big", "faint_foe", "faint_me",
                                      "pod_throw", "shake_left", "shake_right", "caught", "breakout", "level_up", "evolve", "heal", "stun_me",
                                      "type_change", "item", "badge", "water", "scrub", "towel", "flush", "brush", "pat", "eat", "sleep", "travel", "near", "grass_rustle", "speed_bump", "metal_step", "ramp", "corner", "driveway", "street", "kerb", "trade",
                                      "encourage", "gift_open", "touch_id", "ipad_wrong", "asb_transfer", "detector_ping", "item_found", "bp_cuff", "sensor_stick", "bladder_scan", "advanced_rain", "advanced_wave", "advanced_heart",
                                      "keypad_prompt", "keypad_key", "keypad_clear", "keypad_cancel", "keypad_wrong", "maunu_gate_open", "maunu_door_unlock", "maunu_alarm_disarm",
                                      "travel_road", "travel_bump", "travel_speedbump", "travel_bus", "travel_car", "travel_train", "travel_rails",
                                      "travel_ferry", "travel_waves", "travel_flight", "travel_takeoff", "travel_turbulence", "travel_landing", "travel_stop",
                                      "optislim_shake", "optislim_teleporter", "optislim_grimace", "optislim_happy",
                                      "scales_step_on", "scales_done", "albatross_wingbeat", "albatross_wind", "albatross_bank", "albatross_land"]
}

/// DualSense patterns for using a service, by building kind and stage.
/// Left handle is the weighty/deep side, right handle the sharp/detail
/// side. Stage intensity rises from check-in to the main service, then
/// eases for finishing up; Charlie's Settings intensity scales the lot.
public enum ServiceHaptics {
    public static func stageFactor(_ stage: Int) -> Double {
        [0.55, 0.75, 1.0, 0.9, 0.65][min(4, max(0, stage))]
    }
    public static func pattern(kind: BuildingKind, stage: Int, intensity: Double = 1.0) -> [HStep] {
        let f = stageFactor(stage) * min(1.5, max(0.0, intensity))
        func scaled(_ steps: [HStep]) -> [HStep] {
            steps.map { HS(Double($0.t), Double($0.d), $0.lo * f, $0.hi * f, $0.sharp) }
        }
        switch kind {
        case .massage:
            // Slow deep waves rolling left to right, like hands and pressure.
            return scaled(ramp(0, 700, 0.15, 0.95, 0.05, 0.35, 50) + ramp(700, 700, 0.95, 0.2, 0.35, 0.75, 50) + ramp(1400, 600, 0.2, 0.65, 0.75, 0.15, 50))
        case .hair:
            // Scissor snips in pairs on the right, dryer wash underneath left.
            var steps = ramp(0, 1400, 0.28, 0.18, 0.04, 0.04, 70)
            for i in 0..<6 { steps += [HS(Double(i * 230), 22, 0.05, 0.95, 1.0), HS(Double(i * 230 + 70), 20, 0.05, 0.8, 1.0)] }
            return scaled(steps)
        case .dental:
            // Chair settling, then short drill bursts with rests.
            var steps = ramp(0, 450, 0.2, 0.55, 0.05, 0.15, 50)
            for i in 0..<4 { steps += ramp(550 + Double(i * 360), 180, 0.08, 0.08, 0.75, 0.45, 20) }
            return scaled(steps)
        case .hospital, .doctor, .health:
            // Monitor beeps, a cuff squeeze in the middle, calm finish.
            return scaled([HS(0, 45, 0.08, 0.75, 0.9), HS(420, 45, 0.08, 0.75, 0.9)] + ramp(700, 650, 0.15, 0.8, 0.02, 0.02, 50) + [HS(1450, 60, 0.1, 0.85, 0.9), HS(1850, 180, 0.35, 0.35, 0.4)])
        case .cafe, .pub:
            // Steam hiss ticks and cup/glass clinks alternating handles.
            var steps: [HStep] = []
            for i in 0..<10 { steps.append(HS(Double(i * 130), 28, i % 2 == 0 ? 0.18 : 0.05, i % 2 == 0 ? 0.35 : 0.8, 0.9)) }
            steps += [HS(350, 35, 0.1, 1.0, 1.0), HS(900, 35, 1.0, 0.1, 1.0)]
            return scaled(steps)
        case .sports:
            // Ball bounces deep left, whistle trill sharp right, counted reps.
            return scaled([HS(0, 70, 1.0, 0.2, 0.35), HS(300, 60, 0.85, 0.15, 0.35), HS(600, 55, 0.7, 0.1, 0.35)] + (0..<8).map { (i: Int) -> HStep in HS(900 + Double(i * 55), 25, 0.05, 0.85, 0.95) })
        case .library, .museum, .books:
            // Page turns: soft sweeps crossing the handles.
            return scaled(ramp(0, 500, 0.05, 0.45, 0.55, 0.08, 40) + ramp(650, 500, 0.45, 0.08, 0.08, 0.5, 40) + [HS(1300, 120, 0.25, 0.25, 0.3)])
        case .pharmacy:
            // Bottle rattle: many tiny sharp ticks, label printer at the end.
            return scaled((0..<14).map { (i: Int) -> HStep in HS(Double(i * 75), 18, 0.12, 0.65 + 0.08 * Double(i % 3), 0.95) } + ramp(1150, 350, 0.3, 0.1, 0.45, 0.15, 35))
        case .vet, .pet:
            // Collar tags, then gentle pats.
            return scaled((0..<6).map { (i: Int) -> HStep in HS(Double(i * 110), 24, 0.15, 0.8, 0.95) } + [HS(850, 110, 0.55, 0.1, 0.2), HS(1150, 110, 0.55, 0.1, 0.2), HS(1450, 180, 0.4, 0.25, 0.25)])
        case .theatre, .hall, .worship, .marae, .school, .kindy:
            // Curtain/applause wash, bell-like resolving pulses.
            return scaled(ramp(0, 800, 0.1, 0.45, 0.45, 0.1, 45) + [HS(900, 90, 0.7, 0.7, 0.6), HS(1150, 90, 0.55, 0.8, 0.65), HS(1400, 300, 0.45, 0.9, 0.7)])
        case .tech, .bank, .civic, .office:
            // Keyboard taps, scanner beep, printer hum.
            var steps = (0..<12).map { (i: Int) -> HStep in HS(Double(i * 95), 20, i % 2 == 0 ? 0.35 : 0.08, i % 2 == 0 ? 0.55 : 0.85, 0.95) }
            steps += [HS(1250, 55, 0.1, 1.0, 1.0)] + ramp(1400, 450, 0.35, 0.08, 0.2, 0.05, 45)
            return scaled(steps)
        case .workshop:
            // Tool taps and drill bursts, weighty left.
            var steps: [HStep] = [HS(0, 55, 0.95, 0.35, 0.6), HS(180, 50, 0.8, 0.3, 0.6), HS(360, 55, 0.9, 0.4, 0.65)]
            steps += ramp(600, 500, 0.55, 0.3, 0.75, 0.4, 25)
            steps += [HS(1250, 90, 1.0, 0.5, 0.55)]
            return scaled(steps)
        case .house, .lodging:
            // Kettle rising, cup set down, bed-soft finish.
            return scaled(ramp(0, 900, 0.08, 0.35, 0.25, 0.7, 60) + [HS(1000, 40, 0.45, 0.85, 0.9)] + ramp(1150, 600, 0.45, 0.08, 0.1, 0.02, 60))
        case .park, .landmark:
            // Bird chirps right, leaves/breeze rolling left.
            var steps = ramp(0, 1500, 0.08, 0.4, 0.05, 0.05, 75)
            for i in 0..<5 { steps.append(HS(150 + Double(i * 280), 30, 0.03, 0.75, 0.95)) }
            return scaled(steps)
        case .big, .clothes, .shop, .food, .dairy:
            // Basket bumps, scanner beeps, till drawer thump.
            return scaled([HS(0, 60, 0.65, 0.25, 0.45), HS(300, 45, 0.1, 0.9, 0.95), HS(600, 45, 0.1, 0.9, 0.95), HS(900, 45, 0.1, 1.0, 1.0), HS(1200, 160, 0.95, 0.45, 0.5), HS(1500, 70, 0.2, 0.8, 0.85)])
        }
    }
    public static func donePattern(kind: BuildingKind, intensity: Double = 1.0) -> [HStep] {
        let base = pattern(kind: kind, stage: 4, intensity: intensity)
        let f = min(1.5, max(0.0, intensity))
        return base + [HS(2100, 90, 0.45 * f, 0.75 * f, 0.7), HS(2350, 260, 0.55 * f, 0.95 * f, 0.75)]
    }
    /// Adaptive-trigger feel while a service runs.
    public static func triggerKind(_ kind: BuildingKind) -> String {
        switch kind {
        case .massage, .house, .lodging: return "service_massage"
        case .hair, .dental, .workshop: return "service_detail"
        case .sports: return "service_gym"
        case .cafe, .pub, .pharmacy, .tech: return "service_buzz"
        default: return "service_calm"
        }
    }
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
        case "battle": return (.slope(start: 0.1, end: 0.9, from: 0.35 + 0.25 * s, to: 0.75 + 0.25 * s),
                               .slope(start: 0.1, end: 0.9, from: 0.45 + 0.25 * s, to: 0.85 + 0.15 * s))
        case "pod": return (.resistance(0.4), .weapon(start: 0.25, end: 0.7, strength: 0.75 + 0.25 * s))
        case "struggle": return (.vibration(amplitude: 0.85, frequency: 0.45), .vibration(amplitude: 1.0, frequency: 0.6))
        case "mud": return (.resistance(0.65 * s + 0.3), .resistance(0.65 * s + 0.3))
        case "snow": return (.slope(start: 0.1, end: 0.85, from: 0.2, to: 0.7 * s + 0.25),
                             .slope(start: 0.1, end: 0.85, from: 0.2, to: 0.7 * s + 0.25))
        case "tallgrass": return (.vibration(amplitude: 0.5, frequency: 0.25), .vibration(amplitude: 0.5, frequency: 0.25))
        case "gravel": return (.vibration(amplitude: 0.65, frequency: 0.8), .vibration(amplitude: 0.65, frequency: 0.8))
        case "sand": return (.resistance(0.5 * s + 0.25), .resistance(0.5 * s + 0.25))
        case "water": return (.vibration(amplitude: 0.45, frequency: 0.18), .vibration(amplitude: 0.45, frequency: 0.18))
        case "ramp": return (.slope(start: 0.1, end: 0.95, from: 0.25, to: 0.8 * s + 0.2),
                             .slope(start: 0.1, end: 0.95, from: 0.25, to: 0.8 * s + 0.2))
        case "kerb": return (.weapon(start: 0.15, end: 0.45, strength: 0.85), .weapon(start: 0.15, end: 0.45, strength: 0.85))
        case "service_massage": return (.resistance(0.55 * s + 0.25), .resistance(0.55 * s + 0.25))
        case "service_detail": return (.vibration(amplitude: 0.55, frequency: 0.75), .vibration(amplitude: 0.7, frequency: 0.9))
        case "service_gym": return (.slope(start: 0.1, end: 0.9, from: 0.3, to: 0.8 * s + 0.2), .slope(start: 0.1, end: 0.9, from: 0.3, to: 0.8 * s + 0.2))
        case "service_buzz": return (.vibration(amplitude: 0.4, frequency: 0.55), .vibration(amplitude: 0.5, frequency: 0.65))
        case "service_calm": return (.resistance(0.4), .resistance(0.4))
        // Exploring: a gentle constant resistance, so squeezing L2/R2 always feels PS5-like,
        // and surface/battle profiles are an obvious change from it rather than from nothing.
        default: return (.resistance(0.35), .resistance(0.35))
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
