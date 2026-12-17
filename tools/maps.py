# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1: New Zealand and the Pleasures of Life Itself map grids. Run to check every map and write Core/Sources/ManaCore/MapData.swift.

Tiles: # wall, T trees, ^ rock, ~ deep water, g geyser, f waterfall, S sign, D door, E exit,
, grass, " tall grass, : gravel path, = sand, _ boardwalk, t tile, m carpet, * snow, o mud, w shallow water,
r road, . the map's own ground. Fixtures: L toilet, H shower, K basin, B bed, F kitchen/fridge, C clinic counter,
$ shop counter, Q cafe counter, P storage, W wardrobe, A table. Digits are people.
"""
import glob, json, os, sys
from collections import deque

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOLID = set('#T^~gfSLHKBFC$QPWAhYGORJZU0123456789')

def town(border, decor, ground, north, south):
    raw = [
        "BBBBBBBBBBNBBBBBBBBBBB",
        "B..###....:....###.XXB",
        "B..#D#..S.:....#D#.XXB",
        "B...:.....:.....:..XXB",
        "B::::::::::::::::::XXB",
        "B.1.......:......2.XXB",
        "B..###....:....###.XXB",
        "B..#D#..3.:....#D#.XXB",
        "B...:.....:.....:..XXB",
        "B::::::::::::::::::XXB",
        "B.S.......:......4.XXB",
        "BBBBBBBBBBVBBBBBBBBBBB",
    ]
    m = {'B': border, 'X': decor, 'N': 'E' if north else border, 'V': 'E' if south else border, '.': ground}
    return [''.join(m.get(c, c) for c in r) for r in raw]

CLINIC = [
    "#############",
    "#LKH#..C.P.B#",
    "#ttt#......B#",
    "##t##...1...#",
    "#.....Q.....#",
    "#.A.......A.#",
    "######E######",
]
DAIRY = [
    "#########",
    "#F.$$$.F#",
    "#.......#",
    "#...1...#",
    "#.......#",
    "####E####",
]
CAFE = [
    "###########",
    "#LK#..QQ..#",
    "#tt#......#",
    "##t#.A..A.#",
    "#....1....#",
    "#.A.....A.#",
    "#####E#####",
]
GYM = [
    "###########",
    "#....1....#",
    "#.........#",
    "#..2...3..#",
    "#.........#",
    "#....4....#",
    "#.........#",
    "#####E#####",
]

MAPS = {}
MAPS['whangarei'] = [
    'TTTTTTTTTTTTTTTTTTTTTT',
    'T,,###,,,,,,,,###,,ffT',
    'T,,#D#,,,S,,,,#D#,,~~T',
    'T,,,:,,,,,,,,,,:,,,w~T',
    'T::::::::::::::::::w~T',
    'T,,1:,,,,,,,,,,:,,,w~T',
    'T,###,,###,,,,###,,,,T',
    'T,#D#,,#D#,,2,#D#,,,,T',
    'T,,:,,,,:,,,,,,:,,,,,T',
    'T::::::::::::::::::::T',
    'T,,,,,,,,,:,,,,,"""",T',
    'T,,S,,,,,,:,,,,,"""",T',
    'TTTTTTTTTTETTTTTTTTETT',
]
MAPS['whangarei_home'] = [
    '############',
    '#B.W#LKH#F.#',
    '#...#ttt#..#',
    '##.###t##.2#',
    '#..........#',
    '#.1....A...#',
    '#####E######',
]
MAPS['whangarei_lab'] = [
    '#############',
    '#P...AAA...P#',
    '#...........#',
    '#.....1.....#',
    '#...........#',
    '#..2........#',
    '######E######',
]

TOWNS = {
    # id: border, decor, ground, north, south
    'auckland': ('#', '~', 'r', True, True),
    'rotorua': ('T', 'g', ',', True, True),
    'tongariro': ('^', '^', '*', True, True),
    'wellington': ('#', '~', 'r', True, False),
    'kaikoura': ('^', '~', '=', False, True),
    'fiordland': ('T', '~', ',', True, True),
    'rakiura': ('T', '=', ',', False, True),
}
for t, a in TOWNS.items():
    MAPS[t] = town(*a)
