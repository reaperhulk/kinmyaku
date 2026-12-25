"""Instruments and mixing tools. Everything is calculated here; no recordings are used."""
import zlib

import numpy as np
from scipy.fft import irfft, rfft, rfftfreq
from scipy.signal import butter, lfilter, sosfilt

SR = 48000


def rng(name):
    """A generator that gives the same numbers for the same name on every run."""
    return np.random.default_rng(zlib.crc32(str(name).encode()))


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def seconds(n):
    return np.arange(int(n * SR)) / SR


def band(x, lo=None, hi=None, order=2):
    if lo and hi:
        sos = butter(order, [lo, hi], "bandpass", fs=SR, output="sos")
    elif lo:
        sos = butter(order, lo, "highpass", fs=SR, output="sos")
    else:
        sos = butter(order, hi, "lowpass", fs=SR, output="sos")
    return sosfilt(sos, x)


def fade(x, attack=0.002, release=0.02):
    """Ramps both ends to zero so that no note starts or stops with a click."""
    x = x.copy()
    a, r = max(1, int(attack * SR)), min(len(x), max(1, int(release * SR)))
    x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    x[-r:] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return x


def unit(x):
    return x / (np.abs(x).max() + 1e-12)


def warp(x, cents):
    """Bends the pitch of a finished note. `cents` holds one value per output sample."""
    where = np.cumsum(2 ** (cents / 1200))
    return np.interp(where, np.arange(len(x)), x, right=0)


# Struck and plucked sounds


def modal(ratios, gains, decays, f, dur, r=None, spread=0.0):
    """Sum of decaying partials. Decays are the times taken to fall by 60 dB."""
    t = seconds(dur)
    out = np.zeros_like(t)
    for ratio, gain, decay in zip(ratios, gains, decays):
        p = f * ratio * (1 + (r.uniform(-spread, spread) if r else 0))
        if p < SR * 0.45:
            out += gain * np.sin(2 * np.pi * p * t) * np.exp(-6.91 * t / decay)
    return out


def string(f, dur, decay, damp, pick, bright, r):
    """A plucked string: a pulse going round a tuned delay line that dulls on every pass."""
    period = SR / f
    whole = int(period) - 2
    d = period - whole - 1
    # Third-order interpolation places the string between samples, which keeps it in tune.
    taps = np.array([
        -(d - 1) * (d - 2) * (d - 3) / 6, d * (d - 2) * (d - 3) / 2,
        -d * (d - 1) * (d - 3) / 2, d * (d - 1) * (d - 2) / 6])
    loop = np.convolve(taps, [damp / 2, 1 - damp, damp / 2]) * 10 ** (-3 / (f * decay))
    feedback = np.zeros(whole + len(loop))
    feedback[0] = 1
    feedback[whole:] -= loop
    n = int(dur * SR)
    x = np.zeros(n)
    width = int(period)
    x[0] = 1
    x[:width] += 0.10 * r.standard_normal(width)
    x[int(period * pick):] -= x[:n - int(period * pick)].copy()
    x = lfilter([1 - np.exp(-2 * np.pi * bright / SR)], [1, -np.exp(-2 * np.pi * bright / SR)], x)
    return lfilter([1], feedback, x)


def body(x, peaks):
    """Adds the resonances of a wooden body, as (frequency, bandwidth, gain)."""
    out = x.copy()
    for f, width, gain in peaks:
        out += gain * band(x, f - width / 2, f + width / 2, 1)
    return out


