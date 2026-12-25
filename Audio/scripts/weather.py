"""The village's air at other hours and in other weather, and single moments such as thunder.

The evening is `ambient_village`, in ambience.py. These stand in for it, one at a time. The sea far below is in all
of them, so that it is always the same place.
"""
import numpy as np

import ambience
import synth as s
from ambience import Place, sing, surf, trickle
from effects import _add, burst, chips, crumbs, layers, put, thud, tune, wide
from ground import crunch, sum_at, tear, tiles
from neighbours import swish
from synth import SR, band, seconds

VALLEY = ("valley", 2.2, 3000, 0.05)


def sea(p, count, gain, high=2600):
    for at in p.times(count, 6):
        p.put(at, surf(p.r, p.r.uniform(6.5, 9), 90, high), gain, send=0.4)


def chimes(p, count, gain=0.034):
    for k, at in enumerate(p.times(count, 5)):
        for j in range(p.r.integers(1, 4)):
            p.put(at + j * p.r.uniform(0.25, 0.6), s.glass([93, 98, 91, 93][(k + j) % 4], 0.5 * 0.7 ** j, 3), gain, 0.55, 0.5)


def warbler(f):
    """The Japanese bush warbler: one long note, then a quick flourish."""
    return sing([(0, f, 0), (0.25, f, 0.5), (0.95, f, 0.9), (1.0, f, 0), (1.05, f * 1.35, 0), (1.09, f * 1.5, 1),
                 (1.18, f * 1.2, 0.8), (1.22, f * 1.9, 0.9), (1.34, f * 1.6, 0.7), (1.5, f * 1.25, 0)], 1.55)


def chirp(r, f):
    """One word of a sparrow."""
    bend = r.uniform(0.7, 1.35)
    return sing([(0, f, 0), (0.012, f * 1.15, 1), (0.05, f * bend, 0.8), (0.085, f * bend * 0.9, 0)], 0.09, (1, 0.2, 0.05))


def sparrows(p, visits, gain, pan):
    for at in p.times(visits, 3):
        side = pan + p.r.normal(0, 0.25)
        for _ in range(p.r.integers(3, 10)):
            p.put(at, chirp(p.r, p.r.uniform(3300, 4700)), gain * p.r.uniform(0.4, 1), np.clip(side, -1, 1), 0.4)
            at += p.r.uniform(0.11, 0.42)


def white_eye(r):
    """A small green bird that comes for the blossom: a quick, thin, tumbling song."""
    points, at = [(0, 4000, 0)], 0.02
    for _ in range(r.integers(9, 16)):
        a, b = r.uniform(3400, 5600, 2)
        points += [(at, a, 0), (at + 0.02, a, 0.8), (at + 0.07, b, 0.7), (at + 0.085, b, 0)]
        at += r.uniform(0.09, 0.15)
    return sing(points, at + 0.05, (1, 0.1))


def kite(r):
    """A black kite wheeling over the bay: one high call that falls away in a shiver."""
    f = r.uniform(2500, 2800)
    points = [(0, f * 0.85, 0), (0.12, f, 1), (0.6, f * 0.97, 0.9)]
    for k in range(9):
        a = 0.68 + 0.11 * k
        points += [(a, f * (0.93 - 0.022 * k), 0.75 - 0.06 * k), (a + 0.055, f * (0.80 - 0.022 * k), 0.35 - 0.03 * k)]
    return sing(points + [(1.75, f * 0.6, 0)], 1.8, (1, 0.14, 0.04))


def evening_cicada(r, f):
    """The cicada of late summer evenings: a run of clear, glassy pulses that quickens and sinks."""
    n = r.integers(16, 24)
    out = np.zeros(int(4.2 * SR))
    at = 0.0
    for k in range(n):
        t = seconds(0.11)
        x = np.sin(2 * np.pi * np.cumsum(f * (1 - 0.006 * k) * (1 + 0.05 * np.exp(-t / 0.02))) / SR) * np.sin(np.pi * np.clip(t / 0.11, 0, 1)) ** 1.2
        x *= 0.75 + 0.25 * np.sin(2 * np.pi * 95 * t)
        put(out, x, at, np.sin(np.pi * (k + 1) / (n + 1)) ** 0.7)
        at += 0.17 - 0.004 * k
    return out


