# SPDX-License-Identifier: GPL-2.0-or-later
"""Build realistic sounds from the CC0 recordings already bundled.

Run by organise_sounds.py in CI (binary sounds cannot be snapshot-pushed):
- all five footstep variants per surface rebuilt with heel-toe layering, a body
  thump and surface filtering, so every step sounds fuller than the plain
  recordings (not just two extra variants among three unchanged ones);
- door_open: handle click, the recorded door, and a soft swing;
- door_close: the recorded door, reversed swing plus latch and frame thud;
- shop_bell: door swing into the recorded shop bell;
- shop_till / shop_bag: cash register, coins, scanner beep and bag rustle;
- amb_shop: a looping shop floor (fridge hum, trolley, distant till).
Deterministic, stdlib only, 22.05 kHz mono WAV like the rest of the pack.

Idempotent: footstep/door/bell sources are overwritten, so a sentinel hash
check skips the whole pass if the sources are already enhanced (running it
twice in one checkout must not drift the sounds or their recorded hashes).
If a source recording is ever replaced, update SENTINELS to its new hash.
"""
import hashlib, math, os, random, shutil, struct, subprocess, tempfile, wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, 'Resources', 'Sounds')
RATE = 22050
SURFACES = ['grass', 'tallgrass', 'gravel', 'sand', 'wood', 'tile', 'carpet',
            'snow', 'mud', 'water', 'concrete', 'rock', 'metal', 'ramp', 'driveway']
SOFT = {'grass', 'tallgrass', 'sand', 'carpet', 'snow', 'mud', 'water'}
CRUNCHY = {'gravel', 'snow', 'tallgrass', 'sand'}
# SHA-256 of the pristine CC0 sources this pass overwrites.
SENTINELS = {
    'step_grass_0.wav': 'c285463fcc0092ac7345cbaed94cf4fc8ba88800224653f024b1c6464294bd9a',
    'door_open.wav': '3d4ed78d0e1d0e5d76ac4b446a31af5119714551f830cc99c868cb439fa0b3f5',
    'shop_bell.wav': 'ffe70000b3fae73392e6f378ea5343e1a1ac6ae181095f28759eb01932419044',
}


