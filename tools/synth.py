# SPDX-License-Identifier: GPL-2.0-or-later
"""Joyomon 1: New Zealand and the Pleasures of Life Itself - building blocks for every sound in the game, synthesised from maths.
No recordings, samples or third-party audio are used anywhere."""
import numpy as np

RATE = 22050


def T(d):
    return np.arange(int(RATE * d)) / RATE


def rng(seed):
    return np.random.default_rng(seed)


def env(n, a=0.005, r=0.05, curve=1.0):
    e = np.ones(n)
    an, rn = max(1, int(a * RATE)), max(1, int(r * RATE))
    an = min(an, n); rn = min(rn, n)
    e[:an] = np.linspace(0, 1, an)
    e[n - rn:] *= np.linspace(1, 0, rn) ** curve
    return e


def perc(n, decay):
    return np.exp(-np.arange(n) / RATE * decay)


def fft_filter(x, shape):
    if len(x) == 0:
        return x
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(s * shape(f), len(x))


def lowpass(x, fc, order=2):
    return fft_filter(x, lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * order)))


def highpass(x, fc, order=2):
    return fft_filter(x, lambda f: 1 / np.sqrt(1 + (fc / np.maximum(f, 1e-3)) ** (2 * order)))


def bandpass(x, fc, q=2.0):
    bw = fc / q
    return fft_filter(x, lambda f: np.exp(-0.5 * ((f - fc) / bw) ** 2))


def noise(d, seed=0):
    return rng(seed).uniform(-1, 1, int(RATE * d))


def sweep(f0, f1, d, shape='lin'):
    t = T(d)
    if shape == 'exp' and f0 > 0 and f1 > 0:
        f = f0 * (f1 / f0) ** (t / max(d, 1e-6))
    else:
        f = f0 + (f1 - f0) * t / max(d, 1e-6)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def tone(f, d, harm=(1.0,), vib=0.0, vibf=5.0):
    t = T(d)
    ph = 2 * np.pi * f * t + (vib * np.sin(2 * np.pi * vibf * t) if vib else 0)
    return sum(a * np.sin((i + 1) * ph) for i, a in enumerate(harm))


def fm_bell(f, d, ratio=3.5, index=2.5, decay=4.0):
    t = T(d)
    m = index * np.exp(-t * decay * 0.7) * np.sin(2 * np.pi * f * ratio * t)
    return np.sin(2 * np.pi * f * t + m) * np.exp(-t * decay)


def pluck(f, d, seed=0, damp=0.996):
    """Karplus-Strong plucked string."""
    n = int(RATE * d)
    p = max(2, int(RATE / f))
    buf = rng(seed).uniform(-1, 1, p)
    out = np.empty(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = damp * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return out


def whistle(f0, f1, d, vib=0.0, shape='exp'):
    x = sweep(f0, f1, d, shape)
    if vib:
        x = x * (1 + vib * np.sin(2 * np.pi * 30 * T(d)))
    return x * env(len(x), 0.01, min(0.05, d / 3))


def click(seed=0, f=3000, d=0.012):
    x = noise(d, seed) * perc(int(RATE * d), 400)
    return bandpass(x, f, 1.5)


def croak(f, d, formant=600, seed=0):
    t = T(d)
    pulses = (np.sin(2 * np.pi * f * t) > 0.92).astype(float)
    x = bandpass(pulses + 0.2 * noise(d, seed), formant, 1.2)
    return x * env(len(x), 0.01, 0.05)


def wings(d, rate=6, seed=0):
    t = T(d)
    x = bandpass(noise(d, seed), 700, 1.0) * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t)) ** 3
    return x


def boom(f, d, drop=0.7):
    t = T(d)
    fr = f * (1 - (1 - drop) * t / d)
    x = np.sin(2 * np.pi * np.cumsum(fr) / RATE)
    return x * env(len(x), 0.05, d * 0.6)


def place(out, x, at, gain=1.0):
    i = int(at * RATE)
    if i >= len(out):
        return out
    j = min(len(out), i + len(x))
    out[i:j] += x[:j - i] * gain
    return out


def silence(d):
    return np.zeros(int(RATE * d))


def norm(x, peak=0.85):
    m = np.max(np.abs(x)) if len(x) else 0
    return x if m < 1e-9 else x / m * peak


def reverb(x, room=0.35, seed=7):
    """A small synthetic room: decaying noise impulse response."""
    n = int(RATE * (0.4 + room * 1.6))
    ir = rng(seed).normal(0, 1, n) * np.exp(-np.arange(n) / RATE * (6 / (0.3 + room)))
    ir = lowpass(ir, 5000)
    ir[0] = 1.0 / room * 3
    y = np.fft.irfft(np.fft.rfft(x, len(x) + n) * np.fft.rfft(ir, len(x) + n), len(x) + n)
    y = y[:len(x)] if False else y
    return y


def loopify(x, fade=0.6):
    """Make x loop seamlessly by crossfading its tail into its head."""
    fn = int(RATE * fade)
    head, body, tail = x[:fn], x[fn:-fn] if fn else x, x[-fn:]
    w = np.linspace(0, 1, fn)
    mixed = tail * (1 - w) + head * w
    return np.concatenate([mixed, x[fn:-fn]])


def mix(*xs):
    """Add arrays of different lengths, padding the short ones with silence."""
    n = max(len(x) for x in xs)
    out = np.zeros(n)
    for x in xs:
        out[:len(x)] += x
    return out
