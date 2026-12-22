// SPDX-License-Identifier: GPL-2.0-or-later
// The full NZ catalogue: 54,000 deterministic Joyomon species, ported from
// the Windows port's joyomon_win/nz_creatures.py. Nothing is stored and
// nothing is hand-authored per species: every species is computed from its
// index in O(1) time (18,000 families x 3 evolution stages), so the whole
// catalogue costs no data files and no memory until a species is asked for.
// Names, types, habitats, rarity, stats and descriptions match the Windows
// catalogue exactly for the same index (same SplitMix64 hashes).
//
// This catalogue is deliberately NOT folded into Dex.all: Dex.ordered is
// quadratic in the number of species and saves reference Dex keys, so
// 54,000 extra entries would break both. NZSpecies.toSpecies() converts one
// catalogue species to the existing Species type on demand instead.
import Foundation

/// One species from the 54,000-species NZ catalogue. See NZCatalogue.
public struct NZSpecies: Equatable {
    /// 0-based catalogue index, 0 ..< NZCatalogue.count. Also the index of
    /// this species in NZCatalogue.species(at:), so species(at: evolvesTo)
    /// always fetches the evolution.
    public let id: Int
    /// Unique plain multi-word name, e.g. "Lesser Misty Kiwi Song",
    /// "Misty Kiwi Song", "Greater Misty Kiwi Song" for the three stages.
    public let name: String
    /// Family number, 0 ..< NZCatalogue.familyCount. id == family * 3 + stage.
    public let family: Int
    /// Evolution stage: 0 young, 1 adult, 2 elder.
    public let stage: Int
    /// 1 type when young, 2 from adult on. Entries are from NZCatalogue.types
    /// (the catalogue's own 20 NZ types, not PType; see toSpecies() for the
    /// mapping onto the game's 15 types).
    public let types: [String]
    /// One of NZCatalogue.habitats.
    public let habitat: String
    /// One of NZCatalogue.rarities. Shared by all three stages of a family.
    public let rarity: String
    /// hp, atk, def, spa, spd, spe — same order as Species.base.
    public let baseStats: [Int]
    /// Catch rate on the game's usual scale (higher is easier), derived
    /// from rarity and stage. Not in the Windows catalogue; added here so
    /// toSpecies() has a real value.
    public let catchRate: Int
    /// Base experience yield, derived from stage and rarity. Also added
    /// here for toSpecies(); the Windows catalogue has no xp field.
    public let xp: Int
    public let description: String
    /// Id of the next stage (always id + 1), or nil for the elder stage.
    public let evolvesTo: Int?
    /// Level at which it evolves, or nil for the elder stage.
    public let evolutionLevel: Int?
    /// The real NZ fauna/flora that inspired this family, e.g. "tūī".
    public let origin: String

    public var baseStatTotal: Int { baseStats.reduce(0, +) }
    /// Key this species carries when converted with toSpecies(): "nz<id>".
    public var key: String { "nz\(id)" }
}

public enum NZCatalogue {
    /// 54,000 species: DOC's rounded count of NZ's known species.
    public static let count = 54_000
    /// 18,000 families of three evolution stages each.
    public static let familyCount = count / 3

    /// The catalogue's 20 NZ-flavoured types.
    public static let types: [String] = [
        "Forest", "Bloom", "Water", "Coastal", "Earth", "Stone", "Sky",
        "Storm", "Ice", "Alpine", "Ember", "Night", "Shadow", "Light",
        "Sound", "Spirit", "Insect", "Fungus", "Swamp", "Crystal",
    ]

    /// The catalogue's 14 habitats.
    public static let habitats: [String] = [
        "kauri forest", "beech forest", "podocarp forest",
        "tussock grassland", "alpine", "wetland", "river", "lake", "coast",
        "ocean", "offshore island", "cave", "geothermal", "urban garden",
    ]

    public static let rarities: [String] = [
        "common", "uncommon", "rare", "epic", "legendary", "mythic",
    ]

    /// Why the catalogue has 54,000 species, and what they are (and are not).
    public static let sourceNote =
        "Catalogue size 54,000 matches the Department of Conservation's rounded "
        + "count of New Zealand's known species ('An estimated 52% of New "
        + "Zealand's 54,000 known species are endemic', DOC 'Always Be Naturing' "
        + "factsheet, accessed 2026-12-22, "
        + "https://www.doc.govt.nz/globalassets/documents/abn/always-be-naturing-factsheet.pdf). "
        + "For context, the Ministry for the Environment (Environment New Zealand "
        + "2007, ch. 12) estimated 80,000 native species, almost 55,000 "
        + "identified and about 30,000 scientifically described "
        + "(https://environment.govt.nz/publications/environment-new-zealand-2007/chapter-12-biodiversity/introduction/), "
        + "and Te Ara puts land-based native species at around 70,000 estimated "
        + "with around 30,000 named (published 1 March 2009, accessed 2026-12-22, "
        + "https://teara.govt.nz/en/native-plants-and-animals-overview/page-1). "
        + "The Joyomon species themselves are procedurally generated and inspired "
        + "by real NZ fauna and flora; they are not the real species."

