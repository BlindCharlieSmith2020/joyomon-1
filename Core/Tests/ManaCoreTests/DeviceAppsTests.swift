import XCTest
@testable import ManaCore

final class DeviceAppsTests: XCTestCase {
    func testAppsAndBetaFileSizes() {
        XCTAssertEqual(DeviceApps.apps.map(\.name), ["DoorDash", "Noel Leeming", "Trade Me", "Messenger", "Facebook"])
        for app in DeviceApps.apps {
            XCTAssertTrue(app.sizeText.contains("MB"))
            XCTAssertTrue(app.updateSizeText.contains("MB"))
        }
        for update in DeviceApps.betaUpdates {
            XCTAssertTrue(update.label.contains("GB") || update.label.contains("MB"), update.label)
            XCTAssertTrue(update.label.contains(update.build))
            XCTAssertFalse(update.notes.isEmpty)
        }
        XCTAssertTrue(DeviceApps.betaUpdates.contains { $0.platform == "iOS" })
        XCTAssertTrue(DeviceApps.betaUpdates.contains { $0.platform == "iPadOS" })
        XCTAssertTrue(DeviceApps.storageCheck(freeGB: 24.5, neededGB: 7.84).contains("passed"))
        let full = DeviceApps.storageCheck(freeGB: 2.1, neededGB: 7.84)
        XCTAssertTrue(full.contains("Storage full"))
        XCTAssertTrue(full.contains("Nothing is broken"))
    }

    func testEachAppOpensOnPhoneAndIPad() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-apps-\(UUID().uuidString).json")
        let app = GameApp(store: SaveStore(url: url), host: MockHost())
        app.instant = true; app.d.started = true; app.d.money = 100; app.enterWorld()
        for device in ["iPhone", "iPad"] {
            for info in DeviceApps.apps {
                app.openDeviceApp(info.id, device: device)
            }
            app.betaUpdates(device: device, back: {})
            app.appStoreUpdates(device: device, back: {})
        }
        let update = DeviceApps.betaUpdates[0]
        app.installBeta(update, device: "iPhone", back: {})
    }
}