for t in ['whangarei'] + list(TOWNS):
    MAPS[t + '_clinic'] = CLINIC
    MAPS[t + '_dairy'] = DAIRY
    MAPS[t + '_gym'] = GYM
    if t != 'whangarei':
        MAPS[t + '_cafe'] = CAFE

# Routes. North exit first, south exit last.
MAPS['r1'] = [
    'TTTTTTTTTTTTETTTTTTTTTTTTT',
    'T,,,,,,,,,,,:,,,,"""""",,T',
    'T,""""",,,,,:,,,,"""""",,T',
    'T,""""",,1,,:,,,,,,,,,,S,T',
    'T,,,,,,,,,,,::::::::,,,,,T',
    'TTTTT,,,,,,,,,,,,,,:,TTTTT',
    'T""""",,,,,,2,,,,,,:,,,,,T',
    'T""""",,::::::::::::,,,,,T',
    'T,,,,,,,:,,,,,,,,,,,,""",T',
    'T,,3,,,,:,,,,,TTT,,,,""",T',
    'T,,,,,,,::::,,TTT,,,,,,,,T',
    'TTTTTTTTTTTETTTTTTTTTTTTTT',
]
MAPS['r2'] = [
    'TTTTTTTTTTETTTTTTTTTTTTTTT',
    'T,,,,,,,,,:,,,,,,,,~~~~~~T',
    'T,"""",,,,:,,,,,,,,wwww~~T',
    'T,"""",,1,:,,,,,,,,wwww~~T',
    'T,,,,,,,,,::::::,,,,ww~~~T',
    'T,,,S,,,,,,,,,,:,,,,,w~~~T',
    'T"""",,,,,2,,,,:,,,,,,~~~T',
    'T"""",,::::::::::,,,,,,~~T',
    'T,,,,,,:,,,,,,,,,,3,,,,,~T',
    'T,,"""":,,,,"""""",,,,,,,T',
    'T,,"""":,,,,"""""",,,,,,,T',
    'TTTTTTTETTTTTTTTTTTTTTTTTT',
]
MAPS['r3'] = [
    'TTTTTTTTTTTTETTTTTTTTTTTTT',
    'T,,,gg,,,,,:,,,,,,,""""",T',
    'T,,,gg,,,,,:,,1,,,,""""",T',
    'T"""",,,,,,::::::,,,,,,,,T',
    'T"""",,oooo,,,,,:,,,,S,,,T',
    'T,,,,,,oooo,,,,,:,,,,,,,,T',
    'T,2,,,,,,,,,,,,,::::::,,,T',
    'T,,,,,,,,,""""""""",:,,,,T',
    'T,,,,,,,,,"""""""""":,3,,T',
    'T,,gg,,,,,,,,,,,,,,,:,,,,T',
    'T,,gg,,,,,,,,,,,,,,,:,,,,T',
    'TTTTTTTTTTTTTTTTTTTTTETTTT',
]
MAPS['r4'] = [
    '^^^^^^^^^^^^E^^^^^^^^^^^^^',
    '^*****,,,,,:,,,,,,""""",=~',
    '^*""**,,,1,:,,,,,,""""",=~',
    '^*""**,,,,,::::::,,,,,,,=~',
    '^,,,,,,,,,,,,,,,:,,,S,,,=~',
    '^,2,,,,,,,,,,,,,:,,,,,,,=~',
    '^,,,,,"""""",,,,:::::,,,=~',
    '^,,,,,"""""",,,,,,,,:,,3=~',
    '^,,,,,,,,,,,,,""""",:,,,=~',
    '^,,,,,,,,,,,,,""""",:,,,=~',
    '^,,,,,,,,,,,,,,,,,,,:,,,=~',
    '^^^^^^^^^^^^^^^^^^^^^E^^^^',
]
MAPS['r5'] = [
    '^^^^^^^^^^^^E^^^^^^^^^^^^^',
    '~=,,,,,,,,,,:,,,,"""""",,^',
    '~=,"""",,,,,:,1,,"""""",,^',
    '~=,"""",,,,,::::::,,,,,,,^',
    '~=,,,,,,,,,,,,,,,:,,S,,,,^',
    '~=,,2,,,,,,,,,,,,:,,,,,,,^',
    '~=,,,,,,,""""""",::::,,,,^',
    '~=,,,,,,,""""""",,,,:,3,,^',
    '~=,,,,***,,,,,,,,,,,:,,,,^',
    '~=,,,,***,,""""",,,,:,,,,^',
    '~=,,,,,,,,,""""",,,,:,,,,^',
    '^^^^^^^^^^^^^^^^^^^^E^^^^^',
]
MAPS['r6'] = [
    'TTTTTTTTTTTTETTTTTTTTTTTTT',
    'T,,,,,,,,,,,:,,,,""""",,fT',
    'T,"""",,,,,,:,,1,""""",,~T',
    'T,"""",,,,,,:::::,,,,,,,~T',
    'T,,,,,,S,,,,,,,,:,,,,,,,~T',
    'T^^^^^^,,,,,,2,,:,,,,^^^^T',
    'T******,,,,,,,,,:::,,****T',
    'T*""""*,,,,,,,,,,,:,,*""*T',
    'T*""""*,,3,,,,,,,,:,,*""*T',
    'T******,,,,,,,,,,,:,,****T',
    'T^^^^^^^^^,,9,,,,,:,^^^^^T',
    'TTTTTTTTTTTTTTTTTTTTTTTTTT',
]
MAPS['r7'] = [
    'TTTTTTTTTTTTETTTTTTTTTTTTT',
    '=,,,,,,,,,,,:,,,,""""",,,T',
    '=,"""",,,,,,:,,1,""""",,,T',
    '=,"""",,,,,,:::::,,,,,,,,T',
    '=,,,,,,S,,,,,,,,:,,,,,,,,T',
    '=,,,,,,,,,,,,2,,:,,,,,,,,T',
    '=,,,""""",,,,,,,:::,,,,,,T',
    '=,,,""""",,,,,,,,,:,,3,,,T',
    '=,,,,,,,,,,,,,,,,,:,,,,,,T',
    '=TTTTTTT,,,,4,,,,,:,,""",T',
    'TTTTTTTTT,,,,,,9,,:,,""",T',
    'TTTTTTTTTTTTTTTTTTTTTTTTTT',
]