def bell_cricket(r, f):
    """The bell cricket, kept in little cages for its voice: a clear ring that shivers."""
    dur = r.uniform(1.2, 1.9)
    t = seconds(dur)
    beat = 0.5 + 0.5 * np.sin(2 * np.pi * 13.5 * t)
    return np.sin(2 * np.pi * f * t) * beat ** 1.5 * np.sin(np.pi * t / dur) ** 0.8


def frog(r):
    """A small tree frog, rattling in its throat."""
    f, n = r.uniform(900, 1250), r.integers(5, 9)
    out = np.zeros(int(0.5 * SR))
    for k in range(n):
        put(out, s.modal([1, 1.98, 3.1], [1, 0.5, 0.2], [0.035, 0.025, 0.015], f * (1 + 0.015 * k), 0.05, r, 0.01), 0.045 * k, np.sin(np.pi * (k + 1) / (n + 1)))
    return out


def deer(r):
    """A stag calling across an autumn valley: a thin, lonely note that climbs and falls."""
    f = r.uniform(640, 720)
    return sing([(0, f, 0), (0.25, f * 1.25, 0.6), (0.9, f * 1.9, 1), (1.6, f * 1.75, 0.8), (2.1, f * 1.1, 0.3), (2.4, f * 0.9, 0)], 2.45, (1, 0.35, 0.18, 0.07))


def dawn():
    """First light: the village's birds waking one after another, a slow sea, and the temple bell once."""
    p = Place("village dawn", 76)
    p.air("wind", 250, 1700, 0.013, 0.3)
    sea(p, 8, 0.17, 2200)
    trickle(p, 700, 500, 1900, 0.024, -0.45)
    sparrows(p, 11, 0.050, 0.3)
    for k, at in enumerate(p.times(5, 9)):
        p.put(at, warbler([1760, 1568, 1865, 1760, 1397][k]), 0.050, [0.8, -0.7, 0.2, -0.3, 0.6][k], 0.8)
    for at in p.times(6, 5):
        p.put(at, white_eye(p.r), 0.018, p.r.uniform(-0.9, 0.9), 0.8)
    p.put(p.r.uniform(20, 50), s.bowl(50, 0.8, 9) + 0.5 * s.bowl(62, 0.8, 9), 0.030, -0.5, 1.2)
    return p, VALLEY


def day():
    """A bright day: sparrows on the roofs, a kite over the bay, a warm breeze and a bee passing."""
    p = Place("village day", 81)
    p.air("wind", 300, 2600, 0.022, 0.2)
    sea(p, 9, 0.18)
    trickle(p, 800, 500, 1900, 0.024, -0.45)
    sparrows(p, 12, 0.042, 0.5)
    chimes(p, 6)
    for k, at in enumerate(p.times(4, 14)):
        p.put(at, kite(p.r), 0.024, [-0.6, 0.1, 0.7, -0.2][k], 1.6)
    for k, at in enumerate(p.times(2, 22)):  # it goes by from one side to the other
        t = seconds(3.4)
        f = 196 * (1 + 0.03 * np.sin(2 * np.pi * 1.7 * t) + 0.02 * np.sin(2 * np.pi * 4.1 * t))
        phase = 2 * np.pi * np.cumsum(f) / SR
        buzz = sum(np.sin(n * phase) / n ** 0.8 for n in range(1, 9)) * np.exp(-((t - 1.7) / 0.7) ** 2)
        side = np.clip((t - 1.7) / 1.4, -1, 1) * (1 if k else -1)
        p.add(s.fade(buzz, 0.05, 0.05) * np.stack([np.cos((side + 1) * np.pi / 4), np.sin((side + 1) * np.pi / 4)]), at * SR, 0.010, send=0.1)
    return p, VALLEY


