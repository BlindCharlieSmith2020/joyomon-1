// SPDX-License-Identifier: GPL-2.0-or-later
// Input: one key model for everything. The Bluetooth keyboard, the DualSense and touch gestures are all turned
// into the same key events, so every screen behaves the same whichever you use.
import Foundation

public struct KeyEvent: Hashable {
    public enum K: Hashable {
        case up, down, left, right, enter, space, escape, backspace, home, end, f1, ctrl, pageUp, pageDown
        case char(Character)
        /// Touch: say the current item or message again.
        case speakCurrent
    }
    public let k: K
    public let shift: Bool
    public init(_ k: K, shift: Bool = false) { self.k = k; self.shift = shift }
    public static func ch(_ c: Character, shift: Bool = false) -> KeyEvent { KeyEvent(.char(Character(c.lowercased())), shift: shift) }
}

public enum InputContext: String {
    case menu, explore, dialog, narrate, battle
}

/// DualSense or any extended gamepad state to key events. Names: a=Cross, b=Circle, x=Square, y=Triangle,
/// back=Create, start=Options.
public final class PadMapper {
    static let dead = 0.5
    static let dirKeys: [String: KeyEvent.K] = ["up": .up, "down": .down, "left": .left, "right": .right]
    public static let padKeys: [InputContext: [String: KeyEvent]] = [
        .explore: ["a": KeyEvent(.enter), "b": .ch("l"), "x": .ch("v"), "y": .ch("o"), "l1": .ch("["), "r1": .ch("]"),
                   "l2": .ch("c"), "r2": .ch("t"), "l3": .ch("g"), "r3": .ch("r"), "touchpad": .ch("n"),
                   "turnleft": .ch(","), "turnright": .ch("."),
                   "start": KeyEvent(.escape), "back": KeyEvent(.f1)],
        .menu: ["a": KeyEvent(.enter), "b": KeyEvent(.escape), "x": .ch("i"), "y": KeyEvent(.speakCurrent), "l1": KeyEvent(.pageUp), "r1": KeyEvent(.pageDown),
                "r3": .ch("r"), "touchpad": .ch("n"), "start": KeyEvent(.escape), "back": KeyEvent(.f1)],
        .battle: ["a": KeyEvent(.enter), "b": KeyEvent(.escape), "x": .ch("i"), "y": .ch("h"), "l1": KeyEvent(.pageUp), "r1": KeyEvent(.pageDown),
                  "r2": .ch("p"), "r3": .ch("r"), "touchpad": .ch("i"), "start": KeyEvent(.escape), "back": KeyEvent(.f1)],
        .dialog: ["a": KeyEvent(.enter), "b": KeyEvent(.enter), "x": .ch("r"), "r3": .ch("r"), "start": KeyEvent(.escape), "back": KeyEvent(.f1)],
        .narrate: ["a": KeyEvent(.enter), "b": KeyEvent(.enter), "x": .ch("r"), "back": KeyEvent(.f1)],
    ]

    var held: [String: KeyEvent] = [:]
    var since: [String: Double] = [:]
    var lastRep: [String: Double] = [:]
    public init() {}

    public func virtual(_ buttons: Set<String>, _ axes: [String: Double]) -> Set<String> {
        var v = buttons
        let lx = axes["lx"] ?? 0, ly = axes["ly"] ?? 0
        if max(abs(lx), abs(ly)) > Self.dead {
            if abs(lx) >= abs(ly) { v.insert(lx > 0 ? "right" : "left") } else { v.insert(ly > 0 ? "down" : "up") }
        }
        // Right stick left/right: turn in place, distinct from walking.
        let rx = axes["rx"] ?? 0
        if rx < -Self.dead { v.insert("turnleft") } else if rx > Self.dead { v.insert("turnright") }
        if (axes["l2"] ?? 0) > Self.dead { v.insert("l2") }
        if (axes["r2"] ?? 0) > Self.dead { v.insert("r2") }
        return v
    }

    func keyFor(_ ctx: InputContext, _ name: String) -> KeyEvent? {
        if let d = Self.dirKeys[name] { return KeyEvent(d) }
        return (Self.padKeys[ctx] ?? Self.padKeys[.menu]!)[name]
    }