    // MARK: - Lookup

    /// The species at a 0-based index, computed in O(1) time.
    /// Returns nil outside 0 ..< count instead of trapping.
    public static func species(at index: Int) -> NZSpecies? {
        guard (0..<count).contains(index) else { return nil }
        let family = index / 3
        let stage = index % 3
        let (origin, modifier, epithet) = familyParts(family)
        let rarity = rarity(family: family)
        let name = stagePrefix[stage] + "\(modifier) \(origin.core) \(epithet)"
        // Young stages carry one type; adults and elders gain the second.
        let types = stage == 0 ? [origin.primary] : [origin.primary, origin.secondary]
        let evolvesTo: Int?
        let evolutionLevel: Int?
        if stage < 2 {
            evolvesTo = index + 1
            let baseLevel = stage == 0 ? 16 : 34
            evolutionLevel = baseLevel + Int(hash64(UInt64(family * 31 + stage)) % 7) - 3
        } else {
            evolvesTo = nil
            evolutionLevel = nil
        }
        let article = "aeiou".contains(rarity.first!) ? "an" : "a"
        var description = "\(name), \(article) \(rarity) \(types.joined(separator: " and ")) "
            + "Joyomon of the \(origin.habitat). Inspired by the \(origin.origin), "
            + "it \(origin.trait). This is the \(stageWord[stage]) stage of its family"
        if let evolutionLevel {
            description += "; it evolves at level \(evolutionLevel)."
        } else {
            description += ", fully grown and in no hurry to be anything else."
        }
        return NZSpecies(
            id: index, name: name, family: family, stage: stage, types: types,
            habitat: origin.habitat, rarity: rarity,
            baseStats: baseStats(family: family, stage: stage,
                                 archetype: origin.archetype, rarity: rarity),
            catchRate: catchRate(rarity: rarity, stage: stage),
            xp: xp(stage: stage, rarity: rarity),
            description: description, evolvesTo: evolvesTo,
            evolutionLevel: evolutionLevel, origin: origin.origin)
    }

    // MARK: - Search

    /// Search by name, origin, habitat, type, or rarity, case- and
    /// macron-insensitive ("tui" and "tūī" both find the tūī families).
    /// A purely numeric query returns that species id if it exists.
    /// Results are in catalogue order, at most `limit` of them; an empty
    /// query returns the first `limit` species; limit <= 0 returns none.
    public static func search(query: String, limit: Int = 20) -> [NZSpecies] {
        guard limit > 0 else { return [] }
        let text = fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        if !text.isEmpty, text.allSatisfy({ $0.isNumber && $0.isASCII }),
           let idx = Int(text) {
            return species(at: idx).map { [$0] } ?? []
        }
        var results: [NZSpecies] = []
        // Scan families (18,000), not species: the three stages share a
        // stem, origin, habitat, types, and rarity, differing only by
        // name prefix.
        for family in 0..<familyCount {
            let (origin, modifier, epithet) = familyParts(family)
            let stem = "\(modifier) \(origin.core) \(epithet)".lowercased()
            let haystack = stem + " " + originSearch[family % origins.count]
                + " " + rarity(family: family)
            let baseMatch = text.isEmpty || haystack.contains(text)
            for stage in 0..<3 {
                if baseMatch || (stagePrefix[stage].lowercased() + stem).contains(text) {
                    if let found = species(at: family * 3 + stage) { results.append(found) }
                    if results.count >= limit { return results }
                }
            }
        }
        return results
    }

    // MARK: - Random

    /// A deterministic random species: the same seed (and habitat) always
    /// gives the same species. Pass a habitat from `habitats`
    /// (case/macron-insensitive) to draw only from it; an unknown habitat
    /// returns nil rather than silently drawing from everywhere.
    public static func random(seed: UInt64, habitat: String? = nil) -> NZSpecies? {
        guard let habitat else {
            return species(at: Int(hash64(seed) % UInt64(count)))
        }
        let indices = habitatIndices(habitat)
        guard !indices.isEmpty else { return nil }
        return species(at: indices[Int(hash64(seed) % UInt64(indices.count))])
    }

