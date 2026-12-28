// SPDX-License-Identifier: GPL-2.0-or-later
// User-replaceable sounds and music: the catalogue of built-in sounds, sound packs, file matching and
// Sound list.txt. A file whose name (ignoring the extension and upper or lower case) matches a built-in sound
// replaces it, and a subfolder of Sounds is a sound pack.
import Foundation

public struct SoundRow: Equatable {
    public let key: String
    public let desc: String
    public let loops: Bool
    public let ext: String
}

public enum SoundCatalog {
    public static let listName = "Sound list.txt"
    public static let exts = [".wav", ".m4a", ".mp3", ".aac", ".caf", ".aif", ".aiff", ".flac", ".ogg"]
    public static let midiExts = [".mid", ".midi"]
    /// Category folders inside Sounds. These organise sounds; they are never sound packs.
    public static let categoryFolders: Set<String> = ["music", "ambience", "calls", "footsteps", "battle",
                                                       "ui-and-world", "life-and-home", "attractions", "ipad"]

    /// The category folder a built-in sound lives in (filenames themselves never change).
    public static func folder(for key: String) -> String {
        let k = key.lowercased()
        if k.hasPrefix("mus_battle") || k.hasPrefix("mus_villain") || ["mus_gym", "mus_cup", "mus_gorse", "mus_silence", "mus_kindness"].contains(k) { return "music/battle" }
        if k.hasPrefix("mus_") { return "music/overworld" }
        if k.hasPrefix("jin_") || k == "advert_jingle" { return "music/jingles" }
        if k.hasPrefix("loop_") { return "ambience/loops" }
        if k.hasPrefix("amb_") || k.hasPrefix("env_") { return "ambience" }
        if k.hasPrefix("call_") { return "calls" }
        if k.hasPrefix("step_") { return "footsteps" }
        if k.hasPrefix("ride_") { return "attractions/rides" }
        if k.hasPrefix("zoo_") { return "attractions/zoo" }
        if k.hasPrefix("ipad_") || k.hasPrefix("asb_") || k.hasPrefix("touch_id_") || k == "update_done" { return "ipad" }
        let battle = ["move_", "hit_", "status_", "stat_", "pod_", "switch_"]
        if battle.contains(where: { k.hasPrefix($0) }) ||
           ["crit", "miss", "faint", "encounter_sting", "encourage", "evolve_shimmer", "learn", "level_up",
            "run_away", "type_change", "xp_tick"].contains(k) { return "battle" }
        if k.hasPrefix("wall_") || k == "land" || k == "water" { return "ui-and-world" }
        let ui = ["menu_", "item_", "gift_"]
        if ui.contains(where: { k.hasPrefix($0) }) ||
           ["buy", "dialog_next", "shop_bell", "poi_ping"].contains(k) { return "ui-and-world" }
        return "life-and-home"
    }
    /// Ship-empty Manamon-style sonar slots (1.4.0): no file is bundled.
    /// Put wall_north.wav etc. in the Sounds folder to use your own; with no
    /// file there the app generates the tone (north 220 Hz centre, south
    /// 146.83 Hz centre, west 440 Hz left, east 880 Hz right, land a soft
    /// high hiss, water bubbly). Preview sounds plays them either way.
    public static let sonarRows: [SoundRow] = [
        SoundRow(key: "wall_north", desc: "Wall sonar north, 220 hertz centre, louder nearer a wall north. Generated unless you supply wall_north.wav", loops: true, ext: "wav"),
        SoundRow(key: "wall_south", desc: "Wall sonar south, about 147 hertz centre, louder nearer a wall south. Generated unless you supply wall_south.wav", loops: true, ext: "wav"),
        SoundRow(key: "wall_west", desc: "Wall sonar west, 440 hertz in the left ear, louder nearer a wall west. Generated unless you supply wall_west.wav", loops: true, ext: "wav"),
        SoundRow(key: "wall_east", desc: "Wall sonar east, 880 hertz in the right ear, louder nearer a wall east. Generated unless you supply wall_east.wav", loops: true, ext: "wav"),
        SoundRow(key: "land", desc: "Land sonar hiss. Generated unless you supply land.wav", loops: true, ext: "wav"),
        SoundRow(key: "water", desc: "Water sonar, bubbly. Generated unless you supply water.wav", loops: true, ext: "wav"),
    ]
    public static let rows: [SoundRow] = {
        let base = (SoundData.rows + SoundData13.rows).map { SoundRow(key: $0[0], desc: $0[1], loops: $0[2] == "loops", ext: $0[3]) } + sonarRows
        var known = Set(base.map(\.key))
        var extra: [SoundRow] = []
        for row in BuildingSounds.catalogueRows + PhoneLifeSounds.catalogueRows + Realified.catalogueRows + BeaconSounds.catalogueRows + MaunuGate.catalogueRows + Optislim.catalogueRows + RealisticLayout.catalogueRows + KingdomHalls.catalogueRows + PhoneDial.catalogueRows + CyberAttack.catalogueRows + DeviceApps.catalogueRows + KindnessDetector.catalogueRows + Pets.catalogueRows + Villains.catalogueRows + MassiveUpdateSounds.catalogueRows + BeyondRealisticSounds.catalogueRows + BuildingDoorSounds.catalogueRows + RealityPortal.catalogueRows
        where !known.contains(row.key) {
            known.insert(row.key)
            extra.append(row)
        }
        return base + extra
    }()
    public static var keys: [String] { rows.map { $0.key } }
    /// Every looping music track that a supplied MIDI file can replace (33 tracks, including villain and kindness themes).
    public static var musicRows: [SoundRow] { rows.filter { $0.key.hasPrefix("mus_") } }
    public static var musicKeys: [String] { musicRows.map { $0.key } }

