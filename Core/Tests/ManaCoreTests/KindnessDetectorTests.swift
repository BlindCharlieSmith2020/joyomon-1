import XCTest
@testable import ManaCore

final class KindnessDetectorTests: XCTestCase {
    private func makePhoneApp() -> (GameApp, MockHost, URL) {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-kindness-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.instant = true
        app.d.started = true
        app.d.map = "whangarei_home"
        app.d.x = 2; app.d.y = 2; app.d.facing = .south
        app.d.add(OneNZ.phoneID, 1)
        app.d.flags.formUnion(["iphone_owned", "iphone_setup", "iphone_faceid"])
        app.d.iphoneName = "Charlie's iPhone"
        app.enterWorld()
        return (app, host, url)
    }

    private func topMenu(_ app: GameApp) throws -> MenuScreen {
        try XCTUnwrap(app.stack.last as? MenuScreen)
    }

    private func choose(_ app: GameApp, _ label: String) throws {
        let menu = try topMenu(app)
        let item = try XCTUnwrap(menu.items.first { $0.label() == label },
                                 "missing menu item \(label); have \(menu.items.map { $0.label() })")
        item.action?()
    }

    func testScanFindsNearbyPeopleNearestFirstWithKindReadings() throws {
        let (app, host, _) = makePhoneApp()
        let found = app.kindnessDetections()
        XCTAssertGreaterThanOrEqual(found.count, 2, "home should have people to detect")
        XCTAssertEqual(found.map(\.distance), found.map(\.distance).sorted(),
                       "nearest first")
        for person in found {
            XCTAssertTrue((78...100).contains(person.reading), person.label)
            XCTAssertFalse(person.reason.isEmpty)
            XCTAssertTrue(person.label.contains("kindness reading"))
            XCTAssertFalse(person.detail.lowercased().contains("unkind"))
        }
        // Deterministic: scanning again gives identical readings.
        XCTAssertEqual(app.kindnessDetections(), found)

        app.openIPhone()
        XCTAssertTrue(try topMenu(app).items.contains { $0.label() == "Kindness Detector" })
        try choose(app, "Kindness Detector")
        XCTAssertEqual(try topMenu(app).title(), "Kindness Detector")
        try choose(app, "Scan the area for altruists")
        XCTAssertEqual(try topMenu(app).title(), "Kindness Detector results")
        XCTAssertTrue(host.spoken.contains { $0.contains("Warning, altruism detected") })
        XCTAssertTrue(host.sounds.contains("svc_kindness_found"))
        XCTAssertTrue(host.haptics.contains("kindness_found"))
        XCTAssertFalse(app.navigationAudioActive, "sonar pauses in the phone")
    }

    func testAddDedupePersistRemoveAndExactListTitle() throws {
        let (app, host, url) = makePhoneApp()
        let found = app.kindnessDetections()
        let first = try XCTUnwrap(found.first)

        XCTAssertTrue(app.addProtected(first))
        XCTAssertFalse(app.addProtected(first), "dedupe: one place each")
        XCTAssertEqual(app.d.protectedPeople.count, 1)
        XCTAssertEqual(app.d.protectedPeople[0].name, first.name)
        XCTAssertEqual(app.d.protectedPeople[0].firstDetectedAt, app.currentMap.name)
        XCTAssertEqual(app.d.protectedPeople[0].day, app.d.day)
        XCTAssertFalse(app.d.protectedPeople[0].timeText.isEmpty)
        XCTAssertTrue(app.d.protectedPeople[0].kindnessNote.contains("Kindness reading"))

        // Persisted in the save file, not just spoken.
        let reloaded = SaveStore(url: url).d
        XCTAssertEqual(reloaded.protectedPeople, app.d.protectedPeople)

        // Add-all adds the rest once, then reports everyone already protected.
        app.addAllProtected(found)
        XCTAssertEqual(app.d.protectedPeople.count, found.count)
        XCTAssertEqual(try topMenu(app).title(), "To be protected people")
        app.addAllProtected(found)
        XCTAssertEqual(app.d.protectedPeople.count, found.count)
        XCTAssertTrue(host.spoken.contains { $0.contains("already in To be protected people") })

        // Remove one through the list UI.
        app.protectedPeopleList()
        XCTAssertEqual(try topMenu(app).title(), "To be protected people")
        try choose(app, "\(first.name), first detected at \(app.currentMap.name)")
        try choose(app, "Remove \(first.name) from To be protected people")
        XCTAssertFalse(app.isProtected(first.name))
        XCTAssertEqual(app.d.protectedPeople.count, found.count - 1)

        // Clear needs confirmation; saying no keeps everyone.
        app.protectedPeopleList()
        try choose(app, "Clear To be protected people")
        try choose(app, "No, keep everyone protected")
        XCTAssertEqual(app.d.protectedPeople.count, found.count - 1)
        app.protectedPeopleList()
        try choose(app, "Clear To be protected people")
        try choose(app, "Yes, clear To be protected people")
        XCTAssertTrue(app.d.protectedPeople.isEmpty)
        XCTAssertEqual(try topMenu(app).title(), "To be protected people")
    }

    func testEmptyAreaAndOldSaveDecode() throws {
        let (app, host, _) = makePhoneApp()
        let emptyMap = try XCTUnwrap(World.maps.values.first { $0.npcPositions.isEmpty })
        app.d.map = emptyMap.id
        app.d.x = 0; app.d.y = 0
        XCTAssertTrue(app.kindnessDetections().isEmpty)
        app.kindnessScan()
        XCTAssertTrue(host.spoken.contains { $0.contains("Nobody else is nearby") })
        XCTAssertTrue(host.spoken.contains { $0.contains("busier place") })
        XCTAssertTrue(host.sounds.contains("svc_kindness_empty"))
        // Empty list state, exact title.
        app.protectedPeopleList()
        XCTAssertEqual(try topMenu(app).title(), "To be protected people")
        XCTAssertTrue(host.spoken.contains { $0.contains("Nobody here yet") })

        // Saves from before 1.4.15 have no protectedPeople key.
        let old = try JSONDecoder().decode(SaveData.self, from: Data(#"{"name":"Charlie","day":3}"#.utf8))
        XCTAssertTrue(old.protectedPeople.isEmpty)
        XCTAssertEqual(old.day, 3)
    }

    func testSelfScanEasterEggAndLockStillWorks() throws {
        let (app, host, _) = makePhoneApp()
        app.openIPhone()
        try choose(app, "Kindness Detector")
        try choose(app, "Scan myself")
        XCTAssertTrue(host.spoken.contains {
            $0.contains("Warning, altruism detected, please look after yourself for once, you beautiful person you")
        })
        try choose(app, "Add myself to To be protected people")
        XCTAssertTrue(app.isProtected(app.d.name))
        XCTAssertEqual(try topMenu(app).title(), "To be protected people")

        // Back out and lock: genuine lock to exploration, sonar resumes.
        try choose(app, "Back to the Home Screen")
        try choose(app, "Lock the iPhone")
        XCTAssertTrue(app.stack.last is ExploreScreen)
        XCTAssertTrue(app.navigationAudioActive)
    }
}