    /// `count` species from a habitat, deterministically by seed, with no
    /// duplicates. If count exceeds the habitat's species, all of them are
    /// returned (shuffled by seed). Unknown habitat or count <= 0: empty.
    public static func speciesForHabitat(_ habitat: String, seed: UInt64, count wanted: Int) -> [NZSpecies] {
        guard wanted > 0 else { return [] }
        var indices = habitatIndices(habitat)
        guard !indices.isEmpty else { return [] }
        // Partial Fisher-Yates driven by a SplitMix64 stream.
        var state = seed
        func next() -> UInt64 { state &+= 0x9E3779B97F4A7C15; return hash64(state) }
        let take = min(wanted, indices.count)
        for i in 0..<take {
            let j = i + Int(next() % UInt64(indices.count - i))
            indices.swapAt(i, j)
        }
        return indices.prefix(take).compactMap { species(at: $0) }
    }

    // MARK: - Generation internals (ported 1:1 from nz_creatures.py)

    private struct Origin {
        let origin: String      // real NZ fauna/flora, e.g. "tūī"
        let core: String        // name core, e.g. "Tui"
        let habitat: String
        let primary: String
        let secondary: String
        let archetype: String
        let trait: String       // phrase used in descriptions
    }

    // Stat weight archetypes: (hp, atk, def, spa, spd, spe)
    private static let archetypes: [String: [Int]] = [
        "balanced": [17, 17, 17, 17, 17, 15],
        "swift": [14, 18, 13, 16, 14, 25],
        "sturdy": [24, 15, 22, 11, 20, 8],
        "striker": [16, 26, 14, 15, 13, 16],
        "mystic": [15, 12, 14, 27, 19, 13],
        "guardian": [23, 14, 21, 14, 21, 7],
        "trickster": [15, 17, 13, 20, 15, 20],
        "singer": [16, 13, 14, 22, 18, 17],
    ]

    private static let modifiers: [String] = [
        "Misty", "Golden", "Emerald", "Crimson", "Azure", "Amber", "Silver",
        "Velvet", "Dusky", "Dawn", "Dusk", "Rainy", "Windy", "Silent",
        "Singing", "Dancing", "Shy", "Bold", "Gentle", "Swift", "Ancient",
        "Little", "Wild", "Calm", "Bright", "Shadowy", "Frosty", "Sunny",
        "Stormy", "Mossy", "Sandy", "Rocky", "Leafy", "Starry", "Moonlit",
        "Ember",
    ]

    private static let epithets: [String] = [
        "Song", "Wing", "Tail", "Shell", "Bloom", "Stone", "Shade", "Glow",
        "Stride", "Whisker", "Brook", "Ridge",
    ]

    private static let stagePrefix = ["Lesser ", "", "Greater "]
    private static let stageWord = ["young", "adult", "elder"]

