"""Quiet background loops: what each place sounds like when nothing is happening.

They hold no beat, and anything with a clear pitch uses notes from the music, so they can play under it at any
moment. Nothing here resembles falling rock or a steam vent, because players listen for those to stay safe.
Each loop has its own length, so it drifts against the two-minute music and the pairing keeps changing.
"""
import numpy as np

import synth as s
from synth import SR, band, seconds


class Place(s.Loop):
    def __init__(self, name, length):
        super().__init__(length * SR)
        self.name, self.length = name, length
        self.r = s.rng(name)

    def put(self, at, x, gain, pan=0.0, send=0.5):
        self.add(x, at * SR, gain, pan, send)

    def times(self, count, least=0.0):
        """Uneven moments across the loop, no two closer than `least` seconds, including round the join."""
        gaps = self.r.exponential(1, count)
        gaps = least + gaps / gaps.sum() * (self.length - least * count)
        return (np.cumsum(gaps) + self.r.uniform(0, self.length)) % self.length

    def swell(self, name, lowest=0.2):
        """A slow gust curve between `lowest` and 1 that meets itself at the join."""
        x = s.looping_noise(self.n, f"{self.name}{name}", lambda f: (f > 0) * np.exp(-(f / 0.11) ** 2))
        return lowest + (1 - lowest) * (0.5 + 0.5 * np.tanh(x))

    def air(self, name, low, high, gain, lowest=0.2, send=0.1):
        """Moving air between two frequencies, different in each ear."""
        shape = lambda f: (f > 20) / (1 + (low / np.maximum(f, 1)) ** 4) ** 0.5 / (1 + (f / high) ** 3) / np.maximum(f, 40) ** 0.5
        x = np.stack([s.looping_noise(self.n, f"{self.name}{name}{side}", shape) for side in "lr"])
        self.add(x * self.swell(name, lowest), 0, gain, send=send)


def surf(r, dur, low, high, crest=0.35):
    """One wave as a stereo pair: it gathers, breaks and drains, and the hiss outlasts the body."""
    t = seconds(dur)
    rise = np.clip(t / (crest * dur), 0, 1) ** 2.2
    out = []
    for _ in range(2):
        body, hiss = r.standard_normal((2, len(t)))
        fall = lambda k: np.where(t > crest * dur, np.exp(-(t - crest * dur) / (dur * k)), 1)
        x = band(body, low, high * 0.35) * rise * fall(0.14) + 0.55 * band(hiss, high * 0.35, high) * rise ** 1.8 * fall(0.22)
        out.append(s.fade(x, 0.2, dur * 0.25))
    return np.stack(out)


def trickle(p, count, low, high, gain, pan, send=0.5):
    """Running water: a great many small bubbles."""
    for k in range(count):
        f = np.exp(p.r.uniform(np.log(low), np.log(high)))
        p.put(p.r.uniform(0, p.length), s.drip(f, p.r.uniform(0.15, 0.8), seed=k), gain, pan + p.r.normal(0, 0.12), send)


def creak(r, f, dur):
    """Wood under a slow load, sticking and slipping."""
    out = np.zeros(int((dur + 0.1) * SR))
    at = 0.0
    while at < dur:
        x = s.modal([1, 1.83, 2.9], [1, 0.6, 0.35], [0.05, 0.03, 0.02], f * (1 + 0.15 * at / dur), 0.08, r, 0.02)
        i = int(at * SR)
        out[i:i + len(x)] += s.fade(x, 0.001, 0.02)[:len(out) - i] * r.uniform(0.4, 1)
        at += r.uniform(0.7, 1.3) / (14 + 26 * np.sin(np.pi * at / dur))
    return s.fade(out, dur * 0.3, dur * 0.4)


def sing(points, dur, partials=(1, 0.12)):
    """A smooth whistle through (time, pitch in Hz, loudness) points."""
    t = seconds(dur)
    at, f, level = np.array(points, float).T
    phase = 2 * np.pi * np.cumsum(np.exp(np.interp(t, at, np.log(f)))) / SR
    x = sum(g * np.sin(k * phase) for k, g in enumerate(partials, 1))
    return s.fade(x * np.interp(t, at, level), 0.01, 0.03)


