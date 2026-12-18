# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1 1.3.0: the hand-made special places Charlie asked for, used by tools/buildings.py.

  * Blind Low Vision NZ, 277 Kamo Road, Whangārei, with Charlie's surprise gift: an Orbit Reader 40 braille display.
  * Forget Me Not Adult Day Centre, 119 Boundary Road, Tikipunga: in over a speed bump; morning tea, indoor bowls,
    lunch and swing dancing.
  * Every Kingdom Hall of Jehovah's Witnesses OpenStreetMap lists near each town (data/osm/kingdom_halls.json),
    including the hall at 1 Armstrong Avenue, Whangārei, shared by the Maunu and Onerahi congregations.
  * The Rātana office at 31B Arthur Crescent, Taupō; Tahara Primary School (OpenStreetMap: Tauhara Primary School),
    every classroom open; Clifton School in Bulls; Manurewa High School with its two-storey C block and the visual
    resource centre in C3; BLENNZ Homai campus over the Browns Road railway bridge, and Manuka hostel's 15 bedrooms
    down a cold, echoey tiled hallway.
Positions come from OpenStreetMap (ODbL 1.0). Room layouts, people and every line here are invented for the game; no
text is taken from any organisation's website.
"""
import json, math, os
from buildings import (ROOT, MUSIC, corridor, town_of, nm, h, check_rows, arcade, finish_arcade, a_an, join_and, LAYOUTS, FIXTURES)

def say(*lines): return [['say', l] for l in lines]

def room(mid, name, tid, rows, warps, npcs, intro, ground='carpet', amb='amb_indoor', music=None, fixtures=None, **kw):
    m = dict(id=mid, name=name, rows=rows, ground=ground, music=music or MUSIC.get(tid, 'mus_whangarei_city'), amb=amb,
             town=town_of(tid), intro=intro, warps=warps, npcs=npcs, fixtures=fixtures or {})
    m.update(kw)
    doors = [(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c in 'DE']
    assert len(doors) == len(warps), (mid, doors, warps)
    check_rows(mid, rows)
    return m

def person(name, what, *lines, sound=None):
    o = dict(name=name, what=what, talks=[dict(acts=say(*lines))])
    if sound: o['sound'] = sound
    return o

# ---------------------------------------------------------------- Kingdom Halls
def kh_builder(title, congs=None, address=None, far=None):
    def build(bid, tid, out_warp, street):
        att = nm(bid); eld = nm(bid, 4)
        lines = [f"Kia ora, welcome to the Kingdom Hall! I'm {att}. Everyone is welcome here, and there's never a collection."]
        if congs: lines.append(f"The {congs} congregations both meet in this hall, at different times through the week.")
        lines.append("We meet in the middle of the week and again at the weekend. Have a seat anywhere you like.")
        rows = ["###########", "#...UUU...#", "#.........#", "#OOO.1.OOO#", "#.........#", "#OOO...OOO#", "#.........#", "#OOO.2.OOO#", "#.Z.......#", "#####E#####"]
        npcs = {'1': dict(name=att, what=f"{att}, an attendant with a warm smile", talks=[dict(acts=say(*lines))]),
                '2': person(eld, f"{eld}, one of the elders, chatting by the back row",
                            "Kia ora! It's lovely to have you. The talk this week is about showing kindness to our neighbours.",
                            "If you ever need a hand getting here, just ask. Someone can always give you a lift.")}
        fx = dict(FIXTURES['kh']); fx['Z'] = ['the literature counter', 'The literature counter, with Bibles in braille and large print you can borrow.']
        nm_ = f"{title}, {address}" if address else title
        intro = "It's a calm, carpeted hall, with rows of padded chairs facing a platform at the front. The literature counter is on your left by the door. The way out is behind you."
        if 'Assembly' in title: intro = intro.replace("a calm, carpeted hall", "a big, calm assembly hall").replace("rows of padded chairs", "long rows of padded seats")
        if far: intro += f" In real life this hall is at {address or 'its own spot'}, about {far} kilometres away."
        return [room(bid, nm_, tid, rows, [out_warp], npcs, intro, fixtures=fx)], 0, nm_
    return build

def load_halls():
    """Every Kingdom Hall OpenStreetMap lists in New Zealand (tools/kh_fetch.py --nz writes data/osm/kingdom_halls_nz.json),
    returned as {'nz': [...]}. Falls back to the older per-town file."""
    p = os.path.join(ROOT, 'data/osm/kingdom_halls_nz.json')
    if os.path.exists(p): return {'nz': json.load(open(p, encoding='utf-8'))}
    p = os.path.join(ROOT, 'data/osm/kingdom_halls.json')
    return json.load(open(p, encoding='utf-8')) if os.path.exists(p) else {}

def all_halls():
    out = []
    for lst in load_halls().values():
        for hl in lst:
            if any(abs(hl['lat'] - s['lat']) < 0.0015 and abs(hl['lon'] - s['lon']) < 0.0015 for s in out): continue
            if abs(hl['lat'] - -35.7316) < 0.002 and abs(hl['lon'] - 174.3116) < 0.002: continue   # Armstrong Avenue, added by hand
            out.append(hl)
    return out

def hall_address(hl):
    a = ' '.join(x for x in [hl.get('number', ''), hl.get('street', '')] if x)
    return a

def hall_where(hl):
    """'157 Park Road, Katikati' or 'Waimate' or 'Naenae, Lower Hutt'."""
    place, city = hl.get('place', ''), hl.get('city', '')
    loc = place if not city or city == place or city.endswith('District') or 'Board' in city else f"{place}, {city}" if place else city
    a = hall_address(hl)
    return ', '.join(x for x in [a, loc] if x)

def hall_name(hl):
    n = hl.get('name') or "Kingdom Hall of Jehovah's Witnesses"
    if 'assembly' in n.lower(): return "Assembly Hall of Jehovah's Witnesses"
    return "Kingdom Hall of Jehovah's Witnesses"

# ---------------------------------------------------------------- Blind Low Vision NZ, 277 Kamo Road
def blv_build(bid, tid, out_warp, street):
    rows = ["#############", "#JJ..R.A.A.G#", "#...........#", "#..1.....2..#", "#...........#", "#OOO.....3..#", "######E######"]
    hana = 'Hana'
    gift = [
        ['say', "Kia ora, {p}! I'm Hana, the adaptive technology adviser. I've been hoping you'd pop in. We've got something for you."],
        ['sound', 'gift_rustle'],
        ['narrate', "Hana sets a long, flat case on the table in front of you and unclips the lid."],
        ['say', "Go on, open it up. It's yours to keep."],
        ['sound', 'gift_open'], ['haptic', 'gift_open'],
        ['narrate', "Inside is an Orbit Reader 40: a slim braille display with forty refreshable cells, a row of keys for brailling, and a little thumb pad for moving around."],
        ['give', 'orbit_reader_40', 1], ['set', 'orbit_reader_gift'], ['sound', 'jin_item'], ['haptic', 'item'],
        ['say', "Run your fingers along it. Every one of those pins pops up and down on its own. A display like this costs about six thousand dollars new, so look after it!"],
        ['say', "It works with your phone, your iPad or your laptop over Bluetooth or USB, and it can read books off a memory card all by itself."],
        ['say', "In the game, open it from your Bag any time and it'll show you in braille where you are."],
    ]
    npcs = {
        '1': person('Ngaire', 'Ngaire, the receptionist at the front desk',
                    "Kia ora, welcome to Blind Low Vision NZ here on Kamo Road. Have a seat, or pop over and see Hana at the tech table.",
                    "We help people who are blind or have low vision with everyday living, getting around and technology."),
        '2': dict(name=hana, what='Hana, the adaptive technology adviser, at the tech table', talks=[
            dict(**{'not': ['orbit_reader_gift']}, acts=gift),
            dict(acts=say("How's the Orbit Reader going, {p}? Try reading a book on it at night: the pins are silent, so you won't wake anyone.",
                          "If it ever needs a charge, the USB-C port is on the left-hand end."))]),
        '3': person('Tom', 'Tom, the orientation and mobility instructor, with a long white cane',
                    "Kia ora! I teach orientation and mobility: getting around safely with a cane or a guide dog.",
                    "Speed bumps, kerbs, driveways: you learn to read them with your feet and your cane. Sounds like you're already a pro!"),
    }
    fx = {'J': ['shelves of braille and talking books', 'Shelves of braille books, talking book players and large-print magazines.'],
          'R': ['the reception desk', 'The reception desk. There is a bowl of mints on it.'],
          'A': ['a demonstration table', 'A table with braille displays, magnifiers and talking scales to try.'],
          'G': ['a display cabinet', 'A cabinet of canes, talking watches and liquid level indicators.'],
          'O': ['a row of waiting chairs', 'You sit for a moment in the waiting area.']}
    intro = ("It's a bright, friendly office. The reception desk is ahead on the left, the tech table with braille displays is ahead on the right, "
             "and waiting chairs are on your left. The way out is behind you.")
    title = "Blind Low Vision NZ, 277 Kamo Road"
    return [room(bid, title, tid, rows, [out_warp], npcs, intro, fixtures=fx)], 0, title

# ---------------------------------------------------------------- Forget Me Not, 119 Boundary Road
def fmn_build(bid, tid, out_warp, street):
    drive = f"{bid}"
    centre = f"{bid}_centre"
    drows = ["hhDhh", "hhvhh", "hhvhh", "hhuhh", "hhvhh", "hhEhh"]
    dnotes = [dict(x=2, y=3, text="Speed bump! Up and over it. Forget Me Not's front door is straight ahead.", sound='speed_bump', haptic='speed_bump'),
              dict(x=2, y=1, text="The front door of Forget Me Not is right in front of you. A wind chime tinkles by the porch.", sound='', haptic='')]
    d = room(drive, "The driveway of Forget Me Not, 119 Boundary Road", tid, drows,
             [dict(to=centre, index=0, name="the front door of Forget Me Not Adult Day Centre"), out_warp], {},
             "You turn off Boundary Road onto the driveway. It runs straight ahead, with a speed bump halfway along.",
             ground='driveway', amb='amb_suburb', indoor=False, notes=dnotes)
    bowls = ['choice', "How hard do you roll your bowl?", [
        ["Gently", [['sound', 'toy_toss'], ['narrate', "Your bowl curls slowly across the mat... and stops just short of the jack. Lovely line, though!"], ['need', 'mood', 10]]],
        ["Medium", [['sound', 'toy_toss'], ['narrate', "Your bowl curves in and gently kisses the jack. A toucher! Everyone claps and Uncle Bill whistles."], ['haptic', 'item'], ['need', 'mood', 20]]],
        ["Firm", [['sound', 'toy_toss'], ['narrate', "Your bowl rockets down the mat, scatters everyone else's and thuds into the end. Laughter all round!"], ['haptic', 'bump'], ['need', 'mood', 15]]]]]
    acts = ['choice', "What would you like to do?", [
        ["Morning tea", [['sound', 'sip'], ['narrate', "Cups and saucers rattle onto the trolley. You have a hot cup of tea and a scone with jam and cream, and someone passes round the ginger crunch."],
                         ['haptic', 'eat'], ['need', 'hunger', 20], ['need', 'thirst', 30], ['need', 'mood', 10]]],
        ["Indoor bowls", [['narrate', "The carpet mat is rolled out down the middle of the room. Margaret sets the jack at the far end and hands you a bowl."], bowls]],
        ["Lunch", [['sound', 'chew'], ['narrate', "Lunch is roast chicken, crispy potatoes, peas and gravy, then trifle for pudding. Nobody says no to seconds."],
                   ['haptic', 'eat'], ['need', 'hunger', 50], ['need', 'thirst', 10], ['need', 'mood', 10]]],
        ["Swing dancing", [['sound', 'jin_levelup'], ['narrate', "Someone puts on a big band record. Uncle Bill takes your hand: rock step, triple step, and a twirl! The whole room is clapping along."],
                           ['haptic', 'evolve'], ['need', 'energy', -10], ['need', 'mood', 25]]],
        ["Just say kia ora", [['say', "Kia ora, {p}! Come back any time, there's always something on."]]]]]
    crows = ["###############", "#LK#..F..A.A..#", "#tt#..........#", "##t#..1...2...#", "#.............#", "#.OOO..A.A..3.#", "#.............#", "#######E#######"]
    npcs = {
        '1': dict(name='Leanne', what='Leanne, the activities coordinator, with a clipboard', talks=[
            dict(**{'not': ['met_forget_me_not']}, acts=say("Kia ora, {p}! Welcome to Forget Me Not. We're an adult day centre: good company, good kai and plenty to do.",
                                                       "Today there's morning tea, indoor bowls, lunch and, if Uncle Bill gets his way, swing dancing.") + [['set', 'met_forget_me_not'], acts]),
            dict(acts=say("Kia ora again, {p}!") + [acts])]),
        '2': person('Margaret', 'Margaret, knitting in a comfy chair',
                    "Kia ora, dear. I've knitted forty-one beanies this winter. Would you like one? Ha!",
                    "The scones here are the best in Tikipunga. Don't tell my daughter."),
        '3': person('Uncle Bill', 'Uncle Bill, tapping his foot to some music',
                    "Swing dancing! That's what keeps me young. Rock step, triple step. Ask Leanne and we'll get the music going.",
                    "Mind that speed bump on the way in. I've told them it's for slowing cars, not for tripping up dancers!"),
    }
    fx = {'O': ['comfy chairs', 'You sink into a comfy armchair. Someone tucks a blanket over your knees.'],
          'A': ['a table', 'A table with a jigsaw puzzle half done.'], 'F': ['the kitchen bench', 'The kitchen bench, with the tea urn bubbling away.']}
    c = room(centre, "Forget Me Not Adult Day Centre, 119 Boundary Road, Tikipunga", tid, crows, [dict(to=drive, index=0, name="the front door, out to the driveway")], npcs,
             "It's warm, bright and busy. Chatter, the clink of cups and a radio playing old songs. The kitchen and toilet are at the back on the left, comfy chairs on your left, and Leanne the coordinator is ahead.",
             ground='carpet', fixtures=fx)
    return [d, c], 1, "Forget Me Not Adult Day Centre, 119 Boundary Road"

# ---------------------------------------------------------------- Rātana office, 31B Arthur Crescent
def ratana_build(bid, tid, out_warp, street):
    rows = ["###########", "#J.R..A.A.#", "#.........#", "#..1...2..#", "#OOO......#", "#####E#####"]
    npcs = {
        '1': person('Mereana', 'Mereana, at the office desk',
                    "Kia ora, nau mai, haere mai! Welcome to the Rātana office here in Taupō, at 31B Arthur Crescent.",
                    "The Rātana movement was started in the 1920s by Tahupōtiki Wiremu Rātana, who was known as a healer and a man of faith.",
                    "Every year in January, people gather at Rātana Pā, near Whanganui, to celebrate his birthday. The brass bands are something else!"),
        '2': person('Matua Rewi', 'Matua Rewi, a kaumātua with a cup of tea',
                    "Kia ora, moko. Sit down, sit down. The jug's just boiled.",
                    "We help whānau around Taupō with all sorts: a cup of tea, a chat, forms and phone calls. Everyone's welcome through that door."),
    }
    fx = {'J': ['a bookcase', 'A bookcase of hymn books and photo albums.'], 'R': ['the office desk', 'The office desk, with a phone and a stack of forms.'],
          'A': ['a table', 'A table with a tea tray and a plate of biscuits.'], 'O': ['a row of chairs', 'You sit for a moment. It is warm and welcoming.']}
    title = "The Rātana office, 31B Arthur Crescent"
    return [room(bid, title, tid, rows, [out_warp], npcs,
                 "It's a small, warm office. A desk is ahead on the left, a table with a tea tray on the right, and chairs on your left. The way out is behind you.",
                 fixtures=fx)], 0, title

# ---------------------------------------------------------------- schools
TOPICS = ["We're learning about the water cycle. Evaporation, condensation, precipitation!", "It's reading time. Grab a book from the reading corner.",
          "We're doing times tables. Seven eights are fifty-six!", "We're writing stories about our holidays.", "Kapa haka practice is after lunch.",
          "We're growing beans in cups on the windowsill. Mine's the tallest.", "Today's art is weaving with harakeke.",
          "We're learning about the planets. Saturn's my favourite.", "We're practising our pepeha this week.", "It's science: we're making volcanoes with baking soda."]
CLASS_FX = {'G': ['the whiteboard', 'The whiteboard. Someone has drawn a smiley face in the corner.'], 'J': ["the teacher's desk", "The teacher's desk, with a mug of pens."],
            'R': ['rows of desks', 'Rows of desks and chairs. A pencil case has been left open.'], 'A': ['the reading corner table', 'The reading corner, with beanbags and books.']}

def classroom(mid, label, school, tid, back, topic_i, teen=False):
    rows = ["###########", "#GGG..J...#", "#....1....#", "#RR.RR.RR.#", "#.........#", "#RR.RR.RR2#", "#.........#", "#####E#####"]
    t = nm(mid); s = nm(mid, 6)
    if s == t: s = nm(mid, 9)
    topics = TOPICS if not teen else ["We're analysing a poem in English today.", "It's maths: simultaneous equations.", "Science: we're testing pH with cabbage water.",
                                      "We're planning our NCEA research projects.", "Digital technology: we're coding a quiz app.", "Te reo Māori class. Kia ora koutou!"]
    npcs = {'1': person(f"Whaea {t}" if not teen else f"Ms {t}", f"{t}, the teacher, at the front of {label}", f"Kia ora! Welcome to {label}.", topics[topic_i % len(topics)]),
            '2': person(s, f"{s}, a student at a desk", "Kia ora! Are you new?" if topic_i % 2 else "Shh, I'm trying to finish before the bell!")}
    return room(mid, f"{label}, {school}", tid, rows, [back], npcs,
                f"{label}. Desks stand in rows facing the whiteboard at the front, and the teacher's desk is up front on the right. The door is behind you.",
                ground='carpet', fixtures=CLASS_FX)

def office_room(mid, school, tid, back, lines):
    rows = ["#########", "#R.R.J..#", "#.......#", "#..1....#", "#OO.....#", "####E####"]
    return room(mid, f"The office, {school}", tid, rows, [back], {'1': person(nm(mid), f"{nm(mid)}, the office manager", *lines)},
                "The school office. The counter is ahead and a few chairs are on your left. The door is behind you.", fixtures=FIXTURES['school'])

def library_room(mid, school, tid, back):
    rows = list(LAYOUTS['library'])
    return room(mid, f"The library, {school}", tid, rows, [back],
                {'1': person(nm(mid), f"{nm(mid)}, the librarian", "Kia ora! Shh, it's silent reading. Just kidding, it's never silent in here.", "We've got braille and audio books too. Just ask."),
                 '2': person(nm(mid, 3), f"{nm(mid, 3)}, a student reading", "This book has a dragon in it. And a taniwha. Best book ever.")},
                "The library. Bookcases stand in rows, and the issues desk is near the door. The door is behind you.", fixtures=FIXTURES['library'])

def hall_room(mid, label, school, tid, back, line):
    rows = list(LAYOUTS['hall'])
    return room(mid, f"{label}, {school}", tid, rows, [back],
                {'1': person(nm(mid), f"{nm(mid)}, setting out chairs", line), '2': person(nm(mid, 2), f"{nm(mid, 2)}, practising on the stage", "Our assembly item is a song. I'm in the front row!")},
                f"{label}. A big wooden floor, rows of chairs and a stage at the front. Your footsteps echo. The door is behind you.", ground='wood', fixtures=FIXTURES['hall'], echo=True)

def campus(bid, tid, out_warp, school, rooms, intro_lead, npcs=None, ground='concrete', indoor=False):
    """A school's grounds as a covered walkway with a door for each room. rooms: list of (label, builder(mid, back))."""
    labels = [r[0] for r in rooms]
    g = arcade(bid, f"{school} grounds", intro_lead, labels, out_warp, tid, ground=ground, amb='amb_suburb', npcs=npcs)
    g['indoor'] = indoor
    maps, targets = [], []
    for k, (label, builder) in enumerate(rooms):
        mid = f"{bid}_{k + 1}"
        built = builder(mid, dict(to=bid, index=k, name=f"the door back out to the {school} grounds"))
        ms = built if isinstance(built, list) else [built]
        maps += ms
        targets.append(dict(to=ms[0]['id'], index=0, name=label))
    finish_arcade(g, targets, out_warp)
    return [g] + maps

