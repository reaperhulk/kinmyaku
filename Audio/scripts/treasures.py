"""The new tools with their tricks, and the ten treasures that are kept for good.

A fuse here spits and a rocket whistles, but neither hisses, because a hiss means a steam vent.
"""
import numpy as np

import synth as s
from effects import _add, bubbles, burst, chips, crumbs, layers, put, thud, tune, wide
from ground import crack, sum_at, tear
from neighbours import chime, creak, metal, swish, wood
from props import flutter, once, shape, skin, steady
from recorded import debris, take
from synth import SR, band, seconds

# Paper umbrella


@once("umbrella_shut", -18)
def _(r): return sum_at([(0, swish(r, .16, 700, 3600, .4), .7), (.13, wood(r, 820, .5), .6), (.13, burst(r, 500, 3000, .02), .6)], .4)


@steady("umbrella_glide_loop", 4, -22)
def _(r, loop, n):
    """Air held under oiled paper, with the ribs ticking."""
    for k in range(9):
        loop.add(flutter(r, .5, 500, 2400, 15), (k * n / 9 + r.uniform(0, .2)) * SR, r.uniform(.25, .7))
    for k in range(7):
        loop.add(wood(r, r.uniform(900, 1150), .25), r.uniform(0, n) * SR, .35)
    return s.looping_noise(n * SR, "glide", shape(420, 1700)) * .10


# Blast crackers


def spit(r, dur, rate):
    """A burning fuse: dry little snaps, close together."""
    x = np.zeros(int((dur + .1) * SR))
    at = 0.0
    while at < dur:
        f = np.exp(r.uniform(np.log(1200), np.log(4200)))
        put(x, burst(r, f * .7, f * 1.4, r.uniform(.002, .007), .04), at, r.uniform(.15, 1) ** 2)
        at += r.exponential(1 / rate)
    return x


@once("cracker_lit", -13)
def _(r):
    """The match, the throw, and the whole fuse: 1.2 seconds, ever quicker. The blast covers the end."""
    fuse = sum_at([(0, spit(r, .45, 45), .7), (.4, spit(r, .45, 75), .85), (.8, spit(r, .4, 130), 1.0)], 1.25)
    return sum_at([(0, burst(r, 1500, 5500, .008), .8), (.02, swish(r, .25, 700, 2800, .15), .5), (.05, fuse, .9), (.12, swish(r, .22, 600, 2600, .4), .35)], 1.25)


@once("cracker_blast", -3, 3)
def _(r):
    """Red paper crackers, then the rock lets go. A festival bang rather than a bomb."""
    v = r.uniform(.94, 1.06)
    pops = [(at, layers(.14, (burst(r, 700, 6500, .009), 1.3), (thud(r, 210 * v, .02), .9)), g) for at, g in ((0, .7), (.055, .8), (.10, .9))]
    rock = layers(1.3, (take(r, "tnt_explode", 1.1 * v, 50, 3500, .16), 1.1), (thud(r, 74 * v, .12), .8), (take(r, "impactMining", .8 * v, 60, 4000, .16), 1.2), (take(r, "impactPlate_heavy", .8 * v, 120, 6000, .10), .9),
                  (debris(r, 1.1, 44, "default_gravel_dug", .4, 1.1, .04, .03, 250, 6000), 1.1))
    paper = crumbs(r, 1.0, 60, 3000, 8000, .006, .5)
    return tune(1.7, pops + [(.16, rock, 1.0), (.35, paper, .25)], 1.2, .12)


# Festival rocket


@once("rocket_start", -8)
def _(r):
    t = seconds(.9)
    p = 420 * 2 ** (1.7 * np.clip(t / .6, 0, 1) ** .7)
    whistle = np.sin(2 * np.pi * np.cumsum(p * (1 + .012 * np.sin(2 * np.pi * 31 * t))) / SR) * np.minimum(1, t / .05) * np.exp(-np.maximum(t - .5, 0) / .15)
    return s.fade(layers(.9, (thud(r, 120, .06), 1.1), (burst(r, 250, 2600, .05), 1.2), (spit(r, .7, 90), .5), (whistle, .28), (swish(r, .85, 300, 1900, .25), .6)), .002, .2)


@steady("rocket_loop", 2, -13)
def _(r, loop, n):
    """Sparks and a round, low rush. The flutter turns a whole number of times, so that it meets itself."""
    t = np.arange(n * SR) / SR
    for k in range(150):
        f = np.exp(r.uniform(np.log(1300), np.log(5200)))
        loop.add(burst(r, f * .7, f * 1.4, r.uniform(.002, .006), .04), r.uniform(0, n) * SR, .45 * r.uniform(.15, 1) ** 2)
    rush = s.looping_noise(n * SR, "rocket", shape(300, 1300)) * (1 + .35 * np.sin(2 * np.pi * 23 * t))
    return .16 * rush + .06 * np.sin(2 * np.pi * 1365 * t + .4 * np.sin(2 * np.pi * 31 * t))