def read(path):
    with wave.open(path, 'rb') as w:
        n, ch, sw, rate = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    if sw != 2:
        return []
    vals = list(struct.unpack('<%dh' % (len(raw) // 2), raw))
    if ch > 1:
        vals = [sum(vals[i:i + ch]) / ch for i in range(0, len(vals), ch)]
    if rate != RATE and vals:
        vals = [vals[min(len(vals) - 1, int(i * rate / RATE))] for i in range(int(len(vals) * RATE / rate))]
    return [v / 32768.0 for v in vals]


def write(path, samples, peak=0.85):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    m = max((abs(s) for s in samples), default=0) or 1
    gain = min(2.5, peak / m)  # boost quiet sounds too: enhancement must be audible, not just different
    frames = b''.join(struct.pack('<h', int(max(-1, min(1, s * gain)) * 32767)) for s in samples)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(frames)


def find(name):
    for base, _dirs, files in os.walk(SOUNDS):
        if name in files:
            return os.path.join(base, name)
    return None


def sha256(path):
    if not path or not os.path.isfile(path):
        return ''
    with open(path, 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()


def resample(x, factor):
    if not x:
        return []
    return [x[min(len(x) - 1, int(i * factor))] for i in range(int(len(x) / factor))]


def mix(parts):
    n = max((len(p) + int(off * RATE) for off, p in parts), default=0)
    out = [0.0] * n
    for off, p in parts:
        start = int(off * RATE)
        for i, v in enumerate(p):
            out[start + i] += v
    return out


def tone(freq, dur, gain=0.3, decay=18):
    return [gain * math.sin(2 * math.pi * freq * i / RATE) * math.exp(-decay * i / RATE)
            for i in range(int(dur * RATE))]


def noise(dur, seed, gain=0.3, smooth=1):
    r = random.Random(seed)
    x = [r.uniform(-1, 1) for _ in range(int(dur * RATE))]
    for _ in range(smooth):
        x = [(x[i - 1] + 2 * x[i] + x[min(i + 1, len(x) - 1)]) / 4 for i in range(len(x))]
    return [gain * v * math.sin(math.pi * i / max(1, len(x))) ** 2 for i, v in enumerate(x)]


def smooth(x, passes=1):
    for _ in range(passes):
        x = [(x[max(0, i - 1)] + 2 * x[i] + x[min(len(x) - 1, i + 1)]) / 4 for i in range(len(x))]
    return x


def brighten(x, amount=0.6):
    low = smooth(x, 2)
    return [v + amount * (v - low[i]) for i, v in enumerate(x)]


def footstep(surface, variant, srcs):
    """Heel strike, a layered second recording, then a quieter toe tap."""
    factors = (0.90, 0.96, 1.03, 0.93, 1.09)
    toe_delays = (0.085, 0.095, 0.075, 0.090, 0.070)  # heel and toe clearly separate
    factor = factors[variant]
    base = resample(srcs[variant % len(srcs)], factor)
    layer = [v * 0.45 for v in resample(srcs[(variant + 1) % len(srcs)], factor * 1.04)]
    toe = [v * 0.55 for v in resample(srcs[(variant + 2) % len(srcs)], factor * 1.12)]
    parts = [(0, base), (0.012, layer), (toe_delays[variant], toe)]
    if surface in CRUNCHY:
        parts.append((0.010, noise(0.14, 500 + variant * 7 + len(surface), 0.34, 1)))
    # Surface signature layer, loud enough to name the surface blind:
    if surface == 'wood':
        parts.append((0.0, tone(165 + variant * 9, 0.22, 0.42, 14)))       # hollow board
    elif surface == 'metal':
        parts.append((0.0, tone(1240 + variant * 70, 0.35, 0.30, 9)))      # clang ring
        parts.append((0.0, tone(1870 + variant * 90, 0.28, 0.20, 11)))
    elif surface == 'tile':
        parts.append((0.0, tone(2300 + variant * 120, 0.10, 0.28, 30)))    # hard click ring
    elif surface == 'water':
        parts.append((0.02, droplets(0.30, 900 + variant, 0.30, 10)))      # splash droplets
    elif surface == 'mud':
        parts.append((0.16, tone(95, 0.16, 0.45, 18)))                     # suck and pop
    elif surface in ('grass', 'tallgrass'):
        parts.append((0.0, noise(0.22, 700 + variant, 0.26, 5)))           # swish through grass
    elif surface == 'carpet':
        parts.append((0.0, noise(0.16, 800 + variant, 0.10, 9)))           # muffled pad
    x = mix(parts)
    x = smooth(x, 3) if surface in SOFT else brighten(x, 0.9)
    thump_gain = 0.38 if surface in SOFT else 0.65
    return mix([(0, x), (0, tone(68 + variant * 6, 0.12, thump_gain, 28))])


def main():
    if any(sha256(find(name)) != want for name, want in SENTINELS.items()):
        print('realistic sounds already enhanced; skipping')
        return
    # Read every source before writing anything: several outputs overwrite
    # their own sources, and door_close/amb_shop derive from pristine files.
    steps = {}
    for surface in SURFACES:
        srcs = [find(f'step_{surface}_{i}.wav') for i in range(3)]
        steps[surface] = [read(s) for s in srcs if s]
    door = read(find('door_open.wav') or '')
    bell = read(find('shop_bell.wav') or '')
    bump = read(find('bump.wav') or '')
    buy = read(find('buy.wav') or '')
    money = read(find('money.wav') or '')
    rustle = read(find('gift_rustle.wav') or '') or read(find('wrapper.wav') or '')
    tile_step = read(find('step_tile_0.wav') or '') or read(find('step_concrete_0.wav') or '')

    made = 0
    for surface in SURFACES:
        if not steps[surface]:
            continue
        for variant in range(5):
            write(os.path.join(SOUNDS, 'footsteps', f'step_{surface}_{variant}.wav'),
                  footstep(surface, variant, steps[surface]), 0.82)
            made += 1

    if door:
        click = mix([(0, noise(0.04, 31, 0.75, 1)), (0.02, tone(1500, 0.08, 0.35, 44)), (0.05, tone(720, 0.10, 0.30, 30))])
        write(os.path.join(SOUNDS, 'life-and-home', 'door_open.wav'),
              mix([(0, click), (0.14, [v * 0.8 for v in door]), (0.14, noise(0.7, 32, 0.22, 6)), (0.14, tone(88, 0.35, 0.35, 10))]), 0.90)
        swing = list(reversed(door))[:int(0.55 * RATE)]
        latch = mix([(0, noise(0.05, 41, 0.85, 1)), (0.03, tone(1900, 0.09, 0.40, 40))])
        thud = [v * 0.8 for v in bump] or tone(82, 0.22, 0.6, 16)
        write(os.path.join(SOUNDS, 'life-and-home', 'door_close.wav'),
              mix([(0, swing), (0.48, latch), (0.52, thud)]), 0.85)
        made += 2
    if bell:
        write(os.path.join(SOUNDS, 'ui-and-world', 'shop_bell.wav'),
              mix([(0, noise(0.35, 33, 0.26, 6)), (0.18, bell), (0.18, tone(2093, 0.4, 0.22, 10)),
                   (0.55, [v * 0.55 for v in bump])]), 0.90)
        made += 1

    write(os.path.join(SOUNDS, 'ui-and-world', 'shop_till.wav'),
          mix([(0, tone(1568, 0.09, 0.22, 30)), (0.10, buy), (0.34, money),
               (0.62, tone(2093, 0.12, 0.2, 24))]), 0.85)
    write(os.path.join(SOUNDS, 'ui-and-world', 'shop_bag.wav'),
          mix([(0, rustle), (0.18, noise(0.35, 77, 0.22, 2)), (0.42, [v * 0.5 for v in rustle])]), 0.8)
    made += 2

    # Looping shop floor: fridge hum + air, trolley rattle, distant till, soft footsteps.
    dur = 8.0
    hum = [0.10 * math.sin(2 * math.pi * 120 * i / RATE) + 0.05 * math.sin(2 * math.pi * 240 * i / RATE)
           for i in range(int(dur * RATE))]
    air = noise(dur, 99, 0.05, 8)
    parts = [(0, hum), (0, air)]
    for k, at in enumerate((0.7, 1.25, 3.4, 3.95, 6.1, 6.65)):
        parts.append((at, [v * 0.35 for v in resample(tile_step, 0.96 + 0.03 * (k % 3))]))
    for at in (2.2, 5.4):
        parts.append((at, tone(1568, 0.08, 0.10, 35)))
    trolley = mix([(i * 0.09, noise(0.04, 200 + i, 0.12, 1)) for i in range(9)])
    parts.append((4.6, trolley))
    shop = mix(parts)[:int(dur * RATE)]
    fade = int(0.4 * RATE)
    for i in range(fade):  # seamless loop crossfade
        t = i / fade
        shop[i] = shop[i] * t + shop[-fade + i] * (1 - t)
    write(os.path.join(SOUNDS, 'ambience', 'amb_shop.wav'), shop[:int(dur * RATE) - fade], 0.55)
    made += 1
    print(f'enhanced {made} realistic everyday sounds')
    enhance_all()


# ---------------------------------------------------------------------------
# Second pass: enhance EVERY remaining sound, not just footsteps/doors/shops.
# Category-aware layering over the bundled CC0 recordings + synthesis:
# creature calls get body resonance, breath and outdoor echo; battle moves
# get impact/whoosh and element flavour; UI/iPad get a soft glassy tick;
# life-and-home gets water/eating/transport detail by keyword; ambience
# loops deepen seamlessly; m4a ambience/attractions/jingles are decoded,
# enhanced and re-encoded (afconvert on macOS CI, ffmpeg fallback).
# Music tracks (mus_*.m4a) are left alone: Charlie's MIDI soundtrack
# replaces them through his soundfont.
ALREADY = {'door_open.wav', 'door_close.wav', 'shop_bell.wav', 'shop_till.wav',
           'shop_bag.wav', 'amb_shop.wav'}


def seed_of(name):
    return int(hashlib.sha256(name.encode()).hexdigest()[:8], 16)


def body(x, gain=0.25):
    """Octave-down, low-passed layer truncated to the original length."""
    low = smooth(resample(x, 0.5), 4)[:len(x)]
    return [v * gain for v in low]


def echo(x, delays=(0.09, 0.18), gains=(0.18, 0.08)):
    return mix([(0, x)] + [(d, [v * g for v in x]) for d, g in zip(delays, gains)])


def droplets(dur, seed, gain=0.15, count=14):
    r = random.Random(seed)
    parts = []
    for _ in range(count):
        at = r.uniform(0, max(0.01, dur - 0.05))
        parts.append((at, tone(r.uniform(900, 2400), 0.05, gain * r.uniform(0.5, 1), 60)))
    return mix(parts)


def enhance_one(rel, x):
    name = os.path.basename(rel)
    stem = os.path.splitext(name)[0]
    cat = rel.split(os.sep)[0]
    dur = len(x) / RATE
    sd = seed_of(name)
    if cat == 'calls':
        # Living creature: breath before, body resonance, outdoor echo.
        y = mix([(0, noise(min(0.12, dur), sd, 0.14, 6)), (0.03, [v * 0.72 for v in x]),
                 (0.03, body(x, 0.50)),
                 (0.03, [v * 0.28 for v in resample(x, 1.5)])])
        y = brighten(y, 0.7)
        return echo(y, (0.11, 0.23), (0.34, 0.17)), 0.90
    if cat == 'battle':
        parts = [(0, [v * 0.75 for v in x]), (0, body(x, 0.55))]
        if stem.startswith('move_') or stem.startswith('hit_') or stem == 'crit':
            parts.append((0, noise(min(0.25, dur), sd, 0.34, 3)))       # whoosh
            parts.append((0.02, tone(54, 0.28, 0.65, 16)))              # impact
        if any(k in stem for k in ('water', 'steam')):
            parts.append((0, droplets(dur, sd, 0.30)))
        if any(k in stem for k in ('frost', 'ancient', 'evolve', 'learn',
                                   'level_up', 'encourage', 'type_change')):
            for i, f in enumerate((1318, 1760, 2349)):
                parts.append((0.05 * i, tone(f, 0.35, 0.24, 9)))       # sparkle
        if any(k in stem for k in ('storm', 'earth', 'stone', 'volcanic')):
            parts.append((0, noise(min(0.5, dur), sd + 1, 0.42, 10)))   # rumble
        if stem.startswith('pod_'):
            parts.append((0, noise(0.02, sd, 0.30, 1)))                 # mechanism click
            parts.append((0.03, tone(2100, 0.05, 0.12, 55)))
        if stem.startswith('status_'):
            parts.append((0.04, [v * 0.4 for v in resample(x, 0.8)]))    # queasy double
        y = brighten(mix(parts), 0.8)
        return (echo(y, (0.09,), (0.26,)) if dur > 0.3 else y), 0.90
    if cat in ('ui-and-world', 'ipad'):
        # Soft glassy tick over the original, less harsh, a touch of body.
        y = mix([(0, [v * 0.62 for v in smooth(x, 1)]), (0, body(x, 0.35)),
                 (0, tone(2600, 0.09, 0.30, 34)), (0.012, tone(3900, 0.06, 0.18, 44))])
        return brighten(y, 0.7), 0.86
    if cat == 'life-and-home':
        parts = [(0, [v * 0.72 for v in x]), (0, body(x, 0.45))]
        if any(k in stem for k in ('splash', 'wash', 'rinse', 'shower', 'flush',
                                   'bowl', 'gulp', 'sip', 'fizz', 'water', 'bathe')):
            parts.append((0, droplets(dur, sd, 0.32)))
            parts.append((0, noise(min(dur, 0.6), sd + 2, 0.07, 5)))
        if any(k in stem for k in ('chew', 'munch', 'crunch', 'brush', 'scrub',
                                   'groom', 'clothes', 'towel', 'paste', 'shampoo')):
            for i in range(5):
                parts.append((dur * i / 5, noise(0.07, sd + i, 0.30, 2)))
        if any(k in stem for k in ('bus', 'ferry', 'plane', 'garage', 'speed_bump')):
            parts.append((0, noise(min(dur, 1.2), sd + 3, 0.26, 12)))   # engine rumble
            parts.append((0, tone(52, min(dur, 1.0), 0.16, 3)))
        if any(k in stem for k in ('bump', 'toy', 'pat', 'bed', 'toilet')):
            parts.append((0.01, tone(68, 0.24, 0.55, 16)))              # soft thud
        return brighten(mix(parts), 0.7), 0.90
    if cat == 'ambience':
        # Deepen and give it slow movement; keep loops seamless.
        y = mix([(0, [v * 0.78 for v in x]), (0, body(x, 0.52))])
        y = [v * (0.9 + 0.1 * math.sin(2 * math.pi * 0.13 * i / RATE))
             for i, v in enumerate(y)]
        if 'loops' in rel or stem.startswith('amb_'):
            fade = min(int(0.4 * RATE), len(y) // 4)
            if fade > 0:
                for i in range(fade):
                    t = i / fade
                    y[i] = y[i] * t + y[-fade + i] * (1 - t)
                y = y[:len(y) - fade]
        return y, 0.62
    # attractions, music jingles, anything else: fuller, gentle echo.
    y = brighten(mix([(0, [v * 0.72 for v in x]), (0, body(x, 0.48))]), 0.7)
    return (echo(y, (0.10, 0.21), (0.30, 0.15)) if dur > 0.4 else y), 0.85


def decode_m4a(path):
    """Decode to samples via afconvert (macOS CI) or ffmpeg; None if neither."""
    with tempfile.TemporaryDirectory() as td:
        wav = os.path.join(td, 'in.wav')
        if shutil.which('afconvert'):
            cmd = ['afconvert', '-f', 'WAVE', '-d', 'LEI16@22050', '-c', '1', path, wav]
        elif shutil.which('ffmpeg'):
            cmd = ['ffmpeg', '-v', 'error', '-y', '-i', path,
                   '-ar', '22050', '-ac', '1', wav]
        else:
            return None
        if subprocess.run(cmd).returncode != 0 or not os.path.isfile(wav):
            return None
        return read(wav)


def encode_m4a(samples, path, peak):
    with tempfile.TemporaryDirectory() as td:
        wav = os.path.join(td, 'out.wav')
        write(wav, samples, peak)
        tmp = os.path.join(td, 'out.m4a')
        if shutil.which('afconvert'):
            cmd = ['afconvert', '-f', 'm4af', '-d', 'aac', '-b', '96000', wav, tmp]
        elif shutil.which('ffmpeg'):
            cmd = ['ffmpeg', '-v', 'error', '-y', '-i', wav,
                   '-c:a', 'aac', '-b:a', '96k', tmp]
        else:
            return False
        if subprocess.run(cmd).returncode != 0 or not os.path.isfile(tmp):
            return False
        shutil.copyfile(tmp, path)
        return True


def enhance_all():
    made = 0
    for base, _dirs, files in os.walk(SOUNDS):
        for name in sorted(files):
            path = os.path.join(base, name)
            rel = os.path.relpath(path, SOUNDS)
            if name in ALREADY or rel.startswith('footsteps' + os.sep):
                continue
            if name.endswith('.wav'):
                x = read(path)
                if not x:
                    continue
                y, peak = enhance_one(rel, x)
                write(path, y, peak)
                made += 1
            elif name.endswith('.m4a') and not name.startswith('mus_'):
                x = decode_m4a(path)
                if not x:
                    print(f'no decoder available; leaving {rel} as is')
                    continue
                y, peak = enhance_one(rel, x)
                if encode_m4a(y, path, peak):
                    made += 1
    print(f'enhanced {made} further sounds (every remaining category)')
    return made


if __name__ == '__main__':
    main()
