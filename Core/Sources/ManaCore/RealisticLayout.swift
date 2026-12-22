// SPDX-License-Identifier: GPL-2.0-or-later
// OSM-inspired realistic town layout layer. Existing street towns already
// carry real street names/geometry derived from OpenStreetMap (see
// Interiors.swift attribution: (c) OpenStreetMap contributors, ODbL 1.0).
// This layer adds map-real modelling on top without copying Google Maps
// data or tiles, and without personal addresses: road hierarchy, named
// intersections, pedestrian crossings, bus stops, monotonic street
// numbering, blocks/parcels language, and a ship-empty GeoJSON import
// slot for Charlie's own OSM exports.
import Foundation

public enum RoadClass: String, CaseIterable {
    case stateHighway = "state highway"
    case arterial = "arterial road"
    case collector = "collector road"
    case localStreet = "local street"
    case lane = "lane"
    case culDeSac = "cul-de-sac"
    case serviceRoad = "service road"

    public static func classify(name: String, kind: String?) -> RoadClass {
        let t = (name + " " + (kind ?? "")).lowercased()
        if t.contains("state highway") || t.contains("highway") || t.contains("motorway") { return .stateHighway }
        if t.contains("main road") || t.contains("arterial") || t.contains("avenue") || t.contains("drive") { return .arterial }
        if t.contains("collector") || t.contains("road") { return .collector }
        if t.contains("lane") || t.contains("alley") { return .lane }
        if t.contains("cul-de-sac") || t.contains("close") || t.contains("court") || t.contains("place") { return .culDeSac }
        if t.contains("service") || t.contains("access") { return .serviceRoad }
        return .localStreet
    }
    public var isMajor: Bool { self == .stateHighway || self == .arterial || self == .collector }
}

public struct MapIntersection: Equatable {
    public let at: P
    public let streets: [String]
    public var name: String { "corner of " + streets.joined(separator: " and ") }
}

public struct MapCrossing: Equatable {
    public let at: P
    public let intersection: String
    public let signalised: Bool
    public var text: String {
        signalised
            ? "signalised pedestrian crossing with tactile paving and audible beeps at \(intersection)"
            : "pedestrian crossing with tactile paving at \(intersection)"
    }
}

public struct MapBusStop: Equatable {
    public let at: P
    public let street: String
    public var text: String { "bus stop on \(street)" }
}

public enum IntersectionControl: String {
    case trafficLights = "traffic lights"
    case roundabout = "roundabout"
    case giveWay = "give-way signs"
    case stopSigns = "stop signs"
    case zebraCrossing = "zebra crossing with refuge island"
}

public struct TrafficLight: Equatable {
    public let at: P
    public let streets: [String]
    public var name: String { "traffic lights at the corner of " + streets.joined(separator: " and ") }
    /// Realistic 90-second cycle: first street green, pedestrian walk,
    /// clearance, second street green, pedestrian walk, clearance.
    public func phase(atSeconds seconds: Double) -> (greenStreet: String, pedestrianWalk: Bool, secondsRemaining: Int, beeps: String) {
        let t = Int(seconds.rounded()) % 90
        switch t {
        case 0..<30: return (streets.first ?? "", false, 30 - t, "slow locator tick")
        case 30..<45: return (streets.first ?? "", true, 45 - t, "fast walk beeps")
        case 45..<50: return ("changing", false, 50 - t, "slow locator tick")
        case 50..<75: return (streets.count > 1 ? streets[1] : "", false, 75 - t, "slow locator tick")
        case 75..<87: return (streets.count > 1 ? streets[1] : "", true, 87 - t, "fast walk beeps")
        default: return ("changing", false, 90 - t, "slow locator tick")
        }
    }
    public func status(atSeconds seconds: Double) -> String {
        let phase = phase(atSeconds: seconds)
        let crossing = phase.pedestrianWalk
            ? "pedestrian crossing is green with fast walk beeps"
            : "pedestrian crossing is red with a slow locator tick; push-button and tactile paving on each corner pole"
        return "\(name): \(phase.greenStreet) traffic has green, \(crossing), about \(phase.secondsRemaining) seconds before it changes. Cars stop, go and indicate with the lights."
    }
}