    public struct MidiCoverage: Equatable {
        public let supplied: [String]
        public let missing: [String]
        public let unknown: [String]
        public var total: Int { supplied.count + missing.count }
        public var isComplete: Bool { missing.isEmpty }
        /// Spoken Reload report. Missing tracks keep their built-in music.
        public var report: String {
            var text = "MIDI music: \(supplied.count) of \(total) tracks supplied"
            if missing.isEmpty { text += ", complete. Every music track will play as MIDI through your soundfont." }
            else { text += ". Missing \(missing.count), still using built-in music: " + missing.map { $0 + ".mid" }.joined(separator: ", ") + "." }
            if !unknown.isEmpty { text += " Ignored MIDI files with names that match no music track: " + unknown.map { $0 + ".mid" }.joined(separator: ", ") + "." }
            return text
        }
    }

    public static func midiCoverage(suppliedKeys: some Collection<String>) -> MidiCoverage {
        let suppliedSet = Set(suppliedKeys.map { $0.lowercased() })
        let known = musicKeys
        return MidiCoverage(
            supplied: known.filter { suppliedSet.contains($0) },
            missing: known.filter { !suppliedSet.contains($0) },
            unknown: suppliedSet.filter { !known.contains($0) }.sorted())
    }
    public static let byKey: [String: SoundRow] = Dictionary(uniqueKeysWithValues: rows.map { ($0.key, $0) })

    /// Which volume slider a sound uses.
    public static func category(_ key: String) -> String {
        if key.hasPrefix("mus_") || key.hasPrefix("jin_") { return "music" }
        if key.hasPrefix("amb_") || key.hasPrefix("loop_") { return "ambience" }
        if key.hasPrefix("call_") { return "voices" }
        return "sfx"
    }

    public static func packDirs(root: URL, pack: String) -> [URL] {
        let name = pack.trimmingCharacters(in: .whitespaces)
        // Default is the Sounds folder itself (flat files plus category folders). The
        // "Default" export folder, the old-sounds backup and unselected packs are NOT
        // part of it: exported copies of earlier built-in sounds there used to shadow
        // newer built-in sounds, so an update could sound exactly the same.
        if name.isEmpty || name.lowercased() == "default" { return [root] }
        return [root.appendingPathComponent(name)]
    }

    public static func isDefaultPack(_ pack: String) -> Bool {
        let name = pack.trimmingCharacters(in: .whitespaces)
        return name.isEmpty || name.lowercased() == "default"
    }

