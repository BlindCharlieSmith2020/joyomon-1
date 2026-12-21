// SPDX-License-Identifier: GPL-2.0-or-later
// OSM-inspired realistic layout layer over existing street towns.
import XCTest
@testable import ManaCore

final class RealisticLayoutTests: XCTestCase {
    func testRoadHierarchy() {
        XCTAssertEqual(RoadClass.classify(name: "State Highway 1", kind: nil), .stateHighway)
        XCTAssertEqual(RoadClass.classify(name: "Bank Street", kind: "a main road"), .arterial)
        XCTAssertEqual(RoadClass.classify(name: "Raumanga Valley Road", kind: nil), .collector)
        XCTAssertEqual(RoadClass.classify(name: "Quiet Lane", kind: nil), .lane)
        XCTAssertEqual(RoadClass.classify(name: "Totara Close", kind: nil), .culDeSac)
    }

    func testWhangareiIntersectionsCrossingsAddressesConnectivity() {
        let map = World.map("whangarei_city")
        XCTAssertNotNil(map.streetTown)
        let intersections = RealisticLayout.intersections(map: map)
        let crossings = RealisticLayout.crossings(map: map)
        XCTAssertGreaterThan(intersections.count, 0)
        XCTAssertEqual(crossings.count, intersections.count)
        XCTAssertTrue(crossings.allSatisfy { $0.text.contains("tactile paving") })

        let addresses = RealisticLayout.addresses(map: map)
        XCTAssertGreaterThan(addresses.count, 0)
        let byStreet = Dictionary(grouping: addresses, by: { $0.street })
        for (_, list) in byStreet {
            let numbers = list.map(\.number)
            XCTAssertEqual(numbers, numbers.sorted(), "address numbers monotonic along street")
            XCTAssertEqual(Set(numbers).count, numbers.count)
        }

        let audit = RealisticLayout.audit(map: map)
        XCTAssertGreaterThan(audit.entrances, 0)
        XCTAssertEqual(audit.reachableEntrances, audit.entrances,
                       "every building entrance reachable from the main street network")
        XCTAssertEqual(audit.entrancesOnRoads, 0, "no building entrances overlapping roads")
        XCTAssertGreaterThan(audit.intersections, 0)
    }

    func testScanReadoutIncludesStreetAndIntersection() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-layout-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.d.started = true
        app.d.map = "whangarei_city"
        // Stand on a street tile.
        let map = World.map("whangarei_city")
        if let street = map.streetTown?.streets.first,
           let tile = map.streetTown?.streetTiles(street).first {
            app.d.x = tile.x; app.d.y = tile.y
        }
        app.enterWorld()
        let whereText = app.whereText(short: false)
        XCTAssertTrue(whereText.contains("nearest intersection"), whereText)
        XCTAssertTrue(whereText.contains("footpaths"), whereText)
        let scan = app.scanText()
        XCTAssertTrue(scan.contains("nearest intersection"), scan)
        XCTAssertTrue(scan.contains("crossing"), scan)
    }

    func testGeoJSONImportSlotAndAttribution() {
        let json = #"{"type":"FeatureCollection","features":[{"type":"Feature","properties":{"name":"Bank Street","highway":"primary"},"geometry":{"type":"LineString","coordinates":[[0,0],[1,1]]}},{"type":"Feature","properties":{"name":"Library","building":"yes"},"geometry":{"type":"Polygon","coordinates":[[[0,0],[1,0],[1,1],[0,0]]]}}]}"#
        let summary = RealisticLayout.geoJSONSummary(Data(json.utf8))
        XCTAssertNotNil(summary)
        XCTAssertTrue(summary!.contains("1 roads"))
        XCTAssertTrue(summary!.contains("1 buildings"))
        XCTAssertTrue(summary!.contains("OpenStreetMap contributors"))
        XCTAssertTrue(summary!.contains("No Google Maps"))
    }

    func testTrafficLightsOnlyAtMajorIntersections() {
        let map = World.map("whangarei_city")
        let lights = RealisticLayout.trafficLights(map: map)
        // Every signalised intersection meets hierarchy criteria; quiet
        // intersections get other controls, never lights.
        for intersection in RealisticLayout.intersections(map: map) {
            let control = RealisticLayout.control(map: map, intersection: intersection)
            let isLight = lights.contains { $0.at == intersection.at }
            XCTAssertEqual(control == .trafficLights, isLight)
        }
        for light in lights {
            XCTAssertEqual(light.streets.count, 2)
            let walk = light.phase(atSeconds: 35)
            XCTAssertTrue(walk.pedestrianWalk)
            XCTAssertEqual(walk.beeps, "fast walk beeps")
            let red = light.phase(atSeconds: 5)
            XCTAssertFalse(red.pedestrianWalk)
            XCTAssertEqual(red.beeps, "slow locator tick")
            XCTAssertTrue(light.status(atSeconds: 35).contains("pedestrian crossing is green"))
            XCTAssertTrue(light.status(atSeconds: 35).contains("seconds before it changes"))
        }
        for row in RealisticLayout.catalogueRows {
            XCTAssertNotNil(SoundCatalog.byKey[row.key], row.key)
        }
    }

    func testInteriorExitsExistForSampleEntrances() {
        let map = World.map("whangarei_city")
        var checked = 0
        for entrance in map.entrances.values.prefix(40) {
            guard let interior = World.maps[entrance.to] else { continue }
            checked += 1
            let hasExit = !interior.warps.isEmpty || !interior.entrances.isEmpty
                || interior.rows.contains { $0.contains("E") || $0.contains("D") }
            XCTAssertTrue(hasExit, "interior \(entrance.to) needs an exit back to the street")
        }
        XCTAssertGreaterThan(checked, 0)
    }
}