def koto(midi, dur=4.5, vel=0.8, press=0.0, seed=0):
    """`press` bends the note up by that many cents and lets go, like pushing the string."""
    f, r = hz(midi), rng(f"koto{midi}{seed}")
    decay = np.clip(4.2 * (220 / f) ** 0.4, 1.9, 6)
    bright = 1300 + 4200 * vel
    x = string(f, dur + 0.1, decay, 0.12, 0.13, bright, r)
    x += 0.6 * string(f * 1.0006, dur + 0.1, decay * 0.45, 0.22, 0.17, bright, r)
    t = np.arange(len(x)) / SR
    bend = 7 * np.exp(-t / 0.05) + press * np.sin(np.pi * np.clip((t - 0.28) / 0.5, 0, 1)) ** 2
    x = body(warp(x, bend), [(190, 90, 0.7), (410, 160, 0.6), (930, 300, 0.4)])
    click = band(r.standard_normal(len(x)), 2200, 6500) * np.exp(-t / 0.004)
    x = unit(x) + 0.05 * vel * unit(click)
    return fade(band(x[:int(dur * SR)], 60), 0.0008, 0.3) * vel


def oud(midi, dur=2.2, vel=0.8, seed=0, slide=0.0):
    f, r = hz(midi), rng(f"oud{midi}{seed}")
    x = 0
    # Each course is a pair of strings that never quite agree.
    for detune in (0.9990, 1.0011):
        x = x + string(f * detune, dur + 0.1, 1.5 * (147 / f) ** 0.35, 0.42, 0.21, 900 + 2100 * vel, r)
    t = np.arange(len(x)) / SR
    x = warp(x, slide * np.exp(-t / 0.045))
    x = body(x, [(115, 60, 0.8), (240, 110, 1.1), (520, 220, 0.7)])
    pick = band(r.standard_normal(len(x)), 900, 3200) * np.exp(-t / 0.006)
    return fade(unit(x)[:int(dur * SR)] + 0.09 * vel * unit(pick)[:int(dur * SR)], 0.001, 0.25) * vel


def valiha(midi, dur=2.6, vel=0.8, seed=0):
    """Bamboo tube zither of Madagascar: thin metal strings, bright and quick to fade."""
    f, r = hz(midi), rng(f"valiha{midi}{seed}")
    x = string(f, dur, np.clip(2.6 * (260 / f) ** 0.5, 1.0, 3), 0.07, 0.09, 2600 + 4200 * vel, r)
    x = body(x, [(330, 140, 0.8), (760, 260, 0.6), (1650, 500, 0.35)])
    return fade(band(unit(x), 110), 0.0008, 0.25) * vel


def harp(midi, dur=5.0, vel=0.8, seed=0):
    """Wire-strung harp, plucked near the middle, which leaves it round and long-ringing."""
    f, r = hz(midi), rng(f"harp{midi}{seed}")
    x = string(f, dur, np.clip(5.5 * (220 / f) ** 0.4, 2.2, 7), 0.10, 0.37, 900 + 2600 * vel, r)
    x += 0.35 * string(f * 1.0008, dur, 2.4, 0.2, 0.31, 1800, r)
    x = body(x, [(170, 90, 0.6), (350, 140, 0.5)])
    return fade(band(unit(x), 55), 0.0025, 0.6) * vel


def mandolin(midi, dur, vel=0.8, seed=0):
    """A held note on paired strings, kept alive by quick alternating strokes that swell and settle."""
    f, r = hz(midi), rng(f"mandolin{midi}{dur}{seed}")
    out = np.zeros(int((dur + 0.7) * SR))
    strokes = [sum(string(f * d, 0.7, 0.9, 0.16, p, 3200, r) for d in (0.9993, 1.0008)) for p in (0.14, 0.18)]
    strokes = [fade(unit(x), 0.001, 0.3) for x in strokes]
    at, k = 0.0, 0
    while at < dur - 0.04:
        swell = 0.45 + 0.55 * np.sin(np.pi * min(1, at / dur * 0.9 + 0.12))
        i = int(at * SR)
        x = strokes[k % 2][:len(out) - i]
        out[i:i + len(x)] += x * swell * (1 if k % 2 == 0 else 0.8) * r.uniform(0.88, 1.08)
        at += r.normal(1, 0.05) / 11.5
        k += 1
    return fade(body(out, [(280, 120, 0.7), (620, 200, 0.5)]) / 3.5, 0.001, 0.3) * vel


