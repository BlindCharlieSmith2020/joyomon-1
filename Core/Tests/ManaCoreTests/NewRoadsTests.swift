// SPDX-License-Identifier: GPL-2.0-or-later
// Version 1.1: real-street towns, the Raumanga Valley Road walk to 7 Totara Place, trades, the Tour Card and
// save compatibility.
import XCTest
@testable import ManaCore

final class NewRoadsTests: XCTestCase {
    func placeOn(_ mapId: String, _ name: String, street: String, file: StaticString = #file, line: UInt = #line) {
        let m = World.map(mapId)
        guard let st = m.streetTown, let pl = st.places.first(where: { $0.name == name }) else { return XCTFail("\(name) missing", file: file, line: line) }
        XCTAssertEqual(m.tile(pl.p), "Y", file: file, line: line)
        XCTAssertTrue(pl.what.contains(street), "\(pl.what)", file: file, line: line)
        let beside = Dir.allCases.map { pl.p + $0.delta }.contains { st.street(at: $0) == street }
        XCTAssertTrue(beside, "\(name) should front onto \(street)", file: file, line: line)
    }

    func testWhangareiLandmarksAreOnTheirRealStreets() {
        placeOn("whangarei_city", "PAK'nSAVE", street: "Bank Street")
        placeOn("whangarei_city", "NorthAble", street: "John Street")
        placeOn("whangarei_city", "Okara Shopping Centre", street: "Port Road")
        let st = World.map("whangarei_city").streetTown!
        for s in ["Bank Street", "John Street", "Port Road", "Cameron Street", "Vine Street", "Rathbone Street", "Walton Street", "Dent Street"] {
            XCTAssertTrue(st.streets.contains(s), s)
        }
    }

    func testEveryNewTownHasRealStreetsAClinicAndAGuide() {
        for t in NewRoads.tourTowns {
            let m = World.map(t)
            XCTAssertNotNil(m.streetTown, t)
            XCTAssertGreaterThanOrEqual(m.streetTown!.streets.count, 8, t)
            XCTAssertGreaterThanOrEqual(m.streetTown!.places.count, 3, t)
            for suffix in ["_clinic", "_dairy", "_cafe"] { XCTAssertNotNil(World.maps[t + suffix], t + suffix) }
            XCTAssertNotNil(m.npcs["1"], "\(t) guide")
            XCTAssertTrue(Story.towns.contains { $0.id == t })
            // the clinic door is on the street the data says
            let clinic = m.warps.firstIndex { $0.to == "\(t)_clinic" }!
            XCTAssertEqual(World.map("\(t)_clinic").warps[0].to, t)
            XCTAssertEqual(World.map("\(t)_clinic").warps[0].toIndex, clinic)
        }
        XCTAssertTrue(World.map("taupo").streetTown!.streets.contains("Tongariro Street"))
        XCTAssertTrue(World.map("christchurch").streetTown!.streets.contains("Colombo Street"))
        XCTAssertTrue(World.map("nelson").streetTown!.streets.contains("Trafalgar Street"))
        XCTAssertTrue(World.map("taihape").streetTown!.streets.contains("Hautapu Street"))
        XCTAssertTrue(World.map("tauranga").streetTown!.streets.contains("The Strand"))
    }

    func testRaumangaValleyRoadLayout() {
        let m = World.map("raumanga")
        let st = m.streetTown!
        // Seven speed bumps along Raumanga Valley Road.
        let bumps = m.positions(of: ["u"])
        XCTAssertEqual(bumps.count, 7)
        for b in bumps { XCTAssertEqual(st.street(at: b), "Raumanga Valley Road") }
        // Side streets on the left (south) as you walk up the road (west); Totara Place is the last one.
        let row = bumps[0].y
        var left = [(Int, String)]()
        for x in 0..<m.width { if let s = st.street(at: P(x, row + 1)), s != "Otaika Road", s != "Raumanga Valley Road" { left.append((x, s)) } }
        XCTAssertEqual(left.min { $0.0 < $1.0 }?.1, "Totara Place")
        XCTAssertTrue(left.contains { $0.1 == "Limestone Place" })
        // All seven bumps come before Totara Place on the way up.
        let totaraX = left.first { $0.1 == "Totara Place" }!.0
        XCTAssertTrue(bumps.allSatisfy { $0.x > totaraX })
    }