public enum RealisticLayout {
    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "svc_traffic_locator_tick", desc: "Traffic light pedestrian locator tick, slow. Generated unless you supply svc_traffic_locator_tick.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_traffic_walk_beeps", desc: "Traffic light pedestrian walk beeps, fast. Generated unless you supply svc_traffic_walk_beeps.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_traffic_button", desc: "Pedestrian push-button click. Generated unless you supply svc_traffic_button.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_traffic_brake", desc: "Car braking for a red light. Generated unless you supply svc_traffic_brake.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_traffic_indicator", desc: "Car indicator clicking while turning. Generated unless you supply svc_traffic_indicator.wav", loops: false, ext: "wav"),
    ]

    /// Traffic lights only where they belong: major arterial/collector
    /// intersections, highway crossings and town-centre main-street
    /// junctions. Quiet local streets and cul-de-sacs never get them.
    public static func trafficLights(map: GameMap) -> [TrafficLight] {
        guard let st = map.streetTown else { return [] }
        return intersections(map: map).compactMap { intersection in
            let classes = intersection.streets.map { name -> RoadClass in
                let kind = st.streets.firstIndex(of: name).flatMap { i in
                    i < st.roadKinds.count ? st.roadKinds[i] : nil
                }
                return RoadClass.classify(name: name, kind: kind)
            }
            let majorCount = classes.filter { $0.isMajor }.count
            let nearBusyPlace = st.places.contains { place in
                let t = (place.name + " " + place.what).lowercased()
                let busy = ["school", "hospital", "shopping", "supermarket", "daycare", "clinic"].contains { t.contains($0) }
                return busy && abs(place.p.x - intersection.at.x) + abs(place.p.y - intersection.at.y) <= 6
            }
            guard majorCount >= 2 || (majorCount >= 1 && nearBusyPlace) else { return nil }
            return TrafficLight(at: intersection.at, streets: intersection.streets)
        }
    }

    public static func control(map: GameMap, intersection: MapIntersection) -> IntersectionControl {
        if trafficLights(map: map).contains(where: { $0.at == intersection.at }) { return .trafficLights }
        guard let st = map.streetTown else { return .giveWay }
        let classes = intersection.streets.map { name -> RoadClass in
            let kind = st.streets.firstIndex(of: name).flatMap { i in
                i < st.roadKinds.count ? st.roadKinds[i] : nil
            }
            return RoadClass.classify(name: name, kind: kind)
        }
        if classes.contains(.collector) { return .roundabout }
        if classes.contains(.culDeSac) || classes.contains(.lane) { return .giveWay }
        if classes.contains(.localStreet) { return .zebraCrossing }
        return .stopSigns
    }

    /// Street furniture placed where it belongs.
    public static func streetFurniture(map: GameMap, at pos: P) -> String {
        guard let st = map.streetTown, let street = st.street(at: pos) else { return "" }
        let kind = st.streets.firstIndex(of: street).flatMap { i in
            i < st.roadKinds.count ? st.roadKinds[i] : nil
        }
        let roadClass = RoadClass.classify(name: street, kind: kind)
        var items = ["street lights", "power poles", "letterboxes"]
        if roadClass == .localStreet || roadClass == .culDeSac {
            items += ["speed bumps near schools and daycare", "rubbish and recycling bins on collection day"]
        }
        if roadClass.isMajor {
            items += ["bus stops near intersections", "refuge islands at wide crossings"]
        }
        return "Street furniture on \(street): " + items.joined(separator: ", ") + "."
    }
    public static let attribution =
        "Street names and building positions derived from OpenStreetMap data: (c) OpenStreetMap contributors, ODbL 1.0. Layouts, people and lines are invented. No Google Maps data or tiles are used."

    public static func intersections(map: GameMap) -> [MapIntersection] {
        guard let st = map.streetTown else { return [] }
        return st.intersectionPoints.map { MapIntersection(at: $0.at, streets: $0.streets) }
            .sorted { ($0.at.y, $0.at.x) < ($1.at.y, $1.at.x) }
    }

    public static func crossings(map: GameMap) -> [MapCrossing] {
        guard let st = map.streetTown else { return [] }
        return intersections(map: map).map { intersection in
            let major = intersection.streets.contains { name in
                let kind = st.streets.firstIndex(of: name).flatMap { i in
                    i < st.roadKinds.count ? st.roadKinds[i] : nil
                }
                return RoadClass.classify(name: name, kind: kind).isMajor
            }
            return MapCrossing(at: intersection.at, intersection: intersection.name, signalised: major)
        }
    }

    /// Deterministic bus stops along major streets, spaced like real stops.
    public static func busStops(map: GameMap) -> [MapBusStop] {
        guard let st = map.streetTown else { return [] }
        var out: [MapBusStop] = []
        for (i, name) in st.streets.enumerated() {
            let kind = i < st.roadKinds.count ? st.roadKinds[i] : nil
            guard RoadClass.classify(name: name, kind: kind).isMajor else { continue }
            let tiles = st.streetTiles(name).sorted { ($0.y, $0.x) < ($1.y, $1.x) }
            for (j, tile) in tiles.enumerated() where j % 18 == 9 {
                out.append(MapBusStop(at: tile, street: name))
            }
        }
        return out
    }

    /// Monotonic street numbering: places fronting a street get numbers
    /// increasing along the street. Invented numbers, no personal addresses.
    public static func addresses(map: GameMap) -> [(place: StreetPlace, number: Int, street: String)] {
        guard let st = map.streetTown else { return [] }
        var byStreet: [String: [StreetPlace]] = [:]
        for place in st.places {
            if let street = st.street(at: place.p) ?? nearestStreet(map: map, to: place.p)?.name {
                byStreet[street, default: []].append(place)
            }
        }
        var out: [(StreetPlace, Int, String)] = []
        for (street, places) in byStreet {
            let sorted = places.sorted { ($0.p.x + $0.p.y, $0.p.y, $0.p.x) < ($1.p.x + $1.p.y, $1.p.y, $1.p.x) }
            for (i, place) in sorted.enumerated() {
                out.append((place, 2 + i * 2, street))
            }
        }
        return out.sorted { ($0.2, $0.1) < ($1.2, $1.1) }
    }

    public static func nearestStreet(map: GameMap, to p: P) -> (name: String, at: P, distance: Int)? {
        guard let st = map.streetTown else { return nil }
        var best: (String, P, Int)?
        for name in st.streets {
            if let q = st.nearest(name, to: p) {
                let d = abs(q.x - p.x) + abs(q.y - p.y)
                if best == nil || d < best!.2 { best = (name, q, d) }
            }
        }
        return best
    }

    public static func bearing(from: P, to: P) -> String {
        let dx = to.x - from.x, dy = to.y - from.y
        if dx == 0 && dy == 0 { return "right here" }
        let ns = dy < 0 ? "north" : dy > 0 ? "south" : ""
        let ew = dx > 0 ? "east" : dx < 0 ? "west" : ""
        if ns.isEmpty { return ew }
        if ew.isEmpty { return ns }
        return abs(dy) >= abs(dx) ? "\(ns)\(ew)" : "\(ew)\(ns)"
    }

    /// Map-real readout: street and hierarchy, nearest intersection,
    /// address/block, entrance, crossing and bus stop.
    public static func readout(map: GameMap, at pos: P, atSeconds: Double = 0) -> String {
        guard let st = map.streetTown else {
            return map.indoor
                ? "Inside \(map.name). Entrance, foyer, counters, toilets, staff areas and exits are arranged like the real building type."
                : "Open ground near \(map.name), with paths, fences, hedges, parks and rural edges around the town."
        }
        var parts: [String] = []
        if let street = st.street(at: pos) ?? nearestStreet(map: map, to: pos)?.name {
            let kind = st.streets.firstIndex(of: street).flatMap { i in
                i < st.roadKinds.count ? st.roadKinds[i] : nil
            }
            let roadClass = RoadClass.classify(name: street, kind: kind)
            parts.append("On \(street), a \(roadClass.rawValue), with footpaths, kerbs, driveways, fences and building frontages along the block")
            if let address = addresses(map: map).min(by: {
                abs($0.place.p.x - pos.x) + abs($0.place.p.y - pos.y)
                    < abs($1.place.p.x - pos.x) + abs($1.place.p.y - pos.y)
            }) {
                parts.append("nearest numbered frontage about \(address.number) \(address.street), \(address.place.what)")
            }
        }
        if let intersection = intersections(map: map).min(by: {
            abs($0.at.x - pos.x) + abs($0.at.y - pos.y) < abs($1.at.x - pos.x) + abs($1.at.y - pos.y)
        }) {
            let d = abs(intersection.at.x - pos.x) + abs(intersection.at.y - pos.y)
            parts.append("nearest intersection \(intersection.name), \(d) steps \(bearing(from: pos, to: intersection.at))")
        }
        if let crossing = crossings(map: map).min(by: {
            abs($0.at.x - pos.x) + abs($0.at.y - pos.y) < abs($1.at.x - pos.x) + abs($1.at.y - pos.y)
        }) {
            let d = abs(crossing.at.x - pos.x) + abs(crossing.at.y - pos.y)
            parts.append("nearest \(crossing.text), \(d) steps \(bearing(from: pos, to: crossing.at))")
        }
        if let stop = busStops(map: map).min(by: {
            abs($0.at.x - pos.x) + abs($0.at.y - pos.y) < abs($1.at.x - pos.x) + abs($1.at.y - pos.y)
        }) {
            let d = abs(stop.at.x - pos.x) + abs(stop.at.y - pos.y)
            parts.append("nearest \(stop.text), \(d) steps \(bearing(from: pos, to: stop.at))")
        }
        if let entrance = map.entrances.values.min(by: {
            abs($0.p.x - pos.x) + abs($0.p.y - pos.y) < abs($1.p.x - pos.x) + abs($1.p.y - pos.y)
        }) {
            let d = abs(entrance.p.x - pos.x) + abs(entrance.p.y - pos.y)
            parts.append("nearest building entrance \(entrance.name), \(d) steps \(bearing(from: pos, to: entrance.p)), fronting the street with setback, parking and driveway where fitting")
        }
        if let light = trafficLights(map: map).min(by: {
            abs($0.at.x - pos.x) + abs($0.at.y - pos.y) < abs($1.at.x - pos.x) + abs($1.at.y - pos.y)
        }) {
            let d = abs(light.at.x - pos.x) + abs(light.at.y - pos.y)
            parts.append("nearest \(light.status(atSeconds: atSeconds)), \(d) steps \(bearing(from: pos, to: light.at))")
        } else if let intersection = intersections(map: map).min(by: {
            abs($0.at.x - pos.x) + abs($0.at.y - pos.y) < abs($1.at.x - pos.x) + abs($1.at.y - pos.y)
        }) {
            parts.append("nearest intersection is controlled by \(control(map: map, intersection: intersection).rawValue), no traffic lights on quiet streets")
        }
        let furniture = streetFurniture(map: map, at: pos)
        if !furniture.isEmpty { parts.append(furniture) }
        parts.append("town centre shops and services cluster near the main street; suburbs have houses, schools and dairies; industrial and commercial zones, parks, rivers, bridges and rural farm edges sit where the real town puts them")
        return parts.joined(separator: ". ") + "."
    }

    public struct Audit {
        public let entrances: Int
        public let reachableEntrances: Int
        public let intersections: Int
        public let crossings: Int
        public let entrancesOnRoads: Int
    }

    /// Connectivity audit: BFS over walkable tiles from the largest
    /// walkable component; entrances count reachable if their front tile
    /// or an adjacent tile is in that component.
    public static func audit(map: GameMap) -> Audit {
        func walkable(_ p: P) -> Bool {
            let t = map.tile(p)
            return !GameMap.solid.contains(t) || map.entrances[p] != nil || t == "D" || t == "E"
        }
        var seen = Set<P>()
        var best = Set<P>()
        for y in 0..<map.height {
            for x in 0..<map.width {
                let start = P(x, y)
                guard walkable(start), !seen.contains(start) else { continue }
                var component = Set<P>()
                var queue = [start]
                seen.insert(start)
                while let p = queue.popLast() {
                    component.insert(p)
                    for dir in Dir.allCases {
                        let q = p + dir.delta
                        if walkable(q), !seen.contains(q) {
                            seen.insert(q); queue.append(q)
                        }
                    }
                }
                if component.count > best.count { best = component }
            }
        }
        var reachable = 0
        var onRoads = 0
        for entrance in map.entrances.values {
            let candidates = [entrance.p, entrance.front] + Dir.allCases.map { entrance.p + $0.delta }
            if candidates.contains(where: { best.contains($0) }) { reachable += 1 }
            if ["r", "u"].contains(map.tile(entrance.p)) { onRoads += 1 }
        }
        return Audit(entrances: map.entrances.count, reachableEntrances: reachable,
                     intersections: intersections(map: map).count,
                     crossings: crossings(map: map).count,
                     entrancesOnRoads: onRoads)
    }

    /// Ship-empty OSM/GeoJSON import slot: parse Charlie's own export and
    /// summarise it. Nothing is bundled; Google data is never used.
    public static func geoJSONSummary(_ data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let features = object["features"] as? [[String: Any]] else { return nil }
        var roads = 0, buildings = 0, names: [String] = []
        for feature in features {
            let props = feature["properties"] as? [String: Any] ?? [:]
            if props["highway"] != nil { roads += 1 }
            if props["building"] != nil { buildings += 1 }
            if let name = props["name"] as? String, names.count < 8 { names.append(name) }
        }
        return "GeoJSON import: \(features.count) features, \(roads) roads, \(buildings) buildings. Names include \(names.joined(separator: ", ")). \(attribution)"
    }
}

extension GameApp {
    public func mapRealText() -> String {
        RealisticLayout.readout(map: currentMap, at: pos,
                                atSeconds: Double(d.minutes * 60) + now)
    }
}
