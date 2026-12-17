# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1: New Zealand and the Pleasures of Life Itself - render every built-in sound into Resources/Sounds and write SoundData.swift.

  python3 tools/gen_sounds.py           everything
  python3 tools/gen_sounds.py --list    only SoundData.swift
  python3 tools/gen_sounds.py --only mus_title,call_tui
Short sounds are 22.05 kHz mono WAV; music and ambience are AAC (.m4a) made with ffmpeg."""
import os, sys, wave, subprocess, tempfile
import zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from synth import *  # noqa
import music as MU
from sound_folders import sound_path

ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, 'Resources', 'Sounds')

SOUNDS = {}   # key -> (func, desc, loops, kind)


def snd(key, desc, loops=False, kind='wav'):
    def deco(f):
        SOUNDS[key] = (f, desc, loops, kind)
        return f
    return deco


def reg(key, desc, f, loops=False, kind='wav'):
    SOUNDS[key] = (f, desc, loops, kind)


# ---------------------------------------------------------------- UI
reg('menu_move', 'Moving through a menu', lambda: norm(fm_bell(1200, 0.08, 2, 0.5, 40), 0.5))
reg('menu_select', 'Choosing a menu item', lambda: norm(np.concatenate([fm_bell(900, 0.06, 2, 0.6, 30), fm_bell(1350, 0.12, 2, 0.6, 25)]), 0.6))
reg('menu_back', 'Going back in a menu', lambda: norm(np.concatenate([fm_bell(1000, 0.06, 2, 0.6, 30), fm_bell(700, 0.12, 2, 0.6, 25)]), 0.55))
reg('menu_edge', 'Wrapping round the top or bottom of a menu', lambda: norm(fm_bell(500, 0.15, 1.4, 1.5, 20), 0.5))
reg('menu_toggle', 'Changing a setting', lambda: norm(mix(fm_bell(1600, 0.07, 3, 0.4, 45), 0.5 * click(1, 2000)), 0.5))
reg('dialog_next', 'Next line of dialogue', lambda: norm(fm_bell(1500, 0.05, 2, 0.3, 60), 0.35))
reg('text_prompt', 'A name or nickname box opens', lambda: norm(np.concatenate([fm_bell(1000, 0.08, 2, 0.5, 30), fm_bell(1500, 0.08, 2, 0.5, 30), fm_bell(2000, 0.15, 2, 0.5, 25)]), 0.5))

# ---------------------------------------------------------------- footsteps
def step_sound(surface, v):
    r = np.random.default_rng(zlib.crc32(f'{surface}{v}'.encode()))
    s = int(r.integers(1, 1 << 30))
    d = 0.25
    if surface == 'grass':
        x = highpass(noise(0.18, s), 1500) * env(int(RATE * 0.18), 0.02, 0.12) * 0.5
        x = np.concatenate([x, silence(0.02)])
    elif surface == 'tallgrass':
        x = bandpass(noise(0.35, s), 3000 + 500 * v, 0.8) * np.sin(np.pi * T(0.35) / 0.35) ** 2
    elif surface == 'gravel':
        x = silence(0.22)
        for k in range(14):
            place(x, click(s + k, 2500 + r.integers(0, 2500), 0.01) * r.uniform(0.3, 1), r.uniform(0, 0.15))
        x += lowpass(noise(0.22, s), 400) * perc(len(x), 25) * 0.4
    elif surface == 'sand':
        x = lowpass(noise(0.25, s), 1800) * np.sin(np.pi * T(0.25) / 0.25) ** 3 * 0.7
    elif surface == 'wood':
        t = T(0.2)
        f = 180 + 20 * v
        x = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.7 * t)) * np.exp(-t * 30) + bandpass(noise(0.2, s), 900, 1) * np.exp(-t * 60)
    elif surface == 'tile':
        t = T(0.15)
        x = bandpass(noise(0.15, s), 3500, 2) * np.exp(-t * 70) + 0.3 * np.sin(2 * np.pi * 900 * t) * np.exp(-t * 50)
    elif surface == 'carpet':
        t = T(0.15)
        x = lowpass(noise(0.15, s), 500) * np.exp(-t * 30)
    elif surface == 'snow':
        x = silence(0.28)
        for k in range(10):
            place(x, bandpass(noise(0.02, s + k), 2000 + r.integers(0, 3000), 3) * perc(int(RATE * 0.02), 150), 0.02 + k * 0.018)
        x += lowpass(noise(0.28, s), 600) * perc(len(x), 15) * 0.5
    elif surface == 'mud':
        t = T(0.3)
        x = lowpass(noise(0.3, s), 300) * np.exp(-t * 12) + 0.4 * np.sin(2 * np.pi * np.cumsum(200 + 300 * t) / RATE) * np.exp(-((t - 0.18) / 0.03) ** 2)
    elif surface == 'water':
        t = T(0.35)
        x = bandpass(noise(0.35, s), 1500, 0.7) * np.exp(-t * 10)
        for k in range(5):
            place(x, sweep(600 + r.integers(0, 900), 1500 + r.integers(0, 1500), 0.03) * perc(int(RATE * 0.03), 80) * 0.3, r.uniform(0.02, 0.25))
    elif surface == 'concrete':
        t = T(0.16)
        x = bandpass(noise(0.16, s), 1800, 1) * np.exp(-t * 45) + lowpass(noise(0.16, s + 1), 300) * np.exp(-t * 35)
    elif surface == 'metal':
        # a hollow chequer-plate step: a bright clang with a short ring
        t = T(0.45)
        f = 420 + 35 * v
        x = (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 2.76 * t) + 0.35 * np.sin(2 * np.pi * f * 5.4 * t)) * np.exp(-t * 9) * 0.5
        x += bandpass(noise(0.45, s), 3000, 1.5) * np.exp(-t * 60) * 0.8
    elif surface == 'ramp':
        # an aluminium ramp: a dull boom under the foot, with a little rattle
        t = T(0.3)
        x = np.sin(2 * np.pi * (110 + 10 * v) * t) * np.exp(-t * 14) + 0.4 * bandpass(noise(0.3, s), 1200, 1.2) * np.exp(-t * 40)
        x += 0.15 * np.sin(2 * np.pi * 760 * t) * np.exp(-t * 25)
    elif surface == 'driveway':
        t = T(0.2)
        x = bandpass(noise(0.2, s), 1500, 1) * np.exp(-t * 40) + lowpass(noise(0.2, s + 1), 350) * np.exp(-t * 30)
        for k in range(4):
            place(x, click(s + k, 3000 + r.integers(0, 2000), 0.008) * r.uniform(0.2, 0.5), r.uniform(0.01, 0.1))
    else:  # rock
        t = T(0.25)
        x = lowpass(noise(0.25, s), 350) * np.exp(-t * 20) + 0.3 * highpass(noise(0.25, s + 2), 3000) * np.exp(-t * 40)
    return norm(x, 0.55 + 0.1 * (v - 1) * 0.5)


SURFACES = ['grass', 'tallgrass', 'gravel', 'sand', 'wood', 'tile', 'carpet', 'snow', 'mud', 'water', 'concrete', 'rock', 'metal', 'ramp', 'driveway']
SURF_DESC = {'grass': 'grass', 'tallgrass': 'tall grass', 'gravel': 'a gravel path', 'sand': 'sand', 'wood': 'wooden floors and boardwalks',
             'tile': 'tiled floors', 'carpet': 'carpet', 'snow': 'snow', 'mud': 'mud', 'water': 'shallow water', 'concrete': 'city footpaths and roads', 'rock': 'rock', 'metal': 'a metal step', 'ramp': 'a ramp', 'driveway': 'a driveway'}
for s_ in SURFACES:
    for v_ in range(3):
        reg(f'step_{s_}_{v_}', f'Footstep on {SURF_DESC[s_]}, version {v_ + 1}', (lambda s_=s_, v_=v_: step_sound(s_, v_)))

# ---------------------------------------------------------------- world
def speed_bump():
    # stepping up onto a raised hump of asphalt and down the other side: two firm thuds and a gritty scuff
    t = T(0.18)
    up = lowpass(noise(0.18, 701), 250) * np.exp(-t * 25) + 0.6 * np.sin(2 * np.pi * 70 * t) * np.exp(-t * 30)
    scuff = bandpass(noise(0.25, 702), 2200, 0.8) * np.sin(np.pi * T(0.25) / 0.25) ** 2 * 0.35
    down = lowpass(noise(0.18, 703), 220) * np.exp(-t * 22) + 0.7 * np.sin(2 * np.pi * 60 * t) * np.exp(-t * 26)
    return norm(np.concatenate([up, scuff, down, silence(0.05)]), 0.75)
reg('speed_bump', 'Walking over a speed bump on Raumanga Valley Road', speed_bump)
def garage_door():
    # a roller door rattling up
    d = 1.6; t = T(d)
    x = silence(d)
    for k in range(40):
        place(x, bandpass(noise(0.03, 720 + k), 1400 + 200 * (k % 4), 2) * perc(int(RATE * 0.03), 90) * 0.6, k * 0.035)
    x += lowpass(noise(d, 760), 200) * env(len(x), 0.1, 0.4) * 0.4
    return norm(x, 0.65)
reg('garage_door', 'A garage roller door', garage_door)
reg('corner_turn', 'Turning a corner indoors', lambda: norm(fm_bell(700, 0.12, 1.5, 0.4, 35), 0.35))
reg('street_name', 'Stepping onto a new street', lambda: norm(np.concatenate([fm_bell(1300, 0.06, 2, 0.3, 50), fm_bell(1750, 0.09, 2, 0.3, 40)]), 0.3))
reg('trade_done', 'A Joyomon trade is complete', lambda: norm(np.concatenate([sweep(500, 1500, 0.4) * env(int(RATE * 0.4), 0.05, 0.2), fm_bell(1500, 0.6, 2, 0.5, 6)]), 0.6))

reg('bump', 'Walking into a wall or something solid', lambda: norm(lowpass(noise(0.15, 3), 300) * perc(int(RATE * 0.15), 30) + 0.5 * np.sin(2 * np.pi * 90 * T(0.15)) * perc(int(RATE * 0.15), 25), 0.7))
reg('bump_tree', 'Walking into trees or bushes', lambda: norm(bandpass(noise(0.3, 4), 2500, 0.8) * np.sin(np.pi * T(0.3) / 0.3) ** 2 + 0.5 * lowpass(noise(0.3, 5), 200) * perc(int(RATE * 0.3), 20), 0.6))
reg('bump_water', 'Stopping at the edge of deep water', lambda: norm(bandpass(noise(0.4, 6), 900, 0.7) * perc(int(RATE * 0.4), 8), 0.5))
def _door():
    x = silence(0.6)
    place(x, sweep(300, 220, 0.35) * 0.3 * env(int(RATE * 0.35), 0.05, 0.1) + bandpass(noise(0.35, 7), 1200, 3) * 0.2, 0)
    place(x, lowpass(noise(0.15, 8), 400) * perc(int(RATE * 0.15), 25), 0.4)
    return norm(x, 0.6)
reg('door_open', 'Going through a door', _door)
reg('exit_whoosh', 'Leaving one area for the next', lambda: norm(bandpass(noise(0.6, 9), 800, 0.6) * np.sin(np.pi * T(0.6) / 0.6) ** 2, 0.5))
reg('sign_read', 'Reading a sign', lambda: norm(np.sin(2 * np.pi * 500 * T(0.15)) * perc(int(RATE * 0.15), 25) + bandpass(noise(0.15, 10), 700, 2) * 0.3, 0.5))
reg('wall_near', 'Soft tick for a wall right beside you', lambda: norm(bandpass(noise(0.04, 11), 1800, 2) * perc(int(RATE * 0.04), 90), 0.25))
reg('poi_ping', 'Pinging the place you picked, from its direction', lambda: norm(fm_bell(1760, 0.35, 2.0, 1.0, 9), 0.7))
reg('npc_near', 'Someone is right in front of you', lambda: norm(fm_bell(660, 0.15, 1.5, 0.5, 20) + fm_bell(990, 0.15, 1.5, 0.5, 20), 0.35))
reg('money', 'Getting or spending money', lambda: norm(sum(place(silence(0.5), fm_bell(2000 + 300 * k, 0.2, 5.1, 1.5, 15), 0.06 * k) for k in range(4)), 0.6))
reg('save', 'Game saved', lambda: norm(np.concatenate([fm_bell(784, 0.12, 2, 0.5, 20), fm_bell(1047, 0.3, 2, 0.5, 10)]), 0.5))
reg('item_get', 'Picking up or being given an item', lambda: norm(np.concatenate([fm_bell(1047, 0.1, 3, 0.8, 20), fm_bell(1568, 0.3, 3, 0.8, 9)]), 0.6))
reg('encounter_sting', 'A wild Joyomon jumps out of the grass', lambda: norm(sum(place(silence(0.7), bandpass(noise(0.12, 20 + k), 2500, 1) * perc(int(RATE * 0.12), 20), 0.08 * k) for k in range(5)) + place(silence(0.7), sweep(400, 1600, 0.3, 'exp') * 0.4 * env(int(RATE * 0.3), 0.01, 0.1), 0.35), 0.8))
reg('clinic_counter', 'Ringing the clinic bell', lambda: norm(fm_bell(2093, 0.8, 3.5, 2, 4), 0.6))

def loop_water():
    d = 6.0
    x = bandpass(noise(d, 30), 500, 0.6) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.25 * T(d)))
    r = np.random.default_rng(31)
    for k in range(30):
        place(x, sweep(500 + r.integers(0, 700), 1200 + r.integers(0, 900), 0.04) * perc(int(RATE * 0.04), 60) * 0.25, r.uniform(0, d - 0.1))
    return norm(loopify(x, 0.5), 0.5)
reg('loop_water', 'Lapping water nearby, from its direction', loop_water, loops=True)
def loop_geyser():
    d = 6.0
    x = highpass(noise(d, 32), 2000) * 0.3 * (0.6 + 0.4 * np.sin(2 * np.pi * 0.15 * T(d)) ** 2)
    r = np.random.default_rng(33)
    for k in range(40):
        f = 80 + r.integers(0, 150)
        place(x, np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 2.5, int(RATE * 0.08))) / RATE) * perc(int(RATE * 0.08), 30) * 0.6, r.uniform(0, d - 0.1))
    return norm(loopify(x, 0.5), 0.5)
reg('loop_geyser', 'A bubbling, hissing geyser vent, from its direction', loop_geyser, loops=True)
reg('loop_waterfall', 'A waterfall, from its direction', lambda: norm(loopify(lowpass(noise(6, 34), 2500) + 0.5 * lowpass(noise(6, 35), 300), 0.5), 0.5), loops=True)
def loop_door():
    d = 3.0
    x = silence(d)
    for k in range(3):
        place(x, fm_bell(880, 0.5, 2.0, 0.3, 6) * 0.5, k * 1.0)
    return norm(x, 0.25)
reg('loop_door', 'A soft chime marking the nearest door or exit', loop_door, loops=True)

# ---------------------------------------------------------------- travel
def bus_ride():
    d = 4.5; t = T(d)
    eng = lowpass(noise(d, 40), 150) * 0.8 + 0.4 * np.sin(2 * np.pi * (60 + 10 * np.sin(2 * np.pi * 0.3 * t)) * t)
    x = eng * env(len(t), 0.8, 1.0)
    place(x, bandpass(noise(0.6, 41), 3000, 2) * perc(int(RATE * 0.6), 6) * 0.4, 0.1)   # door hiss
    return norm(x, 0.7)
reg('bus_ride', 'Riding the coach between towns', bus_ride)
reg('ferry_horn', 'The ferry horn', lambda: norm((tone(110, 1.8, (1, 0.6, 0.4, 0.3)) + tone(138.6, 1.8, (1, 0.5, 0.3))) * env(int(RATE * 1.8), 0.1, 0.4), 0.7))
def ferry_ride():
    d = 5.0; t = T(d)
    waves = lowpass(noise(d, 42), 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.4 * t) ** 2)
    eng = lowpass(noise(d, 43), 120) * 0.6
    x = (waves + eng) * env(len(t), 0.6, 1.0)
    place(x, sweep(2400, 1800, 0.35) * env(int(RATE * 0.35), 0.02, 0.1) * 0.2, 2.0)   # gull
    place(x, sweep(2500, 1700, 0.3) * env(int(RATE * 0.3), 0.02, 0.1) * 0.2, 2.6)
    return norm(x, 0.7)
reg('ferry_ride', 'Sailing on the ferry', ferry_ride)
def plane_ride():
    d = 5.0; t = T(d)
    x = lowpass(noise(d, 44), 400 + 1200 * np.clip(t / 2, 0, 1).mean()) * 0.7 + 0.3 * sweep(200, 450, d) * np.clip(t / 2, 0, 1)
    return norm(x * env(len(t), 1.0, 1.2), 0.7)
reg('plane_ride', 'Taking off in a plane', plane_ride)

# ---------------------------------------------------------------- battle
TYPE_SOUND = {}
def move_sound(ty):
    s = zlib.crc32(ty.encode()) % 1000
    d = 0.6; t = T(d)
    if ty == 'plain':
        x = lowpass(noise(0.3, s), 800) * perc(int(RATE * 0.3), 15)
    elif ty == 'bush':
        x = bandpass(noise(d, s), 3000, 0.8) * (0.5 + 0.5 * np.sin(2 * np.pi * 12 * t)) * env(len(t), 0.05, 0.2)
    elif ty == 'water':
        x = bandpass(noise(d, s), 1200, 0.6) * env(len(t), 0.02, 0.3)
        for k in range(8):
            place(x, sweep(400 + 100 * k, 1500, 0.05) * 0.3 * perc(int(RATE * 0.05), 40), 0.05 * k)
    elif ty == 'volcanic':
        x = lowpass(noise(d, s), 600) * env(len(t), 0.05, 0.3) + 0.3 * highpass(noise(d, s + 1), 4000) * (np.random.default_rng(s).random(len(t)) > 0.995)
    elif ty == 'stone':
        x = silence(d)
        for k in range(5):
            place(x, lowpass(noise(0.12, s + k), 500) * perc(int(RATE * 0.12), 30), 0.08 * k)
    elif ty == 'earth':
        x = lowpass(noise(d, s), 150) * env(len(t), 0.05, 0.3) * (1 + 0.5 * np.sin(2 * np.pi * 9 * t))
    elif ty == 'sky':
        x = bandpass(noise(d, s), 900, 1) * np.sin(np.pi * t / d) ** 2 + wings(d, 8, s) * 0.6
    elif ty == 'song':
        x = sum(fm_bell(f, d, 2.0, 0.5, 5) for f in (880, 1108, 1320)) * 0.5
    elif ty == 'night':
        x = sweep(300, 120, d) * env(len(t), 0.1, 0.3) + 0.3 * bandpass(noise(d, s), 400, 2)
    elif ty == 'frost':
        x = mix(sum(fm_bell(3000 + 400 * k, 0.4, 1.41, 1, 10) for k in range(4)) * 0.4, highpass(noise(d, s), 5000) * env(len(t), 0.01, 0.3) * 0.5)
    elif ty == 'critter':
        x = bandpass(noise(d, s), 2200, 3) * (np.sin(2 * np.pi * 25 * t) > 0)
    elif ty == 'storm':
        x = highpass(noise(0.15, s), 1500) * perc(int(RATE * 0.15), 15)
        x = np.concatenate([x, lowpass(noise(0.45, s + 1), 200) * env(int(RATE * 0.45), 0.05, 0.3)])
    elif ty == 'ancient':
        x = sum(np.sin(2 * np.pi * f * t) for f in (55, 82.5, 110)) * env(len(t), 0.1, 0.3) * 0.6
    else:  # steam
        x = highpass(noise(d, s), 2500) * env(len(t), 0.05, 0.3)
    return norm(x, 0.7)
for ty in ['plain', 'bush', 'water', 'volcanic', 'stone', 'earth', 'sky', 'song', 'night', 'frost', 'critter', 'storm', 'ancient', 'steam']:
    reg(f'move_{ty}', f'A {ty.capitalize()} type move is used', (lambda ty=ty: move_sound(ty)))

reg('hit_plain', 'A hit that does normal damage', lambda: norm(lowpass(noise(0.2, 50), 1500) * perc(int(RATE * 0.2), 22) + 0.6 * np.sin(2 * np.pi * 110 * T(0.2)) * perc(int(RATE * 0.2), 18), 0.75))
reg('hit_weak', "A hit that's not very effective", lambda: norm(lowpass(noise(0.15, 51), 700) * perc(int(RATE * 0.15), 30), 0.5))
reg('hit_super', 'A super effective hit', lambda: norm(np.concatenate([lowpass(noise(0.12, 52), 3000) * perc(int(RATE * 0.12), 20), lowpass(noise(0.25, 53), 2000) * perc(int(RATE * 0.25), 14)]) + 0.7 * np.pad(np.sin(2 * np.pi * 80 * T(0.3)) * perc(int(RATE * 0.3), 10), (0, int(RATE * 0.07))), 0.9))
reg('crit', 'A critical hit', lambda: norm(np.concatenate([fm_bell(2500, 0.1, 1.4, 3, 20), lowpass(noise(0.3, 54), 2500) * perc(int(RATE * 0.3), 12)]), 0.9))
reg('miss', 'An attack misses or has no effect', lambda: norm(bandpass(noise(0.35, 55), 1200, 1) * np.sin(np.pi * T(0.35) / 0.35) ** 2, 0.45))
reg('faint', 'A Joyomon faints', lambda: norm(sweep(600, 120, 0.9, 'exp') * env(int(RATE * 0.9), 0.02, 0.4), 0.6))
reg('stat_up', 'A stat goes up', lambda: norm(sum(place(silence(0.5), fm_bell(600 * 1.26 ** k, 0.15, 2, 0.5, 20), 0.08 * k) for k in range(4)), 0.55))
reg('stat_down', 'A stat goes down', lambda: norm(sum(place(silence(0.5), fm_bell(1200 / 1.26 ** k, 0.15, 2, 0.5, 20), 0.08 * k) for k in range(4)), 0.55))
reg('status_burn', 'Scorched', lambda: norm(lowpass(noise(0.5, 56), 900) * env(int(RATE * 0.5), 0.02, 0.3) + 0.3 * highpass(noise(0.5, 57), 3000) * perc(int(RATE * 0.5), 5), 0.6))
reg('status_poison', 'Poisoned', lambda: norm(sum(place(silence(0.6), np.sin(2 * np.pi * np.cumsum(np.linspace(150, 350, int(RATE * 0.1))) / RATE) * perc(int(RATE * 0.1), 25), 0.12 * k) for k in range(4)), 0.55))
reg('status_stun', 'Stunned', lambda: norm(highpass(noise(0.3, 58), 2000) * (np.sin(2 * np.pi * 40 * T(0.3)) > 0.3) * env(int(RATE * 0.3), 0.01, 0.1), 0.55))
reg('status_sleep', 'Asleep', lambda: norm(sum(place(silence(1.2), fm_bell(f, 0.4, 2, 0.3, 6), 0.3 * k) for k, f in enumerate((660, 550, 440))), 0.5))
reg('status_confuse', 'Confused', lambda: norm(sum(place(silence(0.8), sweep(f, f * 1.5, 0.15) * env(int(RATE * 0.15), 0.01, 0.05), 0.12 * k) for k, f in enumerate((700, 500, 800, 450, 900))), 0.45))
reg('heal_hp', 'Health restored', lambda: norm(sum(place(silence(0.7), fm_bell(800 * 1.12 ** k, 0.3, 2, 0.4, 8), 0.07 * k) for k in range(6)), 0.55))
reg('pod_throw', 'Throwing a Nest Pod', lambda: norm(bandpass(noise(0.4, 60), 1200, 1) * np.sin(np.pi * T(0.4) / 0.4) ** 2 + place(silence(0.4), lowpass(noise(0.1, 61), 600) * perc(int(RATE * 0.1), 30), 0.3), 0.7))
reg('pod_shake', 'The Nest Pod wobbles', lambda: norm(lowpass(noise(0.25, 62), 500) * (np.abs(np.sin(2 * np.pi * 8 * T(0.25)))) * env(int(RATE * 0.25), 0.01, 0.1), 0.6))
reg('pod_open', 'The wild Joyomon breaks out of the Nest Pod', lambda: norm(np.concatenate([bandpass(noise(0.15, 63), 2000, 1) * perc(int(RATE * 0.15), 15), sweep(400, 900, 0.2) * env(int(RATE * 0.2), 0.01, 0.1) * 0.5]), 0.7))
reg('pod_click', 'Click: the Joyomon is caught', lambda: norm(mix(click(64, 2500, 0.03) * 3, place(silence(0.3), fm_bell(1568, 0.25, 3, 0.8, 10), 0.05)), 0.8))
reg('run_away', 'Running away from a battle', lambda: norm(sum(place(silence(0.8), lowpass(noise(0.08, 65 + k), 600) * perc(int(RATE * 0.08), 40), 0.12 * k) for k in range(6)), 0.6))
reg('xp_tick', 'Gaining experience', lambda: norm(sum(place(silence(0.4), fm_bell(1800 + 100 * k, 0.05, 2, 0.3, 50), 0.04 * k) for k in range(8)), 0.4))
reg('level_up', 'Growing a level', lambda: norm(sum(place(silence(0.6), fm_bell(523 * 2 ** (k * 4 / 12), 0.25, 2, 0.6, 8), 0.07 * k) for k in range(4)), 0.6))
reg('learn', 'Learning a new move', lambda: norm(np.concatenate([fm_bell(1047, 0.1, 2, 0.5, 20), fm_bell(1319, 0.1, 2, 0.5, 20), fm_bell(1568, 0.3, 2, 0.5, 8)]), 0.55))
reg('switch_out', 'Calling a Joyomon back', lambda: norm(sweep(1200, 400, 0.3, 'exp') * env(int(RATE * 0.3), 0.01, 0.1), 0.45))
reg('switch_in', 'Sending a Joyomon out', lambda: norm(sweep(400, 1200, 0.3, 'exp') * env(int(RATE * 0.3), 0.01, 0.1), 0.45))
reg('type_change', 'A Joyomon changes type', lambda: norm(sum(place(silence(0.9), fm_bell(f, 0.3, 1.5, 1.5, 8), 0.1 * k) for k, f in enumerate((500, 750, 600, 900, 700, 1050))), 0.55))
reg('evolve_shimmer', 'A Joyomon is evolving', lambda: norm(sum(place(silence(2.5), fm_bell(400 * 1.06 ** k, 0.4, 2, 0.8, 5), 0.1 * k) for k in range(20)), 0.55))

# ---------------------------------------------------------------- life
def water_run(d, seed, bright=1500):
    t = T(d)
    return bandpass(noise(d, seed), bright, 0.5) * env(len(t), 0.05, 0.1) + 0.3 * highpass(noise(d, seed + 1), 4000) * env(len(t), 0.05, 0.1)
reg('shower_on', 'Turning on the shower', lambda: norm(np.concatenate([click(70, 1500, 0.03) * 2, water_run(2.5, 71)]), 0.6))
reg('shower_off', 'Turning off the shower', lambda: norm(np.concatenate([water_run(0.4, 72) * np.linspace(1, 0, int(RATE * 0.4)), click(73, 1500, 0.03) * 2, silence(0.3)]) + 0, 0.6))
reg('water_temp', 'Adjusting the water temperature', lambda: norm(np.concatenate([click(74, 2000, 0.02), silence(0.05), click(75, 2200, 0.02), water_run(1.0, 76, 1800)]), 0.55))
reg('shampoo', 'Washing your hair', lambda: norm(bandpass(noise(2.0, 77), 2500, 1.2) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 2.5 * T(2.0)))) * env(int(RATE * 2.0), 0.1, 0.3) + 0.3 * water_run(2.0, 78), 0.55))
reg('scrub', 'Scrubbing with soap', lambda: norm(bandpass(noise(1.8, 79), 3500, 1.5) * (np.abs(np.sin(2 * np.pi * 3 * T(1.8))) ** 2) * env(int(RATE * 1.8), 0.1, 0.3), 0.5))
reg('rinse', 'Rinsing off', lambda: norm(water_run(2.0, 80, 1200) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.8 * T(2.0))), 0.6))
reg('towel', 'Drying with a towel', lambda: norm(lowpass(noise(1.5, 81), 2000) * (np.abs(np.sin(2 * np.pi * 2 * T(1.5))) ** 1.5) * env(int(RATE * 1.5), 0.05, 0.3), 0.5))
reg('toilet_seat', 'Lifting the toilet lid', lambda: norm(np.concatenate([lowpass(noise(0.1, 82), 900) * perc(int(RATE * 0.1), 30), silence(0.4), lowpass(noise(0.08, 83), 600) * perc(int(RATE * 0.08), 40) * 0.6]), 0.5))
def flush():
    d = 3.0; t = T(d)
    x = click(84, 1200, 0.03) * 3
    swirl = lowpass(noise(d, 85), 1200) * np.exp(-((t - 1.0) / 0.8) ** 2) * (1 + 0.3 * np.sin(2 * np.pi * 4 * t))
    refill = highpass(noise(d, 86), 2500) * 0.2 * np.clip((t - 1.8) / 0.3, 0, 1)
    return norm(np.concatenate([x, swirl + refill]), 0.65)
reg('flush', 'Flushing the toilet', flush)
reg('hand_wash', 'Washing your hands', lambda: norm(water_run(2.0, 87, 1700) + 0.4 * bandpass(noise(2.0, 88), 3500, 1.5) * np.abs(np.sin(2 * np.pi * 3 * T(2.0))), 0.55))
reg('tap_short', 'A quick run of the tap', lambda: norm(np.concatenate([click(89, 1800, 0.02), water_run(0.9, 90, 1700), click(91, 1800, 0.02)]), 0.55))
reg('paste', 'Squeezing toothpaste', lambda: norm(lowpass(noise(0.4, 92), 700) * env(int(RATE * 0.4), 0.05, 0.1) * 0.6, 0.4))
reg('brush_teeth', 'Brushing your teeth', lambda: norm(highpass(noise(2.0, 93), 3000) * (np.abs(np.sin(2 * np.pi * 4 * T(2.0))) ** 2) * env(int(RATE * 2.0), 0.05, 0.2), 0.45))
reg('face_splash', 'Splashing your face', lambda: norm(np.concatenate([bandpass(noise(0.3, 94), 1400, 0.7) * perc(int(RATE * 0.3), 10), silence(0.2), bandpass(noise(0.3, 95), 1400, 0.7) * perc(int(RATE * 0.3), 10)]), 0.6))
reg('clothes', 'Getting dressed', lambda: norm(lowpass(noise(1.6, 96), 2500) * (np.abs(np.sin(2 * np.pi * 1.5 * T(1.6))) ** 2) * env(int(RATE * 1.6), 0.05, 0.2), 0.45))
reg('zip', 'A zip', lambda: norm(sum(place(silence(0.5), click(97 + k, 3000, 0.01), 0.012 * k) for k in range(30)), 0.5))
reg('wrapper', 'Unwrapping food', lambda: norm(sum(place(silence(0.8), highpass(noise(0.03, 130 + k), 2500) * perc(int(RATE * 0.03), 60), np.random.default_rng(k).uniform(0, 0.7)) for k in range(25)), 0.5))
reg('chew', 'Eating', lambda: norm(sum(place(silence(1.6), lowpass(noise(0.15, 160 + k), 700) * np.sin(np.pi * T(0.15) / 0.15), 0.35 * k) for k in range(4)), 0.5))
reg('crunch', 'Crunchy food', lambda: norm(sum(place(silence(1.4), sum(place(silence(0.15), click(170 + k * 10 + j, 2500, 0.01), 0.01 * j) for j in range(8)), 0.35 * k) for k in range(4)), 0.55))
reg('sip', 'Sipping a hot drink', lambda: norm(bandpass(noise(0.6, 190), 1500, 2) * np.sin(np.pi * T(0.6) / 0.6) ** 2 * 0.6, 0.45))
reg('gulp', 'Gulping a drink', lambda: norm(sum(place(silence(1.2), np.sin(2 * np.pi * np.cumsum(np.linspace(300, 120, int(RATE * 0.12))) / RATE) * perc(int(RATE * 0.12), 20), 0.35 * k) for k in range(3)), 0.55))
reg('fizz_open', 'Opening a fizzy drink', lambda: norm(np.concatenate([click(191, 1500, 0.02) * 2, highpass(noise(1.0, 192), 4000) * perc(int(RATE * 1.0), 3)]), 0.55))
reg('bed_lie', 'Lying down in bed', lambda: norm(lowpass(noise(0.8, 193), 600) * env(int(RATE * 0.8), 0.1, 0.5) + 0.2 * np.sin(2 * np.pi * 70 * T(0.8)) * perc(int(RATE * 0.8), 6), 0.45))
def morning_birds():
    d = 3.0
    x = silence(d)
    r = np.random.default_rng(194)
    for k in range(10):
        f = 2000 + r.integers(0, 2000)
        place(x, whistle(f, f * r.uniform(0.7, 1.4), r.uniform(0.08, 0.25)) * 0.3, r.uniform(0, d - 0.3))
    return norm(x, 0.5)
reg('morning_birds', 'Waking up to birdsong', morning_birds)
reg('pat', 'Patting a Joyomon', lambda: norm(sum(place(silence(0.8), lowpass(noise(0.08, 195 + k), 500) * perc(int(RATE * 0.08), 40), 0.3 * k) for k in range(2)), 0.45))
reg('groom_brush', 'Brushing a Joyomon', lambda: norm(bandpass(noise(1.5, 197), 4000, 1.5) * (np.abs(np.sin(2 * np.pi * 1.5 * T(1.5))) ** 3), 0.45))
reg('bathe_splash', 'Bathing a Joyomon', lambda: norm(water_run(1.2, 198, 1000) + sum(place(silence(1.2), bandpass(noise(0.15, 199 + k), 1200, 0.7) * perc(int(RATE * 0.15), 15), 0.3 * k) for k in range(4)), 0.6))
reg('bowl_lap', 'A Joyomon drinking from a bowl', lambda: norm(sum(place(silence(1.2), bandpass(noise(0.06, 210 + k), 1800, 2) * perc(int(RATE * 0.06), 50), 0.2 * k) for k in range(5)), 0.5))
reg('toy_toss', 'Tossing the flax ball', lambda: norm(np.concatenate([bandpass(noise(0.3, 220), 900, 1) * np.sin(np.pi * T(0.3) / 0.3) ** 2, silence(0.15), lowpass(noise(0.1, 221), 500) * perc(int(RATE * 0.1), 30), silence(0.1), lowpass(noise(0.08, 222), 500) * perc(int(RATE * 0.08), 40) * 0.5]), 0.55))
reg('feed_munch', 'A Joyomon eating', lambda: norm(sum(place(silence(1.2), bandpass(noise(0.07, 230 + k), 2500, 1.5) * perc(int(RATE * 0.07), 40), 0.18 * k) for k in range(6)), 0.5))
reg('happy_chirp', 'A happy Joyomon', lambda: norm(np.concatenate([whistle(2000, 2800, 0.08), silence(0.04), whistle(2200, 3000, 0.1)]), 0.5))
reg('shop_bell', 'The shop door bell', lambda: norm(fm_bell(2637, 0.6, 3.2, 1.5, 6) + place(silence(0.6), fm_bell(3136, 0.5, 3.2, 1.5, 6), 0.12), 0.5))
reg('buy', 'Buying something', lambda: norm(np.concatenate([click(240, 2000, 0.02), fm_bell(1760, 0.3, 4, 1, 10)]), 0.55))

# ---------------------------------------------------------------- 1.2.0: Gift Centre, iPad, ASB, health services, adverts
def _chime(fs, gap=0.1, d=0.35, ratio=2.0, idx=0.6, dec=8):
    x = silence(gap * len(fs) + d)
    for i, f in enumerate(fs): place(x, fm_bell(f, d, ratio, idx, dec), gap * i)
    return x
reg('encourage', 'An Encouraging Joyomon cheers on a fainted foe', lambda: norm(mix(_chime([784, 988, 1175, 1568], 0.09, 0.4), place(silence(0.8), highpass(noise(0.5, 1201), 1500) * env(int(RATE * 0.5), 0.1, 0.3) * 0.2, 0.2)), 0.6))
reg('gift_rustle', 'Wrapping paper rustling at the Gift Centre', lambda: norm(bandpass(noise(0.9, 1202), 3500, 1.2) * env(int(RATE * 0.9), 0.05, 0.4) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * T(0.9))), 0.4))
reg('gift_open', 'Unwrapping a present', lambda: norm(np.concatenate([bandpass(noise(0.4, 1203), 2500, 1) * env(int(RATE * 0.4), 0.01, 0.1), _chime([1047, 1319, 1568, 2093], 0.07, 0.5)]), 0.6))
reg('ipad_boot', 'An iPad starting up', lambda: norm(np.concatenate([silence(0.3), tone(196, 1.2, (1, 0.4, 0.2)) * env(int(RATE * 1.2), 0.1, 0.8)]), 0.4))
reg('ipad_hello', 'The iPad Hello screen', lambda: norm(reverb(_chime([523, 659, 784, 1047, 1319], 0.18, 0.9, 1.5, 0.4, 3), 0.4), 0.5))
reg('ipad_click', 'Tapping a button on the iPad', lambda: norm(click(1204, 4500, 0.008), 0.35))
reg('ipad_wrong', 'The iPad shakes no: wrong passcode or password', lambda: norm(np.concatenate([tone(330, 0.08) * env(int(RATE * 0.08), 0.005, 0.03), silence(0.04), tone(262, 0.12) * env(int(RATE * 0.12), 0.005, 0.05)]), 0.45))
reg('ipad_wifi', 'Joining a Wi-Fi network', lambda: norm(_chime([1175, 1760], 0.08, 0.3), 0.45))
reg('ipad_welcome', 'Setup is finished: welcome to iPad', lambda: norm(reverb(_chime([659, 784, 988, 1319], 0.12, 0.8, 2.0, 0.5, 4), 0.35), 0.55))
reg('ipad_unlock_press', 'Pressing the iPad Home button', lambda: norm(mix(click(1205, 1500, 0.015), lowpass(noise(0.03, 1206), 800) * 0.4), 0.4))
reg('ipad_unlock', 'The iPad unlocks', lambda: norm(np.concatenate([click(1207, 3000, 0.01), silence(0.03), click(1208, 3800, 0.01)]), 0.4))
reg('ipad_lock', 'The iPad locks', lambda: norm(mix(click(1209, 1800, 0.02), lowpass(noise(0.05, 1210), 600) * 0.5), 0.4))
reg('touch_id_tick', 'Touch ID reads your fingerprint', lambda: norm(fm_bell(2200, 0.08, 2, 0.3, 40), 0.3))
reg('touch_id_done', 'Touch ID is set up', lambda: norm(_chime([1319, 1760], 0.1, 0.4), 0.5))
reg('ipad_download', 'Downloading an iPadOS update', lambda: norm(sweep(400, 900, 1.2) * env(int(RATE * 1.2), 0.2, 0.3) * 0.3 + tone(60, 1.2) * 0.05, 0.35))
reg('update_done', 'An iPadOS update has installed', lambda: norm(reverb(_chime([784, 1047, 1319, 1568, 2093], 0.1, 0.6, 2.0, 0.5, 5), 0.3), 0.55))
reg('asb_open', 'Opening the ASB banking app', lambda: norm(_chime([880, 1320], 0.06, 0.25, 3.0, 0.4, 12), 0.4))
reg('asb_transfer', 'Money moves between ASB accounts', lambda: norm(np.concatenate([sweep(600, 1400, 0.25) * env(int(RATE * 0.25), 0.02, 0.1) * 0.5, _chime([1568, 2093], 0.08, 0.4)]), 0.5))
reg('detector_ping', 'A detector ping on the iPad', lambda: norm(reverb(np.concatenate([fm_bell(1760, 0.25, 1.0, 0.2, 10), silence(0.1), fm_bell(1760, 0.25, 1.0, 0.2, 10) * 0.5]), 0.5), 0.45))
reg('item_found', 'Finding a hidden item with the Item Detector', lambda: norm(_chime([1047, 1319, 1568, 2093, 2637], 0.06, 0.5), 0.6))
def _bp_cuff():
    d = 2.2; x = silence(d)
    for k in range(10): place(x, lowpass(noise(0.08, 1300 + k), 700) * env(int(RATE * 0.08), 0.01, 0.04) * 0.6, 0.12 * k)   # bulb pumping
    place(x, highpass(noise(0.9, 1311), 1500) * env(int(RATE * 0.9), 0.05, 0.6) * 0.2, 1.3)                                   # hiss of release
    return x
reg('bp_cuff', 'A blood pressure cuff squeezing and hissing', lambda: norm(_bp_cuff(), 0.45))
reg('sensor_stick', 'Sleep study sensors sticking on', lambda: norm(np.concatenate([np.concatenate([bandpass(noise(0.06, 1320 + k), 2000, 2) * env(int(RATE * 0.06), 0.005, 0.03), silence(0.25)]) for k in range(3)]), 0.4))
reg('bladder_scan', 'A bladder scanner beeping', lambda: norm(np.concatenate([lowpass(noise(0.4, 1330), 400) * 0.2, silence(0.2), tone(1000, 0.15) * env(int(RATE * 0.15), 0.005, 0.03), silence(0.1), tone(1000, 0.15) * env(int(RATE * 0.15), 0.005, 0.03)]), 0.4))
reg('advert_jingle', 'The jingle before an advert on the shop radio', lambda: norm(reverb(mix(_chime([523, 659, 784, 659, 1047], 0.13, 0.45, 2.0, 0.7, 6), place(silence(1.0), tone(131, 0.7, (1, 0.5)) * env(int(RATE * 0.7), 0.02, 0.4) * 0.3, 0.0)), 0.25), 0.5))

# ---------------------------------------------------------------- creature calls
def call_base(key):
    r = np.random.default_rng(zlib.crc32(key.encode()))
    if key == 'pipipi':   # 1.2.0: a cheery canary-like chatter of rising whistles and trills
        x = silence(1.6)
        at = 0.0
        for k in range(6):
            f = r.uniform(2600, 3400)
            place(x, whistle(f, f * r.uniform(1.15, 1.35), r.uniform(0.07, 0.12)) * 0.7, at)
            at += r.uniform(0.11, 0.18)
        for k in range(8):
            place(x, fm_bell(3800 + 120 * (k % 2), 0.05, 2.0, 0.6, 40) * 0.5, at + 0.04 * k)
        return x
    if key == 'titipounamu':   # 1.2.0: the rifleman's tiny, very high zipt-zipt
        x = silence(1.0)
        for k in range(4):
            place(x, whistle(6800, 7600, 0.035) * 0.8, 0.12 + 0.16 * k)
            place(x, click(700 + k, 6000, 0.01) * 0.6, 0.12 + 0.16 * k)
        place(x, wings(0.2, 14, 701) * 0.25, 0.75)
        return x
    if key in ('tui', 'tuifledge'):
        young = key == 'tuifledge'
        x = silence(1.8 if not young else 1.2)
        notes = [(0.0, 1046), (0.25, 1568), (0.55, 1318)] if not young else [(0.0, 1175), (0.35, 1397)]
        for at, f in notes:
            place(x, fm_bell(f, 0.45, 2.76, 1.0, 5), at)
            place(x, fm_bell(f * 1.5, 0.3, 3.1, 0.7, 7) * 0.4, at + 0.02)   # the second voice box
        for k in range(4):
            place(x, click(300 + k, 3500, 0.012) * 1.5, 0.8 + 0.06 * k)
        if not young:
            place(x, bandpass(noise(0.3, 301), 4500, 3) * env(int(RATE * 0.3), 0.05, 0.1) * 0.5, 1.15)
            place(x, whistle(2600, 3400, 0.15), 1.5)
        return x
    if key == 'korimako':
        x = silence(1.6)
        for k, f in enumerate((1568, 1760, 1397, 2093)):
            place(x, fm_bell(f, 0.5, 2.0, 0.4, 4) * 0.8, 0.3 * k)
        return x
    if key == 'hihi':
        x = silence(1.0)
        for k in range(3):
            place(x, (whistle(3500, 2800, 0.06) + bandpass(noise(0.06, 310 + k), 5000, 2) * 0.6), 0.25 * k)
        return x
    if key == 'kokako':
        x = silence(2.4)
        for k, f in enumerate((523, 659, 784, 698)):
            place(x, tone(f, 0.55, (1, 0.4, 0.15)) * env(int(RATE * 0.55), 0.08, 0.15) * 0.7, 0.55 * k)
        return x
    if key in ('kiwipi', 'kiwi', 'roroa'):
        n = {'kiwipi': 3, 'kiwi': 6, 'roroa': 7}[key]
        base = {'kiwipi': 2600, 'kiwi': 2000, 'roroa': 1600}[key]
        x = silence(0.32 * n + 0.3)
        for k in range(n):
            place(x, whistle(base * 0.75, base * 1.3, 0.22) * (0.6 + 0.4 * k / n), 0.32 * k)
        return x
    if key in ('tuataraegg', 'tuatara', 'eldertuatara'):
        f = {'tuataraegg': 120, 'tuatara': 85, 'eldertuatara': 60}[key]
        return np.concatenate([croak(f, 0.5, 500, 320), silence(0.15), croak(f * 0.9, 0.4, 450, 321)])
    if key in ('hoihochick', 'hoiho'):
        x = silence(1.4)
        b = 1800 if key == 'hoihochick' else 1300
        for k in range(10):
            place(x, whistle(b + 200 * (k % 2), b + 400 * (k % 2), 0.08) * 0.7, 0.1 * k)
        return x
    if key == 'tawaki':
        x = silence(1.4)
        for k in range(3):
            place(x, croak(300 - 30 * k, 0.35, 1200, 330 + k), 0.4 * k)
        return x
    if key == 'piwakawaka':
        x = silence(1.2)
        for k in range(7):
            f = 3200 + r.integers(-300, 500)
            place(x, whistle(f, f * 1.2, 0.05) * 0.8, 0.14 * k + r.uniform(0, 0.04))
        return x
    if key in ('keajuv', 'kea'):
        f = 1500 if key == 'kea' else 1900
        x = np.concatenate([whistle(f * 1.4, f, 0.4, 0.15, 'lin'), silence(0.05), whistle(f, f * 0.7, 0.45, 0.2, 'lin')])
        return x + highpass(np.resize(noise(1, 340), len(x)), 2000) * 0.08
    if key == 'kaka':
        x = np.concatenate([bandpass(noise(0.35, 341), 1300, 2) * env(int(RATE * 0.35), 0.02, 0.1), silence(0.1), whistle(1800, 2600, 0.3)])
        return x
    if key == 'kakapo':
        x = silence(2.8)
        for k in range(3):
            place(x, boom(70, 0.55, 0.85), 0.75 * k)
        place(x, sweep(1800, 1600, 0.25) * env(int(RATE * 0.25), 0.02, 0.1) * 0.4, 2.4)
        return x
    if key == 'kereru':
        x = np.concatenate([wings(0.9, 3, 350) * 1.2, silence(0.1), tone(330, 0.5, (1, 0.3)) * env(int(RATE * 0.5), 0.1, 0.2) * 0.6])
        return x
    if key in ('pukeko', 'takahe'):
        if key == 'pukeko':
            return np.concatenate([bandpass(noise(0.4, 360), 2500, 1.5) * env(int(RATE * 0.4), 0.02, 0.1) * 0.8 + whistle(2200, 1500, 0.4) * 0.5, silence(0.1), bandpass(noise(0.3, 361), 2200, 1.5) * env(int(RATE * 0.3), 0.02, 0.1)])
        x = silence(1.4)
        for k in range(3):
            place(x, croak(140, 0.25, 700, 362 + k) + tone(300, 0.25, (1, 0.5)) * env(int(RATE * 0.25), 0.02, 0.1) * 0.5, 0.4 * k)
        return x
    if key == 'weka':
        x = silence(1.6)
        for k in range(4):
            place(x, whistle(900, 1800, 0.25) * 0.8, 0.38 * k)
        return x
    if key == 'ruru':
        x = silence(1.4)
        place(x, tone(520, 0.3, (1, 0.25)) * env(int(RATE * 0.3), 0.04, 0.12), 0)
        place(x, tone(430, 0.42, (1, 0.25)) * env(int(RATE * 0.42), 0.04, 0.2), 0.42)
        return x
    if key == 'pekapeka':
        x = silence(1.0)
        for k in range(14):
            place(x, sweep(6000, 3500, 0.012) * perc(int(RATE * 0.012), 150), 0.06 * k + r.uniform(0, 0.01))
        return x
    if key in ('weta', 'wetapunga'):
        rate = 22 if key == 'weta' else 14
        d = 0.9
        return bandpass(noise(d, 370), 2800 if key == 'weta' else 1800, 2) * (np.sin(2 * np.pi * rate * T(d)) > 0.2) * env(int(RATE * d), 0.02, 0.1)
    if key == 'huhugrub':
        return sum(place(silence(1.0), lowpass(noise(0.06, 380 + k), 1500) * perc(int(RATE * 0.06), 40), 0.15 * k) for k in range(6))
    if key == 'huhu':
        d = 1.2
        return (sweep(160, 190, d) + 0.5 * sweep(320, 380, d)) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * T(d))) * env(int(RATE * d), 0.1, 0.3)
    if key == 'katipo':
        return np.concatenate([click(390, 4000, 0.01), silence(0.08), click(391, 4500, 0.01), silence(0.1), highpass(noise(0.3, 392), 5000) * env(int(RATE * 0.3), 0.05, 0.2) * 0.5])
    if key == 'pupurangi':
        d = 0.9
        return bandpass(noise(d, 393), 600, 1.5) * env(int(RATE * d), 0.1, 0.3) * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * T(d))) + sweep(200, 500, d) * 0.2 * env(int(RATE * d), 0.1, 0.3)
    if key == 'mokokakariki':
        x = silence(0.9)
        for k in range(4):
            place(x, mix(whistle(2500, 2300, 0.05), click(394 + k, 2000, 0.01)), 0.15 * k)
        place(x, croak(250, 0.15, 900, 398) * 0.7, 0.7)
        return x
    if key == 'tuna':
        x = silence(1.2)
        for k in range(8):
            place(x, sweep(300 + r.integers(0, 300), 800 + r.integers(0, 400), 0.06) * perc(int(RATE * 0.06), 40) * 0.6, r.uniform(0, 1.0))
        return x + bandpass(noise(1.2, 400), 600, 1) * 0.15
    if key == 'koura':
        x = silence(1.0)
        for k in range(8):
            place(x, click(401 + k, 3500, 0.01), 0.07 * k)
        place(x, bandpass(noise(0.3, 410), 1000, 1) * perc(int(RATE * 0.3), 10) * 0.6, 0.65)
        return x
    if key == 'whio':
        return np.concatenate([whistle(1400, 2600, 0.2), silence(0.05), whistle(2600, 1300, 0.35)])
    if key == 'korora':
        x = silence(1.5)
        for k in range(6):
            place(x, croak(200 + 40 * (k % 2), 0.2, 1100, 420 + k) * 0.8, 0.22 * k)
        return x
    if key == 'kekeno':
        x = silence(1.4)
        for k in range(3):
            place(x, croak(150, 0.25, 800, 430 + k) + bandpass(noise(0.25, 435 + k), 700, 1.5) * env(int(RATE * 0.25), 0.02, 0.1) * 0.5, 0.4 * k)
        return x
    if key == 'tupoupou':
        x = silence(1.4)
        for k in range(20):
            place(x, click(440 + k, 5000, 0.006), 0.025 * k)
        place(x, whistle(4000, 6000, 0.3) * 0.6, 0.7)
        return x
    if key == 'toroa':
        x = np.concatenate([wings(0.6, 2, 450) * 0.8, silence(0.1)])
        for k in range(5):
            x = np.concatenate([x, click(451 + k, 1200, 0.03) * 2, silence(0.05)])
        return x
    if key == 'titi':
        d = 1.3
        return tone(420, d, (1, 0.5, 0.2), vib=3, vibf=3) * env(int(RATE * d), 0.2, 0.4) * 0.8
    if key == 'karearea':
        x = silence(1.0)
        for k in range(5):
            place(x, whistle(2600, 2200, 0.1) + bandpass(noise(0.1, 460 + k), 2400, 2) * 0.4, 0.17 * k)
        return x
    if key == 'kotuku':
        return croak(110, 0.6, 600, 470)
    if key == 'piwauwau':
        x = silence(0.8)
        for k in range(4):
            place(x, whistle(5000, 5200, 0.04) * 0.7, 0.17 * k)
        return x
    if key == 'kotare':
        x = silence(1.0)
        for k in range(5):
            place(x, whistle(2900, 2500, 0.07) * 0.9, 0.16 * k)
        return x
    if key == 'moa':
        x = silence(3.0)
        place(x, boom(45, 1.4, 0.8) * 1.2, 0)
        for k in range(3):
            place(x, lowpass(noise(0.3, 480 + k), 150) * perc(int(RATE * 0.3), 12), 1.6 + 0.45 * k)
        return x
    if key == 'pouakai':
        x = silence(2.8)
        place(x, wings(1.0, 2, 490) * 1.4, 0)
        place(x, whistle(1600, 900, 1.1, 0.3, 'lin') + bandpass(noise(1.1, 491), 1500, 1.5) * env(int(RATE * 1.1), 0.05, 0.3) * 0.5, 1.0)
        return x
    return whistle(2000, 3000, 0.3)


# ---------------------------------------------------------------- ambience
def birds(d, n, seed, lo=1800, hi=4200, gain=0.25):
    x = silence(d)
    r = np.random.default_rng(seed)
    for k in range(n):
        f = r.uniform(lo, hi)
        nn = int(r.integers(1, 5))
        at = r.uniform(0, d - 1)
        for j in range(nn):
            place(x, whistle(f, f * r.uniform(0.8, 1.3), r.uniform(0.05, 0.2)) * gain * r.uniform(0.3, 1), at + j * r.uniform(0.1, 0.25))
    return x


def amb(key):
    d = 12.0; t = T(d)
    if key == 'amb_bush':
        x = lowpass(noise(d, 500), 800) * 0.12 * (0.7 + 0.3 * np.sin(2 * np.pi * 0.07 * t)) + birds(d, 18, 501)
        place(x, call('tui') * 0.15, 3); place(x, call('piwakawaka') * 0.12, 8)
    elif key == 'amb_city':
        x = lowpass(noise(d, 510), 300) * 0.5 + bandpass(noise(d, 511), 900, 0.6) * 0.15 * (0.6 + 0.4 * np.sin(2 * np.pi * 0.1 * t))
        for k in range(4):
            place(x, sweep(300, 250, 2.5) * env(int(RATE * 2.5), 1, 1) * 0.08, 1 + 3 * k)   # passing cars
        place(x, fm_bell(1200, 0.8, 1.0, 0.2, 3) * 0.08, 6)   # crossing signal
    elif key == 'amb_geothermal':
        x = loop_geyser()[:int(RATE * 6)]
        x = mix(np.concatenate([x, x]) * 0.7, lowpass(noise(d, 520), 200) * 0.2)
    elif key == 'amb_alpine':
        x = bandpass(noise(d, 530), 500, 0.5) * (0.4 + 0.6 * np.sin(2 * np.pi * 0.06 * t) ** 2) * 0.6
        place(x, call('kea') * 0.12, 5)
    elif key == 'amb_harbour':
        x = lowpass(noise(d, 540), 700) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.15 * t) ** 2) * 0.4 + bandpass(noise(d, 541), 400, 0.5) * 0.3 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.05 * t))
        for k in range(3):
            place(x, sweep(2600, 1800, 0.35) * env(int(RATE * 0.35), 0.02, 0.1) * 0.12, 2 + 3.5 * k)
    elif key == 'amb_coast':
        x = lowpass(noise(d, 550), 1000) * (np.sin(2 * np.pi * t / 6) ** 4) * 0.7 + lowpass(noise(d, 551), 300) * 0.15
        place(x, call('kekeno') * 0.08, 7)
    elif key == 'amb_fiord':
        x = highpass(noise(d, 560), 3000) * 0.12 + lowpass(noise(d, 561), 1500) * 0.15 + birds(d, 6, 562, 1500, 2500, 0.15)
    elif key == 'amb_rakiura':
        x = lowpass(noise(d, 570), 600) * (np.sin(2 * np.pi * t / 6) ** 4) * 0.35 + birds(d, 8, 571, 1500, 3000, 0.12)
        place(x, call('kiwi') * 0.08, 6)
    elif key == 'amb_river':
        x = bandpass(noise(d, 580), 700, 0.5) * 0.4 + birds(d, 10, 581, 2000, 3500, 0.15)
        for k in range(30):
            place(x, sweep(500, 1200, 0.04) * perc(int(RATE * 0.04), 60) * 0.12, (k * 0.39) % (d - 0.1))
    elif key == 'amb_indoor':
        x = lowpass(noise(d, 590), 200) * 0.25 + np.sin(2 * np.pi * 60 * t) * 0.02
    elif key == 'amb_home':
        x = lowpass(noise(d, 600), 180) * 0.2
        for k in range(12):
            place(x, click(601 + k, 2500, 0.01) * 0.3, k * 1.0)
    elif key == 'amb_lab':
        x = lowpass(noise(d, 610), 250) * 0.2
        for k in range(5):
            place(x, fm_bell(1800 + 200 * (k % 3), 0.15, 1, 0.1, 20) * 0.1, 1 + 2.3 * k)
    elif key == 'amb_gym':
        x = bandpass(noise(d, 620), 600, 0.4) * 0.3 * (0.8 + 0.2 * np.sin(2 * np.pi * 0.2 * t))
    elif key == 'amb_suburb':
        x = lowpass(noise(d, 530), 250) * 0.18 + birds(d, 10, 531, gain=0.18)
        for k in range(2):
            place(x, sweep(260, 220, 3.0) * env(int(RATE * 3.0), 1.2, 1.2) * 0.06, 2 + 5 * k)   # a car on the main road
        place(x, call('tui') * 0.1, 6.5)
    elif key == 'amb_town':
        x = lowpass(noise(d, 540), 300) * 0.25 + birds(d, 8, 541, gain=0.15)
        place(x, sweep(240, 200, 4.0) * env(int(RATE * 4.0), 1.5, 1.5) * 0.12, 3)   # a truck on the state highway
        place(x, fm_bell(900, 0.4, 1.0, 0.2, 5) * 0.05, 9)
    elif key == 'amb_lake':
        x = lowpass(noise(d, 550), 500) * 0.15 * (0.6 + 0.4 * np.sin(2 * np.pi * 0.25 * t)) + birds(d, 6, 551, gain=0.12)
        for k in range(10):
            place(x, bandpass(noise(0.5, 552 + k), 900, 0.8) * np.sin(np.pi * T(0.5) / 0.5) ** 2 * 0.12, 0.6 + 1.1 * k)   # small waves lapping
    elif key == 'amb_garage':
        x = lowpass(noise(d, 560), 150) * 0.12 + 0.02 * np.sin(2 * np.pi * 100 * t)   # a fridge hums in the corner
    elif key == 'amb_cafe':
        x = bandpass(noise(d, 630), 700, 0.5) * 0.25
        r = np.random.default_rng(631)
        for k in range(10):
            place(x, fm_bell(r.uniform(2500, 4000), 0.2, 3.3, 1, 20) * 0.08, r.uniform(0, d - 0.3))
        place(x, highpass(noise(1.5, 632), 3000) * env(int(RATE * 1.5), 0.1, 0.3) * 0.15, 5)  # milk steamer
    else:
        x = noise(d, 1) * 0.01
    return norm(loopify(x, 0.8), 0.5)


# Young stages: the adult call raised in pitch, shortened, with the youngster's own begging peeps on top.
YOUNG = {'piwakawakachick': 'piwakawaka', 'korimakofledge': 'korimako', 'hihifledge': 'hihi', 'kokakojuv': 'kokako', 'kakafledge': 'kaka',
         'kakapochick': 'kakapo', 'kererusquab': 'kereru', 'wekachick': 'weka', 'ruruowlet': 'ruru', 'pekapekapup': 'pekapeka',
         'katipoling': 'katipo', 'pupurangihatch': 'pupurangi', 'mokobaby': 'mokokakariki', 'tunaelver': 'tuna', 'kourajuv': 'koura',
         'whioduckling': 'whio', 'kororachick': 'korora', 'kekenopup': 'kekeno', 'tupoupoucalf': 'tupoupou', 'toroachick': 'toroa',
         'titichick': 'titi', 'karereaeyas': 'karearea', 'kotukuchick': 'kotuku', 'piwauwauchick': 'piwauwau', 'kotarechick': 'kotare',
         'pipipichick': 'pipipi', 'titipounamuchick': 'titipounamu'}


def _repitch(x, factor):
    n = max(1, int(len(x) / factor))
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)


def call(key):
    if key.endswith('_ascended'):
        base = norm(_repitch(call_base(key[:-9]), 0.8), 0.6)
        shimmer = mix(*[fm_bell(f, 1.6, 3.5, 1.2, 3) * 0.25 for f in (880, 1320, 1760)])
        return reverb(mix(base, shimmer), 0.5)
    if key in YOUNG:
        r = np.random.default_rng(zlib.crc32(key.encode()))
        x = norm(_repitch(call_base(YOUNG[key]), r.uniform(1.3, 1.5)), 0.5)
        peeps = silence(len(x) / RATE + 0.5)
        for k in range(int(r.integers(2, 5))):
            f = r.uniform(2400, 3600)
            place(peeps, whistle(f, f * r.uniform(1.05, 1.25), r.uniform(0.05, 0.1)) * 0.35, len(x) / RATE * 0.6 + 0.12 * k)
        return mix(x * 0.8, peeps)
    return call_base(key)


CALL_NAMES = {}
def _species():
    import re
    src = open(os.path.join(ROOT, 'Core/Sources/ManaCore/Species.swift')).read()
    return re.findall(r'S\(\d+, "(\w+)", "([^"]+)"', src)


for k_, nm in _species():
    reg(f'call_{k_}', f'The call of {nm}', (lambda k_=k_: norm(call(k_), 0.8)))
for k_, nm in (('moa', 'Moa'), ('pouakai', 'Pouākai')):
    reg(f'call_{k_}_ascended', f'The call of {nm} in its ascended form', (lambda k_=k_: norm(call(k_ + '_ascended'), 0.8)))

AMBS = {'amb_bush': 'Northland bush: birds and leaves', 'amb_city': 'Auckland city streets', 'amb_geothermal': 'Rotorua geothermal steam and mud',
        'amb_alpine': 'Mountain wind', 'amb_harbour': 'Windy Wellington harbour', 'amb_coast': 'Surf on the coast', 'amb_fiord': 'Fiordland rain and waterfalls',
        'amb_rakiura': 'Rakiura beach at night', 'amb_river': 'The Waikato River', 'amb_indoor': 'Inside a clinic or shop', 'amb_home': 'Inside your home',
        'amb_lab': "Professor Kingi's lab", 'amb_gym': 'Inside a gym', 'amb_cafe': 'A busy café',
        'amb_suburb': 'A quiet suburb with the main road nearby', 'amb_town': 'A small country town on the state highway', 'amb_lake': 'Waves lapping on Lake Taupō', 'amb_garage': 'Inside a garage'}
for k_, dsc in AMBS.items():
    reg(k_, 'Background: ' + dsc, (lambda k_=k_: amb(k_)), loops=True, kind='m4a')

MUS = {'mus_title': 'Title screen theme', 'mus_whangarei': 'Whangārei town theme', 'mus_auckland': 'Auckland city theme', 'mus_rotorua': 'Rotorua town theme',
       'mus_tongariro': 'Tongariro village theme', 'mus_wellington': 'Wellington city theme', 'mus_kaikoura': 'Kaikōura town theme', 'mus_fiordland': 'Fiordland town theme',
       'mus_rakiura': 'Rakiura town theme', 'mus_route_north': 'North Island routes', 'mus_route_south': 'South Island routes', 'mus_home': 'Home and the lab',
       'mus_clinic': 'Joyomon Clinic', 'mus_gym': 'Inside a gym', 'mus_gorse': 'The Gorse Syndicate', 'mus_battle_wild': 'Wild Joyomon battle',
       'mus_battle_trainer': 'Trainer battle', 'mus_battle_gym': 'Gym leader battle', 'mus_battle_legend': 'Legendary Joyomon battle', 'mus_battle_villain': 'Gorse Syndicate battle',
       'mus_whangarei_city': 'Whangārei city centre and Raumanga', 'mus_trading': 'The Whangārei Trading Centre', 'mus_plateau': 'Taupō and Waitahanui',
       'mus_rangitikei': 'Taihape and Mangaweka', 'mus_taranaki': 'Ōpunake', 'mus_bayofplenty': 'Tauranga and Te Puke', 'mus_nelson': 'Nelson',
       'mus_christchurch': 'Christchurch', 'mus_cup': 'Champion Cup battle'}
for k_, dsc in MUS.items():
    reg(k_, 'Music: ' + dsc, (lambda k_=k_: MU.render_track(MU.TRACKS[k_])), loops=True, kind='m4a')
JIN = {'jin_victory': 'Winning a battle', 'jin_heal': 'Your Joyomon are healed', 'jin_catch': 'Catching a Joyomon', 'jin_levelup': 'Level up',
       'jin_badge': 'Earning a badge', 'jin_evolve': 'Evolution complete', 'jin_item': 'Getting a special item', 'jin_sleep': 'Sleeping until morning',
       'jin_chapter': 'A new chapter begins', 'jin_travel': 'Arriving after a trip'}
for k_, dsc in JIN.items():
    reg(k_, 'Music: ' + dsc, (lambda k_=k_: MU.render_jingle_named(k_)), kind='m4a')


# ---------------------------------------------------------------- output
def write_wav(path, x):
    x = np.clip(x, -1, 1)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((x * 32767).astype('<i2').tobytes())


def write_m4a(path, x):
    with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as f:
        tmp = f.name
    write_wav(tmp, x)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'aac', '-b:a', '64k', path], check=True)
    os.unlink(tmp)


def write_list():
    rows = []
    for k, (f, desc, loops, kind) in SOUNDS.items():
        rows.append(f'        ["{k}", "{desc}", "{"loops" if loops else "once"}", "{kind}"],')
    src = ['// SPDX-License-Identifier: GPL-2.0-or-later', '// Generated by tools/gen_sounds.py. Do not edit by hand.',
           'enum SoundData {', '    static let rows: [[String]] = ['] + rows + ['    ]', '}', '']
    open(os.path.join(ROOT, 'Core/Sources/ManaCore/SoundData.swift'), 'w').write('\n'.join(src))


if __name__ == '__main__':
    write_list()
    if '--list' in sys.argv:
        print(len(SOUNDS), 'sounds listed'); sys.exit(0)
    only = None
    if '--only' in sys.argv:
        only = set(sys.argv[sys.argv.index('--only') + 1].split(','))
    os.makedirs(OUT, exist_ok=True)
    for k, (f, desc, loops, kind) in SOUNDS.items():
        if only and k not in only:
            continue
        x = np.asarray(f(), dtype=float)
        if kind == 'm4a':
            write_m4a(sound_path(OUT, k, '.m4a'), x)
        else:
            write_wav(sound_path(OUT, k, '.wav'), x)
    print(len(SOUNDS), 'sounds')
