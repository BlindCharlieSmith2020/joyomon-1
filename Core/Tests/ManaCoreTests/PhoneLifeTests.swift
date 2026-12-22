// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
@testable import ManaCore

final class PhoneLifeTests: XCTestCase {
    func testDescriptionIntensityDefaultsGraphicAndOldSaveDecodes() throws {
        XCTAssertEqual(Settings().description_intensity, "graphic")
        XCTAssertEqual(Settings().sickness_frequency, "normal")
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertEqual(old.description_intensity, "graphic")
        var s = Settings(); s.description_intensity = "gentle"; s.sickness_frequency = "low"
        let back = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back.description_intensity, "gentle")
        XCTAssertEqual(back.sickness_frequency, "low")
    }
    func testSicknessCatalogueAndDescriptions() {
        XCTAssertEqual(Set(Sicknesses.all.map(\.id)), ["cold", "flu", "gastro", "covid", "sore_throat", "hay_fever", "migraine", "tummy_bug"])
        let flu = Sicknesses.get("flu")!
        XCTAssertTrue(Sicknesses.description(flu, intensity: "gentle").contains("achy"))
        XCTAssertTrue(Sicknesses.description(flu, intensity: "graphic").contains("wet gumboots"))
        XCTAssertNil(Sicknesses.get("none"))
    }
    func testContactsAndMessageRoundTrip() throws {
        XCTAssertTrue(PhoneContacts.all.contains { $0.name == "Mum Mere" })
        XCTAssertTrue(PhoneContacts.all.allSatisfy { !$0.topics.isEmpty && !$0.textReplies.isEmpty })
        var d = SaveData()
        d.phoneMessages = [PhoneMessage(contactID: "mum", incoming: false, text: "Kia ora Mum", day: 2, minutes: 600)]
        d.sicknessID = "cold"; d.sicknessDaysLeft = 2; d.laptopReader = "NVDA"
        let back = try JSONDecoder().decode(SaveData.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.phoneMessages.first?.text, "Kia ora Mum")
        XCTAssertEqual(back.sicknessID, "cold")
        XCTAssertEqual(back.laptopReader, "NVDA")
        let old = try JSONDecoder().decode(SaveData.self, from: Data("{}".utf8))
        XCTAssertTrue(old.phoneMessages.isEmpty)
        XCTAssertEqual(old.sicknessID, "")
    }
    func testServiceHapticsBuildingStageAndIntensity() {
        let massage = ServiceHaptics.pattern(kind: .massage, stage: 2)
        let hair = ServiceHaptics.pattern(kind: .hair, stage: 2)
        XCTAssertFalse(massage.isEmpty); XCTAssertFalse(hair.isEmpty)
        XCTAssertNotEqual(massage.map(\.hi), hair.map(\.hi))
        let checkIn = ServiceHaptics.pattern(kind: .cafe, stage: 0)
        let main = ServiceHaptics.pattern(kind: .cafe, stage: 2)
        XCTAssertLessThan(checkIn.map(\.hi).max()!, main.map(\.hi).max()!)
        let quiet = ServiceHaptics.pattern(kind: .sports, stage: 2, intensity: 0.5)
        let loud = ServiceHaptics.pattern(kind: .sports, stage: 2, intensity: 1.5)
        XCTAssertLessThan(quiet.map(\.lo).max()!, loud.map(\.lo).max()!)
        XCTAssertTrue(ServiceHaptics.pattern(kind: .sports, stage: 2, intensity: 0).allSatisfy { $0.lo == 0 && $0.hi == 0 })
        XCTAssertEqual(ServiceHaptics.triggerKind(.massage), "service_massage")
        XCTAssertEqual(Settings().service_haptic_intensity, 1.0)
    }
    func testPhoneLifeSoundSlotsInCatalogue() {
        for row in PhoneLifeSounds.catalogueRows {
            XCTAssertTrue(SoundCatalog.keys.contains(row.key), row.key)
        }
    }
}