def tahara_build(bid, tid, out_warp, street):
    school = "Tahara Primary School"
    rooms = [("the school office", lambda mid, back: office_room(mid, school, tid, back, ["Kia ora! Welcome to Tahara Primary. Visitors sign in here.", "Every classroom is open today, so have a wander. Rooms 1 to 12 are along the walkway."])),
             ("the library", lambda mid, back: library_room(mid, school, tid, back)),
             ("the hall", lambda mid, back: hall_room(mid, "The hall", school, tid, back, "Assembly is on Friday. The juniors are doing a dance."))]
    for n in range(1, 13):
        rooms.append((f"Room {n}", (lambda n: lambda mid, back: classroom(mid, f"Room {n}", school, tid, back, n))(n)))
    maps = campus(bid, tid, out_warp, school, rooms, "Tahara Primary School. You walk in through the gate onto a long covered walkway, with a door for the office, the library, the hall and every classroom.",
                  npcs={'1': person('Mr Hohepa', 'Mr Hohepa, the principal, on duty by the gate', "Kia ora, welcome to Tahara Primary! On the map it's called Tauhara Primary, but you can call us whatever you like.", "Every classroom's open. Go and say kia ora to the kids!")})
    return maps, len(rooms), "Tahara Primary School"

def clifton_build(bid, tid, out_warp, street):
    school = "Clifton School"
    rooms = [("the school office", lambda mid, back: office_room(mid, school, tid, back, ["Kia ora, welcome to Clifton School in Bulls! Visitors sign in here.", "You'll find the classrooms all along the walkway. Everything in Bulls has a pun, so: welcome to a re-markable school!"])),
             ("the library", lambda mid, back: library_room(mid, school, tid, back)),
             ("the hall", lambda mid, back: hall_room(mid, "The hall", school, tid, back, "We're getting ready for the school production. It's going to be legendary."))]
    for n in range(1, 7):
        rooms.append((f"Room {n}", (lambda n: lambda mid, back: classroom(mid, f"Room {n}", school, tid, back, n + 3))(n)))
    return campus(bid, tid, out_warp, school, rooms, "Clifton School. A covered walkway runs past the office, the library, the hall and the classrooms."), len(rooms), "Clifton School, Bulls"

