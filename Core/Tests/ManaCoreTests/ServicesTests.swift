// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class ServicesTests: XCTestCase {
    func testDoctorConlinLockeAppointments() {
        XCTAssertTrue(ServiceCatalogue.doctor.contains { $0.name.contains("Doctor Conlin Locke") })
        XCTAssertEqual(ServiceCatalogue.service("gp_standard")?.cents, 6500)
        XCTAssertEqual(ServiceCatalogue.service("gp_csc")?.cents, 1950)
        XCTAssertTrue(ServiceCatalogue.doctor.filter { $0.id != "gp_phone" }.allSatisfy { $0.access.contains("Step-free") })
    }

    func testHospitalDepartmentsFreeAndAccessible() {
        for id in ["hosp_ae", "hosp_outpatients", "hosp_orthotics", "hosp_neurology", "hosp_cardiology",
                   "hosp_eye", "hosp_audiology", "hosp_xray", "hosp_ct", "hosp_mri", "hosp_physio",
                   "hosp_ot", "hosp_speech", "hosp_dietitian", "hosp_fracture", "hosp_pharmacy",
                   "hosp_mental_health", "hosp_dental", "hosp_mobility"] {
            let svc = ServiceCatalogue.service(id)
            XCTAssertNotNil(svc, id)
            XCTAssertEqual(svc?.cents, 0, id)
            XCTAssertTrue(svc?.access.contains("accessible toilets") ?? false, id)
        }
        XCTAssertGreaterThanOrEqual(ServiceCatalogue.hospital.count, 20)
    }

    func testShopServicesIncludingTaiMassage() {
        XCTAssertEqual(ServiceCatalogue.service("tai_massage_60")?.cents, 8500)
        XCTAssertEqual(ServiceCatalogue.service("tai_massage_60")?.place, "Tai Massage")
        for id in ["haircut", "barber", "dentist_check", "optometrist", "chemist_vaccine",
                   "noel_setup", "one_nz_help", "asb_bank", "library_help", "vet_check",
                   "northable_assessment", "cafe_catering", "dairy_delivery"] {
            XCTAssertNotNil(ServiceCatalogue.service(id), id)
        }
        XCTAssertGreaterThanOrEqual(ServiceCatalogue.shops.count, 30)
        let ids = ServiceCatalogue.all.map { $0.id }
        XCTAssertEqual(Set(ids).count, ids.count, "service ids must be unique")
        XCTAssertTrue(ServiceCatalogue.all.allSatisfy { $0.minutes > 0 && !$0.outcome.isEmpty && !$0.access.isEmpty })
    }

    func testBookingSlotsAndAppointmentSaveRoundTrip() throws {
        let gp = ServiceCatalogue.service("gp_standard")!
        let slots = ServiceCatalogue.slots(for: gp, day: 3, minutes: 8 * 60)
        XCTAssertFalse(slots.isEmpty)
        XCTAssertTrue(slots.allSatisfy { $0.day > 3 || $0.minutes > 8 * 60 })
        let ae = ServiceCatalogue.service("hosp_ae")!
        XCTAssertEqual(ServiceCatalogue.slots(for: ae, day: 3, minutes: 600).first?.minutes, 600)

        var d = SaveData()
        d.appointments = [GameAppointment(id: "gp_standard-4-540", serviceID: "gp_standard",
                                          title: gp.name, place: gp.place, day: 4, minutes: 540,
                                          duration: 15, priceCents: 6500, accessNotes: gp.access)]
        let back = try JSONDecoder().decode(SaveData.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.appointments.count, 1)
        XCTAssertTrue(back.appointments[0].label.contains("Doctor Conlin Locke"))
        XCTAssertTrue(back.appointments[0].label.contains("$65.00"))
        // Older saves without appointments still load.
        let old = try JSONDecoder().decode(SaveData.self, from: Data(#"{"name":"Charlie","started":true}"#.utf8))
        XCTAssertTrue(old.appointments.isEmpty)
    }
}