    /// Walk from Otaika Road up Raumanga Valley Road, down Totara Place and the driveway, through the garage,
    /// over the metal step, up the ramp, left around the corner and in the back door.
    func testWalkToTheTradingCentre() {
        let dr = Driver()
        let app = dr.app
        app.d.started = true
        app.d.team = [Creature(species: "kiwi", level: 20, rng: &app.rng)]
        app.set.encounter_rate = "off"
        app.enterWorld()
        app.d.map = "raumanga"
        let m = app.currentMap
        let row = m.positions(of: ["u"])[0].y
        app.pos = P(62, row)
        func walk(_ dir: Dir, _ n: Int) { for _ in 0..<n { XCTAssertTrue(app.tryStep(dir), "step \(dir) at \(app.pos) on \(app.d.map)"); dr.settle() } }
        dr.host.spoken = []; dr.host.haptics = []
        walk(.west, 50)                     // to Totara Place, x = 12
        XCTAssertEqual(app.pos.x, 12)
        let bumpLines = dr.host.spoken.filter { $0.hasPrefix("Speed bump") }
        XCTAssertEqual(bumpLines, (1...7).map { "Speed bump \($0) of 7." })
        XCTAssertEqual(dr.host.haptics.filter { $0 == "speed_bump" }.count, 7)
        XCTAssertTrue(dr.host.spoken.contains { $0.contains("Totara Place is the next one, the last street on the left") })
        walk(.south, 6)                     // down Totara Place
        XCTAssertTrue(dr.host.spoken.contains { $0.contains("Number 7 is down a long driveway on your right") })
        walk(.west, 7)                      // the long driveway
        XCTAssertTrue(app.tryStep(.west))   // into the garage
        XCTAssertEqual(app.d.map, "totara7_garage")
        XCTAssertTrue(dr.host.sounds.contains("garage_door"))
        dr.host.spoken = []; dr.host.haptics = []
        walk(.west, 7)
        walk(.north, 5)                     // garage floor, metal step, ramp, ramp, top
        XCTAssertTrue(dr.host.spoken.contains("A metal step at the bottom of the ramp. Step up."))
        XCTAssertTrue(dr.host.haptics.contains("metal_step"))
        XCTAssertTrue(dr.host.haptics.contains("ramp"))
        XCTAssertTrue(dr.host.spoken.contains { $0.contains("turns left around the corner") })
        walk(.west, 1)                      // around the left corner
        XCTAssertTrue(app.tryStep(.west))   // the back door
        XCTAssertEqual(app.d.map, "trading_centre")
    }

    func testStreetNamesAreAnnouncedAsYouWalk() {
        let dr = Driver()
        let app = dr.app
        app.d.started = true
        app.set.encounter_rate = "off"
        app.enterWorld()
        app.d.map = "raumanga"
        let row = World.map("raumanga").positions(of: ["u"])[0].y
        app.pos = P(62, row - 3)
        dr.host.spoken = []
        XCTAssertTrue(app.tryStep(.south)); dr.settle()
        XCTAssertTrue(dr.host.spoken.contains { $0.hasPrefix("Otaika Road") }, "\(dr.host.spoken)")
        XCTAssertTrue(app.tryStep(.south)); app.tryStep(.south); dr.settle()
        XCTAssertTrue(dr.host.spoken.contains("Corner of Raumanga Valley Road and Otaika Road.") || dr.host.spoken.contains("Corner of Otaika Road and Raumanga Valley Road."), "\(dr.host.spoken)")
        XCTAssertTrue(app.whereText(short: false).contains("On Corner of") || app.whereText(short: false).contains("Otaika Road"))
        // the scanner names landmarks; the place list includes streets to walk to
        XCTAssertTrue(app.pointsOfInterest().contains { $0.street && $0.name == "Totara Place" })
        XCTAssertTrue(app.scanText().contains("i-SITE") || app.scanText().contains("Press"))
    }

    func testTradesSwapAndNameTheNewManaMon() {
        let dr = Driver()
        let app = dr.app
        app.d.started = true
        app.d.team = [Creature(species: "kiwi", level: 20, rng: &app.rng), Creature(species: "weka", level: 18, rng: &app.rng)]
        app.enterWorld()
        app.doTrade(NewRoads.trades[0], index: 1)
        dr.settle()
        XCTAssertTrue(app.d.flags.contains("trade_1"))
        XCTAssertTrue(app.d.team.contains { $0.species == "kokakojuv" && $0.nickname == "Waiata" && $0.level == 18 })
        XCTAssertFalse(app.d.team.contains { $0.species == "weka" })
        XCTAssertTrue(dr.host.sounds.contains("trade_done"))
    }