# Street towns and other maps kept as portable JSON (shared with the Android port).
TOWN_JSON = {}
for path in sorted(glob.glob(os.path.join(ROOT, 'data/towns/*.json'))):
    o = json.load(open(path, encoding='utf-8'))
    TOWN_JSON[o['id']] = o
    MAPS[o['id']] = o['rows']

# Interiors behind the street towns' doors.
for t in ['whangarei_city', 'taupo', 'waitahanui', 'taihape', 'mangaweka', 'opunake', 'tepuke', 'tauranga', 'nelson', 'christchurch']:
    MAPS[t + '_clinic'] = CLINIC
    MAPS[t + '_dairy'] = DAIRY
    MAPS[t + '_cafe'] = CAFE
for t in ['tauranga', 'christchurch']:
    MAPS[t + '_gym'] = GYM

# 1.2.0: health services and Whau Valley.
MAPS['whangarei_city_nurses'] = [   # district nurses (east) and the sleep clinic's bedrooms (west), Commerce Street
    "###############",
    "#B.B.#..C..LK.#",
    "#....#........#",
    "#.2.......1.3.#",
    "#....#........#",
    "#A...#....A...#",
    "#######E#######",
]
MAPS['whau_valley_urology'] = [     # the urology centre, Percy Street
    "#############",
    "#LK#..C..A..#",
    "#tt#........#",
    "##.#..1...2.#",
    "#...........#",
    "#.A.....3...#",
    "######E######",
]
MAPS['whau_valley_dairy'] = DAIRY

# 1.3.0: the new street towns' clinics, dairies and cafés (Bulls and Manurewa are coach stops).
for t in ['bulls', 'manurewa']:
    MAPS[t + '_clinic'] = CLINIC
    MAPS[t + '_dairy'] = DAIRY
    MAPS[t + '_cafe'] = CAFE