def vrc_room(mid, back, tid):
    rows = ["#############", "#JJJ.JJJ..GG#", "#...........#", "#.RR..1..RR.#", "#...........#", "#.RR..2..A..#", "#...........#", "######E######"]
    npcs = {'1': person('Whaea Robyn', 'Whaea Robyn, the vision teacher, beside a braille writer',
                        "Kia ora, and welcome to the visual resource centre, room C3! This is where students who are blind or have low vision get their work in braille, large print and audio.",
                        "Teachers drop worksheets here and we turn them into braille on the embosser. Maths in braille is my specialty: Nemeth, UEB, the lot.",
                        "Some of our students go out to BLENNZ at Homai for courses, just down Browns Road over the railway bridge."),
            '2': person('Sam', 'Sam, a teacher aide, at the scanner',
                        "Kia ora! I'm scanning a whole novel for Year 11 English. Three hundred pages. Pray for me.",
                        "Have a feel of the tactile diagrams on the table. That one's a map of Aotearoa with the rivers raised up.")}
    fx = {'J': ['shelves of braille and large-print books', 'Shelves of fat braille volumes and large-print books. One braille maths book fills a whole shelf.'],
          'R': ['desks with braille writers', 'Desks with braille writers, a video magnifier and a laptop with a screen reader.'],
          'G': ['the braille embosser', 'The braille embosser. When it prints, it hammers away like a woodpecker on a drum.'],
          'A': ['a table of tactile diagrams', 'A table of raised tactile diagrams and a talking calculator.']}
    return room(mid, "C3, the visual resource centre, Manurewa High School", tid, rows, [back], npcs,
                "C3, the visual resource centre. Shelves of braille books line the back wall, the embosser is in the back right corner, and desks with braille writers fill the room. The door is behind you.",
                fixtures=fx)