def village():
    """The great wave far below, wind in the grass, the hot spring, a wind chime and a bush warbler."""
    p = Place("ambient village", 74)
    p.air("wind", 250, 2200, 0.022, 0.25)
    for at in p.times(9, 6):
        p.put(at, surf(p.r, p.r.uniform(6.5, 9), 90, 2600), 0.20, send=0.4)
    trickle(p, 900, 500, 1900, 0.030, -0.45)
    for k, at in enumerate(p.times(7, 4)):  # the chime rings when the wind catches it, once or a few times
        for j in range(p.r.integers(1, 4)):
            p.put(at + j * p.r.uniform(0.25, 0.6), s.glass([93, 98, 93, 91][(k + j) % 4], 0.5 * 0.7 ** j, 3), 0.040, 0.55, 0.5)
    for k, at in enumerate(p.times(3, 15)):  # one long note, then a quick flourish
        f = [1760, 1865, 1568][k]
        song = sing([(0, f, 0), (0.25, f, 0.5), (0.95, f, 0.9), (1.0, f, 0), (1.05, f * 1.35, 0), (1.09, f * 1.5, 1),
                     (1.18, f * 1.2, 0.8), (1.22, f * 1.9, 0.9), (1.34, f * 1.6, 0.7), (1.5, f * 1.25, 0)], 1.55)
        p.put(at, song, 0.045, 0.8 - 0.6 * k, 0.6)
    for at in p.times(2, 25):  # a bamboo spout tipping over in the garden
        p.put(at, s.marimba(62, 0.8, 0.5), 0.10, -0.6, 0.6)
    return p, s.room("valley", 2.2, 3000, 0.05)


def cedar_roots():
    """Water finding its way down, roots easing, and earth breathing."""
    p = Place("ambient cedar", 67)
    p.air("hollow", 140, 750, 0.016, 0.35, 0.3)
    p.air("leaves", 1500, 6000, 0.006, 0.0, 0.3)
    notes = [62, 67, 69, 74, 79, 81, 86]
    for k, at in enumerate(p.times(44, 0.3)):
        f = s.hz(notes[p.r.integers(len(notes))]) * 2
        p.put(at, s.drip(f, p.r.uniform(0.3, 0.9), seed=k), 0.085, p.r.uniform(-0.9, 0.9), 1.0)
    trickle(p, 260, 700, 1700, 0.018, 0.7, 0.9)
    for k, at in enumerate(p.times(6, 7)):
        p.put(at, creak(p.r, p.r.uniform(230, 420), p.r.uniform(0.9, 1.8)), 0.030, p.r.uniform(-0.8, 0.8), 0.8)
    return p, s.room("hollow", 3.4, 2600, 0.03)


def fire_and_ice():
    """Lake ice singing as it tightens, thick lava turning over, and wind across a gap far above."""
    p = Place("ambient ice", 79)
    p.air("wind", 500, 1700, 0.012, 0.05, 0.4)
    p.air("glow", 70, 420, 0.014, 0.5, 0.1)
    for at in p.times(9, 4):  # high notes travel through ice faster than low ones, so a crack arrives as a falling chirp
        t = seconds(0.9)
        f = p.r.uniform(420, 700) * (1 + 5 * np.exp(-t / 0.035) + 0.5 * np.exp(-t / 0.2))
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / p.r.uniform(0.10, 0.22))
        p.put(at, s.fade(x, 0.002, 0.2), 0.040 * p.r.uniform(0.4, 1), p.r.uniform(-0.9, 0.9), 1.4)
    for k, at in enumerate(p.times(70)):
        f = p.r.uniform(150, 330)
        t = seconds(0.35)
        x = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.8 * (t / 0.35) ** 0.6)) / SR) * np.sin(np.pi * t / 0.35) * np.exp(-t / 0.09)
        p.put(at, x, 0.055 * p.r.uniform(0.3, 1), -0.35 + p.r.normal(0, 0.1), 0.25)
    for k, at in enumerate(p.times(12, 2)):
        p.put(at, s.glass([86, 91, 93, 98, 103][k % 5], 0.4, 4, seed=k), 0.022, p.r.uniform(-0.9, 0.9), 1.2)
    return p, s.room("ice", 5.0, 5200, 0.035)


def rose_city():
    """Desert wind sounding the carved halls like a flute, and fine sand slipping from a ledge."""
    p = Place("ambient rose", 71)
    p.air("wind", 300, 1300, 0.017, 0.1, 0.4)
    for k, midi in enumerate([50, 57, 62, 69]):  # each doorway answers the wind at its own note
        f0 = s.hz(midi)
        tone = s.looping_noise(p.n, f"door{k}", lambda f: np.exp(-((f - f0) / (f0 * 0.012)) ** 2) + 0.3 * np.exp(-((f - 2 * f0) / (f0 * 0.03)) ** 2))
        p.add(tone * p.swell(f"door{k}", 0) ** 2, 0, 0.011, -0.6 + 0.4 * k, 0.6)
    for at in p.times(7, 5):
        t = seconds(p.r.uniform(2.5, 4.5))
        sand = band(p.r.standard_normal(len(t)), 2600, 9000) * (0.5 + np.abs(band(p.r.standard_normal(len(t)), hi=60)) * 8)
        p.put(at, sand * np.sin(np.pi * t / t[-1]) ** 1.5, 0.018, p.r.uniform(-0.8, 0.8), 0.5)
    return p, s.room("hall", 3.6, 3400, 0.04)