def kalimba(midi, vel=0.8, dur=2.4, seed=0):
    """Thumb piano: a sprung metal tongue on a gourd, with a faint rattle of shells."""
    f, r = hz(midi), rng(f"kalimba{midi}{seed}")
    d = np.clip(1.9 * (260 / f) ** 0.5, 0.7, 2.6)
    x = modal([1, 2.01, 5.42, 9.1], [1, 0.16, 0.17 * vel, 0.05 * vel], [d, d * 0.5, d * 0.16, d * 0.06], f, dur, r, 0.002)
    t = seconds(dur)
    x += 0.10 * vel * band(r.standard_normal(len(t)), 300, 1300) * np.exp(-t / 0.009)
    x += 0.035 * vel * band(r.standard_normal(len(t)), 2500, 6500) * np.exp(-t / 0.11) * np.abs(np.sin(np.pi * f * t))
    return fade(x, 0.0012, 0.3) * vel


def marimba(midi, vel=0.8, dur=1.6, seed=0):
    r = rng(f"mar{midi}{seed}")
    f = hz(midi)
    d = np.clip(1.5 * (260 / f) ** 0.7, 0.25, 2.2)
    x = modal([1, 3.93, 9.4], [1, 0.22 * vel, 0.06 * vel], [d, d * 0.28, d * 0.09], f, dur)
    t = seconds(dur)
    x += 0.10 * vel * band(r.standard_normal(len(t)), 400, 1800) * np.exp(-t / 0.006)
    return fade(x, 0.0015, 0.1) * vel


def bowl(midi, vel=0.8, dur=9.0):
    """A temple bowl. Each partial is a close pair, which gives the slow beating."""
    f = hz(midi)
    a = modal([1, 2.74, 5.2, 8.3], [1, 0.45, 0.18, 0.07], [9, 5, 2.6, 1.2], f, dur)
    b = modal([1.0022, 2.7455, 5.212, 8.33], [0.8, 0.4, 0.15, 0.05], [8, 4.4, 2.2, 1], f, dur)
    return fade((a + b) * 0.5, 0.006, 1.2) * vel


def glass(midi, vel=0.8, dur=4.0, seed=0):
    f, r = hz(midi), rng(f"glass{midi}{seed}")
    x = modal([1, 1.003, 2.756, 5.404], [1, 0.5, 0.24 * vel, 0.10 * vel], [3.2, 2.7, 1.1, 0.4], f, dur, r, 0.0006)
    return fade(x / 1.6, 0.002, 0.5) * vel


def drip(f, vel=0.8, seed=0):
    """A water drop: a bubble whose pitch rises as it closes."""
    r = rng(f"drip{f}{seed}")
    t = seconds(0.25)
    p = f * (1 + 0.35 * (1 - np.exp(-t / 0.03)) + r.uniform(-0.02, 0.02))
    return fade(np.sin(2 * np.pi * np.cumsum(p) / SR) * np.exp(-t / 0.028), 0.001, 0.05) * vel


def drum(f=62, vel=0.8, dur=1.4, slap=0.25, drop=0.35, decay=0.9, seed=0):
    r = rng(f"drum{f}{seed}")
    t = seconds(dur)
    out = np.zeros_like(t)
    for ratio, gain, d in [(1, 1, 1), (1.59, 0.5, 0.55), (2.14, 0.35, 0.42), (2.65, 0.22, 0.32), (3.5, 0.13, 0.2)]:
        p = f * ratio * (1 + drop * np.exp(-t / 0.028))
        out += gain * np.sin(2 * np.pi * np.cumsum(p) / SR) * np.exp(-6.91 * t / (decay * d))
    out += slap * vel * band(r.standard_normal(len(t)), 250, 2200) * np.exp(-t / 0.013)
    return fade(out / 1.8, 0.002, 0.1) * vel