def block(bid, tid, out_warp, school, letter, rooms, extra=None, title=None, intro=None, upstairs_name=None):
    labels = [r[0] for r in rooms] + ([extra[0]] if extra else [])
    m = arcade(bid, title or f"{letter} block, {school}", intro or f"{letter} block corridor.", labels, out_warp, tid, ground='tile', echo=True)
    maps, targets = [], []
    for k, (label, builder) in enumerate(rooms):
        mid = f"{bid}_{k + 1}"
        r = builder(mid, dict(to=bid, index=k, name=f"the door back out to the {letter} block corridor"))
        maps.append(r); targets.append(dict(to=r['id'], index=0, name=label))
    if extra: targets.append(extra[1])
    finish_arcade(m, targets, out_warp)
    return [m] + maps

def mhs_build(bid, tid, out_warp, street):
    school = "Manurewa High School"
    def gen_block(letter):
        def b(mid, back):
            rooms = [(f"{letter}{n}", (lambda n: lambda m2, bk: classroom(m2, f"{letter}{n}", school, tid, bk, n, teen=True))(n)) for n in range(1, 5)]
            return block(mid, tid, back, school, letter, rooms)
        return b
    def c_block(mid, back):
        up = f"{mid}_up"
        ground_rooms = []
        for n in range(1, 7):
            if n == 3: ground_rooms.append(("C3, the visual resource centre", lambda m2, bk: vrc_room(m2, bk, tid)))
            else: ground_rooms.append((f"C{n}", (lambda n: lambda m2, bk: classroom(m2, f"C{n}", school, tid, bk, n, teen=True))(n)))
        # the stairs door is the last door before the exit on the ground floor; the upper floor's stairs door is also last
        g = block(mid, tid, back, school, 'C', ground_rooms, extra=("the stairs up to the first floor", dict(to=up, index=6, name="the stairs up to the first floor")),
                  title=f"C block, ground floor, {school}", intro="C block, ground floor. C block is two storeys: the stairs to the first floor are at the far end.")
        up_rooms = [(f"C{n}", (lambda n: lambda m2, bk: classroom(m2, f"C{n}", school, tid, bk, n, teen=True))(n)) for n in range(7, 13)]
        u = block(up, tid, dict(to=mid, index=6, name="the stairs down to the ground floor"), school, 'C', up_rooms,
                  title=f"C block, first floor, {school}", intro="C block, first floor, at the top of the stairs. The floor creaks a little.")
        # the upper floor's "exit" is the stairs: rename it for announcements
        return g + u
    rooms = [("the main office", lambda mid, back: office_room(mid, school, tid, back, ["Kia ora, welcome to Manurewa High School! Visitors sign in here.", "C block is the two-storey one. The visual resource centre is in C3, on the ground floor."])),
             ("the library", lambda mid, back: library_room(mid, school, tid, back)),
             ("the gym", lambda mid, back: hall_room(mid, "The gym", school, tid, back, "Basketball trials are at lunchtime. Bring your shoes!")),
             ("A block", gen_block('A')), ("B block", gen_block('B')), ("C block", c_block), ("D block", gen_block('D'))]
    maps = campus(bid, tid, out_warp, school, rooms, "Manurewa High School. Paths lead from the gate to the main office, the library, the gym and the classroom blocks.",
                  npcs={'1': person('Mr Faleolo', 'Mr Faleolo, a teacher on duty with a whistle', "Kia ora! Off to C block? It's the two-storey one. The VRC is in C3.", "No running in the corridors! Unless it's a fire drill. Then walk quickly.")})
    return maps, len(rooms), "Manurewa High School, 67 Browns Road"