def dusk():
    """Sunset at the end of summer: evening cicadas answering each other across the valley, and crickets starting."""
    p = Place("village dusk", 78)
    p.air("wind", 250, 1800, 0.016, 0.25)
    sea(p, 8, 0.19)
    trickle(p, 800, 500, 1900, 0.026, -0.45)
    for k, at in enumerate(p.times(11, 4.2)):
        near = k % 3 == 0
        p.put(at, evening_cicada(p.r, p.r.uniform(3300, 3800)), 0.020 if near else 0.010, p.r.uniform(-0.9, 0.9), 0.6 if near else 1.8)
    for k, at in enumerate(p.times(9, 4)):
        p.put(at, bell_cricket(p.r, 4150), 0.009, 0.75, 0.4)
    chimes(p, 5)
    p.put(p.r.uniform(15, 60), s.bowl(50, 0.8, 9) + 0.4 * s.bowl(57, 0.8, 9), 0.034, 0.4, 1.4)
    return p, VALLEY


def night():
    """Deep night: bell crickets in the grass, a few small frogs by the spring, and an owl."""
    p = Place("village night", 83)
    p.air("wind", 200, 1200, 0.012, 0.3)
    sea(p, 8, 0.17, 1900)
    trickle(p, 900, 480, 1700, 0.028, -0.45)
    for f, pan, gain, count in [(4050, -0.8, 0.013, 19), (4320, 0.7, 0.012, 17), (3860, 0.1, 0.006, 15)]:
        for at in p.times(count, 2):
            p.put(at, bell_cricket(p.r, f * p.r.normal(1, 0.002)), gain * p.r.uniform(0.6, 1), pan, 0.4)
    for at in p.times(9, 4):
        for j in range(p.r.integers(1, 4)):
            p.put(at + 0.62 * j, frog(p.r), 0.022, -0.5 + p.r.normal(0, 0.1), 0.5)
    for k, at in enumerate(p.times(3, 18)):
        f = s.hz(62)
        call = sing([(0, f, 0), (0.10, f, 1), (0.35, f * 0.98, 0), (0.75, f, 0), (0.85, f, 0.9), (1.25, f * 0.96, 0)], 1.3, (1, 0.12, 0.05))
        p.put(at, call, 0.030, [0.8, -0.8, 0.6][k], 1.8)
    return p, VALLEY


def rain():
    """Steady rain: a soft roar on the grass, drops on roof tiles, and gutters dripping into tubs."""
    p = Place("village rain", 77)
    p.air("rain", 900, 6500, 0.050, 0.62)
    p.air("roof", 350, 1500, 0.026, 0.55)
    sea(p, 6, 0.12, 1500)
    for _ in range(2600):
        f = np.exp(p.r.uniform(np.log(1500), np.log(6500)))
        p.put(p.r.uniform(0, p.length), burst(p.r, f * 0.7, f * 1.4, 0.003, 0.02), 0.095 * p.r.uniform(0.2, 1), p.r.uniform(-1, 1), 0.2)
    for pan, f, rate in [(-0.7, 720, 0.83), (0.6, 940, 1.27), (0.2, 560, 2.1)]:  # three eaves, each at its own pace
        at = p.r.uniform(0, 1)
        while at < p.length - 0.3:
            p.put(at, s.drip(f * p.r.normal(1, 0.03), p.r.uniform(0.4, 0.9), seed=int(at * 100)), 0.120, pan, 0.4)
            at += p.r.normal(rate, rate * 0.07)
    trickle(p, 1100, 420, 1500, 0.026, -0.4)
    return p, VALLEY


def snow():
    """Falling snow swallows nearly everything: a hushed wind, a muffled sea and a chime that hardly moves."""
    p = Place("village snow", 82)
    p.air("wind", 180, 800, 0.022, 0.25)
    p.air("flakes", 2500, 7000, 0.0045, 0.4, 0.05)
    sea(p, 6, 0.12, 800)
    trickle(p, 900, 420, 1300, 0.030, -0.45, 0.2)  # the hot spring never freezes
    for k, at in enumerate(p.times(4, 12)):
        p.put(at, s.glass([93, 98, 86, 91][k], 0.35, 4), 0.034, 0.5, 0.6)
    for at in p.times(3, 14):  # a bough bends and lets go of its load
        p.put(at, thud(p.r, 90, 0.05) * 0.8, 0.05, -0.7, 0.3)
        p.put(at, crunch(p.r, 0.3, 80, 400, 2200), 0.035, -0.7, 0.3)
    return p, ("snowy valley", 1.1, 1500, 0.03)


