import XCTest
@testable import ManaCore

final class PetsVillainsTests: XCTestCase {

    // MARK: Pets: species and shelter catalogue

    func testSpeciesAreTheWindowsSixInOrder() {
        XCTAssertEqual(PetSpecies.allCases.map { $0.rawValue },
                       ["dog", "cat", "rabbit", "budgie", "guinea pig", "axolotl"])
        XCTAssertEqual(PetSpecies.guineaPig.displayName, "guinea pig")
        XCTAssertEqual(PetSpecies.budgie.pluralName, "budgies")
        for species in PetSpecies.allCases {
            XCTAssertFalse(species.temperament.isEmpty, species.rawValue)
            XCTAssertFalse(species.followStyle.isEmpty, species.rawValue)
            XCTAssertTrue(species.soundKey.hasPrefix("pet_"), species.soundKey)
        }
        XCTAssertEqual(Set(PetSpecies.allCases.map { $0.soundKey }).count, 6)
    }

    func testShelterCatalogueCoversEverySpeciesWithPrices() {
        XCTAssertEqual(PetShelter.catalogue.count, PetSpecies.allCases.count)
        XCTAssertEqual(PetShelter.catalogue.map { $0.species }, PetSpecies.allCases)
        for entry in PetShelter.catalogue {
            XCTAssertGreaterThan(entry.priceCents, 0, entry.label)
            XCTAssertTrue(entry.priceText.hasPrefix("$"), entry.priceText)
            XCTAssertTrue(entry.label.contains(entry.suggestedName), entry.label)
            XCTAssertTrue(entry.detail.contains(entry.description), entry.detail)
            XCTAssertEqual(PetShelter.entry(for: entry.species), entry)
        }
        XCTAssertEqual(PetShelter.entry(for: .dog).priceText, "$250.00")
        XCTAssertEqual(PetShelter.keeperName, "Kiri")
        XCTAssertTrue(PetShelter.greeting.contains("Kindness"))
        XCTAssertTrue(PetShelter.canAdopt(currentCount: 3))
        XCTAssertFalse(PetShelter.canAdopt(currentCount: PetShelter.maxPets))
    }

    func testAdoptionDefaultsAndCustomName() {
        let entry = PetShelter.entry(for: .axolotl)
        let pet = entry.adopt(id: "pet-1", adoptedDay: 12)
        XCTAssertEqual(pet.id, "pet-1")
        XCTAssertEqual(pet.species, .axolotl)
        XCTAssertEqual(pet.name, entry.suggestedName)
        XCTAssertEqual(pet.adoptedDay, 12)
        XCTAssertEqual(pet.happiness, 70)
        XCTAssertEqual(pet.health, 90)
        XCTAssertEqual(pet.hunger, 30)
        XCTAssertEqual(pet.label, "\(entry.suggestedName) the axolotl")
        XCTAssertTrue(PetShelter.adoptionText(pet).contains("will follow you"))
        let named = entry.adopt(id: "pet-2", name: "  Noodle Soup  ", adoptedDay: 1)
        XCTAssertEqual(named.name, "  Noodle Soup  ")
        let blank = entry.adopt(id: "pet-3", name: "   ", adoptedDay: 1)
        XCTAssertEqual(blank.name, entry.suggestedName)
        XCTAssertEqual(pet.daysWithYou(currentDay: 20), 8)
        XCTAssertEqual(pet.daysWithYou(currentDay: 1), 0)
    }

    // MARK: Pets: care actions

    func testCareMinutesMatchRealisticCare() {
        let expected: [(PetCareAction, Int)] = [
            (.feed, 10), (.water, 3), (.groom, 15), (.bathe, 20),
            (.toilet, 10), (.play, 15), (.pat, 3), (.rest, 30),
        ]
        XCTAssertEqual(PetCareAction.allCases.count, expected.count)
        for (action, minutes) in expected {
            XCTAssertEqual(action.minutes, minutes, action.rawValue)
            XCTAssertEqual(action.soundKey, "pet_\(action.rawValue)")
            // Same minutes as the realistic care plans already in the game.
            XCTAssertEqual(Realified.carePlan(action: action.rawValue, name: "Biscuit").minutes,
                           minutes, action.rawValue)
        }
    }

