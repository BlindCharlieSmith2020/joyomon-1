// SPDX-License-Identifier: GPL-2.0-or-later
// 1.3.0: Rainbow's End, Auckland Zoo, Sylvia Park, every Kingdom Hall, regional forms and research labs.
import XCTest
@testable import ManaCore

final class Version13AttractionsTests: XCTestCase {
    func newGame() -> Driver {
        let d = Driver()
        d.app.d.started = true
        d.app.d.name = "Charlie"
        var r = RNG(seed: 3)
        d.app.d.team = [Creature(species: "tui", level: 20, rng: &r)]
        d.host.useFallbackText = false
        d.app.set.haptics = true
        return d
    }

    func allActs(_ a: [Act]) -> [Act] {
        var out = [Act]()
        for x in a {
            out.append(x)
            if case .ifFlag(_, let p, let q) = x { out += allActs(p) + allActs(q) }
            if case .choice(_, let opts) = x { for o in opts { out += allActs(o.1) } }
        }
        return out
    }

    func cues(_ m: GameMap) -> [String] {
        m.npcs.values.flatMap { $0.talks.flatMap { allActs($0.acts) } }.compactMap { if case .cue(let k) = $0 { return k }; return nil }
    }

    func testEveryRideHasItsOwnSoundAndHapticPattern() {
        let park = World.maps.values.filter { $0.id.hasPrefix("auckland_rainbows_end_") }
        let rides = park.flatMap { cues($0) }.filter { $0.hasPrefix("ride_") }
        XCTAssertEqual(rides.count, 27)
        XCTAssertEqual(Set(rides).count, 27)
        var shapes = Set<String>()
        for r in rides {
            XCTAssertNotNil(SoundCatalog.byKey[r], r)
            let steps = HapticPatterns.named(r)
            XCTAssertGreaterThan(steps.count, 3, r)
            XCTAssertGreaterThan(steps.last!.t, 4000, "\(r) should last as long as the ride")
            shapes.insert(steps.prefix(40).map { "\($0.t),\($0.lo),\($0.hi)" }.joined(separator: ";") + "\(steps.count)")
        }
        XCTAssertEqual(shapes.count, 27, "every ride feels different")
        for k in ["ride_fearfall", "ride_corkscrew", "ride_power_surge", "ride_motion_master", "ride_stratosfear"] { XCTAssertTrue(rides.contains(k), k) }
    }

    func testRidingFearFall() {
        let d = newGame()
        d.app.enterWorld()
        let zone = World.map("auckland_rainbows_end_thrill")
        let (c, _) = zone.npcs.first { $0.value.name.contains("FearFall") }!
        XCTAssertTrue(d.talkTo(zone.id, c))
        XCTAssertTrue(d.host.sounds.contains("ride_fearfall"))
        XCTAssertTrue(d.host.haptics.contains("ride_fearfall"))
        XCTAssertTrue(d.app.d.flags.contains("rode_fearfall"))
    }

    func testZooSylviaParkAndTheirDoors() {
        let auck = World.map("auckland")
        let names = auck.entrances.values.map { $0.name }
        for n in ["Rainbow's End", "Auckland Zoo", "Sylvia Park", "Tāmaki ManaMon Research Lab"] { XCTAssertTrue(names.contains { $0.contains(n) }, n) }
        let zoo = World.maps.values.filter { $0.id.hasPrefix("auckland_zoo_") }.flatMap { cues($0) }
        XCTAssertEqual(zoo.count, 20)
        for k in zoo { XCTAssertNotNil(SoundCatalog.byKey[k], k); XCTAssertGreaterThan(HapticPatterns.named(k).count, 2, k) }
        let shops = World.maps.keys.filter { $0.hasPrefix("auckland_sylvia_park_w") && $0.split(separator: "_").count == 5 }
        XCTAssertGreaterThan(shops.count, 200)
    }

    func testEveryKingdomHall() {
        let halls = World.maps.values.filter { $0.name.hasPrefix("Kingdom Hall of Jehovah") || $0.name.hasPrefix("Assembly Hall of Jehovah") }
        XCTAssertEqual(halls.count, 55)   // 54 from OpenStreetMap and 1 Armstrong Avenue
        for h in halls { XCTAssertFalse(h.npcs.isEmpty, h.id) }
    }

    func testRegionalFormsAndLabs() {
        XCTAssertEqual(Regional.all.count, 24)
        for (region, species, form) in Regional.all {
            let i = Regional.formIndex(species, region: region)
            XCTAssertNotNil(i, "\(species) \(region)")
            XCTAssertEqual(Dex.get(species).forms[i!].name, form)
            // you can meet it: a map in that region has it in the grass or water
            let maps = World.maps.values.filter { Regional.region(of: $0) == region }
            XCTAssertTrue(maps.contains { m in (m.encounters + m.waterEnc).contains { $0.species == species } }, "\(form) \(species) isn't found anywhere in \(region)")
        }
        // the old forms keep their numbers
        XCTAssertEqual(Dex.get("piwakawaka").forms[1].name, "black")
        // a wild Kiwi met on Rakiura is a Tokoeka Kiwi, and keeps its form when you evolve its chick's line
        var r = RNG(seed: 1)
        let c = Creature(species: "kiwi", level: 30, rng: &r, form: Regional.formIndex("kiwi", region: "rakiura")!)
        XCTAssertEqual(c.formName, "Tokoeka")
        XCTAssertEqual(c.types, [.earth, .water])
        for (_, main, _, _) in RegionalData.regions {
            let lab = World.map("\(main)_research_lab")
            XCTAssertTrue(World.map(main).entrances.values.contains { $0.to == lab.id }, main)
            XCTAssertEqual(lab.npcs.count, 2)
        }
        let d = newGame()
        d.app.enterWorld()
        XCTAssertTrue(d.talkTo("rakiura_research_lab", "1"))
        XCTAssertTrue(d.app.d.flags.contains("lab_rakiura"))
        XCTAssertTrue(d.host.spoken.joined().contains("Tokoeka"))
    }

    func testWildRegionalForm() {
        let d = newGame()
        let m = World.maps.values.first { Regional.region(of: $0) == "rakiura" && $0.encounters.contains { $0.species == "kiwi" } }
        XCTAssertNotNil(m)
        XCTAssertEqual(Regional.formIndex("kiwi", region: Regional.region(of: m!)), Dex.get("kiwi").forms.firstIndex { $0.name == "Tokoeka" })
        _ = d
    }
}
