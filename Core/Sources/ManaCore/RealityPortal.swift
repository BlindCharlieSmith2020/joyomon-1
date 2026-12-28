// SPDX-License-Identifier: GPL-2.0-or-later
// 1.4.19: the Reality Portal. Every Joyomon Clinic has a clearly labelled
// Reality Portal leading to Charlie's bedroom as a warm, safe in-game room,
// with rest, save and a return portal to the same clinic. It is a door
// inside the game world, narrated concretely — not real-world travel.
import Foundation

public enum RealityPortal {
    public static let bedroomID = "reality_bedroom"
    /// Fixed square in every clinic (all clinics share one layout): clear
    /// floor in the waiting area, reachable from the entrance.
    public static let clinicPortalAt = P(3, 5)
    public static let bedroomPortalAt = P(9, 1)
    public static let bedroomArrival = P(8, 2)
    public static let clinicLabel = "the Reality Portal to Charlie's bedroom, in-game"
    public static let bedroomLabel = "the Reality Portal back to the Joyomon Clinic, in-game"

    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "loop_reality_portal", desc: "Reality Portal beacon loop in every Joyomon Clinic and in Charlie's bedroom, warm shimmering chime, spatial, louder approaching. Generated unless you supply loop_reality_portal.wav", loops: true, ext: "wav"),
        SoundRow(key: "svc_reality_portal", desc: "Stepping through the Reality Portal, warm whoosh and chime. Generated unless you supply svc_reality_portal.wav", loops: false, ext: "wav"),
    ]

    public static func isClinic(_ mapID: String) -> Bool { mapID.hasSuffix("_clinic") }
    public static func portalAt(mapID: String) -> P? {
        if isClinic(mapID) { return clinicPortalAt }
        if mapID == bedroomID { return bedroomPortalAt }
        return nil
    }
    public static func label(mapID: String) -> String {
        mapID == bedroomID ? bedroomLabel : clinicLabel
    }

    public static func bedroomMap() -> GameMap {
        let m = GameMap(id: bedroomID, name: "Charlie's bedroom, through the Reality Portal",
                        rows: ["###########",
                               "#B.W..J..X#",
                               "#.........#",
                               "#.A....K..#",
                               "#...mm....#",
                               "###########"],
                        ground: "carpet", indoor: true, music: "mus_home",
                        ambience: "amb_home", town: "whangarei", region: "whangarei")
        m.intro = "Your own bedroom, recreated inside the game through the Reality Portal: warm, safe and quiet. Your bed is in the north-west corner, wardrobe beside it, bookcase along the north wall, a chair to sit in, a basin in the corner, and the Reality Portal back to the clinic singing in the north-east corner. Rest, save, or step back through whenever you like."
        m.warmth = 0.75
        m.fixtures["A"] = (name: "your comfy chair", text: "Your comfy chair. You sit for a moment and let your shoulders drop.")
        m.fixtures["J"] = (name: "your bookcase", text: "Your bookcase, full of familiar books and treasures. You run a hand along the spines.")
        m.fixtures["X"] = (name: bedroomLabel, text: "The Reality Portal hums warmly, ready to take you back to the clinic inside the game.")
        return m
    }

    public static func arrivalText(intensity: String) -> String {
        switch intensity {
        case "gentle":
            return "You step through the Reality Portal into Charlie's bedroom, recreated inside the game. It is warm, safe and quiet. Your bed, chair and bookcase are here, and the portal back to the clinic is in the north-east corner."
        case "vivid":
            return "Warm light folds around you and the clinic sounds melt into bedroom quiet. Carpet softens your steps, familiar air surrounds you, and your bed waits in the corner like an old friend."
        case "ultra":
            return "The portal's warm shimmer washes over your skin, clinic tile giving way to soft carpet under your shoes, antiseptic smell replaced by clean bedding, warm air and home. Your bed is made in the north-west corner, wardrobe beside it, bookcase along the wall, chair waiting, and the portal sings softly behind you in the north-east corner, ready to take you back."
        case "extreme":
            return "First the chime rises through your chest, then warm air folds around your face and hands, clinic sounds thinning as bedroom quiet thickens; carpet compresses softly under each shoe, your cane taps muffled, bedding smells clean and familiar, the chair cushion waits with its known give, bookcase spines stand in their remembered order, and the portal's shimmer cools on your skin as it settles behind you in the north-east corner, humming its return note."
        default:
            return "Warm shimmer, a soft whoosh, and the clinic is gone: carpet under your shoes, clean bedding in the air, your bed made in the corner, chair and bookcase where they belong. Charlie's bedroom, recreated inside the game, warm and safe. The Reality Portal back to the clinic sings in the north-east corner."
        }
    }

    public static func returnText(clinicName: String, intensity: String) -> String {
        switch intensity {
        case "gentle":
            return "You step back through the Reality Portal into \(clinicName), inside the game. The clinic is just as you left it."
        case "vivid":
            return "Bedroom quiet folds away and clinic sounds return: soft chimes, clean air, tile under your shoes in \(clinicName)."
        case "ultra":
            return "Warm shimmer washes over you again, carpet softness giving way to cool clinic tile, bedding smell replaced by clean clinic air, the healing counter and waiting chairs back around you in \(clinicName), exactly where you left them."
        case "extreme":
            return "The portal chime climbs, bedroom warmth thins off your skin, carpet muffle sharpens into tile taps under your cane, clean clinic air fills your nose, chair legs and counter edges return to their places, and the shimmer cools behind you as \(clinicName) settles back into the world, unchanged and waiting."
        default:
            return "Warm shimmer, a soft whoosh, and tile is under your shoes again: clean clinic air, waiting chairs, the healing counter nearby. Back in \(clinicName), inside the game, exactly where you left it."
        }
    }

    public static func listenText(inBedroom: Bool, intensity: String) -> String {
        if inBedroom {
            return intensity == "gentle"
                ? "The portal hums softly, ready to return you to the clinic in the game."
                : "The portal sings a warm, steady note in the corner, shimmering air brushing your face when you stand close, bedroom quiet on this side and clinic sounds faintly folded inside the hum."
        }
        return intensity == "gentle"
            ? "The Reality Portal hums warmly. It leads to Charlie's bedroom inside the game, where you can rest and save, then return here."
            : "The portal stands in the clinic waiting area singing a warm shimmering note, air moving gently against your face, a faint smell of clean bedding and home folded into the clinic air. Through it, inside the game, is Charlie's bedroom: bed, chair, bookcase, rest and save, with the same portal back here."
    }
}

