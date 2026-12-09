# SPDX-License-Identifier: GPL-2.0-or-later
"""Street towns: the real-world area each game map covers. size is width, height in metres; cell is metres per square."""
TOWNS = {
    'whangarei_city': dict(name='Whangārei city centre', center=(-35.7268, 174.3255), size=(2300, 1700), cell=40),
    'whau_valley':    dict(name='Whau Valley and Percy Street', center=(-35.7030, 174.3125), size=(1100, 900), cell=28),
    'raumanga':       dict(name='Raumanga', center=(-35.7370, 174.3010), size=(2000, 1800), cell=40),
    'taupo':          dict(name='Taupō', center=(-38.6885, 176.0725), size=(2100, 1650), cell=50),
    'waitahanui':     dict(name='Waitahanui', center=(-38.7905, 176.0800), size=(1300, 1300), cell=32),
    'taihape':        dict(name='Taihape', center=(-39.6775, 175.7970), size=(1500, 1400), cell=38),
    'mangaweka':      dict(name='Mangaweka', center=(-39.8095, 175.7880), size=(900, 900), cell=24),
    'opunake':        dict(name='Ōpunake', center=(-39.4560, 173.8585), size=(1500, 1250), cell=38),
    'tepuke':         dict(name='Te Puke', center=(-37.7845, 176.3255), size=(1700, 1400), cell=42),
    'tauranga':       dict(name='Tauranga', center=(-37.6880, 176.1660), size=(2100, 1800), cell=52),
    'nelson':         dict(name='Nelson', center=(-41.2735, 173.2850), size=(2100, 1650), cell=50),
    'christchurch':   dict(name='Christchurch', center=(-43.5310, 172.6370), size=(2500, 1900), cell=60),
    # 1.3.0
    'tikipunga':      dict(name='Kamo Road and Tikipunga', center=(-35.6905, 174.3225), size=(2500, 1400), cell=40),
    'taupo_hilltop':  dict(name='Hilltop and Tauhara, Taupō', center=(-38.6945, 176.0960), size=(2300, 1500), cell=45),
    'bulls':          dict(name='Bulls', center=(-40.1765, 175.3830), size=(1500, 1300), cell=36),
    'manurewa':       dict(name='Manurewa and Homai', center=(-37.0145, 174.8830), size=(2300, 1500), cell=40),
}
