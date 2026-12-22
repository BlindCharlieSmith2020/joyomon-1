// SPDX-License-Identifier: GPL-2.0-or-later
// 1.2.1 build 5: old exported copies of the built-in sounds must not hide the CC0 pack.
import XCTest
@testable import ManaCore

final class SoundMigrationTests: XCTestCase {
    func tempDir() -> URL {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("mm3-snd-\(UUID().uuidString)", isDirectory: true)
        try! FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    func oldFile(_ name: String) -> Data {
        // Any bytes are fine for the test if we put the matching hash in... we can't, so use the real old files from git? Use repository backup if present.
        let backup = URL(fileURLWithPath: "/workspace/manamon3-work/sounds-before-cc0/\(name)")
        return (try? Data(contentsOf: backup)) ?? Data()
    }

    func testSHA256MatchesKnownAnswers() {
        XCTAssertEqual(SHA256Hex.of(Data("abc".utf8)), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        XCTAssertEqual(SHA256Hex.of(Data()), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        #if canImport(CryptoKit)
        // nothing extra
        #endif
        XCTAssertEqual(PureSHA256.hex(Array("abc".utf8)), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    func testOldCopiesAreMovedAndOwnSoundsKept() throws {
        let root = tempDir()
        let fm = FileManager.default
        let def = root.appendingPathComponent("Default", isDirectory: true)
        let pack = root.appendingPathComponent("My pack", isDirectory: true)
        try fm.createDirectory(at: def, withIntermediateDirectories: true)
        try fm.createDirectory(at: pack, withIntermediateDirectories: true)
        let old = oldFile("menu_select.wav")
        try XCTSkipIf(old.isEmpty, "old sound backup not on this machine")
        XCTAssertEqual(SHA256Hex.of(old), OldSoundHashes.byFile["menu_select.wav"])
        // old copies: in Sounds, in Default, in a pack
        try old.write(to: root.appendingPathComponent("menu_select.wav"))
        try old.write(to: def.appendingPathComponent("menu_select.wav"))
        try oldFile("mus_title.m4a").write(to: pack.appendingPathComponent("mus_title.m4a"))
        // Charlie's own sound with the same name in another slot, and a changed file
        try Data("my own sound".utf8).write(to: root.appendingPathComponent("menu_move.wav"))
        let r = SoundMigration.moveOldBuiltInCopies(soundsRoot: root)
        XCTAssertTrue(r.ran)
        XCTAssertEqual(Set(r.moved), ["menu_select.wav", "Default/menu_select.wav", "My pack/mus_title.m4a"])
        XCTAssertFalse(fm.fileExists(atPath: root.appendingPathComponent("menu_select.wav").path))
        XCTAssertFalse(fm.fileExists(atPath: def.appendingPathComponent("menu_select.wav").path))
        XCTAssertTrue(fm.fileExists(atPath: root.appendingPathComponent("menu_move.wav").path))
        let backup = root.appendingPathComponent(SoundMigration.backupFolderName)
        XCTAssertTrue(fm.fileExists(atPath: backup.appendingPathComponent("menu_select.wav").path))
        XCTAssertTrue(fm.fileExists(atPath: backup.appendingPathComponent("Default/menu_select.wav").path))
        // Runs once: a second run does nothing, even if an old copy is put back on purpose.
        try old.write(to: root.appendingPathComponent("menu_select.wav"))
        let again = SoundMigration.moveOldBuiltInCopies(soundsRoot: root)
        XCTAssertFalse(again.ran)
        XCTAssertTrue(fm.fileExists(atPath: root.appendingPathComponent("menu_select.wav").path))
    }

    func testBundledSoundsAreTheCC0Pack() throws {
        // Every bundled sound in the repo differs from the old built-in one.
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/Sounds")
        var checked = 0
        let bundled = SoundCatalog.index(folders: [dir])
        for (name, oldHash) in OldSoundHashes.byFile {
            let stem = (name as NSString).deletingPathExtension.lowercased()
            guard let url = bundled[stem], let data = try? Data(contentsOf: url) else { XCTFail("missing \(name)"); continue }
            XCTAssertNotEqual(SHA256Hex.of(data), oldHash, "\(name) is still the old built-in sound")
            checked += 1
        }
        XCTAssertEqual(checked, 310)
    }

    func testMidiCoverageReportsAll33Tracks() {
        XCTAssertEqual(SoundCatalog.musicKeys.count, 33)
        let partial = SoundCatalog.midiCoverage(suppliedKeys: ["mus_title", "MUS_BATTLE_WILD", "mus_not_a_track"])
        XCTAssertEqual(partial.supplied, ["mus_title", "mus_battle_wild"])
        XCTAssertEqual(partial.missing.count, 31)
        XCTAssertEqual(partial.unknown, ["mus_not_a_track"])
        XCTAssertTrue(partial.report.contains("2 of 33"))
        XCTAssertTrue(partial.report.contains("mus_auckland.mid"))
        let complete = SoundCatalog.midiCoverage(suppliedKeys: SoundCatalog.musicKeys)
        XCTAssertTrue(complete.isComplete)
        XCTAssertTrue(complete.report.contains("complete"))
        XCTAssertTrue(SoundCatalog.soundListText(version: "test", build: 1).contains("[ ] mus_title.mid"))
    }

    func testCategoryFoldersIndexRecursivelyAndAreNotPacks() throws {
        let root = tempDir()
        let fm = FileManager.default
        for sub in ["music/midi", "calls", "My pack/battle"] {
            try fm.createDirectory(at: root.appendingPathComponent(sub), withIntermediateDirectories: true)
        }
        try Data("x".utf8).write(to: root.appendingPathComponent("call_tui.wav"))
        try Data("x".utf8).write(to: root.appendingPathComponent("calls/call_kea.wav"))
        try Data("x".utf8).write(to: root.appendingPathComponent("music/midi/mus_battle_wild.mid"))
        try Data("x".utf8).write(to: root.appendingPathComponent("music/midi/soundfont.sf2"))
        try Data("x".utf8).write(to: root.appendingPathComponent("My pack/battle/hit_plain.wav"))
        let idx = SoundCatalog.index(folders: [root])
        XCTAssertNotNil(idx["call_tui"])
        XCTAssertNotNil(idx["call_kea"])
        XCTAssertEqual(SoundCatalog.midiIndex(folders: [root])["mus_battle_wild"]?.lastPathComponent, "mus_battle_wild.mid")
        XCTAssertEqual(SoundCatalog.soundFont(folders: [root])?.lastPathComponent, "soundfont.sf2")
        XCTAssertEqual(SoundCatalog.listPacks(root: root), ["Default", "My pack"])
        XCTAssertEqual(SoundCatalog.folder(for: "mus_battle_wild"), "music/battle")
        XCTAssertEqual(SoundCatalog.folder(for: "mus_title"), "music/overworld")
    }

    func testDefaultPackIgnoresExportedOldSoundsAndUnselectedPacks() throws {
        // Exported copies of older built-ins (Sounds/Default/footsteps/...) and
        // unselected packs used to shadow newer built-in sounds, so an update
        // could sound exactly the same. Default must only see flat files and
        // category folders; a selected pack still sees its own tree.
        let root = tempDir()
        let fm = FileManager.default
        for sub in ["footsteps", "Default/footsteps", "My pack", SoundMigration.backupFolderName, "music/midi"] {
            try fm.createDirectory(at: root.appendingPathComponent(sub), withIntermediateDirectories: true)
        }
        try Data("mine".utf8).write(to: root.appendingPathComponent("footsteps/step_grass_0.wav"))
        try Data("old export".utf8).write(to: root.appendingPathComponent("Default/footsteps/step_grass_1.wav"))
        try Data("old export".utf8).write(to: root.appendingPathComponent("Default/door_open.wav"))
        try Data("pack".utf8).write(to: root.appendingPathComponent("My pack/step_grass_2.wav"))
        try Data("backup".utf8).write(to: root.appendingPathComponent("\(SoundMigration.backupFolderName)/shop_bell.wav"))
        try Data("x".utf8).write(to: root.appendingPathComponent("music/midi/mus_title.mid"))
        try Data("x".utf8).write(to: root.appendingPathComponent("music/midi/soundfont.sf2"))
        let idx = SoundCatalog.customIndex(root: root, pack: "Default")
        XCTAssertNotNil(idx["step_grass_0"])
        XCTAssertNil(idx["step_grass_1"], "exported old copy must not shadow the built-in")
        XCTAssertNil(idx["door_open"])
        XCTAssertNil(idx["step_grass_2"], "unselected pack must not shadow the built-in")
        XCTAssertNil(idx["shop_bell"], "backup folder must not shadow the built-in")
        XCTAssertNotNil(SoundCatalog.customMidiIndex(root: root, pack: "Default")["mus_title"])
        XCTAssertEqual(SoundCatalog.customSoundFont(root: root, pack: "Default")?.lastPathComponent, "soundfont.sf2")
        let packIdx = SoundCatalog.customIndex(root: root, pack: "My pack")
        XCTAssertNotNil(packIdx["step_grass_2"])
        XCTAssertNil(packIdx["step_grass_0"])
    }

    func testMigrationMovesNestedExportedOldCopies() throws {
        let root = tempDir()
        let fm = FileManager.default
        let nested = root.appendingPathComponent("Default/footsteps", isDirectory: true)
        try fm.createDirectory(at: nested, withIntermediateDirectories: true)
        let old = oldFile("menu_select.wav")
        try XCTSkipIf(old.isEmpty, "old sound backup not on this machine")
        try old.write(to: nested.appendingPathComponent("menu_select.wav"))
        let r = SoundMigration.moveOldBuiltInCopies(soundsRoot: root)
        XCTAssertTrue(r.ran)
        XCTAssertEqual(r.moved, ["Default/footsteps/menu_select.wav"])
        XCTAssertFalse(fm.fileExists(atPath: nested.appendingPathComponent("menu_select.wav").path))
    }

    func testMidiAndSoundFontFoundAnywhereWhateverPackIsChosen() throws {
        // Charlie, 1.3.3 build 9: "still plays the defaults, not even MIDIs",
        // Reload 0 of 353. The category scoping hid MIDIs outside category
        // folders, and choosing a pack cut off music/midi entirely.
        let root = tempDir()
        let fm = FileManager.default
        for sub in ["midi", "music/midi", "My pack", "Default"] {
            try fm.createDirectory(at: root.appendingPathComponent(sub), withIntermediateDirectories: true)
        }
        try Data("x".utf8).write(to: root.appendingPathComponent("midi/mus_title.mid"))
        try Data("x".utf8).write(to: root.appendingPathComponent("midi/soundfont.sf2"))
        try Data("x".utf8).write(to: root.appendingPathComponent("music/midi/mus_home.mid"))
        try Data("x".utf8).write(to: root.appendingPathComponent("My pack/mus_clinic.mid"))
        try Data("x".utf8).write(to: root.appendingPathComponent("Default/step_grass_0.wav"))
        for pack in ["Default", "My pack"] {
            let midis = SoundCatalog.customMidiIndex(root: root, pack: pack)
            XCTAssertNotNil(midis["mus_title"], "Sounds/midi must be found, pack \(pack)")
            XCTAssertNotNil(midis["mus_home"], "music/midi must survive choosing a pack")
            XCTAssertNotNil(midis["mus_clinic"])
            XCTAssertEqual(SoundCatalog.customSoundFont(root: root, pack: pack)?.lastPathComponent, "soundfont.sf2")
        }
        // music/midi wins over Sounds/midi for the same track.
        try Data("x".utf8).write(to: root.appendingPathComponent("music/midi/mus_title.mid"))
        XCTAssertTrue(SoundCatalog.customMidiIndex(root: root, pack: "Default")["mus_title"]!.path.contains("music/midi"))
        // Ignored replacement audio is counted for the Reload report.
        XCTAssertEqual(SoundCatalog.ignoredCustomCount(root: root, pack: "Default"), 1)
    }

    func testMissingChosenPackFallsBackToDefaultLoudly() throws {
        let root = tempDir()
        let fm = FileManager.default
        try fm.createDirectory(at: root.appendingPathComponent("music/midi"), withIntermediateDirectories: true)
        try Data("x".utf8).write(to: root.appendingPathComponent("music/midi/mus_title.mid"))
        let gone = SoundCatalog.resolvedPack(root: root, pack: "Deleted pack")
        XCTAssertEqual(gone.pack, "default")
        XCTAssertTrue(gone.missing)
        XCTAssertFalse(SoundCatalog.resolvedPack(root: root, pack: "Default").missing)
        XCTAssertNotNil(SoundCatalog.customMidiIndex(root: root, pack: gone.pack)["mus_title"])
    }
}