# 1.3.0: every shop and building (tools/buildings.py writes data/interiors/*.json). The story towns get a Kingdom Hall
# square on the street (tools/specials.py STORY_KH) where OpenStreetMap lists a hall near the real town.
INTERIORS = {}
for path in sorted(glob.glob(os.path.join(ROOT, 'data/interiors/*.json'))):
    INTERIORS[os.path.basename(path)[:-5]] = json.load(open(path, encoding='utf-8'))
for e in [e for f in INTERIORS.values() if f.get('town') in ('story', 'attractions') for e in f.get('entrances', [])]:
    rows = [list(r) for r in MAPS[e['map']]]
    assert rows[e['y']][e['x']] not in SOLID and rows[e['y']][e['x']] not in 'DE:Y' and not rows[e['y']][e['x']].isdigit(), (e, rows[e['y']][e['x']])
    rows[e['y']][e['x']] = 'Y'
    MAPS[e['map']] = [''.join(r) for r in rows]


def check_interiors():
    ok = True
    ids = set(MAPS)
    for f in INTERIORS.values():
        for m in f['maps']:
            if m['id'] in ids: print('duplicate map id', m['id']); ok = False
            ids.add(m['id'])
    for f in INTERIORS.values():
        for m in f['maps']:
            doors = [(x, y) for y, r in enumerate(m['rows']) for x, c in enumerate(r) if c in 'DE']
            if len(doors) != len(m['warps']): print(m['id'], 'has', len(doors), 'doors but', len(m['warps']), 'warps'); ok = False
            for w in m['warps']:
                if w['to'] not in ids: print(m['id'], 'warps to unknown', w['to']); ok = False
            digits = {c for r in m['rows'] for c in r if c.isdigit()}
            if digits != set(m.get('npcs', {})): print(m['id'], 'people', digits, 'vs', set(m.get('npcs', {}))); ok = False
        for e in f['entrances']:
            rows = MAPS.get(e['map'])
            if rows is None: print('entrance on unknown map', e); ok = False; continue
            if rows[e['y']][e['x']] != 'Y': print('entrance is not a building square', e); ok = False
            fx, fy = e['front']
            if abs(fx - e['x']) + abs(fy - e['y']) != 1 or rows[fy][fx] in SOLID or rows[fy][fx] in 'DE': print('bad front square', e, rows[fy][fx]); ok = False
            if e['to'] not in ids: print('entrance to unknown map', e); ok = False
    return ok