    func testCareEffectsApplyAndClamp() {
        var pet = Pet(id: "p", species: .dog, name: "Biscuit",
                      happiness: 98, health: 99, hunger: 30, cleanliness: 95,
                      energy: 5, bond: 99, adoptedDay: 1)
        let fed = pet.care(.feed)
        XCTAssertEqual(fed.minutes, 10)
        XCTAssertEqual(fed.soundKey, "pet_feed")
        XCTAssertEqual(pet.hunger, 0, "feeding lowers hunger, clamped at 0")
        XCTAssertEqual(pet.happiness, 100, "clamped at 100")
        XCTAssertEqual(pet.health, 100)
        XCTAssertEqual(pet.bond, 100)
        XCTAssertTrue(fed.narration.contains("Biscuit"))
        XCTAssertTrue(fed.summary.contains("Biscuit the dog"))

        var tired = Pet(id: "p2", species: .cat, name: "Marmalade",
                        happiness: 50, health: 50, hunger: 50, cleanliness: 10,
                        energy: 5, bond: 10, adoptedDay: 1)
        tired.care(.play)
        XCTAssertEqual(tired.energy, 0, "play tires, clamped at 0")
        XCTAssertEqual(tired.happiness, 65)
        XCTAssertEqual(tired.hunger, 60)
        tired.care(.rest)
        XCTAssertEqual(tired.energy, 40)
        XCTAssertEqual(tired.health, 62)
        tired.care(.bathe)
        XCTAssertEqual(tired.cleanliness, 62, "2 from play dirt, then +60 bath")
        tired.care(.groom)
        XCTAssertEqual(tired.cleanliness, 97)
        tired.care(.water)
        XCTAssertEqual(tired.hunger, 60, "65 after rest, water -5")
        let before = tired.bond
        tired.care(.pat)
        XCTAssertEqual(tired.bond, before + 2)
    }

    func testBathingJoyDependsOnSpecies() {
        XCTAssertGreaterThan(PetCareAction.bathe.effect(for: .dog).happiness,
                             PetCareAction.bathe.effect(for: .cat).happiness)
        XCTAssertEqual(PetCareAction.bathe.effect(for: .axolotl).happiness, 10)
        var cat = Pet(id: "c", species: .cat, name: "Marmalade")
        XCTAssertTrue(cat.care(.bathe).narration.contains("dignity"))
        var axolotl = Pet(id: "a", species: .axolotl, name: "Noodle")
        XCTAssertTrue(axolotl.care(.bathe).narration.contains("gills"))
        var budgie = Pet(id: "b", species: .budgie, name: "Kiwi")
        XCTAssertTrue(budgie.care(.bathe).narration.contains("mist"))
    }

    func testEveryCareNarrationNamesThePetAndMinutes() {
        for species in PetSpecies.allCases {
            var pet = Pet(id: "x", species: species, name: "Testy")
            for action in PetCareAction.allCases {
                let result = pet.care(action)
                XCTAssertTrue(result.narration.contains("Testy"),
                              "\(species) \(action): \(result.narration)")
                XCTAssertTrue(result.narration.contains("\(action.minutes) game minutes"),
                              "\(species) \(action): \(result.narration)")
                for stat in [pet.happiness, pet.health, pet.hunger,
                             pet.cleanliness, pet.energy, pet.bond] {
                    XCTAssertTrue((0...100).contains(stat))
                }
            }
        }
    }

