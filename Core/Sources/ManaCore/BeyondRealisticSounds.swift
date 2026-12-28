// SPDX-License-Identifier: GPL-2.0-or-later
// Beyond-realistic walking layer (1.4.18): distinct footpath, kerb, asphalt,
// puddle, fallen-leaf and ice strides, quiet clothing and cane-tap layers on
// every step, and sparse place-true life sounds while exploring. Every key is
// a ship-empty import slot: no audio file is bundled for these, the host
// generates an original procedural sound, and Charlie's personal Enhancement
// pack (or any file named like the slot, or a sound-map.txt line) replaces it
// exactly like every other slot. Personal-pack files are never bundled here.
import Foundation

public enum BeyondRealisticSounds {
    /// New surfaces, five heel-toe variants each like the existing surfaces.
    public static let surfaces = ["footpath", "kerb", "asphalt", "puddle", "leaves", "ice"]
    /// Per-step layers mixed under the stride itself.
    public static let layers = ["cloth", "cane"]
    /// Sparse one-shot life sounds, chosen by place and time of day.
    public static let environment = ["env_bird_chirp", "env_cicadas", "env_distant_traffic",
                                     "env_distant_dog", "env_wind_gust", "env_leaves_rustle",
                                     "env_rain_patter", "env_indoor_clock"]

    public static var keys: [String] {
        surfaces.flatMap { s in (0..<5).map { "step_\(s)_\($0)" } }
            + layers.flatMap { s in (0..<5).map { "step_layer_\(s)_\($0)" } }
            + environment
    }

    public static let catalogueRows: [SoundRow] = {
        let surfaceDesc: [String: String] = [
            "footpath": "Footstep on a concrete footpath slab, with the joint tick as the sole rolls over",
            "kerb": "Footstep on a kerb edge: heel on the edge, the small drop, then the landing",
            "asphalt": "Footstep on a tar-seal road, gritty and slightly sticky under the sole",
            "puddle": "Footstep through a puddle: splash, droplets and the wet sole peeling away",
            "leaves": "Footstep through dry fallen leaves, crackling and shuffling",
            "ice": "Footstep on ice: a cautious squeak, tiny cracks and a short skid",
        ]
        var rows: [SoundRow] = []
        for s in surfaces {
            for i in 0..<5 {
                rows.append(SoundRow(key: "step_\(s)_\(i)",
                                     desc: "\(surfaceDesc[s] ?? s), version \(i + 1). Generated unless you supply step_\(s)_\(i).wav",
                                     loops: false, ext: "wav"))
            }
        }
        for i in 0..<5 {
            rows.append(SoundRow(key: "step_layer_cloth_\(i)",
                                 desc: "Clothing rustle layer under each stride, version \(i + 1). Generated unless you supply step_layer_cloth_\(i).wav",
                                 loops: false, ext: "wav"))
            rows.append(SoundRow(key: "step_layer_cane_\(i)",
                                 desc: "Quiet cane tap layer on hard ground, version \(i + 1). Generated unless you supply step_layer_cane_\(i).wav",
                                 loops: false, ext: "wav"))
        }
        let envDesc: [String: String] = [
            "env_bird_chirp": "A nearby bird chirps while you walk outdoors in daytime",
            "env_cicadas": "Cicadas swell and fade on a warm day outdoors",
            "env_distant_traffic": "A car passes in the distance in town",
            "env_distant_dog": "A dog barks a few streets away",
            "env_wind_gust": "A gust of wind brushes past outdoors",
            "env_leaves_rustle": "Leaves rustle in a tree or hedge nearby",
            "env_rain_patter": "Light rain patters on leaves and roofs nearby",
            "env_indoor_clock": "A quiet indoor clock ticks and a fridge hums in another room",
        ]
        for k in environment {
            rows.append(SoundRow(key: k, desc: "\(envDesc[k] ?? k). Generated unless you supply \(k).wav",
                                 loops: false, ext: "wav"))
        }
        return rows
    }()

    /// Deterministic place hash: the same square always behaves the same way,
    /// so a puddle or leaf drift is a real place you can learn, not random noise.
    public static func placeHash(x: Int, y: Int, salt: Int = 0) -> Int {
        var h = UInt64(bitPattern: Int64(x &* 374761393 &+ y &* 668265263 &+ salt &* 2246822519))
        h = (h ^ (h >> 13)) &* 1274126177
        return Int((h ^ (h >> 16)) % 1000)
    }

    /// The surface you actually hear on this square. The tile's own surface is
    /// the base; place and weather bend some squares into wetter, leafier or
    /// icier versions of themselves.
    public static func effectiveSurface(_ surface: String, x: Int, y: Int,
                                        indoor: Bool, warmth: Double, nearTree: Bool) -> String {
        if indoor { return surface }
        let h = placeHash(x: x, y: y)
        switch surface {
        case "footpath", "kerb", "concrete", "driveway", "asphalt":
            // About one hard square in nine holds a shallow puddle.
            return h % 9 == 0 ? "puddle" : surface
        case "grass", "tallgrass":
            // Leaf drift gathers near trees, and in a few learned spots.
            return (nearTree && h % 3 != 0) || h % 11 == 0 ? "leaves" : surface
        case "snow":
            // Deep-cold maps glaze some snow squares into ice.
            return warmth < 0.25 && h % 4 == 0 ? "ice" : surface
        case "water":
            return h % 5 == 0 ? "puddle" : surface
        default:
            return surface
        }
    }

    /// Hard ground carries a cane tap; soft ground swallows it.
    public static func caneAudible(on surface: String) -> Bool {
        ["footpath", "kerb", "concrete", "asphalt", "tile", "wood", "metal",
         "rock", "ramp", "driveway", "ice"].contains(surface)
    }