def red_earth():
    """Crickets in the warm dark, dry seed pods stirring, and an owl a long way off."""
    p = Place("ambient red earth", 73)
    p.air("warm", 120, 600, 0.014, 0.4, 0.2)
    p.air("grass", 1800, 5500, 0.005, 0.0, 0.2)
    for k, (f, rate, pan, gain) in enumerate([(3150, 1.35, -0.75, 0.016), (3520, 1.1, 0.7, 0.013), (4180, 1.75, 0.2, 0.007)]):
        level = p.swell(f"cricket{k}", 0)
        at = 0.0
        while at < p.length - 0.6:
            t = seconds(0.022)
            pulse = np.sin(2 * np.pi * f * p.r.normal(1, 0.003) * t) * np.sin(np.pi * t / t[-1]) ** 2
            loud = level[int(at * SR)]
            if loud > 0.3:  # each one falls silent now and then
                for j in range(3 + k % 2):
                    p.put(at + j * 0.034, pulse, gain * loud * (0.7 + 0.15 * j), pan, 0.35)
            at += p.r.normal(1, 0.05) / rate
    for at in p.times(8, 4):
        for k in range(p.r.integers(5, 14)):
            p.put(at + p.r.exponential(0.25), s.shaker(p.r.uniform(0.2, 0.7), k), 0.022, 0.5, 0.4)
    for k, at in enumerate(p.times(3, 14)):
        f = s.hz(62)
        call = sing([(0, f * 0.96, 0), (0.12, f, 1), (0.32, f, 0), (0.62, f, 0), (0.72, f, 0.8), (0.86, f, 0),
                     (0.98, f, 0), (1.12, f * 1.02, 1), (1.6, f * 0.97, 0)], 1.65, (1, 0.10, 0.04))
        p.put(at, call, 0.020, [-0.7, -0.5, 0.8][k], 1.3)
    return p, s.room("red cave", 2.8, 3000, 0.03)


def edge_of_the_sea():
    """Swell breathing in and out of a cave, pebbles dragged back, drips, and a whale far out."""
    p = Place("ambient sea", 83)
    p.air("deep", 90, 500, 0.022, 0.4, 0.3)
    for at in p.times(11, 6.2):
        dur = p.r.uniform(6.5, 8.5)
        p.put(at, surf(p.r, dur, 110, 4200, 0.4), 0.26 * p.r.uniform(0.7, 1), send=0.5)
        for k in range(70):  # the pebbles roll as the water leaves
            x = s.modal([1, 1.6, 2.4], [1, 0.5, 0.3], [0.03, 0.02, 0.015], np.exp(p.r.uniform(np.log(1100), np.log(3600))), 0.06)
            p.put(at + dur * (0.5 + 0.4 * p.r.beta(2, 2.5)), s.fade(x, 0.001, 0.02), 0.012 * p.r.uniform(0.2, 1), p.r.uniform(-0.8, 0.8), 0.5)
    for k, at in enumerate(p.times(18, 0.8)):
        p.put(at, s.drip(s.hz([74, 79, 81, 86][k % 4]) * 2, p.r.uniform(0.3, 0.8), seed=k), 0.050, p.r.uniform(-0.9, 0.9), 1.3)
    for k, at in enumerate(p.times(2, 25)):
        f = s.hz([55, 50][k])
        call = sing([(0, f, 0), (0.7, f * 1.02, 0.8), (1.6, f * 1.5, 1), (2.6, f * 2, 0.5), (3.4, f * 1.8, 0)], 3.5, (1, 0.35, 0.15, 0.06))
        p.put(at, call, 0.022, [-0.4, 0.5][k], 2.0)
    return p, s.room("sea cave", 4.2, 4000, 0.035)


def seam():
    """A hall of gold, almost silent: metal warming under the lamp, and one deep note."""
    p = Place("ambient seam", 77)
    p.air("hall", 200, 900, 0.012, 0.4, 0.4)
    for k, midi in enumerate([50, 57, 62, 69, 74]):
        t = np.arange(p.n) / SR
        turns = round(s.hz(midi) * p.length)  # a whole number of cycles, so the note meets itself
        x = np.sin(2 * np.pi * turns * t / p.length) + 0.5 * np.sin(2 * np.pi * (turns + 23) * t / p.length)
        p.add(x * p.swell(f"note{k}", 0.1), 0, 0.012 / (1 + k / 3), -0.4 + 0.2 * k, 0.4)
    for k, at in enumerate(p.times(30, 0.6)):
        note = [86, 91, 93, 98, 103, 105][p.r.integers(6)]
        p.put(at, s.glass(note, p.r.uniform(0.2, 0.6), 4, seed=k), 0.028, p.r.uniform(-0.9, 0.9), 1.0)
    return p, s.room("ice", 5.0, 5200, 0.035)


PLACES = {
    "ambient_village": village,
    "ambient_layer1_cedar_roots": cedar_roots,
    "ambient_layer2_fire_and_ice": fire_and_ice,
    "ambient_layer3_rose_city": rose_city,
    "ambient_layer4_red_earth": red_earth,
    "ambient_layer5_edge_of_the_sea": edge_of_the_sea,
    "ambient_seam": seam,
}


def render(name):
    place, space = PLACES[name]()
    return place.mix(space, 60)