    // Real NZ fauna/flora inspirations. Mixed-radix capacity
    // (origins x modifiers x epithets) covers every family exactly once,
    // so family name stems are unique by construction.
    private static let origins: [Origin] = [
        Origin(origin: "kiwi", core: "Kiwi", habitat: "podocarp forest", primary: "Night", secondary: "Earth", archetype: "striker", trait: "probes the leaf litter with a long, sensitive bill"),
        Origin(origin: "tūī", core: "Tui", habitat: "podocarp forest", primary: "Sound", secondary: "Sky", archetype: "singer", trait: "sings a two-voiced song full of clicks and bells"),
        Origin(origin: "kākā", core: "Kaka", habitat: "beech forest", primary: "Forest", secondary: "Sky", archetype: "trickster", trait: "rips bark apart hunting for grubs and sap"),
        Origin(origin: "kea", core: "Kea", habitat: "alpine", primary: "Ice", secondary: "Sky", archetype: "trickster", trait: "investigates everything with a curved, curious beak"),
        Origin(origin: "kererū", core: "Kereru", habitat: "podocarp forest", primary: "Forest", secondary: "Sky", archetype: "sturdy", trait: "whooshes overhead on heavy, whistling wings"),
        Origin(origin: "ruru (morepork)", core: "Ruru", habitat: "beech forest", primary: "Night", secondary: "Sound", archetype: "mystic", trait: "calls more-pork, more-pork through the dark"),
        Origin(origin: "takahē", core: "Takahe", habitat: "tussock grassland", primary: "Earth", secondary: "Bloom", archetype: "sturdy", trait: "grazes tussock with a great red bill"),
        Origin(origin: "kākāpō", core: "Kakapo", habitat: "offshore island", primary: "Night", secondary: "Forest", archetype: "guardian", trait: "booms from a hollow in the earth at night"),
        Origin(origin: "weka", core: "Weka", habitat: "coast", primary: "Earth", secondary: "Coastal", archetype: "striker", trait: "steals anything shiny that is left unattended"),
        Origin(origin: "pūkeko", core: "Pukeko", habitat: "wetland", primary: "Swamp", secondary: "Water", archetype: "swift", trait: "strides over swamp plants on enormous toes"),
        Origin(origin: "fantail (pīwakawaka)", core: "Fantail", habitat: "urban garden", primary: "Sky", secondary: "Sound", archetype: "swift", trait: "flits and fans its tail, snatching insects mid-air"),
        Origin(origin: "bellbird (korimako)", core: "Bellbird", habitat: "beech forest", primary: "Sound", secondary: "Bloom", archetype: "singer", trait: "rings like a tiny bell at dawn"),
        Origin(origin: "saddleback (tīeke)", core: "Saddleback", habitat: "offshore island", primary: "Forest", secondary: "Ember", archetype: "balanced", trait: "hops through the undergrowth flashing its chestnut saddle"),
        Origin(origin: "stitchbird (hihi)", core: "Stitchbird", habitat: "offshore island", primary: "Bloom", secondary: "Light", archetype: "singer", trait: "sips nectar and stitches the forest together with song"),
        Origin(origin: "kōkako", core: "Kokako", habitat: "podocarp forest", primary: "Sound", secondary: "Spirit", archetype: "mystic", trait: "sings long, organ-like notes across the valley"),
        Origin(origin: "yellow-eyed penguin (hoiho)", core: "Hoiho", habitat: "coast", primary: "Coastal", secondary: "Ice", archetype: "sturdy", trait: "waddles ashore at dusk, calling shrilly"),
        Origin(origin: "little blue penguin (kororā)", core: "Korora", habitat: "coast", primary: "Coastal", secondary: "Night", archetype: "swift", trait: "comes ashore in a noisy raft after dark"),
        Origin(origin: "royal albatross (toroa)", core: "Toroa", habitat: "ocean", primary: "Sky", secondary: "Storm", archetype: "guardian", trait: "glides for days on wings wider than a doorway"),
        Origin(origin: "black-billed gull (tarāpuka)", core: "Tarapuka", habitat: "river", primary: "Water", secondary: "Sky", archetype: "swift", trait: "nests on braided river shingle"),
        Origin(origin: "whio (blue duck)", core: "Whio", habitat: "river", primary: "Water", secondary: "Stone", archetype: "swift", trait: "surfs white-water rapids and whistles"),
        Origin(origin: "tuatara", core: "Tuatara", habitat: "offshore island", primary: "Stone", secondary: "Spirit", archetype: "guardian", trait: "sits motionless in the sun, older than the dinosaurs' reign"),
        Origin(origin: "green gecko (moko kākāriki)", core: "Gecko", habitat: "kauri forest", primary: "Forest", secondary: "Light", archetype: "trickster", trait: "basks emerald-green on a leaf"),
        Origin(origin: "skink", core: "Skink", habitat: "tussock grassland", primary: "Earth", secondary: "Light", archetype: "swift", trait: "darts between sun-warmed stones"),
        Origin(origin: "Hochstetter's frog", core: "Frog", habitat: "river", primary: "Water", secondary: "Swamp", archetype: "balanced", trait: "hides under wet rocks by day, tail-wagging as a tadpole"),
        Origin(origin: "wētā", core: "Weta", habitat: "cave", primary: "Insect", secondary: "Stone", archetype: "sturdy", trait: "waves spiny hind legs in warning"),
        Origin(origin: "giant wētā", core: "Giantweta", habitat: "offshore island", primary: "Insect", secondary: "Earth", archetype: "guardian", trait: "is heavy enough to eat a carrot held in two hands"),
        Origin(origin: "glowworm (titiwai)", core: "Glowworm", habitat: "cave", primary: "Light", secondary: "Insect", archetype: "mystic", trait: "fishes with glowing threads in the cave dark"),
        Origin(origin: "kauri snail (pūpūrangi)", core: "Kaurisnail", habitat: "kauri forest", primary: "Earth", secondary: "Forest", archetype: "guardian", trait: "hunts worms under kauri litter, shell like polished amber"),
        Origin(origin: "flax snail (pūpū harakeke)", core: "Flaxsnail", habitat: "wetland", primary: "Swamp", secondary: "Bloom", archetype: "sturdy", trait: "sleeps in flax fans by day"),
        Origin(origin: "peripatus (ngaokeoke)", core: "Peripatus", habitat: "beech forest", primary: "Swamp", secondary: "Insect", archetype: "trickster", trait: "squirts glue at prey from velvet-worm cannons"),
        Origin(origin: "Hector's dolphin", core: "Hector", habitat: "ocean", primary: "Coastal", secondary: "Water", archetype: "swift", trait: "surfs the bow wave, round-finned and tiny"),
        Origin(origin: "Māui dolphin", core: "Maui", habitat: "ocean", primary: "Water", secondary: "Spirit", archetype: "mystic", trait: "is among the rarest dolphins on Earth"),
        Origin(origin: "New Zealand fur seal (kekeno)", core: "Kekeno", habitat: "coast", primary: "Coastal", secondary: "Stone", archetype: "sturdy", trait: "hauls out on rocks and barks at the surf"),
        Origin(origin: "Hooker's sea lion (rāpoka)", core: "Rapoka", habitat: "coast", primary: "Coastal", secondary: "Earth", archetype: "striker", trait: "lumbers up the beach, king of the shore"),
        Origin(origin: "long-tailed bat (pekapeka)", core: "Pekapeka", habitat: "podocarp forest", primary: "Night", secondary: "Sky", archetype: "swift", trait: "hunts moths on the wing at dusk"),
        Origin(origin: "short-tailed bat", core: "Bat", habitat: "beech forest", primary: "Night", secondary: "Earth", archetype: "trickster", trait: "forages on the forest floor like a tiny mouse with wings"),
        Origin(origin: "kauri", core: "Kauri", habitat: "kauri forest", primary: "Forest", secondary: "Stone", archetype: "guardian", trait: "stands for two thousand years, crown above the canopy"),
        Origin(origin: "rimu", core: "Rimu", habitat: "podocarp forest", primary: "Forest", secondary: "Night", archetype: "guardian", trait: "drapes weeping foliage over the forest"),
        Origin(origin: "ponga (silver fern)", core: "Ponga", habitat: "podocarp forest", primary: "Forest", secondary: "Light", archetype: "balanced", trait: "unfurls silver-backed fronds"),
        Origin(origin: "tōtara", core: "Totara", habitat: "podocarp forest", primary: "Forest", secondary: "Earth", archetype: "sturdy", trait: "grows bark in long papery strips"),
        Origin(origin: "kahikatea", core: "Kahikatea", habitat: "wetland", primary: "Swamp", secondary: "Forest", archetype: "guardian", trait: "towers over swamps on buttress roots"),
        Origin(origin: "matai", core: "Matai", habitat: "podocarp forest", primary: "Forest", secondary: "Shadow", archetype: "balanced", trait: "sheds its bark in hammered dents"),
        Origin(origin: "mānuka", core: "Manuka", habitat: "tussock grassland", primary: "Bloom", secondary: "Ember", archetype: "balanced", trait: "covers hillsides in white and pink blossom"),
        Origin(origin: "kānuka", core: "Kanuka", habitat: "tussock grassland", primary: "Bloom", secondary: "Forest", archetype: "balanced", trait: "flowers like a fall of snow in summer"),
        Origin(origin: "pōhutukawa", core: "Pohutukawa", habitat: "coast", primary: "Bloom", secondary: "Ember", archetype: "guardian", trait: "bursts into crimson flower at Christmas"),
        Origin(origin: "rātā", core: "Rata", habitat: "beech forest", primary: "Bloom", secondary: "Forest", archetype: "striker", trait: "strangles its host tree and flowers scarlet"),
        Origin(origin: "harakeke (flax)", core: "Harakeke", habitat: "wetland", primary: "Bloom", secondary: "Swamp", archetype: "sturdy", trait: "sends up tall flower stalks for tūī to feed on"),
        Origin(origin: "cabbage tree (tī kōuka)", core: "Tikouka", habitat: "urban garden", primary: "Bloom", secondary: "Light", archetype: "balanced", trait: "wears a fountain of sword leaves"),
        Origin(origin: "nikau palm", core: "Nikau", habitat: "kauri forest", primary: "Forest", secondary: "Coastal", archetype: "balanced", trait: "is the world's southernmost palm"),
        Origin(origin: "mountain beech", core: "Beech", habitat: "alpine", primary: "Alpine", secondary: "Forest", archetype: "sturdy", trait: "climbs to the snowline in gnarled ranks"),
        Origin(origin: "snow tussock", core: "Tussock", habitat: "alpine", primary: "Alpine", secondary: "Earth", archetype: "sturdy", trait: "ripples gold in the high-country wind"),
        Origin(origin: "mount Cook lily", core: "Lily", habitat: "alpine", primary: "Alpine", secondary: "Bloom", archetype: "mystic", trait: "opens huge white cups among the scree"),
        Origin(origin: "giant buttercup", core: "Buttercup", habitat: "alpine", primary: "Bloom", secondary: "Light", archetype: "balanced", trait: "glows yellow in alpine basins"),
        Origin(origin: "speargrass (taramea)", core: "Taramea", habitat: "alpine", primary: "Alpine", secondary: "Insect", archetype: "striker", trait: "defends itself with a rosette of spears"),
        Origin(origin: "vegetable sheep", core: "Vegesheep", habitat: "alpine", primary: "Alpine", secondary: "Stone", archetype: "guardian", trait: "is a cushion plant that looks exactly like a sheep"),
        Origin(origin: "blue mushroom (werewere-kōkako)", core: "Bluemushroom", habitat: "beech forest", primary: "Fungus", secondary: "Light", archetype: "mystic", trait: "glows sky-blue on rotting wood"),
        Origin(origin: "basket fungus", core: "Basketfungus", habitat: "podocarp forest", primary: "Fungus", secondary: "Earth", archetype: "trickster", trait: "hatches from an egg into a red lattice ball"),
        Origin(origin: "puffball", core: "Puffball", habitat: "tussock grassland", primary: "Fungus", secondary: "Storm", archetype: "balanced", trait: "puffs a cloud of spores when kicked"),
        Origin(origin: "crayfish (kōura)", core: "Koura", habitat: "ocean", primary: "Coastal", secondary: "Stone", archetype: "striker", trait: "waves long antennae from a reef crevice"),
        Origin(origin: "pāua", core: "Paua", habitat: "coast", primary: "Crystal", secondary: "Coastal", archetype: "guardian", trait: "hides a rainbow inside a rough shell"),
        Origin(origin: "tuatua", core: "Tuatua", habitat: "coast", primary: "Coastal", secondary: "Earth", archetype: "sturdy", trait: "burrows in surf-washed sand"),
        Origin(origin: "longfin eel (tuna)", core: "Tuna", habitat: "lake", primary: "Water", secondary: "Night", archetype: "mystic", trait: "migrates to the tropical ocean to breed, once in a lifetime"),
        Origin(origin: "galaxias (kōkopu)", core: "Kokopu", habitat: "river", primary: "Water", secondary: "Shadow", archetype: "balanced", trait: "climbs waterfalls as a glassy whitebait"),
        Origin(origin: "giant dragonfly (kapokapowai)", core: "Dragonfly", habitat: "wetland", primary: "Insect", secondary: "Sky", archetype: "swift", trait: "patrols the pond on stained-glass wings"),
        Origin(origin: "red admiral butterfly (kahukura)", core: "Kahukura", habitat: "urban garden", primary: "Insect", secondary: "Ember", archetype: "swift", trait: "flashes red bands over nettle patches"),
        Origin(origin: "puriri moth (pepetuna)", core: "Pepetuna", habitat: "kauri forest", primary: "Insect", secondary: "Night", archetype: "mystic", trait: "is a huge green moth that lives only a few days as an adult"),
        Origin(origin: "huhu beetle", core: "Huhu", habitat: "podocarp forest", primary: "Insect", secondary: "Earth", archetype: "striker", trait: "grubs fat and creamy in rotting logs"),
        Origin(origin: "stick insect (rō)", core: "Stickinsect", habitat: "urban garden", primary: "Insect", secondary: "Forest", archetype: "trickster", trait: "is a twig until it walks away"),
        Origin(origin: "trapdoor spider", core: "Trapdoor", habitat: "kauri forest", primary: "Insect", secondary: "Earth", archetype: "trickster", trait: "waits behind a camouflaged lid for passing prey"),
        Origin(origin: "katipō spider", core: "Katipo", habitat: "coast", primary: "Insect", secondary: "Shadow", archetype: "mystic", trait: "hides under driftwood on wild beaches"),
        Origin(origin: "geothermal fern", core: "Steamfern", habitat: "geothermal", primary: "Ember", secondary: "Swamp", archetype: "mystic", trait: "grows only where the ground steams"),
        Origin(origin: "hot-pool algae", core: "Hotpool", habitat: "geothermal", primary: "Ember", secondary: "Crystal", archetype: "mystic", trait: "paints boiling pools orange and green"),
        Origin(origin: "hot-spring snail", core: "Mudsnail", habitat: "geothermal", primary: "Ember", secondary: "Earth", archetype: "sturdy", trait: "lives in water too hot for almost anything else"),
        Origin(origin: "red pondweed (rerewai)", core: "Pondweed", habitat: "lake", primary: "Water", secondary: "Bloom", archetype: "balanced", trait: "floats red-tinged leaves on still lake water"),
        Origin(origin: "New Zealand scaup (pāpango)", core: "Scaup", habitat: "lake", primary: "Water", secondary: "Night", archetype: "guardian", trait: "dives deep in cold mountain lakes, golden-eyed"),
        Origin(origin: "crested grebe (pūteketeke)", core: "Grebe", habitat: "lake", primary: "Water", secondary: "Sound", archetype: "singer", trait: "dances on the lake surface with its mate"),
        Origin(origin: "cave wētā", core: "Caveweta", habitat: "cave", primary: "Insect", secondary: "Night", archetype: "swift", trait: "senses the cave with antennae longer than its body"),
        Origin(origin: "stalactite moth", core: "Cavemoth", habitat: "cave", primary: "Insect", secondary: "Crystal", archetype: "mystic", trait: "rests among limestone curtains in the deep dark"),
    ]

