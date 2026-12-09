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
    public static let rows: [SoundRow] = (SoundData.rows + SoundData13.rows).map { SoundRow(key: $0[0], desc: $0[1], loops: $0[2] == "loops", ext: $0[3]) }
    public static var keys: [String] { rows.map { $0.key } }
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
        if name.isEmpty || name.lowercased() == "default" { return [root, root.appendingPathComponent("Default")] }
        return [root.appendingPathComponent(name)]
    }

    public static func listPacks(root: URL, fm: FileManager = .default) -> [String] {
        var names = [String]()
        var seen: Set<String> = ["default"]
        let entries = (try? fm.contentsOfDirectory(atPath: root.path)) ?? []
        for name in entries.sorted(by: { $0.lowercased() < $1.lowercased() }) {
            if name.hasPrefix(".") || name.lowercased() == "default" || name == SoundMigration.backupFolderName { continue }
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: root.appendingPathComponent(name).path, isDirectory: &isDir), isDir.boolValue, !seen.contains(name.lowercased()) {
                seen.insert(name.lowercased())
                names.append(name)
            }
        }
        return ["Default"] + names
    }

    public static func index(folders: [URL], fm: FileManager = .default) -> [String: URL] {
        var out = [String: URL]()
        for folder in folders.reversed() {
            let entries = ((try? fm.contentsOfDirectory(atPath: folder.path)) ?? []).sorted()
            var ranked = [String: (Int, URL)]()
            for name in entries {
                let url = folder.appendingPathComponent(name)
                var isDir: ObjCBool = false
                guard fm.fileExists(atPath: url.path, isDirectory: &isDir), !isDir.boolValue, !name.hasPrefix(".") else { continue }
                let ext = url.pathExtension.isEmpty ? "" : "." + url.pathExtension.lowercased()
                let stem = url.deletingPathExtension().lastPathComponent.lowercased()
                let rank = exts.firstIndex(of: ext) ?? exts.count
                if let cur = ranked[stem], cur.0 <= rank { continue }
                ranked[stem] = (rank, url)
            }
            for (stem, v) in ranked { out[stem] = v.1 }
        }
        return out
    }

    public static func soundListText(version: String, build: Int) -> String {
        var lines = [
            "Joyomon 1: New Zealand and the Pleasures of Life Itself \(version) build \(build): sound list",
            "",
            "You can replace any of the game's sounds and music with your own.",
            "",
            "Where to put your files",
            "- Open the Files app, choose On My iPad (or On My iPhone), then Joyomon, then the Sounds folder. This file is in that folder.",
            "- Put your sound files straight into the Sounds folder.",
            "",
            "How to replace a sound",
            "- Use the exact name from the list below, with any of these extensions: .wav, .m4a, .mp3, .aac, .caf, .aiff or .flac.",
            "- OGG files can't be played on iPad or iPhone, so convert them first.",
            "- Upper or lower case is fine.",
            "- Names starting with mus_ are music and jin_ are short musical jingles. They use the Music volume. Music loops, so a track that ends cleanly sounds best.",
            "- Names starting with amb_ are background sounds and loop_ are sounds that come from a place on the map. They use the Ambience volume.",
            "- Names starting with call_ are the Joyomon calls. They use the Joyomon calls volume.",
            "- If a file is missing, the built-in sound is used. If a file is there but can't be loaded, the game tells you and uses the built-in sound.",
            "- In Settings, Export default sounds copies every built-in sound into Sounds, Default, so you can hear what to replace. Files already there are left alone.",
            "- After you add, change or remove files, choose Reload sounds in Settings, or restart the game.",
            "- Preview sounds in Settings plays each sound by name, and says whether it is yours or built-in.",
            "",
            "Sound packs",
            "- A folder inside Sounds is a sound pack. Choose it in Settings, Sound pack. Default uses the files sitting directly in the Sounds folder.",
            "- A pack only needs the files you want to change. Everything else stays built-in.",
            "",
            "Haptics are separate, and keep working with your own sounds.",
            "",
            "The list",
            "Each line is: file name, then what it is used for, then whether it loops or plays once.",
            "",
        ]
        for r in rows { lines.append("\(r.key)  —  \(r.desc)  —  \(r.loops ? "loops" : "plays once")") }
        lines.append("")
        lines.append("\(rows.count) sounds in all.")
        lines.append("")
        return lines.joined(separator: "\n")
    }
}
