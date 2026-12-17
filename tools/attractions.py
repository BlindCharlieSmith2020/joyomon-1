# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1: New Zealand and the Pleasures of Life Itself 1.3.0 - Rainbow's End, Auckland Zoo, Sylvia Park and the regional research labs.
Writes data/interiors/attractions.json. The doors are on the hand-made story town maps (the Auckland map stands for
the whole city, so its doors say where each place really is). Ride names come from the park; the shop list at Sylvia
Park comes from OpenStreetMap (data/osm/sylvia_park.json, (c) OpenStreetMap contributors, ODbL 1.0). Every
description, person and line is our own."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from buildings import ROOT, classify, unit_interior, arcade, finish_arcade, check_rows, join_and, a_an, nm
from specials import room, person, say
import rides, regional

# ---------------------------------------------------------------- Rainbow's End
RIDE_TEXT = {
    'stratosfear': ("You sit in Stratosfear's ring of seats and the shoulder bar locks down.",
                    "The arm starts to rock. Each swing goes higher, until you're looking straight down at the park from thirty metres up. Then it goes all the way over, and for a long, light second you're upside down with your feet in the sky."),
    'invader': ("You strap into a seat on the Invader's round disc, facing outwards.",
                "The disc spins as it glides along the track, faster and faster, sweeping you up one end, then rushing you back down to the other. Your stomach is about a second behind you the whole time."),
    'fearfall': ("You climb into a FearFall seat, your legs dangling, and the bar comes down tight.",
                 "Click, click, click: up you go, slowly, eighteen storeys. At the top it stops. The wind is cool and the whole of south Auckland is spread out below. You wait. And wait. Then the floor of the world falls away and you drop, so fast your shout gets left behind at the top."),
    'power_surge': ("You sit back in a Power Surge seat and pull the harness down.",
                    "It starts by turning round, gently enough. Then your arm tips over, then your seat starts to flip as well, all three spins at once. Up, down and sideways stop meaning anything."),
    'corkscrew': ("You climb into the Corkscrew Coaster's train and the lap bar clunks into place.",
                  "Click, clack up the chain lift. Over the top, and down the big drop with a rush of wind. Up and round the loop, pressed deep into your seat. Then the track twists: once, twice, through the double corkscrew, the world rolling round you. The brakes hiss and you're back, grinning."),
    'pacifica': ("You find a seat at the back of Pacifica, the pirate ship, for the biggest swing.",
                 "The ship rocks gently, then higher, until you're swinging seventy-five degrees each way. At the top of every swing you float off your seat for a moment before it sweeps you back down."),
    'motion_master': ("You find a seat in the Motion Master theatre and buckle up.",
                      "The film starts and so does your seat: it lurches, tilts and bumps in time with a wild chase, swerving round corners and jolting over jumps you can feel in your spine."),
    'log_flume': ("You step down into a log boat on the Log Flume and grab the handles.",
                  "You float through the Enchanted Forest, water lapping at the log. Click, click, up the ramp. A pause at the top, then the plunge: down the slide and SPLASH into the lake. You're definitely a bit wet."),
    'gold_rush': ("You squeeze into a Gold Rush cart with three other riders.",
                  "The cart rattles into the gold mine. Beams creak and fall, explosions boom, and you duck and swerve through the tunnels before shooting out into the sunshine by the Log Flume lake."),
    'scorpion_karts': ("You climb into a Scorpion Kart and put your foot on the brake.",
                       "The light turns green. Foot down! You race round the track, engine roaring, nudging past the kart in front on the last corner."),
    'deep_dive_dodgems': ("You pick a Deep Dive Dodgem and buckle in.",
                          "Black lights make the sea creatures on the cave walls glow. You spin the wheel and bump, bang, crash into everyone you can find, laughing every time someone gets you back."),
    'bumper_boats': ("You climb into a round Bumper Boat and grab the steering handle.",
                     "You putter out across the pool, bump into a friend, spin round, and get splashed by the fountain in the middle."),
    'family_karts': ("You hop into a Family Kart and buckle up.",
                     "Round the twists and turns you go, then foot down along the thirty-metre straight before the next bend."),
    'rainbow_playlab': ("You walk into the Rainbow Playlab arcade. Games beep and jingle all around you.",
                        "You play a few rounds: buttons clatter, tickets spit out, and a virtual reality pod hums in the corner. Entry was free, the games were a few dollars."),
    'sideshow_alley': ("You step up to a game in Sideshow Alley.",
                       "You throw, you aim, you hold your breath. Ding! You win a small soft toy kiwi."),
    'spectra': ("You take your seat in the Spectra theatre and pick up a laser blaster.",
                "The story starts all around you: seats shake, air blasts, and targets pop up everywhere. Zap, zap! You rack up points against everyone else in the row."),
    'choco_express': ("You climb into the Choco Express, a little coaster train.",
                      "Round the twisty track you go, with small happy dips that make the kids squeal."),
    'space_shuttles': ("You climb into a Space Shuttle and take the controls.",
                       "Round and round the galaxy you fly, pulling the lever to climb and swoop."),
    'surf_n_swing': ("You sit on the Surf n Swing.",
                     "It glides and swings you gently through the air. You wave your hands, and the kids beside you do too."),
    'car_wash_convoy': ("You squeeze into a little truck on the Car Wash Convoy.",
                        "You roll through the pretend car wash: swishing brushes, a whoosh of air, and a toot of the horn on the way out."),
    'carousel': ("You climb onto a carousel horse.",
                 "The organ music starts and round you go, your horse rising and falling. Someone in the sleigh behind you is singing along."),
    'jumpin_star': ("You sit in the Jumpin' Star and the bar comes down.",
                    "Up to the top of the little tower, then bounce, bounce, bounce all the way down with everyone giggling."),
    'magic_bikes': ("You climb onto a Magic Bike.",
                    "Pedal hard and your bike flies higher; stop and it swoops back down. You find the perfect rhythm."),
    'fortress_of_fun': ("You slip off your shoes, socks on, and climb into the Fortress of Fun.",
                        "Through the tunnels, over the soft obstacles, up to the top, and whoosh down the big slide."),
    'enzos_raceway': ("You squeeze into a tiny car at Enzo's Country Raceway.",
                      "Putt, putt, putt round the country road. Very gentle, very cute."),
    'dixie_chickens': ("You sit down in front of the Dixie Chickens' stage.",
                       "The curtain opens and the chickens sing, led by Elvis Poultry, cracking terrible egg jokes between songs."),
    'tot_spot': ("You peek into the Tot Spot.",
                 "Soft mats, soft blocks and a few very small people having a lovely time. You sit on a bench for a breather."),
}
ZONES = [('thrill', 'The Thrill Rides', 'The big rides. The ground shakes and you can hear screams carrying on the wind.'),
         ('exciting', 'The Exciting Rides', 'Coasters, karts and dodgems. Engines buzz and water splashes.'),
         ('fun', 'The Fun Rides', 'Bumper boats, karts, the arcade, Sideshow Alley and Spectra.'),
         ('kidz_a', 'Kidz Kingdom, the coaster side', 'The undercover kids\' park. Bright, busy and loud with giggles.'),
         ('kidz_b', 'Kidz Kingdom, the play side', 'More of Kidz Kingdom: bikes, the fortress, little cars, the chickens and the Tot Spot.')]
