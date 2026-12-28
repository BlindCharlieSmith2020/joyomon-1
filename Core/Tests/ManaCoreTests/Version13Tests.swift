// SPDX-License-Identifier: GPL-2.0-or-later
// 1.3.0: every shop and building enterable, Kamo Road and Tikipunga, Hilltop (Taupō), Bulls and Manurewa.
import XCTest
@testable import ManaCore

final class Version13Tests: XCTestCase {
    func newGame() -> Driver {
        let d = Driver()
        d.app.d.started = true
        d.app.d.name = "Charlie"
        var r = RNG(seed: 3)
        d.app.d.team = [Creature(species: "tui", level: 20, rng: &r)]
        d.host.useFallbackText = false
        return d
    }

    func walkable(_ m: GameMap, _ p: P) -> Bool {
        guard p.x >= 0, p.y >= 0, p.x < m.width, p.y < m.height else { return false }
        let t = m.tile(p)
        if m.npcPositions.values.contains(p) { return false }
        return !GameMap.solid.contains(t) || t.isNumber
    }

    /// Squares you can reach on foot from a start square (doors are entered, not walked through).
    func reach(_ m: GameMap, from s: P) -> Set<P> {
        var seen: Set<P> = [s], todo = [s]
        while let p = todo.popLast() {
            for d in Dir.allCases {
                let q = p + d.delta
                if seen.contains(q) || !walkable(m, q) { continue }
                let t = m.tile(q)
                if t == "D" || t == "E" { continue }
                seen.insert(q); todo.append(q)
            }
        }
        return seen
    }

    func testEveryEntranceLeadsInAndTheWayOutComesBack() {
        var count = 0
        for (id, m) in World.maps where !m.entrances.isEmpty {
            for (p, e) in m.entrances {
                count += 1
                XCTAssertEqual(m.tile(p), "Y", "\(id) \(p)")
                guard let inside = World.maps[e.to] else { XCTFail("\(id): no map \(e.to)"); continue }
                XCTAssertLessThan(e.index, inside.warpPositions.count, e.to)
                XCTAssertTrue(walkable(m, e.front) || m.tile(e.front) == "b", "\(id): front of \(e.name) is blocked")
                XCTAssertEqual(abs(e.front.x - p.x) + abs(e.front.y - p.y), 1, "\(id) \(e.name)")
                // the door you arrive at leads back out to the square in front of the building
                let back = inside.warps[e.index]
                XCTAssertEqual(back.to, id, e.to)
                XCTAssertEqual(back.at, e.front, e.to)
            }
        }
        XCTAssertGreaterThan(count, 1000)
    }

    func testEveryDoorInsideEveryBuildingIsReachable() {
        var n = 0
        for (id, m) in World.maps where id.contains("_b") && id != RealityPortal.bedroomID && m.streetTown == nil {
            let spots = m.warpPositions
            guard !spots.isEmpty else { XCTFail(id); continue }
            XCTAssertEqual(spots.count, m.warps.count, id)
            // start next to the first door, as warp() does
            let starts = Dir.allCases.map { spots[0] + $0.delta }.filter { walkable(m, $0) && m.tile($0) != "D" && m.tile($0) != "E" }
            guard let s = starts.first else { XCTFail("\(id): nowhere to stand"); continue }
            let r = reach(m, from: s)
            for (i, d) in spots.enumerated() {
                XCTAssertTrue(Dir.allCases.contains { r.contains(d + $0.delta) }, "\(id): door \(i) (\(m.warps[i].name)) can't be reached")
            }
            for (c, p) in m.npcPositions {
                XCTAssertTrue(Dir.allCases.contains { r.contains(p + $0.delta) } || Dir.allCases.contains { r.contains(p + $0.delta + $0.delta) }, "\(id): can't reach person \(c)")
            }
            n += 1
        }
        XCTAssertGreaterThan(n, 1000)
    }

    func testWalkingInAndOutOfARealShop() {
        let d = newGame()
        let app = d.app
        app.enterWorld()
        let m = World.map("tikipunga")
        let (p, e) = m.entrances.first { $0.value.to == "tikipunga_b1" }!
        app.d.map = "tikipunga"; app.pos = e.front
        let dir = Dir.allCases.first { e.front + $0.delta == p }!
        XCTAssertTrue(app.tryStep(dir))
        d.settle()
        XCTAssertEqual(app.d.map, "tikipunga_b1")
        XCTAssertTrue(d.host.spoken.last?.contains("Blind Low Vision NZ") ?? false)
        // walk back out the way you came
        let out = World.map("tikipunga_b1").warpPositions[e.index]
        let stand = Dir.allCases.map { out + $0.delta }.first { app.currentMap.tile($0) == "." }!
        app.pos = stand
        XCTAssertTrue(app.tryStep(Dir.allCases.first { stand + $0.delta == out }!))
        XCTAssertEqual(app.d.map, "tikipunga")
        XCTAssertEqual(app.pos, e.front)
    }

