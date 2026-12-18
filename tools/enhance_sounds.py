# SPDX-License-Identifier: GPL-2.0-or-later
"""Build realistic everyday sounds from the CC0 recordings already bundled.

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
import hashlib, math, os, random, struct, wave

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
    gain = min(1.0, peak / m)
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
    toe_delays = (0.055, 0.065, 0.050, 0.060, 0.045)
    factor = factors[variant]
    base = resample(srcs[variant % len(srcs)], factor)
    layer = [v * 0.30 for v in resample(srcs[(variant + 1) % len(srcs)], factor * 1.04)]
    toe = [v * 0.38 for v in resample(srcs[(variant + 2) % len(srcs)], factor * 1.12)]
    parts = [(0, base), (0.012, layer), (toe_delays[variant], toe)]
    if surface in CRUNCHY:
        parts.append((0.010, noise(0.09, 500 + variant * 7 + len(surface), 0.12, 1)))
    x = mix(parts)
    x = smooth(x, 2) if surface in SOFT else brighten(x, 0.5)
    thump_gain = 0.18 if surface in SOFT else 0.35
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
        click = mix([(0, noise(0.025, 31, 0.45, 1)), (0.015, tone(1500, 0.04, 0.15, 70))])
        write(os.path.join(SOUNDS, 'life-and-home', 'door_open.wav'),
              mix([(0, click), (0.09, door), (0.12, noise(0.5, 32, 0.08, 6))]), 0.85)
        swing = list(reversed(door))[:int(0.55 * RATE)]
        latch = mix([(0, noise(0.03, 41, 0.5, 1)), (0.02, tone(1900, 0.05, 0.18, 60))])
        thud = [v * 0.8 for v in bump] or tone(82, 0.22, 0.6, 16)
        write(os.path.join(SOUNDS, 'life-and-home', 'door_close.wav'),
              mix([(0, swing), (0.48, latch), (0.52, thud)]), 0.85)
        made += 2
    if bell:
        write(os.path.join(SOUNDS, 'ui-and-world', 'shop_bell.wav'),
              mix([(0, noise(0.35, 33, 0.10, 6)), (0.18, bell),
                   (0.55, [v * 0.25 for v in bump])]), 0.85)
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


if __name__ == '__main__':
    main()