    func testPetStatsClampOnInitAssignmentAndDecode() throws {
        var pet = Pet(id: "p", species: .rabbit, name: "Clover",
                      happiness: 500, health: -5, hunger: 250, cleanliness: -1,
                      energy: 101, bond: -100, adoptedDay: 0)
        XCTAssertEqual(pet.happiness, 100)
        XCTAssertEqual(pet.health, 0)
        XCTAssertEqual(pet.hunger, 100)
        XCTAssertEqual(pet.cleanliness, 0)
        XCTAssertEqual(pet.energy, 100)
        XCTAssertEqual(pet.bond, 0)
        XCTAssertEqual(pet.adoptedDay, 1)
        pet.happiness = 999
        XCTAssertEqual(pet.happiness, 100)
        pet.hunger = -50
        XCTAssertEqual(pet.hunger, 0)

        let json = """
        {"id":"old","species":"guinea pig","name":"Pudding","happiness":400,
         "health":-2,"hunger":30,"cleanliness":80,"energy":80,"bond":20,
         "adoptedDay":3}
        """
        let decoded = try JSONDecoder().decode(Pet.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.species, .guineaPig)
        XCTAssertEqual(decoded.happiness, 100)
        XCTAssertEqual(decoded.health, 0)

        let roundTrip = try JSONDecoder().decode(
            Pet.self, from: JSONEncoder().encode(pet))
        XCTAssertEqual(roundTrip, pet)
    }

    func testPressingNeedMoodAndSummary() {
        let hungry = Pet(id: "1", species: .dog, name: "Biscuit", hunger: 90)
        XCTAssertEqual(hungry.pressingNeed, .feed)
        XCTAssertTrue(hungry.summary.contains("feed"))
        let tired = Pet(id: "2", species: .dog, name: "Biscuit", hunger: 10, energy: 5)
        XCTAssertEqual(tired.pressingNeed, .rest)
        let grubby = Pet(id: "3", species: .dog, name: "Biscuit",
                         hunger: 10, cleanliness: 5, energy: 90)
        XCTAssertEqual(grubby.pressingNeed, .bathe)
        let fine = Pet(id: "4", species: .dog, name: "Biscuit", happiness: 90,
                       hunger: 10, cleanliness: 90, energy: 90)
        XCTAssertNil(fine.pressingNeed)
        XCTAssertEqual(fine.moodWord, "overjoyed")
        XCTAssertTrue(fine.summary.contains("doing beautifully"))
        XCTAssertEqual(Pet(id: "5", species: .cat, name: "M", happiness: 10).moodWord,
                       "in need of love")
    }

    func testFollowTextAndPassTime() {
        XCTAssertTrue(Pets.followText([]).contains("Pet Shelter"))
        let dog = Pet(id: "1", species: .dog, name: "Biscuit")
        let cat = Pet(id: "2", species: .cat, name: "Marmalade", happiness: 95)
        XCTAssertTrue(dog.followText.contains("Biscuit the dog"))
        XCTAssertTrue(dog.followText.contains("trots at your heel"))
        let both = Pets.followText([dog, cat])
        XCTAssertTrue(both.contains("Biscuit the dog and Marmalade the cat"), both)
        XCTAssertEqual(Pets.leadPet([dog, cat])?.name, "Marmalade")
        XCTAssertNil(Pets.leadPet([]))
        XCTAssertTrue(Pets.summary([dog]).contains("Biscuit"))

        var pet = Pet(id: "3", species: .rabbit, name: "Clover",
                      happiness: 80, hunger: 50, cleanliness: 80, energy: 80)
        pet.passTime(minutes: 60)
        XCTAssertEqual(pet.hunger, 56)
        XCTAssertEqual(pet.energy, 76)
        XCTAssertEqual(pet.cleanliness, 77)
        pet.passTime(minutes: 0)
        XCTAssertEqual(pet.hunger, 56)
        var starving = Pet(id: "4", species: .rabbit, name: "Clover",
                           happiness: 80, hunger: 95)
        starving.passTime(minutes: 600)
        XCTAssertEqual(starving.hunger, 100)
        XCTAssertLessThan(starving.happiness, 80)
    }

