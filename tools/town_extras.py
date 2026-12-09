# SPDX-License-Identifier: GPL-2.0-or-later
"""Game additions for each street town: which real street the clinic, dairy and café doors sit on, named landmarks,
people, exits and lakeside water. Landmark positions come from OpenStreetMap; 'at' is (lat, lon) for ones it lacks."""
def STD(clinic, dairy, cafe, gym=None):
    d = [dict(to='clinic', name='the ManaMon Clinic', street=clinic),
         dict(to='dairy', name='the dairy', street=dairy),
         dict(to='cafe', name='the café', street=cafe)]
    if gym: d.append(dict(to='gym', name='the Champion Arena', street=gym))
    return d

def PEOPLE(*streets):
    return [dict(id=str(i + 1), street=s) for i, s in enumerate(streets)]

EXTRAS = {
    'whangarei_city': dict(
        doors=STD('Cameron Street', 'Vine Street', 'Quality Street') + [
            dict(to='nurses', name='the district nurses and the sleep clinic', street='Commerce Street')],
        people=PEOPLE('Bank Street', 'Dent Street', 'Port Road'),
        places=[
            dict(match="PAK'nSAVE", name="PAK'nSAVE", what="PAK'nSAVE, the big yellow supermarket", street='Bank Street'),
            dict(match='NorthAble', name='NorthAble', what='NorthAble, the disability support service', street='John Street'),
            dict(name='Okara Shopping Centre', what='Okara Shopping Centre', street='Port Road', at=(-35.7297, 174.3292)),
            dict(match='Claphams Clock', name="Claphams Clocks", what="Claphams Clocks, the clock museum in the Town Basin", street='Dent Street'),
            dict(match='Central Library', name='Whangārei Central Library', what='Whangārei Central Library', street='Rust Avenue'),
        ],
        exits=[dict(side='N', street='Bank Street', to='whangarei', name='north up Bank Street, home to your neighbourhood'),
               dict(side='N', street='Hatea Drive', to='whau_valley', name='north up Hatea Drive and Kamo Road to Whau Valley and Percy Street'),
               dict(side='S', street='Western Hills Drive', to='raumanga', name='south on State Highway 1 to Otaika Road and Raumanga')],
        max_places=16),
    'whau_valley': dict(
        doors=[dict(to='urology', name='the urology centre', street='Percy Street'),
               dict(to='dairy', name='the dairy', street='Kamo Road')],
        people=PEOPLE('Percy Street', 'Kamo Road'),
        places=[dict(match='Charlies Bakery', name="Charlie's Bakery", what="Charlie's Bakery, a bakery", street='Kamo Road')],
        exits=[dict(side='S', street='Kamo Road', to='whangarei_city', name='south down Kamo Road and Hatea Drive to the city centre'),
               dict(side='N', street='Kamo Road', to='tikipunga', name='north up Kamo Road to Blind Low Vision NZ and Tikipunga')],
        max_places=10),
    'taupo': dict(
        doors=STD('Te Heuheu Street', 'Ruapehu Street', 'Tongariro Street'),
        people=PEOPLE('Tongariro Street', 'Lake Terrace', 'Spa Road'),
        places=[
            dict(match='Taupō Museum', name='Taupō Museum', what='Taupō Museum and Art Gallery', street='Story Place'),
            dict(match='Douglas DC-3', name='the DC-3 at McDonald’s', what='a real Douglas DC-3 aeroplane parked at McDonald’s, a Taupō favourite', street='Ruapehu Street'),
            dict(match='Great Lake Centre', name='Great Lake Centre', what='the Great Lake Centre, the town’s theatre and events centre'),
            dict(match='Lake Taupo Marina', name='Lake Taupō Marina', what='Lake Taupō Marina, the boat harbour'),
        ],
        water=[('Lake Terrace', 'S')], max_places=14,
        exits=[dict(side='E', street='Rifle Range Road', to='taupo_hilltop', name='east up Rifle Range Road to Hilltop and Tauhara')]),
    'taihape': dict(
        doors=STD('Hautapu Street', 'Kuku Street', 'Hautapu Street'),
        people=PEOPLE('Hautapu Street', 'Mataroa Road', 'Kuku Street'),
        places=[
            dict(name='the giant gumboot', what='the giant corrugated-iron gumboot. Taihape is the Gumboot Capital of the World', street='Hautapu Street', at=(-39.6790, 175.7967)),
            dict(match='Majestic', name='The Majestic', what='The Majestic, the old picture theatre'),
        ], max_places=12),
    'mangaweka': dict(
        doors=STD('Broadway', 'Broadway', 'State Highway 1'),
        people=PEOPLE('Broadway', 'State Highway 1', 'Kawakawa Street'),
        places=[
            dict(name='the old DC-3 by the highway', what='an old DC-3 aeroplane beside State Highway 1, a famous Mangaweka landmark', street='State Highway 1'),
            dict(name='the papa cliffs lookout', what='a lookout over the white papa cliffs of the Rangitīkei River', street='Te Kapua Road'),
            dict(match='Mangaweka Hall', name='Mangaweka Hall', what='Mangaweka Hall, the village hall'),
        ], min_len=2, max_places=10),
    'tepuke': dict(
        doors=STD('Jellicoe Street', 'Commerce Lane', 'Jellicoe Street'),
        people=PEOPLE('Jellicoe Street', 'Boucher Avenue', 'No 1 Road'),
        places=[
            dict(name='the Kiwifruit Capital sign', what='a sign: Te Puke, Kiwifruit Capital of the World', street='Jellicoe Street'),
            dict(match='Capitol Cinema', name='Capitol Cinema', what='the Capitol Cinema'),
            dict(name='the road to the orchards', what='the road east to the kiwifruit orchards and Kiwi360', street='Te Puke Highway', at=(-37.7880, 176.3400)),
        ], max_places=13),
    'waitahanui': dict(
        doors=STD('State Highway 1', 'State Highway 1', 'State Highway 1'),
        people=PEOPLE('State Highway 1', 'Mill Road', 'Hurae Road'),
        places=[
            dict(name='the Waitahanui River mouth', what='the Waitahanui River mouth, where anglers stand in a long line called the picket fence', street='State Highway 1', at=(-38.7930, 176.0750)),
            dict(match='Tutetawhā Marae', name='Tutetawhā Marae', what='Tutetawhā Marae. Please be respectful: a marae is visited by invitation'),
            dict(match='Te Kura o Waitahanui', name='Te Kura o Waitahanui', what='Te Kura o Waitahanui, the village school'),
        ], water=[('State Highway 1', 'W')], min_len=2, max_places=8),
    'opunake': dict(
        doors=STD('Tasman Street', 'Tasman Street', 'Tasman Street'),
        people=PEOPLE('Tasman Street', 'Beach Road', 'King Street'),
        places=[
            dict(match='Opunake Beach', name='Ōpunake Beach', what='Ōpunake Beach, a sheltered surf beach. On a clear day Taranaki Maunga stands tall behind the town', street='Beach Road'),
            dict(match="Everybody's Theatre", name="Everybody's Theatre", what="Everybody's Theatre, the town's cinema"),
            dict(match='Peter Snell', name='the Peter Snell statue', what='a statue of the Olympic runner Peter Snell, who was born in Ōpunake'),
            dict(match='Ōpunake Library', name='Ōpunake LibraryPlus', what='Ōpunake LibraryPlus'),
        ], max_places=13),
    'tauranga': dict(
        doors=STD('Devonport Road', 'Willow Street', 'The Strand', gym='Cameron Road'),
        people=PEOPLE('Devonport Road', 'The Strand', 'Elizabeth Street'),
        places=[
            dict(name='the harbour view to Mauao', what='a view across Tauranga Harbour to Mauao, the mountain at the harbour entrance', street='The Strand', at=(-37.6830, 176.1700)),
            dict(match='Monmouth Redoubt', name='Monmouth Redoubt', what='Monmouth Redoubt, a historic hilltop site'),
            dict(match='Baycourt', name='Baycourt', what='Baycourt Community and Arts Centre'),
            dict(match='Hairy Maclary', name='the Hairy Maclary sculptures', what='bronze sculptures of Hairy Maclary and friends, from the much-loved picture books'),
            dict(match='Larger than Life Series #1', name='a giant street mural', what='a giant street mural by Owen Dippie'),
        ], skip_places=['Larger than Life'], water=[('The Strand', 'E')], max_places=15),
    'nelson': dict(
        doors=STD('Hardy Street', 'Bridge Street', 'Trafalgar Street'),
        people=PEOPLE('Trafalgar Street', 'Halifax Street', 'Collingwood Street'),
        places=[
            dict(name='Christ Church Cathedral', what='Christ Church Cathedral, at the top of the Church Steps on Trafalgar Street', street='Trafalgar Street', at=(-41.2786, 173.2840)),
            dict(match='Nelson Provincial Museum', name='Nelson Provincial Museum', what='Nelson Provincial Museum, Pupuri Taonga o Te Tai Ao'),
            dict(match='Elma Turner', name='Elma Turner Library', what='Elma Turner Library', street='Halifax Street'),
            dict(name='the Centre of New Zealand walk', what='the track up the hill to the Centre of New Zealand monument, in the Botanical Reserve', street='Milton Street', at=(-41.2725, 173.2930)),
        ], max_places=15),
    'christchurch': dict(
        doors=STD('Colombo Street', 'Manchester Street', 'Cashel Street', gym='Armagh Street'),
        people=PEOPLE('Colombo Street', 'Cambridge Terrace', 'Hereford Street'),
        places=[
            dict(name='Cathedral Square', what='Cathedral Square and Christ Church Cathedral, in the heart of the city', street='Colombo Street', at=(-43.5309, 172.6370)),
            dict(name='Tūranga', what='Tūranga, the central library on Cathedral Square', street='Colombo Street', at=(-43.5305, 172.6362)),
            dict(match='Christchurch Art Gallery', name='Christchurch Art Gallery', what='Christchurch Art Gallery Te Puna o Waiwhetū'),
            dict(match='Christchurch Botanic Gardens', name='Christchurch Botanic Gardens', what='the Christchurch Botanic Gardens, beside Hagley Park'),
            dict(match='Canterbury Earthquake National Memorial', name='Canterbury Earthquake National Memorial', what='the Canterbury Earthquake National Memorial, Oi Manawa, beside the river. A quiet place to remember'),
            dict(match='Antigua Boat Sheds', name='Antigua Boat Sheds', what='the Antigua Boat Sheds, where you can hire a punt or canoe on the Avon River, Ōtākaro'),
            dict(name='the Cardboard Cathedral', what='the Cardboard Cathedral, by Latimer Square', street='Hereford Street', at=(-43.5331, 172.6431)),
        ], max_places=16),
    # 1.3.0
    'tikipunga': dict(
        doors=[], people=PEOPLE('Kamo Road', 'Boundary Road'),
        places=[], max_places=8,
        exits=[dict(side='S', street='Kamo Road', to='whau_valley', name='south down Kamo Road to Whau Valley and the city')]),
    'taupo_hilltop': dict(
        doors=[], people=PEOPLE('Arthur Crescent', 'Crown Road'),
        places=[], max_places=8, water=[('Lake Terrace', 'S')],
        exits=[dict(side='W', street='Rifle Range Road', to='taupo', name='west down Rifle Range Road to the Taupō town centre')]),
    'bulls': dict(
        doors=STD('High Street', 'Bridge Street', 'High Street'),
        people=PEOPLE('High Street', 'Bridge Street', 'Clifton Street'),
        places=[], max_places=10),
    'manurewa': dict(
        doors=STD('Great South Road', 'Great South Road', 'Great South Road'),
        people=PEOPLE('Browns Road', 'Great South Road', 'McVilly Road'),
        places=[], max_places=10),
}