    /// A sparse life sound for this step, or nil for the usual quiet stride.
    /// Roughly one step in nineteen outdoors, rarer indoors, chosen by the
    /// map's ambience and whether it is night, so towns sound like towns and
    /// the bush sounds like the bush. Deterministic in the step count.
    public static func environmentCue(step: Int, ambience: String, indoor: Bool,
                                      night: Bool, warmth: Double) -> String? {
        guard step > 0 else { return nil }
        if indoor { return step % 47 == 23 ? "env_indoor_clock" : nil }
        guard step % 19 == 7 else { return nil }
        let round = step / 19
        let a = ambience.lowercased()
        let townish = ["amb_city", "amb_town", "amb_suburb", "amb_harbour", "amb_shop"].contains(a)
        let bushy = ["amb_bush", "amb_lake", "amb_river", "amb_fiord", "amb_rakiura", "amb_alpine"].contains(a)
        let coast = ["amb_coast", "amb_harbour", "amb_fiord"].contains(a)
        if night {
            let pool = townish ? ["env_distant_traffic", "env_distant_dog", "env_wind_gust"]
                               : ["env_wind_gust", "env_leaves_rustle", "env_distant_dog"]
            return pool[round % pool.count]
        }
        if warmth > 0.65 && (bushy || a == "amb_suburb") && round % 3 == 0 { return "env_cicadas" }
        if coast && round % 3 == 1 { return "env_wind_gust" }
        let pool: [String]
        if townish { pool = ["env_distant_traffic", "env_bird_chirp", "env_distant_dog", "env_leaves_rustle"] }
        else if bushy { pool = ["env_bird_chirp", "env_leaves_rustle", "env_bird_chirp", "env_wind_gust"] }
        else { pool = ["env_bird_chirp", "env_leaves_rustle", "env_wind_gust", "env_distant_dog"] }
        return pool[round % pool.count]
    }
}

/// Door sounds that change building to building (1.4.18), Manamon-style in
/// behaviour: every building kind has its own door beacon loop singing from
/// the doorway, and its own open and close sounds. These are original
/// procedural recreations, never Manamon samples. Every key is a ship-empty
/// import slot, so Charlie's personal Enhancement pack can supply his own
/// door_cafe_open.wav, loop_door_hospital.wav and so on; a supplied generic
/// door_open.wav / door_close.wav / loop_door.wav is used for any building
/// kind he has not supplied specifically. Personal files are never bundled.
public enum BuildingDoorSounds {
    public static func openKey(_ kind: BuildingKind) -> String { "door_\(kind.rawValue)_open" }
    public static func closeKey(_ kind: BuildingKind) -> String { "door_\(kind.rawValue)_close" }
    public static func beaconKey(_ kind: BuildingKind) -> String { "loop_door_\(kind.rawValue)" }

    /// Wide, learnable beacon signature (1.4.20): neighbouring kinds jump
    /// by fifths across a two-octave pitch range (never quarter-tones),
    /// with 1-4 pulses and a distinct rhythm family. The generated loop
    /// and Enhancement Pack v3 both follow this exact pattern table.
    public static func beaconSemitones(_ kind: BuildingKind) -> Int {
        let i = BuildingKind.allCasesForSounds.firstIndex(of: kind) ?? 0
        return ((i * 7) % 25) - 12
    }
    public static func beaconPulses(_ kind: BuildingKind) -> Int {
        let i = BuildingKind.allCasesForSounds.firstIndex(of: kind) ?? 0
        return 1 + (i % 4)
    }
    public static func beaconPatternText(_ kind: BuildingKind) -> String {
        let semis = beaconSemitones(kind)
        let pitch = semis == 0 ? "middle pitch" : semis > 0 ? "\(semis) semitones above middle" : "\(-semis) semitones below middle"
        return "\(kind.rawValue) door beacon: \(beaconPulses(kind)) pulse\(beaconPulses(kind) == 1 ? "" : "s"), \(pitch), slot \(beaconKey(kind)).wav"
    }
    /// Representative examples for Learn sounds, chosen to sound unalike.
    public static let learnExampleKinds: [BuildingKind] =
        [.house, .library, .worship, .health, .hospital, .bank, .cafe, .dairy, .big, .books, .workshop, .landmark]

    public static var keys: [String] {
        BuildingKind.allCasesForSounds.flatMap { [openKey($0), closeKey($0), beaconKey($0)] }
    }

    public static let catalogueRows: [SoundRow] = BuildingKind.allCasesForSounds.flatMap { kind in
        [SoundRow(key: openKey(kind),
                  desc: "Opening the door of a \(kind.rawValue) building. Generated unless you supply \(openKey(kind)).wav (or a generic door_open.wav)",
                  loops: false, ext: "wav"),
         SoundRow(key: closeKey(kind),
                  desc: "The door of a \(kind.rawValue) building closing and latching behind you. Generated unless you supply \(closeKey(kind)).wav (or a generic door_close.wav)",
                  loops: false, ext: "wav"),
         SoundRow(key: beaconKey(kind),
                  desc: "Door beacon loop for a \(kind.rawValue) building, continuous and spatial: pans towards the doorway, louder approaching. Generated unless you supply \(beaconKey(kind)).wav (or a generic loop_door.wav)",
                  loops: true, ext: "wav")]
    }

    /// Which building's door this warp passes through: the indoor side,
    /// named by the warp where the map name alone is generic.
    public static func kind(indoorName: String, via: String?, intro: String?) -> BuildingKind {
        Buildings.kind(name: indoorName, what: via ?? "", intro: intro ?? "")
    }
}
