// SPDX-License-Identifier: GPL-2.0-or-later
// Whangārei Hospital, modelled from public sources only:
// - Health NZ / Te Whatu Ora Whangārei Hospital page: 24-hour Emergency
//   Department on the ground floor; Chapel of St Luke on lower ground (LG)
//   floor at the east end; cafes and vending machines on ground floor near
//   ED; NZ Post box by ED entrance; main public car park near main
//   entrance; 33 accessible parks; security desk by main entrance.
// - Health NZ medical wards page: Ward 12 Level 1, Ward 14 Level 2,
//   Ward 16 Level 5 (Medical Wing).
// - Healthpoint: 2 Hospital Road; bus stop by public car park on Maunu
//   Road, Highway 14; services including ED, ICU/HDU, paediatrics, SCBU,
//   dialysis, coronary care, pharmacy, physiotherapy, pathology,
//   radiology and more.
// - Te Kōtuku Extension (Klein, completed 2024): Maternity Level 1,
//   Paediatric Inpatient Ward and SCBU Level 2, Diagnostic Medical
//   Laboratory Level 3, two lift/stair cores, new main entry.
// Exact internal geometry is not publicly established, so corridors,
// driveway loop and department adjacencies beyond the sourced floor
// relationships above are modelled faithfully in spirit, not claimed
// exact. No Google Maps data or tiles. Street/building names derived
// from OpenStreetMap remain (c) OpenStreetMap contributors, ODbL 1.0.
import Foundation

public enum WhangareiHospital {
    public struct Floor: Equatable {
        public let id: String
        public let name: String
        public let departments: [String]
        public let sourced: String
    }

    public static let floors: [Floor] = [
        Floor(id: "whangarei_hospital_lg", name: "Whangārei Hospital, Lower Ground",
              departments: ["Chapel of St Luke", "Chaplains", "Takawaenga", "Quiet room", "Accessible toilets", "Lifts and stairs"],
              sourced: "Chapel of St Luke on LG floor at east end: Health NZ."),
        Floor(id: "whangarei_hospital_ground", name: "Whangārei Hospital, Ground Floor",
              departments: ["Emergency Department", "Main entrance and security desk", "Outpatients", "Radiology", "Hospital pharmacy", "Laboratory collection", "Orthotics", "Neurology clinic", "Cafes and vending machines", "NZ Post box by ED entrance", "Accessible toilets", "Lifts and stairs"],
              sourced: "ED ground floor, cafes/vending near ED, post box by ED entrance, main car park near main entrance: Health NZ. Clinic adjacencies modelled."),
        Floor(id: "whangarei_hospital_l1", name: "Whangārei Hospital, Level 1",
              departments: ["Ward 12, medical ward", "Maternity ward", "Birthing rooms", "Clinics", "Accessible toilets", "Lifts and stairs"],
              sourced: "Ward 12 Level 1: Health NZ. Maternity Level 1: Te Kōtuku Extension."),
        Floor(id: "whangarei_hospital_l2", name: "Whangārei Hospital, Level 2",
              departments: ["Ward 14, medical ward", "Paediatric Inpatient Ward", "Special Care Baby Unit", "Day Stay Unit", "Accessible toilets", "Lifts and stairs"],
              sourced: "Ward 14 Level 2: Health NZ. Paediatrics and SCBU Level 2: Te Kōtuku Extension."),
        Floor(id: "whangarei_hospital_l3", name: "Whangārei Hospital, Level 3",
              departments: ["Diagnostic Medical Laboratory", "Histopathology", "Operating theatres", "Intensive Care Unit", "High Dependency Unit", "Accessible toilets", "Lifts and stairs"],
              sourced: "Diagnostic Medical Laboratory Level 3: Te Kōtuku Extension. Theatres/ICU modelled."),
        Floor(id: "whangarei_hospital_l4", name: "Whangārei Hospital, Level 4",
              departments: ["Surgical wards", "Coronary Care Unit", "Dialysis", "Accessible toilets", "Lifts and stairs"],
              sourced: "Modelled floor between sourced Levels 3 and 5; services from Healthpoint list."),
        Floor(id: "whangarei_hospital_l5", name: "Whangārei Hospital, Level 5",
              departments: ["Ward 16, medical ward", "Renal, cardiology and respiratory inpatients", "Accessible toilets", "Lifts and stairs"],
              sourced: "Ward 16 Level 5: Health NZ."),
    ]

    public static let campusFeatures = [
        "entry gate from Hospital Road",
        "driveway loop with drop-off at main entrance",
        "ambulance bay at Emergency Department entrance",
        "main entrance with security desk",
        "Emergency Department entrance with NZ Post box",
        "main public car park near main entrance with 33 accessible parks",
        "bus stop by the public car park on Maunu Road, State Highway 14",
        "footpaths, kerb crossings, tactile paving and signage",
        "Te Kōtuku maternity building entry",
        "Whānau House and Tira Ora child health unit nearby",
    ]