    func testTravelToNewTowns() {
        let dr = Driver()
        let app = dr.app
        app.d.started = true
        app.d.unlocked = ["bus"]
        app.d.visited = ["whangarei", "auckland", "rotorua"]
        app.d.map = "rotorua_clinic"
        var opts = app.travelOptions().map { "\($0.mode) \($0.town)" }
        for t in ["taupo", "waitahanui", "tepuke", "tauranga"] { XCTAssertTrue(opts.contains("bus \(t)"), t) }
        XCTAssertFalse(opts.contains("bus taihape"))
        XCTAssertFalse(opts.contains { $0.hasSuffix("nelson") })
        app.d.unlocked = ["bus", "ferry", "flight"]
        app.d.visited.formUnion(["taupo", "waitahanui", "christchurch", "kaikoura"])
        opts = app.travelOptions().map { "\($0.mode) \($0.town)" }
        XCTAssertTrue(opts.contains("flight christchurch"))
        XCTAssertTrue(opts.contains("bus waitahanui"))   // no airport at Waitahanui
        XCTAssertFalse(opts.contains("flight waitahanui"))
        // arriving by coach puts you in the new town's clinic
        app.enterWorld()
        app.travel(GameApp.TravelOption(town: "taupo", mode: "bus", minutes: 180))
        dr.settle()
        XCTAssertEqual(app.d.map, "taupo_clinic")
        // and the clinic door leads out onto Te Heuheu Street
        XCTAssertTrue(World.map("taupo").warps.contains { $0.to == "taupo_clinic" && $0.name.contains("Te Heuheu Street") })
    }

    func testTourCardChapterAndFinale() {
        let dr = Driver()
        let app = dr.app
        app.d.started = true
        app.d.team = [Creature(species: "roroa", level: 100, rng: &app.rng), Creature(species: "tawaki", level: 100, rng: &app.rng), Creature(species: "kea", level: 100, rng: &app.rng)]
        for c in app.d.team { c.resetMoves() }
        app.d.flags = ["got_starter", "game_clear", "badge1", "badge2", "badge3", "badge4", "badge5", "badge6", "badge7", "badge8"]
        app.enterWorld()
        XCTAssertTrue(dr.talkTo("whangarei_lab", "1"))
        XCTAssertTrue(app.d.flags.contains("tour_card"))
        XCTAssertEqual(app.d.count("tour_card"), 1)
        XCTAssertEqual(Story.chapter(for: app.d.flags), 10)
        XCTAssertTrue(app.objectiveText().hasPrefix("Chapter 10: The Long Way Round."))
        for t in NewRoads.tourTowns {
            XCTAssertTrue(dr.talkTo(t, "1"), t)
            XCTAssertTrue(app.d.flags.contains("stamp_\(t)"), t)
        }
        XCTAssertTrue(app.d.flags.contains("stamps_done"))
        XCTAssertTrue(Story.objectives.contains { $0.0 == "thistle_done" && $0.1.contains("Hereford Street") })
        for c in app.d.team { c.healFully() }
        XCTAssertTrue(dr.talkTo("christchurch", "3"))
        XCTAssertTrue(app.d.flags.contains("thistle_done"))
        for (town, cup) in [("tauranga", "cup_tauranga"), ("christchurch", "cup_christchurch")] {
            for c in app.d.team { c.healFully(); c.resetMoves() }
            XCTAssertTrue(dr.talkTo("\(town)_gym", "1"), town)
            XCTAssertTrue(app.d.flags.contains(cup), cup)
        }
    }

    func testOldSavesStillLoadAndOldWarpsAreUnchanged() throws {
        // A save written by version 1.0 (same SaveData fields) loads, and the original Whangārei doors still lead
        // to the same places, so a saved position is never stranded.
        var old = SaveData()
        old.map = "rakiura"; old.x = 5; old.y = 5; old.flags = ["got_starter", "badge1", "game_clear"]
        let data = try JSONEncoder().encode(old)
        let back = try JSONDecoder().decode(SaveData.self, from: data)
        XCTAssertEqual(back.map, "rakiura")
        let wh = World.map("whangarei")
        XCTAssertEqual(Array(wh.warps.prefix(6).map { $0.to }), ["whangarei_home", "whangarei_lab", "whangarei_clinic", "whangarei_dairy", "whangarei_gym", "r1"])
        XCTAssertEqual(wh.warps[6].to, "whangarei_city")
        for id in ["whangarei", "whangarei_home", "r1", "auckland", "rotorua", "tongariro", "wellington", "kaikoura", "fiordland", "rakiura", "r6", "r7"] {
            XCTAssertNotNil(World.maps[id], id)
        }
        XCTAssertEqual(Story.towns.prefix(8).map { $0.id }, ["whangarei", "auckland", "rotorua", "tongariro", "wellington", "kaikoura", "fiordland", "rakiura"])
    }
}
