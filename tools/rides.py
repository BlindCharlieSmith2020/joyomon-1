# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1: New Zealand and the Pleasures of Life Itself 1.3.0 - Rainbow's End rides and Auckland Zoo animals: one timeline per ride drives both its
haptic pattern (data/haptics13.json, played on the iPhone Taptic Engine, the DualSense handles through GCController
haptics, and Android vibration and controller rumble) and its sound (synthesised from maths with tools/synth.py; no
recordings). Ride names are the park's; every description, sound and pattern here is our own.

A haptic step is [start ms, duration ms, low, high]: low is the weighty left motor, high the sharp right one."""
import math
import numpy as np
from synth import RATE, T, rng, env, perc, lowpass, highpass, bandpass, noise, sweep, tone, click, boom, place, norm, croak, whistle, fm_bell

STEP = 50   # ms between steps in continuous rumbles

def _c(v): return round(max(0.0, min(1.0, v)), 3)
def S(t, d, lo, hi): return [int(t), max(1, int(d)), _c(lo), _c(hi)]

# ---------------------------------------------------------------- segments: each returns (steps, audio) for d seconds
def seg_board(d, p):
    st = [S(0, 90, 0.85, 0.3), S(450, 40, 0.15, 0.9), S(700, 40, 0.15, 0.9)]
    a = np.zeros(int(RATE * d))
    place(a, lowpass(noise(0.15, 1), 900) * perc(int(RATE * 0.15), 30), 0.0, 0.9)
    place(a, click(2, 3500, 0.02), 0.45, 0.8); place(a, click(3, 3200, 0.02), 0.7, 0.8)
    return st, a

def seg_chain(d, p):
    rate = p.get('rate', 4.0); st = []; a = np.zeros(int(RATE * d)); n = int(d * rate)
    for i in range(n):
        f = i / max(1, n - 1)
        st.append(S(i * 1000 / rate, 30, 0.2 + 0.25 * f, 0.55 + 0.2 * f))
        place(a, click(10 + i, 2200, 0.02), i / rate, 0.7)
    a += lowpass(noise(d, 5), 110) * 0.6 * env(len(a), 0.3, 0.3)
    return st, a

def seg_hold(d, p):
    st = []; a = lowpass(noise(d, 7), 500) * 0.15 * env(int(RATE * d), 0.3, 0.3)
    for i in range(int(d / 0.8)):
        st += [S(i * 800, 60, 0.32, 0.0), S(i * 800 + 160, 70, 0.18, 0.0)]
    place(a, sweep(220, 180, 0.5) * perc(int(RATE * 0.5), 6) * 0.15, d * 0.4)   # a creak
    return st, a

def seg_drop(d, p):
    n = int(d * 1000 / STEP); st = []; r = rng(p.get('seed', 3))
    for i in range(n):
        f = i / max(1, n - 1)
        lo = 0.55 + 0.45 * min(1, f * 3) + r.uniform(-0.06, 0.06)
        hi = 0.95 - 0.5 * f + r.uniform(-0.05, 0.05)
        st.append(S(i * STEP, STEP, lo, hi))
    x = noise(d, 9); t = T(d)
    a = np.concatenate([bandpass(x[k:k + 2205], 400 + 3000 * (k / len(x)), 1.2) for k in range(0, len(x), 2205)])[:len(x)]
    return st, a * (0.3 + 0.7 * np.minimum(1, t / (d * 0.4)))

def seg_brake(d, p):
    st = [S(0, 120, 1.0, 1.0)] + [S(120 + i * STEP, STEP, 0.7 * (1 - i / 10), 0.5 * (1 - i / 10)) for i in range(10)]
    a = highpass(noise(d, 11), 2500) * perc(int(RATE * d), 3) * 0.6
    place(a, lowpass(noise(0.2, 12), 300) * perc(int(RATE * 0.2), 15), 0.0, 1.0)
    return st, a

def seg_loop(d, p):
    n = int(d * 1000 / STEP); st = []
    for i in range(n):
        f = i / max(1, n - 1); s = math.sin(math.pi * f)
        st.append(S(i * STEP, STEP, 0.3 + 0.7 * s, 0.2 + 0.3 * (1 - s)))
    t = T(d); a = lowpass(noise(d, 13), 1200) * (0.3 + 0.7 * np.sin(np.pi * t / d))
    return st, a

def seg_corkscrew(d, p):
    turns = p.get('turns', 2); n = int(d * 1000 / STEP); st = []
    for i in range(n):
        ph = i / n * turns * 2 * math.pi
        st.append(S(i * STEP, STEP, 0.45 + 0.5 * max(0, math.sin(ph)), 0.3 + 0.6 * max(0, -math.sin(ph))))
    t = T(d); a = lowpass(noise(d, 14), 1500) * (0.5 + 0.5 * np.abs(np.sin(np.pi * turns * t / d)))
    return st, a

def seg_spin(d, p):
    rate = p.get('rate', 1.5); st = []; t = T(d)
    for i in range(int(d * rate * 2)):
        side = i % 2
        st.append(S(i * 500 / rate, 140, 0.8 if side == 0 else 0.35, 0.35 if side == 0 else 0.85))
    a = lowpass(noise(d, 15), 900) * (0.4 + 0.6 * np.abs(np.sin(np.pi * rate * t))) + 0.3 * np.sin(2 * np.pi * 70 * t)
    return st, a

def seg_swing(d, p):
    period = p.get('period', 3.0); grow = p.get('grow', True); full = p.get('full', False); st = []; t = T(d)
    n = int(d * 1000 / STEP)
    for i in range(n):
        tt = i * STEP / 1000; amp = min(1, 0.35 + 0.65 * tt / d) if grow else 0.8
        bottom = abs(math.cos(2 * math.pi * tt / period))   # 1 at the bottom of each swing, 0 at the top
        lo = amp * bottom ** 2; hi = 0.05 if bottom < 0.2 else 0.25 * amp * bottom
        if full and tt > d * 0.6 and bottom < 0.15: lo, hi = 0.0, 0.6     # hanging upside down at the top
        st.append(S(i * STEP, STEP, lo, hi))
    a = lowpass(noise(d, 16), 1000) * np.abs(np.cos(2 * np.pi * t / period)) ** 2
    for k in range(int(d / period * 2)):
        place(a, sweep(300, 250, 0.4) * perc(int(RATE * 0.4), 5) * 0.12, k * period / 2 + period / 4)
    return st, a

def seg_bumps(d, p):
    r = rng(p.get('seed', 17)); st = []; tt = 0.0; a = np.zeros(int(RATE * d)); t = T(d)
    a += 0.15 * np.sin(2 * np.pi * 110 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.25 * t)) + 0.1 * np.sin(2 * np.pi * 165 * t)
    while tt < d - 0.3:
        s = r.uniform(0.4, 1.0)
        st.append(S(tt * 1000, r.uniform(60, 160), s, r.uniform(0.2, 0.8)))
        place(a, lowpass(noise(0.2, int(tt * 100)), 250) * perc(int(RATE * 0.2), 20), tt, s)
        tt += r.uniform(0.3, 0.9)
    return st, a

def seg_splash(d, p):
    st = [S(0, 250, 1.0, 1.0)] + [S(250 + i * 100, 80, 0.4 * (1 - i / 12), 0.6 * (1 - i / 12)) for i in range(12)]
    a = bandpass(noise(d, 18), 1800, 0.6) * perc(int(RATE * d), 2.5)
    place(a, lowpass(noise(0.3, 19), 200) * perc(int(RATE * 0.3), 12), 0, 1.2)
    return st, a

def seg_float(d, p):
    n = int(d * 1000 / STEP); st = []; t = T(d)
    for i in range(n):
        s = 0.5 + 0.5 * math.sin(2 * math.pi * (i * STEP / 1000) * 0.6)
        st.append(S(i * STEP, STEP, 0.08 + 0.12 * s, 0.03 + 0.08 * s))
    a = bandpass(noise(d, 20), 700, 1.0) * (0.3 + 0.3 * np.sin(2 * np.pi * 0.6 * t)) * 0.5
    return st, a

def seg_engine(d, p):
    pitch = p.get('pitch', 90); r = rng(p.get('seed', 21)); n = int(d * 1000 / STEP); st = []; t = T(d)
    for i in range(n):
        st.append(S(i * STEP, STEP, 0.3 + r.uniform(0, 0.15), 0.25 + r.uniform(0, 0.15)))
    f = pitch * (1 + 0.25 * np.sin(2 * np.pi * 0.2 * t))
    ph = 2 * np.pi * np.cumsum(f) / RATE
    a = (np.sign(np.sin(ph)) * 0.3 + 0.3 * np.sin(2 * ph)) * 0.5 + lowpass(noise(d, 22), 400) * 0.3
    return st, lowpass(a, 1200)

def seg_crash(d, p):
    r = rng(p.get('seed', 23)); st = []; a = np.zeros(int(RATE * d)); t = T(d)
    a += 0.08 * np.sign(np.sin(2 * np.pi * 50 * t)) * 0.5   # the buzz of the electric floor
    tt = 0.5
    while tt < d - 0.3:
        st.append(S(tt * 1000, 90, 1.0, 0.75)); st.append(S(tt * 1000 + 100, 120, 0.3, 0.1))
        place(a, lowpass(noise(0.25, int(tt * 10)), 500) * perc(int(RATE * 0.25), 18), tt, 1.0)
        tt += r.uniform(0.9, 2.0)
    return st, a

def seg_organ(d, p):
    n = int(d * 1000 / STEP); st = []
    for i in range(n):
        s = 0.5 + 0.5 * math.sin(2 * math.pi * (i * STEP / 1000) * 0.5)
        st.append(S(i * STEP, STEP, 0.12 + 0.15 * s, 0.05))
    melody = [392, 440, 494, 523, 494, 440, 392, 330, 349, 392, 440, 392]
    a = np.zeros(int(RATE * d)); beat = 0.42
    for k in range(int(d / beat)):
        f = melody[k % len(melody)]
        place(a, tone(f, beat, (1, 0.5, 0.3, 0.2)) * env(int(RATE * beat), 0.01, 0.1) * 0.35, k * beat)
        place(a, tone(f / 2, beat * 0.5, (1, 0.3)) * env(int(RATE * beat * 0.5), 0.01, 0.1) * 0.2, k * beat)
    return st, a

def seg_bounce(d, p):
    n = p.get('n', 5); st = []; a = np.zeros(int(RATE * d)); per = d / n
    for k in range(n):
        t0 = k * per
        for j in range(4): st.append(S((t0 + j * per * 0.12) * 1000, 30, 0.15, 0.5 - j * 0.08))
        st.append(S((t0 + per * 0.6) * 1000, 160, 0.85, 0.2))
        place(a, sweep(500, 180, per * 0.5) * env(int(RATE * per * 0.5), 0.01, 0.1) * 0.3, t0 + per * 0.4)
        place(a, lowpass(noise(0.12, k), 300) * perc(int(RATE * 0.12), 30), t0 + per * 0.6, 0.8)
    return st, a

def seg_arcade(d, p):
    r = rng(p.get('seed', 24)); st = []; a = np.zeros(int(RATE * d))
    tt = 0.0
    while tt < d - 0.2:
        f = r.choice([523, 659, 784, 1046, 880])
        st.append(S(tt * 1000, 25, 0.0, 0.45))
        place(a, np.sign(np.sin(2 * np.pi * f * T(0.09))) * env(int(RATE * 0.09), 0.002, 0.02) * 0.2, tt)
        tt += r.uniform(0.12, 0.45)
    return st, a

def seg_train(d, p):
    st = []; a = np.zeros(int(RATE * d)); per = p.get('per', 0.6); t = T(d)
    for k in range(int(d / per)):
        st += [S(k * per * 1000, 35, 0.35, 0.4), S(k * per * 1000 + 120, 35, 0.3, 0.35)]
        place(a, click(30 + k, 1500, 0.03), k * per, 0.8); place(a, click(60 + k, 1400, 0.03), k * per + 0.12, 0.7)
    for dip in p.get('dips', []):
        st += [S(dip * 1000 + i * STEP, STEP, 0.6 - i * 0.05, 0.2) for i in range(8)]
    a += lowpass(noise(d, 25), 600) * 0.25
    return st, a

def seg_flight(d, p):
    n = int(d * 1000 / STEP); st = []; t = T(d)
    for i in range(n):
        tt = i * STEP / 1000; up = 0.5 + 0.5 * math.sin(2 * math.pi * tt / 4.0)
        st.append(S(i * STEP, STEP, 0.15 + 0.25 * up, 0.1 + 0.3 * (1 - up)))
    a = 0.2 * np.sin(2 * np.pi * (300 + 200 * np.sin(2 * np.pi * t / 4.0)) * t) * 0.5 + lowpass(noise(d, 26), 800) * 0.3
    return st, a

def seg_play(d, p):
    st = []; a = np.zeros(int(RATE * d))
    for k in range(int(d / 0.35)):
        st.append(S(k * 350, 50, 0.4 if k % 2 == 0 else 0.25, 0.2))
        place(a, lowpass(noise(0.08, k + 40), 600) * perc(int(RATE * 0.08), 40), k * 0.35, 0.6)
    slide = d * 0.65
    st += [S(slide * 1000 + i * STEP, STEP, 0.25, 0.5 - i * 0.02) for i in range(20)]
    place(a, bandpass(noise(1.0, 41), 2500, 1.0) * env(int(RATE * 1.0), 0.05, 0.3) * 0.5, slide)
    return st, a

def seg_pedal(d, p):
    st = []; a = np.zeros(int(RATE * d)); t = T(d)
    for k in range(int(d / 0.5)):
        st.append(S(k * 500, 80, 0.3, 0.1)); st.append(S(k * 500 + 250, 80, 0.1, 0.3))
        place(a, click(70 + k, 900, 0.03), k * 0.5, 0.5)
    place(a, fm_bell(1400, 0.8, 2.0, 1.0, 6.0) * 0.4, 0.3)
    a += lowpass(noise(d, 27), 700) * 0.2 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.3 * t))
    return st, a

def seg_lasers(d, p):
    r = rng(p.get('seed', 28)); st = []; a = np.zeros(int(RATE * d)); tt = 0.3
    while tt < d - 0.3:
        st.append(S(tt * 1000, 40, 0.1, 0.9))
        place(a, sweep(2400, 600, 0.15) * env(int(RATE * 0.15), 0.002, 0.05) * 0.35, tt)
        if r.uniform() < 0.3:
            st.append(S(tt * 1000 + 200, 200, 0.7, 0.3)); place(a, boom(70, 0.4) * 0.6, tt + 0.2)
        tt += r.uniform(0.25, 0.7)
    t = T(d); a += 0.1 * np.sin(2 * np.pi * 55 * t)
    return st, a

def seg_wash(d, p):
    st = []; a = np.zeros(int(RATE * d)); t = T(d)
    n = int(d * 1000 / STEP)
    for i in range(n):
        tt = i * STEP / 1000; brush = 0.5 + 0.5 * math.sin(2 * math.pi * tt * 2.0)
        st.append(S(i * STEP, STEP, 0.1 + 0.15 * brush, 0.15 + 0.2 * (1 - brush)))
    a = bandpass(noise(d, 29), 1500, 0.8) * (0.3 + 0.3 * np.sin(2 * np.pi * 2.0 * t)) + bandpass(noise(d, 30), 4000, 1.0) * 0.2
    return st, a

def seg_song(d, p):
    st = []; a = np.zeros(int(RATE * d)); beat = 0.5; notes = [196, 247, 294, 247, 220, 262, 330, 262]
    for k in range(int(d / beat)):
        st.append(S(k * beat * 1000, 60, 0.25 if k % 2 == 0 else 0.12, 0.15))
        place(a, tone(notes[k % 8], beat * 0.9, (1, 0.6, 0.3)) * env(int(RATE * beat * 0.9), 0.01, 0.2) * 0.3, k * beat)
        if k % 4 == 3: place(a, croak(30, 0.25, 1100, k) * 0.4, k * beat + 0.2)   # a cluck
    return st, a

def seg_soft(d, p):
    st = [S(k * 1500, 300, 0.1, 0.02) for k in range(int(d / 1.5))]
    t = T(d); a = 0.1 * np.sin(2 * np.pi * 262 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.3 * t)) + 0.08 * np.sin(2 * np.pi * 392 * t)
    return st, a * env(len(a), 0.5, 0.8)

SEG = {k[4:]: v for k, v in globals().items() if k.startswith('seg_')}

def render(timeline):
    """[(kind, seconds, params)] -> (steps, audio)"""
    steps, parts, t = [], [], 0.0
    for kind, d, p in timeline:
        st, a = SEG[kind](d, p or {})
        steps += [[s[0] + int(t * 1000), s[1], s[2], s[3]] for s in st if s[0] < d * 1000]
        a = np.asarray(a, float)[:int(RATE * d)]
        if len(a) < int(RATE * d): a = np.concatenate([a, np.zeros(int(RATE * d) - len(a))])
        parts.append(norm(a, 0.8) * (p or {}).get('gain', 1.0)); t += d
    audio = np.concatenate(parts)
    audio *= env(len(audio), 0.02, 0.4)
    return steps, norm(audio, 0.85)

# ---------------------------------------------------------------- the rides
# id, name, zone, one-line description, how it feels (for the report and the ride operator), timeline
RIDES = [
    ('stratosfear', 'Stratosfear', 'thrill', "a giant swinging arm that rocks higher and higher, thirty metres up, until it goes right over the top",
     "Long swells that grow with every swing, a floaty nothing at the top, then upside-down pauses that go light and buzzy.",
     [('board', 1.2, {}), ('swing', 14.0, {'period': 3.2, 'full': True}), ('brake', 1.6, {})]),
    ('invader', 'Invader', 'thrill', "a spinning disc of seats that glides back and forth along an eighty metre track, fast enough to make your stomach float",
     "Alternating left and right spin pulses riding on a sliding swell as the disc rushes along the track.",
     [('board', 1.2, {}), ('spin', 6.0, {'rate': 1.2}), ('loop', 3.0, {}), ('spin', 5.0, {'rate': 2.0}), ('brake', 1.4, {})]),
    ('fearfall', 'FearFall', 'thrill', "a drop tower eighteen storeys tall. You rise slowly to the very top, wait, and then fall",
     "A slow climbing tick that gets stronger, a long heartbeat pause at the top, then a sharp, heavy drop buzz and a hard brake.",
     [('board', 1.2, {}), ('chain', 7.0, {'rate': 3.0}), ('hold', 3.2, {}), ('drop', 2.2, {'seed': 4}), ('brake', 1.6, {})]),
    ('power_surge', 'Power Surge', 'thrill', "a ride that spins you three different ways at once: around, over and sideways. Its thrill rating is aggressive",
     "Rhythmic pulses that flip between the heavy and the sharp motor as you spin, speeding up into a frantic beat.",
     [('board', 1.2, {}), ('spin', 5.0, {'rate': 1.0}), ('spin', 5.0, {'rate': 1.8}), ('spin', 4.0, {'rate': 2.6}), ('brake', 1.4, {})]),
    ('corkscrew', 'Corkscrew Coaster', 'thrill', "the park's classic roller coaster: up the chain lift, down the big drop, round a loop and through a double corkscrew",
     "Chain-lift ticks, a heavy rumble on the drop, a swelling squeeze through the loop, then two twisting rolls that sweep from one hand to the other.",
     [('board', 1.2, {}), ('chain', 5.0, {'rate': 4.0}), ('drop', 2.2, {'seed': 6}), ('loop', 2.4, {}), ('corkscrew', 3.6, {'turns': 2}), ('train', 2.0, {'per': 0.4}), ('brake', 1.4, {})]),
    ('pacifica', 'Pacifica, the Pirate Ship', 'thrill', "a huge pirate ship that swings seventy-five degrees each way. Sit at the back for a moment of weightlessness",
     "Deep, rolling swells that build with every swing, with a floaty pause at the top of each one.",
     [('board', 1.0, {}), ('swing', 14.0, {'period': 4.5}), ('brake', 1.2, {})]),
    ('motion_master', 'Motion Master', 'thrill', "the motion simulator theatre, a classic from the park's earlier years: your seat lurches and tilts in time with a film",
     "Random jolts and tilts of different sizes, like a bumpy chase, under a low humming soundtrack.",
     [('board', 1.0, {}), ('bumps', 14.0, {'seed': 31}), ('brake', 1.0, {})]),
    ('log_flume', 'Log Flume', 'exciting', "a log boat through the Enchanted Forest that floats along the water, climbs a ramp and plunges into the lake",
     "A soft bobbing float, the clicks of the lift, then a big wet splash burst that ripples away.",
     [('board', 1.0, {}), ('float', 5.0, {}), ('chain', 3.0, {'rate': 3.0}), ('drop', 1.5, {'seed': 8}), ('splash', 2.5, {}), ('float', 2.0, {})]),
    ('gold_rush', 'Gold Rush', 'exciting', "a family coaster that races through a gold mine, dodging falling beams and explosions before zooming out by the lake",
     "Clickety-clack rails with little dips, and deep thuds for every explosion in the mine.",
     [('board', 1.0, {}), ('train', 4.0, {'per': 0.45, 'dips': [1.5, 3.0]}), ('lasers', 3.0, {'seed': 9}), ('train', 4.0, {'per': 0.35, 'dips': [1.0]}), ('brake', 1.2, {})]),
    ('scorpion_karts', 'Scorpion Karts', 'exciting', "go-karts on a racing track: wait for the green light, then race your friends",
     "A rough, rumbling engine buzz that rises and falls with the throttle.",
     [('board', 0.8, {}), ('engine', 12.0, {'pitch': 95}), ('brake', 1.0, {})]),
    ('deep_dive_dodgems', 'Deep Dive Dodgems', 'exciting', "dodgem cars in an underwater cave lit with black lights, with glowing sea creatures all around",
     "A low electric buzz with big, sudden bangs every time you hit someone.",
     [('board', 0.8, {}), ('crash', 12.0, {'seed': 10}), ('brake', 0.8, {})]),
    ('bumper_boats', 'Bumper Boats', 'fun', "little round boats in a pool. Race, bump and splash, or just spin about",
     "A gentle bobbing float, the purr of the motor, and a splashy bump now and then.",
     [('board', 0.8, {}), ('float', 4.0, {}), ('crash', 4.0, {'seed': 11}), ('splash', 2.0, {}), ('float', 2.0, {})]),
    ('family_karts', 'Family Karts', 'fun', "a twisty kart course with a thirty metre straight. Drive yourself or take a passenger",
     "A softer, smoother engine buzz than the Scorpion Karts.",
     [('board', 0.8, {}), ('engine', 11.0, {'pitch': 70, 'seed': 12}), ('brake', 1.0, {})]),
    ('rainbow_playlab', 'Rainbow Playlab', 'fun', "the arcade, full of games and virtual reality pods. Entry is free; the games cost a little",
     "Light little ticks on the sharp motor, like buttons and coin slots.",
     [('arcade', 8.0, {'seed': 13})]),
    ('sideshow_alley', 'Sideshow Alley', 'fun', "carnival games of skill and luck, with prizes on the shelves",
     "Quick ticks, a pause, and a happy double pulse when you win.",
     [('arcade', 5.0, {'seed': 14}), ('hold', 1.6, {}), ('bounce', 2.0, {'n': 2})]),
    ('spectra', 'Spectra', 'fun', "a big immersive theatre where you blast targets with a laser blaster while the seats and room join in",
     "Sharp zaps on every laser shot, with heavy booms when the special effects go off.",
     [('board', 1.0, {}), ('lasers', 12.0, {'seed': 15}), ('brake', 1.0, {})]),
    ('choco_express', 'Choco Express', 'kidz', "a little roller coaster for kids, with twists and turns",
     "Gentle clickety-clack with small, happy dips.",
     [('board', 0.8, {}), ('train', 9.0, {'per': 0.5, 'dips': [2.0, 4.5, 7.0]}), ('brake', 0.8, {})]),
    ('space_shuttles', 'Space Shuttles', 'kidz', "kids pilot their own rocket, round and round, climbing and swooping through the galaxy",
     "Slow rising and swooping waves, with a hum that climbs as you go up.",
     [('board', 0.8, {}), ('flight', 10.0, {}), ('brake', 0.8, {})]),
    ('surf_n_swing', 'Surf n Swing', 'kidz', "a gentle ride that glides and swings you through the air. Wave your hands",
     "Soft, even swings that never go too high.",
     [('board', 0.8, {}), ('swing', 9.0, {'period': 2.6, 'grow': False}), ('brake', 0.8, {})]),
    ('car_wash_convoy', 'Car Wash Convoy', 'kidz', "little cars and trucks that roll through a pretend car wash",
     "A brushing, swishing buzz that sweeps back and forth.",
     [('board', 0.8, {}), ('wash', 8.0, {}), ('brake', 0.6, {})]),
    ('carousel', 'Carousel', 'kidz', "the merry-go-round, with horses that go up and down and a sleigh to sit in",
     "A soft, slow wave, rising and falling with your horse, under the organ music.",
     [('board', 0.6, {}), ('organ', 11.0, {})]),
    ('jumpin_star', "Jumpin' Star", 'kidz', "a little tower that lifts kids to the top and bounces them all the way down",
     "Tiny rising ticks, then a bouncy thump, over and over on the way down.",
     [('board', 0.8, {}), ('chain', 2.5, {'rate': 3.0}), ('bounce', 6.0, {'n': 6}), ('brake', 0.6, {})]),
    ('magic_bikes', 'Magic Bikes', 'kidz', "flying bikes: pedal to climb higher, relax to sweep back down",
     "A left-right pedalling rhythm under a gentle swooping wave.",
     [('board', 0.6, {}), ('pedal', 5.0, {}), ('flight', 5.0, {})]),
    ('fortress_of_fun', 'Fortress of Fun', 'kidz', "a big soft play fortress with slides, tunnels and obstacles. Socks on",
     "Footstep thumps as you climb, then a long sliding rush.",
     [('play', 9.0, {})]),
    ('enzos_raceway', "Enzo's Country Raceway", 'kidz', "little cars for kids eight and under, puttering round a country road",
     "A tiny, putt-putting engine buzz.",
     [('board', 0.6, {}), ('engine', 8.0, {'pitch': 55, 'seed': 16}), ('brake', 0.6, {})]),
    ('dixie_chickens', 'The Dixie Chickens', 'kidz', "a show of singing animatronic chickens telling jokes, led by Elvis Poultry",
     "A soft beat on the heavy motor, in time with the song.",
     [('song', 10.0, {})]),
    ('tot_spot', 'The Tot Spot', 'kidz', "a soft play room for little ones, one and under, with benches round the edge for grown-ups",
     "Just a few soft, slow pulses. It's very calm in here.",
     [('soft', 6.0, {})]),
]

# ---------------------------------------------------------------- Auckland Zoo: area, animals (id, name, what you hear, call recipe)
def call_lion():
    d = 2.6; t = T(d); f = 90 + 40 * np.sin(np.pi * t / d)
    x = np.sin(2 * np.pi * np.cumsum(f) / RATE) * 0.6 + lowpass(noise(d, 1), 500) * 0.6
    return lowpass(x, 900) * env(len(x), 0.3, 1.0)
def call_hippo():
    d = 2.0; x = np.concatenate([croak(18, 0.45, 300, k) * 0.9 for k in range(4)])
    return lowpass(x, 600)
def call_giraffe():
    d = 2.0; t = T(d); return lowpass(noise(d, 2), 120) * 0.4 * (0.5 + 0.5 * np.sin(2 * np.pi * 1.5 * t))   # a soft low hum
def call_zebra():
    return np.concatenate([whistle(900, 500, 0.18) for _ in range(5)] + [croak(25, 0.4, 700, 3)])
def call_meerkat():
    return np.concatenate([whistle(2400, 2000, 0.06) * 0.6 for _ in range(9)])
def call_tiger():
    d = 1.6; t = T(d); x = lowpass(noise(d, 3), 350) * (np.sin(2 * np.pi * 8 * t) > 0) + 0.5 * np.sin(2 * np.pi * 70 * t)
    return x * env(len(x), 0.1, 0.6)
def call_orangutan():
    d = 3.0; t = T(d); f = 180 + 120 * (t / d)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * env(len(t), 0.4, 0.8) * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * t))
def call_siamang():
    return np.concatenate([whistle(500 + 120 * k, 900 + 150 * k, 0.25, 0.1) for k in range(6)] + [whistle(1500, 700, 0.6)])
def call_otter():
    return np.concatenate([whistle(3000, 3800, 0.05) * 0.7 for _ in range(6)] + [whistle(2800, 3400, 0.12)])
def call_kangaroo():
    return np.concatenate([lowpass(noise(0.08, k), 300) * perc(int(RATE * 0.08), 30) for k in range(6) for _ in (0,)] + [np.zeros(int(RATE * 0.3))]) * 1.0
def call_devil():
    d = 1.5; t = T(d); return bandpass(noise(d, 4), 900, 1.0) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * t)) * env(len(t), 0.05, 0.4)
def call_monkey():
    return np.concatenate([whistle(1800, 2600, 0.08) for _ in range(4)] + [whistle(2600, 1400, 0.3)])
def call_alligator():
    d = 2.0; t = T(d); return lowpass(noise(d, 5), 90) * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * t)) * env(len(t), 0.2, 0.6)
def call_tortoise():
    d = 2.0; x = np.zeros(int(RATE * d)); place(x, lowpass(noise(0.4, 6), 200) * perc(int(RATE * 0.4), 6), 0.4); place(x, bandpass(noise(0.6, 7), 600, 1) * perc(int(RATE * 0.6), 5) * 0.4, 1.2)
    return x
def call_sealion():
    return np.concatenate([croak(40, 0.35, 500, k) for k in range(4)])
def call_kea():
    return np.concatenate([whistle(1800, 2600, 0.25, 0.2), whistle(2600, 1500, 0.35, 0.2)])
def call_kiwi():
    return np.concatenate([whistle(1500, 2700, 0.35) for _ in range(5)])
def call_tuatara():
    d = 1.0; x = np.zeros(int(RATE * d)); place(x, click(5, 900, 0.03), 0.2); place(x, lowpass(noise(0.3, 8), 400) * perc(int(RATE * 0.3), 10) * 0.3, 0.5)
    return x
def call_penguin():
    return np.concatenate([croak(55, 0.3, 900, k) for k in range(3)] + [whistle(900, 600, 0.4)])
def call_redpanda():
    return np.concatenate([whistle(3200, 3000, 0.05) * (0.5 + 0.5 * (k % 2)) for k in range(10)])

ZOO = [
    ('te_wao_nui', 'Te Wao Nui, the Aotearoa New Zealand track', [
        ('kiwi', 'the nocturnal house, where kiwi fossick in the dark', call_kiwi),
        ('kea', 'the kea aviary, where cheeky kea test everything with their beaks', call_kea),
        ('tuatara', 'the tuatara enclosure, warm and still', call_tuatara),
        ('penguin', 'the penguin pool, full of kororā zipping under the water', call_penguin),
        ('sealion', 'the coast, where sea lions and fur seals bark from the rocks', call_sealion),
    ]),
    ('africa', 'The African savannah', [
        ('lion', 'the lion pride, lazing in the sun until one of them roars', call_lion),
        ('giraffe', 'the giraffe platform, at head height with the giraffes', call_giraffe),
        ('zebra', 'the zebra plains', call_zebra),
        ('hippo', 'the hippo pool, with grunts and big splashes', call_hippo),
        ('meerkat', 'the meerkat mound, with lookouts chirping warnings', call_meerkat),
    ]),
    ('south_east_asia', 'The South East Asia Jungle Track', [
        ('tiger', 'the tiger walk, with a big cat pacing by the glass', call_tiger),
        ('orangutan', 'the orangutan towers, high in the ropes', call_orangutan),
        ('siamang', 'the siamang island, where the gibbons whoop together', call_siamang),
        ('otter', 'the otter stream, with squeaking small-clawed otters', call_otter),
        ('redpanda', 'the red panda trees, with soft little squeaks above you', call_redpanda),
    ]),
    ('australia', 'The Australia Bush Track', [
        ('kangaroo', 'the walk-through kangaroo and wallaby paddock', call_kangaroo),
        ('devil', 'the Tasmanian devil den, with growly squabbles', call_devil),
    ]),
    ('south_america', 'The South America Rainforest Track', [
        ('monkey', 'the monkey trees, with chattering primates', call_monkey),
        ('alligator', 'the alligator lagoon, with a deep rumbling bellow', call_alligator),
        ('tortoise', 'the giant tortoise yard, slow munching and the odd shell knock', call_tortoise),
    ]),
]

def zoo_haptic(aid):
    """Animal calls get a short pattern that matches their call: roars rumble, squeaks tick."""
    big = {'lion': (0.9, 0.2, 2400), 'hippo': (0.8, 0.2, 1800), 'tiger': (0.85, 0.3, 1500), 'alligator': (0.9, 0.05, 1800), 'sealion': (0.6, 0.3, 1400),
           'orangutan': (0.5, 0.2, 2800), 'giraffe': (0.3, 0.0, 1800), 'tortoise': (0.4, 0.2, 1600), 'kangaroo': (0.5, 0.2, 800)}
    if aid in big:
        lo, hi, ms = big[aid]
        return [S(i * STEP, STEP, lo * math.sin(math.pi * i * STEP / ms), hi) for i in range(int(ms / STEP))]
    return [S(i * 120, 30, 0.05, 0.6) for i in range(8)]

def haptics():
    out = {}
    for rid, name, zone, desc, feel, tl in RIDES:
        out['ride_' + rid] = render(tl)[0]
    for zid, zname, animals in ZOO:
        for aid, what, fn in animals:
            out['zoo_' + aid] = zoo_haptic(aid)
    out['park_gate'] = [S(0, 60, 0.3, 0.6), S(150, 60, 0.3, 0.6), S(400, 200, 0.6, 0.2)]
    out['lab_scanner'] = [S(i * 80, 40, 0.1, 0.4 + 0.05 * i) for i in range(10)] + [S(900, 150, 0.5, 0.9)]
    return out

def sounds():
    """key -> (description, function returning audio)"""
    out = {}
    for rid, name, zone, desc, feel, tl in RIDES:
        out['ride_' + rid] = (f"Riding {name} at Rainbow's End", (lambda tl=tl: render(tl)[1]))
    for zid, zname, animals in ZOO:
        for aid, what, fn in animals:
            out['zoo_' + aid] = (f"Auckland Zoo: {what.split(',')[0]}", (lambda fn=fn: norm(np.asarray(fn(), float) * env(len(fn()), 0.01, 0.1), 0.8)))
    out['park_gate'] = ("The Rainbow's End entrance turnstile", lambda: norm(np.concatenate([click(1, 2500, 0.03), np.zeros(1500), click(2, 2200, 0.03), np.zeros(3000), lowpass(noise(0.3, 3), 500) * perc(int(RATE * 0.3), 12)]), 0.8))
    out['lab_scanner'] = ("A research lab scanner reading a Joyomon", lambda: norm(np.concatenate([np.sin(2 * np.pi * (800 + 100 * k) * T(0.06)) * 0.4 for k in range(10)] + [fm_bell(1600, 0.6, 2.0, 1.5, 5.0)]), 0.8))
    return out
