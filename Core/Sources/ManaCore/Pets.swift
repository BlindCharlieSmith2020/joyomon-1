// SPDX-License-Identifier: GPL-2.0-or-later
// Pets (ported from Joyomon Windows): adopt a companion at the Pet Shelter,
// care for it at realistic durations, and have it follow you — warning and
// helping against every villain faction (see Villains.swift). Pure data and
// rules; menus, sounds and the clock live in the app layer. Every stat is
// 0...100 and always clamped. Note hunger runs the Windows way: higher
// means hungrier, feeding brings it down.
import Foundation

/// The six shelter species, in Windows catalogue order.
public enum PetSpecies: String, Codable, CaseIterable, Equatable {
    case dog
    case cat
    case rabbit
    case budgie
    case guineaPig = "guinea pig"
    case axolotl

    /// "guinea pig"; the raw value is already the spoken name.
    public var displayName: String { rawValue }
    public var pluralName: String {
        switch self {
        case .dog: return "dogs"
        case .cat: return "cats"
        case .rabbit: return "rabbits"
        case .budgie: return "budgies"
        case .guineaPig: return "guinea pigs"
        case .axolotl: return "axolotls"
        }
    }
    /// Windows temperament line, spoken in the shelter catalogue.
    public var temperament: String {
        switch self {
        case .dog: return "loyal and bouncy"
        case .cat: return "independent and purry"
        case .rabbit: return "gentle and hoppy"
        case .budgie: return "chatty and bright"
        case .guineaPig: return "squeaky and sweet"
        case .axolotl: return "smiley and calm"
        }
    }
    /// Generated unless Charlie supplies the file (see Pets.catalogueRows).
    public var soundKey: String {
        switch self {
        case .dog: return "pet_dog"
        case .cat: return "pet_cat"
        case .rabbit: return "pet_rabbit"
        case .budgie: return "pet_budgie"
        case .guineaPig: return "pet_guinea_pig"
        case .axolotl: return "pet_axolotl"
        }
    }
    /// How this species travels at your heel, for follow narration.
    public var followStyle: String {
        switch self {
        case .dog: return "trots at your heel, lead loose, nose working the whole street"
        case .cat: return "pads along beside you, tail up, pretending this was its idea"
        case .rabbit: return "hops along in your wake, ears turning at every sound"
        case .budgie: return "rides on your shoulder, chattering a running commentary"
        case .guineaPig: return "rides snug in your pocket, wheeking happily at the world"
        case .axolotl: return "swims lazy circles in its travelling tank, smiling at everyone"
        }
    }
}

/// One adopted pet. Saved as-is; decoding clamps every stat to 0...100.
public struct Pet: Codable, Equatable, Identifiable {
    public var id: String
    public var species: PetSpecies
    public var name: String
    public var happiness: Int { didSet { happiness = clampInt(happiness, 0, 100) } }
    public var health: Int { didSet { health = clampInt(health, 0, 100) } }
    /// Higher means hungrier (Windows convention); feeding lowers it.
    public var hunger: Int { didSet { hunger = clampInt(hunger, 0, 100) } }
    public var cleanliness: Int { didSet { cleanliness = clampInt(cleanliness, 0, 100) } }
    public var energy: Int { didSet { energy = clampInt(energy, 0, 100) } }
    public var bond: Int { didSet { bond = clampInt(bond, 0, 100) } }
    /// Game day the pet came home.
    public var adoptedDay: Int

    public init(id: String, species: PetSpecies, name: String,
                happiness: Int = 70, health: Int = 90, hunger: Int = 30,
                cleanliness: Int = 80, energy: Int = 80, bond: Int = 20,
                adoptedDay: Int = 1) {
        self.id = id
        self.species = species
        self.name = name.isEmpty ? species.displayName.capitalized : name
        self.happiness = clampInt(happiness, 0, 100)
        self.health = clampInt(health, 0, 100)
        self.hunger = clampInt(hunger, 0, 100)
        self.cleanliness = clampInt(cleanliness, 0, 100)
        self.energy = clampInt(energy, 0, 100)
        self.bond = clampInt(bond, 0, 100)
        self.adoptedDay = max(1, adoptedDay)
    }