    func testPetSoundCatalogueRows() {
        let keys = Pets.catalogueRows.map { $0.key }
        XCTAssertEqual(Set(keys).count, keys.count, "no duplicate sound keys")
        for action in PetCareAction.allCases {
            XCTAssertTrue(keys.contains(action.soundKey), action.soundKey)
        }
        for species in PetSpecies.allCases {
            XCTAssertTrue(keys.contains(species.soundKey), species.soundKey)
        }
        XCTAssertTrue(keys.contains("pet_warn"))
        XCTAssertTrue(keys.contains("pet_happy"))
    }

    // MARK: Villains: faction data

    func testFourFactionsWithCompleteData() {
        XCTAssertEqual(Villains.all.map { $0.id }, [.cyber, .mind, .gorse, .silence])
        XCTAssertEqual(Villains.all.map { $0.name },
                       ["The Nullwave Syndicate", "The Quiet Choir",
                        "The Gorse Gang", "The Silencers"])
        XCTAssertEqual(Villains.faction(.cyber).kind, "cyber attackers")
        XCTAssertEqual(Villains.faction(.mind).kind, "mind controllers")
        XCTAssertEqual(Villains.faction(.gorse).kind, "nature poachers")
        XCTAssertEqual(Villains.faction(.silence).kind, "sound thieves")
        for faction in Villains.all {
            XCTAssertFalse(faction.leader.isEmpty, faction.name)
            XCTAssertFalse(faction.leaderTitle.isEmpty, faction.name)
            XCTAssertEqual(faction.grunts.count, 4, faction.name)
            XCTAssertFalse(faction.grunts.contains(faction.leader), faction.name)
            XCTAssertFalse(faction.hideout.isEmpty, faction.name)
            XCTAssertFalse(faction.motto.isEmpty, faction.name)
            XCTAssertEqual(faction.quests.count, 3, faction.name)
            for quest in faction.quests {
                XCTAssertFalse(quest.title.isEmpty, faction.name)
                XCTAssertFalse(quest.detail.isEmpty, faction.name)
            }
            XCTAssertTrue(faction.badge.hasSuffix("Badge"), faction.badge)
            XCTAssertTrue(faction.reward.contains(faction.badge), faction.reward)
            XCTAssertFalse(faction.ai.isEmpty, faction.name)
            XCTAssertFalse(faction.weakness.isEmpty, faction.name)
            XCTAssertFalse(faction.lore.isEmpty, faction.name)
            XCTAssertTrue(faction.musicKey.hasPrefix("mus_"), faction.musicKey)
            XCTAssertFalse(faction.soundKey.isEmpty, faction.name)
        }
        XCTAssertEqual(Set(Villains.all.map { $0.musicKey }).count, 4)
        XCTAssertEqual(Set(Villains.all.map { $0.soundKey }).count, 4)
        XCTAssertEqual(Set(Villains.all.map { $0.badge }).count, 4)
    }

    func testFactionStatusesAndResistText() {
        XCTAssertEqual(Villains.faction(.cyber).status, .glitch)
        XCTAssertEqual(Villains.faction(.mind).status, .mindFog)
        XCTAssertEqual(Villains.faction(.gorse).status, .snare)
        XCTAssertEqual(Villains.faction(.silence).status, .silenced)
        for status in VillainStatus.allCases {
            XCTAssertFalse(status.description.isEmpty, status.rawValue)
            XCTAssertFalse(status.resistText.isEmpty, status.rawValue)
            XCTAssertFalse(status.bestResistedBy.isEmpty, status.rawValue)
            XCTAssertTrue(status.bestResistedBy.allSatisfy { $0.isResistAction },
                          status.rawValue)
        }
        XCTAssertTrue(VillainStatus.mindFog.bestResistedBy.contains(.kindness))
        XCTAssertTrue(VillainStatus.mindFog.bestResistedBy.contains(.protectedPeople))
        XCTAssertTrue(VillainStatus.silenced.bestResistedBy.contains(.petHelp))
        XCTAssertTrue(VillainStatus.glitch.description.contains("Disconnect"))
    }

