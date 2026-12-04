// SPDX-License-Identifier: GPL-2.0-or-later
// Small shared pieces: grid points, directions, a seedable random generator and text helpers.
import Foundation

public struct P: Hashable, Codable {
    public var x: Int
    public var y: Int
    public init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
    public static func + (a: P, b: P) -> P { P(a.x + b.x, a.y + b.y) }
    public static func - (a: P, b: P) -> P { P(a.x - b.x, a.y - b.y) }
}

public enum Dir: String, Codable, CaseIterable {
    case north, east, south, west
    public var delta: P {
        switch self { case .north: return P(0, -1); case .south: return P(0, 1); case .east: return P(1, 0); case .west: return P(-1, 0) }
    }
    public var left: Dir { switch self { case .north: return .west; case .west: return .south; case .south: return .east; case .east: return .north } }
    public var right: Dir { switch self { case .north: return .east; case .east: return .south; case .south: return .west; case .west: return .north } }
}

/// SplitMix64: small, fast and the same on every platform, so battles and tests are repeatable.
public struct RNG: Codable {
    public var state: UInt64
    public init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    public mutating func next() -> UInt64 {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    /// 0 ..< 1
    public mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
    public mutating func int(_ lo: Int, _ hi: Int) -> Int { lo + Int(next() % UInt64(max(1, hi - lo + 1))) }
    public mutating func chance(_ p: Double) -> Bool { unit() < p }
    public mutating func pick<T>(_ a: [T]) -> T { a[int(0, a.count - 1)] }
    public mutating func weighted(_ w: [Double]) -> Int {
        let total = w.reduce(0, +)
        var r = unit() * total
        for (i, v) in w.enumerated() { r -= v; if r < 0 { return i } }
        return w.count - 1
    }
}

/// "3 north and 2 east", "right here".
public func describeOffset(_ d: P) -> String {
    var parts = [String]()
    if d.y < 0 { parts.append("\(-d.y) north") } else if d.y > 0 { parts.append("\(d.y) south") }
    if d.x > 0 { parts.append("\(d.x) east") } else if d.x < 0 { parts.append("\(-d.x) west") }
    return parts.isEmpty ? "right here" : parts.joined(separator: " and ")
}

public func plural(_ n: Int, _ one: String, _ many: String? = nil) -> String { "\(n) \(n == 1 ? one : (many ?? one + "s"))" }

public func joinAnd(_ a: [String]) -> String {
    if a.count <= 1 { return a.first ?? "" }
    return a.dropLast().joined(separator: ", ") + " and " + a.last!
}

public func clampInt(_ v: Int, _ lo: Int, _ hi: Int) -> Int { max(lo, min(hi, v)) }
public func clampD(_ v: Double, _ lo: Double = 0, _ hi: Double = 100) -> Double { max(lo, min(hi, v)) }