    static func floorMap(_ floor: Floor, index: Int) -> GameMap {
        let isGround = floor.id.hasSuffix("_ground")
        let rows = isGround ? [
            "###############",
            "#...#.....#...#",
            "#.1.#..2..#.3.#",
            "#...#.....#...#",
            "##.###.#####.##",
            "#.............#",
            "#..O...Z...O..#",
            "####D#E#D#D####",
        ] : [
            "###############",
            "#...#.....#...#",
            "#.1.#..2..#.3.#",
            "#...#.....#...#",
            "##.###.#####.##",
            "#.............#",
            "#..O...Z...O..#",
            "#####D###E#####",
        ]
        let map = GameMap(id: floor.id, name: floor.name, rows: rows, ground: "tile",
                          indoor: true, music: "mus_whangarei_city", ambience: "amb_hospital",
                          town: "whangarei", region: "whangarei")
        map.intro = "\(floor.name). Departments here: \(floor.departments.joined(separator: ", ")). Lifts and stairs are by the doors; scan names this floor, departments, nearest lift and exit. \(floor.sourced)"
        map.signs = [floor.departments.joined(separator: ". ")]
        map.fixtures = [
            "Z": ("the department counter", "The counter for \(floor.departments.first ?? "this floor"). Staff greet you and explain where everything is."),
            "O": ("waiting chairs", "A row of waiting chairs. You sit for a moment and listen to the hospital around you."),
            "G": ("wayfinding signs", "Wayfinding signs with tactile and braille labels: \(floor.departments.joined(separator: ", "))."),
        ]
        let staff = ["Nurse Aroha", "Ward Clerk Sam", "Orderly Wiremu"]
        for (i, name) in staff.enumerated() {
            map.npcs[Character(String(i + 1))] = NPC(name, "\(name), hospital staff on \(floor.name)",
                [Talk([.say("Kia ora, welcome to \(floor.name). Here you will find \(floor.departments.joined(separator: ", ")). Lifts and stairs are by the doors, accessible toilets are along the corridor, and I can guide you anywhere on this floor.")])])
        }
        if isGround {
            map.warps = [
                Warp("whangarei_hospital_campus", 0, "the main entrance, out to the driveway loop and drop-off"),
                Warp("whangarei_hospital_campus", 1, "the Emergency Department entrance, out to the ambulance bay"),
                Warp(floors[index + 1].id, 0, "the lift and stairs up to Level 1"),
                Warp(floors[0].id, 1, "the lift and stairs down to Lower Ground, Chapel of St Luke"),
            ]
        } else if index == 0 {
            map.warps = [
                Warp(floors[1].id, 3, "the lift and stairs up to Ground Floor"),
                Warp(floors[1].id, 3, "the lift and stairs up to Ground Floor"),
            ]
        } else if index == floors.count - 1 {
            map.warps = [
                Warp(floors[index - 1].id, 1, "the lift and stairs down to Level 4"),
                Warp("whangarei_hospital_campus", 0, "the lift down to Ground Floor and out the main entrance"),
            ]
        } else {
            let downTarget = floors[index - 1]
            map.warps = [
                Warp(downTarget.id, downTarget.id.hasSuffix("_ground") ? 2 : 1,
                     "the lift and stairs down to \(downTarget.name)"),
                Warp(floors[index + 1].id, 0, "the lift and stairs up to \(floors[index + 1].name)"),
            ]
        }
        return map
    }

    static func campusMap() -> GameMap {
        let rows = [
            "#####################",
            "#hhhhh..rrrrr..hhhhh#",
            "#hhhhh..r...r..hhhhh#",
            "#..D....r...r....E..#",
            "#.......rrrrr.......#",
            "#.cccc..ppppp..cccc.#",
            "#.cccc..p...p..cccc.#",
            "#.......p...p.......#",
            "#########pkp#########",
            "rrrrrrrrrrkrrrrrrrrrr",
        ]
        let map = GameMap(id: "whangarei_hospital_campus", name: "Whangārei Hospital campus, Hospital Road and Maunu Road",
                          rows: rows, ground: "concrete", indoor: false, music: "mus_whangarei_city",
                          ambience: "amb_hospital", town: "whangarei", region: "whangarei")
        map.intro = "Whangārei Hospital campus. Entry gate from Hospital Road, driveway loop with drop-off at the main entrance, ambulance bay at the Emergency Department entrance, main public car park near the main entrance with 33 accessible parks, bus stop by the public car park on Maunu Road, State Highway 14. Footpaths, kerb crossings, tactile paving and signage throughout."
        map.warps = [
            Warp("whangarei_hospital_ground", 0, "the main entrance, security desk inside"),
            Warp("whangarei_hospital_ground", 1, "the Emergency Department entrance, ambulance bay outside"),
        ]
        map.signs = [campusFeatures.joined(separator: ". ")]
        map.notes = [
            StreetNote(10, 8, "Entry gate from Hospital Road. Driveway loop ahead: main entrance drop-off to the west, Emergency Department and ambulance bay to the east, parking and bus stop behind you towards Maunu Road.", "svc_hospital_monitor", "street"),
            StreetNote(10, 9, "Maunu Road, State Highway 14. Bus stop by the public car park, pedestrian crossing with tactile paving, traffic lights at the Hospital Road intersection where the arterial meets the collector.", "svc_traffic_locator_tick", "kerb"),
        ]
        return map
    }

    public static func build(_ maps: inout [String: GameMap]) {
        let campus = campusMap()
        maps[campus.id] = campus
        for (i, floor) in floors.enumerated() {
            let map = floorMap(floor, index: i)
            maps[map.id] = map
        }
    }

    public static func readout(map: GameMap) -> String? {
        if map.id == "whangarei_hospital_campus" {
            return "Whangārei Hospital campus: " + campusFeatures.joined(separator: "; ") + "."
        }
        guard let floor = floors.first(where: { $0.id == map.id }) else { return nil }
        return "\(floor.name). Departments: \(floor.departments.joined(separator: ", ")). Nearest lift and stairs are by the doors at the south end; exits and accessible toilets are along the corridor. \(floor.sourced)"
    }
}

extension GameApp {
    public func openWhangareiHospital() {
        d.map = "whangarei_hospital_campus"
        d.x = 10; d.y = 8; d.facing = .north
        enterWorld()
        say(WhangareiHospital.readout(map: currentMap) ?? currentMap.name, true)
        save()
    }
}
