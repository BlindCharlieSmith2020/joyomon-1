// SPDX-License-Identifier: GPL-2.0-or-later
// The game area. With VoiceOver on it allows direct interaction, so swipes and taps reach the game.
// Gestures: one-finger swipes (keep the finger down to keep walking), swipes with two and three fingers,
// single and double taps with one to four fingers, and a two-finger touch and hold.
import UIKit
import ManaCore

final class GameSurfaceView: UIView {
    var onGesture: ((Gesture) -> Void)?

    private let swipeDistance: CGFloat = 28
    private let doubleTapWindow: TimeInterval = 0.30
    private let longPressTime: TimeInterval = 0.8

    private var active: [UITouch: CGPoint] = [:]
    private var seqStart: TimeInterval = 0
    private var seqFingers = 0
    private var seqStartCentroid = CGPoint.zero
    private var swiped: Gesture.Dir?
    private var swipeFingers = 0
    private var longPressed = false
    private var longTimer: Timer?
    private var pendingTap: (fingers: Int, time: TimeInterval)?
    private var tapTimer: Timer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        isAccessibilityElement = true
        accessibilityLabel = "Game area"
        accessibilityHint = "Direct touch. Swipe to walk or move through menus, double tap to act, two-finger touch and hold for the menu. Three-finger double tap for help."
        accessibilityTraits = [.allowsDirectInteraction]
        backgroundColor = .black
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private func centroid() -> CGPoint {
        let pts = active.keys.map { $0.location(in: self) }
        guard !pts.isEmpty else { return .zero }
        return CGPoint(x: pts.map { $0.x }.reduce(0, +) / CGFloat(pts.count), y: pts.map { $0.y }.reduce(0, +) / CGFloat(pts.count))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if active.isEmpty {
            seqStart = event?.timestamp ?? ProcessInfo.processInfo.systemUptime
            seqFingers = 0
            swiped = nil
            longPressed = false
        }
        for t in touches { active[t] = t.location(in: self) }
        seqFingers = max(seqFingers, active.count)
        seqStartCentroid = centroid()
        longTimer?.invalidate()
        if seqFingers >= 2 && swiped == nil {
            let f = seqFingers
            longTimer = Timer.scheduledTimer(withTimeInterval: longPressTime, repeats: false) { [weak self] _ in
                guard let self = self, self.swiped == nil, !self.active.isEmpty else { return }
                self.longPressed = true
                self.onGesture?(.longPress(fingers: f))
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard swiped == nil, !longPressed, !active.isEmpty else { return }
        let c = centroid()
        let dx = c.x - seqStartCentroid.x, dy = c.y - seqStartCentroid.y
        guard max(abs(dx), abs(dy)) >= swipeDistance else { return }
        let dir: Gesture.Dir = abs(dx) >= abs(dy) ? (dx > 0 ? .right : .left) : (dy > 0 ? .down : .up)
        swiped = dir
        swipeFingers = seqFingers
        longTimer?.invalidate()
        cancelPendingTap(fire: true)
        onGesture?(.swipe(dir, fingers: seqFingers))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { finish(touches, event, cancelled: false) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { finish(touches, event, cancelled: true) }

    private func finish(_ touches: Set<UITouch>, _ event: UIEvent?, cancelled: Bool) {
        for t in touches { active.removeValue(forKey: t) }
        guard active.isEmpty else { return }
        longTimer?.invalidate()
        let now = event?.timestamp ?? ProcessInfo.processInfo.systemUptime
        if let d = swiped {
            onGesture?(.swipeEnded(d, fingers: swipeFingers))
            return
        }
        if longPressed || cancelled || now - seqStart > 0.6 { return }
        let f = seqFingers
        if let p = pendingTap, p.fingers == f, now - p.time <= doubleTapWindow {
            tapTimer?.invalidate()
            pendingTap = nil
            onGesture?(.tap(fingers: f, count: 2))
            return
        }
        cancelPendingTap(fire: true)
        pendingTap = (f, now)
        tapTimer = Timer.scheduledTimer(withTimeInterval: doubleTapWindow, repeats: false) { [weak self] _ in
            self?.cancelPendingTap(fire: true)
        }
    }

    private func cancelPendingTap(fire: Bool) {
        tapTimer?.invalidate()
        if let p = pendingTap {
            pendingTap = nil
            if fire { onGesture?(.tap(fingers: p.fingers, count: 1)) }
        }
    }

    /// Lift everything (used when the app goes to the background).
    func reset() {
        if let d = swiped, !active.isEmpty { onGesture?(.swipeEnded(d, fingers: swipeFingers)) }
        active = [:]
        swiped = nil
        longTimer?.invalidate()
        tapTimer?.invalidate()
        pendingTap = nil
    }

    // A simple picture of the map, for sighted helpers.
    var grid: [[Character]]?
    var player: P?

    override func draw(_ rect: CGRect) {
        guard let g = grid, !g.isEmpty, let ctx = UIGraphicsGetCurrentContext() else { return }
        let h = g.count, w = g[0].count
        let cell = min(bounds.width / CGFloat(w), bounds.height / CGFloat(h))
        let ox = (bounds.width - cell * CGFloat(w)) / 2, oy = (bounds.height - cell * CGFloat(h)) / 2
        for y in 0..<h {
            for x in 0..<g[y].count {
                let c = g[y][x]
                let col: UIColor
                switch c {
                case "#", "^": col = UIColor(white: 0.4, alpha: 1)
                case "T": col = UIColor(red: 0.05, green: 0.35, blue: 0.1, alpha: 1)
                case "\"": col = UIColor(red: 0.2, green: 0.6, blue: 0.2, alpha: 1)
                case ",": col = UIColor(red: 0.12, green: 0.3, blue: 0.12, alpha: 1)
                case "D", "E": col = .systemOrange
                case "~", "w", "f": col = .systemBlue
                case "g": col = .systemRed
                case "*": col = .white
                case "=": col = UIColor(red: 0.8, green: 0.7, blue: 0.45, alpha: 1)
                default: col = c.isNumber ? .systemPink : UIColor(white: 0.15, alpha: 1)
                }
                ctx.setFillColor(col.cgColor)
                ctx.fill(CGRect(x: ox + CGFloat(x) * cell, y: oy + CGFloat(y) * cell, width: cell - 1, height: cell - 1))
            }
        }
        if let p = player {
            ctx.setFillColor(UIColor.systemYellow.cgColor)
            ctx.fillEllipse(in: CGRect(x: ox + CGFloat(p.x) * cell + 2, y: oy + CGFloat(p.y) * cell + 2, width: cell - 4, height: cell - 4))
        }
    }
}