extension GameApp {
    public var inRealityBedroom: Bool { d.map == RealityPortal.bedroomID }
    public var inClinic: Bool { RealityPortal.isClinic(d.map) }

    /// Accessible menu for the portal, from interacting with it or from
    /// the game menu while in a clinic or the bedroom.
    public func openRealityPortal() {
        let inBedroom = inRealityBedroom
        var items: [MenuItem] = []
        if inBedroom {
            let clinicName = World.maps[d.portalReturnClinic]?.name ?? "the Joyomon Clinic"
            items.append(MenuItem("Step through the Reality Portal back to \(clinicName), in-game", { [unowned self] in
                self.popQuiet(); self.travelThroughPortal()
            }))
            items.append(MenuItem("Rest in your bed", { [unowned self] in self.popQuiet(); self.bedMenu() }))
            items.append(MenuItem("Save game here in your bedroom", { [unowned self] in self.saveGame() }))
            items.append(MenuItem("Sit in your comfy chair for a while", { [unowned self] in
                self.passTime(15); self.d.needs.add("energy", 8); self.d.needs.add("mood", 8)
                self.sfx("jin_heal", vol: 0.55); self.haptic("heal")
                self.say("You sink into your comfy chair, cushion giving in the familiar places, feet up, breath slowing, bedroom quiet wrapping around you. Energy and mood restored a little.", true)
                self.save()
            }))
        } else {
            items.append(MenuItem("Step through the Reality Portal to Charlie's bedroom, in-game", { [unowned self] in
                self.popQuiet(); self.travelThroughPortal()
            }))
            items.append(MenuItem("Listen to the Reality Portal and hear what is through it", { [unowned self] in
                self.sfx("loop_reality_portal", vol: 0.8)
                self.say(RealityPortal.listenText(inBedroom: false, intensity: self.set.description_intensity), true)
            }))
        }
        items.append(MenuItem(inBedroom ? "Stay in your bedroom" : "Not now, stay in the clinic", { [unowned self] in self.pop() }))
        push(menu(inBedroom ? "Reality Portal, back to the clinic" : "Reality Portal to Charlie's bedroom",
                  items,
                  intro: RealityPortal.listenText(inBedroom: inBedroom, intensity: set.description_intensity)
                      + " This is a door inside the game world."))
    }

    public func travelThroughPortal() {
        sfx("svc_reality_portal"); haptic("heal")
        passTime(1)
        if inRealityBedroom {
            let clinicID = World.maps[d.portalReturnClinic] != nil ? d.portalReturnClinic : "whangarei_clinic"
            let clinicName = World.maps[clinicID]?.name ?? "the Joyomon Clinic"
            let back = P(d.portalReturnX, d.portalReturnY)
            d.map = clinicID
            // Arrive beside the portal, never on it, facing it.
            pos = (back.x == 0 && back.y == 0) ? P(3, 4) : back
            if pos == RealityPortal.clinicPortalAt { pos = P(3, 4) }
            d.facing = pos.y > RealityPortal.clinicPortalAt.y ? .north : .south
            d.lastClinic = clinicID
            enterMapAudio(); updateLoops()
            say(RealityPortal.returnText(clinicName: clinicName, intensity: set.description_intensity)
                + " " + aheadText(), true)
        } else if inClinic {
            d.portalReturnClinic = d.map
            d.portalReturnX = pos.x
            d.portalReturnY = pos.y
            d.map = RealityPortal.bedroomID
            pos = RealityPortal.bedroomArrival
            d.facing = .north
            d.needs.add("mood", 6)
            enterMapAudio(); updateLoops()
            say(RealityPortal.arrivalText(intensity: set.description_intensity)
                + " " + aheadText(), true)
        } else {
            say("There is no Reality Portal here. Every Joyomon Clinic has one in its waiting area.", true)
            return
        }
        save()
    }

    /// Spoken direction and distance to the portal, for Where am I.
    public func portalWhereText() -> String {
        guard let at = RealityPortal.portalAt(mapID: d.map) else { return "" }
        let dx = at.x - pos.x, dy = at.y - pos.y
        let dist = abs(dx) + abs(dy)
        if dist == 0 { return " You are standing at \(RealityPortal.label(mapID: d.map))." }
        return " \(RealityPortal.label(mapID: d.map).capitalizedFirst) is \(describeOffset(P(dx, dy))), \(plural(dist, "step")) away, singing its beacon while you walk."
    }
}