    private enum CodingKeys: String, CodingKey {
        case id, species, name, happiness, health, hunger
        case cleanliness, energy, bond, adoptedDay
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(id: try c.decode(String.self, forKey: .id),
                  species: try c.decode(PetSpecies.self, forKey: .species),
                  name: try c.decode(String.self, forKey: .name),
                  happiness: try c.decodeIfPresent(Int.self, forKey: .happiness) ?? 70,
                  health: try c.decodeIfPresent(Int.self, forKey: .health) ?? 90,
                  hunger: try c.decodeIfPresent(Int.self, forKey: .hunger) ?? 30,
                  cleanliness: try c.decodeIfPresent(Int.self, forKey: .cleanliness) ?? 80,
                  energy: try c.decodeIfPresent(Int.self, forKey: .energy) ?? 80,
                  bond: try c.decodeIfPresent(Int.self, forKey: .bond) ?? 20,
                  adoptedDay: try c.decodeIfPresent(Int.self, forKey: .adoptedDay) ?? 1)
    }

    /// "Biscuit the dog"
    public var label: String { "\(name) the \(species.displayName)" }

    public var moodWord: String {
        switch happiness {
        case 85...100: return "overjoyed"
        case 65..<85: return "happy"
        case 45..<65: return "content"
        case 25..<45: return "a bit flat"
        default: return "in need of love"
        }
    }

    /// The one thing this pet most needs right now, or nil when all is well.
    public var pressingNeed: PetCareAction? {
        if hunger >= 70 { return .feed }
        if energy <= 20 { return .rest }
        if cleanliness <= 25 { return .bathe }
        if health <= 40 { return .rest }
        if happiness <= 35 { return .play }
        return nil
    }

    public var summary: String {
        var text = "\(label), \(species.temperament). Mood \(moodWord), happiness \(happiness), "
            + "health \(health), hunger \(hunger), cleanliness \(cleanliness), "
            + "energy \(energy), bond \(bond)."
        if let need = pressingNeed {
            text += " \(name) would love you to \(need.verb) \(need.objectText(for: self)) soon."
        } else {
            text += " \(name) is doing beautifully."
        }
        return text
    }

    /// Spoken while walking: the pet is with you, sonar-style reassurance.
    public var followText: String {
        "\(name) the \(species.displayName) \(species.followStyle). "
            + "Happiness \(happiness), bond \(bond)."
    }

    public func daysWithYou(currentDay: Int) -> Int {
        max(0, currentDay - adoptedDay)
    }

    /// Apply one care action. Stats clamp; the result carries the realistic
    /// game minutes for the caller to advance the clock by.
    @discardableResult
    public mutating func care(_ action: PetCareAction) -> PetCareResult {
        let careMinutes = action.minutes(for: self)
        let careNarration = action.narration(for: self)
        let effect = action.effect(for: species)
        happiness += effect.happiness
        health += effect.health
        hunger += effect.hunger
        cleanliness += effect.cleanliness
        energy += effect.energy
        bond += effect.bond
        return PetCareResult(action: action, minutes: careMinutes,
                             soundKey: action.soundKey,
                             narration: careNarration,
                             summary: summary)
    }

    /// Time passing while the pet follows you: gently hungrier, tireder and
    /// grubbier. Rates are per game hour, applied proportionally.
    public mutating func passTime(minutes: Int) {
        guard minutes > 0 else { return }
        let hours = Double(minutes) / 60.0
        hunger += Int((6.0 * hours).rounded())
        energy -= Int((4.0 * hours).rounded())
        cleanliness -= Int((3.0 * hours).rounded())
        if hunger >= 80 { happiness -= Int((2.0 * hours).rounded()) }
    }
}

/// Stat changes from one care action (hunger negative means fed).
public struct PetCareEffect: Equatable {
    public var happiness = 0
    public var health = 0
    public var hunger = 0
    public var cleanliness = 0
    public var energy = 0
    public var bond = 0
    public init(happiness: Int = 0, health: Int = 0, hunger: Int = 0,
                cleanliness: Int = 0, energy: Int = 0, bond: Int = 0) {
        self.happiness = happiness; self.health = health; self.hunger = hunger
        self.cleanliness = cleanliness; self.energy = energy; self.bond = bond
    }
}