    /// Pre-folded "origin habitat primary secondary" search text per origin.
    private static let originSearch: [String] = origins.map {
        fold("\($0.origin) \($0.habitat) \($0.primary) \($0.secondary)")
    }

    /// SplitMix64 finaliser: deterministic across runs and platforms,
    /// identical to the Windows catalogue's _hash64.
    private static func hash64(_ value: UInt64) -> UInt64 {
        var x = value &+ 0x9E3779B97F4A7C15
        x = (x ^ (x >> 30)) &* 0xBF58476D1CE4E5B9
        x = (x ^ (x >> 27)) &* 0x94D049BB133111EB
        return x ^ (x >> 31)
    }

    /// Decode a family number into (origin, modifier, epithet).
    private static func familyParts(_ family: Int) -> (Origin, String, String) {
        let origin = origins[family % origins.count]
        let rest = family / origins.count
        let modifier = modifiers[rest % modifiers.count]
        let epithet = epithets[(rest / modifiers.count) % epithets.count]
        return (origin, modifier, epithet)
    }

    private static func rarity(family: Int) -> String {
        let roll = hash64(UInt64(family * 7919 + 13)) % 1000
        switch roll {
        case ..<550: return "common"
        case ..<800: return "uncommon"
        case ..<920: return "rare"
        case ..<970: return "epic"
        case ..<990: return "legendary"
        default: return "mythic"
        }
    }

