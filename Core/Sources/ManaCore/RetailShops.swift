// SPDX-License-Identifier: GPL-2.0-or-later
// Chemist Warehouse and Noel Leeming in-game catalogues. Representative NZ shelf prices checked
// December 2026. Chemist Warehouse lists thousands of lines online (medicines alone 900+), many
// pharmacist-only or prescription-only, so this is every major department with representative
// products rather than a literal copy of the whole catalogue. Prices change; the game says so.
import Foundation

public struct RetailProduct {
    public let id: String; public let name: String; public let cents: Int
    /// Optislim products add this many flavoured servings to the bag.
    public let servings: Int; public let flavour: String?
    public init(id: String, name: String, cents: Int, servings: Int = 0, flavour: String? = nil) {
        self.id = id; self.name = name; self.cents = cents; self.servings = servings; self.flavour = flavour
    }
    public var priceText: String { MoneyText.format(cents: cents) }
}
public struct RetailCategory { public let name: String; public let products: [RetailProduct] }

public enum RetailCatalogue {
    public static let chemist: [RetailCategory] = [
        RetailCategory(name: "Medicines and first aid", products: [
            RetailProduct(id: "cw_panadol16", name: "Panadol 500mg, 16 tablets", cents: 399),
            RetailProduct(id: "cw_panadol48", name: "Panadol 500mg, 48 tablets", cents: 999),
            RetailProduct(id: "cw_panadol_rapid16", name: "Panadol Rapid, 16 caplets", cents: 599),
            RetailProduct(id: "cw_nurofen24", name: "Nurofen 200mg, 24 caplets", cents: 999),
            RetailProduct(id: "cw_voltaren", name: "Voltaren Emulgel 20g", cents: 899),
            RetailProduct(id: "cw_telfast", name: "Telfast 180mg, 70 tablets", cents: 2999),
            RetailProduct(id: "cw_claratyne", name: "Claratyne hayfever tablets", cents: 2749),
            RetailProduct(id: "cw_gaviscon", name: "Gaviscon Dual Action 600ml", cents: 1919),
            RetailProduct(id: "cw_imodium", name: "Imodium 2mg, 20 capsules", cents: 1749),
            RetailProduct(id: "cw_difflam", name: "Difflam Forte throat spray 15ml", cents: 1349),
            RetailProduct(id: "cw_systane", name: "Systane Ultra eye drops 10ml", cents: 899),
            RetailProduct(id: "cw_bandaid40", name: "Band-Aid Tough Strips, 40 pack", cents: 549),
            RetailProduct(id: "cw_bandaid_waterproof", name: "Band-Aid Waterproof Tough Strips, 20 pack", cents: 399),
            RetailProduct(id: "cw_canesten", name: "Canesten cream 1 percent, 50g", cents: 1199),
            RetailProduct(id: "cw_dermaid", name: "Dermaid 0.5 percent eczema cream 30g", cents: 599),
            RetailProduct(id: "cw_antiseptic", name: "Antiseptic cream 50g", cents: 699),
            RetailProduct(id: "cw_thermometer", name: "Digital thermometer", cents: 1499),
            RetailProduct(id: "cw_hotwater", name: "Hot water bottle", cents: 1299),
        ]),
        RetailCategory(name: "Vitamins and wellness", products: [
            RetailProduct(id: "cw_vitd", name: "Vitamin D3, 60 capsules", cents: 1299),
            RetailProduct(id: "cw_vitc", name: "Vitamin C 1000mg, 60 tablets", cents: 1499),
            RetailProduct(id: "cw_multivit", name: "Multivitamin, 60 tablets", cents: 1999),
            RetailProduct(id: "cw_magnesium", name: "Magnesium, 60 tablets", cents: 1799),
            RetailProduct(id: "cw_omega3", name: "Omega 3 fish oil, 90 capsules", cents: 1899),
            RetailProduct(id: "cw_probiotic", name: "Probiotic, 30 capsules", cents: 2499),
            RetailProduct(id: "cw_melatonin_alt", name: "Sleep support tablets, 30", cents: 1999),
            RetailProduct(id: "cw_electrolytes", name: "Electrolyte drink sachets, 10", cents: 1299),
            RetailProduct(id: "cw_protein", name: "Protein powder 1kg", cents: 4999),
        ]),
        RetailCategory(name: "Optislim", products: [
            RetailProduct(id: "cw_optislim_chocolate_1", name: "Optislim chocolate shake sachet, 1 serving", cents: 449, servings: 1, flavour: "chocolate"),
            RetailProduct(id: "cw_optislim_vanilla_1", name: "Optislim vanilla shake sachet, 1 serving", cents: 449, servings: 1, flavour: "vanilla"),
            RetailProduct(id: "cw_optislim_strawberry_1", name: "Optislim strawberry shake sachet, 1 serving", cents: 449, servings: 1, flavour: "strawberry"),
            RetailProduct(id: "cw_optislim_banana_1", name: "Optislim banana shake sachet, 1 serving", cents: 449, servings: 1, flavour: "banana"),
            RetailProduct(id: "cw_optislim_coffee_1", name: "Optislim coffee shake sachet, 1 serving", cents: 479, servings: 1, flavour: "coffee"),
            RetailProduct(id: "cw_optislim_caramel_1", name: "Optislim caramel shake sachet, 1 serving", cents: 479, servings: 1, flavour: "caramel"),
            RetailProduct(id: "cw_optislim_chocolate_7", name: "Optislim chocolate shake sachets, box of 7 servings", cents: 2499, servings: 7, flavour: "chocolate"),
            RetailProduct(id: "cw_optislim_vanilla_7", name: "Optislim vanilla shake sachets, box of 7 servings", cents: 2499, servings: 7, flavour: "vanilla"),
            RetailProduct(id: "cw_optislim_strawberry_7", name: "Optislim strawberry shake sachets, box of 7 servings", cents: 2499, servings: 7, flavour: "strawberry"),
            RetailProduct(id: "cw_optislim_banana_14", name: "Optislim banana shake sachets, box of 14 servings", cents: 4499, servings: 14, flavour: "banana"),
        ]),
        RetailCategory(name: "Skincare and sun care", products: [
            RetailProduct(id: "cw_sunscreen_neutrogena", name: "Neutrogena Ultra Sheer sunscreen", cents: 849),
            RetailProduct(id: "cw_sunscreen_spray", name: "Neutrogena Beach Defence sunscreen spray", cents: 849),
            RetailProduct(id: "cw_lipbalm_spf", name: "Lip balm SPF 50", cents: 499),
            RetailProduct(id: "cw_moisturiser", name: "Moisturising cream 500ml", cents: 1299),
            RetailProduct(id: "cw_cleanser", name: "Gentle facial cleanser 250ml", cents: 1199),
            RetailProduct(id: "cw_acne", name: "Acne treatment gel 25g", cents: 1499),
            RetailProduct(id: "cw_bepanthen", name: "Bepanthen ointment 100g", cents: 949),
            RetailProduct(id: "cw_sudocrem", name: "Sudocrem 125g", cents: 999),
            RetailProduct(id: "cw_handcream", name: "Hand cream 75ml", cents: 699),
        ]),
        RetailCategory(name: "Hair care", products: [
            RetailProduct(id: "cw_shampoo_ogx", name: "OGX Biotin and Collagen shampoo 385ml", cents: 999),
            RetailProduct(id: "cw_conditioner_ogx", name: "OGX Biotin and Collagen conditioner 385ml", cents: 999),
            RetailProduct(id: "cw_dandruff", name: "Anti-dandruff shampoo 250ml", cents: 1199),
            RetailProduct(id: "cw_hairbrush", name: "Hair brush", cents: 899),
            RetailProduct(id: "cw_hairties", name: "Hair ties, 20 pack", cents: 499),
            RetailProduct(id: "cw_dry_shampoo", name: "Dry shampoo 200ml", cents: 899),
        ]),
        RetailCategory(name: "Oral care", products: [
            RetailProduct(id: "cw_toothpaste_redseal", name: "Red Seal toothpaste", cents: 449),
            RetailProduct(id: "cw_toothpaste_sensodyne", name: "Sensodyne toothpaste", cents: 1049),
            RetailProduct(id: "cw_toothbrush", name: "Soft toothbrush, 2 pack", cents: 599),
            RetailProduct(id: "cw_electric_toothbrush", name: "Electric toothbrush", cents: 4999),
            RetailProduct(id: "cw_mouthwash", name: "Mouthwash 500ml", cents: 799),
            RetailProduct(id: "cw_floss", name: "Dental floss 50m", cents: 449),
            RetailProduct(id: "cw_denture", name: "Denture cleanser tablets", cents: 549),
        ]),
        RetailCategory(name: "Personal care", products: [
            RetailProduct(id: "cw_deodorant", name: "Deodorant 150ml", cents: 699),
            RetailProduct(id: "cw_bodywash", name: "Body wash 500ml", cents: 799),
            RetailProduct(id: "cw_soap", name: "Soap, 4 pack", cents: 599),
            RetailProduct(id: "cw_shaving_cream", name: "Shaving cream 200ml", cents: 699),
            RetailProduct(id: "cw_razors", name: "Disposable razors, 4 pack", cents: 899),
            RetailProduct(id: "cw_tissues", name: "Tissues, 3 pack", cents: 599),
            RetailProduct(id: "cw_toilet_paper", name: "Toilet paper, 12 pack", cents: 899),
            RetailProduct(id: "cw_hand_sanitiser", name: "Hand sanitiser 500ml", cents: 799),
            RetailProduct(id: "cw_cotton_balls", name: "Cotton balls, 100 pack", cents: 399),
            RetailProduct(id: "cw_earbuds_cotton", name: "Cotton buds, 200 pack", cents: 349),
        ]),
        RetailCategory(name: "Baby and family", products: [
            RetailProduct(id: "cw_nappies", name: "Nappies, 36 pack", cents: 1899),
            RetailProduct(id: "cw_baby_wipes", name: "Baby wipes, 72 pack", cents: 699),
            RetailProduct(id: "cw_formula", name: "Follow-on formula 900g", cents: 2469),
            RetailProduct(id: "cw_baby_food", name: "Baby food pouch", cents: 249),
            RetailProduct(id: "cw_nappy_cream", name: "Nappy rash cream 100g", cents: 999),
            RetailProduct(id: "cw_pads", name: "Sanitary pads, 20 pack", cents: 693),
            RetailProduct(id: "cw_tampons", name: "Tampons, 32 pack", cents: 899),
            RetailProduct(id: "cw_continence", name: "Continence pads, 20 pack", cents: 2131),
        ]),
        RetailCategory(name: "Beauty and fragrance", products: [
            RetailProduct(id: "cw_foundation", name: "Foundation", cents: 1999),
            RetailProduct(id: "cw_mascara", name: "Mascara", cents: 1499),
            RetailProduct(id: "cw_lipstick", name: "Lipstick", cents: 1299),
            RetailProduct(id: "cw_nail_polish", name: "Nail polish", cents: 899),
            RetailProduct(id: "cw_perfume", name: "Perfume 50ml", cents: 5999),
            RetailProduct(id: "cw_aftershave", name: "Aftershave balm 100ml", cents: 1499),
            RetailProduct(id: "cw_makeup_remover", name: "Makeup remover wipes, 25 pack", cents: 699),
        ]),
        RetailCategory(name: "Household and health devices", products: [
            RetailProduct(id: "cw_batteries_aa", name: "AA batteries, 8 pack", cents: 1299),
            RetailProduct(id: "cw_blood_pressure", name: "Blood pressure monitor", cents: 7999),
            RetailProduct(id: "cw_scales", name: "Bathroom scales", cents: 3499),
            RetailProduct(id: "cw_heat_pack", name: "Microwave heat pack", cents: 1999),
            RetailProduct(id: "cw_ice_pack", name: "Reusable ice pack", cents: 999),
            RetailProduct(id: "cw_face_masks", name: "Face masks, 50 pack", cents: 1499),
            RetailProduct(id: "cw_gloves", name: "Disposable gloves, 100 pack", cents: 1299),
            RetailProduct(id: "cw_insect_repellent", name: "Insect repellent 150ml", cents: 1199),
        ]),
    ]
    public static let noelLeeming: [RetailCategory] = [
        RetailCategory(name: "Windows laptops", products: [
            RetailProduct(id: "nl_lenovo_slim3i_n150", name: "Lenovo IdeaPad Slim 3i 14 inch, Intel N150, 8GB RAM, 128GB, Windows 11", cents: 59800),
            RetailProduct(id: "nl_lenovo_slim3i_core3", name: "Lenovo IdeaPad Slim 3i 14 inch, Intel Core 3, 8GB RAM, 256GB SSD, Windows 11", cents: 74900),
            RetailProduct(id: "nl_dell15", name: "Dell 15 laptop, Ryzen 5, 8GB RAM, 512GB SSD, Windows 11", cents: 89900),
            RetailProduct(id: "nl_acer_aspire_lite", name: "Acer Aspire Lite 15.6 inch, Ryzen 5, 8GB RAM, 512GB SSD, Windows 11", cents: 88700),
            RetailProduct(id: "nl_hp_ryzen7", name: "HP 15.6 inch laptop, Ryzen 7, 8GB RAM, 256GB SSD, Windows 11", cents: 179900),
            RetailProduct(id: "nl_lenovo_slim3_16gb", name: "Lenovo IdeaPad Slim 3 15.6 inch, Ryzen 5, 16GB RAM, 512GB SSD, Windows 11", cents: 179900),
            RetailProduct(id: "nl_acer_aspire_go", name: "Acer Aspire Go 14 inch, Intel Core 7, 16GB RAM, 512GB SSD, Windows 11", cents: 229900),
            RetailProduct(id: "nl_hp_omnibook", name: "HP OmniBook 5 14 inch, Intel Core 5, 16GB RAM, 512GB SSD, Windows 11", cents: 219800),
            RetailProduct(id: "nl_surface", name: "Microsoft Surface Laptop 13.8 inch, Snapdragon X2 Elite, 16GB RAM, 512GB SSD, Windows 11", cents: 229800),
            RetailProduct(id: "nl_asus_vivobook", name: "ASUS Vivobook 16 inch, Intel Core Ultra 5, 16GB RAM, 512GB SSD, Windows 11", cents: 262900),
            RetailProduct(id: "nl_lenovo_yoga", name: "Lenovo Yoga 7i 2-in-1 14 inch, Intel Core Ultra 7, 32GB RAM, 1TB SSD, Windows 11", cents: 409900),
            RetailProduct(id: "nl_lenovo_loq", name: "Lenovo LOQ gaming laptop, Ryzen 7, 16GB RAM, 512GB SSD, RTX 5050, Windows 11", cents: 211797),
        ]),
        RetailCategory(name: "Laptop accessories and tech", products: [
            RetailProduct(id: "nl_mouse", name: "Wireless mouse", cents: 4999),
            RetailProduct(id: "nl_keyboard", name: "Wireless keyboard", cents: 7999),
            RetailProduct(id: "nl_laptop_bag", name: "15.6 inch laptop bag", cents: 6999),
            RetailProduct(id: "nl_usb_drive", name: "USB flash drive 128GB", cents: 2999),
            RetailProduct(id: "nl_ssd", name: "Portable SSD 1TB", cents: 14999),
            RetailProduct(id: "nl_headphones", name: "Noise-cancelling headphones", cents: 29999),
            RetailProduct(id: "nl_earbuds", name: "Wireless earbuds", cents: 12999),
            RetailProduct(id: "nl_charger", name: "USB-C laptop charger 65W", cents: 8999),
            RetailProduct(id: "nl_hdmi", name: "HDMI cable 2m", cents: 2999),
            RetailProduct(id: "nl_webcam", name: "1080p webcam", cents: 9999),
            RetailProduct(id: "nl_printer", name: "Inkjet printer", cents: 12999),
            RetailProduct(id: "nl_office", name: "Microsoft 365 Personal, 1 year", cents: 17999),
        ]),
    ]
    public static var items: [Item] {
        (chemist + noelLeeming).flatMap { $0.products }.map {
            Item(id: $0.id, name: $0.name, price: $0.cents / 100, kind: .key,
                 desc: $0.servings > 0
                    ? "Adds \($0.servings) \($0.flavour ?? "") Optislim \($0.servings == 1 ? "serving" : "servings") to your bag for the kitchen or Optislim teleporter. Representative New Zealand price, December 2026: \($0.priceText). Real shelf prices change."
                    : "Bought in Joyomon. Representative New Zealand price, December 2026: \($0.priceText). Real shelf prices change.", cents: $0.cents)
        }
    }
    public static func product(_ id: String) -> RetailProduct? {
        (chemist + noelLeeming).flatMap { $0.products }.first { $0.id == id }
    }
}

