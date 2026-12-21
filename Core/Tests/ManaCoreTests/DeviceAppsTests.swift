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
            XCTAssertTrue(update.label.contains("GB"), update.label)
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