def pot(vel=0.7, f=92, seed=0):
    """Clay water pot: the slap over the hole, and the air inside swallowing it."""
    r = rng(f"pot{f}{seed}")
    t = seconds(0.7)
    p = f * (1 + 0.55 * np.clip(t / 0.16, 0, 1) ** 0.7)
    x = np.sin(2 * np.pi * np.cumsum(p) / SR) * np.exp(-t / 0.10)
    x += 0.35 * modal([1, 1.63, 2.41], [1, 0.5, 0.3], [0.16, 0.1, 0.07], f * 5.1, 0.7, r, 0.02)
    x += 0.12 * band(r.standard_normal(len(t)), 500, 2600) * np.exp(-t / 0.008)
    return fade(x / 1.3, 0.0015, 0.1) * vel


def shaker(vel=0.5, seed=0):
    """Seeds in a pod: they gather, then land together."""
    r = rng(f"shaker{seed}")
    t = seconds(0.16)
    env = np.exp(-((t - 0.035) / 0.016) ** 2) + 0.35 * np.exp(-np.maximum(t - 0.035, 0) / 0.03) * (t > 0.035)
    return fade(band(r.standard_normal(len(t)), 3800, 10500) * env, 0.003, 0.04) * vel


def tek(vel=0.6, f=430, seed=0):
    """The rim stroke of a goblet drum."""
    r = rng(f"tek{f}{seed}")
    t = seconds(0.22)
    x = modal([1, 1.74, 2.6, 3.9], [1, 0.7, 0.5, 0.3], [0.12, 0.09, 0.06, 0.04], f, 0.22)
    x += 0.7 * band(r.standard_normal(len(t)), 1200, 5200) * np.exp(-t / 0.010)
    return fade(x / 2, 0.0008, 0.05) * vel


def jingle(vel=0.5, seed=0):
    r = rng(f"jingle{seed}")
    f = r.uniform(4200, 9500, 9)
    x = modal(f / 5000, np.full(9, 0.3), r.uniform(0.05, 0.22, 9), 5000, 0.3)
    return fade(x, 0.004, 0.08) * vel


# Sustained sounds


def flute(midi, dur, vel=0.8, breath=0.25, scoop=-70, vibrato=16, seed=0, reed=0.0, flick=0):
    """Bamboo flute. Notes slide in from below and the vibrato grows as they are held.

    `flick` lifts the pitch by that many cents for an instant, like a finger flicked off a whistle.
    """
    f, r = hz(midi), rng(f"flute{midi}{dur}{seed}")
    t = seconds(dur)
    n = len(t)
    grow = np.clip((t - 0.45) / max(0.6, dur * 0.4), 0, 1)
    wob = np.sin(2 * np.pi * np.cumsum(4.3 + 0.8 * grow) / SR + r.uniform(0, 6))
    drift = unit(band(r.standard_normal(n + SR), hi=3)[SR:]) * 5
    cents = scoop * np.exp(-t / 0.07) + vibrato * grow * wob + drift
    cents = cents + flick * np.exp(-((t - 0.085) / 0.022) ** 4)
    env = np.minimum(1, t / 0.11) ** 1.3 * np.minimum(1, (dur - t) / min(0.5, dur * 0.35)) ** 1.2
    env = env * (0.86 + 0.14 * np.sin(np.pi * np.clip(t / dur, 0, 1))) * (1 + 0.10 * grow * wob)
    phase = 2 * np.pi * np.cumsum(f * 2 ** (cents / 1200)) / SR
    x = np.zeros(n)
    for k, g in enumerate([1, 0.30, 0.20 + reed, 0.06, 0.05 + reed / 2, 0.02], 1):
        if f * k < 14000:
            x += g * np.sin(k * phase + 0.4 * k) * env ** (1 + 0.35 * (k - 1))
    noise = r.standard_normal(n)
    air = band(noise, f * 0.92, f * 1.09, 1) * 3 + band(noise, f * 1.8, f * 2.3, 1) * 1.6
    air += 0.16 * band(noise, 2500, 9000)
    chiff = 1 + 2.2 * np.exp(-((t - 0.05) / 0.05) ** 2)
    x += breath * air * 0.5 * chiff * env ** 0.7
    return fade(x / 1.5, 0.01, 0.03) * vel


