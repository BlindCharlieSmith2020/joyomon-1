// SPDX-License-Identifier: GPL-2.0-or-later
// Items: Nest Pods for catching, salves, Kiwi kai for people and food for Joyomon, and key items.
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
    /// Whole-dollar price kept for fictional Joyomon goods and older code.
    public let price: Int
    /// Exact NZ shelf price in cents for real-world goods (Dec 2026 representative prices).
    public let priceCents: Int
    public let kind: ItemKind
    public let desc: String
    public init(id: String, name: String, price: Int, kind: ItemKind, desc: String, cents: Int? = nil) {
        self.id = id; self.name = name; self.price = price; self.kind = kind; self.desc = desc
        self.priceCents = cents ?? price * 100
    }
    public var priceText: String { MoneyText.format(cents: priceCents) }
}

public enum MoneyText {
    public static func format(cents: Int) -> String {
        let sign = cents < 0 ? "-" : ""; let a = abs(cents)
        return "\(sign)$\(a / 100).\(String(format: "%02d", a % 100))"
    }
}

public enum Items {
    public static let baseAll: [Item] = [
        Item(id: "nest_pod", name: "Nest Pod", price: 200, kind: .pod(1), desc: "A soft woven pod a wild Joyomon can rest in. Catches wild Joyomon."),
        Item(id: "great_pod", name: "Great Nest Pod", price: 600, kind: .pod(1.5), desc: "A sturdier pod with a better chance of catching."),
        Item(id: "ultra_pod", name: "Ultra Nest Pod", price: 1200, kind: .pod(2), desc: "The best pod you can buy."),
        Item(id: "dusk_pod", name: "Dusk Pod", price: 1000, kind: .pod(1), desc: "Works very well at night."),
        Item(id: "manuka_salve", name: "Mānuka Salve", price: 200, kind: .heal(25), desc: "Restores 25 health to one Joyomon."),
        Item(id: "super_salve", name: "Super Salve", price: 700, kind: .heal(70), desc: "Restores 70 health."),
        Item(id: "max_salve", name: "Max Salve", price: 2000, kind: .heal(0), desc: "Restores all health."),
        Item(id: "revive_herb", name: "Revival Herb", price: 1500, kind: .revive, desc: "Wakes a fainted Joyomon with half its health."),
        Item(id: "spring_water", name: "Cool Spring Water", price: 250, kind: .cure, desc: "Clears scorched, poisoned, stunned or asleep."),
        // Kai for you
        Item(id: "pie", name: "Mince and cheese pie", price: 6, kind: .meal(hunger: 45, thirst: -5, mood: 8, drink: false), desc: "A hot pie from the dairy warmer.", cents: 661),
        Item(id: "fish_chips", name: "Fish and chips", price: 12, kind: .meal(hunger: 65, thirst: -10, mood: 12, drink: false), desc: "Wrapped in paper, best eaten by the sea.", cents: 1107),
        Item(id: "lp", name: "L and P", price: 4, kind: .meal(hunger: 0, thirst: 40, mood: 8, drink: true), desc: "A fizzy lemon drink, famous since the early 1900s.", cents: 399),
        Item(id: "water_bottle", name: "Bottle of water", price: 2, kind: .meal(hunger: 0, thirst: 55, mood: 2, drink: true), desc: "Cold and plain. Good for you.", cents: 250),
        Item(id: "flat_white", name: "Flat white", price: 5, kind: .meal(hunger: 5, thirst: 25, mood: 10, drink: true), desc: "A smooth coffee with silky milk.", cents: 650),
        Item(id: "pavlova", name: "Slice of pavlova", price: 7, kind: .meal(hunger: 25, thirst: 0, mood: 15, drink: false), desc: "Crisp meringue, cream and kiwifruit.", cents: 750),
        Item(id: "hokey_pokey", name: "Hokey pokey ice cream", price: 5, kind: .meal(hunger: 15, thirst: 5, mood: 15, drink: false), desc: "Vanilla with crunchy honeycomb toffee.", cents: 550),
        Item(id: "kumara_chips", name: "Kūmara chips", price: 6, kind: .meal(hunger: 35, thirst: -5, mood: 8, drink: false), desc: "Sweet potato chips with sour cream.", cents: 650),
        Item(id: "sausage_sizzle", name: "Sausage sizzle", price: 3, kind: .meal(hunger: 30, thirst: -5, mood: 8, drink: false), desc: "A sausage in a slice of bread with tomato sauce.", cents: 350),
        Item(id: "feijoas", name: "Bag of feijoas", price: 4, kind: .meal(hunger: 20, thirst: 10, mood: 8, drink: false), desc: "Fragrant and tangy.", cents: 499),
        Item(id: "lolly_cake", name: "Lolly cake", price: 4, kind: .meal(hunger: 20, thirst: 0, mood: 12, drink: false), desc: "Malt biscuit, coconut and chewy lollies.", cents: 450),
        Item(id: "afghan", name: "Afghan biscuit", price: 3, kind: .meal(hunger: 15, thirst: -3, mood: 10, drink: false), desc: "Chocolate, cornflakes and a walnut on top.", cents: 350),
        Item(id: "milk", name: "Milk, 2 litres", price: 3, kind: .meal(hunger: 10, thirst: 40, mood: 5, drink: true), desc: "Cold milk.", cents: 471),
        // Optislim servings: stock for the kitchen and teleporter, by pack flavour.
        Item(id: "optislim_chocolate_serving", name: "Optislim chocolate serving", price: 4, kind: .key, desc: "One chocolate Optislim serving. Make it in the kitchen, or use the Optislim teleporter and choose who makes it. Michael's may not taste like chocolate at all.", cents: 449),
        Item(id: "optislim_vanilla_serving", name: "Optislim vanilla serving", price: 4, kind: .key, desc: "One vanilla Optislim serving. Make it in the kitchen, or use the Optislim teleporter and choose who makes it. Michael's may not taste like vanilla at all.", cents: 449),
        Item(id: "optislim_strawberry_serving", name: "Optislim strawberry serving", price: 4, kind: .key, desc: "One strawberry Optislim serving. Make it in the kitchen, or use the Optislim teleporter and choose who makes it. Michael's may not taste like strawberry at all.", cents: 449),
        Item(id: "optislim_banana_serving", name: "Optislim banana serving", price: 4, kind: .key, desc: "One banana Optislim serving. Make it in the kitchen, or use the Optislim teleporter and choose who makes it. Michael's may not taste like banana at all.", cents: 449),
        Item(id: "optislim_coffee_serving", name: "Optislim coffee serving", price: 5, kind: .key, desc: "One coffee Optislim serving. Make it in the kitchen, or use the Optislim teleporter and choose who makes it. Michael's may not taste like coffee at all.", cents: 479),
        Item(id: "optislim_caramel_serving", name: "Optislim caramel serving", price: 5, kind: .key, desc: "One caramel Optislim serving. Make it in the kitchen, or use the Optislim teleporter and choose who makes it. Michael's may not taste like caramel at all.", cents: 479),
        // Food for Joyomon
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
        Item(id: "aurora_shard", name: "Aurora Shard", price: 5000, kind: .formStone, desc: "Glows like the southern lights. Switches a legendary Joyomon between its normal and ascended forms."),
        Item(id: "growth_tonic", name: "Kawakawa Growth Tonic", price: 3000, kind: .levelUp(1), desc: "A bitter-sweet tonic brewed from kawakawa leaves. Raises a Joyomon by one level."),
        Item(id: "big_growth_tonic", name: "Big Growth Tonic", price: 12000, kind: .levelUp(5), desc: "A big bottle of growth tonic. Raises a Joyomon by five levels."),
        Item(id: "ipad_air3", name: "iPad Air", price: 0, kind: .key, desc: "Your iPad Air, third generation, a gift from Charlie. Open it from the game menu."),
        Item(id: "iphone_18_pro", name: "iPhone 18 Pro", price: 2549, kind: .key, desc: "Your iPhone 18 Pro from One NZ. Open it from the game menu."),

        // Realistic everyday shopping
        Item(id: "bread_loaf", name: "Loaf of bread", price: 3, kind: .meal(hunger: 25, thirst: 0, mood: 3, drink: false), desc: "Fresh white bread from the dairy.", cents: 429),
        Item(id: "eggs_dozen", name: "Dozen eggs", price: 8, kind: .meal(hunger: 30, thirst: 0, mood: 4, drink: false), desc: "Free-range eggs, handle with care.", cents: 949),
        Item(id: "cheese_block", name: "Block of cheese", price: 11, kind: .meal(hunger: 25, thirst: -3, mood: 5, drink: false), desc: "Tasty cheddar, 500 grams.", cents: 1099),
        Item(id: "baked_beans", name: "Tin of baked beans", price: 2, kind: .meal(hunger: 30, thirst: 5, mood: 4, drink: false), desc: "Beans in tomato sauce. On toast, obviously.", cents: 249),
        Item(id: "weetbix", name: "Box of wheat biscuits", price: 6, kind: .meal(hunger: 35, thirst: -5, mood: 5, drink: false), desc: "Breakfast of champions, with milk and banana.", cents: 649),
        Item(id: "bananas", name: "Bunch of bananas", price: 4, kind: .meal(hunger: 20, thirst: 5, mood: 6, drink: false), desc: "Just ripe, not too spotty.", cents: 499),
        Item(id: "apples_bag", name: "Bag of apples", price: 5, kind: .meal(hunger: 18, thirst: 8, mood: 6, drink: false), desc: "Crisp Hawke's Bay apples.", cents: 599),
        Item(id: "chocolate_bar", name: "Chocolate bar", price: 3, kind: .meal(hunger: 12, thirst: -3, mood: 14, drink: false), desc: "Milk chocolate, breaks into squares.", cents: 349),
        Item(id: "chips_packet", name: "Packet of chips", price: 3, kind: .meal(hunger: 15, thirst: -8, mood: 10, drink: false), desc: "Salt and vinegar, extra tangy.", cents: 329),
        Item(id: "orange_juice", name: "Orange juice", price: 5, kind: .meal(hunger: 5, thirst: 45, mood: 7, drink: true), desc: "No bits, extra cold.", cents: 549),
        Item(id: "tea_box", name: "Box of tea bags", price: 4, kind: .meal(hunger: 0, thirst: 30, mood: 8, drink: true), desc: "Strong gumboot tea.", cents: 449),
        Item(id: "coffee_jar", name: "Jar of instant coffee", price: 9, kind: .meal(hunger: 0, thirst: 25, mood: 10, drink: true), desc: "Eeffoc for home emergencies.", cents: 999),
        Item(id: "toothpaste", name: "Toothpaste", price: 4, kind: .key, desc: "Minty fresh. Your teeth say thanks.", cents: 449),
        Item(id: "shampoo", name: "Shampoo", price: 7, kind: .key, desc: "Smells like kawakawa and rain.", cents: 999),
        Item(id: "soap_bar", name: "Bar of soap", price: 2, kind: .key, desc: "Plain, gentle, gets the mud off.", cents: 249),
        Item(id: "sunscreen", name: "Sunscreen SPF 50", price: 14, kind: .key, desc: "Slip, slop, slap. Aotearoa sun is no joke.", cents: 849),
        Item(id: "plasters", name: "Box of plasters", price: 5, kind: .key, desc: "For blisters from long walks.", cents: 549),
        Item(id: "pain_relief", name: "Pain relief tablets", price: 6, kind: .key, desc: "For headaches. Follow the packet directions.", cents: 399),
        Item(id: "aa_batteries", name: "AA batteries, 8 pack", price: 12, kind: .key, desc: "For torches, remotes and talking gadgets.", cents: 1499),
        Item(id: "usb_cable", name: "USB-C charging cable", price: 19, kind: .key, desc: "Braided, two metres, charges the iPhone and iPad.", cents: 2499),
        Item(id: "phone_case", name: "iPhone 18 Pro case", price: 49, kind: .key, desc: "Clear, grippy, drop-tested. Fits your new phone.", cents: 4999),
        Item(id: "earbuds", name: "Wireless earbuds", price: 129, kind: .key, desc: "For music, audiobooks and VoiceOver in private.", cents: 12900),
        Item(id: "power_bank", name: "Power bank", price: 59, kind: .key, desc: "10,000 milliamp hours. Be ready for anything.", cents: 5999),
        Item(id: "tshirt", name: "T-shirt", price: 25, kind: .key, desc: "Soft cotton, your choice of colour.", cents: 2499),
        Item(id: "gumboots", name: "Gumboots", price: 45, kind: .key, desc: "Essential Whangārei footwear.", cents: 4999),
        Item(id: "rain_jacket", name: "Rain jacket", price: 79, kind: .key, desc: "Waterproof, hood, pockets for pods.", cents: 8999),
        Item(id: "notebook", name: "Notebook and pen", price: 8, kind: .key, desc: "For lists, lyrics and Joyomon notes.", cents: 899),
        Item(id: "birthday_card", name: "Birthday card", price: 6, kind: .key, desc: "Blank inside, kiwi on the front.", cents: 699),
        Item(id: "dog_treats", name: "Dog treats", price: 9, kind: .key, desc: "For Akira, Nala and every heart-thieving dog.", cents: 999),
        Item(id: "flat_white_large", name: "Large flat white", price: 6, kind: .meal(hunger: 5, thirst: 30, mood: 12, drink: true), desc: "Double shot, silky milk.", cents: 720),
        Item(id: "hot_chocolate", name: "Hot chocolate", price: 5, kind: .meal(hunger: 10, thirst: 30, mood: 12, drink: true), desc: "With marshmallows on the side.", cents: 650),
        Item(id: "muffin", name: "Blueberry muffin", price: 5, kind: .meal(hunger: 25, thirst: -3, mood: 10, drink: false), desc: "Warm, bursting with berries.", cents: 550),
        Item(id: "scone", name: "Cheese scone", price: 5, kind: .meal(hunger: 28, thirst: -3, mood: 9, drink: false), desc: "Buttered, café style.", cents: 550),
        Item(id: "sandwich", name: "Club sandwich", price: 9, kind: .meal(hunger: 40, thirst: 0, mood: 8, drink: false), desc: "Chicken, egg and salad, cut in triangles.", cents: 950),
        Item(id: "windows_laptop", name: "Windows laptop", price: 899, kind: .key, desc: "Your Windows 11 laptop from Noel Leeming, set up with Narrator and ready for NVDA. Open it from the game menu.", cents: 89900),
        Item(id: "care_kit", name: "Care kit", price: 0, kind: .key, desc: "A water bowl, a soft brush, a bathing tub and a flax ball, for looking after your Joyomon."),
        Item(id: "bus_pass", name: "Coach pass", price: 0, kind: .key, desc: "Lets you take the coach between towns you have visited."),
        Item(id: "ferry_ticket", name: "Ferry pass", price: 0, kind: .key, desc: "Lets you sail across Cook Strait and Foveaux Strait."),
        Item(id: "tour_card", name: "Tour Card", price: 0, kind: .key, desc: "Professor Kingi's Tour Card. Get it stamped by the local guide in Taupō, Waitahanui, Te Puke, Tauranga, Taihape, Mangaweka, Ōpunake, Nelson and Christchurch."),
        Item(id: "flight_pass", name: "Flight pass", price: 0, kind: .key, desc: "Lets you fly to any town you have visited."),
    ]
    public static var all: [Item] { baseAll + RetailCatalogue.items }
    public static let byId: [String: Item] = Dictionary(uniqueKeysWithValues: (baseAll + RetailCatalogue.items).map { ($0.id, $0) })
    public static func get(_ id: String) -> Item { byId[id]! }

