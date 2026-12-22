// SPDX-License-Identifier: GPL-2.0-or-later
// Mapping a player's own sound library onto Joyomon's sound slots without
// renaming thousands of files. A plain-text sound-map.txt in the Sounds folder
// (or in a sound pack folder) says which of the player's files plays for which
// slot, for example:
//
//   # my pack
//   step_grass_0 = Footsteps/Grass Walk 01.wav
//   door_open = Doors/Old Wooden Door Creak.wav
//
// Paths are relative to the folder holding sound-map.txt and must stay inside
// the Sounds folder. Only the mapped files are ever opened; the rest of a huge
// library is never read, decoded or copied by the game. tools/sound_map_tool.py
// indexes a library by name only and copies just the mapped files into a pack.
import Foundation

public struct SoundMapProblem: Equatable {
    public let line: Int
    public let text: String
    public init(line: Int, text: String) { self.line = line; self.text = text }
}

public struct SoundMapResult: Equatable {
    public init() {}
    /// Slot key (lowercase) to the player's file.
    public var files: [String: URL] = [:]
    public var problems: [SoundMapProblem] = []
    /// The sound-map.txt that was used, if any.
    public var mapFile: URL?
    public var mappedCount: Int { files.count }
    /// One spoken sentence for Reload sounds. Empty when no map file exists.
    public var report: String {
        guard let mapFile else { return "" }
        var text = "Sound map \(mapFile.lastPathComponent): \(files.count) of your own files mapped to game sounds."
        if !problems.isEmpty {
            text += " \(problems.count) map line\(problems.count == 1 ? "" : "s") could not be used: "
                + problems.prefix(5).map { "line \($0.line), \($0.text)" }.joined(separator: "; ") + "."
        }
        return text
    }
}

public enum SoundMapping {
    public static let mapName = "sound-map.txt"
    /// Directory entries the game will look at in one scan. Names only, never
    /// file contents, and the scan stops here instead of walking a whole
    /// multi-terabyte library copied into Sounds by mistake.
    public static let scanLimit = 50_000

    /// Parse map text into slot -> relative path, collecting problems by line.
    /// Accepts "key = path", "key<TAB>path" and "key, path" (paths may contain
    /// spaces; use = when a path contains a comma). # and // start comments.
    public static func parse(_ text: String) -> (entries: [(key: String, path: String, line: Int)], problems: [SoundMapProblem]) {
        var entries: [(String, String, Int)] = []
        var problems: [SoundMapProblem] = []
        var seen: Set<String> = []
        for (i, raw) in text.components(separatedBy: .newlines).enumerated() {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") || line.hasPrefix("//") { continue }
            let parts: [String]
            if let r = line.range(of: "=") {
                parts = [String(line[..<r.lowerBound]), String(line[r.upperBound...])]
            } else if line.contains("\t") {
                parts = line.split(separator: "\t", maxSplits: 1).map(String.init)
            } else if let r = line.range(of: ",") {
                parts = [String(line[..<r.lowerBound]), String(line[r.upperBound...])]
            } else {
                problems.append(SoundMapProblem(line: i + 1, text: "no equals sign, so I cannot tell the sound name from the file path"))
                continue
            }
            guard parts.count == 2 else {
                problems.append(SoundMapProblem(line: i + 1, text: "could not be read as sound name and file path"))
                continue
            }
            let rawKey = parts[0].trimmingCharacters(in: .whitespaces).lowercased()
            let key = SoundCatalog.byKey[rawKey] != nil ? rawKey
                : (EnhancementKitAliases.byStem[rawKey] ?? rawKey)
            var path = parts[1].trimmingCharacters(in: .whitespaces)
            if path.count >= 2, path.hasPrefix("\""), path.hasSuffix("\"") { path = String(path.dropFirst().dropLast()) }
            if SoundCatalog.byKey[key] == nil {
                problems.append(SoundMapProblem(line: i + 1, text: "\(key) is not a Joyomon sound name"))
                continue
            }
            if path.isEmpty {
                problems.append(SoundMapProblem(line: i + 1, text: "no file path for \(key)"))
                continue
            }
            if seen.contains(key) {
                problems.append(SoundMapProblem(line: i + 1, text: "\(key) is mapped twice; the later line wins"))
            }
            seen.insert(key)
            entries.append((key, path, i + 1))
        }
        return (entries, problems)
    }