extension GameApp {
    public func openChemistWarehouse() { openRetail(title: "Chemist Warehouse", categories: RetailCatalogue.chemist,
        intro: "Kia ora, welcome to Chemist Warehouse. Every department is here: medicines and first aid, vitamins, Optislim, skincare and sun care, hair, oral care, personal care, baby and family, beauty, and household and health devices. The Optislim teleporter is here too: choose who makes your shake. You have \(optislimStockText). Prices are representative New Zealand shelf prices from December 2026 and real prices change. Prescription and pharmacist-only medicines need the pharmacist, so they are not sold off the shelf here. You have \(d.moneyText).") }
    public func openNoelLeeming() { openRetail(title: "Noel Leeming", categories: RetailCatalogue.noelLeeming,
        intro: "Kia ora, welcome to Noel Leeming. Windows laptops from Lenovo, Dell, Acer, HP, ASUS and Microsoft Surface, plus accessories. Prices are representative New Zealand prices from December 2026. You have \(d.moneyText) plus \(MoneyText.format(cents: d.savings * 100)) in savings. A laptop is set up with Narrator, and NVDA can be installed.") }

    func openRetail(title: String, categories: [RetailCategory], intro: String) {
        sfx("shop_bell"); ambience("amb_shop")
        let kind = title == "Chemist Warehouse" ? "chemist" : "noel_leeming"
        var leading = [MenuItem("Services at \(title), book or go now", { [unowned self] in self.openServicesForShop(kind) })]
        if title == "Chemist Warehouse" {
            leading.append(MenuItem(label: { [unowned self] in "Optislim teleporter, choose who makes it. You have \(self.optislimStockText)." },
                                    { [unowned self] in self.openOptislimTeleporter(source: "chemist") }))
        }
        let items = leading + categories.map { cat in
            MenuItem(label: { "\(cat.name), \(cat.products.count) products" }, { [unowned self] in self.openRetailCategory(title: title, cat: cat) })
        } + [MenuItem("Leave \(title)", { [unowned self] in self.popQuiet(); self.sfx("door_close"); self.enterMapAudio(); self.say("Thanks for shopping at \(title). Ka kite!", true); self.resumeQuiet() })]
        let m = menu(title, items, intro: intro)
        m.onBack = { [unowned self] in self.popQuiet(); self.sfx("door_close"); self.enterMapAudio(); self.resumeQuiet() }
        push(m)
    }