/// What happened when you cared for a pet: minutes to advance, sound to
/// play, and the words to speak.
public struct PetCareResult: Equatable {
    public let action: PetCareAction
    public let minutes: Int
    public let soundKey: String
    public let narration: String
    public let summary: String
}

/// The eight care actions. Minutes match the realistic care plans already
/// in Realified.carePlan: a pat is 3 minutes, a bath 20, and a toilet
/// break is defecation at 10-15 minutes depending on the pet's body.
public enum PetCareAction: String, Codable, CaseIterable, Equatable {
    case feed, water, groom, bathe, toilet, play, pat, rest

    public var displayName: String { rawValue.capitalized }
    /// "feed", "give water to", ... for "would love you to ..." sentences.
    public var verb: String {
        switch self {
        case .feed: return "feed"
        case .water: return "give fresh water to"
        case .groom: return "groom"
        case .bathe: return "bathe"
        case .toilet: return "take to the toilet"
        case .play: return "play with"
        case .pat: return "pat"
        case .rest: return "let rest"
        }
    }
    public func objectText(for pet: Pet) -> String { pet.name }
    /// Realistic game minutes, identical to Realified.carePlan.
    /// Toilet is the well-body default; minutes(for:) varies it.
    public var minutes: Int {
        switch self {
        case .feed: return 10
        case .water: return 3
        case .groom: return 15
        case .bathe: return 20
        case .toilet: return 10
        case .play: return 15
        case .pat: return 3
        case .rest: return 30
        }
    }
    /// Body behaviour: defecation takes 10 minutes for a healthy,
    /// clean pet, up to 15 when health is low or the body is grubby
    /// and slow. Every other action keeps its fixed realistic time.
    public func minutes(for pet: Pet) -> Int {
        guard self == .toilet else { return minutes }
        if pet.health < 40 { return 15 }
        if pet.cleanliness < 25 || pet.hunger >= 80 { return 13 }
        if pet.health < 65 { return 12 }
        return 10
    }
    /// Windows sound slots: pet_feed, pet_play, pet_bathe, pet_pat, ...
    public var soundKey: String { "pet_\(rawValue)" }

    public func effect(for species: PetSpecies) -> PetCareEffect {
        switch self {
        case .feed:
            return PetCareEffect(happiness: 8, health: 2, hunger: -50,
                                 cleanliness: -3, energy: 5, bond: 2)
        case .water:
            return PetCareEffect(happiness: 5, health: 2, hunger: -5, bond: 1)
        case .groom:
            return PetCareEffect(happiness: 6, health: 1, cleanliness: 35, bond: 2)
        case .bathe:
            // Dogs and axolotls adore it; cats tolerate it with dignity.
            let joy = (species == .dog || species == .axolotl) ? 10
                : species == .cat ? 3 : 6
            return PetCareEffect(happiness: joy, health: 2, cleanliness: 60, bond: 1)
        case .toilet:
            return PetCareEffect(happiness: 6, health: 2, cleanliness: 10, bond: 1)
        case .play:
            return PetCareEffect(happiness: 15, health: 2, hunger: 10,
                                 cleanliness: -8, energy: -10, bond: 3)
        case .pat:
            return PetCareEffect(happiness: 8, bond: 2)
        case .rest:
            return PetCareEffect(happiness: 4, health: 10, hunger: 5, energy: 40)
        }
    }