    private static let rarityBonus: [String: Int] = [
        "common": 0, "uncommon": 15, "rare": 35,
        "epic": 60, "legendary": 90, "mythic": 120,
    ]

    private static let stageTotal = [320, 430, 550]  // centre of each stage's stat total

    private static func baseStats(family: Int, stage: Int, archetype: String, rarity: String) -> [Int] {
        let jitter = hash64(UInt64(family * 104729 + stage * 1299709 + 7))
        let total = stageTotal[stage] + (rarityBonus[rarity] ?? 0) + Int(jitter % 41) - 20
        var weights: [Int] = []
        for (i, weight) in (archetypes[archetype] ?? archetypes["balanced"]!).enumerated() {
            let wobble = Int(hash64(jitter &+ UInt64(i * 15485863)) % 5) - 2  // -2...+2
            weights.append(max(6, weight + wobble + (stage == 2 && [0, 2, 4].contains(i) ? 2 : 0)))
        }
        let weightSum = weights.reduce(0, +)
        var stats = weights.map { max(20, total * $0 / weightSum) }
        // Adjust hp so the six stats sum to exactly the intended total.
        stats[0] += total - stats.reduce(0, +)
        return stats
    }

    // Swift-only derivations (the Windows catalogue has neither field).
    private static func catchRate(rarity: String, stage: Int) -> Int {
        let base: Int
        switch rarity {
        case "common": base = 190
        case "uncommon": base = 120
        case "rare": base = 60
        case "epic": base = 30
        case "legendary": base = 15
        default: base = 3  // mythic
        }
        return max(3, base - stage * 10)
    }