    /// Find and resolve sound-map.txt: the chosen pack's map first, then the
    /// Sounds folder map. A mapped file must exist, be playable on iOS, and
    /// stay inside the Sounds folder; anything else is reported, never silent.
    public static func resolve(root: URL, pack: String, fm: FileManager = .default) -> SoundMapResult {
        var result = SoundMapResult()
        var candidates: [URL] = []
        if !SoundCatalog.isDefaultPack(pack) {
            candidates.append(root.appendingPathComponent(pack.trimmingCharacters(in: .whitespaces))
                .appendingPathComponent(mapName))
        }
        candidates.append(root.appendingPathComponent(mapName))
        guard let mapFile = candidates.first(where: { fm.fileExists(atPath: $0.path) }) else { return result }
        result.mapFile = mapFile
        guard let text = try? String(contentsOf: mapFile, encoding: .utf8) else {
            result.problems.append(SoundMapProblem(line: 0, text: "sound-map.txt could not be read as text"))
            return result
        }
        let parsed = parse(text)
        result.problems = parsed.problems
        let base = mapFile.deletingLastPathComponent().standardizedFileURL
        let rootPath = root.standardizedFileURL.path
        for entry in parsed.entries {
            if entry.path.hasPrefix("/") || entry.path.hasPrefix("~") {
                result.problems.append(SoundMapProblem(line: entry.line,
                    text: "\(entry.key) uses an absolute path; paths must be relative to the Sounds folder"))
                continue
            }
            let url = base.appendingPathComponent(entry.path).standardizedFileURL
            guard url.path == rootPath || url.path.hasPrefix(rootPath + "/") else {
                result.problems.append(SoundMapProblem(line: entry.line,
                    text: "\(entry.key) points outside the Sounds folder, which the game cannot reach"))
                continue
            }
            let ext = url.pathExtension.isEmpty ? "" : "." + url.pathExtension.lowercased()
            if ext == ".ogg" {
                result.problems.append(SoundMapProblem(line: entry.line,
                    text: "\(entry.key) is an OGG file, which iOS cannot play; convert it to WAV or M4A"))
                continue
            }
            guard SoundCatalog.exts.contains(ext) else {
                result.problems.append(SoundMapProblem(line: entry.line,
                    text: "\(entry.key) file type \(ext.isEmpty ? "with no extension" : ext) cannot be played; use WAV, M4A, MP3, AAC, CAF, AIFF or FLAC"))
                continue
            }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir), !isDir.boolValue else {
                result.problems.append(SoundMapProblem(line: entry.line,
                    text: "\(entry.key) file not found: \(entry.path)"))
                continue
            }
            result.files[entry.key] = url
        }
        result.problems.sort { $0.line < $1.line }
        return result
    }

    /// Preview categories in the order a player explores them, with counts.
    public static var previewCategories: [(folder: String, title: String, rows: [SoundRow])] {
        let titles: [String: String] = [
            "footsteps": "Footsteps", "calls": "Joyomon calls", "battle": "Battle",
            "ambience": "Background sounds", "ambience/loops": "Places on the map",
            "music/overworld": "Music, towns and routes", "music/battle": "Music, battles",
            "music/jingles": "Jingles", "ui-and-world": "Menus, shops and world",
            "life-and-home": "Life and home", "attractions/rides": "Attractions, rides",
            "attractions/zoo": "Attractions, zoo", "ipad": "iPad and phone",
        ]
        let order = ["footsteps", "calls", "battle", "ambience", "ambience/loops",
                     "music/overworld", "music/battle", "music/jingles", "ui-and-world",
                     "life-and-home", "attractions/rides", "attractions/zoo", "ipad"]
        return order.compactMap { folder in
            let rows = SoundCatalog.rows.filter { SoundCatalog.folder(for: $0.key) == folder }
            return rows.isEmpty ? nil : (folder, titles[folder] ?? folder, rows)
        }
    }
}