def blennz_build(bid, tid, out_warp, street):
    site = "BLENNZ Homai campus"
    def reception(mid, back):
        rows = ["#########", "#R.R.J..#", "#.......#", "#..1..2.#", "#OO.....#", "####E####"]
        return room(mid, f"Reception, {site}", tid, rows, [back],
                    {'1': person('Mere', 'Mere, the receptionist',
                                 "Kia ora, welcome to BLENNZ, the Blind and Low Vision Education Network, at Homai! Students from all over Aotearoa come here for courses.",
                                 "Manuka hostel is where students stay. Fifteen bedrooms down one long hallway. Bring slippers, the tiles are cold!"),
                     '2': person('Kahu', 'Kahu, a visiting student with a cane', "I came all the way from Gisborne for the technology course. We're learning to use braille displays with our phones.")},
                    "The campus reception. The front desk is ahead. The door is behind you.", fixtures=FIXTURES['office'])
    def learning(mid, back):
        rows = ["#############", "#JJJ.JJJ..GG#", "#...........#", "#.RR..1..RR.#", "#...........#", "#.RR.2...A..#", "######E######"]
        return room(mid, f"The learning centre, {site}", tid, rows, [back],
                    {'1': person('Whaea Lisa', 'Whaea Lisa, a braille and technology teacher',
                                 "Kia ora! This is where we teach braille, screen readers and all the clever tech.", "Today we're practising VoiceOver gestures. Two-finger double tap to answer the phone!"),
                     '2': person('Tevita', 'Tevita, a student at a braille writer', "I just brailled my first full page without a mistake. Chur!")},
                    "The learning centre. Bookcases of braille along the back, desks with braille writers in the middle, and an embosser in the corner. The door is behind you.",
                    fixtures={'J': ['shelves of braille books', 'Shelves of braille books and tactile maps.'], 'R': ['desks with braille writers', 'Desks with braille writers and talking laptops.'],
                              'G': ['the braille embosser', 'The braille embosser, ready to hammer out the next worksheet.'], 'A': ['a tactile map table', 'A raised map of the Homai campus. You trace the path to Manuka hostel.']})
    def om(mid, back):
        rows = ["#########", "#G.G..J.#", "#.......#", "#..1....#", "#.......#", "####E####"]
        return room(mid, f"Orientation and mobility base, {site}", tid, rows, [back],
                    {'1': person('Tom', 'Tom, an orientation and mobility instructor, with a bundle of canes',
                                 "Kia ora! This is the O and M base. We teach cane skills and travel: crossing roads, catching trains, the lot.",
                                 "The railway bridge on Browns Road is a great training route. You can hear the trains underneath and feel the bridge hum.")},
                    "The orientation and mobility base. Racks of long canes are along the back wall. The door is behind you.",
                    fixtures={'G': ['racks of long canes', 'Racks of long white canes, rolling tips and marshmallow tips.'], 'J': ['a desk', 'A desk with a tactile street map.']})
    def hostel(mid, back):
        hall = mid
        labels = [f"Bedroom {n}" for n in range(1, 16)] + ["the lounge and kitchen", "the bathroom"]
        HN = len(corridor(len(labels), 5))   # rows in the hallway (buildings.corridor)
        notes = [dict(x=2, y=HN - 2, text="Manuka hostel. The hallway stretches ahead of you, cold and tiled. Every footstep echoes off the walls.", sound='', haptic=''),
                 dict(x=2, y=HN // 2, text="Halfway down the hallway. It's cold enough to see your breath. Someone's left the heater off again.", sound='', haptic=''),
                 dict(x=2, y=1, text="The far end of the hallway. The echo is loudest here.", sound='', haptic='')]
        m = arcade(hall, "Manuka hostel hallway, BLENNZ Homai", "Manuka hostel: a long, cold, echoey hallway with tiled floors and 15 bedrooms.", labels, back, tid,
                   ground='tile', echo=True, warmth=0.25, notes=notes)
        maps, targets = [], []
        for k in range(15):
            n = k + 1
            rid = f"{hall}_{n}"
            rows = ["#######", "#B..W.#", "#B....#", "#.A...#", "###E###"]
            npcs = {}
            if n in (4, 9, 13):
                s = nm(rid)
                rows = ["#######", "#B..W.#", "#B..1.#", "#.A...#", "###E###"]
                npcs = {'1': person(s, f"{s}, a student unpacking a suitcase",
                                    ["This room's freezing! I've got three blankets and a hot water bottle.", "Kia ora! I'm here for the braille course. My room's the one with the squeaky bed.",
                                     "Can you hear the echo in the hallway? I can tell who's coming by their footsteps."][[4, 9, 13].index(n)])}
            r = room(rid, f"Bedroom {n}, Manuka hostel", tid, rows, [dict(to=hall, index=k, name="the door back out to the hallway")], npcs,
                     f"Bedroom {n}. A single bed is against the left wall, with a wardrobe at the back and a little desk. It's chilly. The door is behind you.",
                     ground='carpet', warmth=0.35, fixtures={'A': ['a little desk', 'A little desk with a lamp.']})
            maps.append(r); targets.append(dict(to=rid, index=0, name=f"Bedroom {n}"))
        lid = f"{hall}_lounge"
        lrows = ["###########", "#F..A..OOO#", "#.........#", "#..1...A..#", "#.........#", "#####E#####"]
        maps.append(room(lid, "Lounge and kitchen, Manuka hostel", tid, lrows, [dict(to=hall, index=15, name="the door back out to the hallway")],
                         {'1': person('Aunty Sina', 'Aunty Sina, the hostel house parent', "Kia ora, darling! Hungry? There's soup on the stove. It's the only warm room in the place!",
                                      "Lights out at half past nine. And yes, I can hear you in that hallway, the echo tells me everything!")},
                         "The lounge and kitchen. It's warm in here. The kitchen bench is on the left, a couch on the right. The door is behind you.",
                         ground='carpet', fixtures={'O': ['the couch', 'A saggy old couch. You sink right in.'], 'A': ['a dining table', 'A dining table with a board game.']}))
        targets.append(dict(to=lid, index=0, name="the lounge and kitchen"))
        bid2 = f"{hall}_bathroom"
        brows = ["#########", "#LKH.LKH#", "#.......#", "####E####"]
        maps.append(room(bid2, "Bathroom, Manuka hostel", tid, brows, [dict(to=hall, index=16, name="the door back out to the hallway")], {},
                         "The bathroom. Toilets, basins and showers along the far wall. The tiles are icy under your feet. The door is behind you.", ground='tile', echo=True, warmth=0.25))
        targets.append(dict(to=bid2, index=0, name="the bathroom"))
        finish_arcade(m, targets, back)
        return [m] + maps
    rooms = [("reception", reception), ("the learning centre", learning), ("the orientation and mobility base", om), ("Manuka hostel", hostel)]
    maps = campus(bid, tid, out_warp, site, rooms, "The BLENNZ Homai campus, the Blind and Low Vision Education Network New Zealand. A path with tactile paving leads past reception, the learning centre, the orientation and mobility base and Manuka hostel.",
                  ground='concrete')
    return maps, len(rooms), "BLENNZ Homai campus, McVilly Road"

# ---------------------------------------------------------------- putting specials on the map
def put(t, lat, lon, street, title, what, build, at=None):
    """Make the frontage square nearest a real position (preferring a street) into a special building."""
    if at:
        px, py = at
    else:
        px, py = t.xy(lat, lon)
    best = None
    for y in range(1, t.H - 1):
        for x in range(1, t.W - 1):
            if t.rows[y][x] != 'h' or (x, y) in t.taken: continue
            f = t.front_of(x, y, prefer=street)
            if not f: continue
            c = math.hypot(x + 0.5 - px, y + 0.5 - py) + (0 if (not street or f[2] == street) else 4)
            if best is None or c < best[0]: best = (c, (x, y), f)
    assert best, (t.tid, title)
    b = t.new_building(best[1], best[2], dict(name=title, word='special', cat='special'))
    b['special'] = dict(build=build, title=title, what=what)
    return b

def railway_bridge(t, street='Browns Road', fallback_lon=174.8756):
    """Mark where a street crosses the railway as a bridge, with a spoken note and a haptic."""
    cells = set()
    for e in t.osm['elements']:
        if e.get('tags', {}).get('railway') == 'rail' and 'geometry' in e:
            pts = [t.xy(p['lat'], p['lon']) for p in e['geometry']]
            for a, b in zip(pts, pts[1:]):
                n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 3) + 1
                for i in range(n + 1):
                    cells.add((int(a[0] + (b[0] - a[0]) * i / n), int(a[1] + (b[1] - a[1]) * i / n)))
    road = [(x, y) for y in range(t.H) for x in range(t.W) if t.street_at(x, y) == street and t.rows[y][x] in 'rpk']
    cross = [c for c in road if c in cells]
    if not cross:
        fx, _ = t.xy(-37.0136, fallback_lon)
        c0 = min(road, key=lambda c: abs(c[0] - fx))
        cross = [c0]
    # include the squares either side so the bridge is three squares long
    cross = sorted(set(cross))
    xs = sorted(cross)
    span = set(xs)
    for (x, y) in xs:
        for dx in (-1, 1):
            if (x + dx, y) in road: span.add((x + dx, y))
    for (x, y) in span:
        if t.rows[y][x] in 'rpk': t.rows[y][x] = 'b'
    span = sorted(span)
    t.o['notes'].append(dict(x=span[0][0], y=span[0][1], text="The railway bridge on Browns Road. Your footsteps ring hollow, and you can feel a faint hum: the railway line runs underneath.", sound='step_metal_1', haptic='ramp'))
    t.o['notes'].append(dict(x=span[-1][0], y=span[-1][1], text="The railway bridge on Browns Road. Below you, the tracks run north to Manurewa and south to Papakura.", sound='step_metal_1', haptic='ramp'))
    return span

