// SPDX-License-Identifier: GPL-2.0-or-later
// Extreme graphic (Charlie, 2026-12-26): above Ultra, concrete
// per-action layers, no repeats, no generic tails. Worship, medical
// care and creature care stay dignified and tender.
import XCTest
@testable import ManaCore

final class ExtremeNarrationTests: XCTestCase {

    private let generic = ["come through clearly", "easy to notice",
                           "register as you go", "rich sensory detail",
                           "sounds and textures stand out", "all come through",
                           "extreme graphic", "ultra graphic", "realistic"]

    private func check(_ lines: [String], _ what: String) {
        XCTAssertEqual(Set(lines).count, lines.count, "\(what): line repeats")
        for line in lines {
            for phrase in generic {
                XCTAssertFalse(line.lowercased().contains(phrase),
                               "\(what): generic tail '\(phrase)' in: \(line)")
            }
        }
    }

    func testExtremePersistenceAndOldSaves() throws {
        var s = Settings(); s.description_intensity = "extreme"
        let back = try JSONDecoder().decode(Settings.self,
                                            from: JSONEncoder().encode(s))
        XCTAssertEqual(back.description_intensity, "extreme")
        // Existing saves keep their chosen intensity; Extreme is opt-in.
        let old = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertEqual(old.description_intensity, "graphic")
        var u = Settings(); u.description_intensity = "ultra"
        XCTAssertEqual(try JSONDecoder().decode(Settings.self,
                                                from: JSONEncoder().encode(u))
            .description_intensity, "ultra")
    }

    func testEveryExtremeLineIsUnique() {
        let all = ExtremeNarration.allDetails
        XCTAssertGreaterThanOrEqual(all.count, 300)
        XCTAssertEqual(Set(all).count, all.count,
                       "every authored Extreme line is unique")
        check(all, "extreme catalogue")
        // Repeated actions keep moving on, pass after pass.
        let passes = (0..<15).map {
            ExtremeNarration.dailyDetail(family: "shower", title: "Shampoo",
                                         occurrence: $0)
        }
        XCTAssertEqual(Set(passes).count, passes.count,
                       "repeated action never replays a line")
    }

    func testExtremeServicesAboveUltraNoRepeats() throws {
        let massage = try XCTUnwrap(ServiceCatalogue.service("tai_massage_60"))
        let ultra = BuildingSounds.servicePlan(massage, kind: .massage,
                                               timing: "realistic",
                                               intensity: "ultra",
                                               verbosity: "every_action")
        let extreme = BuildingSounds.servicePlan(massage, kind: .massage,
                                                 timing: "realistic",
                                                 intensity: "extreme",
                                                 verbosity: "every_action")
        XCTAssertEqual(extreme.stages.count, ultra.stages.count)
        check(extreme.stages.map(\.narration), "extreme massage")
        for (e, u) in zip(extreme.stages, ultra.stages) {
            XCTAssertTrue(e.narration.hasPrefix(u.narration),
                          "extreme builds on ultra for \(e.title)")
            XCTAssertGreaterThan(e.narration.count, u.narration.count,
                                 "extreme adds a layer for \(e.title)")
        }
        XCTAssertTrue(extreme.stages.contains { $0.narration.contains("tingling flush") })
        XCTAssertTrue(extreme.stages.contains { $0.narration.contains("arch is pressed") })

        for kind in [BuildingKind.hair, .dental, .cafe, .doctor,
                     .pharmacy, .sports, .vet, .lodging, .library] {
            let seq = BuildingSounds.actionSequence(massage, kind: kind,
                                                    intensity: "extreme")
            check(seq.map(\.narration), "extreme \(kind)")
        }
        // Summaries are concrete and unique too.
        let summary = BuildingSounds.servicePlan(massage, kind: .massage,
                                                 timing: "realistic",
                                                 intensity: "extreme",
                                                 verbosity: "stage_summaries")
        check(summary.stages.map(\.narration), "extreme massage summaries")
    }