def pad(midi, dur, seed=0, rolloff=1.9, partials=7, attack=2.0, release=2.6):
    """One held note as a stereo pair: slightly detuned voices that swell in and out."""
    r = rng(f"pad{midi}{seed}")
    t = seconds(dur)
    out = np.zeros((2, len(t)))
    for side in range(2):
        for _ in range(2):
            f = hz(midi) * 2 ** (r.uniform(-5, 5) / 1200)
            for k in range(1, partials + 1):
                if f * k > 6000:
                    break
                slow = 1 + 0.35 * np.sin(2 * np.pi * r.uniform(0.07, 0.24) * t + r.uniform(0, 6))
                out[side] += slow * np.sin(2 * np.pi * f * k * t + r.uniform(0, 6)) / k ** rolloff
    env = np.sin(np.pi / 2 * np.clip(t / attack, 0, 1)) ** 2 * np.sin(np.pi / 2 * np.clip((dur - t) / release, 0, 1)) ** 2
    return out * env / 3


def choir(midi, dur, seed=0):
    """Low voices on an open "oh"."""
    r = rng(f"choir{midi}{seed}")
    t = seconds(dur)
    out = np.zeros((2, len(t)))
    formants = [(430, 90, 1.0), (820, 120, 0.45), (2500, 260, 0.06)]
    for side in range(2):
        for _ in range(4):
            wob = 9 * np.sin(2 * np.pi * r.uniform(4.2, 5.6) * t + r.uniform(0, 6))
            cents = r.uniform(-9, 9) + wob * np.clip(t / 1.5, 0, 1)
            phase = 2 * np.pi * np.cumsum(hz(midi) * 2 ** (cents / 1200)) / SR
            for k in range(1, 22):
                p = hz(midi) * k
                if p > 3500:
                    break
                g = sum(a / (1 + ((p - c) / w) ** 2) for c, w, a in formants) + 0.05 / k
                out[side] += g / k ** 0.4 * np.sin(k * phase + r.uniform(0, 6))
    env = np.sin(np.pi / 2 * np.clip(t / 0.9, 0, 1)) ** 2 * np.sin(np.pi / 2 * np.clip((dur - t) / 1.3, 0, 1)) ** 2
    return out * env / 5


def bowed(midi, dur, vel=0.8, seed=0, vibrato=13):
    """A fiddle, played long and quietly."""
    f, r = hz(midi), rng(f"bowed{midi}{dur}{seed}")
    t = seconds(dur)
    n = len(t)
    grow = np.clip((t - 0.35) / 0.9, 0, 1)
    drift = unit(band(r.standard_normal(n + SR), hi=3)[SR:]) * 4
    cents = -35 * np.exp(-t / 0.06) + vibrato * grow * np.sin(2 * np.pi * 5.2 * t + r.uniform(0, 6)) + drift
    phase = 2 * np.pi * np.cumsum(f * 2 ** (cents / 1200)) / SR
    env = np.sin(np.pi / 2 * np.clip(t / 0.28, 0, 1)) ** 2 * np.sin(np.pi / 2 * np.clip((dur - t) / 0.45, 0, 1)) ** 2
    env = env * (0.72 + 0.28 * np.sin(np.pi * t / dur))
    peaks = [(290, 60, 1.2), (470, 90, 1.0), (900, 260, 0.5), (2400, 700, 0.5)]
    x = np.zeros(n)
    for k in range(1, 30):
        if f * k > 7500:
            break
        g = (0.35 + sum(a / (1 + ((f * k - c) / w) ** 2) for c, w, a in peaks)) / k ** 1.15
        x += g * np.sin(k * phase + r.uniform(0, 6)) * env ** (1 + 0.06 * k)
    x += 0.05 * band(r.standard_normal(n), 1200, 6000) * env
    return fade(x / 1.8, 0.01, 0.03) * vel


