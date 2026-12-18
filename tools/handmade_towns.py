# SPDX-License-Identifier: GPL-2.0-or-later
"""Raumanga Valley Road, 7 Totara Place and the Whangārei Trading Centre, written out in the same portable JSON
format as tools/osm_towns.py (data/towns/<id>.json).

Raumanga Valley Road follows OpenStreetMap: it leaves Otaika Road (State Highway 1) heading west and climbs the
valley. Side streets in order from Otaika Road: Mahana Place (right), Exeter Street (right), Raumanga Heights Drive
(left), Limestone Place (left) and Totara Place (left, the last on the left). Junction positions are measured from
OSM longitudes at 25 metres a square; the gentle bend at the top is straightened. The seven speed bumps, the long
driveway, garage, ramp, metal step and back door are as Charlie describes them.
Street names and landmark positions: (c) OpenStreetMap contributors, ODbL 1.0.
"""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STREET_CHARS = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!$%&()*+,-/:;<=>?@[]^_`{|}~'

def blank(w, h, c='h'):
    return [[c] * w for _ in range(h)]

def raumanga():
    W, H = 66, 24
    t = blank(W, H)
    st = [['.'] * W for _ in range(H)]
    streets = ['Raumanga Valley Road', 'Otaika Road', 'Mahana Place', 'Exeter Street', 'Raumanga Heights Drive', 'Limestone Place', 'Totara Place', 'Totara Place driveway']
    S = {n: STREET_CHARS[i] for i, n in enumerate(streets)}
    def road(x, y, name, tile='r'):
        t[y][x] = tile; st[y][x] = S[name]
    ROW, OTAIKA = 12, 62
    for y in range(1, H - 1): road(OTAIKA, y, 'Otaika Road')
    for x in range(10, OTAIKA): road(x, ROW, 'Raumanga Valley Road')
    # Side streets: x position from OSM longitude, and how far they run.
    side = [('Mahana Place', 57, -1, 4), ('Exeter Street', 44, -1, 8), ('Raumanga Heights Drive', 31, 1, 8), ('Limestone Place', 16, 1, 4), ('Totara Place', 12, 1, 7)]
    corners = []
    for name, x, d, n in side:
        for k in range(1, n + 1): road(x, ROW + d * k, name)
        corners.append([x, ROW, 0, streets.index(name)])
    corners.append([OTAIKA, ROW, 1, 0])
    # Seven speed bumps from Otaika Road up to Limestone Place, never on a corner.
    bumps = [59, 53, 48, 41, 35, 27, 21]
    for x in bumps: t[ROW][x] = 'u'
    # Number 7 Totara Place: a long driveway to the right (west) as you walk down Totara Place (south).
    DY = ROW + 6
    for x in range(5, 12): road(x, DY, 'Totara Place driveway', 'v')
    t[DY][4] = 'D'
    # Raumanga Scenic Reserve: bush and long grass north of the road, with a path in from the road.
    for y in range(6, ROW):
        for x in range(24, 30):
            t[y][x] = '"' if (x + y) % 3 else ','
    for x in range(24, 30): t[5][x] = 'T'
    t[ROW - 1][26] = ':'
    t[0][OTAIKA] = 'E'
    places = []
    def place(x, y, name, what):
        assert t[y][x] == 'h', (name, x, y, t[y][x])
        t[y][x] = 'Y'; places.append(dict(x=x, y=y, name=name, what=what))
    place(63, 7, 'Whangārei i-SITE', 'Whangārei i-SITE Visitor Information Centre, 92 Otaika Road')
    place(63, 6, 'The Press café', 'The Press, the café in the park beside the i-SITE, on Otaika Road')
    place(63, 18, 'Four Square', 'Four Square Otaika, the local grocery, on Otaika Road')
    place(63, 19, 'Otaika Dairy', 'Otaika Dairy, on Otaika Road')
    place(61, 19, 'Otaika Pharmacy', 'Otaika Pharmacy Care, on Otaika Road')
    place(61, 21, 'Raumanga Medical Centre', 'Raumanga Medical Centre, on Otaika Road')
    place(46, 11, 'Church in Whangarei', 'Church in Whangarei, 50 Raumanga Valley Road')
    place(45, 13, 'NorthTec Raumanga Campus', 'NorthTec, the polytechnic campus, on Raumanga Valley Road')
    place(49, 13, 'Te Puna o Te Mātauranga Marae', 'Te Puna o Te Mātauranga Marae. Please be respectful: a marae is visited by invitation')
    places.append(dict(x=27, y=8, name='Raumanga Scenic Reserve', what='Raumanga Scenic Reserve, bush and long grass', walk=True))
    place(13, ROW + 7, 'Totara Place cul-de-sac', 'the end of Totara Place, a quiet cul-de-sac')
    notes = []
    for i, x in enumerate(bumps):
        notes.append(dict(x=x, y=ROW, text=f'Speed bump {i + 1} of 7.', sound='speed_bump', haptic='speed_bump'))
    notes += [
        dict(x=OTAIKA - 1, y=ROW, text='Raumanga Valley Road. It climbs west up the valley, with seven speed bumps before Totara Place.', sound='street_name', haptic=''),
        dict(x=17, y=ROW, text='Limestone Place is on your left. Totara Place is the next one, the last street on the left.', sound='', haptic=''),
        dict(x=12, y=ROW + 1, text='Totara Place. Number 7 is down a long driveway on your right.', sound='', haptic=''),
        dict(x=12, y=DY, text='The driveway to number 7 Totara Place is on your right, to the west.', sound='', haptic=''),
        dict(x=11, y=DY, text='The long driveway of 7 Totara Place. Keep going west to the garage.', sound='', haptic='driveway'),
        dict(x=5, y=DY, text='The garage door is just ahead.', sound='', haptic=''),
    ]
    doors = [dict(x=OTAIKA, y=0, to='whangarei_city', name='north along Otaika Road to the city centre'),
             dict(x=4, y=DY, to='totara7_garage', name='the garage of 7 Totara Place')]
    # Footpaths along both sides of the streets, kerb crossings at the corners (as in osm_towns.py).
    corner_cells = {(c[0], c[1]) for c in corners}
    for y in range(1, H - 1):
        for x in range(1, W - 1):
            if t[y][x] != 'h':
                continue
            adj = [(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if t[y + dy][x + dx] in 'ru']
            behind = [(2 * x - n[0], 2 * y - n[1]) for n in adj]
            if adj and any(0 < bx < W - 1 and 0 < by < H - 1 and t[by][bx] == 'h' for bx, by in behind):
                t[y][x] = 'k' if any(n in corner_cells for n in adj) else 'p'
                st[y][x] = st[adj[0][1]][adj[0][0]]
    rows = [''.join(r) for r in t]
    kinds = ['a quiet street', 'a state highway', 'a quiet street', 'a quiet street', 'a quiet street',
             'a quiet street', 'a quiet street', 'a driveway']
    return dict(id='raumanga', name='Raumanga Valley Road', width=W, height=H, metresPerSquare=25, center=[-35.7405, 174.3020],
                rows=rows, streets=streets, roadKinds=kinds, streetChars=STREET_CHARS, streetRows=[''.join(r) for r in st], corners=corners,
                places=places, doors=sorted(doors, key=lambda d: (d['y'], d['x'])), notes=notes,
                attribution='Street names and layout from OpenStreetMap data, (c) OpenStreetMap contributors, ODbL 1.0.')

def garage():
    rows = [
        '############',
        '#D__########',
        '###z########',
        '###z########',
        '###x########',
        '#ccccccccYc#',
        '#ccccccccccD',
        '############',
    ]
    notes = [
        dict(x=10, y=6, text="You're inside the garage. The ramp up to the back door is at the far end, on the right as you face it.", sound='', haptic=''),
        dict(x=3, y=4, text='A metal step at the bottom of the ramp. Step up.', sound='', haptic='metal_step'),
        dict(x=3, y=3, text='Up the ramp.', sound='', haptic='ramp'),
        dict(x=3, y=2, text='Nearly at the top of the ramp.', sound='', haptic='ramp'),
        dict(x=3, y=1, text='The top of the ramp. The path turns left around the corner to the back door.', sound='corner_turn', haptic='corner'),
        dict(x=2, y=1, text='Around the corner. The back door is right in front of you.', sound='', haptic=''),
    ]
    places = [dict(x=9, y=5, name='a parked car', what='a parked car. Mind the wing mirror')]
    doors = [dict(x=1, y=1, to='trading_centre', name='the back door, into the Whangārei Trading Centre'),
             dict(x=11, y=6, to='raumanga', name='the garage door, out to the driveway')]
    return dict(id='totara7_garage', name='The garage at 7 Totara Place', width=12, height=8, metresPerSquare=1.5, indoor=True,
                rows=rows, streets=[], streetChars=STREET_CHARS, streetRows=['.' * 12] * 8, corners=[], places=places,
                doors=sorted(doors, key=lambda d: (d['y'], d['x'])), notes=notes, attribution='')

def trading():
    rows = [
        '#############',
        '#P...1...2..#',
        '#...........#',
        '#.A...3...A.#',
        '#...........#',
        '#D######LK###',
        '#############',
    ]
    # the back door is at the bottom left; a toilet and basin off the hallway
    rows[5] = '#D#####LK####'
    rows[4] = '#.......t.###'.replace('###', '..#')[:13]
    rows[2] = '#...........D'   # the hallway door, east wall
    return dict(id='trading_centre', name='Whangārei Trading Centre, 7 Totara Place', width=13, height=7, metresPerSquare=1.5, indoor=True,
                rows=rows, streets=[], streetChars=STREET_CHARS, streetRows=['.' * 13] * 7, corners=[], places=[],
                doors=sorted([dict(x=1, y=5, to='totara7_garage', name='the back door, out to the ramp and the garage'),
                              dict(x=12, y=2, to='gift_hallway', name='the hallway door, to the Gift Centre')], key=lambda d: (d['y'], d['x'])),
                notes=[], attribution='')

def hallway():
    rows = [
        '##############',
        '#....##.1..2.#',
        'D............#',
        '#....##..3...#',
        '##############',
    ]
    places = [dict(x=3, y=1, name='the gift posters', what='a row of gift posters along the hallway wall')]
    rows[1] = rows[1][:3] + 'Y' + rows[1][4:]
    notes = [dict(x=6, y=2, text='The hallway opens out into the Gift Centre. Wrapping paper rustles somewhere ahead.', sound='', haptic='')]
    return dict(id='gift_hallway', name='The Gift Centre, in the Trading Centre hallway', width=14, height=5, metresPerSquare=1.5, indoor=True,
                rows=rows, streets=[], streetChars=STREET_CHARS, streetRows=['.' * 14] * 5, corners=[], places=places,
                doors=[dict(x=0, y=2, to='trading_centre', name='the hallway door, back to the Trading Centre')], notes=notes, attribution='')

if __name__ == '__main__':
    for o in (raumanga(), garage(), trading(), hallway()):
        for r in o['rows']: assert len(r) == o['width'], (o['id'], r)
        assert len(o['rows']) == o['height']
        json.dump(o, open(os.path.join(ROOT, 'data/towns', o['id'] + '.json'), 'w'), ensure_ascii=False, indent=1)
        print(o['id'], 'ok'); print('\n'.join(o['rows']))