def blossom():
    """Spring under the cherry trees: white-eyes in the branches, a warbler and a soft, uneven breeze."""
    p = Place("village blossom", 79)
    p.air("wind", 350, 3200, 0.024, 0.08)
    p.air("petals", 2500, 7500, 0.005, 0.0)
    sea(p, 8, 0.15)
    trickle(p, 800, 500, 1900, 0.024, -0.45)
    for at in p.times(12, 3):
        p.put(at, white_eye(p.r), 0.024, p.r.uniform(-0.9, 0.9), 0.6)
    for k, at in enumerate(p.times(4, 14)):
        p.put(at, warbler([1760, 1865, 1568, 1760][k]), 0.050, [0.8, 0.2, -0.6, 0.5][k], 0.7)
    sparrows(p, 5, 0.034, 0.4)
    chimes(p, 8)
    return p, VALLEY


def autumn():
    """Dry maple leaves running along the street, late crickets and a stag calling far up the valley."""
    p = Place("village autumn", 80)
    p.air("wind", 280, 2300, 0.024, 0.08)
    sea(p, 8, 0.17)
    trickle(p, 700, 500, 1900, 0.022, -0.45)
    for at in p.times(9, 4):  # a gust picks some up, and they skitter past
        side, way = p.r.uniform(-0.9, 0.9), p.r.choice([-1, 1])
        for k in range(p.r.integers(14, 40)):
            f = np.exp(p.r.uniform(np.log(2200), np.log(6500)))
            wait = p.r.beta(2, 2.5) * 2.6
            p.put(at + wait, burst(p.r, f * 0.7, f * 1.4, 0.004, 0.03), 0.045 * p.r.uniform(0.2, 1), np.clip(side + way * wait * 0.4, -1, 1), 0.3)
    for at in p.times(15, 2.5):
        p.put(at, bell_cricket(p.r, 3900), 0.009, 0.7, 0.4)
    for k, at in enumerate(p.times(3, 20)):
        p.put(at, deer(p.r), 0.018, [-0.6, 0.5, -0.2][k], 2.2)
    chimes(p, 5)
    return p, VALLEY


for _make in (dawn, day, dusk, night, rain, snow, blossom, autumn):
    ambience.PLACES[f"ambient_village_{_make.__name__}"] = lambda make=_make: (lambda p, space: (p, s.room(*space)))(*make())


# Moments. The far ones are quiet, because they come without the player doing anything.


def thunder(r, near):
    """Thunder over the sea. It never cracks like rock, and it stays higher than the earthquake in the story."""
    dur = 5.5 if near else 6.5
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = []
    claps = [(0.0 if near else 0.5, 1.0)] + [(r.uniform(0.3, 3.2), r.uniform(0.3, 0.8)) for _ in range(9)]
    for c in range(2):
        x = np.zeros(n)
        for at, level in claps:
            u = np.maximum(t - at - 0.02 * c * r.uniform(-1, 1), 0)
            body = band(r.standard_normal(n), 60, 420 if near else 260)
            x += body / body.std() * level * np.minimum(1, u / (0.02 if near else 0.3)) * np.exp(-u / (0.55 if near else 0.9))
        roll = band(r.standard_normal(n), 250, 1100)
        x += roll / roll.std() * (0.55 if near else 0.28) * np.minimum(1, t / (0.01 if near else 0.6)) * np.exp(-t / (0.7 if near else 1.6))
        if near:
            rip = band(r.standard_normal(n), 900, 5000)
            x += rip / rip.std() * 0.5 * np.minimum(1, t / 0.004) * np.exp(-t / 0.16)
        out.append(s.fade(x, 0.002, 1.8))
    return np.stack(out)


def snow_slides(r):
    """A roof letting go of its snow: a long hush, then a soft, heavy flop."""
    slide = swish(r, 0.9, 350, 2600, 0.8) + 0.6 * swish(r, 0.9, 1500, 6000, 0.85)
    flop = layers(0.6, (thud(r, 88, 0.07), 1.2), (thud(r, 175, 0.05), 0.8), (burst(r, 200, 1300, 0.08), 1.6), (crunch(r, 0.4, 160, 400, 3000), 0.8))
    return sum_at([(0, slide, 1.2), (0.85, flop, 1.0)], 1.7)