    func testVillainSoundCatalogueRowsCoverMusicAndSounds() {
        let keys = Villains.catalogueRows.map { $0.key }
        XCTAssertEqual(Set(keys).count, keys.count)
        for faction in Villains.all {
            XCTAssertTrue(keys.contains(faction.musicKey), faction.musicKey)
            XCTAssertTrue(keys.contains(faction.soundKey), faction.soundKey)
        }
    }

    // MARK: Villains: progression

    func testDefaultStatesAndSummaries() {
        let states = Villains.defaultStates()
        XCTAssertEqual(states.map { $0.faction }, VillainFactionID.allCases)
        for state in states {
            XCTAssertEqual(state.stage, 0)
            XCTAssertEqual(state.gruntsDefeated, 0)
            XCTAssertFalse(state.leaderDefeated)
            XCTAssertFalse(state.badgeEarned)
            XCTAssertEqual(state.currentQuest?.title,
                           state.definition.quests[0].title)
            XCTAssertTrue(state.summary.contains(state.definition.name), state.summary)
            XCTAssertTrue(state.summary.contains("Quest 1 of 3"), state.summary)
            XCTAssertTrue(state.summary.contains(state.definition.motto), state.summary)
            XCTAssertTrue(state.summary.contains(state.definition.hideout), state.summary)
        }
        XCTAssertEqual(Villains.summaries(states).count, 4)
        XCTAssertEqual(Villains.summaries([]).count, 4, "missing states default")
        XCTAssertTrue(Villains.badgesEarned(states).isEmpty)
    }

    func testProgressionQuestHelpGruntsLeaderBadge() {
        var state = VillainState(faction: .mind)
        XCTAssertEqual(state.recordEncounter(), .encounterRecorded(total: 1))
        XCTAssertEqual(state.encounters, 1)
        XCTAssertEqual(state.alert, 1)

        XCTAssertEqual(state.recordQuestHelp(), .questAdvanced(stage: 1))
        XCTAssertEqual(state.currentQuest?.title, "The soundproofed hall")
        XCTAssertEqual(state.recordQuestHelp(), .questHelpDone(stage: 1))

        XCTAssertEqual(state.recordGruntDefeated(), .gruntDefeated(total: 1))
        XCTAssertEqual(state.recordGruntDefeated(), .gruntDefeated(total: 2))
        XCTAssertFalse(state.leaderIsNext)
        XCTAssertEqual(state.recordGruntDefeated(), .gruntDefeated(total: 3))
        XCTAssertEqual(state.recordGruntDefeated(), .questAdvanced(stage: 2))
        XCTAssertTrue(state.leaderIsNext)
        XCTAssertEqual(state.currentQuest?.title, "Mother Hush")

        XCTAssertEqual(state.recordLeaderDefeated(),
                       .leaderDefeated(badge: "the Own Song Badge"))
        XCTAssertTrue(state.isDefeated)
        XCTAssertTrue(state.badgeEarned)
        XCTAssertNil(state.currentQuest)
        XCTAssertEqual(state.alert, 0)
        XCTAssertTrue(state.progressText.contains("Defeated"))
        XCTAssertTrue(state.progressText.contains("community choir"))
        XCTAssertEqual(state.recordLeaderDefeated(), .alreadyDefeated)
        XCTAssertEqual(state.recordGruntDefeated(), .alreadyDefeated)
        XCTAssertEqual(state.recordQuestHelp(), .alreadyDefeated)
        XCTAssertEqual(Villains.badgesEarned([state]), ["the Own Song Badge"])
    }

    func testGruntPacingWithoutQuestHelp() {
        var state = VillainState(faction: .gorse)
        XCTAssertEqual(state.recordGruntDefeated(), .gruntDefeated(total: 1))
        XCTAssertEqual(state.recordGruntDefeated(), .questAdvanced(stage: 1))
        XCTAssertEqual(state.recordGruntDefeated(), .gruntDefeated(total: 3))
        XCTAssertEqual(state.recordGruntDefeated(), .questAdvanced(stage: 2))
        XCTAssertTrue(state.leaderIsNext)
    }