    private static func xp(stage: Int, rarity: String) -> Int {
        // Stage bases mirror the Dex kiwi line (62 / 142 / 236).
        [62, 142, 236][stage] + (rarityBonus[rarity] ?? 0) / 2
    }

    /// Lowercase and strip macrons/accents so "tui" finds "tūī".
    private static func fold(_ text: String) -> String {
        let decomposed = text.decomposedStringWithCanonicalMapping
        let stripped = String(String.UnicodeScalarView(
            decomposed.unicodeScalars.filter { !CharacterSet.nonBaseCharacters.contains($0) }))
        return stripped.lowercased()
    }

    private static func habitatIndices(_ habitat: String) -> [Int] {
        let wanted = fold(habitat.trimmingCharacters(in: .whitespacesAndNewlines))
        guard let match = habitats.first(where: { fold($0) == wanted }) else { return [] }
        let originIDs = Set(origins.indices.filter { origins[$0].habitat == match })
        var indices: [Int] = []
        for family in 0..<familyCount where originIDs.contains(family % origins.count) {
            indices.append(family * 3)
            indices.append(family * 3 + 1)
            indices.append(family * 3 + 2)
        }
        return indices
    }
}

// MARK: - Conversion to the existing Species type

extension NZSpecies {
    /// The catalogue's 20 NZ types mapped onto the game's 15 PTypes.
    /// Approximate by design (e.g. Light -> Encouraging, Spirit -> Ancient,
    /// Coastal -> Water); the catalogue types stay available on NZSpecies.
    static let pTypeByNZType: [String: PType] = [
        "Forest": .bush, "Bloom": .bush, "Water": .water, "Coastal": .water,
        "Earth": .earth, "Stone": .stone, "Sky": .sky, "Storm": .storm,
        "Ice": .frost, "Alpine": .frost, "Ember": .volcanic, "Night": .night,
        "Shadow": .night, "Light": .encouraging, "Sound": .song,
        "Spirit": .ancient, "Insect": .critter, "Fungus": .bush,
        "Swamp": .earth, "Crystal": .stone,
    ]