    public static func foodFor(_ k: FoodKind) -> String {
        all.first { if case .feed(let f) = $0.kind { return f == k }; return false }!.id
    }
}

/// What each kind of shop sells. Clinics sell pods, salves and Joyomon food; dairies sell people food and
/// drinks; cafés sell treats. Evolution items appear in clinic shops as you earn badges.
public enum Shops {
    public static func stock(_ kind: String, badges: Int, town: String = "", cleared: Bool = false) -> [String] {
        switch kind {
        case "dairy":
            return ["pie", "fish_chips", "lp", "water_bottle", "milk", "kumara_chips", "sausage_sizzle", "feijoas", "lolly_cake", "hokey_pokey", "bread_loaf", "eggs_dozen", "cheese_block", "baked_beans", "weetbix", "bananas", "apples_bag", "chocolate_bar", "chips_packet", "orange_juice", "tea_box", "coffee_jar", "toothpaste", "shampoo", "soap_bar", "sunscreen", "plasters", "aa_batteries", "notebook", "birthday_card", "dog_treats"]
        case "trading":
            var s = ["nest_pod", "great_pod", "manuka_salve", "spring_water", "berry_mix", "insect_mix", "seed_mix", "fresh_fish", "earthworms", "usb_cable", "phone_case", "earbuds", "power_bank", "tshirt", "gumboots", "rain_jacket", "aa_batteries", "sunscreen", "plasters", "pain_relief", "dog_treats", "notebook"]
            if badges >= 2 { s.append("geyser_pebble") }
            if badges >= 3 { s.append("storm_feather") }
            if badges >= 4 { s.append("paua_shell") }
            if badges >= 5 { s.append("frost_crystal") }
            return s
        case "chemist":
            return RetailCatalogue.chemist.flatMap { $0.products.map { $0.id } }
        case "noel_leeming":
            return RetailCatalogue.noelLeeming.flatMap { $0.products.map { $0.id } }
        case "cafe":
            return ["flat_white", "flat_white_large", "hot_chocolate", "muffin", "scone", "sandwich", "pavlova", "afghan", "lolly_cake", "water_bottle", "hokey_pokey", "coffee_jar", "tea_box"]
        default:
            var s = ["nest_pod", "manuka_salve", "spring_water", "nectar_pot", "insect_mix", "berry_mix", "seed_mix", "leafy_greens", "plasters", "pain_relief", "sunscreen", "soap_bar", "toothpaste",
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