    public static func listPacks(root: URL, fm: FileManager = .default) -> [String] {
        var names = [String]()
        var seen: Set<String> = ["default"]
        let entries = (try? fm.contentsOfDirectory(atPath: root.path)) ?? []
        for name in entries.sorted(by: { $0.lowercased() < $1.lowercased() }) {
            if name.hasPrefix(".") || name.lowercased() == "default" || name == SoundMigration.backupFolderName ||
               categoryFolders.contains(name.lowercased()) { continue }
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: root.appendingPathComponent(name).path, isDirectory: &isDir), isDir.boolValue, !seen.contains(name.lowercased()) {
                seen.insert(name.lowercased())
                names.append(name)
            }
        }
        return ["Default"] + names
    }

    /// Every file under the given folders, recursively, so category folders and packs
    /// containing category folders both work. Flat files in the root keep working.
    /// With `scopedToCategories`, only flat files and files inside category folders of
    /// the first folder count: the Default export folder, the old-sounds backup and
    /// unselected sound packs inside Sounds are ignored, so stale copies there cannot
    /// shadow the built-in sounds. Sorted shallowest first, so a flat file in Sounds
    /// deterministically beats the same name inside a category folder.
    /// Names and paths only: scanning never opens or decodes an audio file, and
    /// it stops at SoundMapping.scanLimit entries so a huge library copied into
    /// Sounds cannot hang or exhaust the game. Mapped files are looked up
    /// directly by path and are not affected by the limit.
    private(set) public static var lastScanTruncated = false
    private static func allFiles(folders: [URL], fm: FileManager, scopedToCategories: Bool = false) -> [(folder: Int, url: URL)] {
        var out = [(Int, URL)]()
        for (fi, folder) in folders.enumerated() {
            guard let en = fm.enumerator(at: folder, includingPropertiesForKeys: [.isRegularFileKey],
                                         options: [.skipsHiddenFiles]) else { continue }
            for case let url as URL in en {
                if out.count >= SoundMapping.scanLimit { lastScanTruncated = true; break }
                guard (try? url.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true else { continue }
                if scopedToCategories && fi == 0 {
                    let rel = url.pathComponents.dropFirst(folder.pathComponents.count)
                    if rel.count > 1, let top = rel.first, !categoryFolders.contains(top.lowercased()) { continue }
                }
                out.append((fi, url))
            }
        }
        return out.sorted { ($0.0, $0.1.pathComponents.count, $0.1.path) < ($1.0, $1.1.pathComponents.count, $1.1.path) }
    }

    public static func index(folders: [URL], fm: FileManager = .default, scopedToCategories: Bool = false) -> [String: URL] {
        var ranked = [String: (Int, Int, Int, URL)]()  // stem -> (folder, depth, extension rank, url)
        for (fi, url) in allFiles(folders: folders, fm: fm, scopedToCategories: scopedToCategories) {
            let ext = url.pathExtension.isEmpty ? "" : "." + url.pathExtension.lowercased()
            guard let rank = exts.firstIndex(of: ext) else { continue }
            let rawStem = url.deletingPathExtension().lastPathComponent.lowercased()
            // Enhancement Kit original names (DoorOpen, fs_grass_hard1,
            // Whangarei) are recognised as their Joyomon slots.
            let stem = byKey[rawStem] != nil ? rawStem : (EnhancementKitAliases.byStem[rawStem] ?? rawStem)
            let depth = url.pathComponents.count
            if let cur = ranked[stem], (cur.0, cur.1, cur.2) <= (fi, depth, rank) { continue }
            ranked[stem] = (fi, depth, rank, url)
        }
        return ranked.mapValues { $0.3 }
    }

    /// The player's replacement sounds for the chosen pack. For Default, only the
    /// Sounds folder and its category folders count (see allFiles).
    public static func customIndex(root: URL, pack: String, fm: FileManager = .default) -> [String: URL] {
        customIndexWithMap(root: root, pack: pack, fm: fm).index
    }

    /// Replacement sounds with sound-map.txt applied: a mapped file wins over a
    /// same-named file, because the map is the player's explicit choice for
    /// that slot. The report names every map line that could not be used.
    public static func customIndexWithMap(root: URL, pack: String, fm: FileManager = .default)
        -> (index: [String: URL], map: SoundMapResult) {
        lastScanTruncated = false
        var idx = index(folders: packDirs(root: root, pack: pack), fm: fm, scopedToCategories: isDefaultPack(pack))
        let map = SoundMapping.resolve(root: root, pack: pack, fm: fm)
        for (key, url) in map.files { idx[key] = url }
        return (idx, map)
    }

    /// Custom MIDI music by key (mus_<key>.mid), anywhere in the folder tree.
    public static func midiIndex(folders: [URL], fm: FileManager = .default, scopedToCategories: Bool = false) -> [String: URL] {
        var out = [String: URL]()
        for (fi, url) in allFiles(folders: folders, fm: fm, scopedToCategories: scopedToCategories) {
            let ext = url.pathExtension.isEmpty ? "" : "." + url.pathExtension.lowercased()
            guard midiExts.contains(ext) else { continue }
            let stem = url.deletingPathExtension().lastPathComponent.lowercased()
            if out[stem] == nil || fi == 0 { out[stem] = url }
        }
        return out
    }

    /// MIDI music is searched in the WHOLE Sounds tree, whatever pack is chosen.
    /// The 1.3.2 category scoping (right for replacement audio, so stale Default
    /// exports cannot shadow built-ins) silently hid MIDIs put in Sounds/midi, in a
    /// pack folder, or anywhere else that is not a category folder, and choosing
    /// any sound pack cut off the MIDIs in music/midi entirely: the game fell back
    /// to built-in music with no explanation. Preference order: the chosen pack,
    /// then music/midi, then a midi folder, then shallowest.
    public static func customMidiIndex(root: URL, pack: String, fm: FileManager = .default) -> [String: URL] {
        var best = [String: (Int, Int, Int, String, URL)]()
        for (_, url) in allFiles(folders: [root], fm: fm) {
            let ext = url.pathExtension.isEmpty ? "" : "." + url.pathExtension.lowercased()
            guard midiExts.contains(ext) else { continue }
            let stem = url.deletingPathExtension().lastPathComponent.lowercased()
            let rel = url.pathComponents.dropFirst(root.pathComponents.count).map { $0.lowercased() }
            let inPack = !isDefaultPack(pack) && rel.first == pack.trimmingCharacters(in: .whitespaces).lowercased() ? 0 : 1
            let place = rel.dropLast().suffix(2) == ["music", "midi"] ? 0 : (rel.dropLast().last == "midi" ? 1 : 2)
            let score = (inPack, place, url.pathComponents.count, url.path, url)
            if let cur = best[stem], (cur.0, cur.1, cur.2, cur.3) <= (score.0, score.1, score.2, score.3) { continue }
            best[stem] = score
        }
        return best.mapValues { $0.4 }
    }

    /// The pack that will actually be used. A chosen pack whose folder was deleted
    /// or renamed used to index an empty folder: every sound and all MIDI silently
    /// fell back to built-ins. Now it falls back to Default, and says so.
    public static func resolvedPack(root: URL, pack: String, fm: FileManager = .default) -> (pack: String, missing: Bool) {
        if isDefaultPack(pack) { return ("default", false) }
        var isDir: ObjCBool = false
        let dir = root.appendingPathComponent(pack.trimmingCharacters(in: .whitespaces))
        if fm.fileExists(atPath: dir.path, isDirectory: &isDir), isDir.boolValue { return (pack, false) }
        return ("default", true)
    }

    /// Replacement-audio files sitting in folders the chosen pack ignores (the
    /// Default export, the old-sounds backup, unselected packs). They do not play;
    /// Reload reports the count so "my sounds are right there" has an answer.
    public static func ignoredCustomCount(root: URL, pack: String, fm: FileManager = .default) -> Int {
        let used = Set(customIndex(root: root, pack: pack, fm: fm).values.map { $0.path })
        var n = 0
        for (_, url) in allFiles(folders: [root], fm: fm) {
            let ext = url.pathExtension.isEmpty ? "" : "." + url.pathExtension.lowercased()
            guard exts.contains(ext), byKey[url.deletingPathExtension().lastPathComponent.lowercased()] != nil else { continue }
            if !used.contains(url.path) { n += 1 }
        }
        return n
    }

    /// The player's own SF2 soundfont: soundfont.sf2 preferred, else the first .sf2 found.
    public static func soundFont(folders: [URL], fm: FileManager = .default, scopedToCategories: Bool = false) -> URL? {
        let fonts = allFiles(folders: folders, fm: fm, scopedToCategories: scopedToCategories)
            .filter { $0.url.pathExtension.lowercased() == "sf2" }
            .sorted { ($0.0, $0.1.lastPathComponent.lowercased()) < ($1.0, $1.1.lastPathComponent.lowercased()) }
        return fonts.first { $0.1.lastPathComponent.lowercased() == "soundfont.sf2" }?.1 ?? fonts.first?.1
    }

    /// Like the MIDIs, the soundfont is searched in the whole Sounds tree whatever
    /// pack is chosen, preferring soundfont.sf2, then the chosen pack, then
    /// music/midi. A soundfont the scoping could not see meant silent fallback to
    /// built-in music even with every MIDI file present.
    public static func customSoundFont(root: URL, pack: String, fm: FileManager = .default) -> URL? {
        let fonts = allFiles(folders: [root], fm: fm)
            .filter { $0.url.pathExtension.lowercased() == "sf2" }
            .map { entry -> (Int, Int, Int, Int, String, URL) in
                let url = entry.url
                let rel = url.pathComponents.dropFirst(root.pathComponents.count).map { $0.lowercased() }
                let named = url.lastPathComponent.lowercased() == "soundfont.sf2" ? 0 : 1
                let inPack = !isDefaultPack(pack) && rel.first == pack.trimmingCharacters(in: .whitespaces).lowercased() ? 0 : 1
                let place = rel.dropLast().suffix(2) == ["music", "midi"] ? 0 : (rel.dropLast().last == "midi" ? 1 : 2)
                return (named, inPack, place, url.pathComponents.count, url.path, url)
            }
            .sorted { ($0.0, $0.1, $0.2, $0.3, $0.4) < ($1.0, $1.1, $1.2, $1.3, $1.4) }
        return fonts.first?.5
    }

    public static func soundListText(version: String, build: Int) -> String {
        var lines = [
            "Joyomon 1: New Zealand and the Pleasures of Life Itself \(version) build \(build): sound list",
            "",
            "You can replace any of the game's sounds and music with your own.",
            "",
            "Where to put your files",
            "- Open the Files app, choose On My iPad (or On My iPhone), then Joyomon, then the Sounds folder. This file is in that folder.",
"- Put your sound files straight into the Sounds folder, or into category folders such as music, calls or battle. Both work.",
            "- For MIDI music, put your own soundfont file named soundfont.sf2 and MIDI files named like the music, for example mus_battle_wild.mid, in Sounds, music, midi. MIDI files and the soundfont are also found anywhere else in the Sounds folder, and they keep working whichever sound pack is chosen; Reload sounds says where they were found. A MIDI file replaces that music track and plays through your soundfont; tracks without a MIDI file keep their built-in music. If there is no soundfont, the built-in music is used.",
            "",
            "How to replace a sound",
            "- Use the exact name from the list below, with any of these extensions: .wav, .m4a, .mp3, .aac, .caf, .aiff or .flac.",
            "- OGG files can't be played on iPad or iPhone, so convert them first.",
            "- Upper or lower case is fine.",
            "- Names starting with mus_ are music and jin_ are short musical jingles. They use the Music volume. Music loops, so a track that ends cleanly sounds best.",
            "- Names starting with amb_ are background sounds and loop_ are sounds that come from a place on the map. They use the Ambience volume.",
            "- Names starting with call_ are the Joyomon calls. They use the Joyomon calls volume.",
            "- If a file is missing, the built-in sound is used. If a file is there but can't be loaded, the game tells you and uses the built-in sound.",
            "- In Settings, Export default sounds copies every built-in sound into Sounds, Default, so you can hear what to replace. Files already there are left alone. The Default folder itself never replaces a sound, so exported copies of older built-in sounds cannot hide newer ones; move a file into Sounds or a category folder to use it.",
            "- After you add, change or remove files, choose Reload sounds in Settings, or restart the game.",
            "- Preview sounds in Settings plays each sound by name, and says whether it is yours or built-in.",
            "- Manamon-style beacon loops loop_npc, loop_door, loop_chest, loop_healing, loop_shop and loop_object sing continuously from people, doors, chests and hidden treasures, healing places, shops and useful objects, panning towards them and swelling as you approach. Settings, Learn sounds teaches each one. Supply your own loop_npc.wav etc. to replace a generated loop, then Reload sounds.",
            "- Wall sonar slots wall_north, wall_south, wall_west, wall_east, land and water ship empty: no file comes with the game and the tones are generated. Put your own wall_north.wav (or .m4a etc.) in the Sounds folder to replace that direction's tone, then Reload sounds.",
            "- A great source for your own replacements is Adobe's free Audition sound-effect packs (Foley Footsteps, Transportation, Ambience and more) from adobe.com/products/audition/offers/adobeauditiondlcsfx.html. Adobe's licence lets you embed them in your own work but not hand the raw files out on their own, so they are not bundled here: download them yourself, copy only the files you choose into Sounds under slot names or map them in sound-map.txt, then Reload sounds.",
            "- Footsteps are recorded CC0 heel-toe strides (rustle, heel, sole roll, surface grains, toe-off), five variants for every surface, with no added sine beep. Every one is an import slot: replace step_wood_0.wav, step_gravel_3.wav and so on in Sounds or Sounds/footsteps, or map your own recordings in sound-map.txt. Preview sounds says whether a step is built-in or yours.",
            "",
            "Using your own sound library (sound-map.txt)",
            "- You do not need to rename your files, and you must not copy a whole huge library into Sounds. Copy only the files you choose, then tell the game which file plays for which sound.",
            "- Make a plain text file named sound-map.txt in the Sounds folder, or inside a sound pack folder. One line per sound: the Joyomon sound name, an equals sign, then the path to your file inside Sounds. For example: step_grass_0 = Footsteps/Grass Walk 01.wav",
            "- Paths are relative to the folder holding sound-map.txt and must stay inside Sounds. A mapped file wins over a file with the same name as the sound. Lines starting with # are comments. Reload sounds reports how many files are mapped and names any line that could not be used, with its line number.",
            "- On a computer, tools/sound_map_tool.py in the Joyomon repository indexes a library of any size by file name only, without reading the audio, suggests matches for every sound by category, and copies only the mapped files into a pack folder ready for Sounds. See docs/OWN-SOUNDS.md.",
            "- Preview sounds and music in Settings is grouped by category (footsteps, calls, battle, background, music and more) and says whether each sound is yours or built-in.",
            "",
            "Sound packs",
"- A folder inside Sounds is a sound pack, except the category folders (music, ambience, calls, footsteps, battle, ui-and-world, life-and-home, attractions, ipad), which just organise sounds. Choose a pack in Settings, Sound pack. Default uses the files in the Sounds folder and its category folders.",
            "- A pack only needs the files you want to change. Everything else stays built-in.",
            "",
            "Haptics are separate, and keep working with your own sounds.",
            "",
            "MIDI music checklist",
            "Put soundfont.sf2 and these 29 files in Sounds, music, midi. Each supplied file replaces that track; any missing track keeps its built-in music. Reload sounds reports how many are supplied and names the missing files.",
            "",
        ] + musicRows.map { "[ ] \($0.key).mid  —  \($0.desc)" } + [
            "",
            "The list",
            "Each line is: file name, then what it is used for, then whether it loops or plays once.",
            "",
        ]
        var lastFolder = ""
        for r in rows.sorted(by: { (folder(for: $0.key), $0.key) < (folder(for: $1.key), $1.key) }) {
            let f = folder(for: r.key)
            if f != lastFolder { lines.append(""); lines.append("Folder: \(f)"); lastFolder = f }
            lines.append("\(r.key)  —  \(r.desc)  —  \(r.loops ? "loops" : "plays once")")
        }
        lines.append("")
        lines.append("\(rows.count) sounds in all.")
        lines.append("")
        return lines.joined(separator: "\n")
    }
}