    /// Move ladder per PType, weakest to strongest. Every key is a real
    /// Moves.byId key (checked by NZCatalogueTests).
    static let moveLadder: [PType: [String]] = [
        .plain: ["bump", "quick_dash", "heavy_stomp", "big_heart"],
        .bush: ["leaf_flick", "vine_lash", "flax_whip", "kauri_crush"],
        .water: ["splash_jet", "ripple", "river_rush", "tide_surge"],
        .volcanic: ["cinder", "lava_lunge", "magma_fist", "eruption_blast"],
        .stone: ["pebble_toss", "grit_spray", "scree_fall", "boulder_drop"],
        .earth: ["dust_kick", "mud_fling", "burrow_strike", "fault_shake"],
        .sky: ["wing_flick", "gale_feather", "talon_strike", "dive_swoop"],
        .song: ["bell_note", "click_call", "two_voice", "dawn_chorus"],
        .night: ["shadow_nip", "silent_glide", "dark_hoot", "night_hunt"],
        .frost: ["frost_nip", "hail_peck", "glacier_breath", "whiteout"],
        .critter: ["leg_scratch", "venom_bite", "jaw_snap", "swarm_rush"],
        .storm: ["static_flick", "gust_burst", "lightning_dive", "southerly"],
        .ancient: ["old_bite", "parietal_glare", "fossil_crush", "deep_time"],
        .steam: ["mud_bubble", "scald_spray", "sulphur_cloud", "geyser_burst"],
        .encouraging: ["kind_words", "high_five", "you_got_this", "standing_ovation"],
    ]

    /// Game types for this species: mapped from `types`, duplicates removed
    /// (e.g. Forest/Bloom both become Bush, leaving a single type).
    public var pTypes: [PType] {
        var out: [PType] = []
        for t in types {
            if let p = Self.pTypeByNZType[t], !out.contains(p) { out.append(p) }
        }
        return out.isEmpty ? [.plain] : out
    }

    /// Convert to the existing Species type so catalogue species can battle
    /// with the game's types and moves. Key is "nz<id>"; evolution points at
    /// the next stage's nz key. The result is standalone — it is not added
    /// to Dex.all/byKey (see the note at the top of this file), so
    /// Dex.get(key) will not find it; keep the Species value itself, or
    /// look the catalogue species up again with NZCatalogue.species(at:).
    /// `num` is the 1-based catalogue number (id + 1), not a Dex number.
    public func toSpecies() -> Species {
        let gameTypes = pTypes
        var learn: [(Int, String)] = [(1, "bump")]
        let primary = Self.moveLadder[gameTypes[0]] ?? []
        let levels = [1, 8, 18, 30]
        for (level, move) in zip(levels, primary) where !learn.contains(where: { $0.1 == move }) {
            learn.append((level, move))
        }
        if gameTypes.count > 1, let secondary = Self.moveLadder[gameTypes[1]] {
            for (level, move) in zip([12, 24, 38], secondary.dropFirst())
            where !learn.contains(where: { $0.1 == move }) {
                learn.append((level, move))
            }
        }
        learn.sort { $0.0 < $1.0 }
        let diet: [FoodKind]
        switch habitat {
        case "ocean", "coast", "river", "lake": diet = [.fish, .krill]
        case "wetland", "swamp": diet = [.insects, .worms]
        case "cave", "geothermal": diet = [.insects]
        case "alpine", "tussock grassland": diet = [.leaves, .seeds]
        default: diet = [.insects, .fruit, .leaves]
        }
        return Species(
            num: id + 1, key: key, name: name, english: origin,
            forms: [Form(name: "", types: gameTypes)],
            base: baseStats, gender: .ratio(0.5),
            catchRate: catchRate, xp: xp, learn: learn,
            evo: evolvesTo.map { [.level(evolutionLevel ?? 16, "nz\($0)")] } ?? [],
            diet: Set(diet), note: description,
            legendary: rarity == "legendary" || rarity == "mythic")
    }
}