    func testNextOpponentGruntLeaderRematch() {
        var rng = RNG(seed: 42)
        var state = VillainState(faction: .cyber)
        let grunt = state.nextOpponent(rng: &rng)
        XCTAssertFalse(grunt.isLeader)
        XCTAssertFalse(grunt.isRematch)
        XCTAssertTrue(Villains.faction(.cyber).grunts.contains(grunt.name), grunt.name)
        XCTAssertEqual(grunt.levelBonus, 1)
        XCTAssertEqual(grunt.roleText, "grunt")

        state.stage = 1
        XCTAssertEqual(state.nextOpponent(rng: &rng).levelBonus, 2)

        state.stage = 2
        let leader = state.nextOpponent(rng: &rng)
        XCTAssertTrue(leader.isLeader)
        XCTAssertEqual(leader.name, "Vex Null")
        XCTAssertEqual(leader.levelBonus, 5)
        XCTAssertEqual(leader.roleText, "leader")

        // Four grunts also summon the leader, whatever the stage.
        let stirred = VillainState(faction: .silence, stage: 0, gruntsDefeated: 4)
        XCTAssertTrue(stirred.nextOpponent(rng: &rng).isLeader)

        state.recordLeaderDefeated()
        let rematch = state.nextOpponent(rng: &rng)
        XCTAssertFalse(rematch.isLeader)
        XCTAssertTrue(rematch.isRematch)
        XCTAssertEqual(rematch.levelBonus, 2)
    }

    func testVillainStateCodableClampsAndRoundTrips() throws {
        var state = VillainState(faction: .silence, stage: 99, gruntsDefeated: -3,
                                 alert: 50, encounters: -1)
        XCTAssertEqual(state.stage, 3)
        XCTAssertEqual(state.gruntsDefeated, 0)
        XCTAssertEqual(state.alert, 5)
        XCTAssertEqual(state.encounters, 0)
        state.alert = 99
        XCTAssertEqual(state.alert, 5)

        let json = """
        {"faction":"gorse","stage":2,"gruntsDefeated":4,
         "leaderDefeated":false,"alert":3,"encounters":7}
        """
        let decoded = try JSONDecoder().decode(VillainState.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.faction, .gorse)
        XCTAssertEqual(decoded.stage, 2)
        XCTAssertTrue(decoded.leaderIsNext)

        let states = Villains.defaultStates()
        let roundTrip = try JSONDecoder().decode(
            [VillainState].self, from: JSONEncoder().encode(states))
        XCTAssertEqual(roundTrip, states)
    }

    // MARK: Villains: resist actions, pets and kindness