extension DeviceAppsTests {
    private func makePhoneApp() -> (GameApp, MockHost, URL) {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-device-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.instant = true
        app.d.started = true
        app.d.map = "whangarei_home"
        app.d.x = 2; app.d.y = 2; app.d.facing = .south
        app.d.add(OneNZ.phoneID, 1)
        app.d.flags.formUnion(["iphone_owned", "iphone_setup", "iphone_faceid"])
        app.d.iphoneName = "Charlie's iPhone"
        app.d.iphoneStorage = "256 gigabytes"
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

    func testIOS28Beta1ExactLabelAndStorage() throws {
        let update = try XCTUnwrap(DeviceApps.betaUpdates.first {
            $0.platform == "iOS" && $0.version == "28"
        })
        XCTAssertEqual(update.beta, 1)
        XCTAssertEqual(update.build, "25A5734W")
        XCTAssertEqual(update.sizeGB, 24.40, accuracy: 0.001)
        XCTAssertEqual(update.label, "iOS 28 beta 1, build 25A5734W, 24.40 GB")
        XCTAssertFalse(DeviceApps.betaUpdates.contains { $0.platform == "iPadOS" && $0.version == "28" })
        // A normal 256 GB phone (and an older save with no storage label)
        // must never be falsely storage-full for the 24.40 GB beta.
        XCTAssertGreaterThan(DeviceApps.freeGB(device: "iPhone", iphoneStorage: "256 gigabytes"), update.sizeGB)
        XCTAssertGreaterThan(DeviceApps.freeGB(device: "iPhone", iphoneStorage: ""), update.sizeGB)
        XCTAssertTrue(DeviceApps.storageCheck(
            freeGB: DeviceApps.freeGB(device: "iPhone", iphoneStorage: "256 gigabytes"),
            neededGB: update.sizeGB).contains("passed"))
    }

    func test274Beta1V2ExactLabelsAndSizes() throws {
        // Sizes exactly as Charlie's devices showed them, 2026-12-23.
        let ios = try XCTUnwrap(DeviceApps.betaUpdates.first {
            $0.platform == "iOS" && $0.version == "27.4"
        })
        XCTAssertEqual(ios.label, "iOS 27.4 beta 1 v2, build 24D5036l, 941.5 MB")
        XCTAssertEqual(ios.installedLabel, "iOS 27.4 beta 1 v2, build 24D5036l")
        XCTAssertTrue(ios.notes.contains("New Zealand accent"))
        let ipad = try XCTUnwrap(DeviceApps.betaUpdates.first {
            $0.platform == "iPadOS" && $0.version == "27.4"
        })
        XCTAssertEqual(ipad.label, "iPadOS 27.4 beta 1 v2, build 24D5036l, 445.16 MB")
        XCTAssertTrue(ipad.notes.contains("New Zealand accent"))
    }

    func testLockFromNestedPhoneReturnsToExplorationAndUnlocksAgain() throws {
        let (app, host, _) = makePhoneApp()
        // Reproduce Charlie's route: exploration -> game menu -> iPhone.
        // The old Lock only popped Home, leaving the game menu on top.
        app.openPauseMenu()
        app.openIPhone()
        XCTAssertTrue(try topMenu(app).title().contains("Home Screen"))
        XCTAssertFalse(app.navigationAudioActive)

        try choose(app, "Lock the iPhone")
        XCTAssertTrue(app.stack.last is ExploreScreen)
        XCTAssertEqual(app.stack.count, 1)
        XCTAssertTrue(app.navigationAudioActive)
        XCTAssertEqual(host.sonarHistory.last?.count, 4)
        XCTAssertTrue(host.spoken.contains { $0.contains("Your iPhone is locked") })

        // Unlocking again still works after a genuine lock.
        app.openIPhone()
        XCTAssertTrue(try topMenu(app).title().contains("Home Screen"))
        try choose(app, "Lock the iPhone")
        XCTAssertTrue(app.stack.last is ExploreScreen)
    }

    func testSoftwareUpdateInstallPersistsAlreadyInstalledRollbackAndChannel() throws {
        let (app, host, url) = makePhoneApp()
        let label = "iOS 28 beta 1, build 25A5734W, 24.40 GB"

        app.betaUpdates(device: "iPhone", back: { app.iphoneSettings() })
        XCTAssertTrue(try topMenu(app).items.contains { $0.label() == label })
        try choose(app, label)
        try choose(app, "Download and install, 24.40 GB")

        XCTAssertEqual(app.d.iphoneOSVersion, "28")
        XCTAssertEqual(app.d.iphoneOSBuild, "25A5734W")
        XCTAssertTrue(host.spoken.contains { $0.contains("VoiceOver is back first") })
        XCTAssertTrue(host.spoken.contains { $0.contains("now running iOS 28 beta 1, build 25A5734W") })
        XCTAssertTrue(try topMenu(app).items.contains { $0.label() == label + ", installed" })

        // Persisted in the save file, not just spoken.
        let reloaded = SaveStore(url: url)
        XCTAssertEqual(reloaded.d.iphoneOSVersion, "28")
        XCTAssertEqual(reloaded.d.iphoneOSBuild, "25A5734W")

        // Already-installed state instead of a fake second install.
        try choose(app, label + ", installed")
        XCTAssertTrue(try topMenu(app).items.contains {
            $0.label() == "Already installed: iOS 28 beta 1, build 25A5734W"
        })
        let update = try XCTUnwrap(DeviceApps.betaUpdates.first { $0.build == "25A5734W" })
        app.installBeta(update, device: "iPhone", back: {})
        XCTAssertTrue(host.spoken.contains { $0.contains("Already installed") })
        XCTAssertEqual(app.d.iphoneOSBuild, "25A5734W")

        // Rollback genuinely returns to stable and persists.
        app.rollbackBeta(device: "iPhone", back: {})
        XCTAssertEqual(app.d.iphoneOSVersion, "")
        XCTAssertEqual(app.d.iphoneOSBuild, "")
        XCTAssertEqual(SaveStore(url: url).d.iphoneOSBuild, "")
        XCTAssertTrue(host.spoken.contains { $0.contains("Rollback complete") })
        XCTAssertTrue(host.spoken.contains { $0.contains("iOS 27, stable") })

        // Beta channel is selectable, saved, and hides/shows betas.
        try choose(app, "Beta channel: developer beta")
        try choose(app, "Betas off")
        XCTAssertEqual(app.d.iphoneBetaChannel, "off")
        XCTAssertFalse(try topMenu(app).items.contains { $0.label().contains("iOS 28 beta 1") })
        try choose(app, "Beta channel: off")
        try choose(app, "Developer beta")
        XCTAssertEqual(app.d.iphoneBetaChannel, "developer")
        XCTAssertTrue(try topMenu(app).items.contains { $0.label() == label })
    }
}