KIDZ_A = ['choco_express', 'space_shuttles', 'surf_n_swing', 'car_wash_convoy', 'carousel', 'jumpin_star']

def plaza(n, width=None):
    """A plaza with n people in a row (1..n) and the way out at the bottom; everyone is reachable."""
    w = width or max(7, 2 * n + 3)
    top = '#' * w
    mid = list('#' + '.' * (w - 2) + '#')
    for i in range(n): mid[2 + 2 * i] = str(i + 1)
    rows = [top, '#' + '.' * (w - 2) + '#', ''.join(mid), '#' + '.' * (w - 2) + '#', '#' * (w // 2) + 'E' + '#' * (w - w // 2 - 1)]
    return rows

def ride_npc(rid):
    r = next(x for x in rides.RIDES if x[0] == rid)
    _, name, zone, desc, feel, tl = r
    board, text = RIDE_TEXT[rid]
    op = nm('ride' + rid)
    go = [['narrate', board], ['cue', 'ride_' + rid], ['narrate', text], ['need', 'mood', 0.15], ['need', 'energy', -0.05], ['set', 'rode_' + rid],
          ['say', "How was that? Come back for another go any time."]]
    talk = [['say', f"Kia ora! This is {name}: {desc}."], ['choice', f"Go on {name}?", [["Yes, let's go!", go], ["Not right now", say("No worries. It's not going anywhere.")]]]]
    return dict(name=f"{op} at {name}", what=f"{op}, the operator at {name}", talks=[dict(acts=talk)])

def rainbows_end():
    tid = 'auckland'; music = 'mus_auckland'
    hub = 'auckland_rainbows_end'
    maps = []
    labels = [z[1] for z in ZONES] + ['the food stalls']
    gate = {'1': person('Kahu', 'Kahu, at the entrance gate', "Kia ora, welcome to Rainbow's End! The paths from here go to every part of the park.",
                        "Each ride's operator will tell you about it and ask if you want a go. Your phone or controller will rumble along with the ride, if haptics are on.")}
    m = arcade(hub, "Rainbow's End, the main path", "Rainbow's End theme park. You click through the turnstile onto the main path. Music, squeals and the rattle of coasters come from every direction.",
               labels, dict(to=tid, at=[12, 9], name="the turnstiles out to the street"), tid, ground='concrete', amb='amb_town', music=music, npcs=gate, width=7)
    m['notes'] = [dict(x=3, y=len(m['rows']) - 2, text="The turnstile clicks round. You're in!", sound='park_gate', haptic='park_gate')]
    targets = []
    for k, (zid, zname, zintro) in enumerate(ZONES):
        ids = [r[0] for r in rides.RIDES if (r[2] == zid) or (zid == 'kidz_a' and r[0] in KIDZ_A) or (zid == 'kidz_b' and r[2] == 'kidz' and r[0] not in KIDZ_A)]
        zmap = f"{hub}_{zid}"
        npcs = {str(i + 1): ride_npc(rid) for i, rid in enumerate(ids)}
        names = [next(x[1] for x in rides.RIDES if x[0] == rid) for rid in ids]
        rows = plaza(len(ids))
        maps.append(room(zmap, f"{zname}, Rainbow's End", tid, rows, [dict(to=hub, index=k, name="the path back to the main path")], npcs,
                         f"{zintro} The ride operators stand in a row in front of you, left to right: {join_and(names)}. The way back is behind you.",
                         ground='concrete', amb='amb_town', music=music))
        targets.append(dict(to=zmap, index=0, name=zname))
    food = f"{hub}_food"
    stalls = {'1': dict(name='Mia', what='Mia at the hot chips stall', talks=[dict(acts=say("Hot chips, fresh out of the fryer! Salt and vinegar?") + [['shop', 'cafe']])]),
              '2': dict(name='Tane', what='Tane at the ice cream cart', talks=[dict(acts=say("Hokey pokey, boysenberry or chocolate? It's a hot one today.") + [['shop', 'cafe']])]),
              '3': dict(name='Lucy', what='Lucy at the candy floss stand', talks=[dict(acts=say("Candy floss, spun while you wait. Pink or blue?") + [['shop', 'cafe']])]),
              '4': dict(name='Raj', what='Raj at the burger and hot dog stall', talks=[dict(acts=say("Burgers, hot dogs and cold drinks. What'll it be?") + [['shop', 'cafe']])])}
    maps.append(room(food, "The food stalls, Rainbow's End", tid, plaza(4), [dict(to=hub, index=len(ZONES), name="the path back to the main path")], stalls,
                     "The food stalls. It smells of hot chips, candy floss and frying onions. The stalls are in a row in front of you, left to right: hot chips, ice cream, candy floss, and burgers. The way back is behind you.",
                     ground='concrete', amb='amb_cafe', music=music))
    targets.append(dict(to=food, index=0, name='the food stalls'))
    finish_arcade(m, targets, dict(to=tid, at=[12, 9], name="the turnstiles out to the street"))
    maps.insert(0, m)
    ent = dict(map=tid, x=12, y=8, to=hub, index=len(targets), front=[12, 9], name="Rainbow's End",
               what="Rainbow's End theme park (in real life at 2 Clist Crescent, Manukau, in south Auckland)")
    return maps, ent

# ---------------------------------------------------------------- Auckland Zoo
ZOO_FACTS = {
    'kiwi': "In the dim red light you can just make out a kiwi probing the leaf litter with its long beak, snuffling as it goes.",
    'kea': "A kea hops along a branch right next to you, tilts its head, and tries to undo the latch on a feeder.",
    'tuatara': "A tuatara sits perfectly still on a warm rock. It might not move again for an hour, and it doesn't seem to mind.",
    'penguin': "Kororā zip past the underwater window like little torpedoes, then pop up and preen on the rocks.",
    'sealion': "A sea lion hauls out onto the rocks with a big wet slap and barks at nobody in particular.",
    'lion': "The lions are sprawled in the long grass. One lifts its head and lets out a deep, rolling roar you feel in your chest.",
    'giraffe': "From the platform you're at head height with a giraffe. It wraps a long tongue around a branch and strips the leaves.",
    'zebra': "The zebras graze together, tails swishing, and one gives a sharp, yippy bark.",
    'hippo': "A hippo surfaces with a snort, wiggles its ears, and sinks back down in a swirl of bubbles.",
    'meerkat': "A meerkat stands tall on the mound, keeping watch, and chirps a warning when a bird flies over.",
    'tiger': "A tiger pads along beside the glass, huge and silent, then gives a low chuffing sound.",
    'orangutan': "An orangutan swings slowly along the ropes high above, then hangs by one arm to look at you.",
    'siamang': "The siamangs start their morning song: whoops and booms that build into a huge duet you can hear across the zoo.",
    'otter': "The otters tumble over each other in the stream, squeaking and juggling pebbles.",
    'redpanda': "A red panda curls its striped tail around itself on a high branch and squeaks softly.",
    'kangaroo': "You walk right through the paddock. A kangaroo thumps past, and a wallaby nibbles grass beside the path.",
    'devil': "Two Tasmanian devils squabble over dinner with growls and screeches far bigger than they are.",
    'monkey': "Monkeys chatter and leap between the trees over the path, tails curling round the branches.",
    'alligator': "An alligator lies in the lagoon with just its eyes above the water. Then it bellows, a deep rumble that ripples the water.",
    'tortoise': "A giant tortoise munches slowly through a pile of greens. Every now and then its shell knocks against another one.",
}

def auckland_zoo():
    tid = 'auckland'; music = 'mus_auckland'; hub = 'auckland_zoo'
    maps, targets = [], []
    labels = [z[1] for z in rides.ZOO]
    keeper = {'1': person('Aroha', 'Aroha, a zoo keeper with a bucket of fish', "Kia ora, welcome to Auckland Zoo! Each track has its own animals. Stop at a viewing spot to watch and listen.",
                          "Te Wao Nui is our Aotearoa New Zealand track. The kiwi are in the nocturnal house, so let your eyes adjust.")}
    m = arcade(hub, "Auckland Zoo, the main path", "Auckland Zoo. Birdsong, the odd distant roar and the smell of hay.", labels,
               dict(to=tid, at=[6, 9], name="the gate out to the street"), tid, ground='concrete', amb='amb_bush', music=music, npcs=keeper, width=7)
    for k, (zid, zname, animals) in enumerate(rides.ZOO):
        zmap = f"{hub}_{zid}"
        npcs = {}
        for i, (aid, what, fn) in enumerate(animals):
            npcs[str(i + 1)] = dict(name=what.split(',')[0].replace('the ', '', 1).capitalize(), what=what,
                                    talks=[dict(acts=[['narrate', f"You stop at {what}."], ['cue', 'zoo_' + aid], ['narrate', ZOO_FACTS[aid]], ['set', 'zoo_' + aid]])])
        rows = plaza(len(animals))
        maps.append(room(zmap, f"{zname}, Auckland Zoo", tid, rows, [dict(to=hub, index=k, name="the path back to the main path")], npcs,
                         f"{zname}. The viewing spots are in a row in front of you, left to right: {join_and([a[1].split(',')[0] for a in animals])}. The way back is behind you.",
                         ground='grass', amb='amb_bush', music=music))
        targets.append(dict(to=zmap, index=0, name=zname))
    finish_arcade(m, targets, dict(to=tid, at=[6, 9], name="the gate out to the street"))
    maps.insert(0, m)
    ent = dict(map=tid, x=6, y=8, to=hub, index=len(targets), front=[6, 9], name="Auckland Zoo",
               what="Auckland Zoo (in real life on Motions Road, Western Springs)")
    return maps, ent

# ---------------------------------------------------------------- Sylvia Park
WINGS = [('Fashion', {'clothes', 'shoes', 'bag', 'boutique', 'fashion_accessories'}),
         ('Jewellery and beauty', {'jewelry', 'cosmetics', 'beauty', 'perfumery', 'hairdresser', 'massage', 'optician', 'watches'}),
         ('Food court and restaurants', {'restaurant', 'fast_food', 'cafe', 'ice_cream', 'food_court', 'bar', 'pub', 'tea', 'coffee', 'bakery', 'confectionery', 'chocolate'}),
         ('Technology, home and books', {'mobile_phone', 'electronics', 'computer', 'houseware', 'books', 'toys', 'games', 'art', 'furniture', 'baby_goods', 'video_games', 'gift', 'stationery'}),
         ('Big stores, banks and services', None)]

def sylvia_park():
    tid = 'auckland'; music = 'mus_auckland'; hub = 'auckland_sylvia_park'
    osm = json.load(open(os.path.join(ROOT, 'data/osm/sylvia_park.json'), encoding='utf-8'))
    units, seen = [], set()
    for s in osm['shops']:
        if s['name'].lower() in seen: continue
        tags = {k: v for k, v in [('shop', s['shop']), ('amenity', s['amenity']), ('leisure', s['leisure']), ('office', s['office']), ('name', s['name'])] if v}
        k = classify(tags) or ('shop', 'shop')
        seen.add(s['name'].lower())
        units.append(dict(name=s['name'].strip(), word=k[0], cat=k[1], kind=s['shop'] or s['amenity'] or s['leisure'] or 'office'))
    groups = {w: [] for w, _ in WINGS}
    for u in sorted(units, key=lambda u: u['name'].lower()):
        g = next((w for w, kinds in WINGS if kinds and u['kind'] in kinds), WINGS[-1][0])
        groups[g].append(u)
    wings = []
    for w, lst in groups.items():
        chunks = [lst[i:i + 12] for i in range(0, len(lst), 12)]
        for j, ch in enumerate(chunks):
            wings.append((w if len(chunks) == 1 else f"{w}, part {j + 1} ({ch[0]['name'][0].upper()} to {ch[-1]['name'][0].upper()})", ch))
    maps, targets = [], []
    info = {'1': person('Priya', 'Priya at the information desk', "Kia ora, welcome to Sylvia Park! Every wing has a door off this concourse, and every shop has a door off its wing.",
                        "The shops are grouped by what they sell, and in alphabetical order inside each wing.")}
    labels = [w for w, _ in wings]
    m = arcade(hub, "Sylvia Park, the main concourse", f"Sylvia Park shopping centre. A huge, bright concourse with polished floors, a fountain somewhere ahead and {len(units)} shops.",
               labels, dict(to=tid, at=[13, 9], name="the doors out to the street"), tid, ground='tile', amb='amb_town', music=music, npcs=info, width=7)
    for k, (w, lst) in enumerate(wings):
        wid = f"{hub}_w{k + 1}"
        wl = [f"{u['name']}, {a_an(u['word'])}" for u in lst]
        wm = arcade(wid, f"Sylvia Park: {w}", f"The {w} wing.", wl, dict(to=hub, index=k, name="the way back to the main concourse"), tid, music=music)
        wt = []
        for j, u in enumerate(lst):
            uid = f"{wid}_{j + 1}"
            maps.append(unit_interior(uid, u, tid, dict(to=wid, index=j, name="the door back to the wing"), "Sylvia Park",
                                      entry_turns=3 if j % 2 == 0 else 1))
            wt.append(dict(to=uid, index=0, name=wl[j]))
        finish_arcade(wm, wt, dict(to=hub, index=k, name="the way back to the main concourse"))
        maps.append(wm)
        targets.append(dict(to=wid, index=len(lst), name=w))
    finish_arcade(m, targets, dict(to=tid, at=[13, 9], name="the doors out to the street"))
    maps.insert(0, m)
    ent = dict(map=tid, x=13, y=8, to=hub, index=len(targets), front=[13, 9], name="Sylvia Park",
               what=f"Sylvia Park shopping centre, with {len(units)} shops (in real life on Mount Wellington Highway, Mount Wellington)")
    return maps, ent, len(units)

# ---------------------------------------------------------------- regional research labs
LAB_SQ = (6, 3)

def labs():
    maps, ents = [], []
    for r in regional.data()['regions']:
        tid = r['main']; mid = f"{tid}_research_lab"
        prof, asst = r['professor'], r['assistant']
        forms = r['forms']
        acts = [['say', f"Kia ora! I'm {prof}, and this is the {r['lab']}. We study the Joyomon that only live in {r['name']}."]]
        acts += [['say', f['text']] for f in forms]
        acts += [['cue', 'lab_scanner'], ['narrate', f"{prof} runs a scanner over a sample case. It beeps, and a screen reads out three names: " +
                                                     join_and([f"{f['form']} {f['species'].capitalize()}" for f in forms]) + "."],
                 ['say', "Wild ones in this region always come in their regional form. If one evolves, it keeps its regional look when it can."],
                 ['set', f"lab_{r['id']}"]]
        npcs = {'1': dict(name=prof, what=f"{prof}, the researcher in charge, in a lab coat with muddy boots", talks=[dict(acts=acts)]),
                '2': person(asst, f"{asst}, a research assistant sorting sample jars",
                            f"Kia ora! I'm {asst}. Look in the long grass and water around here for regional Joyomon.",
                            f"Your JoyoDex shows the regional form's name after you meet one.")}
        rows = ["###########", "#JJ.R.R.GG#", "#.........#", "#..1...2..#", "#.........#", "#####E#####"]
        fx = {'J': ['a bookcase of field notebooks', 'Shelves of field notebooks, each labelled with a place and a date.'],
              'R': ['a lab bench', 'A lab bench with a microscope, sample jars and a well-used kettle.'],
              'G': ['a cabinet of specimen casts', 'Glass cabinets of feather, shell and footprint casts from the region.']}
        x, y = LAB_SQ
        m = room(mid, r['lab'], tid, rows, [dict(to=tid, at=[x, y + 1], name="the door out to the street")], npcs,
                 f"The {r['lab']}. Benches of sample jars and humming equipment. {prof} is in front of you on the left, {asst} on the right. The way out is behind you.",
                 ground='tile', amb='amb_indoor', music='mus_clinic', fixtures=fx)
        maps.append(m)
        ents.append(dict(map=tid, x=x, y=y, to=mid, index=0, front=[x, y + 1], name=r['lab'], what=f"the {r['lab']}, where {prof} studies the regional Joyomon of {r['name']}"))
    return maps, ents

def write():
    maps, ents = [], []
    for fn in (rainbows_end, auckland_zoo):
        ms, e = fn(); maps += ms; ents.append(e)
    ms, e, n_shops = sylvia_park(); maps += ms; ents.append(e)
    ms, es = labs(); maps += ms; ents += es
    for mm in maps: check_rows(mm['id'], mm['rows'])
    json.dump(dict(town='attractions', attribution="Ride names: Rainbow's End. Sylvia Park shop names and kinds: OpenStreetMap, (c) OpenStreetMap contributors, ODbL 1.0. Everything else is invented for the game.",
                   entrances=ents, maps=maps), open(os.path.join(ROOT, 'data/interiors/attractions.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=0, separators=(',', ':'))
    return dict(maps=len(maps), rides=len(rides.RIDES), zoo_animals=sum(len(z[2]) for z in rides.ZOO), sylvia_park_shops=n_shops, labs=len(es))

if __name__ == '__main__':
    print(write())