    func testExtremeDailyLifeAboveUltraNoRepeats() {
        let plans: [(String, DailyLife.Plan)] = [
            ("shower", DailyLife.showerPlan),
            ("eating", DailyLife.eating(name: "a pie", minutes: 15)),
            ("drinking", DailyLife.drinking(name: "a flat white",
                                            minutes: 15, hot: true)),
            ("travel", Realified.travelPlan(mode: "bus",
                                            destination: "Kerikeri",
                                            minutes: 60)),
            ("care", Realified.carePlan(action: "bathe", name: "Kiwi")),
            ("sleep", Realified.sleepPlan(full: true, minutes: 480)),
            ("toilet", Realified.activityPlan(id: "toilet")),
            ("teeth", Realified.activityPlan(id: "teeth")),
            ("albatross", KingdomHalls.albatrossPlan(northbound: true,
                                                    joyomonName: "Kiwi")),
        ]
        for (name, plan) in plans {
            let ultra = DailyLife.actionStages(plan: plan, intensity: "ultra")
            let extreme = DailyLife.actionStages(plan: plan, intensity: "extreme")
            check(extreme.map(\.narration), "extreme \(name)")
            XCTAssertGreaterThan(extreme.map(\.narration.count).reduce(0, +),
                                 ultra.map(\.narration.count).reduce(0, +),
                                 "extreme richer than ultra: \(name)")
            let summary = DailyLife.actionStages(plan: plan, intensity: "extreme",
                                                 verbosity: "stage_summaries")
            check(summary.map(\.narration), "extreme \(name) summaries")
        }
        let shower = DailyLife.actionStages(plan: DailyLife.showerPlan,
                                            intensity: "extreme")
        XCTAssertTrue(shower.contains { $0.narration.contains("squeaks clean") })
        // Gentle still adds nothing.
        let gentle = DailyLife.actionStages(plan: DailyLife.showerPlan,
                                            intensity: "gentle")
        XCTAssertTrue(gentle.allSatisfy { !$0.narration.contains("squeaks clean") })
    }

    func testExtremeJoyomonCareEveryActionNoRepeats() {
        // Charlie, 2026-12-26: care Extreme graphic — defecation,
        // washing, playing, grooming, feeding and the rest, concrete
        // and dignified, no repeats.
        for action in ["feed", "water", "groom", "bathe", "toilet",
                       "play", "pat", "rest"] {
            let plan = Realified.carePlan(action: action, name: "Kiwi")
            let ultra = DailyLife.actionStages(plan: plan, intensity: "ultra")
            let extreme = DailyLife.actionStages(plan: plan, intensity: "extreme")
            check(extreme.map(\.narration), "extreme care \(action)")
            check(ultra.map(\.narration), "ultra care \(action)")
            XCTAssertEqual(Set(extreme.map(\.title)).count, extreme.count,
                           "care \(action): every stage is its own action")
            XCTAssertGreaterThan(extreme.map(\.narration.count).reduce(0, +),
                                 ultra.map(\.narration.count).reduce(0, +),
                                 "extreme richer than ultra: care \(action)")
            let summary = DailyLife.actionStages(plan: plan, intensity: "extreme",
                                                 verbosity: "stage_summaries")
            check(summary.map(\.narration), "extreme care \(action) summaries")
            // Gentle adds no Extreme layer.
            let gentle = DailyLife.actionStages(plan: plan, intensity: "gentle")
            check(gentle.map(\.narration), "gentle care \(action)")
        }
        let toilet = DailyLife.actionStages(
            plan: Realified.carePlan(action: "toilet", name: "Kiwi"),
            intensity: "extreme")
        XCTAssertEqual(Realified.carePlan(action: "toilet", name: "Kiwi").minutes, 10)
        XCTAssertTrue(toilet.contains { $0.narration.contains("Droppings pass") })
        XCTAssertTrue(toilet.contains { $0.narration.contains("privacy") })
        XCTAssertTrue(toilet.contains { $0.narration.contains("soap") })
        let bathe = DailyLife.actionStages(
            plan: Realified.carePlan(action: "bathe", name: "Kiwi"),
            intensity: "extreme")
        XCTAssertTrue(bathe.contains { $0.narration.contains("between-toe grit") })
        let groom = DailyLife.actionStages(
            plan: Realified.carePlan(action: "groom", name: "Kiwi"),
            intensity: "extreme")
        XCTAssertTrue(groom.contains { $0.narration.contains("tease the mat apart") })
        let feed = DailyLife.actionStages(
            plan: Realified.carePlan(action: "feed", name: "Kiwi"),
            intensity: "extreme")
        XCTAssertTrue(feed.contains { $0.narration.contains("polishing the bowl") })
        let play = DailyLife.actionStages(
            plan: Realified.carePlan(action: "play", name: "Kiwi"),
            intensity: "extreme")
        XCTAssertTrue(play.contains { $0.narration.contains("Saliva-damp") })
        // Pet toilet care is species-dignified too.
        var cat = Pet(id: "c", species: .cat, name: "Marmalade")
        let result = cat.care(.toilet)
        XCTAssertEqual(result.minutes, 10)
        XCTAssertTrue(result.narration.contains("litter tray"))
        XCTAssertTrue(result.narration.contains("Dignity"))
    }