def gust(r):
    t = seconds(2.6)
    x = np.zeros_like(t)
    for k, f in enumerate((320, 560, 980, 1700, 2900)):
        x += band(r.standard_normal(len(t)), f * 0.7, f * 1.4) * np.exp(-((t - 1.0 - 0.09 * k) / 0.5) ** 2) / (1 + 0.4 * k)
    return s.fade(x, 0.3, 0.6)


def falling_star(r):
    t = seconds(1.6)
    hush = band(r.standard_normal(len(t)), 5000, 12000) * np.exp(-((t - 0.45) / 0.3) ** 2)
    notes = [(0.055 * k, s.glass(n, 0.7 - 0.05 * k), 0.26) for k, n in enumerate([105, 103, 98, 93, 91, 86, 81, 79])]
    return wide(2.8, notes + [(0, hush, 0.12)], 3.2, 0.36)


def rainbow(r):
    """Seven notes, one for each colour, opening over the bay."""
    notes = [(0.13 * k, s.harp(n, 4, 0.55 + 0.03 * k), 0.34) for k, n in enumerate([62, 67, 69, 74, 79, 81, 86])]
    notes += [(0.13 * k + 0.06, s.glass(n + 12, 0.45), 0.16) for k, n in enumerate([62, 67, 69, 74, 79, 81, 86])]
    return wide(4.6, notes + [(0.2, s.pad(n, 4.0, seed="rainbow", attack=1.2, release=1.8), 0.07) for n in (62, 69, 74)], 3.0)


def lamps_lit(r):
    """The street's lamps catching one after another at nightfall."""
    parts = []
    for k, n in enumerate([74, 79, 81, 86, 91]):
        at = 0.26 * k
        parts += [(at, swish(r, 0.22, 700, 3200, 0.15), 0.35), (at + 0.05, s.glass(n, 0.5), 0.26), (at + 0.05, s.koto(n - 12, 2.5, 0.45), 0.24)]
    return wide(3.2, parts, 2.0)


def icicle(r):
    """An icicle lets go of the eave and rings on the step."""
    return sum_at([(0, chips(r, 0.02, 2, 2600, 4200, 0.05), 0.5), (0.42, tiles(r, 0.35, 22, 2400, 6500, 1.2), 0.8), (0.42, burst(r, 1800, 7000, 0.006), 0.5)], 1.0)


def leaves(r):
    """A drift of leaves kicked up."""
    return sum_at([(0, tear(r, 0.4, 1600, 6500, 80), 0.8), (0, crumbs(r, 0.6, 70, 1800, 7000, 0.005, 0.45), 0.8), (0, swish(r, 0.6, 700, 3500, 0.25), 0.4)], 0.8)


def temple_bell():
    return wide(6.5, [(0, s.bowl(50, 0.9, 9), 0.6), (0, s.bowl(57, 0.6, 7), 0.22), (0, s.bowl(62, 0.7, 8), 0.3), (0, s.drum(80, 0.5, 0.8, 0.1), 0.3)], 3.4)


for _i in (1, 2, 3):
    _add(f"thunder_far_{_i}", lambda i=_i: thunder(s.rng(f"far thunder {i}"), False), -16)
    _add(f"wind_gust_{_i}", lambda i=_i: gust(s.rng(f"gust {i}")), -20)
for _i in (1, 2):
    _add(f"thunder_near_{_i}", lambda i=_i: thunder(s.rng(f"near thunder {i}"), True), -9)
    _add(f"snow_slides_{_i}", lambda i=_i: snow_slides(s.rng(f"roof {i}")), -14)
    _add(f"icicle_falls_{_i}", lambda i=_i: icicle(s.rng(f"icicle {i}")), -18)
    _add(f"leaves_kicked_{_i}", lambda i=_i: leaves(s.rng(f"leaves {i}")), -17)
_add("falling_star", lambda: falling_star(s.rng("star")), -14)
_add("rainbow", lambda: rainbow(s.rng("rainbow")), -12)
_add("lamps_lit", lambda: lamps_lit(s.rng("lamps")), -11)
_add("temple_bell", temple_bell, -14)