@once("rocket_spent", -13)
def _(r):
    stars = [(.12 + .06 * k, s.glass(n, .5, 2), .22) for k, n in enumerate([98, 95, 91, 86, 83])]
    return tune(1.4, [(0, burst(r, 500, 3600, .03), .7), (0, thud(r, 180, .03), .5), (.05, crumbs(r, .8, 50, 2400, 8000, .006, .5), .5)] + stars, 1.4, .2)


@once("rocket_ready", -17)
def _(r): return tune(.7, [(0, wood(r, 700, .5), .5), (.06, s.glass(86, .5, 1.5), .35), (.14, s.glass(93, .5, 1.5), .35)], .8, .15)


# What the best tools can do


@once("pierce", -9, 3)
def _(r):
    """The point goes on into the tile behind."""
    return sum_at([(0, take(r, "impactMetal_light", 1.1, 500, 7000, .04), .5), (.035, take(r, "impactPlate_medium", 1.05, 140, 6000, .06), 1.0), (.035, take(r, "impactMining", 1.5, 80, 3500, .06), .7), (.05, debris(r, .3, 12, "default_gravel_dug", .6, 1.2, .03, .02, 400, 6500), .5)], .45)


@once("wide_blow", -6, 3)
def _(r):
    """One blow that takes three tiles: a single, broad crash, so that three small ones need not be piled up."""
    v = r.uniform(.94, 1.06)
    return sum_at([(0, metal(r, 1320 * v, .3), .16), (0, thud(r, 98 * v, .08), .4), (0, take(r, "impactMining", 1.0 * v, 55, 4500, .13), .8), (0, take(r, "impactPlate_heavy", .95 * v, 120, 6500, .09), 1.0), (.03, take(r, "impactPlate_medium", .9 * v, 150, 6000, .07), .7), (.055, take(r, "impactPlate_medium", 1.1 * v, 150, 6000, .06), .5), (.02, debris(r, .75, 34, "default_gravel_dug", .5, 1.2, .04, .03, 300, 6500), .8)], .9)


@once("wall_grip", -18, 2)
def _(r): return sum_at([(0, take(r, "impactMetal_light", 1.3, 700, 7000, .025), .4), (0, take(r, "footstep_concrete", 1.0, 200, 5000, .04), .8), (.02, debris(r, .2, 7, "default_gravel_dug", .8, 1.5, .02, .02, 600, 6500), .5)], .3)


@once("ground_dive", -15)
def _(r):
    t = seconds(.6)
    x = np.zeros_like(t)
    for k, f in enumerate(np.geomspace(2600, 500, 8)):
        x += band(r.standard_normal(len(t)), f * .75, f * 1.3) * np.exp(-((t - .06 - .055 * k) / .07) ** 2)
    return s.fade(x, .005, .1)


@once("ground_smash", -4, 2)
def _(r):
    return tune(1.3, [(0, layers(1.1, (thud(r, 70, .13), .6), (take(r, "impactPunch_heavy", .8, 50, 1500, .15), .7), (take(r, "impactPlate_medium", .8, 160, 6000, .10), 1.0), (take(r, "impactMining", .75, 50, 4000, .16), 1.3), (take(r, "impactPlate_heavy", .75, 100, 5000, .10), .9), (debris(r, .95, 38, "default_gravel_dug", .4, 1.0, .04, .03, 250, 5500), 1.0)), 1.0), (0, skin(r), .5)], .9, .10)


@once("gold_glints", -19, 3)
def _(r): return tune(1.2, [(.07 * k, s.glass(int(n), .45, 2), .4) for k, n in enumerate(r.choice([93, 98, 103, 105], 2, replace=False))], 1.4, .24)


@once("pack_swap", -14)
def _(r): return tune(.8, [(0, swish(r, .16, 600, 3000, .5), .5), (.12, chips(r, .1, 4, 1100, 2400, .03), .6), (.2, s.marimba(74, .6, .4), .5), (.28, s.glass(86, .6, 1.5), .4)], .6, .12)


# Treasures. Each is cracked when she finds it. Gold runs into the cracks for 1.2 seconds, and then it speaks.

RUN = [57, 62, 63, 67, 69, 70, 74, 75, 79, 81]