MANUAL = {
    'raumanga': {'Whangārei i-SITE': ('visitor centre', 'office'), 'The Press café': ('café', 'cafe'), 'Four Square': ('supermarket', 'big'),
                 'Otaika Dairy': ('dairy', 'dairy'), 'Otaika Pharmacy': ('pharmacy', 'pharmacy'), 'Raumanga Medical Centre': ('medical centre', 'health'),
                 'Church in Whangarei': ('church', 'worship'), 'NorthTec Raumanga Campus': ('campus', 'school')},
}

def manual_unit(tid, name):
    m = MANUAL.get(tid, {})
    if name in m:
        w, c = m[name]
        return dict(name=name, word=w, cat=c, xy=(0, 0), score=5)
    return None

MAP_CENTRES = None
STREET_KM = 6.5   # a hall this close to a street map's centre goes on that map

def hall_town(hl, towns):
    """Which street map a hall belongs to: the nearest map centre (each hall appears once)."""
    from town_config import TOWNS as TC
    best = None
    for tid, cfg in TC.items():
        if tid == 'raumanga': continue
        lat, lon = cfg['center']
        d = math.hypot((hl['lat'] - lat) * 110.54, (hl['lon'] - lon) * 111.32 * math.cos(math.radians(lat)))
        if best is None or d < best[0]: best = (d, tid)
    return best

