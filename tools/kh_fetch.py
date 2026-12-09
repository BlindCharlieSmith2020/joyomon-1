# SPDX-License-Identifier: GPL-2.0-or-later
"""Fetch the Kingdom Halls of Jehovah's Witnesses that OpenStreetMap lists near each town in the game, into
data/osm/kingdom_halls.json. Only names, addresses and positions are used (OpenStreetMap, ODbL 1.0); nothing is
copied from any other website. Run once."""
import json, math, os, sys, time, urllib.request, urllib.parse
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from town_config import TOWNS

# The original story towns (hand-made maps) and the real place each one stands for.
STORY = {'whangarei': (-35.7251, 174.3237), 'auckland': (-36.8485, 174.7633), 'rotorua': (-38.1368, 176.2497),
         'tongariro': (-38.9890, 175.8080), 'wellington': (-41.2865, 174.7762), 'kaikoura': (-42.4008, 173.6814),
         'fiordland': (-45.4144, 167.7180), 'rakiura': (-46.8999, 168.1263)}
SERVERS = ['https://overpass-api.de/api/interpreter', 'https://overpass.kumi.systems/api/interpreter',
           'https://maps.mail.ru/osm/tools/overpass/api/interpreter', 'https://overpass.private.coffee/api/interpreter']

def box(lat, lon, km):
    dlat = km / 110.54; dlon = km / (111.32 * math.cos(math.radians(lat)))
    return (lat - dlat, lon - dlon, lat + dlat, lon + dlon)

def fetch(b):
    s, w, n, e = b
    q = f'[out:json][timeout:60];(nwr["amenity"="place_of_worship"]["name"~"Kingdom Hall|Jehovah",i]({s},{w},{n},{e});nwr["religion"="christian"]["denomination"~"jehovah",i]({s},{w},{n},{e}););out tags center;'
    data = urllib.parse.urlencode({'data': q}).encode()
    for attempt in range(12):
        try:
            req = urllib.request.Request(SERVERS[attempt % len(SERVERS)], data=data, headers={'User-Agent': 'ManaMon3-personal-game/1.3 (github BlindCharlieSmith2020)'})
            return json.loads(urllib.request.urlopen(req, timeout=90).read())['elements']
        except Exception as ex:
            print('retry', ex, flush=True); time.sleep(4)
    raise SystemExit('failed')

def main():
    out_path = os.path.join(ROOT, 'data/osm/kingdom_halls.json')
    out = json.load(open(out_path)) if os.path.exists(out_path) else {}
    areas = {tid: (t['center'][0], t['center'][1], 6) for tid, t in TOWNS.items()}
    areas.update({tid: (lat, lon, 12) for tid, (lat, lon) in STORY.items()})
    for tid, (lat, lon, km) in areas.items():
        if tid in out: continue
        els = fetch(box(lat, lon, km))
        halls = []
        for e in els:
            c = e.get('center') or {'lat': e.get('lat'), 'lon': e.get('lon')}
            t = e.get('tags', {})
            halls.append(dict(lat=c['lat'], lon=c['lon'], name=t.get('name', 'Kingdom Hall of Jehovah\'s Witnesses'),
                              number=t.get('addr:housenumber', ''), street=t.get('addr:street', ''), suburb=t.get('addr:suburb', '')))
        out[tid] = halls
        json.dump(out, open(out_path, 'w'), ensure_ascii=False, indent=1)
        print(tid, len(halls), flush=True)
        time.sleep(2)

if __name__ == '__main__':
    main()
