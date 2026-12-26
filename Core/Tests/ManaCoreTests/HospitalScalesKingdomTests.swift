import XCTest
@testable import ManaCore

final class HospitalScalesKingdomTests: XCTestCase {
    func testHospitalFloorsSourcedPlacement() {
        let floors = WhangareiHospital.floors
        XCTAssertEqual(floors.count, 7)
        XCTAssertTrue(floors[0].departments.contains("Chapel of St Luke"))
        XCTAssertTrue(floors[1].departments.contains("Emergency Department"))
        XCTAssertTrue(floors[2].departments.contains { $0.contains("Ward 12") })
        XCTAssertTrue(floors[3].departments.contains { $0.contains("Ward 14") })
        XCTAssertTrue(floors[3].departments.contains("Special Care Baby Unit"))
        XCTAssertTrue(floors[4].departments.contains("Diagnostic Medical Laboratory"))
        XCTAssertTrue(floors[6].departments.contains { $0.contains("Ward 16") })
        for name in ["Orthotics", "Neurology clinic", "Radiology", "Hospital pharmacy"] {
            XCTAssertTrue(floors.flatMap(\.departments).contains(name), name)
        }
        XCTAssertTrue(WhangareiHospital.campusFeatures.contains { $0.contains("entry gate") })
        XCTAssertTrue(WhangareiHospital.campusFeatures.contains { $0.contains("ambulance bay") })
        XCTAssertTrue(WhangareiHospital.campusFeatures.contains { $0.contains("33 accessible parks") })
        XCTAssertTrue(WhangareiHospital.campusFeatures.contains { $0.contains("Maunu Road") })
    }

    func testHospitalConnectivityEveryFloor() {
        for id in ["whangarei_hospital_campus"] + WhangareiHospital.floors.map(\.id) {
            XCTAssertNotNil(World.maps[id], id)
        }
        // BFS over warps from campus reaches every floor and back.
        var seen: Set<String> = ["whangarei_hospital_campus"]
        var todo = ["whangarei_hospital_campus"]
        while let id = todo.popLast() {
            for warp in World.map(id).warps where !seen.contains(warp.to) {
                seen.insert(warp.to); todo.append(warp.to)
            }
        }
        for floor in WhangareiHospital.floors { XCTAssertTrue(seen.contains(floor.id), floor.id) }
        let readout = WhangareiHospital.readout(map: World.map("whangarei_hospital_l2")) ?? ""
        XCTAssertTrue(readout.contains("Level 2"))
        XCTAssertTrue(readout.contains("lift"))
    }

    func testScalesWeighingHistoryPersistence() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-scales-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: MockHost())
        app.instant = true
        app.d.started = true
        var r = RNG(seed: 3)
        app.d.team = [Creature(species: "tui", level: 5, rng: &r)]
        app.enterWorld()
        let mine = app.weighPlayerText()
        XCTAssertTrue(mine.contains("kilograms"))
        XCTAssertTrue(mine.contains("step onto the scales"))
        XCTAssertTrue(mine.contains("step off"))
        let theirs = app.weighJoyomonText()
        XCTAssertTrue(theirs.contains("kilograms"))
        XCTAssertTrue(app.lastWeightsText().contains("Charlie"))
        XCTAssertTrue(app.weightHistoryText().contains("Day"))
        let data = try JSONEncoder().encode(app.d)
        let decoded = try JSONDecoder().decode(SaveData.self, from: data)
        XCTAssertEqual(decoded.weightHistory.count, 2)
        XCTAssertEqual(decoded.playerWeightKg, app.d.playerWeightKg, accuracy: 0.001)
        // Old save without weight fields decodes to neutral game value.
        let old = try JSONDecoder().decode(SaveData.self, from: Data("{}".utf8))
        XCTAssertEqual(old.playerWeightKg, 80.0, accuracy: 0.001)
        XCTAssertTrue(old.weightHistory.isEmpty)
    }

    func testKingdomHallsWaipapaKerikeriAndMaunuKeypadsPreserved() {
        XCTAssertNotNil(World.maps["kerikeri_waipapa"])
        XCTAssertNotNil(World.maps["waipapa_kingdom_hall"])
        XCTAssertTrue(World.map("kerikeri_waipapa").name.contains("Kerikeri"))
        XCTAssertTrue((World.map("kerikeri_waipapa").intro ?? "").contains("Waipapa Kingdom Hall"))
        XCTAssertTrue((World.map("waipapa_kingdom_hall").intro ?? "").contains("auditorium"))
        for room in KingdomHalls.rooms {
            XCTAssertTrue((World.map("waipapa_kingdom_hall").intro ?? "").lowercased().contains(room.lowercased().prefix(12)), room)
        }
        XCTAssertTrue(MaunuGate.isArmstrongAvenue(name: MaunuGate.placeName))
        XCTAssertFalse(MaunuGate.isArmstrongAvenue(name: "Waipapa Kingdom Hall, Kerikeri"))
        XCTAssertEqual(MaunuGate.Stage.allCases.count, 3)
        let meeting = KingdomHalls.meetingPlan(hall: "Waipapa Kingdom Hall", intensity: "ultra")
        let titles = meeting.stages.map(\.title)
        for expected in ["Arriving", "Greeting", "Finding a seat", "Singing", "Prayer", "Public talk", "Watchtower study", "Ministry arrangements", "Cleaning and tea", "Leaving"] {
            XCTAssertTrue(titles.contains(expected), expected)
        }
        XCTAssertTrue(meeting.stages.allSatisfy { !$0.narration.contains("Ultra detail") })
        XCTAssertTrue(DailyLife.actionStages(plan: meeting, intensity: "ultra").contains { $0.narration.contains("harmony") })
    }

    func testAlbatrossRouteBothWays() {
        let north = KingdomHalls.albatrossPlan(northbound: true, joyomonName: "Kiwi")
        XCTAssertTrue(north.title.contains("Waipapa"))
        let northText = north.stages.map { $0.title + " " + $0.narration }.joined(separator: " ")
        for expected in ["Calling", "climb", "Wingbeats", "coast", "thermal", "bank", "Landing"] {
            XCTAssertTrue(northText.lowercased().contains(expected.lowercased()), expected)
        }
        let south = KingdomHalls.albatrossPlan(northbound: false, joyomonName: nil)
        XCTAssertTrue(south.title.contains("Whangārei"))
        XCTAssertEqual(north.minutes, 75)
    }
}