    /// Every action described, species-flavoured where it matters.
    public func narration(for pet: Pet) -> String {
        let name = pet.name
        let minutes = minutes(for: pet)
        switch self {
        case .feed:
            return "You feed \(name) the \(pet.species.displayName). Dinner is served, "
                + "sniff sniff, then enthusiastic eating for \(minutes) game minutes, "
                + "every mouthful enjoyed. The bowl is licked clean and \(name) looks up, just in case."
        case .water:
            return "You give \(name) fresh water. Lap, lap, lap, ears twitching with "
                + "every drink, \(minutes) game minutes of thirst thoroughly quenched."
        case .groom:
            return "You groom \(name) for \(minutes) game minutes, brush working gently "
                + "through every tangle. Loose fluff drifts away and \(name) melts a little, "
                + "looking very smart indeed."
        case .bathe:
            switch pet.species {
            case .axolotl:
                return "You freshen \(name)'s tank water and give those feathery gills a "
                    + "gentle swish, \(minutes) game minutes of pure axolotl bliss. "
                    + "The smile gets even wider."
            case .cat:
                return "You bathe \(name) in warm water for \(minutes) game minutes. "
                    + "There is dignity, there is a towel, and afterwards a very clean, "
                    + "very pleased-with-itself cat."
            case .budgie:
                return "You mist \(name) with warm water for \(minutes) game minutes. "
                    + "Wings out, feathers fluffed, a whole bath-time concert."
            default:
                return "You bathe \(name) for \(minutes) game minutes: warm water, gentle "
                    + "scrubbing, bubbles up to the chin, then a towel and one enormous shake. "
                    + "Fresh as a daisy."
            }
        case .toilet:
            switch pet.species {
            case .axolotl:
                return "You check \(name)'s tank and siphon out every dropping and scrap of waste over \(minutes) game minutes, topping up clean water a jug at a time so the temperature never shocks. \(name) swims through the freshened water, gills waving, smiling wider than ever."
            case .cat:
                return "You give \(name) privacy at the litter tray for \(minutes) game minutes. Digging, squatting, urinating in a steaming puddle that clumps the litter, then droppings passed piece by piece and buried with great ceremony. You scoop every clump and dropping, top up the litter, and wash your hands with soap. Dignity fully intact."
            case .budgie:
                return "You change the paper under \(name)'s perch over \(minutes) game minutes, droppings, white urate splashes and seed husks folded away without spilling, fresh paper smoothed flat, perch wiped clean. \(name) supervises with bright commentary and one fresh dropping on the clean paper, because budgie."
            default:
                return "You take \(name) to a suitable private spot for \(minutes) game minutes. Sniffing, circling, urinating in a pattering stream, then squatting while droppings pass piece by piece with soft thuds and an earthy smell. You look away, praise quietly, bag every dropping, check \(name) clean underneath, wash your hands with soap, and \(name) trots back relieved, light-bellied and proud."
            }
        case .play:
            return "You play with \(name) for \(minutes) game minutes, chase and tumble "
                + "and joyful noise, until \(name) flops down panting and pleased. What fun!"
        case .pat:
            return "You give \(name) a gentle pat for \(minutes) game minutes. "
                + "\(name) leans into your hand and sighs happily."
                + (pet.bond >= 70 ? " You are very close." : "")
        case .rest:
            return "\(name) curls up in a warm spot and rests for \(minutes) game minutes, "
                + "soft snoring, one paw twitching after dream-butterflies, then a long "
                + "stretch and a wide yawn. Refreshed."
        }
    }

    /// Menu label, e.g. "Feed Biscuit the dog, 10 minutes, happiness 78".
    public func menuLabel(for pet: Pet) -> String {
        "\(displayName) \(pet.label), \(plural(minutes(for: pet), "minute")), happiness \(pet.happiness)"
    }
}

/// One animal waiting at the shelter.
public struct ShelterPet: Equatable, Identifiable {
    public var id: String { species.rawValue }
    public let species: PetSpecies
    public let suggestedName: String
    /// Adoption fee in cents, like every other price in the game.
    public let priceCents: Int
    public let description: String

    public var priceText: String { MoneyText.format(cents: priceCents) }
    public var label: String {
        "\(suggestedName) the \(species.displayName), \(species.temperament), \(priceText)"
    }
    public var detail: String { "\(label). \(description)" }

    /// Bring this animal home. A blank name keeps the shelter name.
    public func adopt(id: String, name: String = "", adoptedDay: Int) -> Pet {
        Pet(id: id, species: species,
            name: name.trimmingCharacters(in: .whitespaces).isEmpty ? suggestedName : name,
            adoptedDay: adoptedDay)
    }
}

public enum PetShelter {
    public static let keeperName = "Kiri"
    public static let keeperRole = "shelter keeper"
    /// Windows cap: a home happily full at four.
    public static let maxPets = 4
    public static let fullText = "Your home is full of pets already, happily."
    public static let greeting =
        "Kiri says: Our pets would love a home with you. Kindness is our whole thing here."

