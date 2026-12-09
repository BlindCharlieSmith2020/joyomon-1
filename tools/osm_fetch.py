# SPDX-License-Identifier: GPL-2.0-or-later
"""Fetch OpenStreetMap data (streets, landmarks, parks) for each street town into data/osm/<id>.json.
Map data (c) OpenStreetMap contributors, ODbL 1.0. Run once; tools/osm_towns.py turns it into game maps."""
import json, os, sys, time, math, urllib.request, urllib.parse
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from town_config import TOWNS

HW = 'motorway|trunk|primary|secondary|tertiary|unclassified|residential|living_street|pedestrian|motorway_link|trunk_link|primary_link|secondary_link|tertiary_link|service'

def bbox(t):
    lat, lon = t['center']; w, h = t['size']
    dlat = (h / 2) / 110540; dlon = (w / 2) / (111320 * math.cos(math.radians(lat)))
    return (lat - dlat, lon - dlon, lat + dlat, lon + dlon)

def query(t):
    s, w, n, e = bbox(t)
    b = f'({s},{w},{n},{e})'
    return f"""[out:json][timeout:90];
way["highway"~"^({HW})$"]["name"]{b};out geom;
(
 nwr["shop"]["name"]{b};
 nwr["amenity"]["name"]{b};
 nwr["tourism"]["name"]{b};
 nwr["leisure"]["name"]{b};
 nwr["natural"~"beach|peak|water"]["name"]{b};
 nwr["historic"]["name"]{b};
 nwr["healthcare"]["name"]{b};
 nwr["railway"="station"]["name"]{b};
 nwr["office"]["name"]{b};
 nwr["craft"]["name"]{b};
 nwr["building"]["name"]{b};
);out tags center;
way["railway"="rail"]{b};out geom;
way["leisure"~"park|recreation_ground|garden|nature_reserve"]{b};out geom;
"""

def main(ids):
    for tid, t in TOWNS.items():
        if ids and tid not in ids: continue
        out = os.path.join(ROOT, 'data/osm', tid + '.json')
        if os.path.exists(out): continue
        data = urllib.parse.urlencode({'data': query(t)}).encode()
        servers = ['https://overpass.kumi.systems/api/interpreter', 'https://overpass-api.de/api/interpreter', 'https://overpass.private.coffee/api/interpreter',
                   'https://maps.mail.ru/osm/tools/overpass/api/interpreter']
        for attempt in range(10):
            try:
                req = urllib.request.Request(servers[attempt % len(servers)], data=data,
                                             headers={'User-Agent': 'ManaMon3-personal-game/1.1 (github BlindCharlieSmith2020)'})
                raw = urllib.request.urlopen(req, timeout=120).read()
                js = json.loads(raw)
                break
            except Exception as ex:
                print(tid, 'retry', ex, flush=True); time.sleep(5)
        else:
            print(tid, 'FAILED'); continue
        js['bbox'] = bbox(t)
        json.dump(js, open(out, 'w'))
        print(tid, len(js['elements']), 'elements', flush=True)
        time.sleep(5)

if __name__ == '__main__':
    main(sys.argv[1:])
