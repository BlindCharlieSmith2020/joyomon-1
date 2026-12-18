// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class BuildingsTests: XCTestCase {
    /// Every building square in every town either has its own interior entrance or
    /// opens a generated interior; only outdoor landmarks stay outside.
    func testEveryBuildingSquareEnterableOrLandmark() {
        var entrances = 0, generated = 0, landmarks = 0, houses = 0
        for map in World.maps.values where !map.indoor {
            for (y, row) in map.rows.enumerated() {
                for (x, t) in row.enumerated() {
                    let p = P(x, y)
                    if t == "h" { houses += 1 }
                    guard t == "Y" else { continue }
                    if map.entrances[p] != nil { entrances += 1 }
                    else if let pl = map.placeAt[p], Buildings.enterable(name: pl.name, what: pl.what) { generated += 1 }
                    else { landmarks += 1 }
                }
            }
        }
        XCTAssertGreaterThan(entrances, 900)
        XCTAssertGreaterThan(generated, 5, "NorthAble, libraries, Okara, bakery etc. must be enterable")
        XCTAssertGreaterThan(houses, 1000, "houses are enterable too")
        XCTAssertGreaterThan(landmarks, 0)
    }

    func testNamedLandmarkBuildingsEnterable() {
        for (name, what) in [("NorthAble", "the disability support service, on John Street"),
                             ("Whangārei Central Library", "on Rust Avenue"),
                             ("Tūranga", "the central library on Cathedral Square"),
                             ("Okara Shopping Centre", "on Port Road"),
                             ("Charlie's Bakery", "a bakery, on Kamo Road"),
                             ("Claphams Clocks", "the clock museum in the Town Basin"),
                             ("Taupō Museum", "Taupō Museum and Art Gallery"),
                             ("Baycourt", "Baycourt Community and Arts Centre")] {
            XCTAssertTrue(Buildings.enterable(name: name, what: what), name)
            XCTAssertFalse(Buildings.services(kind: Buildings.kind(name: name, what: what), place: name).isEmpty, name)
        }
        for (name, what) in [("Bulls Great War Memorial", "a historic place"),
                             ("the giant gumboot", "the giant corrugated-iron gumboot"),
                             ("Opunake Beach", "a beach")] {
            // Beach is a park-like place you can explore; memorials/statues stay outside.
            if name.contains("Beach") { XCTAssertTrue(Buildings.enterable(name: name, what: what)) }
            else { XCTAssertFalse(Buildings.enterable(name: name, what: what), name) }
        }
        XCTAssertEqual(Buildings.kind(name: "Parewahawaha Marae", what: "a marae"), .marae)
        XCTAssertEqual(Buildings.kind(name: "Tai Massage", what: "massage clinic"), .massage)
    }

    func testServicesRealisticPerKind() {
        let hair = Buildings.services(kind: .hair, place: "Snipz Hairdresser")
        XCTAssertTrue(hair.contains { $0.name.contains("Haircut") && $0.cents == 4500 })
        let massage = Buildings.services(kind: .massage, place: "Relax Massage")
        XCTAssertTrue(massage.contains { $0.minutes == 60 && $0.cents == 8500 })
        let tai = Buildings.services(kind: .massage, place: "Tai Massage")
        XCTAssertTrue(tai.contains { $0.id == "tai_massage_60" })
        let library = Buildings.services(kind: .library, place: "Central Library")
        XCTAssertTrue(library.contains { $0.name.contains("audiobooks") && $0.cents == 0 })
        XCTAssertTrue(Buildings.services(kind: .doctor, place: "Medical Centre")
            .contains { $0.name.contains("Doctor Conlin Locke") })
        XCTAssertTrue(Buildings.services(kind: .hospital, place: "Hospital")
            .contains { $0.id == "hosp_orthotics" })
        for kind in [BuildingKind.house, .park, .marae, .school, .worship, .lodging, .sports,
                     .bank, .civic, .cafe, .workshop, .office, .theatre, .museum, .vet, .dental] {
            let svcs = Buildings.services(kind: kind, place: "Test Place")
            XCTAssertGreaterThanOrEqual(svcs.count, 2, "\(kind)")
            XCTAssertTrue(svcs.allSatisfy { $0.minutes > 0 && !$0.access.isEmpty && !$0.outcome.isEmpty }, "\(kind)")
        }
    }

    /// Staff in generated interiors offer services, not just a chat.
    func testInteriorStaffOfferServices() {
        var offered = 0, interiors = 0
        for map in World.maps.values where map.indoor {
            guard let staff = map.npcs["1"] else { continue }
            interiors += 1
            let acts = staff.talks.first?.acts ?? []
            let hasChoice = acts.contains { act in
                if case .choice(_, let opts) = act {
                    return opts.contains { $0.0 == "Use the services here" }
                }
                return false
            }
            if hasChoice { offered += 1 }
        }
        XCTAssertGreaterThan(interiors, 1000)
        XCTAssertGreaterThan(offered, 500, "most interior staff should offer their services")
    }

    func testVisitMapRegisteredWithExit() {
        let visit = World.maps["building_visit"]
        XCTAssertNotNil(visit)
        XCTAssertEqual(visit?.warps.count, 1)
        XCTAssertTrue(visit?.rows.flatMap { $0 }.contains("E") ?? false)
    }

    /// Regression: the kitchen table sat on the only square inside a house door,
    /// so warp() could not step off the doorway and the player arrived standing
    /// on the door, with it beneath their feet.
    func testEnteringRandomHouseDoorIsBehindYouNotBeneathYou() {
        let visit = World.maps["building_visit"]!
        let door = visit.warpPositions[0]
        XCTAssertFalse(GameMap.solid.contains(visit.tile(door + Dir.north.delta)),
                       "the square inside the house door must be clear floor")
        let d = Driver()
        d.app.d.started = true
        d.app.d.name = "Charlie"
        var r = RNG(seed: 3)
        d.app.d.team = [Creature(species: "tui", level: 20, rng: &r)]
        d.app.enterWorld()
        // Find any plain house with a clear square to stand on beside it.
        var found: (map: String, stand: P, dir: Dir)?
        for (id, m) in World.maps where !m.indoor && found == nil {
            for (y, row) in m.rows.enumerated() where found == nil {
                for (x, t) in row.enumerated() where t == "h" && found == nil && m.placeAt[P(x, y)] == nil {
                    for dir in Dir.allCases {
                        let stand = P(x, y) - dir.delta
                        if stand.x > 0, stand.y > 0, stand.x < m.width - 1, stand.y < m.height - 1,
                           !GameMap.solid.contains(m.tile(stand)), !m.tile(stand).isNumber {
                            found = (id, stand, dir)
                            break
                        }
                    }
                }
            }
        }
        let house = try! XCTUnwrap(found, "no house with a clear square beside it")
        d.app.d.map = house.map
        d.app.pos = house.stand
        XCTAssertTrue(d.app.tryStep(house.dir), "walk into the house")
        d.settle()
        XCTAssertEqual(d.app.d.map, "building_visit")
        XCTAssertFalse(["D", "E"].contains(d.app.currentMap.tile(d.app.pos)),
                       "player must not arrive standing on the door")
        XCTAssertEqual(d.app.pos, door + Dir.north.delta, "just inside the door")
        XCTAssertEqual(d.app.d.facing, .north, "door behind, facing into the house")
        // And the way out is one step back south, returning to the same square.
        XCTAssertTrue(d.app.tryStep(.south), "walk back out")
        XCTAssertEqual(d.app.d.map, house.map)
        XCTAssertEqual(d.app.pos, house.stand)
    }

    func testBuildingReturnSaveRoundTrip() throws {
        var d = SaveData()
        d.map = "building_visit"
        d.buildingReturnMap = "whangarei_city"
        d.buildingReturnX = 24; d.buildingReturnY = 15
        d.buildingReturnName = "NorthAble"
        let back = try JSONDecoder().decode(SaveData.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.buildingReturnMap, "whangarei_city")
        XCTAssertEqual(back.buildingReturnName, "NorthAble")
        let old = try JSONDecoder().decode(SaveData.self, from: Data(#"{"name":"Charlie","started":true}"#.utf8))
        XCTAssertEqual(old.buildingReturnMap, "")
    }
}