def for_town(t):
    tid = t.tid
    out = dict(buildings=[], covers=[], maps=[])
    halls = load_halls()
    seen_halls = []
    def add(fn): out['buildings'].append(dict(place_fn=fn))
    # Kingdom Halls listed near this map, each on exactly one map.
    if t.osm:
        for hl in all_halls():
            if True:
                d, home = hall_town(hl, None)
                if home != tid or d > STREET_KM: continue
                seen_halls.append(hl)
                addr = hall_where(hl)
                x, y = t.xy(hl['lat'], hl['lon'])
                inside = 1 <= x < t.W - 1 and 1 <= y < t.H - 1
                what = "the Kingdom Hall of Jehovah's Witnesses" + (f", {addr}" if addr else '') + ('' if inside else " (in real life it's a little further out; here it's at the edge of the map)")
                add((lambda hl, addr, what: lambda tt: put(tt, hl['lat'], hl['lon'], hl.get('street') or None, "Kingdom Hall" + (f", {addr}" if addr else ''), what,
                                                         kh_builder(hall_name(hl), address=addr or None)))(hl, addr, what))
        out['covers'].append('Kingdom Hall')
    if tid == 'whangarei_city':
        add(lambda tt: put(tt, -35.7316, 174.3116, 'Maunu Road', "Kingdom Hall, 1 Armstrong Avenue",
                           "the Kingdom Hall of Jehovah's Witnesses at 1 Armstrong Avenue, shared by the Maunu and Onerahi congregations (Armstrong Avenue is just west of the map, off Maunu Road)",
                           kh_builder("Kingdom Hall of Jehovah's Witnesses", congs="Maunu and Onerahi", address="1 Armstrong Avenue")))
    if tid == 'tikipunga':
        out['covers'] += ['Blind Foundation', 'Forget Me Not']
        add(lambda tt: put(tt, -35.6955, 174.3115, 'Kamo Road', "Blind Low Vision NZ, 277 Kamo Road", "Blind Low Vision NZ, the Whangārei office at 277 Kamo Road", blv_build))
        add(lambda tt: put(tt, -35.6867, 174.3340, 'Boundary Road', "Forget Me Not Adult Day Centre, 119 Boundary Road",
                           "Forget Me Not Adult Day Centre, 119 Boundary Road. Up the driveway and over the speed bump", fmn_build))
    if tid == 'taupo_hilltop':
        out['covers'] += ['Tauhara Primary']
        add(lambda tt: put(tt, -38.6995, 176.1061, 'Arthur Crescent', "The Rātana office, 31B Arthur Crescent", "the Rātana office, 31B Arthur Crescent", ratana_build))
        add(lambda tt: put(tt, -38.6921, 176.1003, 'Crown Road', "Tahara Primary School", "Tahara Primary School (on the map, Tauhara Primary School). Every classroom is open", tahara_build))
    if tid == 'bulls':
        out['covers'] += ['Clifton School']
        add(lambda tt: put(tt, -40.1802, 175.3791, 'Clifton Street', "Clifton School", "Clifton School, the primary school on Clifton Street", clifton_build))
    if tid == 'manurewa':
        out['covers'] += ['Manurewa High', 'Blind and Low Vision Education Network', 'BLENNZ', 'Homai Campus']
        def mr(tt):
            railway_bridge(tt)
            put(tt, -37.0103, 174.8821, 'Browns Road', "Manurewa High School", "Manurewa High School, 67 Browns Road. C block has two storeys; the visual resource centre is in C3", mhs_build)
            st = 'McVilly Road' if 'McVilly Road' in tt.streets else 'Browns Road'
            put(tt, -37.0143, 174.8723, st, "BLENNZ Homai campus", "the Blind and Low Vision Education Network New Zealand, Homai campus, with Manuka hostel. West along Browns Road, over the railway bridge", blennz_build)
        add(mr)
    return out

