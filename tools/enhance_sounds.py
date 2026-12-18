# SPDX-License-Identifier: GPL-2.0-or-later
"""Build realistic everyday sounds from the CC0 recordings already bundled.

Run by organise_sounds.py in CI (binary sounds cannot be snapshot-pushed):
- two extra footstep variants per surface (pitch/layer variations of the
  recorded CC0 steps), so walking repeats less;
- door_close: the recorded door, reversed swing plus latch and frame thud;
- shop_till / shop_bag: cash register, coins, scanner beep and bag rustle;
- amb_shop: a looping shop floor (fridge hum, trolley, distant till).
Deterministic, stdlib only, 22.05 kHz mono WAV like the rest of the pack.
"""
import math, os, random, struct, wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, 'Resources', 'Sounds')
RATE = 22050
SURFACES = ['grass', 'tallgrass', 'gravel', 'sand', 'wood', 'tile', 'carpet',
            'snow', 'mud', 'water', 'concrete', 'rock', 'metal', 'ramp', 'driveway']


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


def main():
    made = 0
    # Extra recorded footstep variants: variant 4 lower/heavier, 5 higher/lighter.
    for surface in SURFACES:
        srcs = [find(f'step_{surface}_{i}.wav') for i in range(3)]
        srcs = [read(s) for s in srcs if s]
        if not srcs:
            continue
        for variant, factor, layer in ((3, 0.93, 0.25), (4, 1.07, 0.18)):
            base = resample(srcs[variant % len(srcs)], factor)
            other = resample(srcs[(variant + 1) % len(srcs)], factor * 1.02)
            x = mix([(0, base), (0.012, [v * layer for v in other])])
            write(os.path.join(SOUNDS, 'footsteps', f'step_{surface}_{variant}.wav'), x, 0.72)
            made += 1

    door = read(find('door_open.wav') or '')
    bump = read(find('bump.wav') or '')
    if door:
        swing = list(reversed(door))[:int(0.55 * RATE)]
        latch = mix([(0, noise(0.03, 41, 0.5, 1)), (0.02, tone(1900, 0.05, 0.18, 60))])
        thud = [v * 0.8 for v in bump] or tone(82, 0.22, 0.6, 16)
        write(os.path.join(SOUNDS, 'life-and-home', 'door_close.wav'),
              mix([(0, swing), (0.48, latch), (0.52, thud)]), 0.85)
        made += 1

    buy = read(find('buy.wav') or '')
    money = read(find('money.wav') or '')
    rustle = read(find('gift_rustle.wav') or '') or read(find('wrapper.wav') or '')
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
    step = read(find('step_tile_0.wav') or '') or read(find('step_concrete_0.wav') or '')
    for k, at in enumerate((0.7, 1.25, 3.4, 3.95, 6.1, 6.65)):
        parts.append((at, [v * 0.35 for v in resample(step, 0.96 + 0.03 * (k % 3))]))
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