    public static let catalogue: [ShelterPet] = [
        ShelterPet(species: .dog, suggestedName: "Biscuit", priceCents: 25000,
                   description: "A bouncy young dog who has already decided you are the best person in the world. Vaccinated, microchipped, and full of beans."),
        ShelterPet(species: .cat, suggestedName: "Marmalade", priceCents: 15000,
                   description: "An independent, purry cat who will supervise your life from the warmest spot in the house. Desexed and litter trained."),
        ShelterPet(species: .rabbit, suggestedName: "Clover", priceCents: 6000,
                   description: "A gentle, hoppy rabbit who loves leafy greens and quiet company. Comes with a hutch and a bag of hay."),
        ShelterPet(species: .budgie, suggestedName: "Kiwi", priceCents: 3000,
                   description: "A chatty, bright budgie who will learn your favourite sounds and repeat them at exactly the right moment. Cage included."),
        ShelterPet(species: .guineaPig, suggestedName: "Pudding", priceCents: 4000,
                   description: "A squeaky, sweet guinea pig who wheeks for vegetables like it is a full-time job. Comes with a cosy enclosure."),
        ShelterPet(species: .axolotl, suggestedName: "Noodle", priceCents: 8000,
                   description: "A smiley, calm axolotl who regenerates almost anything and judges absolutely nothing. Travelling tank included."),
    ]

    public static func entry(for species: PetSpecies) -> ShelterPet {
        catalogue.first { $0.species == species }!
    }

    public static func canAdopt(currentCount: Int) -> Bool {
        currentCount < maxPets
    }

    public static func adoptionText(_ pet: Pet) -> String {
        "You adopted \(pet.name) the \(pet.species.displayName). "
            + "\(pet.name) will follow you, and loves you already."
    }
}

public enum Pets {
    /// Follow narration for the whole household while walking.
    public static func followText(_ pets: [Pet]) -> String {
        guard let first = pets.first else {
            return "No pets yet. Adopt one at the Pet Shelter; pets follow you, "
                + "love care, and warn and help against every villain faction."
        }
        if pets.count == 1 { return first.followText }
        let names = joinAnd(pets.map { "\($0.name) the \($0.species.displayName)" })
        return "\(names) are with you. \(first.followText)"
    }

    public static func summary(_ pets: [Pet]) -> String {
        guard !pets.isEmpty else { return followText(pets) }
        return pets.map { $0.summary }.joined(separator: " ")
    }

    /// The happiest pet leads warnings and villain help; ties keep order.
    public static func leadPet(_ pets: [Pet]) -> Pet? {
        pets.max { $0.happiness < $1.happiness }
    }

    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "pet_feed", desc: "Feeding a pet, enthusiastic munching. Generated unless you supply pet_feed.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_water", desc: "A pet drinking fresh water, lap lap lap. Generated unless you supply pet_water.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_groom", desc: "Grooming a pet, gentle brush strokes. Generated unless you supply pet_groom.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_bathe", desc: "Bathing a pet, warm splashes and one big shake. Generated unless you supply pet_bathe.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_toilet", desc: "A pet toilet break, clean-up and hand washing. Generated unless you supply pet_toilet.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_play", desc: "Playing with a pet, chase and tumble. Generated unless you supply pet_play.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_pat", desc: "Patting a pet, a happy sigh. Generated unless you supply pet_pat.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_rest", desc: "A pet resting, soft snoring. Generated unless you supply pet_rest.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_happy", desc: "A happy pet sound, pure contentment. Generated unless you supply pet_happy.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_warn", desc: "Your pet warning you of villain trouble. Generated unless you supply pet_warn.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_dog", desc: "Your dog, a friendly bark. Generated unless you supply pet_dog.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_cat", desc: "Your cat, a contented purr and meow. Generated unless you supply pet_cat.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_rabbit", desc: "Your rabbit, soft hops and a happy tooth purr. Generated unless you supply pet_rabbit.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_budgie", desc: "Your budgie, bright chatter. Generated unless you supply pet_budgie.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_guinea_pig", desc: "Your guinea pig, joyful wheeking. Generated unless you supply pet_guinea_pig.wav", loops: false, ext: "wav"),
        SoundRow(key: "pet_axolotl", desc: "Your axolotl, gentle tank bubbles. Generated unless you supply pet_axolotl.wav", loops: false, ext: "wav"),
    ]
}
