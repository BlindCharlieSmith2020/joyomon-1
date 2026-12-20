// SPDX-License-Identifier: GPL-2.0-or-later
// Building and service sounds: every building kind has its own ambience
// loop and service-action earcon. All new keys are ship-empty import slots:
// put e.g. amb_library.wav or svc_cafe_steam.wav in Sounds to replace the
// generated fallback; with no file the app synthesises a gentle version.
import Foundation

public enum BuildingSounds {
    public static func ambience(_ kind: BuildingKind) -> String {
        switch kind {
        case .house: return "amb_home"
        case .park, .landmark: return "amb_park"
        case .marae: return "amb_marae"
        case .library: return "amb_library"
        case .museum: return "amb_museum"
        case .worship: return "amb_worship"
        case .school, .kindy: return "amb_school"
        case .hall: return "amb_hall"
        case .theatre: return "amb_theatre"
        case .lodging: return "amb_lodging"
        case .sports: return "amb_gym"
        case .health, .doctor: return "amb_clinic"
        case .hospital: return "amb_hospital"
        case .dental: return "amb_dental"
        case .pharmacy: return "amb_pharmacy"
        case .vet, .pet: return "amb_vet"
        case .hair: return "amb_hair_salon"
        case .massage: return "amb_massage"
        case .bank: return "amb_bank"
        case .civic: return "amb_civic"
        case .office: return "amb_office"
        case .cafe: return "amb_cafe"
        case .pub: return "amb_pub"
        case .food, .dairy: return "amb_food_shop"
        case .tech: return "amb_tech_shop"
        case .workshop: return "amb_workshop"
        case .big, .clothes, .books, .shop: return "amb_shop"
        }
    }

    /// The sound of the service itself being used here.
    public static func action(_ kind: BuildingKind) -> String {
        switch kind {
        case .house: return "svc_house_kettle"
        case .park, .landmark: return "svc_park_birds"
        case .marae: return "svc_marae_welcome"
        case .library: return "svc_library_page"
        case .museum: return "svc_museum_guide"
        case .worship: return "svc_worship_bell"
        case .school, .kindy: return "svc_school_bell"
        case .hall: return "svc_hall_chairs"
        case .theatre: return "svc_theatre_curtain"
        case .lodging: return "svc_lodging_key"
        case .sports: return "svc_gym_whistle"
        case .health, .doctor: return "clinic_counter"
        case .hospital: return "svc_hospital_monitor"
        case .dental: return "svc_dental_chair"
        case .pharmacy: return "svc_pharmacy_bottle"
        case .vet, .pet: return "svc_vet_check"
        case .hair: return "svc_hair_scissors"
        case .massage: return "svc_massage_calm"
        case .bank: return "svc_bank_counter"
        case .civic: return "svc_civic_counter"
        case .office: return "svc_office_keyboard"
        case .cafe: return "svc_cafe_steam"
        case .pub: return "svc_pub_glasses"
        case .food, .dairy, .big, .clothes, .books, .shop: return "shop_till"
        case .tech: return "svc_tech_scanner"
        case .workshop: return "svc_workshop_tools"
        }
    }

    public static func done(_ kind: BuildingKind) -> String { "svc_done_\(kind.rawValue)" }

    public static func kind(forService svc: GameService) -> BuildingKind {
        let t = (svc.id + " " + svc.name + " " + svc.place + " " + svc.category).lowercased()
        if t.contains("tai massage") || t.contains("massage") { return .massage }
        if t.contains("chemist") || t.contains("pharmacy") || t.contains("pharmacist") { return .pharmacy }
        if t.contains("noel") || t.contains("one nz") || t.contains("phone repair") || t.contains("tech") { return .tech }
        if t.contains("cafe") || t.contains("café") || t.contains("coffee") { return .cafe }
        if t.contains("clinic_groom") || t.contains("joyomon clinic") { return .health }
        if t.contains("vet") || t.contains("groomer") { return .vet }
        if t.contains("hospital") || t.hasPrefix("hosp_") || t.contains(" hosp_") { return .hospital }
        if t.contains("doctor") || t.contains("locke") || t.hasPrefix("doc_") { return .doctor }
        if t.contains("dental") || t.contains("dentist") { return .dental }
        if t.contains("hair") || t.contains("barber") { return .hair }
        if t.contains("northable") || t.contains("physio") || t.contains("podiatrist") || t.contains("optometrist") { return .health }
        if t.contains("bank") || t.contains("post") { return .bank }
        if t.contains("library") { return .library }
        if t.contains("gym") || t.contains("exercise") || t.contains("pool") { return .sports }
        if t.contains("dairy") || t.contains("delivery") { return .dairy }
        if t.contains("dry clean") || t.contains("laundry") || t.contains("repair") || t.contains("locksmith") || t.contains("shoe") { return .workshop }
        return Buildings.kind(name: svc.place, what: svc.name, intro: svc.category)
    }

    public static var catalogueRows: [SoundRow] {
        var seen = Set<String>()
        var rows: [SoundRow] = []
        func add(_ key: String, _ desc: String, _ loops: Bool) {
            guard seen.insert(key).inserted else { return }
            rows.append(SoundRow(key: key, desc: desc, loops: loops, ext: "wav"))
        }
        for kind in BuildingKind.allCasesForSounds {
            add(ambience(kind), "Background inside a \(kind.rawValue) building. Generated unless you supply \(ambience(kind)).wav", true)
            add(action(kind), "Using the service in a \(kind.rawValue) building. Generated unless you supply \(action(kind)).wav", false)
            add(done(kind), "Finished using the service in a \(kind.rawValue) building. Generated unless you supply \(done(kind)).wav", false)
        }
        add("svc_booking_chime", "Booking an appointment. Generated unless you supply svc_booking_chime.wav", false)
        add("svc_booking_cancel", "Cancelling an appointment. Generated unless you supply svc_booking_cancel.wav", false)
        return rows
    }
}

extension BuildingKind {
    public static var allCasesForSounds: [BuildingKind] {
        [.house, .park, .marae, .library, .museum, .worship, .school, .kindy, .hall, .theatre,
         .lodging, .sports, .health, .doctor, .hospital, .dental, .pharmacy, .vet, .hair, .massage,
         .bank, .civic, .office, .cafe, .pub, .food, .dairy, .big, .clothes, .books, .tech, .pet,
         .workshop, .shop, .landmark]
    }
}
