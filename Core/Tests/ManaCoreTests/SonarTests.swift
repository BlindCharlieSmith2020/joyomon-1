// SPDX-License-Identifier: GPL-2.0-or-later
// Manamon-style mechanics (1.4.0): cardinal wall sonar distances/gain/pan,
// beacon scan distance+bearing, turn in place, menu wrapping and shop
// buy/sell quantities.
import XCTest
@testable import ManaCore

final class SonarTests: XCTestCase {
    func testWallDistancesRayCast() {
        // Walls: north 2 away, south 1, west 5, east none within range 8.
        let walls: Set<P> = [P(5, 3), P(5, 6), P(0, 5)]
        let d = WallSonar.distances(pos: P(5, 5), range: 8) { walls.contains($0) }
        XCTAssertEqual(d[.north] ?? nil, 2)
        XCTAssertEqual(d[.south] ?? nil, 1)
        XCTAssertEqual(d[.west] ?? nil, 5)
        XCTAssertNil(d[.east] ?? nil)
        // Range limits hearing: west wall at 5 is silent with range 3.
        let near = WallSonar.distances(pos: P(5, 5), range: 3) { walls.contains($0) }
        XCTAssertNil(near[.west] ?? nil)
        XCTAssertEqual(near[.north] ?? nil, 2)
    }

    func testSonarFrequenciesPanAndGain() {
        XCTAssertEqual(WallSonar.frequency(.north), 220)
        XCTAssertEqual(WallSonar.frequency(.south), 146.83, accuracy: 0.001)
        XCTAssertEqual(WallSonar.frequency(.west), 440)
        XCTAssertEqual(WallSonar.frequency(.east), 880)
        XCTAssertEqual(WallSonar.pan(.west), -1)
        XCTAssertEqual(WallSonar.pan(.east), 1)
        XCTAssertEqual(WallSonar.pan(.north), 0)
        XCTAssertEqual(WallSonar.pan(.south), 0)
        XCTAssertEqual(WallSonar.key(.north), "wall_north")
        // Beside a wall is loudest; gain falls monotonically; out of range silent.
        XCTAssertEqual(WallSonar.gain(distance: 1, range: 8), 1)
        XCTAssertGreaterThan(WallSonar.gain(distance: 2, range: 8), WallSonar.gain(distance: 4, range: 8))
        XCTAssertGreaterThan(WallSonar.gain(distance: 4, range: 8), WallSonar.gain(distance: 8, range: 8))
        XCTAssertGreaterThan(WallSonar.gain(distance: 8, range: 8), 0)
        XCTAssertEqual(WallSonar.gain(distance: nil, range: 8), 0)
        XCTAssertEqual(WallSonar.gain(distance: 9, range: 8), 0)
        let voices = WallSonar.voices(pos: P(5, 5), range: 8) { $0 == P(5, 4) }
        XCTAssertEqual(voices.count, 4)
        XCTAssertEqual(voices.first { $0.dir == .north }?.gain, 1)
        XCTAssertEqual(voices.first { $0.dir == .east }?.gain, 0)
    }

    func testGeneratedSonarLoopsAreExactWholeCycles() {
        let sampleRate = 22050.0
        for dir in Dir.allCases {
            let nominal = WallSonar.frequency(dir)
            let loop = WallSonar.seamlessLoop(frequency: nominal, sampleRate: sampleRate)
            XCTAssertGreaterThan(loop.frameCount, 0, "\(dir)")
            XCTAssertGreaterThan(loop.cycles, 0, "\(dir)")
            // The defining seamless property: an integer number of cycles in
            // the buffer, so the wrap continues the sine's phase exactly.
            XCTAssertEqual(loop.actualFrequency * Double(loop.frameCount) / sampleRate,
                           Double(loop.cycles), accuracy: 0.000000001, "\(dir)")
            XCTAssertEqual(loop.actualFrequency, nominal, accuracy: 0.05, "\(dir)")
        }
        // South is the interesting case: 146.83 Hz cannot be exact in a short
        // buffer, so it gets five seconds and 734 whole cycles (146.8 Hz).
        let south = WallSonar.seamlessLoop(frequency: WallSonar.frequency(.south), sampleRate: sampleRate)
        XCTAssertEqual(south.frameCount, 110250)
        XCTAssertEqual(south.cycles, 734)
        XCTAssertEqual(south.actualFrequency, 146.8, accuracy: 0.000000001)
        // Imported files get a roughly 120 ms baked-in crossfade, capped for
        // short files so a loop body remains.
        XCTAssertEqual(WallSonar.importedCrossfadeFrameCount(frameCount: 44100, sampleRate: sampleRate), 2646)
        XCTAssertEqual(WallSonar.importedCrossfadeFrameCount(frameCount: 4000, sampleRate: sampleRate), 1000)
        XCTAssertEqual(WallSonar.importedCrossfadeFrameCount(frameCount: 3, sampleRate: sampleRate), 0)
    }

    func testBeaconBearingAndSorting() {
        XCTAssertEqual(Beacon.bearing(P(0, -3)), "north")
        XCTAssertEqual(Beacon.bearing(P(2, -2)), "north-east")
        XCTAssertEqual(Beacon.bearing(P(-4, 1)), "west")
        XCTAssertEqual(Beacon.bearing(P(1, 4)), "south")
        XCTAssertEqual(Beacon.bearing(P(0, 0)), "right here")
        let hits = Beacon.sorted([
            Beacon.hit(name: "far door", at: P(9, 5), from: P(5, 5)),
            Beacon.hit(name: "near person", at: P(5, 3), from: P(5, 5)),
        ])
        XCTAssertEqual(hits.first?.name, "near person")
        XCTAssertEqual(hits.first?.text, "near person, 2 steps north")
        XCTAssertEqual(hits.last?.distance, 4)
    }