    func testResistActionsKindnessProtectedPets() {
        let pet = Pet(id: "1", species: .dog, name: "Biscuit", happiness: 80)

        let recover = Villains.resist(.resistAndRecover, faction: .cyber)
        XCTAssertTrue(recover.available)
        XCTAssertTrue(recover.clearsStatus)
        XCTAssertTrue(recover.text.contains("restore from backup"))

        let encourage = Villains.resist(.encourage, faction: .mind,
                                        protectedCount: 5, pet: pet)
        XCTAssertEqual(encourage.power, 6 + 30 / 3 + 10 / 2)
        XCTAssertTrue(encourage.clearsStatus, "encouragement clears mind fog")
        XCTAssertEqual(encourage.fogCleared, 2)
        XCTAssertTrue(encourage.text.contains("5 protected people"))

        let kindness = Villains.resist(.kindness, faction: .mind,
                                       protectedCount: 2, altruistsNearby: 3)
        XCTAssertEqual(kindness.power, 5 + 3 * 2 + 12 / 2)
        XCTAssertTrue(kindness.text.contains("Kindness Detector"))
        XCTAssertTrue(kindness.clearsStatus)

        let protected = Villains.resist(.protectedPeople, faction: .mind,
                                        protectedCount: 4, pet: pet)
        XCTAssertTrue(protected.available)
        XCTAssertEqual(protected.power, 6 + 24 / 2 + 10 / 2)
        XCTAssertTrue(protected.text.contains("To be protected") == false)
        let nobody = Villains.resist(.protectedPeople, faction: .mind)
        XCTAssertFalse(nobody.available)
        XCTAssertTrue(nobody.text.contains("To be protected people"))

        let petHelp = Villains.resist(.petHelp, faction: .silence, pet: pet)
        XCTAssertTrue(petHelp.available)
        XCTAssertEqual(petHelp.power, 7 + 80 / 10)
        XCTAssertTrue(petHelp.text.contains("Biscuit the dog"))
        XCTAssertTrue(petHelp.text.contains("leads by nose"))
        let noPet = Villains.resist(.petHelp, faction: .silence)
        XCTAssertFalse(noPet.available)
        XCTAssertTrue(noPet.text.contains("Pet Shelter"))

        let flee = Villains.resist(.flee, faction: .gorse)
        XCTAssertTrue(flee.available)
        XCTAssertTrue(flee.text.contains("No shame"))
        XCTAssertFalse(VillainBattleAction.attack.isResistAction)
        XCTAssertFalse(VillainBattleAction.flee.isResistAction)
        for action in VillainBattleAction.allCases {
            XCTAssertFalse(action.displayName.isEmpty)
            XCTAssertFalse(action.menuDetail.isEmpty)
        }
    }

    func testPetWarningPerFaction() {
        let pet = Pet(id: "1", species: .cat, name: "Marmalade")
        XCTAssertEqual(Villains.petWarning(faction: .cyber, pet: nil), "")
        XCTAssertTrue(Villains.petWarning(faction: .cyber, pet: pet)
            .contains("Marmalade the cat"))
        XCTAssertTrue(Villains.petWarning(faction: .cyber, pet: pet)
            .contains("Disconnect first"))
        XCTAssertTrue(Villains.petWarning(faction: .mind, pet: pet)
            .contains("cannot hold while you are loved"))
        XCTAssertTrue(Villains.petWarning(faction: .gorse, pet: pet)
            .contains("snare ahead"))
        XCTAssertTrue(Villains.petWarning(faction: .silence, pet: pet)
            .contains("leads by nose"))
    }

    func testEncounterAndQuestHelpText() {
        let pet = Pet(id: "1", species: .dog, name: "Biscuit")
        var rng = RNG(seed: 7)
        let opponent = VillainState(faction: .gorse).nextOpponent(rng: &rng)
        let text = Villains.encounterText(faction: .gorse, opponent: opponent, pet: pet)
        XCTAssertTrue(text.contains("The Gorse Gang encounter!"), text)
        XCTAssertTrue(text.contains(opponent.name), text)
        XCTAssertTrue(text.contains("Rare ones fetch rare prices."), text)
        XCTAssertTrue(text.contains("snare"), text)
        XCTAssertTrue(text.contains("snare ahead"), "pet warning included: \(text)")
        XCTAssertTrue(text.contains("Pet help"), text)

        let noPet = Villains.encounterText(faction: .gorse, opponent: opponent)
        XCTAssertFalse(noPet.contains("snare ahead"))

        XCTAssertTrue(Villains.questHelpText(faction: .cyber).contains("backups"))
        XCTAssertTrue(Villains.questHelpText(faction: .mind).contains("eeffoc"))
        XCTAssertTrue(Villains.questHelpText(faction: .gorse).contains("free wild Joyomon"))
        XCTAssertTrue(Villains.questHelpText(faction: .silence).contains("tui song"))
        XCTAssertTrue(Villains.questHelpText(faction: .silence, pet: pet)
            .contains("Biscuit"))
    }
}
