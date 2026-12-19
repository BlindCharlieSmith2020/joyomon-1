# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1 1.3.0: every shop and building you can go into.

Reads the street towns (data/towns/<id>.json, written by osm_towns.py and handmade_towns.py) and the raw OpenStreetMap
data beside them (data/osm/<id>.json), and:
  * turns each named shop, office, church, school and other building OpenStreetMap lists into a building square (Y)
    on the street frontage nearest its real position. Where a block is too crowded for one square each, neighbours
    share a square: walking in takes you to an arcade hallway with a door for each business;
  * writes data/interiors/<id>.json: every interior map (rows, people and what they say, sounds, spoken intro), plus
    the entrances (which building square leads where, and the street square you come back out onto);
  * adds the hand-made special places (Blind Low Vision NZ at 277 Kamo Road, Forget Me Not, the Kingdom Halls, the
    Ratana office, Tahara Primary, Clifton School, Manurewa High School, BLENNZ Homai and Manuka hostel) from
    tools/specials.py.
Interior layouts, people and lines are invented by this script; names, streets and positions are real
(c) OpenStreetMap contributors, ODbL 1.0. Run after osm_towns.py / handmade_towns.py and before maps.py.
The towns are restored from 'baseRows' / 'basePlaces' first, so running it again gives the same result.
"""
import json, math, os, sys, hashlib
from collections import deque
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from town_config import TOWNS

STREET_CHARS = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!$%&()*+,-/:;<=>?@[]^_`{|}~'
SOLID = set('#T^~gfSLHKBFC$QPWAhYGORJZU0123456789')
WALK_STREET = set('rupkvxzcb.,:="_tm')

MUSIC = {'whangarei_city': 'mus_whangarei_city', 'raumanga': 'mus_whangarei_city', 'whau_valley': 'mus_whangarei_city',
         'tikipunga': 'mus_whangarei_city', 'taupo': 'mus_plateau', 'taupo_hilltop': 'mus_plateau', 'waitahanui': 'mus_plateau',
         'tepuke': 'mus_bayofplenty', 'tauranga': 'mus_bayofplenty', 'taihape': 'mus_rangitikei', 'mangaweka': 'mus_rangitikei',
         'bulls': 'mus_rangitikei', 'opunake': 'mus_taranaki', 'nelson': 'mus_nelson', 'christchurch': 'mus_christchurch',
         'manurewa': 'mus_auckland', 'auckland': 'mus_auckland', 'rotorua': 'mus_rotorua', 'tongariro': 'mus_tongariro',
         'wellington': 'mus_wellington', 'kaikoura': 'mus_kaikoura', 'fiordland': 'mus_fiordland', 'rakiura': 'mus_rakiura'}
TOWN_OF = {'whangarei_city': 'whangarei', 'raumanga': 'whangarei', 'whau_valley': 'whangarei', 'tikipunga': 'whangarei',
           'taupo_hilltop': 'taupo'}
GROUP_CAP = 10

def town_of(tid):
    return TOWN_OF.get(tid, tid)

def h(s):
    return int(hashlib.sha1(s.encode()).hexdigest()[:8], 16)

def a_an(w):
    return ('an ' if w[0].lower() in 'aeiou' else 'a ') + w

def join_and(xs):
    xs = list(xs)
    if len(xs) <= 1: return ''.join(xs)
    return ', '.join(xs[:-1]) + ' and ' + xs[-1]

# ---------------------------------------------------------------- what a building is
SHOP_WORDS = {
    'supermarket': ('supermarket', 'big'), 'convenience': ('dairy', 'dairy'), 'bakery': ('bakery', 'food'), 'butcher': ('butcher', 'food'),
    'greengrocer': ('fruit and vegetable shop', 'food'), 'deli': ('delicatessen', 'food'), 'alcohol': ('bottle store', 'shop'),
    'clothes': ('clothing shop', 'clothes'), 'shoes': ('shoe shop', 'clothes'), 'books': ('bookshop', 'books'), 'stationery': ('stationery shop', 'books'),
    'hairdresser': ('hairdresser', 'hair'), 'beauty': ('beauty salon', 'hair'), 'chemist': ('chemist', 'pharmacy'),
    'optician': ('optometrist', 'health'), 'hearing_aids': ('hearing clinic', 'health'), 'mobile_phone': ('phone shop', 'tech'),
    'electronics': ('electronics shop', 'tech'), 'computer': ('computer shop', 'tech'), 'hardware': ('hardware store', 'big'),
    'doityourself': ('hardware store', 'big'), 'department_store': ('department store', 'big'), 'mall': ('shopping centre', 'big'),
    'variety_store': ('variety store', 'shop'), 'gift': ('gift shop', 'shop'), 'jewelry': ('jewellery shop', 'shop'),
    'florist': ('florist', 'shop'), 'charity': ('op shop', 'clothes'), 'second_hand': ('second-hand shop', 'clothes'),
    'furniture': ('furniture shop', 'big'), 'car': ('car yard', 'shop'), 'car_repair': ('car repair workshop', 'workshop'),
    'tyres': ('tyre shop', 'workshop'), 'bicycle': ('bike shop', 'workshop'), 'sports': ('sports shop', 'shop'),
    'outdoor': ('outdoor shop', 'shop'), 'toys': ('toy shop', 'shop'), 'music': ('music shop', 'shop'),
    'musical_instrument': ('music shop', 'shop'), 'pet': ('pet shop', 'pet'), 'travel_agency': ('travel agent', 'office'),
    'laundry': ('laundromat', 'shop'), 'dry_cleaning': ('dry cleaner', 'shop'), 'tattoo': ('tattoo studio', 'hair'),
    'e-cigarette': ('vape shop', 'shop'), 'tobacco': ('tobacconist', 'shop'), 'art': ('art shop', 'shop'), 'frame': ('framing shop', 'shop'),
    'craft': ('craft shop', 'shop'), 'fabric': ('fabric shop', 'shop'), 'houseware': ('homeware shop', 'shop'),
    'kitchen': ('kitchen shop', 'shop'), 'cosmetics': ('cosmetics shop', 'shop'), 'perfumery': ('perfume shop', 'shop'),
    'confectionery': ('lolly shop', 'food'), 'chocolate': ('chocolate shop', 'food'), 'ice_cream': ('ice cream shop', 'food'),
    'seafood': ('fish shop', 'food'), 'wine': ('wine shop', 'shop'), 'garden_centre': ('garden centre', 'big'),
    'massage': ('massage clinic', 'hair'), 'video_games': ('games shop', 'tech'), 'copyshop': ('print shop', 'office'),
    'pawnbroker': ('pawn shop', 'shop'), 'bag': ('bag shop', 'clothes'), 'medical_supply': ('medical supplies shop', 'pharmacy'),
    'nutrition_supplements': ('health food shop', 'food'), 'health_food': ('health food shop', 'food'), 'appliance': ('appliance shop', 'tech'),
    'bed': ('bed shop', 'big'), 'paint': ('paint shop', 'shop'), 'motorcycle': ('motorbike shop', 'workshop'), 'farm': ('farm supplies store', 'big'),
    'country_store': ('farm supplies store', 'big'), 'trade': ('trade supplies store', 'big'), 'electrical': ('electrical shop', 'tech'),
    'hifi': ('hi-fi shop', 'tech'), 'lottery': ('Lotto shop', 'shop'), 'newsagent': ('newsagent', 'books'), 'ticket': ('ticket office', 'office'),
}
AMENITY = {
    'cafe': ('café', 'cafe'), 'restaurant': ('restaurant', 'cafe'), 'fast_food': ('takeaway shop', 'cafe'), 'pub': ('pub', 'pub'),
    'bar': ('bar', 'pub'), 'ice_cream': ('ice cream shop', 'cafe'), 'food_court': ('food court', 'cafe'), 'biergarten': ('beer garden', 'pub'),
    'nightclub': ('nightclub', 'pub'), 'bank': ('bank', 'bank'), 'bureau_de_change': ('money exchange', 'bank'), 'money_transfer': ('money transfer shop', 'bank'),
    'pharmacy': ('pharmacy', 'pharmacy'), 'doctors': ('medical centre', 'health'), 'dentist': ('dental clinic', 'health'),
    'clinic': ('clinic', 'health'), 'hospital': ('hospital', 'health'), 'veterinary': ('vet clinic', 'health'),
    'library': ('library', 'library'), 'school': ('school', 'school'), 'college': ('campus', 'school'), 'university': ('university campus', 'school'),
    'kindergarten': ('kindergarten', 'kindy'), 'childcare': ('childcare centre', 'kindy'), 'music_school': ('music school', 'school'),
    'driving_school': ('driving school', 'office'), 'language_school': ('language school', 'school'), 'prep_school': ('tutoring centre', 'school'),
    'community_centre': ('community centre', 'hall'), 'social_facility': ('community service', 'office'), 'social_centre': ('social club', 'hall'),
    'place_of_worship': ('church', 'worship'), 'post_office': ('post shop', 'bank'), 'police': ('police station', 'civic'),
    'fire_station': ('fire station', 'civic'), 'townhall': ('council building', 'civic'), 'courthouse': ('courthouse', 'civic'),
    'theatre': ('theatre', 'theatre'), 'cinema': ('cinema', 'theatre'), 'arts_centre': ('arts centre', 'hall'),
    'events_venue': ('events venue', 'hall'), 'conference_centre': ('conference centre', 'hall'), 'marketplace': ('market hall', 'hall'),
    'casino': ('casino', 'pub'), 'gambling': ('TAB', 'pub'), 'internet_cafe': ('internet café', 'tech'), 'studio': ('studio', 'office'),
    'bus_station': ('bus station', 'civic'), 'fuel': ('petrol station', 'shop'), 'car_rental': ('car rental office', 'office'),
    'public_building': ('public building', 'civic'), 'training': ('training centre', 'school'), 'coworking_space': ('shared office', 'office'),
    'post_depot': ('courier depot', 'office'), 'nursing_home': ('rest home', 'health'), 'dojo': ('martial arts studio', 'sports'),
    'clubhouse': ('clubhouse', 'hall'), 'exhibition_centre': ('exhibition centre', 'hall'), 'mortuary': None, 'grave_yard': None,
}
TOURISM = {'museum': ('museum', 'museum'), 'gallery': ('gallery', 'museum'), 'hotel': ('hotel', 'lodging'), 'motel': ('motel', 'lodging'),
           'hostel': ('backpackers', 'lodging'), 'guest_house': ('guest house', 'lodging'), 'apartment': ('holiday apartments', 'lodging'),
           'information': ('visitor centre', 'office'), 'aquarium': ('aquarium', 'museum')}
LEISURE = {'sports_centre': ('sports centre', 'sports'), 'fitness_centre': ('gym', 'sports'), 'bowling_alley': ('bowling alley', 'sports'),
           'dance': ('dance studio', 'sports'), 'escape_game': ('escape room', 'hall'), 'amusement_arcade': ('games arcade', 'tech'),
           'sports_hall': ('sports hall', 'sports'), 'swimming_pool': ('swimming pool', 'sports')}
HEALTH = {'physiotherapist': ('physiotherapy clinic', 'health'), 'optometrist': ('optometrist', 'health'), 'dentist': ('dental clinic', 'health'),
          'doctor': ('medical centre', 'health'), 'pharmacy': ('pharmacy', 'pharmacy'), 'podiatrist': ('podiatrist', 'health'),
          'psychotherapist': ('counselling service', 'office'), 'counselling': ('counselling service', 'office'), 'audiologist': ('hearing clinic', 'health')}

def classify(t):
    """(word, category) for a named OpenStreetMap feature you could walk into, or None."""
    name = t.get('name', '')
    if not name or len(name) > 60: return None
    if t.get('amenity') == 'place_of_worship':
        txt = (name + ' ' + t.get('denomination', '')).lower()
        if 'kingdom hall' in txt or 'jehovah' in txt: return ('Kingdom Hall', 'kh')
        if 'marae' in txt: return None
        return ('church', 'worship')
    if 'shop' in t:
        v = t['shop']
        if v in ('vacant', 'no', 'yes') and v != 'yes': return None
        return SHOP_WORDS.get(v, ((v.replace('_', ' ') + ' shop') if v != 'yes' else 'shop', 'shop'))
    if 'amenity' in t:
        v = t['amenity']
        if v in AMENITY: return AMENITY[v]
        return None
    if 'healthcare' in t:
        return HEALTH.get(t['healthcare'], ('health service', 'health'))
    if 'tourism' in t:
        return TOURISM.get(t['tourism'])
    if 'leisure' in t:
        return LEISURE.get(t['leisure'])
    if 'office' in t:
        v = t['office']
        words = {'government': 'government office', 'lawyer': 'law firm', 'accountant': 'accountants', 'estate_agent': 'real estate agent',
                 'insurance': 'insurance office', 'company': 'company office', 'ngo': 'community organisation', 'association': 'association office',
                 'employment_agency': 'employment agency', 'architect': 'architects', 'it': 'IT company', 'newspaper': 'newspaper office',
                 'financial': 'finance office', 'tax_advisor': 'tax advisers', 'educational_institution': 'education office', 'charity': 'charity office'}
        return (words.get(v, 'office'), 'office')
    if 'craft' in t:
        return (t['craft'].replace('_', ' ') + ' workshop', 'workshop')
    if t.get('railway') == 'station':
        return ('railway station', 'civic')
    if 'building' in t and t.get('building') not in ('house', 'residential', 'garage', 'shed', 'roof', 'apartments'):
        return ('building', 'office')
    return None

SCORE = {'big': 9, 'kh': 9, 'school': 8, 'library': 8, 'museum': 8, 'theatre': 7, 'civic': 7, 'health': 6, 'hall': 6, 'worship': 6,
         'lodging': 5, 'sports': 5, 'pharmacy': 5, 'bank': 5, 'cafe': 4, 'pub': 4, 'food': 4, 'dairy': 4, 'kindy': 4,
         'shop': 3, 'clothes': 3, 'books': 3, 'tech': 3, 'hair': 3, 'pet': 3, 'workshop': 2, 'office': 2}

# ---------------------------------------------------------------- people and lines
NAMES = ['Aroha', 'Mere', 'Hemi', 'Tama', 'Priya', 'Wei', 'Sione', 'Losa', 'Jack', 'Olivia', 'Ngaire', 'Raj', 'Kiri', 'Ben', 'Mei',
         'Tui', 'Manu', 'Grace', 'Liam', 'Ana', 'Rawiri', 'Hana', 'Arjun', 'Sophie', 'Tevita', 'Moana', 'Isla', 'Noah', 'Wiremu',
         'Ruby', 'Jin', 'Fetu', 'Charlotte', 'Rangi', 'Mia', 'Lucas', 'Anahera', 'Daniel', 'Leilani', 'Kahu', 'Emma', 'Hoani']

def nm(key, k=0):
    return NAMES[(h(key) + k * 7) % len(NAMES)]

SHOP_LINES = {
    'supermarket': "Trolleys are by the door, and the specials are at the end of each aisle.",
    'dairy': "Pies are in the warmer and the cold drinks are in the fridge. Lotto tickets at the counter.",
    'bakery': "The pies came out of the oven ten minutes ago. Steak and cheese is the favourite.",
    'butcher': "Fresh sausages today, and the mince is lovely and lean.",
    'fruit and vegetable shop': "Feijoas are in season, and the kūmara is sweet as.",
    'bookshop': "New releases are on the front table. We can order in large print or audio editions too.",
    'clothing shop': "The fitting rooms are at the back. Let me know if you need a different size.",
    'op shop': "Everything here is donated, and every sale helps the community.",
    'shoe shop': "Have a seat and I'll measure your feet. Comfort first!",
    'hairdresser': "Take a seat. A trim, or something new today?",
    'pharmacy': "Prescriptions are at the back counter. Need something for your Joyomon too? We stock salves.",
    'chemist': "Prescriptions are at the back counter. We stock salves and sprays for your Joyomon, too.",
    'phone shop': "Phones, chargers and cases. The new models are on the wall.",
    'hardware store': "Paint's in aisle three, garden in the yard out back, and the sausage sizzle's on Saturday.",
    'bottle store': "ID please if you're buying. Soft drinks are in the fridge by the door.",
    'pet shop': "We've got food and toys for pets. Joyomon food too, if you ask nicely.",
    'florist': "Smell those roses! Flowers for someone special?",
    'laundromat': "Machines take coins or card. The dryers on the end are the hottest.",
    'petrol station': "Pump number three is out of order. Pies and drinks are inside.",
    'vape shop': "We only sell to adults, so I'll need to see ID.",
    'department store': "Homewares upstairs, clothing on the ground floor.",
    'shopping centre': "The food court's in the middle, and the toilets are by the lifts.",
    'gift shop': "Souvenirs, cards and wee treasures. Gift wrapping is free.",
    'optometrist': "Eye tests are by appointment, but you're welcome to try on frames.",
}
CAT_INTRO = {
    'big': "It's a big, bright store with long aisles. Trolley wheels squeak and the checkout beeps. The counter is near the door",
    'shop': "Shelves and stands fill the shop, with the counter near the door",
    'clothes': "Racks of clothes fill the shop, with the counter near the door",
    'books': "Shelves of books line the walls, with the counter near the door",
    'tech': "Gadgets glow on the shelves and the counter is near the door",
    'pet': "There's a smell of hay and pet food. The counter is near the door",
    'hair': "Music plays and scissors snip. Chairs face the mirrors, with the counter near the door",
    'workshop': "It smells of oil and metal. A radio plays in the workshop, and the counter is near the door",
    'food': "It smells wonderful in here. The counter is near the door",
    'dairy': "A fridge hums, and the pie warmer glows by the counter",
    'cafe': "Cups clink and the coffee machine hisses. The counter is ahead, with tables around you",
    'pub': "There's a low hum of chatter and clinking glasses. The bar is ahead, with tables around you",
    'pharmacy': "It's quiet and bright, with shelves of medicines and the prescription counter near the door",
    'health': "It's a calm waiting room with rows of chairs and a reception desk",
    'office': "It's a quiet office with a reception desk and a few chairs",
    'bank': "It's a quiet banking hall with a counter and a few chairs",
    'civic': "It's a public building with a front counter and rows of chairs",
    'worship': "It's a peaceful place, with rows of seats facing the front",
    'kh': "It's a calm, carpeted hall, with rows of chairs facing a platform at the front",
    'library': "It's quiet. Bookcases stand in rows, and the issues desk is near the door",
    'school': "It's the school office and hall, with rows of chairs",
    'kindy': "Little chairs and tables everywhere, and lots of happy noise",
    'hall': "It's a big hall with rows of chairs and a stage at the front",
    'theatre': "Rows of seats slope down towards the stage",
    'museum': "Display cases stand in rows. Voices are hushed",
    'lodging': "It's a reception with a desk and a couple of comfy chairs",
    'sports': "Your footsteps squeak on the floor, and a ball thuds somewhere",
}
CAT_STAFF = {
    'big': ('the staff member at the checkout', "Kia ora! Can I help you find anything?"),
    'shop': ('the shopkeeper behind the counter', "Kia ora! Have a look around."),
    'clothes': ('the shop assistant by the counter', "Kia ora! Just browsing? Let me know if you need a hand."),
    'books': ('the bookseller by the counter', "Kia ora! Looking for anything in particular?"),
    'tech': ('the tech by the counter', "Kia ora! Need a hand with anything?"),
    'pet': ('the shop assistant with a bag of pet food', "Kia ora! Our shop cat is asleep in the window."),
    'hair': ('the stylist with a comb', "Kia ora! Take a seat if you'd like."),
    'workshop': ('the mechanic wiping their hands', "Gidday! Be with you in a sec."),
    'food': ('the person behind the counter', "Kia ora! What can I get you?"),
    'dairy': ('the dairy owner', "Kia ora! What can I get you?"),
    'cafe': ('the person at the counter', "Kia ora! What can I get for you today?"),
    'pub': ('the bar staff member', "Kia ora! Food's served till nine. Soft drinks are on tap."),
    'pharmacy': ('the pharmacist at the counter', "Kia ora! How can I help today?"),
    'health': ('the receptionist at the front desk', "Kia ora, welcome. Have a seat and we'll call your name."),
    'office': ('the receptionist at the front desk', "Kia ora! How can I help?"),
    'bank': ('the teller at the counter', "Kia ora! How can I help you today?"),
    'civic': ('the person at the front counter', "Kia ora! What can I do for you?"),
    'worship': ('a friendly person by the door', "Kia ora, welcome. You're welcome to sit for a while."),
    'kh': ('an attendant by the door', "Kia ora, welcome to the Kingdom Hall! Everyone is welcome here."),
    'library': ('the librarian at the issues desk', "Kia ora! Audiobooks and large print are just over there."),
    'school': ('the school office manager', "Kia ora! Visitors sign in here, please."),
    'kindy': ('a teacher sitting on a tiny chair', "Kia ora! The children are making playdough today."),
    'hall': ('the caretaker', "Kia ora! There's a group on later, but you're welcome to look around."),
    'theatre': ('the usher', "Kia ora! The show starts soon. Take any seat."),
    'museum': ('the host at the front desk', "Kia ora, welcome! Entry is free for locals. Ask if you'd like the audio guide."),
    'lodging': ('the receptionist', "Kia ora! Checking in? Our rooms are just through the back."),
    'sports': ('the person at the front desk', "Kia ora! Classes are on the board."),
}
CUSTOMERS = {
    'cafe': ["The cheese scones here are huge. Get one!", "I come here every morning. Same table, same flat white."],
    'pub': ["The quiz night here is tough. We came third last week.", "Great fish and chips. Proper battered, none of that crumbed stuff."],
    'big': ["I only came in for milk, and look at my trolley now.", "The bakery section smells amazing."],
    'health': ["I've been waiting a while, but they're lovely here.", "Don't forget to drink plenty of water, eh."],
    'worship': ["It's peaceful in here, isn't it?"],
    'kh': ["Kia ora! It's good to see a new face. Will you sit with us?", "The talk last week was about being kind to one another. It really stuck with me."],
    'library': ["Shh! Just kidding. The book club meets here on Tuesdays.", "They've got a whole shelf of audiobooks. Brilliant."],
    'sports': ["Leg day. Never again. Until Thursday."],
    'museum': ["Have you seen the old photos of the town? It's changed so much."],
    'school': ["Mum's just signing me in. I had the dentist."],
    'kindy': ["I made a Joyomon out of playdough! It's a kiwi. Or a potato."],
    'lodging': ["We're here for the week. Lovely spot."],
    'shop': ["I always find something I didn't know I needed in here."],
}
FIXTURES = {
    'big': {'G': ['shelves', 'Shelves stacked with tins, packets and boxes, all neatly lined up.'], 'Z': ['the checkout', 'The checkout. The scanner beeps away.']},
    'shop': {'G': ['shelves', 'Shelves of things for sale. You run your hand along them.'], 'Z': ['the counter', 'The shop counter, with a card reader on it.']},
    'clothes': {'G': ['racks of clothes', 'Racks of clothes. The fabric is soft, and the hangers clack together.'], 'Z': ['the counter', 'The counter, with a pile of paper bags.']},
    'books': {'G': ['bookshelves', 'Shelves of books. You catch the smell of new pages.'], 'Z': ['the counter', 'The counter, with bookmarks in a jar.']},
    'tech': {'G': ['display stands', 'Display stands of gadgets, with chargers and cases on hooks.'], 'Z': ['the counter', 'The counter, with a phone repair kit on it.']},
    'pet': {'G': ['shelves of pet food', 'Shelves of pet food and toys. Something squeaks.'], 'Z': ['the counter', 'The counter, with a jar of dog treats.']},
    'hair': {'G': ['mirrors and chairs', 'A row of mirrors and swivel chairs. A hairdryer roars nearby.'], 'Z': ['the counter', 'The front counter, with a booking book.']},
    'workshop': {'G': ['shelves of parts', 'Shelves of parts and tools. Everything is a bit greasy.'], 'Z': ['the counter', 'The workshop counter.']},
    'food': {'G': ['shelves', 'Shelves of fresh food and treats.'], 'Z': ['the counter', 'The counter, with a glass cabinet full of goodies.']},
    'pharmacy': {'G': ['shelves of medicines', 'Shelves of medicines, plasters and vitamins.'], 'Z': ['the prescription counter', 'The prescription counter.']},
    'health': {'R': ['the reception desk', 'The reception desk, with a sign-in screen.'], 'O': ['a row of waiting room chairs', 'You sit in the waiting room for a moment.']},
    'office': {'R': ['a desk', 'A desk with a computer and a phone.'], 'O': ['a row of chairs', 'You sit for a moment.'], 'J': ['a filing cabinet', 'A tall filing cabinet. It clanks.']},
    'bank': {'R': ['the counter', 'The bank counter.'], 'O': ['a row of chairs', 'You sit for a moment.'], 'J': ['a cash machine', 'A cash machine with a talking headphone socket.']},
    'civic': {'R': ['the front counter', 'The front counter.'], 'O': ['a row of chairs', 'You sit for a moment.'], 'J': ['a noticeboard', 'A noticeboard covered in flyers.']},
    'worship': {'O': ['a row of seats', 'You sit quietly for a moment. It is peaceful.'], 'U': ['the front', 'The front of the room, with a small lectern.']},
    'kh': {'O': ['a row of chairs', 'You sit down on a padded chair. It feels calm and welcoming in here.'], 'U': ['the platform', 'The platform at the front, with a lectern and a microphone.']},
    'library': {'J': ['bookcases', 'Bookcases full of books. One shelf is all audiobooks and large print.'], 'R': ['the issues desk', 'The issues desk, with a book scanner.'], 'A': ['a reading table', 'A reading table. You sit and rest for a moment.']},
    'school': {'R': ['the office counter', 'The school office counter.'], 'O': ['a row of chairs', 'You sit for a moment.'], 'J': ['the trophy cabinet', 'The trophy cabinet, full of cups and shields.']},
    'kindy': {'A': ['a tiny table', 'A tiny table covered in crayons.'], 'G': ['toy shelves', 'Shelves of toys, puzzles and blocks.']},
    'hall': {'O': ['a row of chairs', 'You sit for a moment.'], 'U': ['the stage', 'The stage, raised a little above the floor.']},
    'theatre': {'O': ['a row of seats', 'You sink into a soft folding seat.'], 'U': ['the stage', 'The stage. The curtain is closed.']},
    'museum': {'G': ['display cases', 'A display case. A label in braille and large print tells you what is inside.'], 'R': ['the front desk', 'The front desk.']},
    'lodging': {'Z': ['the reception desk', 'The reception desk, with a bell.'], 'O': ['comfy chairs', 'You sink into a comfy chair.'], 'A': ['a coffee table', 'A coffee table with brochures.']},
    'sports': {'G': ['exercise machines', 'Exercise machines. Something clanks and whirrs.'], 'R': ['the front desk', 'The front desk.']},
    'cafe': {'Q': ['the café counter', 'The café counter, with cakes under glass.'], 'A': ['a café table', 'A café table. You sit for a moment.']},
    'pub': {'Q': ['the bar', 'The bar counter.'], 'A': ['a pub table', 'A pub table with coasters.']},
    'dairy': {'G': ['shelves', 'Shelves of groceries.'], 'Z': ['the counter', 'The dairy counter, with the pie warmer beside it.']},
}
LAYOUTS = {
    'big': ["#############", "#GGGG.GGGG..#", "#...........#", "#GGGG.GGGG..#", "#...........#", "#GGGG.GGGG..#", "#...........#", "#ZZ1.Z.ZZ.2.#", "######E######"],
    'shop': ["###########", "#GGG.GGG.G#", "#.........#", "#GGG.GGG.G#", "#.........#", "#ZZ1....2.#", "#####E#####"],
    'shop2': ["#########", "#G.G.G.G#", "#.......#", "#.G...G.#", "#ZZ..12.#", "####E####"],
    'cafe': ["###########", "#LK#..QQ..#", "#tt#..1...#", "##t#.A..A.#", "#.......2.#", "#.A.....A.#", "#####E#####"],
    'health': ["###########", "#LK#.R.R..#", "#tt#......#", "##t#..1...#", "#.........#", "#OOO..2OOO#", "#####E#####"],
    'office': ["#########", "#R.R.R.J#", "#.......#", "#RR1....#", "#.....2.#", "#OO.....#", "####E####"],
    'worship': ["###########", "#...UUU...#", "#.........#", "#OOO.1.OOO#", "#.........#", "#OOO...OOO#", "#....2....#", "#OOO...OOO#", "#####E#####"],
    'library': ["###########", "#JJJ.JJJ.J#", "#.........#", "#JJJ.JJJ.A#", "#.........#", "#RR1....2.#", "#####E#####"],
    'school': ["###########", "#RR..1..JJ#", "#.........#", "#OOOO.OOOO#", "#.........#", "#OOOO.2OOO#", "#####E#####"],
    'kindy': ["#########", "#GG.GG.G#", "#.......#", "#.A.1.A.#", "#.2.....#", "#.A...A.#", "####E####"],
    'hall': ["###########", "#...UUU...#", "#.1.......#", "#OOOO.OOOO#", "#.........#", "#OOOO.2OOO#", "#####E#####"],
    'museum': ["###########", "#G.G.G.G.G#", "#.........#", "#.G.G.G.G.#", "#.........#", "#RR1....2.#", "#####E#####"],
    'lodging': ["###########", "#ZZZ1...OO#", "#.........#", "#.A..A..OO#", "#..2......#", "#####E#####"],
    'sports': ["###########", "#GG.GG.GG.#", "#.........#", "#.........#", "#RR1...2..#", "#####E#####"],
    # Realistic variants: front of house by the door, work rooms at the back, partitions with wide gaps.
    'dairy': ["#########", "#G.....G#", "#G.....G#", "#.......#", "#ZZ1..2.#", "####E####"],
    'takeaway': ["###########", "#ttttttttt#", "#tt1..tttt#", "##QQQQQQ.##", "#.........#", "#.A.....A.#", "#####E#####"],
    'restaurant': ["###########", "#LK#..QQ..#", "#tt#..1...#", "##t#......#", "#......A..#", "#.......2.#", "#.A.....A.#", "#####E#####"],
    'cafe2': ["#########", "#LK#.QQ.#", "#tt#.1..#", "##t#....#", "#....A..#", "#.....2.#", "####E####"],
    'pharmacy': ["###########", "#ZZZ1..GGG#", "#.........#", "#GGG...GGG#", "#.........#", "#GGG...2..#", "#####E#####"],
    'clothes': ["###########", "#G.G#.....#", "#G.G#..A..#", "#...#.....#", "#......G.G#", "#ZZ1....2.#", "#####E#####"],
    'health2': ["###########", "#R.R#R.R..#", "#...#.....#", "#...#..1..#", "#.........#", "#OOO...2OO#", "#####E#####"],
    'office2': ["###########", "#J.J#R.R..#", "#...#.....#", "#...#..1..#", "#.........#", "#RR....2..#", "#####E#####"],
    'library2': ["###########", "#JJJ.JJJJJ#", "#.........#", "#JJJ...JJJ#", "#....A....#", "#RR1....2.#", "#####E#####"],
    'worship2': ["###########", "#...UUU...#", "#OOO...OOO#", "#.........#", "#OOO.1.OOO#", "#....2....#", "#JJ.....JJ#", "#####E#####"],
    'lodging2': ["###########", "#J.J.J.J.J#", "#.........#", "#ZZZ1...OO#", "#......2..#", "#####E#####"],
    'workshop': ["###########", "#G.G......#", "#G.G...A..#", "#.........#", "#ZZ1....2.#", "#####E#####"],
    'school2': ["###########", "#A.A#A.A..#", "#...#.....#", "#...#..1..#", "#.........#", "#RR....2JJ#", "#####E#####"],
    'big2': ["#############", "#GGGG.GGGGG.#", "#...........#", "#GGGG.GGGGG.#", "#...........#", "#ZZ1.Z.ZZ.2.#", "######E######"],
    'shop3': ["###########", "#G.G.G.G.G#", "#.........#", "#G.G...G.G#", "#.........#", "#ZZ1....2.#", "#####E#####"],
}
LAYOUT_INTRO = {
    'dairy': "A long, narrow dairy: fridges and shelves along both walls, the counter by the door",
    'takeaway': "The counter runs across the front, with the kitchen behind it and a couple of tables by the door",
    'restaurant': "A host desk by the door, tables through the dining room, and the kitchen and toilets at the back",
    'cafe2': "A small café: counter on your left, tables on your right, toilets at the back",
    'pharmacy': "Shelves of medicines at the front, and the prescription counter right at the back",
    'clothes': "Racks of clothes through the shop, fitting rooms partitioned off at the back, counter by the door",
    'health2': "A waiting room at the front, reception to one side, and consulting rooms at the back",
    'office2': "A public front office with chairs, and desks and filing cabinets in the back rooms",
    'library2': "The issues desk is by the door, bookcase stacks behind it, and a reading table in the middle",
    'worship2': "A foyer by the door, rows of seats, and the platform at the far end",
    'lodging2': "Reception by the door, with a corridor of bedroom doors along the back wall",
    'workshop': "A counter and waiting chairs at the front, and the workshop floor behind",
    'school2': "The school office at the front, with classrooms partitioned off at the back",
    'big2': "A big store with long aisles, a cross-aisle, and checkouts by the door",
    'shop3': "Shelves in rows with a clear aisle from the door, and the counter by the entrance",
}
WORD_LAYOUT = {'restaurant': 'restaurant', 'takeaway shop': 'takeaway', 'dairy': 'dairy', 'bakery': 'dairy',
               'clothing shop': 'clothes', 'shoe shop': 'clothes', 'pharmacy': 'pharmacy', 'chemist': 'pharmacy'}
CAT_VARIANTS = {'big': ['big', 'big2'], 'shop': ['shop', 'shop2', 'shop3'], 'clothes': ['clothes', 'shop'],
                'books': ['shop', 'shop3'], 'tech': ['shop2', 'shop3'], 'pet': ['shop2', 'shop'],
                'hair': ['shop2', 'shop3'], 'workshop': ['workshop', 'shop2'], 'food': ['dairy', 'shop2'],
                'dairy': ['dairy', 'shop2'], 'pharmacy': ['pharmacy', 'shop'], 'cafe': ['cafe', 'cafe2'],
                'pub': ['cafe', 'restaurant'], 'health': ['health', 'health2'], 'office': ['office', 'office2'],
                'bank': ['office', 'office2'], 'civic': ['office2', 'office'], 'worship': ['worship', 'worship2'],
                'kh': ['worship', 'worship2'], 'library': ['library', 'library2'], 'school': ['school', 'school2'],
                'kindy': ['kindy'], 'hall': ['hall', 'worship2'], 'theatre': ['worship2', 'worship'],
                'museum': ['museum', 'library2'], 'lodging': ['lodging', 'lodging2'], 'sports': ['sports', 'hall']}

def rotate_rows(rows, turns):
    """Rotate a layout authored with its entrance on the south wall, so the entrance faces the street.
    turns: 0 entrance south, 1 entrance west, 2 entrance north, 3 entrance east."""
    out = [list(r) for r in rows]
    for _ in range(turns % 4):
        out = [list(reversed(col)) for col in zip(*out)]
    return [''.join(r) for r in out]
CAT_LAYOUT = {'big': 'big', 'shop': 'shop', 'clothes': 'shop', 'books': 'shop', 'tech': 'shop2', 'pet': 'shop2', 'hair': 'shop2',
              'workshop': 'shop2', 'food': 'shop2', 'dairy': 'shop2', 'pharmacy': 'shop', 'cafe': 'cafe', 'pub': 'cafe', 'health': 'health',
              'office': 'office', 'bank': 'office', 'civic': 'office', 'worship': 'worship', 'kh': 'worship', 'library': 'library',
              'school': 'school', 'kindy': 'kindy', 'hall': 'hall', 'theatre': 'worship', 'museum': 'museum', 'lodging': 'lodging', 'sports': 'sports'}
CAT_AMB = {'cafe': 'amb_cafe', 'pub': 'amb_cafe', 'sports': 'amb_gym', 'big': 'amb_town', 'workshop': 'amb_garage'}
CAT_GROUND = {'cafe': 'wood', 'pub': 'wood', 'health': 'tile', 'pharmacy': 'tile', 'big': 'tile', 'worship': 'carpet', 'kh': 'carpet',
              'library': 'carpet', 'office': 'carpet', 'bank': 'carpet', 'theatre': 'carpet', 'lodging': 'carpet', 'hall': 'wood',
              'school': 'wood', 'kindy': 'carpet', 'sports': 'wood', 'workshop': 'concrete', 'museum': 'wood'}
def shop_kind(cat, word):
    if cat in ('cafe', 'pub'): return 'cafe'
    if cat == 'pharmacy': return 'clinic'
    if cat in ('dairy', 'food', 'big') and word not in ('hardware store', 'furniture shop', 'bed shop', 'department store', 'garden centre', 'trade supplies store', 'farm supplies store'):
        return 'dairy'
    if word in ('petrol station', 'shopping centre'): return 'dairy'
    if word == 'pet shop': return 'clinic'
    return None

def check_rows(mid, rows):
    w = len(rows[0])
    assert all(len(r) == w for r in rows), (mid, rows)
    H = len(rows)
    def t(x, y): return rows[y][x] if 0 <= y < H and 0 <= x < w else '#'
    warps = [(x, y) for y in range(H) for x in range(w) if rows[y][x] in 'DE']
    assert warps, mid
    seen = {warps[0]}; q = deque([warps[0]])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n in seen or t(*n) in SOLID or t(*n) == '#': continue
            seen.add(n); q.append(n)
    for wp in warps: assert wp in seen, (mid, 'door not reachable', wp, rows)
    for y in range(H):
        for x in range(w):
            c = rows[y][x]
            if c in SOLID and c not in '#T^~gfh':
                assert any((x + dx, y + dy) in seen for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))), (mid, c, x, y, rows)

def npc(name, what, lines=None, talks=None, sound=None):
    o = dict(name=name, what=what, talks=talks if talks is not None else [dict(acts=[['say', l] for l in lines])])
    if sound: o['sound'] = sound
    return o

def unit_interior(mid, unit, tid, exit_warp, street, entry_turns=0):
    """One business: its own room behind a building square or an arcade door. The layout is chosen by
    what the business is, varied deterministically by name, and turned so its entrance faces the street."""
    cat, word, name = unit['cat'], unit['word'], unit['name']
    if word in WORD_LAYOUT:
        lay = WORD_LAYOUT[word]
    else:
        variants = CAT_VARIANTS.get(cat, [CAT_LAYOUT.get(cat, 'office')])
        lay = variants[h(name + '|' + (street or '') + '|' + cat) % len(variants)]
    rows = list(LAYOUTS[lay])
    staff_name = nm(name)
    what, hello = CAT_STAFF.get(cat, CAT_STAFF['office'])
    lines = [hello.replace('Kia ora!', f"Kia ora, welcome to {name}!", 1) if 'Kia ora!' in hello else hello]
    special = SHOP_LINES.get(word)
    if special: lines.append(special)
    elif cat == 'office': lines.append(f"We're {a_an(word)}. Most people ring ahead, but I'm happy to help.")
    elif cat in ('health',): lines.append(f"This is {a_an(word)}. If it's an emergency, call one one one.")
    elif cat == 'worship': lines.append(f"This is {name}. Services are on the noticeboard outside.")
    elif cat == 'school': lines.append(f"This is {name}. The classrooms are out the back, but visitors stay at the office during class time.")
    else: lines.append(f"This is {a_an(word)}, right here on {street}." if street else f"This is {a_an(word)}.")
    acts = [['say', l] for l in lines]
    sk = shop_kind(cat, word)
    if sk: acts.append(['shop', sk])
    people = {'1': dict(name=staff_name, what=f"{staff_name}, {what}", talks=[dict(acts=acts)])}
    pool = CUSTOMERS.get(cat)
    if pool and '2' in ''.join(rows):
        cn = nm(name, 3)
        if cn == staff_name: cn = nm(name, 5)
        people['2'] = npc(cn, f"{cn}, a customer" if cat not in ('worship', 'kh', 'school', 'kindy', 'museum', 'library') else f"{cn}, a visitor",
                          [pool[h(name + 'c') % len(pool)]])
    else:
        rows = [r.replace('2', '.') for r in rows]
    rows = rotate_rows(rows, entry_turns)
    intro = f"{LAYOUT_INTRO.get(lay, CAT_INTRO.get(cat, CAT_INTRO['office']))}. The way out is behind you."
    m = dict(id=mid, name=f"{name}, {street}" if street else name, rows=rows, ground=CAT_GROUND.get(cat, 'wood'),
             music='mus_clinic' if cat in ('health', 'pharmacy') else MUSIC.get(tid, 'mus_whangarei_city'),
             amb=CAT_AMB.get(cat, 'amb_indoor'), town=town_of(tid), intro=intro, warps=[exit_warp], npcs=people,
             fixtures=FIXTURES.get(cat, {}))
    check_rows(mid, rows)
    return m

def corridor(n_doors, width=5):
    """A hallway with doors along both walls in pairs and the way out at the bottom. Returns rows and door order."""
    rows = ['#' * width]
    order = []
    pairs = (n_doors + 1) // 2
    k = 0
    inner = '.' * (width - 2)
    for i in range(pairs):
        left = 'D' if k < n_doors else '#'; k += left == 'D'
        right = 'D' if k < n_doors else '#'; k += right == 'D'
        rows.append(left + inner + right)
        rows.append('#' + inner + '#')
    mid = width // 2
    rows.append('#' * mid + 'E' + '#' * (width - mid - 1))
    return rows

def arcade(mid, title, intro_lead, labels, exit_warp, tid, ground='tile', amb='amb_indoor', music=None, echo=False, warmth=None, notes=None, npcs=None, width=5):
    """A hallway map with a door for each label, in order: left wall, right wall, left wall... and the way out last."""
    rows = corridor(len(labels), width)
    # foyer seating against the left wall between door pairs, like a real shared entrance hall
    for y in range(2, len(rows) - 1, 2):
        r = list(rows[y])
        if r[1] == '.':
            r[1] = 'O'
            rows[y] = ''.join(r)
    if npcs:
        # people stand in the hallway, against the right side of the first gap rows
        for i, (k, _) in enumerate(npcs.items()):
            y = 2 + 2 * i
            if y >= len(rows) - 1: y = len(rows) - 2
            r = list(rows[y]); r[width - 2] = k; rows[y] = ''.join(r)
    left = [labels[i] for i in range(0, len(labels), 2)]
    right = [labels[i] for i in range(1, len(labels), 2)]
    intro = f"{intro_lead} Walking away from the way out, the doors on your left are: {join_and(left)}."
    if right: intro += f" On your right: {join_and(right)}."
    intro += " The way out is at the end you came in."
    m = dict(id=mid, name=title, rows=rows, ground=ground, music=music or MUSIC.get(tid, 'mus_whangarei_city'), amb=amb,
             town=town_of(tid), intro=intro, warps=[], npcs=npcs or {},
             fixtures={'O': ['foyer seating', 'A row of chairs in the entrance hall. You sit for a moment.']})
    if echo: m['echo'] = True
    if warmth is not None: m['warmth'] = warmth
    if notes: m['notes'] = notes
    # reading order: row by row; doors come in label order (left then right on each row), E last
    return m

def finish_arcade(m, door_targets, exit_warp):
    """door_targets: list of warp dicts, one per label in order. Adds the exit and checks the map."""
    m['warps'] = list(door_targets) + [exit_warp]
    doors = [(x, y) for y, r in enumerate(m['rows']) for x, c in enumerate(r) if c in 'DE']
    assert len(doors) == len(m['warps']), (m['id'], len(doors), len(m['warps']))
    check_rows(m['id'], m['rows'])

# ---------------------------------------------------------------- placing buildings on a town map
class Town:
    def __init__(self, tid):
        self.tid = tid
        self.path = os.path.join(ROOT, 'data/towns', tid + '.json')
        self.o = json.load(open(self.path, encoding='utf-8'))
        o = self.o
        if 'baseRows' in o:
            o['rows'] = list(o['baseRows']); o['places'] = [dict(p) for p in o['basePlaces']]; o['notes'] = list(o.get('baseNotes', o['notes']))
        else:
            o['baseRows'] = list(o['rows']); o['basePlaces'] = [dict(p) for p in o['places']]; o['baseNotes'] = list(o['notes'])
        self.rows = [list(r) for r in o['rows']]
        self.W, self.H = len(self.rows[0]), len(self.rows)
        self.streets = o['streets']
        self.srows = o['streetRows']
        osm = os.path.join(ROOT, 'data/osm', tid + '.json')
        self.osm = json.load(open(osm)) if os.path.exists(osm) and tid in TOWNS and tid != 'raumanga' else None
        if self.osm:
            s, w, n, e = self.osm['bbox']
            self.lat0, self.lon0 = n, w
            self.coslat = math.cos(math.radians((s + n) / 2))
            self.cell = TOWNS[tid]['cell']
        self.taken = {}           # building square -> building
        self.buildings = []
        self.entrances = []
        self.maps = []

    def xy(self, lat, lon):
        return ((lon - self.lon0) * 111320 * self.coslat / self.cell + 1, (self.lat0 - lat) * 110540 / self.cell + 1)

    def street_at(self, x, y):
        if 0 <= y < self.H and 0 <= x < self.W:
            c = self.srows[y][x]
            if c != '.': return self.streets[STREET_CHARS.index(c)]
        return None

    def front_of(self, x, y, prefer=None):
        best = None
        for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            nx, ny = x + dx, y + dy
            if not (0 < nx < self.W - 1 and 0 < ny < self.H - 1): continue
            st = self.street_at(nx, ny)
            if st and self.rows[ny][nx] in WALK_STREET:
                if best is None or (prefer and st == prefer): best = (nx, ny, st)
        return best

    def frontage(self):
        out = {}
        for y in range(1, self.H - 1):
            for x in range(1, self.W - 1):
                if self.rows[y][x] == 'h':
                    f = self.front_of(x, y)
                    if f: out[(x, y)] = f
        return out

    def new_building(self, sq, front, unit):
        b = dict(x=sq[0], y=sq[1], front=front, units=[unit])
        self.buildings.append(b); self.taken[sq] = b
        if self.rows[sq[1]][sq[0]] == 'h': self.rows[sq[1]][sq[0]] = 'Y'
        return b

    def place_pois(self, pois):
        front = self.frontage()
        free = dict(front)
        def d2(a, b): return (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2
        skipped = []
        for p in pois:
            px, py = p['xy']
            st = p.get('street') if p.get('street') in self.streets else None
            def cost(sq, f):
                c = math.sqrt(d2((sq[0] + 0.5, sq[1] + 0.5), (px, py)))
                if st and f[2] != st: c += 2.5
                return c
            fc = sorted(((cost(sq, f), sq, f) for sq, f in free.items()), key=lambda t: (t[0], t[1]))
            bc = sorted(((math.sqrt(d2((b['x'] + 0.5, b['y'] + 0.5), (px, py))) + (2.5 if st and b['front'][2] != st else 0), i)
                         for i, b in enumerate(self.buildings) if len(b['units']) < GROUP_CAP and not b.get('special') and not b.get('solo')), key=lambda t: t)
            f0 = fc[0] if fc else None
            b0 = bc[0] if bc else None
            if f0 and f0[0] <= 2.2 and (not b0 or f0[0] <= b0[0] + 1.0):
                self.new_building(f0[1], f0[2], p); del free[f0[1]]
            elif b0 and b0[0] <= 2.5:
                self.buildings[b0[1]]['units'].append(p)
            elif f0 and f0[0] <= 9:
                self.new_building(f0[1], f0[2], p); del free[f0[1]]
            elif b0 and b0[0] <= 9:
                self.buildings[b0[1]]['units'].append(p)
            else:
                skipped.append(p['name'])
        return skipped

    def attach_existing_places(self, enterable):
        """Existing landmark squares (Y) whose name matches a building become enterable as that building."""
        for pl in self.o['places']:
            if self.rows[pl['y']][pl['x']] != 'Y': continue
            u = enterable(pl)
            if not u: continue
            prefer = next((st for st in self.streets if st in pl.get('what', '')), None)
            f = self.front_of(pl['x'], pl['y'], prefer)
            if not f: continue
            b = self.new_building((pl['x'], pl['y']), f, u)
            b['place'] = pl
            b['solo'] = True      # a named landmark keeps its own door and its own street

    def write(self, extra_maps):
        o = self.o
        o['rows'] = [''.join(r) for r in self.rows]
        json.dump(o, open(self.path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        idir = os.path.join(ROOT, 'data/interiors')
        os.makedirs(idir, exist_ok=True)
        json.dump(dict(town=self.tid, attribution='Building names and positions from OpenStreetMap data, (c) OpenStreetMap contributors, ODbL 1.0. Interior layouts, people and lines are invented for the game.',
                       entrances=self.entrances, maps=self.maps + extra_maps),
                  open(os.path.join(idir, self.tid + '.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=0, separators=(',', ':'))

    def build_interiors(self):
        tid = self.tid
        for i, b in enumerate(self.buildings):
            fx, fy, street = b['front']
            bid = f"{tid}_b{i + 1}"
            out_warp = dict(to=tid, at=[fx, fy], name=f"the door out to {street}")
            if b.get('special'):
                sp = b['special']
                maps, entry_index, title = sp['build'](bid, tid, out_warp, street)
                self.maps += maps
                self.entrances.append(dict(map=tid, x=b['x'], y=b['y'], to=maps[0]['id'], index=entry_index, front=[fx, fy], name=title))
                self.set_place(b, sp['title'], sp['what'] + f", on {street}")
                continue
            units = b['units']
            if len(units) == 1:
                u = units[0]
                # entrance wall faces the footpath: front south/north/west/east of the building square
                turns = {(0, 1): 0, (0, -1): 2, (-1, 0): 1, (1, 0): 3}[(fx - b['x'], fy - b['y'])]
                self.maps.append(unit_interior(bid, u, tid, out_warp, street, entry_turns=turns))
                self.entrances.append(dict(map=tid, x=b['x'], y=b['y'], to=bid, index=0, front=[fx, fy], name=u['name']))
                self.set_place(b, u['name'], f"{u['name']}, {a_an(u['word'])}, on {street}")
            else:
                labels = [f"{u['name']}, {a_an(u['word'])}" for u in units]
                title = f"{units[0]['name']} and {len(units) - 1} more, {street}"
                m = arcade(bid, f"Shops and offices on {street}: {units[0]['name']} and {len(units) - 1} more", f"A shared entrance hall on {street}, with {len(units)} doors.", labels, out_warp, tid)
                targets = []
                for k, u in enumerate(units):
                    uid = f"{bid}_{k + 1}"
                    # arcade doors alternate left wall, right wall: entrance faces back into the hall
                    self.maps.append(unit_interior(uid, u, tid, dict(to=bid, index=k, name=f"the door back to the hall on {street}"), street,
                                                   entry_turns=3 if k % 2 == 0 else 1))
                    targets.append(dict(to=uid, index=0, name=labels[k]))
                finish_arcade(m, targets, out_warp)
                self.maps.append(m)
                names = [u['name'] for u in units]
                self.entrances.append(dict(map=tid, x=b['x'], y=b['y'], to=bid, index=len(units), front=[fx, fy], name=title))
                shown = join_and(names[:3] + ([f"{len(names) - 3} more"] if len(names) > 3 else []))
                self.set_place(b, f"{names[0]} and {len(names) - 1} more", f"a building with {len(names)} businesses: {shown}, on {street}")

    def set_place(self, b, name, what):
        if b.get('place'):
            b['place']['what'] = what if not b.get('special') else b['place']['what']
            b['place']['enter'] = True
            return
        self.o['places'].append(dict(x=b['x'], y=b['y'], name=name, what=what, enter=True))

def osm_pois(t):
    out, seen = [], []
    for e in t.osm['elements']:
        tg = e.get('tags', {})
        if 'highway' in tg or tg.get('railway') == 'rail': continue
        c = e.get('center') or ({'lat': e['lat'], 'lon': e['lon']} if 'lat' in e else None)
        if not c: continue
        k = classify(tg)
        if not k: continue
        word, cat = k
        if word == 'convenience shop': word, cat = 'dairy', 'dairy'
        if word == 'dairy': cat = 'dairy'
        x, y = t.xy(c['lat'], c['lon'])
        if not (-1 <= x <= t.W + 1 and -1 <= y <= t.H + 1): continue
        name = tg['name'].strip()
        if any(s['name'] == name and abs(s['xy'][0] - x) + abs(s['xy'][1] - y) < 4 for s in seen): continue
        p = dict(name=name, word=word, cat=cat, xy=(x, y), street=tg.get('addr:street'), score=SCORE.get(cat, 2), tags=tg)
        seen.append(p); out.append(p)
    out.sort(key=lambda p: (-p['score'], p['name']))
    return out

def main(ids):
    import specials
    ids = ids or sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, 'data/towns')) if f.endswith('.json'))
    for tid in ids:
        if tid in ('totara7_garage', 'trading_centre', 'gift_hallway'): continue
        t = Town(tid)
        sp = specials.for_town(t)
        pois = osm_pois(t) if t.osm else []
        # names the specials already cover are not placed twice
        covered = [s.lower() for s in sp.get('covers', [])]
        pois = [p for p in pois if not any(c in p['name'].lower() for c in covered)]
        byname = {}
        for p in pois: byname.setdefault(p['name'].lower(), p)
        def enterable(pl):
            p = byname.get(pl['name'].lower()) or specials.manual_unit(tid, pl['name'])
            if p and p in pois: pois.remove(p)
            return p
        for s in sp.get('buildings', []): s['place_fn'](t)
        t.attach_existing_places(enterable)
        skipped = t.place_pois(pois)
        t.build_interiors()
        t.write(sp.get('maps', []))
        grouped = sum(1 for b in t.buildings if len(b['units']) > 1)
        nunits = sum(len(b['units']) for b in t.buildings if not b.get('special'))
        print(f"{tid}: {len(t.buildings)} building squares, {nunits} businesses, {grouped} shared halls, {len(t.maps)} interiors, skipped {len(skipped)}")

if __name__ == '__main__':
    main(sys.argv[1:])
