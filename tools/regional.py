# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1: New Zealand and the Pleasures of Life Itself 1.3.0 regional forms. Every region of the game has three regional forms of Joyomon that
live nowhere else, and a research lab in its main town where a researcher talks about them. Everything here is
original to this game (names of real New Zealand animals and places are used as plain words).

Writes data/regional.json (shared with the Android port) and Core/Sources/ManaCore/RegionalData.swift."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# region id: (main town map, region name, the towns (map town values, and the routes r1-r7) that belong to it, lab name, researcher, assistant)
REGIONS = [
    ('northland', 'whangarei', 'Te Tai Tokerau, Northland', ['whangarei', 'whangarei_city', 'raumanga', 'whau_valley', 'tikipunga', 'r1'],
     'Northland Joyomon Research Lab', 'Professor Rewi Pōtae', 'Ana'),
    ('auckland', 'auckland', 'Tāmaki Makaurau, Auckland', ['auckland', 'manurewa'],
     'Tāmaki Joyomon Research Lab', 'Professor Lily Chen', 'Sefa'),
    ('bay_of_plenty', 'rotorua', 'Te Moana-a-Toi, the Bay of Plenty and Rotorua', ['rotorua', 'tepuke', 'tauranga', 'r2'],
     'Geothermal Joyomon Research Lab', 'Professor Huia Ranginui', 'Josh'),
    ('central_plateau', 'tongariro', 'the Central Plateau', ['tongariro', 'taupo', 'waitahanui', 'taupo_hilltop', 'taihape', 'mangaweka', 'r3'],
     'Plateau Joyomon Research Station', 'Dr Ihaia Moana', 'Grace'),
    ('wellington', 'wellington', 'Te Whanganui-a-Tara, Wellington and the lower North Island', ['wellington', 'bulls', 'opunake', 'r4'],
     'Capital Joyomon Research Lab', 'Professor Talia Brooks', 'Manu'),
    ('kaikoura', 'kaikoura', 'Kaikōura and the top of the South Island', ['kaikoura', 'nelson', 'christchurch', 'r5'],
     'Coastal Joyomon Research Lab', 'Dr Mere Tainui', 'Oliver'),
    ('fiordland', 'fiordland', 'Fiordland', ['fiordland', 'r6'],
     'Fiordland Joyomon Field Station', 'Dr Callum Fraser', 'Ruby'),
    ('rakiura', 'rakiura', 'Rakiura, Stewart Island', ['rakiura', 'r7'],
     'Rakiura Joyomon Field Station', 'Dr Nikau Whaanga', 'Isla'),
]

