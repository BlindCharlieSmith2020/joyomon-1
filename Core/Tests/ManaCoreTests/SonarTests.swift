import XCTest
@testable import ManaCore
final class SonarTests: XCTestCase {
    func testCardinalTones() {
        XCTAssertEqual(Sonar.tones.map { $0.freq }, [220, 146.83, 440, 880])
        XCTAssertEqual(Sonar.tones[2].pan, -0.85); XCTAssertEqual(Sonar.tones[3].pan, 0.85)
    }
    func testGainFadesAndCutsOff() {
        XCTAssertGreaterThan(Sonar.gain(distance: 1, range: 8, volume: 0.8, rms: 1),
                             Sonar.gain(distance: 4, range: 8, volume: 0.8, rms: 1))
        XCTAssertEqual(Sonar.gain(distance: 9, range: 8, volume: 0.8, rms: 1), 0)
    }
    func testSettingsRoundTripDefaults() throws {
        let s = Settings(); XCTAssertEqual(s.sonar_range, 8); XCTAssertEqual(s.sonar_volume, 0.8, accuracy: 0.001)
        let back = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back, s)
    }
}
