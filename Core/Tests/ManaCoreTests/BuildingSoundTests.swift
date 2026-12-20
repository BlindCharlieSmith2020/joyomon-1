// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class BuildingSoundTests: XCTestCase {
    func testEveryBuildingKindHasAmbienceActionDoneAndCatalogueSlots() {
        let keys = Set(SoundCatalog.keys)
        for kind in BuildingKind.allCasesForSounds {
            XCTAssertTrue(BuildingSounds.ambience(kind).hasPrefix("amb_"), kind.rawValue)
            XCTAssertFalse(BuildingSounds.action(kind).isEmpty, kind.rawValue)
            XCTAssertTrue(keys.contains(BuildingSounds.ambience(kind)), BuildingSounds.ambience(kind))
            XCTAssertTrue(keys.contains(BuildingSounds.action(kind)), BuildingSounds.action(kind))
            XCTAssertTrue(keys.contains(BuildingSounds.done(kind)), BuildingSounds.done(kind))
        }
        XCTAssertEqual(BuildingSounds.action(.cafe), "svc_cafe_steam")
        XCTAssertEqual(BuildingSounds.ambience(.sports), "amb_gym")
        XCTAssertEqual(BuildingSounds.action(.sports), "svc_gym_whistle")
        XCTAssertEqual(BuildingSounds.action(.shop), "shop_till")
        XCTAssertEqual(BuildingSounds.ambience(.health), "amb_clinic")
    }
    func testServiceKindRouting() {
        func svc(_ id: String, _ name: String, _ place: String) -> GameService {
            GameService(id: id, name: name, place: place, category: "Test", cents: 0, minutes: 10,
                        desc: "", outcome: "", access: "", mood: 0, energy: 0, hygiene: 0)
        }
        XCTAssertEqual(BuildingSounds.kind(forService: svc("chemist_bp", "Blood pressure", "Chemist Warehouse")), .pharmacy)
        XCTAssertEqual(BuildingSounds.kind(forService: svc("cafe_catering", "Café table", "the café")), .cafe)
        XCTAssertEqual(BuildingSounds.kind(forService: svc("clinic_groom_care", "Team check", "the Joyomon Clinic")), .health)
        XCTAssertEqual(BuildingSounds.kind(forService: svc("tai", "Massage", "Tai Massage")), .massage)
    }
}