    func openRetailCategory(title: String, cat: RetailCategory) {
        let m = MenuScreen(self, "\(title), \(cat.name)", [], intro: "Enter buys one. You have \(d.moneyText).")
        m.builder = { [unowned self] in cat.products.map { p in
            MenuItem(label: { [unowned self] in p.servings > 0
                ? "\(p.name), \(p.priceText). Adds \(p.servings) \(p.flavour ?? "") servings. You have \(self.optislimStockText)."
                : "\(p.name), \(p.priceText). You have \(self.d.count(p.id))." }, { [unowned self] in
                // Laptops can use savings too; everyday goods use everyday money.
                let isLaptop = p.id.hasPrefix("nl_") && cat.name == "Windows laptops"
                let available = self.d.totalMoneyCents + (isLaptop ? self.d.savings * 100 : 0)
                guard available >= p.cents else { self.sfx("menu_edge"); self.say("You can't afford that yet. It is \(p.priceText) and you have \(MoneyText.format(cents: available)) available. Trainer battles earn prize money.", true); return }
                let everydayPart = min(p.cents, self.d.totalMoneyCents)
                guard self.d.spendCents(everydayPart) else { return }
                let remainderCents = p.cents - everydayPart
                if remainderCents > 0 { self.d.savings -= remainderCents / 100 }
                if p.servings > 0, let flavour = p.flavour {
                    self.d.add(Optislim.servingID(flavour: flavour), p.servings)
                } else {
                    self.d.add(p.id, 1)
                }
                if isLaptop {
                    self.d.add("windows_laptop", 1); self.d.laptopModel = p.name
                    self.sfx("shop_till"); self.sfx("shop_bag", vol: 0.7)
                    self.say("Sold! Your \(p.name) is in a Noel Leeming bag with its charger. At home it starts Windows 11 setup: language, region, Wi-Fi, Microsoft account, then Narrator on with Control Windows Enter, and NVDA installed for everyday use. Open it from the game menu. You have \(self.d.moneyText) left in everyday money.", true)
                } else {
                    self.sfx("shop_till"); self.sfx("shop_bag", vol: 0.7)
                    self.say(p.servings > 0
                        ? "Bought \(p.name) for \(p.priceText). Added \(p.servings) \(p.flavour ?? "") Optislim \(p.servings == 1 ? "serving" : "servings") to your bag. You now have \(self.optislimStockText). Money left: \(self.d.moneyText)."
                        : "Bought \(p.name) for \(p.priceText). You have \(self.d.moneyText) left.", true)
                }
                self.save()
            }, info: { Items.get(p.id).desc })
        } }
        push(m)
    }

    public func openWindowsLaptop() { windowsLaptop() }
}