    public func update(now: Double, ctx: InputContext, buttons: Set<String>, axes: [String: Double]) -> [(Bool, KeyEvent)] {
        let cur = virtual(buttons, axes)
        var out = [(Bool, KeyEvent)]()
        for name in Set(held.keys).subtracting(cur).sorted() {
            out.append((false, held.removeValue(forKey: name)!))
            since[name] = nil
        }
        for name in cur.subtracting(Set(held.keys)).sorted() {
            if let key = keyFor(ctx, name) {
                held[name] = key
                since[name] = now
                lastRep[name] = now
                out.append((true, key))
            }
        }
        if ctx != .explore {
            for (name, key) in held.sorted(by: { $0.key < $1.key }) where Self.dirKeys[name] != nil {
                if now - (since[name] ?? now) > 0.45 && now - (lastRep[name] ?? now) > 0.14 {
                    lastRep[name] = now
                    out.append((true, key))
                }
            }
        }
        return out
    }

    public func releaseAll() -> [(Bool, KeyEvent)] {
        let out = held.sorted { $0.key < $1.key }.map { (false, $0.value) }
        held = [:]; since = [:]
        return out
    }
}

public enum Gesture: Equatable {
    public enum Dir: String { case up, down, left, right }
    case swipe(Dir, fingers: Int)
    case swipeEnded(Dir, fingers: Int)
    case tap(fingers: Int, count: Int)
    case longPress(fingers: Int)
}

public enum TouchMode: Equatable { case gestures }

public enum GestureMapper {
    static let arrow: [Gesture.Dir: KeyEvent.K] = [.up: .up, .down: .down, .left: .left, .right: .right]

    public static func keys(for g: Gesture, ctx: InputContext) -> [(Bool, KeyEvent)] {
        func press(_ k: KeyEvent) -> [(Bool, KeyEvent)] { [(true, k), (false, k)] }
        switch g {
        case .longPress(let f) where f >= 2: return press(KeyEvent(.escape))
        case .tap(3, 2): return press(KeyEvent(.f1))
        case .tap(4, _): return press(KeyEvent(.ctrl))
        default: break
        }
        switch ctx {
        case .explore:
            switch g {
            case .swipe(let d, 1): return [(true, KeyEvent(arrow[d]!))]
            case .swipeEnded(let d, 1): return [(false, KeyEvent(arrow[d]!))]
            case .tap(1, 2): return press(KeyEvent(.enter))
            case .tap(1, 1): return press(KeyEvent(.speakCurrent))
            case .tap(2, 1): return press(.ch("v"))
            case .tap(2, 2): return press(.ch("g"))
            case .swipe(.left, 2): return press(.ch("["))
            case .swipe(.right, 2): return press(.ch("]"))
            case .swipe(.up, 2): return press(.ch("o"))
            case .swipe(.down, 2): return press(.ch("l"))
            case .tap(3, 1): return press(.ch("c"))
            case .swipe(.up, 3): return press(.ch("t"))
            case .swipe(.down, 3): return press(.ch("n"))
            case .swipe(.left, 3): return press(.ch("r", shift: true))
            case .swipe(.right, 3): return press(.ch("r"))
            default: return []
            }
        case .menu, .battle:
            switch g {
            case .swipe(let d, 1): return press(KeyEvent(arrow[d]!))
            case .tap(1, 2): return press(KeyEvent(.enter))
            case .tap(1, 1): return press(KeyEvent(.speakCurrent))
            case .tap(2, 1): return press(.ch("i"))
            case .tap(2, 2): return press(.ch("h"))
            case .swipe(.left, 3): return press(.ch("r", shift: true))
            case .swipe(.right, 3): return press(.ch("r"))
            default: return []
            }
        case .dialog, .narrate:
            switch g {
            case .tap(1, 2), .swipe(.right, 1), .swipe(.down, 1): return press(KeyEvent(.enter))
            case .tap(1, 1), .swipe(.left, 1), .swipe(.up, 1): return press(KeyEvent(.speakCurrent))
            default: return []
            }
        }
    }
}