    func testSonarSlotsAreShipEmptyCatalogueRows() {
        for key in WallSonar.slotKeys {
            XCTAssertNotNil(SoundCatalog.byKey[key], key)
        }
        XCTAssertTrue(SoundCatalog.soundListText(version: APP_VERSION, build: APP_BUILD).contains("wall_north"))
    }

    func testSettingsSonarDefaultsAndOldSaveDecode() throws {
        let s = Settings()
        XCTAssertTrue(s.wall_sonar)
        XCTAssertTrue(s.door_beacon)
        XCTAssertEqual(s.wall_sonar_range, 8)
        // A save from before 1.4.0 has none of the sonar fields.
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertTrue(old.wall_sonar)
        XCTAssertEqual(old.wall_sonar_volume, 0.5)
        // Out-of-range values are clamped, not trusted.
        let wild = try JSONDecoder().decode(Settings.self, from: Data(#"{"wall_sonar_range":99,"wall_sonar_volume":4}"#.utf8))
        XCTAssertEqual(wild.wall_sonar_range, WallSonar.maxRange)
        XCTAssertEqual(wild.wall_sonar_volume, 1)
    }

    func testTurnInPlaceAndScanAndMenuWrap() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-sonar-\(UUID().uuidString).json")
        let host = MockHost()
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.instant = true
        app.d.started = true
        app.d.map = "whangarei_home"; app.d.x = 2; app.d.y = 2; app.d.facing = .south
        app.enterWorld()
        let start = app.pos
        app.keyDown(KeyEvent(.char(",")))   // turn left: south -> east, no step
        XCTAssertEqual(app.d.facing, .east)
        XCTAssertEqual(app.pos, start)
        app.keyDown(KeyEvent(.char(".")))   // turn right: east -> south
        XCTAssertEqual(app.d.facing, .south)
        XCTAssertEqual(app.pos, start)
        // Beacon scan announces distance and bearing, nearest first.
        let scan = app.scanText()
        XCTAssertTrue(scan.contains("steps") || scan.contains("right here") || scan == "Nothing nearby.", scan)
        // Menus wrap at both ends.
        let m = MenuScreen(app, "Wrap", [MenuItem("One"), MenuItem("Two"), MenuItem("Three")])
        app.push(m)
        m.key(KeyEvent(.up))
        XCTAssertEqual(m.i, 2)
        m.key(KeyEvent(.down))
        XCTAssertEqual(m.i, 0)
    }

    func testShopBuySellQuantity() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-shop-\(UUID().uuidString).json")
        let host = MockHost()
        host.useFallbackText = false
        let app = GameApp(store: SaveStore(url: url), host: host)
        app.instant = true
        app.d.started = true
        app.d.money = 100; app.d.moneyCents = 0
        app.enterWorld()
        app.openShop("dairy")
        guard let shop = app.stack.last as? MenuScreen else { XCTFail("no shop menu"); return }
        shop.rebuild()
        // Find the pie (661 cents), open its buy/sell menu.
        guard let pieIndex = shop.items.firstIndex(where: { $0.label().hasPrefix("Mince and cheese pie") }) else {
            XCTFail("pie not stocked: \(shop.items.map { $0.label() })"); return
        }
        shop.i = pieIndex
        shop.key(KeyEvent(.enter))
        guard let itemMenu = app.stack.last as? MenuScreen else { XCTFail("no item menu"); return }
        itemMenu.rebuild()
        // Buy a quantity: answer 3.
        host.textAnswers = ["3"]
        guard let buyQty = itemMenu.items.firstIndex(where: { $0.label() == "Buy a quantity" }) else { XCTFail("no buy quantity"); return }
        itemMenu.i = buyQty
        itemMenu.key(KeyEvent(.enter))
        XCTAssertEqual(app.d.count("pie"), 3)
        XCTAssertEqual(app.d.totalMoneyCents, 10000 - 3 * 661)
        // Sell a quantity: answer 2 at half price (330 cents each).
        itemMenu.rebuild()
        host.textAnswers = ["2"]
        guard let sellQty = itemMenu.items.firstIndex(where: { $0.label() == "Sell a quantity" }) else { XCTFail("no sell quantity"); return }
        itemMenu.i = sellQty
        itemMenu.key(KeyEvent(.enter))
        XCTAssertEqual(app.d.count("pie"), 1)
        XCTAssertEqual(app.d.totalMoneyCents, 10000 - 3 * 661 + 2 * 330)
        // Buying more than you can afford changes nothing.
        itemMenu.rebuild()
        host.textAnswers = ["99"]
        itemMenu.i = buyQty
        itemMenu.key(KeyEvent(.enter))
        XCTAssertEqual(app.d.count("pie"), 1)
    }

    func testMaterialBumpEarcons() {
        XCTAssertEqual(GameApp.bumpSound(tile: "T", name: "a tree"), "bump_tree")
        XCTAssertEqual(GameApp.bumpSound(tile: "~", name: "deep water"), "bump_water")
        XCTAssertEqual(GameApp.bumpSound(tile: "#", name: "a stone wall"), "bump_stone")
        XCTAssertEqual(GameApp.bumpSound(tile: "#", name: "a wooden table"), "bump_wood")
        XCTAssertEqual(GameApp.bumpSound(tile: "#", name: "a metal gate"), "bump_metal")
        XCTAssertEqual(GameApp.bumpSound(tile: "#", name: "a glass window"), "bump_glass")
        XCTAssertEqual(GameApp.bumpSound(tile: "#", name: "a wall"), "bump")
    }
}
