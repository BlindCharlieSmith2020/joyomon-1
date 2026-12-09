# SPDX-License-Identifier: GPL-2.0-or-later
"""Turn cached OpenStreetMap data (data/osm/<id>.json) into Joyomon 1 street-town maps (data/towns/<id>.json).

The output JSON is the portable source of truth for the iOS and Android builds:
  rows      grid of tiles (see tools/maps.py), r = road, h = buildings/sections, Y = landmark, D = door, E = exit,
            u = speed bump, v = driveway, x = metal step, z = ramp, c = garage floor
  streets   street names; streetRows gives each square's street as one character of STREET_CHARS ('.' none)
  corners   [x, y, i, j]: squares where street i meets street j
  places    landmarks: x, y, name, what (spoken description)
  doors     x, y, to (a map id or a role such as clinic), name
  notes     x, y, text, sound, haptic: something said and felt when you step onto that square
Street names, landmark names and positions: (c) OpenStreetMap contributors, ODbL 1.0.
"""
import json, math, os, sys
from collections import deque
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from town_config import TOWNS
from town_extras import EXTRAS

STREET_CHARS = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!$%&()*+,-/:;<=>?@[]^_`{|}~'
RANK = {'motorway': 9, 'trunk': 8, 'primary': 7, 'secondary': 6, 'tertiary': 5, 'unclassified': 3, 'residential': 3,
        'living_street': 2, 'pedestrian': 2, 'service': 1}
KIND_WORDS = [
    ('shop', 'supermarket', 'supermarket', 10), ('shop', 'mall', 'shopping centre', 10), ('shop', 'department_store', 'department store', 8),
    ('amenity', 'library', 'library', 9), ('amenity', 'hospital', 'hospital', 9), ('amenity', 'townhall', 'council building', 8),
    ('amenity', 'theatre', 'theatre', 7), ('amenity', 'cinema', 'cinema', 7), ('amenity', 'marketplace', 'market', 7),
    ('amenity', 'police', 'police station', 7), ('amenity', 'social_facility', 'community service', 6), ('amenity', 'arts_centre', 'arts centre', 7),
    ('amenity', 'community_centre', 'community centre', 6), ('amenity', 'bus_station', 'bus station', 7), ('amenity', 'marae', 'marae', 8),
    ('amenity', 'college', 'campus', 7), ('amenity', 'university', 'university', 8), ('amenity', 'school', 'school', 4),
    ('amenity', 'place_of_worship', 'church', 4), ('amenity', 'post_office', 'post shop', 5), ('amenity', 'fire_station', 'fire station', 5),
    ('amenity', 'doctors', 'medical centre', 4), ('amenity', 'pharmacy', 'pharmacy', 3), ('amenity', 'cafe', 'café', 3),
    ('amenity', 'restaurant', 'restaurant', 2), ('amenity', 'fast_food', 'takeaway', 2), ('amenity', 'pub', 'pub', 2),
    ('tourism', 'museum', 'museum', 9), ('tourism', 'gallery', 'gallery', 7), ('tourism', 'information', 'visitor centre', 8),
    ('tourism', 'attraction', 'attraction', 7), ('tourism', 'viewpoint', 'lookout', 6), ('tourism', 'zoo', 'wildlife park', 7),
    ('tourism', 'hotel', 'hotel', 3), ('tourism', 'motel', 'motel', 2), ('tourism', 'artwork', 'artwork', 3),
    ('leisure', 'park', 'park', 6), ('leisure', 'stadium', 'stadium', 8), ('leisure', 'sports_centre', 'sports centre', 5),
    ('leisure', 'swimming_pool', 'swimming pool', 5), ('leisure', 'garden', 'garden', 6), ('leisure', 'marina', 'marina', 6),
    ('historic', '*', 'historic place', 6), ('railway', 'station', 'railway station', 6), ('natural', 'beach', 'beach', 6),
    ('natural', 'peak', 'hill', 5), ('shop', 'convenience', 'dairy', 2), ('shop', '*', 'shop', 1), ('office', '*', 'office', 1),
    ('healthcare', '*', 'health service', 3),
]

def describe(t):
    for k, v, word, score in KIND_WORDS:
        if k in t and (v == '*' or t[k] == v):
            return word, score
    return None, 0

class Grid:
    def __init__(self, tid, cfg, js):
        self.tid, self.cfg = tid, cfg
        s, w, n, e = js['bbox']
        self.lat0, self.lon0 = n, w
        self.cell = cfg['cell']
        self.coslat = math.cos(math.radians((s + n) / 2))
        self.W = int(round(cfg['size'][0] / self.cell)) + 2
        self.H = int(round(cfg['size'][1] / self.cell)) + 2
        self.t = [['h'] * self.W for _ in range(self.H)]
        self.st = [[set() for _ in range(self.W)] for _ in range(self.H)]

    def xy(self, lat, lon):
        x = (lon - self.lon0) * 111320 * self.coslat / self.cell + 1
        y = (self.lat0 - lat) * 110540 / self.cell + 1
        return x, y

    def inside(self, x, y):
        return 1 <= x < self.W - 1 and 1 <= y < self.H - 1

    def line(self, a, b):
        """Every square the straight line from a to b passes through, joined edge to edge (never diagonally)."""
        x, y = int(math.floor(a[0])), int(math.floor(a[1]))
        ex, ey = int(math.floor(b[0])), int(math.floor(b[1]))
        dx, dy = b[0] - a[0], b[1] - a[1]
        sx, sy = (1 if dx > 0 else -1), (1 if dy > 0 else -1)
        tx = ((x + (sx > 0)) - a[0]) / dx if dx else float('inf')
        ty = ((y + (sy > 0)) - a[1]) / dy if dy else float('inf')
        ddx = abs(1 / dx) if dx else float('inf')
        ddy = abs(1 / dy) if dy else float('inf')
        pts = [(x, y)]
        for _ in range(100000):
            if (x, y) == (ex, ey): break
            if tx < ty: tx += ddx; x += sx
            else: ty += ddy; y += sy
            pts.append((x, y))
        return pts

def neighbours(x, y):
    return ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))

def point_in_poly(px, py, poly):
    inside = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]; xj, yj = poly[j]
        if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi + 1e-12) + xi:
            inside = not inside
        j = i
    return inside

def build(tid):
    cfg = TOWNS[tid]
    ex = EXTRAS.get(tid, {})
    js = json.load(open(os.path.join(ROOT, 'data/osm', tid + '.json')))
    g = Grid(tid, cfg, js)
    roads = [e for e in js['elements'] if e['type'] == 'way' and 'highway' in e.get('tags', {}) and 'geometry' in e]
    skip = set(ex.get('skip_streets', []))
    rank, length = {}, {}
    drawn = {}
    for w in roads:
        name = w['tags']['name']
        if name in skip or w['tags']['highway'] == 'service' or 'Service Lane' in name:
            continue
        r = RANK.get(w['tags']['highway'], 1)
        pts = [g.xy(p['lat'], p['lon']) for p in w['geometry']]
        cells = [c for a, b in zip(pts, pts[1:]) for c in g.line(a, b) if g.inside(*c)]
        if cells:
            rank[name] = max(rank.get(name, 0), r)
            drawn.setdefault(name, []).extend(cells)
    min_len = ex.get('min_len', 3)
    keep_names = set(ex.get('keep_streets', []))
    for name, cells in drawn.items():
        if len(set(cells)) < min_len and name not in keep_names:
            del rank[name]; continue
        for (x, y) in cells:
            g.t[y][x] = 'r'; g.st[y][x].add(name)
        length[name] = len(set(cells))
    # Keep the biggest connected street network.
    seen, best = set(), []
    for y in range(g.H):
        for x in range(g.W):
            if g.t[y][x] == 'r' and (x, y) not in seen:
                comp, q = [], deque([(x, y)]); seen.add((x, y))
                while q:
                    c = q.popleft(); comp.append(c)
                    for n in neighbours(*c):
                        if n not in seen and g.inside(*n) and g.t[n[1]][n[0]] == 'r':
                            seen.add(n); q.append(n)
                if len(comp) > len(best): best = comp
    keep = set(best)
    for y in range(g.H):
        for x in range(g.W):
            if g.t[y][x] == 'r' and (x, y) not in keep:
                g.t[y][x] = 'h'; g.st[y][x] = set()
    # Parks and reserves become grass you can walk into (wild Joyomon live there).
    parks = []
    for e in js['elements']:
        tg = e.get('tags', {})
        if e['type'] == 'way' and tg.get('leisure') in ('park', 'recreation_ground', 'garden', 'nature_reserve') and 'geometry' in e:
            poly = [g.xy(p['lat'], p['lon']) for p in e['geometry']]
            if len(poly) < 4: continue
            cells = [(x, y) for y in range(1, g.H - 1) for x in range(1, g.W - 1)
                     if g.t[y][x] == 'h' and point_in_poly(x + 0.5, y + 0.5, poly)]
            for (x, y) in cells: g.t[y][x] = '"' if (x + y) % 3 else ','
            if cells and tg.get('name'): parks.append((tg['name'], cells))
    # Water beside a coastal or lakeside street.
    for street, d in ex.get('water', []):
        cells = [(x, y) for y in range(g.H) for x in range(g.W) if street in g.st[y][x]]
        lines = {}
        for (x, y) in cells:
            k = x if d in 'NS' else y
            v = y if d in 'NS' else x
            if k not in lines: lines[k] = v
            else: lines[k] = min(lines[k], v) if d in 'NW' else max(lines[k], v)
        for k, v in lines.items():
            rng = range(v - 1, 0, -1) if d in 'NW' else range(v + 1, (g.H if d in 'NS' else g.W) - 1)
            for i, c in enumerate(rng):
                x, y = (k, c) if d in 'NS' else (c, k)
                if g.t[y][x] == 'r': break
                g.t[y][x] = '=' if i == 0 else '~'
    # Streets: name each square by its most important street.
    names = sorted(rank, key=lambda n: (-rank[n], -length.get(n, 0), n))
    names = [n for n in names if any(n in g.st[y][x] for (x, y) in keep)]
    if len(names) > len(STREET_CHARS):
        names = names[:len(STREET_CHARS)]
    idx = {n: i for i, n in enumerate(names)}
    street_rows, corners = [], []
    for y in range(g.H):
        row = ''
        for x in range(g.W):
            ss = [s for s in g.st[y][x] if s in idx]
            if g.t[y][x] == 'r' and ss:
                ss.sort(key=lambda n: idx[n])
                row += STREET_CHARS[idx[ss[0]]]
                if len(ss) > 1: corners.append([x, y, idx[ss[0]], idx[ss[1]]])
            else:
                row += '.'
        street_rows.append(row)
    used = set()
    def street_cells(street):
        return [(x, y) for (x, y) in keep if street in g.st[y][x]] if street else list(keep)
    def snap(lat, lon, street=None, need_free=True):
        px, py = g.xy(lat, lon) if lat is not None else (g.W / 2, g.H / 2)
        cands = []
        for (x, y) in street_cells(street) or keep:
            for (nx, ny) in neighbours(x, y):
                if g.inside(nx, ny) and g.t[ny][nx] in 'h",' and (nx, ny) not in used:
                    cands.append(((nx + 0.5 - px) ** 2 + (ny + 0.5 - py) ** 2, nx, ny))
        if not cands: return None
        cands.sort()
        _, x, y = cands[0]
        used.add((x, y))
        for n in neighbours(x, y): used.add(n)   # keep landmarks a square apart
        return x, y
    def street_of(x, y):
        for (nx, ny) in neighbours(x, y):
            s = street_rows[ny][nx] if 0 <= ny < g.H and 0 <= nx < g.W else '.'
            if s != '.': return names[STREET_CHARS.index(s)]
        return None
    places, doors = [], []
    # Doors first: the clinic, dairy, café and any special buildings, on the streets the town extras name.
    for dsp in ex.get('doors', []):
        at = dsp.get('at')
        p = snap(at[0] if at else None, at[1] if at else None, dsp.get('street'))
        if not p: raise SystemExit(f'{tid}: no room for door {dsp}')
        g.t[p[1]][p[0]] = 'D'
        st = dsp.get('street') or street_of(*p)
        doors.append(dict(x=p[0], y=p[1], to=dsp['to'], name=dsp['name'] + (f', {st}' if st and dsp.get('say_street', True) else '')))
    # People (digits) stand at a gate beside the street the extras name.
    for pp in ex.get('people', []):
        at = pp.get('at')
        p = snap(at[0] if at else None, at[1] if at else None, pp.get('street'))
        if not p: raise SystemExit(f'{tid}: no room for person {pp}')
        g.t[p[1]][p[0]] = pp['id']
    # Landmarks the extras ask for by name (with a street), then the best-known places OpenStreetMap lists.
    wanted = ex.get('places', [])
    pois = []
    for e in js['elements']:
        tg = e.get('tags', {})
        if 'highway' in tg or not tg.get('name'): continue
        c = e.get('center') or ({'lat': e['lat'], 'lon': e['lon']} if 'lat' in e else None)
        if not c: continue
        word, score = describe(tg)
        if not word: continue
        pois.append(dict(name=tg['name'], lat=c['lat'], lon=c['lon'], word=word, score=score, street=tg.get('addr:street'), tags=tg))
    for wp in wanted:
        src = None
        if wp.get('match'):
            m = [p for p in pois if wp['match'].lower() in p['name'].lower()]
            src = m[0] if m else None
        at = wp.get('at') or ((src['lat'], src['lon']) if src else None)
        street = wp.get('street') or (src and src['street'] if src and src['street'] in idx else None)
        p = snap(at[0] if at else None, at[1] if at else None, street)
        if not p: print(tid, 'could not place', wp); continue
        g.t[p[1]][p[0]] = 'Y'
        st = street or street_of(*p)
        places.append(dict(x=p[0], y=p[1], name=wp['name'], what=wp['what'] + (f', on {st}' if st else '')))
        if src: pois.remove(src)
    taken = {pl['name'].lower() for pl in places}
    pois.sort(key=lambda p: (-p['score'], p['name']))
    limit = ex.get('max_places', 14)
    per_word = {}
    for p0 in pois:
        if len(places) >= limit or p0['score'] < 3: break
        if p0['name'].lower() in taken or len(p0['name']) > 40: continue
        if per_word.get(p0['word'], 0) >= ex.get('per_kind', 2): continue
        per_word[p0['word']] = per_word.get(p0['word'], 0) + 1
        if any(b in p0['name'] for b in ex.get('skip_places', [])): continue
        st = p0['street'] if p0['street'] in idx else None
        p = snap(p0['lat'], p0['lon'], st)
        if not p: continue
        g.t[p[1]][p[0]] = 'Y'
        st = st or street_of(*p)
        taken.add(p0['name'].lower())
        places.append(dict(x=p[0], y=p[1], name=p0['name'], what=f"{p0['name']}, {'a' if p0['word'][0] not in 'aeiou' else 'an'} {p0['word']}" + (f', on {st}' if st else '')))
    for pname, cells in parks:
        if pname.lower() in taken: continue
        cx = sum(c[0] for c in cells) / len(cells); cy = sum(c[1] for c in cells) / len(cells)
        free = [c for c in cells if g.t[c[1]][c[0]] in '",' and c not in used]
        if not free: continue
        x, y = min(free, key=lambda c: (c[0] - cx) ** 2 + (c[1] - cy) ** 2)
        places.append(dict(x=x, y=y, name=pname, what=f'{pname}, a park with long grass', walk=True))
        taken.add(pname.lower())
    # Exits on the edge of the map.
    for xs in ex.get('exits', []):
        side, street = xs['side'], xs.get('street')
        cells = [(x, y) for (x, y) in street_cells(street)]
        key = {'N': lambda c: c[1], 'S': lambda c: -c[1], 'W': lambda c: c[0], 'E': lambda c: -c[0]}[side]
        x, y = min(cells, key=key)
        ox, oy = {'N': (x, 0), 'S': (x, g.H - 1), 'W': (0, y), 'E': (g.W - 1, y)}[side]
        # join the street to the edge
        cx, cy = x, y
        while (cx, cy) != (ox, oy):
            if side in 'NS': cy += -1 if side == 'N' else 1
            else: cx += -1 if side == 'W' else 1
            if (cx, cy) == (ox, oy): break
            g.t[cy][cx] = 'r'
            if street: street_rows[cy] = street_rows[cy][:cx] + STREET_CHARS[idx[street]] + street_rows[cy][cx + 1:]
        g.t[oy][ox] = 'E'
        doors.append(dict(x=ox, y=oy, to=xs['to'], name=xs['name']))
    rows = [''.join(r) for r in g.t]
    # border
    rows = [''.join(c if 0 < x < g.W - 1 and 0 < y < g.H - 1 or c == 'E' else ('~' if c == '~' else 'h') for x, c in enumerate(r)) for y, r in enumerate(rows)]
    out = dict(id=tid, name=cfg['name'], width=g.W, height=g.H, metresPerSquare=g.cell, center=cfg['center'],
               rows=rows, streets=names, streetChars=STREET_CHARS, streetRows=street_rows, corners=corners,
               places=places, doors=sorted(doors, key=lambda d: (d['y'], d['x'])), notes=[],
               attribution='Street names and layout from OpenStreetMap data, (c) OpenStreetMap contributors, ODbL 1.0.')
    return out

if __name__ == '__main__':
    ids = sys.argv[1:] or [t for t in TOWNS if t != 'raumanga']
    for tid in ids:
        o = build(tid)
        json.dump(o, open(os.path.join(ROOT, 'data/towns', tid + '.json'), 'w'), ensure_ascii=False, indent=1)
        print(tid, o['width'], 'x', o['height'], len(o['streets']), 'streets', len(o['places']), 'places', len(o['doors']), 'doors')
