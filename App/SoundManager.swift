// SPDX-License-Identifier: GPL-2.0-or-later
// Custom sounds and music: the Sounds folder in the Files app (On My iPad > Joyomon > Sounds). A file with
// the same name as a built-in sound replaces it; subfolders are sound packs. Sound list.txt names every sound.
import Foundation
import ManaCore

final class SoundManager {
    let fm = FileManager.default
    let audio: AudioEngine
    var pack = "default"
    private(set) var overridden = 0
    private(set) var custom: [String: URL] = [:]
    /// Diagnostics from the last load, spoken by Reload sounds.
    private(set) var effectivePack = "default"
    private(set) var packMissing = false
    private(set) var ignoredCustom = 0
    private(set) var soundFontFound: URL?
    private(set) var soundMap = SoundMapResult()
    /// Set when the previous session never marked itself finished: a crash,
    /// a jetsam kill, or a force-close. Spoken once at launch and in Reload.
    private(set) var previousSessionReport: String?
    private var sessionChecked = false

    init(audio: AudioEngine) { self.audio = audio }

    var documents: URL { fm.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    var root: URL { documents.appendingPathComponent("Sounds", isDirectory: true) }
    var bundled: URL? { Bundle.main.url(forResource: "Sounds", withExtension: nil) }

    func prepareFolder() {
        try? fm.createDirectory(at: root, withIntermediateDirectories: true)
        let list = root.appendingPathComponent(SoundCatalog.listName)
        try? SoundCatalog.soundListText(version: APP_VERSION, build: APP_BUILD).data(using: .utf8)?.write(to: list, options: .atomic)
    }

    private var bundledIndex: [String: URL]?
    func bundledURL(_ key: String) -> URL? {
        if bundledIndex == nil, let b = bundled {
            bundledIndex = SoundCatalog.index(folders: [b])
        }
        return bundledIndex?[key.lowercased()]
    }

    /// Load all sounds. Returns what to say if something went wrong (nil when all is well).
    /// Old copies of the built-in sounds left in the Sounds folder by an earlier version (sideloading keeps it).
    private(set) var movedOldCopies = 0

    /// "Sounds/music/midi" style path for spoken diagnostics.
    func relative(_ url: URL) -> String {
        let rel = url.pathComponents.dropFirst(root.pathComponents.count)
        return (["Sounds"] + rel).joined(separator: "/")
    }

    private var sessionFile: URL { documents.appendingPathComponent("joyomon-session.txt") }

    /// Heartbeat: rewritten every minute and on Reload with footprint and
    /// headroom, so after a crash the last numbers survive to be read aloud.
    func heartbeat() {
        let text = "running\nversion \(APP_VERSION) build \(APP_BUILD)\nfootprintMB \(AudioEngine.footprintMB())\nheadroomMB \(AudioEngine.headroomMB())\nmusic \(audio.musicKey ?? "none")\n"
        try? text.data(using: .utf8)?.write(to: sessionFile, options: .atomic)
    }

    private func checkPreviousSession() {
        guard !sessionChecked else { return }
        sessionChecked = true
        if let old = try? String(contentsOf: sessionFile, encoding: .utf8), old.hasPrefix("running") {
            let lines = old.split(separator: "\n").dropFirst().joined(separator: ", ")
            previousSessionReport = "The last Joyomon session ended unexpectedly, which usually means iOS killed the game for memory, it crashed, or it was force-closed. Last heartbeat: \(lines). For the exact reason, open iOS Settings, Privacy and Security, Analytics and Improvements, Analytics Data, and look for a JetsamEvent or LiveContainer log from that time; sharing that file tells us precisely. Reload sounds now reports memory headroom, so we can watch it shrink before it happens."
        }
        heartbeat()
    }

    func load() -> String? {
        prepareFolder()
        checkPreviousSession()
        let moved = SoundMigration.moveOldBuiltInCopies(soundsRoot: root)
        if moved.ran { movedOldCopies = moved.moved.count }
        // A chosen pack whose folder is gone must not silently mean built-ins only.
        let resolved = SoundCatalog.resolvedPack(root: root, pack: pack)
        effectivePack = resolved.pack
        packMissing = resolved.missing
        // Scoped for Default: exported old built-ins in Sounds/Default, the backup
        // folder and unselected packs must not shadow the current built-in sounds.
        // MIDI files and the soundfont are searched in the whole Sounds tree.
        let withMap = SoundCatalog.customIndexWithMap(root: root, pack: effectivePack)
        let idx = withMap.index
        soundMap = withMap.map
        audio.midiUrls = SoundCatalog.customMidiIndex(root: root, pack: effectivePack)
        soundFontFound = SoundCatalog.customSoundFont(root: root, pack: effectivePack)
        let sfError = audio.midi.setSoundFont(soundFontFound)
        ignoredCustom = SoundCatalog.ignoredCustomCount(root: root, pack: effectivePack)
        var urls = [String: URL]()
        overridden = 0
        custom = [:]
        for key in SoundCatalog.keys {
            if let u = idx[key.lowercased()] { urls[key] = u; custom[key] = u; overridden += 1 }
            else if let b = bundledURL(key) { urls[key] = b }
        }
        let wasMusic = audio.musicKey
        let wasAmbience = audio.ambKey
        audio.customKeys = Set(custom.keys)
        let failed = audio.load(urls)
        var fellBack = [String]()
        var still = [String]()
        for k in failed {
            if let b = bundledURL(k), urls[k] != b, audio.replace(k, b) { fellBack.append(k); custom[k] = nil; overridden -= 1 } else { still.append(k) }
        }
        // audio.load stops everything; restart what was playing so Reload sounds
        // (or changing pack) immediately switches the current track to MIDI or
        // back, instead of leaving the old source playing until the track changes.
        if let m = wasMusic { audio.music(m) }
        if let a = wasAmbience { audio.ambience(a) }
        var problems = [String]()
        if packMissing {
            problems.append("Sound pack \(pack) no longer exists in the Sounds folder, so the Default sounds are being used. Choose a sound pack in Settings, or put the folder back.")
        }
        if audio.midi.hasSoundFont && audio.midiUrls.isEmpty {
            problems.append("Found your soundfont \(soundFontFound.map { relative($0) } ?? "") but no MIDI music files anywhere in the Sounds folder, so the built-in music is used.")
        }
        if !fellBack.isEmpty {
            problems.append("Could not play \(fellBack.count) custom sound\(fellBack.count == 1 ? "" : "s"), so the built-in one is used: \(fellBack.prefix(8).joined(separator: ", ")). Use WAV, M4A, MP3, AAC, CAF, AIFF or FLAC; OGG does not work on iOS.")
        }
        if !still.isEmpty { problems.append("Could not load \(still.count) sounds: \(still.prefix(8).joined(separator: ", ")).") }
        if let sfError { problems.append(sfError) }
        else if !audio.midiUrls.isEmpty && !audio.midi.hasSoundFont {
            problems.append("Found \(audio.midiUrls.count) MIDI music file\(audio.midiUrls.count == 1 ? "" : "s") but no soundfont.sf2, so the built-in music is used. Put your SF2 soundfont in Sounds, music, midi.")
        }
        return problems.isEmpty ? nil : problems.joined(separator: " ")
    }

    func reload() -> String {
        let problem = load()
        let packName = (effectivePack.lowercased() == "default" ? "Default" : effectivePack)
        var text = "Sounds reloaded. Joyomon version \(APP_VERSION) build \(APP_BUILD), enhanced built-in sounds \(SoundMigration.builtinSoundsVersion). Pack: \(packName). \(overridden) of \(SoundCatalog.keys.count) sounds and music tracks come from the Sounds folder; the rest are the enhanced built-in sounds."
        if overridden > 0 {
            text += " Those \(overridden) custom files replace the enhanced built-ins, so they will sound like your files, not the new sounds."
        }
        // Door/beacon overrides named exactly (1.4.20): Charlie reported
        // pack v2 doors/beacons sounding unchanged, so Reload must prove
        // which pack and how many per-building slots it actually loaded.
        let kinds = BuildingKind.allCasesForSounds
        let beaconCount = kinds.filter { custom[BuildingDoorSounds.beaconKey($0)] != nil }.count
        let openCount = kinds.filter { custom[BuildingDoorSounds.openKey($0)] != nil }.count
        let closeCount = kinds.filter { custom[BuildingDoorSounds.closeKey($0)] != nil }.count
        text += " Selected pack folder: \(packName). Per-building door beacons loaded from that pack: \(beaconCount) of \(kinds.count). Per-building door open sounds: \(openCount) of \(kinds.count). Per-building door close sounds: \(closeCount) of \(kinds.count)."
        text += " Generic loop_door: \(custom["loop_door"] != nil ? "your file" : "generated"). Generic door_open: \(custom["door_open"] != nil ? "your file" : "built-in"). Generic door_close: \(custom["door_close"] != nil ? "your file" : "built-in"). Healing counter loop_healing: \(custom["loop_healing"] != nil ? "your file" : "generated"). Shop counter loop_shop: \(custom["loop_shop"] != nil ? "your file" : "generated")."
        if beaconCount < kinds.count {
            text += " Missing per-building beacons fall back to generic loop_door if supplied, otherwise the generated wide-pitch pattern for that building."
        }
        let coverage = SoundCatalog.midiCoverage(suppliedKeys: audio.midiUrls.keys)
        // Always report MIDI and soundfont, found or not: silence here is what made
        // "still plays the defaults, not even MIDIs" impossible to diagnose by ear.
        text += " " + coverage.report
        if let firstMidi = coverage.supplied.first, let u = audio.midiUrls[firstMidi] {
            text += " MIDI files found in \(relative(u.deletingLastPathComponent()))."
        }
        if audio.midi.hasSoundFont, let sf = audio.midi.soundFontURL {
            text += " Soundfont: \(relative(sf))."
        } else if soundFontFound == nil {
            text += " No soundfont file found anywhere in the Sounds folder."
        }
        if !soundMap.report.isEmpty { text += " " + soundMap.report }
        if SoundCatalog.lastScanTruncated {
            text += " The Sounds folder holds more than \(SoundMapping.scanLimit) files, so the name scan stopped early; mapped files are still found by their exact path. Copy only the files you use, not a whole library."
        }
        if ignoredCustom > 0 {
            text += " \(ignoredCustom) replacement sound file\(ignoredCustom == 1 ? "" : "s") in the Default export, the old-sounds backup or unselected packs are being ignored, so they cannot hide the built-in sounds."
        }
        if let m = audio.musicKey {
            if audio.midi.currentKey == m {
                text += " The current music, \(m), is playing as MIDI through your soundfont."
            } else if audio.midiUrls[m.lowercased()] != nil {
                text += " The current music, \(m), has a MIDI file but is playing the built-in track\(audio.midi.lastError.map { ": " + $0 } ?? ".")."
            } else {
                text += " The current music, \(m), is the built-in track; no MIDI file for it was found."
            }
        }
        text += " " + audio.diagnosticsText()
        heartbeat()
        if let r = previousSessionReport { text += " " + r }
        if let p = problem { text += " " + p }
        return text
    }

    func describe(_ key: String) -> String {
        if let mid = audio.midiUrls[key.lowercased()], audio.midi.hasSoundFont {
            return "Your MIDI music: \(relative(mid)), through \(audio.midi.soundFontURL.map { relative($0) } ?? "your soundfont")."
        }
        guard let u = custom[key] else {
            if WallSonar.slotKeys.contains(key) || key.hasPrefix("svc_") || key.hasPrefix("travel_") || key.hasPrefix("env_") || BeyondRealisticSounds.keys.contains(key) || BuildingDoorSounds.keys.contains(key) || key == "sleep_breath" || (key.hasPrefix("amb_") && bundledURL(key) == nil) {
                return "Generated by the game: no file is bundled for \(key). Put \(key).wav in the Sounds folder and Reload sounds to use your own."
            }
            if key.hasPrefix("step_") {
                return "Built-in recorded CC0 heel-toe footstep: clothing rustle, heel strike, sole roll, surface grains and toe-off, with no added sine tone. To use your own recording, put \(key).wav in Sounds or Sounds/footsteps, or map it in sound-map.txt, then Reload sounds."
            }
            return "Built-in sound: the CC0 sound pack that came with the game."
        }
        let packName = (effectivePack.lowercased() == "default" ? "Default" : effectivePack)
        if soundMap.files[key.lowercased()] == u { return "Your mapped sound for \(key): \(relative(u)), chosen in sound-map.txt. Selected pack: \(packName)." }
        return "Your sound for \(key), selected pack \(packName), exact path \(relative(u))."
    }

    func packs() -> [String] { SoundCatalog.listPacks(root: root) }

    func exportDefaults() -> String {
        prepareFolder()
        let dest = root.appendingPathComponent("Default", isDirectory: true)
        try? fm.createDirectory(at: dest, withIntermediateDirectories: true)
        var n = 0, skipped = 0
        for key in SoundCatalog.keys {
            guard let src = bundledURL(key), let b = bundled else { continue }
            let rel = String(src.path.dropFirst(b.path.count + 1))
            let d = dest.appendingPathComponent(rel)
            try? fm.createDirectory(at: d.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fm.fileExists(atPath: d.path) { skipped += 1; continue }
            if (try? fm.copyItem(at: src, to: d)) != nil { n += 1 }
        }
        var t = "Exported \(n) default sounds and music tracks to Sounds, Default, in the Files app."
        if skipped > 0 { t += " \(skipped) were already there and were left alone, so they may be from an older version; delete the Default folder and export again for fresh copies." }
        return t + " Sounds are organised into category folders there. The Default folder is only for listening: it never replaces a sound. To change one, put a file with the same name in the Sounds folder or its category folder, or make a subfolder as a sound pack, then choose Reload sounds."
    }

    func folderText() -> String {
        "Open the Files app, then On My iPad or On My iPhone, then Joyomon, then Sounds. Sound list.txt there names all \(SoundCatalog.keys.count) sounds and music tracks, grouped by category folder. A file named like a sound, for example call_tui.wav or mus_battle_wild.m4a, replaces it. For MIDI music, put your soundfont.sf2 and mus_ MIDI files in Sounds, music, midi. A subfolder that is not a category folder is a sound pack you can choose in Settings. MIDI files and the soundfont are found anywhere in the Sounds folder, whichever pack is chosen. \(overridden) are custom right now. Reload sounds reports the version, pack, MIDI count, soundfont and where they were found. To use your own library without renaming files, copy only the files you choose and add sound-map.txt lines like step_grass_0 = Footsteps/Grass Walk 01.wav; Sound list.txt and docs/OWN-SOUNDS.md explain the mapping tool for a huge library."
    }
}
