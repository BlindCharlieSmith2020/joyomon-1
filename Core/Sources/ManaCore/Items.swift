// SPDX-License-Identifier: GPL-2.0-or-later
// Items: Nest Pods for catching, salves, Kiwi kai for people and food for ManaMon, and key items.
import Foundation

public enum ItemKind: Equatable {
    case pod(Double)
    case heal(Int)            // 0 means full
    case revive
    case cure
    case meal(hunger: Double, thirst: Double, mood: Double, drink: Bool)
    case feed(FoodKind)
    case formStone
    case evoStone
    case key
    case levelUp(Int)         // 1.2.0: growth tonics
}

public struct Item {
    public let id: String
    public let name: String
    public let price: Int
    public let kind: ItemKind
    public let desc: String
}

public enum Items {
    public static let all: [Item] = [
        Item(id: "nest_pod", name: "Nest Pod", price: 200, kind: .pod(1), desc: "A soft woven pod a wild ManaMon can rest in. Catches wild ManaMon."),
        Item(id: "great_pod", name: "Great Nest Pod", price: 600, kind: .pod(1.5), desc: "A sturdier pod with a better chance of catching."),
        Item(id: "ultra_pod", name: "Ultra Nest Pod", price: 1200, kind: .pod(2), desc: "The best pod you can buy."),
        Item(id: "dusk_pod", name: "Dusk Pod", price: 1000, kind: .pod(1), desc: "Works very well at night."),
        Item(id: "manuka_salve", name: "Mānuka Salve", price: 200, kind: .heal(25), desc: "Restores 25 health to one ManaMon."),
        Item(id: "super_salve", name: "Super Salve", price: 700, kind: .heal(70), desc: "Restores 70 health."),
        Item(id: "max_salve", name: "Max Salve", price: 2000, kind: .heal(0), desc: "Restores all health."),
        Item(id: "revive_herb", name: "Revival Herb", price: 1500, kind: .revive, desc: "Wakes a fainted ManaMon with half its health."),
        Item(id: "spring_water", name: "Cool Spring Water", price: 250, kind: .cure, desc: "Clears scorched, poisoned, stunned or asleep."),
        // Kai for you
        Item(id: "pie", name: "Mince and cheese pie", price: 6, kind: .meal(hunger: 45, thirst: -5, mood: 8, drink: false), desc: "A hot pie from the dairy warmer."),
        Item(id: "fish_chips", name: "Fish and chips", price: 12, kind: .meal(hunger: 65, thirst: -10, mood: 12, drink: false), desc: "Wrapped in paper, best eaten by the sea."),
        Item(id: "lp", name: "L and P", price: 4, kind: .meal(hunger: 0, thirst: 40, mood: 8, drink: true), desc: "A fizzy lemon drink, famous since the early 1900s."),
        Item(id: "water_bottle", name: "Bottle of water", price: 2, kind: .meal(hunger: 0, thirst: 55, mood: 2, drink: true), desc: "Cold and plain. Good for you."),
        Item(id: "flat_white", name: "Flat white", price: 5, kind: .meal(hunger: 5, thirst: 25, mood: 10, drink: true), desc: "A smooth coffee with silky milk."),
        Item(id: "pavlova", name: "Slice of pavlova", price: 7, kind: .meal(hunger: 25, thirst: 0, mood: 15, drink: false), desc: "Crisp meringue, cream and kiwifruit."),
        Item(id: "hokey_pokey", name: "Hokey pokey ice cream", price: 5, kind: .meal(hunger: 15, thirst: 5, mood: 15, drink: false), desc: "Vanilla with crunchy honeycomb toffee."),
        Item(id: "kumara_chips", name: "Kūmara chips", price: 6, kind: .meal(hunger: 35, thirst: -5, mood: 8, drink: false), desc: "Sweet potato chips with sour cream."),
        Item(id: "sausage_sizzle", name: "Sausage sizzle", price: 3, kind: .meal(hunger: 30, thirst: -5, mood: 8, drink: false), desc: "A sausage in a slice of bread with tomato sauce."),
        Item(id: "feijoas", name: "Bag of feijoas", price: 4, kind: .meal(hunger: 20, thirst: 10, mood: 8, drink: false), desc: "Fragrant and tangy."),
        Item(id: "lolly_cake", name: "Lolly cake", price: 4, kind: .meal(hunger: 20, thirst: 0, mood: 12, drink: false), desc: "Malt biscuit, coconut and chewy lollies."),
        Item(id: "afghan", name: "Afghan biscuit", price: 3, kind: .meal(hunger: 15, thirst: -3, mood: 10, drink: false), desc: "Chocolate, cornflakes and a walnut on top."),
        Item(id: "milk", name: "Bottle of milk", price: 3, kind: .meal(hunger: 10, thirst: 40, mood: 5, drink: true), desc: "Cold milk."),
        // Food for ManaMon
        Item(id: "nectar_pot", name: "Nectar pot", price: 40, kind: .feed(.nectar), desc: "Sugary nectar for honeyeaters like tūī and korimako."),
        Item(id: "insect_mix", name: "Insect mix", price: 40, kind: .feed(.insects), desc: "Moths, beetles and flies for insect eaters."),
        Item(id: "berry_mix", name: "Berry mix", price: 40, kind: .feed(.fruit), desc: "Native berries and fruit."),
        Item(id: "seed_mix", name: "Seed mix", price: 40, kind: .feed(.seeds), desc: "Seeds and grains."),
        Item(id: "leafy_greens", name: "Leafy greens", price: 40, kind: .feed(.leaves), desc: "Tender shoots, leaves and tussock."),
        Item(id: "fresh_fish", name: "Fresh fish", price: 50, kind: .feed(.fish), desc: "Small fish for seabirds, seals and dolphins."),
        Item(id: "earthworms", name: "Earthworms", price: 40, kind: .feed(.worms), desc: "Wriggly worms for kiwi and snails."),
        Item(id: "krill_pack", name: "Krill pack", price: 50, kind: .feed(.krill), desc: "Tiny shrimp-like krill for penguins and seabirds."),
        Item(id: "lean_meat", name: "Lean meat", price: 50, kind: .feed(.meat), desc: "For hunters like ruru and kārearea."),
        // Special and key items
        Item(id: "geyser_pebble", name: "Geyser Pebble", price: 1500, kind: .formStone, desc: "A warm pebble from Rotorua. Use it on Kōura to switch between its river and thermal forms."),
        Item(id: "storm_feather", name: "Storm Feather", price: 2000, kind: .evoStone, desc: "A feather that crackles in the wind. Evolves a Whio Duckling."),
        Item(id: "frost_crystal", name: "Frost Crystal", price: 2000, kind: .evoStone, desc: "Never melts. Evolves a Kekeno Pup."),
        Item(id: "paua_shell", name: "Pāua Shell", price: 2000, kind: .evoStone, desc: "Shimmers blue and green. Evolves a Kōtuku Chick."),
        Item(id: "orbit_reader_40", name: "Orbit Reader 40", price: 0, kind: .key, desc: "A slim braille display with 40 refreshable cells and a braille keyboard, a gift from Blind Low Vision NZ on Kamo Road. One like it costs about six thousand dollars new. Use it to read where you are in braille."),
        Item(id: "aurora_shard", name: "Aurora Shard", price: 5000, kind: .formStone, desc: "Glows like the southern lights. Switches a legendary ManaMon between its normal and ascended forms."),
        Item(id: "growth_tonic", name: "Kawakawa Growth Tonic", price: 3000, kind: .levelUp(1), desc: "A bitter-sweet tonic brewed from kawakawa leaves. Raises a ManaMon by one level."),
        Item(id: "big_growth_tonic", name: "Big Growth Tonic", price: 12000, kind: .levelUp(5), desc: "A big bottle of growth tonic. Raises a ManaMon by five levels."),
        Item(id: "ipad_air3", name: "iPad Air", price: 0, kind: .key, desc: "Your iPad Air, third generation, a gift from Charlie. Open it from the game menu."),
        Item(id: "care_kit", name: "Care kit", price: 0, kind: .key, desc: "A water bowl, a soft brush, a bathing tub and a flax ball, for looking after your ManaMon."),
        Item(id: "bus_pass", name: "Coach pass", price: 0, kind: .key, desc: "Lets you take the coach between towns you have visited."),
        Item(id: "ferry_ticket", name: "Ferry pass", price: 0, kind: .key, desc: "Lets you sail across Cook Strait and Foveaux Strait."),
        Item(id: "tour_card", name: "Tour Card", price: 0, kind: .key, desc: "Professor Kingi's Tour Card. Get it stamped by the local guide in Taupō, Waitahanui, Te Puke, Tauranga, Taihape, Mangaweka, Ōpunake, Nelson and Christchurch."),
        Item(id: "flight_pass", name: "Flight pass", price: 0, kind: .key, desc: "Lets you fly to any town you have visited."),
    ]
    public static let byId: [String: Item] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    public static func get(_ id: String) -> Item { byId[id]! }