def drone(midi, dur, seed=0, pulse=1.0):
    """A long hollow tube of breath. The mouth opens and closes over it `pulse` times a second."""
    f, r = hz(midi), rng(f"drone{midi}{seed}")
    t = seconds(dur)
    mouth = 0.5 - 0.5 * np.cos(2 * np.pi * pulse * t)
    centre = 380 + 900 * mouth ** 2 * (0.75 + 0.25 * np.sin(2 * np.pi * t * pulse / 4))
    phase = 2 * np.pi * np.cumsum(f * 2 ** (6 * np.sin(2 * np.pi * 0.21 * t) / 1200)) / SR
    x = np.zeros(len(t))
    for k in range(1, 34):
        if f * k > 2600:
            break
        g = (1.0 if k == 1 else 0.45 / k ** 0.6) + 0.9 / (1 + ((f * k - centre) / 130) ** 2) / k ** 0.35
        x += g * np.sin(k * phase + r.uniform(0, 6))
    env = np.sin(np.pi / 2 * np.clip(t / 0.8, 0, 1)) ** 2 * np.sin(np.pi / 2 * np.clip((dur - t) / 1.0, 0, 1)) ** 2
    return x * env / 4


def looping_noise(n, name, shape):
    """Noise whose end meets its start. `shape` maps frequency in Hz to gain."""
    r = rng(name)
    f = rfftfreq(n, 1 / SR)
    x = irfft(shape(f) * np.exp(2j * np.pi * r.random(len(f))), n)
    return x / x.std()


# Mixing


class Loop:
    """A stereo buffer joined end to start: whatever runs past the end is heard at the beginning."""

    def __init__(self, n):
        self.n = n
        self.dry = np.zeros((2, n))
        self.wet = np.zeros((2, n))

    def add(self, x, at, gain=1.0, pan=0.0, send=0.3):
        if x.ndim == 1:
            angle = (pan + 1) * np.pi / 4
            x = np.stack([x * np.cos(angle), x * np.sin(angle)]) * 1.2
        start = int(round(at)) % self.n
        x = x * gain
        while x.shape[1]:
            m = min(x.shape[1], self.n - start)
            self.dry[:, start:start + m] += x[:, :m]
            self.wet[:, start:start + m] += x[:, :m] * send
            x, start = x[:, m:], 0

    def mix(self, room, low=38):
        """Dry sound plus reverb. The reverb wraps round too, so the join is exact."""
        size = self.n
        tail = np.stack([irfft(rfft(self.wet[c]) * rfft(room[c], size), size) for c in range(2)])
        f = rfftfreq(size, 1 / SR)
        cut = 1 / np.sqrt(1 + (low / np.maximum(f, 1e-3)) ** 6)
        return np.stack([irfft(rfft(x) * cut, size) for x in self.dry + tail])


def room(name, length, bright=5000, predelay=0.02):
    """Impulse response of a space: noise that fades faster the higher it is."""
    r = rng(name)
    n = int(length * 1.3 * SR)
    t = np.arange(n) / SR
    out = np.zeros((2, n + int(predelay * SR)))
    edges = [90, 250, 600, 1400, 3200, 7000, 14000]
    for c in range(2):
        noise = r.standard_normal(n)
        x = np.zeros(n)
        for lo, hi in zip(edges, edges[1:]):
            mid = (lo * hi) ** 0.5
            decay = length / (1 + (mid / bright) ** 1.2)
            x += band(noise, lo, hi) * np.exp(-6.91 * t / decay) / (1 + (mid / bright) ** 1.5)
        x *= np.minimum(1, t / 0.012)
        out[c, int(predelay * SR):] = x
    return out / np.sqrt((out ** 2).sum(1)).mean()
