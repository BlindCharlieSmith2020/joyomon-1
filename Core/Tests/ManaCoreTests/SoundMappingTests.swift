// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class SoundMappingTests: XCTestCase {
    private func tempRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("joyomon-map-\(UUID().uuidString)/Sounds", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    private func write(_ text: String, _ url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    func testParseAcceptsEqualsTabAndComments() {
        let parsed = SoundMapping.parse("""
        # my pack
        step_grass_0 = Footsteps/Grass Walk 01.wav
        door_open\tDoors/Old Door.wav
        not_a_sound = x.wav
        broken line
        """)
        XCTAssertEqual(parsed.entries.map { $0.key }, ["step_grass_0", "door_open"])
        XCTAssertEqual(parsed.entries.first?.path, "Footsteps/Grass Walk 01.wav")
        XCTAssertEqual(parsed.problems.count, 2)
        XCTAssertEqual(parsed.problems.first?.line, 4)
    }

    func testResolveMapsOwnNamesAndReportsProblems() throws {
        let root = try tempRoot()
        defer { try? FileManager.default.removeItem(at: root.deletingLastPathComponent()) }
        try write("x", root.appendingPathComponent("Footsteps/Grass Walk 01.wav"))
        try write("""
        step_grass_0 = Footsteps/Grass Walk 01.wav
        door_open = Doors/Missing.wav
        shop_bell = ../outside.wav
        menu_move = Bells/click.ogg
        """, root.appendingPathComponent("sound-map.txt"))
        let result = SoundMapping.resolve(root: root, pack: "Default")
        XCTAssertEqual(result.mappedCount, 1)
        XCTAssertEqual(result.files["step_grass_0"]?.lastPathComponent, "Grass Walk 01.wav")
        XCTAssertEqual(result.problems.count, 3)
        XCTAssertTrue(result.report.contains("1 of your own files mapped"))
        XCTAssertTrue(result.report.contains("line 2"))
    }

    func testMappedFileWinsOverSameNamedFileAndPackMapWins() throws {
        let root = try tempRoot()
        defer { try? FileManager.default.removeItem(at: root.deletingLastPathComponent()) }
        try write("x", root.appendingPathComponent("step_grass_0.wav"))
        try write("x", root.appendingPathComponent("My pack/Chosen Grass.wav"))
        try write("step_grass_0 = Chosen Grass.wav",
                  root.appendingPathComponent("My pack/sound-map.txt"))
        let pack = SoundCatalog.customIndexWithMap(root: root, pack: "My pack")
        XCTAssertEqual(pack.index["step_grass_0"]?.lastPathComponent, "Chosen Grass.wav")
        XCTAssertEqual(pack.map.mappedCount, 1)
        // Default has no map, so the same-named file is used and nothing is mapped.
        let def = SoundCatalog.customIndexWithMap(root: root, pack: "Default")
        XCTAssertEqual(def.index["step_grass_0"]?.lastPathComponent, "step_grass_0.wav")
        XCTAssertNil(def.map.mapFile)
        XCTAssertEqual(def.map.report, "")
    }

    func testPreviewCategoriesCoverEverySound() {
        let cats = SoundMapping.previewCategories
        XCTAssertEqual(cats.reduce(0) { $0 + $1.rows.count }, SoundCatalog.rows.count)
        XCTAssertEqual(cats.first?.folder, "footsteps")
        XCTAssertTrue(cats.contains { $0.title == "Joyomon calls" })
    }

    func testSoundListExplainsMapping() {
        let text = SoundCatalog.soundListText(version: "test", build: 1)
        XCTAssertTrue(text.contains("sound-map.txt"))
        XCTAssertTrue(text.contains("sound_map_tool.py"))
        XCTAssertTrue(text.contains("must not copy a whole huge library"))
    }
}