def check():
    ok = True
    for mid, rows in MAPS.items():
        w = len(rows[0])
        for i, r in enumerate(rows):
            if len(r) != w:
                print(f'{mid}: row {i} is {len(r)} wide, expected {w}: {r}')
                ok = False
        if not ok:
            continue
        H = len(rows)
        def t(x, y):
            return rows[y][x] if 0 <= y < H and 0 <= x < w else '#'
        warps = [(x, y) for y in range(H) for x in range(w) if rows[y][x] in 'DE']
        if not warps:
            print(mid, 'has no doors'); ok = False; continue
        seen = {warps[0]}
        q = deque([warps[0]])
        while q:
            x, y = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (x + dx, y + dy)
                if n in seen or t(*n) in SOLID:
                    continue
                seen.add(n); q.append(n)
        for wp in warps:
            if wp not in seen:
                print(mid, 'door not reachable', wp); ok = False
        for y in range(H):
            for x in range(w):
                c = rows[y][x]
                if c in SOLID and c not in '#T^~gfh':
                    if not any((x + dx, y + dy) in seen for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                        print(mid, f'{c} at {x},{y} cannot be reached'); ok = False
    return ok


def write_interiors():
    """Each interiors file is copied (minified) into the ManaCore package as a bundled resource
    (Core/Sources/ManaCore/InteriorFiles, declared in Package.swift) and read when the world is built.
    Embedding them as Swift string literals made the compiler run out of memory."""
    d = os.path.join(ROOT, 'Core/Sources/ManaCore/InteriorFiles')
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        if f.endswith('.json'): os.remove(os.path.join(d, f))
    for k in sorted(INTERIORS):
        with open(os.path.join(d, k + '.json'), 'w', encoding='utf-8') as f:
            json.dump(INTERIORS[k], f, ensure_ascii=False, separators=(',', ':'))
    old = os.path.join(ROOT, 'Core/Sources/ManaCore/InteriorData.swift')
    if os.path.exists(old): os.remove(old)


def write():
    out = ['// SPDX-License-Identifier: GPL-2.0-or-later',
           '// Generated by tools/maps.py. Do not edit by hand.',
           'enum MapData {', '    static let rows: [String: [String]] = [']
    for mid in sorted(MAPS):
        out.append(f'        "{mid}": [')
        for r in MAPS[mid]:
            out.append('            #"' + r + '"#,')
        out.append('        ],')
    out += ['    ]', '}', '']
    with open(os.path.join(ROOT, 'Core/Sources/ManaCore/MapData.swift'), 'w') as f:
        f.write('\n'.join(out))


def q(v):
    return json.dumps(v, ensure_ascii=False)


def write_streets():
    out = ['// SPDX-License-Identifier: GPL-2.0-or-later',
           '// Generated by tools/maps.py from data/towns/*.json. Do not edit by hand.',
           '// Street names and layouts: (c) OpenStreetMap contributors, ODbL 1.0.',
           '// Each town is its own declaration so the type checker never sees one giant literal.',
           'enum StreetData {']
    for tid in sorted(TOWN_JSON):
        o = TOWN_JSON[tid]
        # every door in the JSON must be a D or E square, in reading order
        doors = [(x, y) for y, r in enumerate(o['rows']) for x, c in enumerate(r) if c in 'DE']
        assert doors == [(d['x'], d['y']) for d in o['doors']], (tid, doors, o['doors'])
        out.append(f'    static func town_{tid}() -> StreetTown {{')
        out.append(f'        let streetRows: [String] = [' + ', '.join('#"' + r + '"#' for r in o['streetRows']) + ']')
        out.append(f'        let corners: [[Int]] = [' + ', '.join(f'[{a}, {b}, {c}, {d}]' for a, b, c, d in o['corners']) + ']')
        out.append(f'        let places: [StreetPlace] = [' + ', '.join(f'StreetPlace({p["x"]}, {p["y"]}, {q(p["name"])}, {q(p["what"])}' + (', walk: true' if p.get('walk') else '') + ')' for p in o['places']) + ']')
        out.append(f'        let doors: [StreetDoor] = [' + ', '.join(f'StreetDoor({d["x"]}, {d["y"]}, {q(d["to"])}, {q(d["name"])})' for d in o['doors']) + ']')
        out.append(f'        let notes: [StreetNote] = [' + ', '.join(f'StreetNote({n["x"]}, {n["y"]}, {q(n["text"])}, {q(n["sound"])}, {q(n["haptic"])})' for n in o['notes']) + ']')
        out.append(f'        return StreetTown(id: {q(tid)}, name: {q(o["name"])}, metres: {o["metresPerSquare"]},')
        out.append('            streets: [' + ', '.join(q(n) for n in o['streets']) + '], roadKinds: [' + ', '.join(q(n) for n in o.get('roadKinds', [])) + '],')
        out.append('            streetRows: streetRows, corners: corners, places: places, doors: doors, notes: notes)')
        out.append('    }')
    out.append('    static let towns: [String: StreetTown] = {')
    out.append('        var t: [String: StreetTown] = [:]')
    for tid in sorted(TOWN_JSON):
        out.append(f'        t[{q(tid)}] = town_{tid}()')
    out += ['        return t', '    }()', '}', '']
    with open(os.path.join(ROOT, 'Core/Sources/ManaCore/StreetData.swift'), 'w') as f:
        f.write('\n'.join(out))


if __name__ == '__main__':
    if not check() or not check_interiors():
        sys.exit(1)
    write()
    write_streets()
    write_interiors()
    print(len(MAPS), 'maps ok')