    func testExtremeSicknessOptislimMeetingCyber() {
        // Every sickness has its own Extreme layer, distinct from Ultra.
        var extremeLines: [String] = []
        for sickness in Sicknesses.all {
            let extreme = Sicknesses.description(sickness, intensity: "extreme")
            let ultra = Sicknesses.description(sickness, intensity: "ultra")
            XCTAssertTrue(extreme.hasPrefix(ultra), sickness.id)
            XCTAssertGreaterThan(extreme.count, ultra.count, sickness.id)
            extremeLines.append(extreme)
        }
        XCTAssertEqual(Set(extremeLines).count, extremeLines.count)

        let bad = Optislim.Shake(packFlavour: "chocolate",
                                 actualFlavour: "warm banana custard",
                                 texture: "lumpy porridge texture",
                                 disgusting: true)
        XCTAssertTrue(bad.summary(for: "Yours", intensity: "extreme")
            .contains("gritty film"))
        XCTAssertGreaterThan(bad.summary(for: "Yours", intensity: "extreme").count,
                             bad.summary(for: "Yours", intensity: "ultra").count)
        let nice = Optislim.Shake(packFlavour: "chocolate",
                                  actualFlavour: "chocolate",
                                  texture: "velvety smooth texture",
                                  disgusting: false)
        XCTAssertTrue(nice.summary(for: "Yours", intensity: "extreme")
            .contains("Cold silk"))

        // Meeting: dignified, per-stage, no repeated tail at any level.
        let meeting = KingdomHalls.meetingPlan(hall: "Waipapa Kingdom Hall",
                                               intensity: "extreme")
        let meetingStages = DailyLife.actionStages(plan: meeting, intensity: "extreme")
        check(meetingStages.map(\.narration), "extreme meeting")
        XCTAssertTrue(meetingStages.contains { $0.narration.contains("harmony vibrates") })
        let ultraMeeting = KingdomHalls.meetingPlan(hall: "Waipapa Kingdom Hall",
                                                    intensity: "ultra")
        XCTAssertEqual(Set(ultraMeeting.stages.map(\.narration)).count,
                       ultraMeeting.stages.count,
                       "ultra meeting stages no longer share one tail")

        let cyber = CyberAttack.opening(intensity: "extreme")
        XCTAssertTrue(cyber.contains("walk across the table"))
        XCTAssertGreaterThan(cyber.count,
                             CyberAttack.opening(intensity: "ultra").count)
    }

    func testExtremeBattlesEveryMoveAndEventNoRepeats() {
        // Every move in the game has its own Extreme layer, and every
        // attacking type its own concrete impact wording.
        let moveLines = Moves.all.map {
            ExtremeNarration.battleDetail(kind: "move", actor: "Kiwipi",
                                          target: "Weka", move: $0)
        }
        XCTAssertEqual(Set(moveLines).count, moveLines.count,
                       "every move's Extreme layer is unique")
        check(moveLines, "extreme moves")
        for type in PType.allCases {
            let line = ExtremeNarration.battleDetail(
                kind: "move", actor: "Kiwipi", target: "Weka",
                move: Moves.all.first { $0.type == type })
            XCTAssertFalse(line.isEmpty, "\(type) has an Extreme layer")
        }
        // Repeated exchanges move on, pass after pass.
        let passes = (0..<15).map {
            ExtremeNarration.battleDetail(kind: "plainHit", actor: "Kiwipi",
                                          target: "Weka", occurrence: $0)
        }
        XCTAssertEqual(Set(passes).count, passes.count)

        // A whole Extreme battle: every event carries a layer, no
        // event text repeats, and it is richer than the same battle
        // at graphic intensity.
        func fight(intensity: String) -> [String] {
            var r = RNG(seed: 42)
            let mine = Creature(species: "kiwipi", level: 30, rng: &r)
            let foe = Creature(species: "weka", level: 28, rng: &r)
            let b = Battle(trainer: nil, mine: [mine], foes: [foe],
                           rng: RNG(seed: 7))
            b.intensity = intensity
            var texts: [String] = []
            b.start(); texts += b.events.map(\.text)
            var n = 0
            while b.result == nil && n < 30 {
                b.act(.move(0)); texts += b.events.map(\.text); n += 1
            }
            return texts
        }
        let extreme = fight(intensity: "extreme")
        let graphic = fight(intensity: "graphic")
        check(extreme, "extreme battle")
        XCTAssertGreaterThan(extreme.map(\.count).reduce(0, +),
                             graphic.map(\.count).reduce(0, +),
                             "extreme battle richer than graphic")
        XCTAssertTrue(extreme.contains { $0.contains("commits to") },
                      "move use carries its Extreme layer")
    }