# region: [(species, form name, types, what the researcher says)]
FORMS = {
    'northland': [
        ('kiwi', 'Northland', ['earth', 'bush'], "Our Northland Kiwi forage among kauri roots. They've swapped the Night type for Bush, and they hum to the trees while they dig."),
        ('pupurangi', 'Kauri', ['critter', 'ancient'], "Kauri Pūpūrangi carry shells patterned like kauri bark. They're Ancient type here: they've been sliding through these forests since before the hills had names."),
        ('tuna', 'Harbour', ['water', 'plain'], "Harbour Tuna live in the Hātea and the harbour mouth. Plain and Water type, and very friendly if you bring them a snack."),
    ],
    'auckland': [
        ('pukeko', 'Maunga', ['plain', 'volcanic'], "Maunga Pūkeko strut about on Auckland's volcanic cones. Their feet are warm from the old lava, so they're part Volcanic type."),
        ('kotare', 'Harbour Bridge', ['sky', 'stone'], "Harbour Bridge Kōtare perch on steel and concrete. Sky and Stone type, and they dive like a dropped spanner."),
        ('weta', 'Garden', ['critter', 'plain'], "Garden Wētā live in Auckland's backyards and wētā motels. Plain and Critter type. Very good at hiding in gumboots."),
    ],
    'bay_of_plenty': [
        ('weka', 'Geothermal', ['plain', 'steam'], "Geothermal Weka warm their eggs beside the steam vents. They're Steam type now, and they smell faintly of eggs themselves."),
        ('korimako', 'Lakeside', ['song', 'water'], "Lakeside Korimako sing across the Rotorua lakes. Song and Water type. Their song carries over the water for kilometres."),
        ('kereru', 'Orchard', ['bush', 'plain'], "Orchard Kererū live among the kiwifruit vines of Te Puke. Bush and Plain type, and very round. Very, very round."),
    ],
    'central_plateau': [
        ('whio', 'Ruapehu', ['water', 'frost'], "Ruapehu Whio ride the snow-melt rivers off the mountain. Water and Frost type, tough as old boots."),
        ('karearea', 'Plateau', ['sky', 'storm'], "Plateau Kārearea hunt in the wild winds over the Desert Road. They've traded Volcanic for Storm type."),
        ('weta', 'Ash', ['critter', 'volcanic'], "Ash Wētā burrow in volcanic pumice. Critter and Volcanic type, and they click like cooling rock."),
    ],
    'wellington': [
        ('piwakawaka', 'Gale', ['sky', 'storm'], "Gale Pīwakawaka are the only fantails that enjoy a Wellington southerly. Sky and Storm type. They fly sideways for fun."),
        ('korora', 'Harbour', ['water', 'storm'], "Harbour Kororā nest under the waterfront and swim through the roughest harbour chop. Water and Storm type."),
        ('kekeno', 'South Coast', ['water', 'stone'], "South Coast Kekeno haul out on the rocks at Pariwhero, Red Rocks,. Water and Stone type, and very good at napping on rocks."),
    ],
    'kaikoura': [
        ('tupoupou', 'Canyon', ['water', 'ancient'], "Canyon Tūpoupou dive into the deep sea canyon off Kaikōura. Water and Ancient type. They sing in very low notes."),
        ('koura', 'Kaikōura', ['water', 'critter'], "Kaikōura Kōura are the town's namesake: Kaikōura means a meal of crayfish. Water and Critter type, and they wave their feelers at you."),
        ('titi', 'Seaward', ['sky', 'frost'], "Seaward Tītī ride the cold winds up from the Southern Ocean. Sky and Frost type."),
    ],
    'fiordland': [
        ('takahe', 'Murchison', ['plain', 'frost'], "Murchison Takahē graze the tussock high in the Murchison Mountains. Plain and Frost type, with extra-thick feathers."),
        ('tawaki', 'Milford', ['water', 'storm'], "Milford Tawaki splash through the waterfalls when it rains, and it always rains. Water and Storm type."),
        ('pupurangi', 'Fiordland', ['critter', 'frost'], "Fiordland Pūpūrangi have frosted shells that sparkle in the mist. Critter and Frost type."),
    ],
    'rakiura': [
        ('kiwi', 'Tokoeka', ['earth', 'water'], "Rakiura Tokoeka Kiwi forage on the beaches in broad daylight. Earth and Water type. They're not shy at all."),
        ('hoiho', 'Rakiura', ['water', 'frost'], "Rakiura Hoiho shuffle up from the cold southern sea. Water and Frost type, with bright yellow eyes."),
        ('titi', 'Moonlit', ['sky', 'night'], "Moonlit Tītī come home to their burrows only after dark. Sky and Night type. You'll hear them before you see them."),
    ],
}

def data():
    regions = []
    for rid, main, name, towns, lab, prof, asst in REGIONS:
        regions.append(dict(id=rid, main=main, name=name, towns=towns, lab=lab, professor=prof, assistant=asst,
                            forms=[dict(species=s, form=f, types=t, text=x) for s, f, t, x in FORMS[rid]]))
    return dict(attribution='Regional forms, labs and researchers are original to Joyomon 1: New Zealand and the Pleasures of Life Itself.', regions=regions)

def write():
    d = data()
    json.dump(d, open(os.path.join(ROOT, 'data/regional.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    out = ['// SPDX-License-Identifier: GPL-2.0-or-later', '// Generated by tools/regional.py from its region list. Do not edit by hand.',
           'enum RegionalData {', '    /// region, species, form name, types', '    static let forms: [(String, String, String, [PType])] = [']
    for r in d['regions']:
        for f in r['forms']:
            out.append(f'        ("{r["id"]}", "{f["species"]}", "{f["form"]}", [' + ', '.join('.' + t for t in f['types']) + ']),')
    out += ['    ]', '    /// region, main town, region name, towns', '    static let regions: [(String, String, String, [String])] = [']
    for r in d['regions']:
        out.append(f'        ("{r["id"]}", "{r["main"]}", "{r["name"]}", [' + ', '.join(f'"{t}"' for t in r['towns']) + ']),')
    out += ['    ]', '}', '']
    open(os.path.join(ROOT, 'Core/Sources/ManaCore/RegionalData.swift'), 'w', encoding='utf-8').write('\n'.join(out))
    return sum(len(r['forms']) for r in d['regions'])

if __name__ == '__main__':
    print(write(), 'regional forms')
