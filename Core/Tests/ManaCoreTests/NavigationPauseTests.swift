// SPDX-License-Identifier: GPL-2.0-or-later
// Pause-like navigation audio (1.4.12): wall/land/water sonar and looped
// beacons play only on the explore screen. Dialogue, nested menus, shops,
// settings, native prompts and staged screens silence them; returning to
// exploration resumes them without a step. Explicit previews still sound.
import XCTest
@testable import ManaCore

final class NavigationPauseTests: XCTestCase {
    private func makeApp() -> (GameApp, MockHost) {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("mm3-navpause-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.instant = true
        app.d.started = true
        app.d.map = "whangarei_home"
        app.d.x = 2; app.d.y = 2; app.d.facing = .south
        app.enterWorld()
        return (app, host)
    }

    private func assertNavigationSilent(_ app: GameApp, _ host: MockHost,
                                        file: StaticString = #file, line: UInt = #line) {
        XCTAssertFalse(app.navigationAudioActive, file: file, line: line)
        XCTAssertEqual(host.loopHistory.last?.count, 0, file: file, line: line)
        XCTAssertEqual(host.sonarHistory.last?.count, 0, file: file, line: line)
    }

    private func assertNavigationPlaying(_ app: GameApp, _ host: MockHost,
                                         file: StaticString = #file, line: UInt = #line) {
        XCTAssertTrue(app.navigationAudioActive, file: file, line: line)
        XCTAssertEqual(host.sonarHistory.last?.count, 4, file: file, line: line)
        XCTAssertTrue(host.sonarHistory.last?.contains { $0.gain > 0 } ?? false,
                      file: file, line: line)
    }

    func testMenusAndNestedMenusPauseThenResume() {
        let (app, host) = makeApp()
        assertNavigationPlaying(app, host)

        // A stale held direction/path must not walk behind the menu.
        app.explore?.held = .east
        app.explore?.path = [P(3, 2)]
        app.openPauseMenu()
        assertNavigationSilent(app, host)
        XCTAssertNil(app.explore?.held)
        XCTAssertTrue(app.explore?.path.isEmpty ?? false)

        // Settings adjustments call updateLoops/updateSonar; the central
        // gate must keep them silent while any menu is on top.
        app.openSettings()
        app.updateLoops()
        app.updateSonar()
        assertNavigationSilent(app, host)

        // Popping one nested menu must not resume early.
        app.pop()
        XCTAssertTrue(app.stack.last is MenuScreen)
        assertNavigationSilent(app, host)

        // Back to exploration resumes promptly, with no step needed.
        app.pop()
        XCTAssertTrue(app.stack.last is ExploreScreen)
        assertNavigationPlaying(app, host)
    }

    func testDialogueChoiceAndQuietPopDoNotBlip() {
        let (app, host) = makeApp()
        assertNavigationPlaying(app, host)

        app.dialog([("Mere", "Kia ora, love.")]) {}
        assertNavigationSilent(app, host)

        // Dialogue -> choice menu -> back to dialogue: still paused.
        app.push(app.menu("Choose", [MenuItem("Yes"), MenuItem("No")], canGoBack: false))
        assertNavigationSilent(app, host)
        app.popQuiet()
        XCTAssertTrue(app.stack.last is DialogScreen)
        assertNavigationSilent(app, host)

        // Quiet pop to exploration defers resume to the next tick, so a
        // callback opening another screen cannot blip sonar/beacons.
        app.popQuiet()
        XCTAssertTrue(app.stack.last is ExploreScreen)
        XCTAssertTrue(app.navigationAudioActive)
        XCTAssertEqual(host.loopHistory.last?.count, 0)
        XCTAssertEqual(host.sonarHistory.last?.count, 0)
        app.update(dt: 0.016, now: 1)
        assertNavigationPlaying(app, host)
    }

    func testServicesStaySilentThroughBookingStagedSceneAndCompletion() throws {
        let (app, host) = makeApp()
        app.instant = false
        let service = try XCTUnwrap(ServiceCatalogue.service("gp_vaccine"))

        app.openServices()
        assertNavigationSilent(app, host)
        app.bookService(service)
        assertNavigationSilent(app, host)
        app.confirmBooking(service, day: app.d.day, minutes: app.d.minutes + 60)
        assertNavigationSilent(app, host)
        app.keyDown(KeyEvent(.enter))
        assertNavigationSilent(app, host)
        app.update(dt: 1.1, now: 10)
        assertNavigationSilent(app, host)

        app.attendService(service, appointment: nil)
        XCTAssertTrue(app.stack.last is ServiceScreen)
        assertNavigationSilent(app, host)
        app.update(dt: 1, now: 11)
        assertNavigationSilent(app, host)
        let screen = try XCTUnwrap(app.stack.last as? ServiceScreen)
        screen.finish(skipped: true)
        assertNavigationSilent(app, host)
        app.update(dt: 1.3, now: 12.3)
        assertNavigationPlaying(app, host)
    }

    func testShopAndNativePromptPause() {
        let (app, host) = makeApp()
        app.openShop("dairy")
        assertNavigationSilent(app, host)
        app.popQuiet()
        app.update(dt: 0.016, now: 1)
        assertNavigationPlaying(app, host)

        // Native alerts push no Screen; the prompt-depth gate covers them.
        host.useFallbackText = false
        host.textAnswers = ["Charlie"]
        var sawPausedPrompt = false
        host.onRequestText = { [weak app, weak host] in
            guard let app, let host else { return }
            sawPausedPrompt = !app.navigationAudioActive
                && host.loopHistory.last?.isEmpty == true
                && host.sonarHistory.last?.isEmpty == true
        }
        app.requestText(title: "Name", message: "Type a name.", initial: "") { _ in }
        XCTAssertTrue(sawPausedPrompt)
        app.update(dt: 0.016, now: 2)
        assertNavigationPlaying(app, host)
    }

    func testLearnAndTestSonarPreviewsStillSoundThenSilence() {
        let (app, host) = makeApp()
        app.openSettings()
        assertNavigationSilent(app, host)

        let learn = app.learnSoundsMenu()
        app.push(learn)
        learn.items[0].action?()
        XCTAssertEqual(host.previewedSounds.last, BeaconKind.allCases[0].key)
        assertNavigationSilent(app, host)

        // Test wall sonar is an explicit preview exception. In instant
        // test mode its timer finishes immediately, proving the final
        // state returns to silence while still in the menu.
        app.previewSonar([WallSonarVoice(dir: .north, distance: 1, gain: 0.5,
                                         pan: 0, frequency: 220, key: "wall_north")])
        XCTAssertTrue(host.sonarHistory.contains { $0.count == 1 && $0[0].key == "wall_north" })
        assertNavigationSilent(app, host)
    }
}