def mended(r):
    """The gold: many fine cracks closing, and a run of strings underneath."""
    t = seconds(1.35)
    light = band(r.standard_normal(len(t)), 5000, 11000) * np.sin(np.pi * t / 1.35) ** 2
    parts = [(0, light, .04)] + [(.06 + .108 * k, s.koto(n, 2.6, .42 + .03 * k, seed="fix"), .27) for k, n in enumerate(RUN)]
    parts += [(at, s.glass(int(n), .3, 1.2), .10) for at, n in zip(np.sort(r.uniform(.1, 1.15, 9)), r.choice([91, 93, 98, 99, 103], 9))]
    return parts + [(1.2, s.bowl(62, .8, 6), .36), (1.2, s.bowl(74, .6, 5), .20), (1.2, s.drum(66, .5, 1.3), .32)]


def say(play, notes, at=1.5, gap=.16, gain=.4):
    """`notes` are notes, or (note, extra wait after it)."""
    out = []
    for note in notes:
        note, wait = note if isinstance(note, tuple) else (note, 0)
        out.append((at, play(note), gain))
        at += gap + wait
    return out


koto = lambda n: s.koto(n, 3.5, .8)
glass = lambda n: s.glass(n, .75)
oud = lambda n: s.oud(n, 2.6, .8)
kalimba = lambda n: s.kalimba(n, .8)
harp = lambda n: s.harp(n, 4, .8)

TREASURES = {
    # He rocks, falls over, and is up again.
    "daruma": lambda r: [(1.5 + at, wood(r, f, v), .8 * v) for at, f, v in ((0, 330, .8), (.22, 350, .6), (.42, 340, .45), (.60, 360, .3))] + say(koto, [62, (57, .22), 62, 69, 74], 1.6, .17),
    "foxmask": lambda r: [(1.5 + .05 * k, metal(r, r.uniform(2100, 2900), .22), .12) for k in range(6)] + say(lambda n: s.flute(n, .34, .7, .35, -120, flick=200, seed=n), [74, 75, (74, .1), 70], 1.62, .24, .26) + say(koto, [62, 63, 62], 1.7, .3, .28),
    "sunstone": lambda r: say(glass, [74, 81, 86, 93, 98], 1.5, .12, .34) + [(1.6, s.pad(n, 2.6, seed="sun", attack=.8, release=1.3)[0], .16) for n in (62, 69, 74)],
    "hotspringstone": lambda r: [(1.5, bubbles(r, 2.0, 46, 380, 1300, 0, .5), .5)] + say(glass, [70, 74, (79, .2), 74], 1.6, .22, .3) + say(lambda n: s.marimba(n, .7), [58, 62], 1.6, .44, .4),
    "caravanknot": lambda r: [(1.5 + .26 * k, metal(r, 1500 + 160 * (k % 2), .35), .15) for k in range(7)] + say(oud, [62, 66, 67, (69, .15), 74], 1.55, .15, .5),
    "masonshammer": lambda r: [(at, layers(.3, (metal(r, 1500, .2), .5), (thud(r, 180, .03), .8), (chips(r, .12, 6, 1500, 3800, .04), .5)), .7) for at in (1.5, 1.86, 2.04)] + say(oud, [62, 69, (67, .12), 74], 2.1, .15, .5),
    "baobabgourd": lambda r: [(1.5, s.pot(.8, 96), .7), (1.8, s.pot(.6, 128), .6), (1.95, s.pot(.6, 128), .5)] + [(1.6 + .2 * k, s.shaker(.5, k), .25) for k in range(6)] + say(kalimba, [67, 70, 74, (70, .1), 79], 1.55, .15, .42),
    "everlastingwick": lambda r: [(1.45, swish(r, .5, 600, 2800, .12), .5)] + say(kalimba, [62, 69, 74], 1.6, .3, .36) + [(1.6, s.choir(n, 2.6, seed="wick"), .13) for n in (62, 69)] + say(glass, [86], 2.2, 0, .3),
    "stationwhistle": lambda r: [(1.55, whistled(), .30), (2.35, whistled(), .20)] + say(harp, [67, 74, 79], 2.5, .12, .36),
    # The last one: everybody's instrument, one after the other.
    "mendedcup": lambda r: say(koto, [74], 1.5) + say(lambda n: s.marimba(n, .8), [70], 1.7) + say(glass, [81], 1.9) + say(oud, [67], 2.1, 0, .55) + say(kalimba, [69], 2.3) + say(harp, [74], 2.5)
    + [(2.75, x, g) for x, g in ((s.koto(62, 4, .9), .4), (s.koto(74, 4, .9), .4), (s.harp(66, 4, .8), .32), (s.harp(81, 4, .8), .3), (s.bowl(74, .9, 6), .4), (s.drum(62, .8, 1.6), .45))] + chime([86, 90, 93, 98], 2.9, .12, .6, .2),
}


