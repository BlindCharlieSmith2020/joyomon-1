# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1: New Zealand and the Pleasures of Life Itself - original music, composed by a small rule-based sequencer in our own code.
Each track is a style description; melodies come from a seeded generator, so every theme is new."""
import numpy as np
from synth import RATE, T, env, perc, lowpass, highpass, bandpass, noise, fm_bell, pluck, reverb, norm, rng

MODES = {
    'major': [0, 2, 4, 5, 7, 9, 11], 'minor': [0, 2, 3, 5, 7, 8, 10], 'dorian': [0, 2, 3, 5, 7, 9, 10],
    'mixolydian': [0, 2, 4, 5, 7, 9, 10], 'phrygian': [0, 1, 3, 5, 7, 8, 10], 'harmonic': [0, 2, 3, 5, 7, 8, 11],
    'lydian': [0, 2, 4, 6, 7, 9, 11],
}


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def deg_to_midi(root, mode, deg):
    sc = MODES[mode]
    o, d = divmod(deg, 7)
    return root + 12 * o + sc[d]


# Instruments -------------------------------------------------------------

def inst(name, f, d, vel=1.0, seed=0):
    n = int(RATE * d)
    t = np.arange(n) / RATE
    if name == 'pluck':
        x = pluck(f, min(d + 0.3, 1.2), seed, 0.995)
        x = x[:n] if len(x) >= n else np.pad(x, (0, n - len(x)))
        x = lowpass(x, 4000)
    elif name == 'bell':
        x = fm_bell(f, d + 0.6, 3.5, 2.0, 3.0)[:n]
    elif name == 'celesta':
        x = fm_bell(f, d + 0.4, 4.0, 1.2, 5.0)[:n] + 0.3 * fm_bell(f * 2, d + 0.4, 3.0, 0.8, 7.0)[:n]
    elif name == 'flute':
        vib = 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 3)
        ph = 2 * np.pi * f * np.cumsum(1 + vib) / RATE
        x = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
        x += 0.06 * bandpass(noise(d, seed), f * 2, 2) * np.exp(-t * 6)
        x *= env(n, 0.05, 0.08)
    elif name == 'square':
        ph = 2 * np.pi * f * t
        x = sum(np.sin(k * ph) / k for k in (1, 3, 5, 7, 9)) * env(n, 0.005, 0.04)
        x *= 0.7 + 0.3 * np.exp(-t * 4)
    elif name == 'marimba':
        x = (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 30)) * np.exp(-t * 7)
    elif name == 'piano':
        x = sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * (2.5 + k)) for k, a in ((1, 1), (2, 0.5), (3, 0.25), (4, 0.12)))
        x *= env(n, 0.003, 0.08)
    elif name == 'brass':
        att = np.minimum(1, t / 0.06)
        ph = 2 * np.pi * f * t
        x = sum(np.sin(k * ph) * (0.8 ** k) for k in range(1, 8)) * att
        x = lowpass(x, 800 + 2500 * vel)
        x *= env(n, 0.04, 0.08)
    elif name == 'strings':
        ph = 2 * np.pi * f * t
        x = sum(np.sin(k * ph * (1 + 0.002 * (k % 2))) / k for k in range(1, 8))
        x = lowpass(x, 3000) * env(n, 0.12, 0.15)
    elif name == 'synth':
        ph = 2 * np.pi * f * t
        saw = sum(np.sin(k * ph) / k for k in range(1, 12))
        saw2 = sum(np.sin(k * ph * 1.006) / k for k in range(1, 12))
        x = lowpass(saw + saw2, 2500) * env(n, 0.01, 0.06)
    elif name == 'bass':
        ph = 2 * np.pi * f * t
        x = (np.sin(ph) + 0.12 * np.sin(3 * ph) + 0.05 * np.sin(5 * ph)) * env(n, 0.005, 0.05)
    elif name == 'pad':
        x = np.zeros(n)
        for det in (0.997, 1.0, 1.004):
            ph = 2 * np.pi * f * det * t
            x += sum(np.sin(k * ph) / k for k in range(1, 7))
        x = lowpass(x, 1400) * env(n, 0.3, 0.4)
    else:
        x = np.sin(2 * np.pi * f * t)
    return x * vel


def drum(kind, seed=0):
    if kind == 'kick':
        d = 0.35; t = T(d)
        f = 45 + 90 * np.exp(-t * 25)
        return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 9)
    if kind == 'snare':
        d = 0.22; t = T(d)
        return (0.7 * bandpass(noise(d, seed), 2500, 0.8) + 0.4 * np.sin(2 * np.pi * 190 * t)) * np.exp(-t * 18)
    if kind == 'hat':
        d = 0.06
        return highpass(noise(d, seed), 7000) * perc(int(RATE * d), 70)
    if kind == 'shaker':
        d = 0.09; t = T(d)
        return highpass(noise(d, seed), 5000) * np.sin(np.pi * t / d) ** 2
    if kind == 'tom':
        d = 0.4; t = T(d)
        f = 90 + 60 * np.exp(-t * 10)
        return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 7)
    if kind == 'clap':
        d = 0.2
        x = bandpass(noise(d, seed), 1500, 1.0)
        e = np.zeros(int(RATE * d))
        for o in (0, 0.01, 0.02):
            i = int(o * RATE); e[i:] += np.exp(-np.arange(len(e) - i) / RATE * 30)
        return x * e * 0.6
    return np.zeros(10)


DRUMS = {  # 16 steps per bar
    'none': {},
    'soft': {'kick': [0, 8], 'shaker': [2, 6, 10, 14]},
    'shaker': {'shaker': [0, 2, 4, 6, 8, 10, 12, 14]},
    'pop': {'kick': [0, 6, 8], 'snare': [4, 12], 'hat': [0, 2, 4, 6, 8, 10, 12, 14]},
    'drive': {'kick': [0, 4, 8, 12], 'snare': [4, 12], 'hat': list(range(0, 16, 2)), 'clap': [12]},
    'battle': {'kick': [0, 3, 8, 10], 'snare': [4, 12], 'hat': list(range(16))},
    'epic': {'kick': [0, 8, 10], 'tom': [12, 14], 'snare': [4], 'hat': list(range(0, 16, 2))},
    'march': {'kick': [0, 8], 'snare': [4, 12, 14], 'hat': [2, 6, 10]},
}


# Composition --------------------------------------------------------------

def compose_melody(spec, r):
    """Returns [(start_beat, dur_beats, scale_degree)] for the whole track. AABA-style phrase repetition."""
    bars = spec['bars']
    prog = spec['prog']
    dens = spec.get('density', 1.0)
    cells = [[1.0], [0.5, 0.5], [0.75, 0.25], [0.5, 0.25, 0.25], [1.5, 0.5], [2.0]]
    weights = np.array([3, 3 * dens, 1.5 * dens, 1 * dens * dens, 1.2, 1.0 / dens])
    weights = weights / weights.sum()

    def phrase(start_deg, nbars, bar0):
        notes = []
        deg = start_deg
        for b in range(nbars):
            chord = prog[(bar0 + b) % len(prog)]
            beat = 0.0
            while beat < 4 - 1e-6:
                cell = cells[r.choice(len(cells), p=weights)]
                if beat + sum(cell) > 4 + 1e-6:
                    cell = [4 - beat]
                for k, dur in enumerate(cell):
                    strong = abs(beat - round(beat)) < 1e-6 and int(round(beat)) % 2 == 0
                    if strong:
                        tones = [chord, chord + 2, chord + 4, chord + 7]
                        deg = min(tones, key=lambda tt: abs(tt - deg) + r.random() * 1.5)
                    else:
                        deg += int(r.choice([-2, -1, -1, 1, 1, 2, 0]))
                    deg = max(-2, min(10, deg))
                    if r.random() < spec.get('rest', 0.08) and not strong:
                        pass
                    else:
                        notes.append((b * 4 + beat, dur, deg))
                    beat += dur
        return notes

    A = phrase(4, 4, 0)
    B = phrase(6, 4, 4)
    out = []
    form = spec.get('form', 'AABA')
    for i, part in enumerate((form * 8)[:bars // 4]):
        src = A if part == 'A' else B
        for (s, d, g) in src:
            if part == 'A' and i >= 2 and r.random() < 0.2:
                g += int(r.choice([-1, 1]))
            out.append((i * 16 + s, d, g))
    return out


def render_track(spec):
    r = rng(spec['seed'])
    bpm = spec['bpm']
    spb = 60.0 / bpm
    bars = spec['bars']
    total = bars * 4 * spb
    tail = 2.5
    n = int(RATE * (total + tail))
    lead = np.zeros(n); pad = np.zeros(n); bass = np.zeros(n); drums = np.zeros(n); arp = np.zeros(n)
    root, mode = spec['root'], spec['mode']
    prog = spec['prog']

    def put(buf, x, at):
        i = int(at * RATE)
        j = min(n, i + len(x))
        if i < n:
            buf[i:j] += x[:j - i]

    # Lead melody
    oct_ = spec.get('lead_oct', 12)
    for k, (s, d, g) in enumerate(compose_melody(spec, r)):
        m = deg_to_midi(root + oct_, mode, g)
        put(lead, inst(spec['lead'], hz(m), d * spb * 0.95, 0.8 + 0.2 * r.random(), seed=k), s * spb)
    # Chords: pad (one per bar) and arpeggio
    for b in range(bars):
        c = prog[b % len(prog)]
        tones = [deg_to_midi(root - 12, mode, c + i) for i in (0, 2, 4)]
        if spec.get('pad', True):
            for m in tones:
                put(pad, inst(spec.get('pad_inst', 'pad'), hz(m), 4 * spb, 0.5), b * 4 * spb)
        if spec.get('arp'):
            seq = [0, 2, 4, 7, 4, 2, 0, 2]
            step = spec.get('arp_step', 0.5)
            for i in range(int(4 / step)):
                m = deg_to_midi(root, mode, c + seq[i % len(seq)])
                put(arp, inst(spec['arp'], hz(m), step * spb * 0.9, 0.5, seed=b * 16 + i), (b * 4 + i * step) * spb)
        # Bass
        style = spec.get('bass', 'root')
        broot = deg_to_midi(root - 24, mode, c)
        if style == 'root':
            put(bass, inst('bass', hz(broot), 2 * spb * 0.95), b * 4 * spb)
            put(bass, inst('bass', hz(broot), 2 * spb * 0.95), (b * 4 + 2) * spb)
        elif style == 'pulse':
            for i in range(8):
                put(bass, inst('bass', hz(broot + (12 if i % 4 == 3 else 0)), 0.5 * spb * 0.8), (b * 4 + i * 0.5) * spb)
        elif style == 'walk':
            for i, dd in enumerate((0, 2, 4, 5)):
                put(bass, inst('bass', hz(deg_to_midi(root - 24, mode, c + dd)), spb * 0.9), (b * 4 + i) * spb)
        elif style == 'long':
            put(bass, inst('bass', hz(broot), 4 * spb), b * 4 * spb)
        # Drums
        pat = DRUMS[spec.get('drums', 'none')]
        for kind, steps in pat.items():
            for st in steps:
                g = 0.6 if kind in ('hat', 'shaker') else 1.0
                put(drums, drum(kind, seed=b * 16 + st) * g, (b * 4 + st * 0.25) * spb)
    mix = (norm(lead, 1) * spec.get('lead_gain', 0.5) + norm(pad, 1) * spec.get('pad_gain', 0.22) +
           norm(bass, 1) * spec.get('bass_gain', 0.32) + (norm(drums, 1) * spec.get('drum_gain', 0.3) if np.any(drums) else 0) +
           (norm(arp, 1) * spec.get('arp_gain', 0.18) if np.any(arp) else 0))
    if spec.get('room', 0):
        wet = reverb(mix, spec['room'])[:n]
        mix = mix + norm(wet, 1) * 0.25 * spec['room']
    # seamless loop: fold the tail back onto the start
    L = int(RATE * total)
    out = mix[:L].copy()
    out[:n - L] += mix[L:]
    return norm(out, 0.8)


def render_jingle(notes, bpm, root, mode, instname, chord_end=True, room=0.3, bass=True):
    spb = 60 / bpm
    end = max(s + d for s, d, _ in notes)
    n = int(RATE * (end * spb + 1.8))
    out = np.zeros(n)
    for k, (s, d, g) in enumerate(notes):
        x = inst(instname, hz(deg_to_midi(root + 12, mode, g)), d * spb * 0.95 + (0.6 if k == len(notes) - 1 else 0), 0.9, seed=k)
        i = int(s * spb * RATE); out[i:i + len(x)] += x[:n - i]
        if bass:
            b = inst('bass', hz(deg_to_midi(root - 12, mode, g - 7 if g >= 7 else g)), d * spb * 0.9, 0.4)
            out[i:i + len(b)] += b[:n - i] * 0.6
    if chord_end:
        s = notes[-1][0]
        for g in (0, 2, 4):
            x = inst('pad', hz(deg_to_midi(root, mode, g)), 1.5, 0.35)
            i = int(s * spb * RATE); out[i:i + len(x)] += x[:n - i]
    if room:
        out = out + norm(reverb(out, room)[:n], 1) * 0.2
    out *= env(n, 0.001, 0.4)
    return norm(out, 0.8)


TRACKS = {
    'mus_title': dict(bpm=92, root=62, mode='major', prog=[0, 4, 5, 3], bars=16, lead='bell', pad=True, arp='pluck', bass='root', drums='soft', seed=11, room=0.5),
    'mus_whangarei': dict(bpm=100, root=67, mode='major', prog=[0, 3, 4, 0, 5, 3, 1, 4], bars=16, lead='pluck', bass='walk', drums='shaker', seed=21, density=1.1),
    'mus_auckland': dict(bpm=116, root=60, mode='mixolydian', prog=[0, 6, 3, 0], bars=16, lead='synth', bass='pulse', drums='pop', seed=31, density=1.2),
    'mus_rotorua': dict(bpm=84, root=64, mode='dorian', prog=[0, 3, 0, 6], bars=16, lead='marimba', arp='marimba', arp_step=0.25, bass='long', drums='soft', seed=41, room=0.4),
    'mus_tongariro': dict(bpm=72, root=57, mode='minor', prog=[0, 5, 2, 6], bars=16, lead='flute', bass='long', drums='none', seed=51, room=0.8, density=0.7),
    'mus_wellington': dict(bpm=124, root=65, mode='major', prog=[0, 4, 1, 3], bars=16, lead='square', bass='pulse', drums='drive', seed=61, density=1.1, lead_gain=0.4),
    'mus_kaikoura': dict(bpm=96, root=62, mode='major', prog=[0, 5, 3, 4], bars=16, lead='flute', arp='pluck', arp_step=0.5, bass='root', drums='soft', seed=71, room=0.5),
    'mus_fiordland': dict(bpm=66, root=59, mode='minor', prog=[0, 5, 3, 4], bars=16, lead='bell', pad_inst='strings', bass='long', drums='none', seed=81, room=0.9, density=0.6),
    'mus_rakiura': dict(bpm=76, root=64, mode='lydian', prog=[0, 1, 0, 4], bars=16, lead='celesta', arp='celesta', arp_step=0.5, bass='long', drums='none', seed=91, room=0.8, density=0.8),
    'mus_route_north': dict(bpm=120, root=69, mode='major', prog=[0, 4, 5, 3], bars=16, lead='brass', bass='pulse', drums='march', seed=101, density=1.1, lead_oct=0),
    'mus_route_south': dict(bpm=112, root=66, mode='dorian', prog=[0, 6, 5, 6], bars=16, lead='strings', arp='pluck', bass='pulse', drums='march', seed=111, lead_oct=12),
    'mus_home': dict(bpm=88, root=60, mode='major', prog=[0, 5, 3, 4], bars=16, lead='piano', bass='root', drums='none', seed=121, room=0.3, density=0.9),
    'mus_clinic': dict(bpm=96, root=65, mode='major', prog=[0, 3, 1, 4], bars=8, lead='celesta', bass='root', drums='soft', seed=131, room=0.3),
    'mus_gym': dict(bpm=128, root=64, mode='minor', prog=[0, 5, 6, 4], bars=8, lead='synth', bass='pulse', drums='drive', seed=141, density=1.2),
    'mus_gorse': dict(bpm=100, root=60, mode='harmonic', prog=[0, 5, 0, 4], bars=8, lead='brass', bass='pulse', drums='march', seed=151, lead_oct=0),
    'mus_battle_wild': dict(bpm=150, root=57, mode='minor', prog=[0, 5, 6, 4], bars=16, lead='square', bass='pulse', drums='battle', seed=161, density=1.4, lead_gain=0.42),
    'mus_battle_trainer': dict(bpm=156, root=62, mode='dorian', prog=[0, 6, 5, 6, 0, 3, 4, 4], bars=16, lead='synth', bass='pulse', drums='battle', seed=171, density=1.4),
    'mus_battle_gym': dict(bpm=162, root=55, mode='harmonic', prog=[0, 5, 3, 4], bars=16, lead='brass', arp='synth', arp_step=0.25, bass='pulse', drums='battle', seed=181, density=1.3, lead_oct=12),
    'mus_battle_legend': dict(bpm=132, root=61, mode='minor', prog=[0, 5, 6, 4], bars=16, lead='strings', pad_inst='strings', arp='bell', bass='long', drums='epic', seed=191, room=0.6, lead_oct=12),
    'mus_whangarei_city': dict(bpm=108, root=65, mode='mixolydian', prog=[0, 3, 4, 0, 6, 3, 4, 4], bars=16, lead='pluck', arp='marimba', arp_step=0.5, bass='walk', drums='pop', seed=211, density=1.0),
    'mus_trading': dict(bpm=94, root=62, mode='major', prog=[0, 3, 1, 4], bars=8, lead='marimba', bass='root', drums='shaker', seed=221, room=0.35),
    'mus_plateau': dict(bpm=80, root=63, mode='dorian', prog=[0, 3, 6, 0], bars=16, lead='flute', arp='celesta', arp_step=0.5, bass='long', drums='soft', seed=231, room=0.7, density=0.8),
    'mus_rangitikei': dict(bpm=104, root=60, mode='major', prog=[0, 4, 3, 4], bars=16, lead='pluck', bass='walk', drums='shaker', seed=241, density=0.9),
    'mus_taranaki': dict(bpm=90, root=64, mode='mixolydian', prog=[0, 6, 3, 0], bars=16, lead='strings', arp='pluck', arp_step=0.5, bass='root', drums='soft', seed=251, room=0.6),
    'mus_bayofplenty': dict(bpm=112, root=67, mode='major', prog=[0, 5, 3, 4], bars=16, lead='marimba', arp='pluck', arp_step=0.25, bass='pulse', drums='shaker', seed=261, density=1.1),
    'mus_nelson': dict(bpm=98, root=62, mode='lydian', prog=[0, 1, 4, 0], bars=16, lead='bell', arp='pluck', arp_step=0.5, bass='root', drums='soft', seed=271, room=0.5),
    'mus_christchurch': dict(bpm=110, root=60, mode='dorian', prog=[0, 3, 4, 6], bars=16, lead='piano', pad_inst='strings', bass='walk', drums='pop', seed=281, density=1.0),
    'mus_cup': dict(bpm=166, root=57, mode='harmonic', prog=[0, 6, 5, 4], bars=16, lead='synth', arp='bell', arp_step=0.25, bass='pulse', drums='epic', seed=291, density=1.4, lead_oct=12),
    'mus_battle_villain': dict(bpm=148, root=58, mode='phrygian', prog=[0, 1, 0, 6], bars=16, lead='brass', bass='pulse', drums='battle', seed=201, density=1.2, lead_oct=0),
}

JINGLES = {
    'jin_victory': (dict(notes=[(0, 0.5, 4), (0.5, 0.5, 4), (1, 0.5, 4), (1.5, 1.5, 7), (3, 0.5, 5), (3.5, 0.5, 6), (4, 2, 7)], bpm=140, root=60, mode='major', inst='brass')),
    'jin_heal': (dict(notes=[(0, 0.5, 0), (0.5, 0.5, 2), (1, 0.5, 4), (1.5, 0.5, 7), (2, 1.5, 9)], bpm=110, root=65, mode='major', inst='celesta')),
    'jin_catch': (dict(notes=[(0, 0.25, 4), (0.25, 0.25, 5), (0.5, 0.25, 6), (0.75, 0.75, 7), (1.75, 0.25, 6), (2, 2, 9)], bpm=130, root=62, mode='major', inst='bell')),
    'jin_levelup': (dict(notes=[(0, 0.25, 0), (0.25, 0.25, 2), (0.5, 0.25, 4), (0.75, 1, 7)], bpm=150, root=67, mode='major', inst='square')),
    'jin_badge': (dict(notes=[(0, 1, 0), (1, 0.5, 4), (1.5, 0.5, 7), (2, 1, 9), (3, 0.5, 7), (3.5, 0.5, 9), (4, 2.5, 11)], bpm=120, root=60, mode='lydian', inst='brass')),
    'jin_evolve': (dict(notes=[(0, 0.5, 0), (0.5, 0.5, 1), (1, 0.5, 2), (1.5, 0.5, 3), (2, 0.5, 4), (2.5, 0.5, 5), (3, 0.5, 6), (3.5, 2.5, 7)], bpm=120, root=60, mode='major', inst='celesta')),
    'jin_item': (dict(notes=[(0, 0.5, 2), (0.5, 0.5, 4), (1, 1, 7)], bpm=140, root=64, mode='major', inst='bell')),
    'jin_sleep': (dict(notes=[(0, 1, 7), (1, 1, 4), (2, 1, 2), (3, 2, 0)], bpm=70, root=60, mode='major', inst='celesta')),
    'jin_chapter': (dict(notes=[(0, 0.5, 0), (0.5, 0.5, 4), (1, 0.5, 7), (1.5, 1.5, 11), (3, 2, 9)], bpm=100, root=62, mode='major', inst='strings')),
    'jin_travel': (dict(notes=[(0, 0.5, 0), (0.5, 0.5, 2), (1, 0.5, 4), (1.5, 0.5, 5), (2, 1.5, 7)], bpm=130, root=65, mode='major', inst='pluck')),
}


def render_jingle_named(k):
    j = JINGLES[k]
    return render_jingle(j['notes'], j['bpm'], j['root'], j['mode'], j['inst'])