    func testOrbitReaderGiftFromBlindLowVisionNZ() {
        let d = newGame()
        d.app.enterWorld()
        let m = World.map("tikipunga_b1")
        for c in m.npcPositions.keys.sorted() { XCTAssertTrue(d.talkTo("tikipunga_b1", c)) }
        XCTAssertEqual(d.app.d.count("orbit_reader_40"), 1)
        XCTAssertTrue(d.app.d.flags.contains("orbit_reader_gift"))
        XCTAssertTrue(d.host.spoken.joined(separator: " ").contains("Orbit Reader 40"))
        for c in m.npcPositions.keys.sorted() { _ = d.talkTo("tikipunga_b1", c) }
        XCTAssertEqual(d.app.d.count("orbit_reader_40"), 1, "only one gift")
        XCTAssertTrue(Items.get("orbit_reader_40").desc.contains("6,000") || Items.get("orbit_reader_40").desc.contains("six thousand"))
        d.app.orbitReader()
        XCTAssertTrue(d.host.spoken.last?.contains("forty cells") ?? false)
    }

    func acts(_ a: [Act]) -> [Act] {
        var out = [Act]()
        for x in a {
            out.append(x)
            if case .ifFlag(_, let p, let q) = x { out += acts(p) + acts(q) }
            if case .choice(_, let opts) = x { for o in opts { out += acts(o.1) } }
        }
        return out
    }

    func testForgetMeNotDayCentre() {
        let drive = World.map("tikipunga_b2")
        XCTAssertTrue(drive.notes.contains { $0.text.contains("Speed bump") && $0.haptic == "speed_bump" })
        let centre = World.map("tikipunga_b2_centre")
        let all = centre.npcs.values.flatMap { $0.talks.flatMap { acts($0.acts) } }
        let labels = all.compactMap { a -> [String]? in if case .choice(_, let o) = a { return o.map { $0.0.lowercased() } }; return nil }.flatMap { $0 }
        for k in ["morning tea", "bowls", "lunch", "swing"] { XCTAssertTrue(labels.contains { $0.contains(k) }, k) }
        let d = newGame()
        d.app.enterWorld()
        for c in centre.npcPositions.keys.sorted() { _ = d.talkTo("tikipunga_b2_centre", c) }
        XCTAssertTrue(d.app.d.flags.contains("met_forget_me_not"))
    }

    func testSchoolsHostelAndCBlock() {
        func named(_ s: String) -> [GameMap] { World.maps.values.filter { $0.name.contains(s) } }
        XCTAssertEqual(named("Tahara Primary").filter { $0.name.hasPrefix("Room ") }.count, 12)
        XCTAssertEqual(named("Clifton School").filter { $0.name.hasPrefix("Room ") }.count, 6)
        XCTAssertTrue(named("Rātana office, 31B Arthur Crescent").count == 1)
        let c3 = named("C3, the visual resource centre")
        XCTAssertEqual(c3.count, 1)
        let ground = named("C block, ground floor")[0], upper = named("C block, first floor")[0]
        XCTAssertTrue(ground.warps.contains { $0.to == upper.id })
        XCTAssertTrue(upper.warps.contains { $0.to == ground.id })
        let hall = named("Manuka hostel hallway")[0]
        XCTAssertTrue(hall.echo)
        XCTAssertEqual(hall.warps.filter { World.map($0.to).name.hasPrefix("Bedroom ") }.count, 15)
        for n in hall.notes { XCTAssertTrue(n.p.y > 0 && n.p.y < hall.height && hall.tile(n.p) == ".", n.text) }
        XCTAssertTrue(named("BLENNZ").count >= 4)
    }

    func testBridgeAndNewTownsAreReachable() {
        let mr = World.map("manurewa")
        let bridge = mr.noteAt.values.filter { $0.text.contains("railway bridge") }
        XCTAssertEqual(bridge.count, 2)
        for b in bridge { XCTAssertEqual(mr.tile(b.p), "b"); XCTAssertFalse(GameMap.solid.contains("b")) }
        XCTAssertTrue(World.map("whau_valley").warps.contains { $0.to == "tikipunga" })
        XCTAssertTrue(World.map("tikipunga").warps.contains { $0.to == "whau_valley" })
        XCTAssertTrue(World.map("taupo").warps.contains { $0.to == "taupo_hilltop" })
        XCTAssertTrue(World.map("taupo_hilltop").warps.contains { $0.to == "taupo" })
        let dr = newGame()
        let app = dr.app
        app.d.unlocked = ["bus"]
        app.d.visited = ["whangarei", "auckland", "rotorua", "tongariro"]
        app.d.map = "auckland_clinic"
        let opts = app.travelOptions().map { "\($0.mode) \($0.town)" }
        XCTAssertTrue(opts.contains("bus manurewa"), "\(opts)")
        app.d.map = "tongariro_clinic"
        XCTAssertTrue(app.travelOptions().contains { $0.town == "bulls" && $0.mode == "bus" })
        app.enterWorld()
        app.travel(GameApp.TravelOption(town: "bulls", mode: "bus", minutes: 240))
        dr.settle()
        XCTAssertEqual(app.d.map, "bulls_clinic")
    }

    func testWhangareiKingdomHall() {
        let kh = World.maps.values.filter { $0.name.contains("1 Armstrong Avenue") }
        XCTAssertEqual(kh.count, 1)
        XCTAssertTrue(World.map("whangarei_city").entrances.values.contains { $0.to == kh[0].id })
        let lines = kh[0].npcs.values.flatMap { $0.talks.flatMap { acts($0.acts) } }.compactMap { a -> String? in if case .say(let s) = a { return s }; if case .line(_, let s) = a { return s }; return nil }
        XCTAssertTrue(lines.joined().contains("Maunu and Onerahi") || (kh[0].intro ?? "").contains("Maunu and Onerahi"))
    }
}