    func testExtremeCutscenesEveryLineNoRepeats() {
        // Story beats from across the game, each line layered by its
        // own content; a whole scene never repeats wording.
        let scene: [(String?, String)] = [
            ("Professor Kingi", "Kia ora, and welcome to Aotearoa!"),
            ("Professor Kingi", "I have seven young Joyomon who each need a friend. Listen to them, then choose."),
            ("Tama", "Let's have a practice battle! Come on!"),
            (nil, "The grunt drops the kiwi egg and runs off south. You carefully pick it up."),
            ("Ranger Aroha", "Is that a kiwi egg? Oh, thank goodness."),
            ("Stacey Vane", "The Gorse Syndicate is shipping rare Joyomon overseas from this harbour."),
            (nil, "Stacey's crew scatters. Priya jogs up the wharf."),
            ("Grant Marsh", "Once this drill hits hot water, the Syndicate will sell the steam."),
            (nil, "The drill sputters and dies by the geysers."),
            ("Victor Thorne", "Enjoy your win. My people are already across the strait."),
            (nil, "Victor boards a fast boat and disappears across the harbour."),
            ("Mei", "Thank you! Seals need their rest on these rocks."),
            (nil, "Grant's net snaps. A vast shadow passes overhead."),
            (nil, "Ferns part, and a moa steps out of the hidden valley."),
            ("Mum", "Come here and give your mum a hug."),
            (nil, "The end of the story, for now. Thank you for playing."),
        ]
        let lines = scene.enumerated().map { i, line in
            line.1 + " " + ExtremeNarration.cutsceneDetail(
                speaker: line.0, text: line.1, index: i, total: scene.count)
        }
        check(lines, "extreme cutscene")
        // Content chooses the layer.
        XCTAssertTrue(lines[3].contains("warm and fragile"))
        XCTAssertTrue(lines[7].contains("drill's rumble"))
        XCTAssertTrue(lines[11].contains("Seal barks"))
        XCTAssertTrue(lines[13].contains("Ferns brush"))
        // Same line heard again later is worded differently.
        let again = ExtremeNarration.cutsceneDetail(
            speaker: "Professor Kingi", text: scene[0].1, occurrence: 1)
        XCTAssertNotEqual(again, ExtremeNarration.cutsceneDetail(
            speaker: "Professor Kingi", text: scene[0].1, occurrence: 0))
    }

    func testExtremeEvolutionAndAllServiceKinds() {
        var r = RNG(seed: 3)
        let c = Creature(species: "ruruowlet", level: 20, rng: &r)
        let scene = EvolutionScene(creature: c, to: "ruru", intensity: "extreme")
        let opening = scene.opening.map(\.text)
        check(opening, "extreme evolution opening")
        XCTAssertTrue(opening[0].contains("Light and warmth"))
        let closing = scene.complete().map(\.text).filter { !$0.isEmpty }
        check(closing, "extreme evolution closing")
        XCTAssertTrue(closing.contains { $0.contains("new call rings out") })

        // Every building kind's service sequence is Extreme-layered
        // and repeat-free, including the default/generic kinds.
        let svc = ServiceCatalogue.service("tai_massage_60")!
        for kind in BuildingKind.allCasesForSounds {
            let seq = BuildingSounds.actionSequence(svc, kind: kind,
                                                    intensity: "extreme")
            check(seq.map(\.narration), "extreme service \(kind)")
            let ultra = BuildingSounds.actionSequence(svc, kind: kind,
                                                      intensity: "ultra")
            XCTAssertGreaterThan(seq.map(\.narration.count).reduce(0, +),
                                 ultra.map(\.narration.count).reduce(0, +),
                                 "extreme richer than ultra: \(kind)")
        }
        XCTAssertFalse(ExtremeNarration.serviceOutcomeDetail(
            kind: .massage, name: "Tai massage", place: "the studio").isEmpty)
    }
}