def whistled():
    """A station master's whistle: two reeds a third apart, with a pea rolling inside. Rounded off, so that it doesn't bite."""
    t = seconds(.7)
    trill = 1 + .02 * np.sign(np.sin(2 * np.pi * 27 * t))
    x = sum(np.sin(2 * np.pi * np.cumsum(f * trill) / SR) for f in (s.hz(93), s.hz(97)))
    env = np.minimum(1, t / .02) * np.clip((.62 - t) / .08, 0, 1) * (.75 + .25 * np.sin(2 * np.pi * 27 * t))
    return s.fade(x * env * .5, .004, .05)


for _k in TREASURES:
    _add(f"treasure_{_k}", lambda k=_k: wide(5.6 if k == "mendedcup" else 4.6, mended(s.rng(f"gold {k}")) + [(at - .25, x, g) for at, x, g in TREASURES[k](s.rng(f"treasure {k}"))], 2.6, .26), -5)


# What the treasures do later on, when nobody expects it. Short, because she is in the middle of something.


@once("daruma_rises", -6)
def _(r):
    """In place of `fainted`: she goes down, the daruma rocks, and they are both up again."""
    rock = [(.42 + at, wood(r, f, v), .8 * v) for at, f, v in ((0, 330, .9), (.24, 350, .7), (.45, 340, .55), (.63, 360, .4))]
    fall = [(0, take(r, "impactPunch_heavy", 1.0, 60, 1800, .10), 1.0), (.03, take(r, "dropLeather", 1.0, 200, 4000, .1), .5), (0, s.koto(69, 2, .7), .4), (.14, s.koto(62, 2, .7), .4)]
    return tune(2.8, fall + rock + [(1.15 + .09 * k, s.koto(n, 3.5, .7 + .03 * k), .4) for k, n in enumerate([57, 62, 69, 74, 79])] + [(1.55, s.bowl(74, .8, 5), .36), (1.55, s.drum(66, .6, 1.2), .4)] + chime([86, 93], 1.65, .12, .6, .2), 1.8, .24)


@once("sunstone_points", -17)
def _(r): return tune(1.8, [(0, s.glass(86, .5, 3), .4), (.16, s.glass(93, .55, 3), .4), (.32, s.glass(98, .4, 3), .24)], 2.0, .32)


@once("heart_returns", -13)
def _(r): return tune(1.5, [(0, s.marimba(62, .6), .5), (.2, s.marimba(62, .5), .4), (.42, s.kalimba(74, .7), .4), (.52, s.kalimba(79, .7), .4), (.42, bubbles(r, .7, 9, 500, 1200), .2), (.55, s.glass(91, .4), .16)], 1.3, .22)


@once("vein_falls", -8, 3)
def _(r):
    """The rest of a vein shakes loose at once."""
    rain = [(float(at), s.glass(int(n), .5, 1.2), .20) for at, n in zip(np.sort(r.beta(1.4, 2.4, 9)) * .8, r.choice([79, 81, 86, 91, 93], 9))]
    return tune(1.6, [(0, take(r, "impactPlate_medium", .95, 130, 6000, .08), .9), (0, take(r, "impactMining", 1.2, 70, 3500, .08), .7), (.03, debris(r, .95, 44, "default_gravel_dug", .6, 1.4, .035, .03, 400, 7500, .55), .9), (.05, debris(r, .8, 14, "impactGlass_light", 1.2, 2.4, .05, .03, 900, 9000), .35)] + rain, 1.0, .16)


@once("wick_glows", -12)
def _(r):
    """After `lamp_out`: a small flame that stays."""
    return tune(2.2, [(0, swish(r, .4, 500, 2400, .2), .5), (.12, s.kalimba(62, .6), .4), (.34, s.kalimba(69, .6), .4), (.12, s.choir(62, 1.8, seed="glow")[0], .14), (.5, s.glass(86, .4), .16)], 1.8, .28)


@once("station_whistle", -13)
def _(r):
    return tune(1.9, [(0, whistled(), .5), (.75, wood(r, 330), .6)] + [(.85 + .045 * k, metal(r, r.uniform(3000, 5000), .2), .2) for k in range(7)] + [(1.0, s.harp(67, 3, .7), .35), (1.1, s.harp(74, 3, .7), .35)], 1.0, .16)


@once("treasure_shelved", -12)
def _(r): return tune(1.5, [(0, wood(r, 420, .5), .4), (0, thud(r, 170, .03), .3), (.2, s.koto(69, 3, .6), .4), (.32, s.koto(74, 3, .65), .4), (.32, s.glass(93, .4), .18)], 1.4, .2)