    public static func foodFor(_ k: FoodKind) -> String {
        all.first { if case .feed(let f) = $0.kind { return f == k }; return false }!.id
    }
}

/// What each kind of shop sells. Clinics sell pods, salves and ManaMon food; dairies sell people food and
/// drinks; cafés sell treats. Evolution items appear in clinic shops as you earn badges.
public enum Shops {
    public static func stock(_ kind: String, badges: Int, town: String = "", cleared: Bool = false) -> [String] {
        switch kind {
        case "dairy":
            return ["pie", "fish_chips", "lp", "water_bottle", "milk", "kumara_chips", "sausage_sizzle", "feijoas", "lolly_cake", "hokey_pokey"]
        case "trading":
            var s = ["nest_pod", "great_pod", "manuka_salve", "spring_water", "berry_mix", "insect_mix", "seed_mix", "fresh_fish", "earthworms"]
            if badges >= 2 { s.append("geyser_pebble") }
            if badges >= 3 { s.append("storm_feather") }
            if badges >= 4 { s.append("paua_shell") }
            if badges >= 5 { s.append("frost_crystal") }
            return s
        case "cafe":
            return ["flat_white", "pavlova", "afghan", "lolly_cake", "water_bottle", "hokey_pokey"]
        default:
            var s = ["nest_pod", "manuka_salve", "spring_water", "nectar_pot", "insect_mix", "berry_mix", "seed_mix", "leafy_greens",
                     "fresh_fish", "earthworms", "krill_pack", "lean_meat"]
            if badges >= 1 { s += ["great_pod", "super_salve", "revive_herb"] }
            if badges >= 2 { s.append("geyser_pebble") }
            if badges >= 3 { s += ["dusk_pod", "storm_feather"] }
            if badges >= 4 { s += ["paua_shell"] }
            if badges >= 5 { s += ["ultra_pod", "max_salve", "frost_crystal"] }
            if cleared && town == "rakiura" { s.append("aurora_shard") }
            return s
        }
    }
}