# ---------------------------------------------------------------- the original story towns
TOWN_NAMES_ = {'whangarei': 'Whangārei', 'auckland': 'Auckland', 'rotorua': 'Rotorua', 'tongariro': 'Tongariro', 'wellington': 'Wellington',
               'kaikoura': 'Kaikōura', 'fiordland': 'Fiordland', 'rakiura': 'Rakiura'}
STORY_KH = (13, 3)       # the square in the shared town layout (tools/maps.py) that becomes the Kingdom Hall

def story_halls():
    """Every hall that isn't on a street map goes to the nearest story town: {town: [(km, hall), ...]}."""
    from kh_fetch import STORY
    out = {}
    for hl in all_halls():
        d, home = hall_town(hl, None)
        if d <= STREET_KM: continue
        best = min((math.hypot((hl['lat'] - lat) * 110.54, (hl['lon'] - lon) * 111.32 * math.cos(math.radians(lat))), tid) for tid, (lat, lon) in STORY.items())
        out.setdefault(best[1], []).append((best[0], hl))
    for v in out.values(): v.sort(key=lambda t: (t[1].get('place', ''), t[0]))
    return out

def write_story():
    """data/interiors/story.json: the Kingdom Halls reached from the story towns. One hall gets its own door; several share
    a hallway with a door for each hall (the halls themselves are spread around the region in real life)."""
    ents, maps = [], []
    for tid, lst in sorted(story_halls().items()):
        x, y = STORY_KH
        out_warp = dict(to=tid, at=[x, y + 1], name="the door out to the street")
        tname = TOWN_NAMES_.get(tid, tid.title())
        if len(lst) == 1:
            km, hl = lst[0]
            addr = hall_where(hl)
            bid = f"{tid}_kh"
            ms, idx, title = kh_builder(hall_name(hl), address=addr or None, far=round(km))(bid, tid, out_warp, '')
            maps += ms
            ents.append(dict(map=tid, x=x, y=y, to=bid, index=idx, front=[x, y + 1], name=title,
                             what=f"the {hall_name(hl)}, {addr} (in real life it's about {round(km)} kilometres from {tname}; here its door is in town)"))
            continue
        hall = f"{tid}_kh"
        labels = [f"{hall_name(hl).replace(' of Jehovah' + chr(39) + 's Witnesses', '')}, {hall_where(hl)}" for km, hl in lst]
        title = f"Kingdom Halls of the {tname} region"
        m = arcade(hall, title, f"A quiet carpeted hallway with a door for each of the {len(lst)} Kingdom Halls in this part of the country. In real life they're spread around the region; here they're all a short walk away.",
                   labels, out_warp, tid, ground='carpet')
        targets = []
        for k, (km, hl) in enumerate(lst):
            bid = f"{hall}_{k + 1}"
            ms, idx, t2 = kh_builder(hall_name(hl), address=hall_where(hl) or None, far=round(km))(bid, tid, dict(to=hall, index=k, name="the door back to the hallway"), '')
            maps += ms
            targets.append(dict(to=bid, index=idx, name=labels[k]))
        finish_arcade(m, targets, out_warp)
        maps.append(m)
        ents.append(dict(map=tid, x=x, y=y, to=hall, index=len(lst), front=[x, y + 1], name=title, what=f"a hallway with doors to the {len(lst)} Kingdom Halls of the {tname} region"))
    json.dump(dict(town='story', attribution='Kingdom Hall names and positions from OpenStreetMap data, (c) OpenStreetMap contributors, ODbL 1.0. Interiors invented for the game.',
                   entrances=ents, maps=maps), open(os.path.join(ROOT, 'data/interiors/story.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=0, separators=(',', ':'))
    return {k: len(v) for k, v in sorted(story_halls().items())}
