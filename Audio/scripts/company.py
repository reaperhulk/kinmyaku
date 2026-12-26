"""Finn on her back, the wall that hid him, the wind above the clouds, and the small sounds of the places beside the mountain.

Finn never has a voice. He is heard in what he touches: cloth, his toy block, a string of wooden beads and his music box.
"""
import numpy as np

import ambience
import synth as s
from ambience import Place
from districts import scattered
from effects import bubbles, burst, chips, crumbs, layers, put, thud, tune, wide
from neighbours import swish, wood
from props import once, shape, steady
from recorded import debris, take
from synth import SR, seconds

# Finn


def cloth(r, ratio=1.0, decay=.12):
    """A fold of heavy cotton pulled over something."""
    return layers(.45, (take(r, "cloth", ratio, 250, 6500, decay), 1.0), (take(r, "handleSmallLeather", ratio * .9, 200, 3000, decay), .35))


def beads(r, count, dur):
    """The wooden beads that hang from his carrying cloth."""
    x = np.zeros(int((dur + .12) * SR))
    for _ in range(count):
        at = dur * r.beta(1, 2.2)
        put(x, s.fade(s.modal([1, 2.3, 3.9], [1, .4, .2], [.035, .02, .012], r.uniform(950, 1500), .09, r, .02), .0006, .02), at, r.uniform(.25, .8) * (1 - .6 * at / dur))
    return x


@once("finn_climbs", -12)
def _(r):
    """Two small feet find their hold, the cloth is drawn round him and tied, and his block bumps her basket."""
    parts = [(0, cloth(r, .95), .7), (.16, take(r, "footstep_carpet", 1.25, 180, 3500, .06), .6), (.42, take(r, "footstep_carpet", 1.35, 180, 3500, .06), .7),
             (.50, cloth(r, 1.1), .6), (.82, cloth(r, .85, .16), .9), (.98, thud(r, 190, .03), .35), (1.0, beads(r, 6, .25), .4),
             (1.16, take(r, "impactWood_light", 1.35, 200, 7000, .06), .5)]
    return tune(2.3, parts + [(1.2 + .12 * k, s.kalimba(n, .5), .20) for k, n in enumerate((67, 71, 74))], .8, .10)


@once("finn_bounces", -21, 3)
def _(r):
    """She lands, and he does a moment later."""
    return layers(.42, (np.concatenate([np.zeros(int(.03 * SR)), beads(r, 5, .22)]), .9), (take(r, "cloth", 1.2, 300, 5000, .05), .35))


@once("finn_hides", -19, 2)
def _(r):
    """Under the cloth in no time, or out again."""
    return layers(.34, (cloth(r, r.uniform(1.2, 1.35), .08), 1.0), (beads(r, 2, .1), .3))


@once("finn_dozes", -20)
def _(r):
    """The last three notes of his music box, each slower than the one before."""
    notes = [(0, 83, .5), (.62, 81, .42), (1.5, 79, .36)]
    return tune(4.2, [(at, s.glass(n, v, seed="box"), .5) for at, n, v in notes] + [(at, s.marimba(n - 12, v * .5), .25) for at, n, v in notes], 1.6, .26)


# His wall


@once("wall_cracks", -7, 2)
def _(r):
    """A blow from the other side: a crack runs through the clay and the first pieces drop."""
    parts = [(0, take(r, "impactMining", .8, 60, 4500, .12), 1.0), (0, take(r, "impactPlate_heavy", .7, 120, 3500, .07), .6), (0, thud(r, 92, .07), .8),
             (.03, chips(r, .3, 22, 600, 2800, .02), .5), (.06, debris(r, .75, 16, "default_gravel_dig", .45, 1.0, .05, .03, 180, 5000), .8)]
    return tune(1.2, parts, .9, .10)


@once("wall_falls", -4)
def _(r):
    """A wall as wide as a room comes down: it leans, the big pieces land one after another, and the dust settles."""
    t = seconds(2.2)
    dust = s.fade(s.band(r.standard_normal(len(t)), 250, 1500) * np.clip(t / .3, 0, 1) * np.exp(-np.maximum(t - .3, 0) / .45), .01, .4)
    parts = [(0, take(r, "tnt_explode", .75, 45, 1600, .28), .9), (0, thud(r, 66, .16), .8), (0, dust, .22)]
    for at, force in zip((0, .07, .16, .24, .36, .47, .66, .90), (1, .8, .95, .7, .85, .6, .5, .35)):
        parts += [(at, take(r, "impactMining", r.uniform(.6, .9), 60, 4000, .13), force), (at, take(r, "impactPlate_heavy", r.uniform(.6, .85), 120, 3500, .08), .5 * force)]
    parts += [(.02, debris(r, 2.0, 70, "default_gravel_dug", .4, 1.1, .05, .03, 180, 5500), .9), (.1, crumbs(r, 1.8, 70, 900, 4500, .005, .5), .3)]
    return wide(2.9, parts, 1.3, .16)


# Above the clouds


def high_sky():
    """Nothing up here but wind: a broad stream, a thinner one over it, and light on ice, far away."""
    p = Place("high sky", 71)
    p.air("stream", 160, 900, .060, .35)
    p.air("breath", 700, 2600, .020, .05, .3)
    scattered(p, 9, 5, lambda k: s.glass([86, 93, 98, 91, 81][k % 5], .35, 4), .016, [-.7, .6, -.2, .4], 1.8)
    scattered(p, 3, 18, lambda k: s.bowl([62, 69, 57][k], .35, 9), .016, [.3, -.4], 1.8)
    return p, ("high sky", 3.4, 3600, .04)


ambience.PLACES["ambient_high_sky"] = lambda: (lambda p, space: (p, s.room(*space)))(*high_sky())

# The places beside the mountain


@steady("stone_light_loop", 6, -26)
def _(r, loop, n):
    """One small oil flame behind stone. It flutters and never hisses."""
    for _ in range(26):
        loop.add(swish(r, r.uniform(.12, .35), 300, 1500, .3), r.uniform(0, n) * SR, r.uniform(.2, .8))
    for _ in range(9):
        loop.add(burst(r, 900, 3200, .004, .05), r.uniform(0, n) * SR, r.uniform(.2, .6))
    return s.looping_noise(n * SR, "oil light", shape(260, 900)) * .03


@once("basin_opens", -10, 2)
def _(r):
    """The clay is out, and the water behind it goes: a gulp, a rush, and drips after."""
    t = seconds(1.9)
    rush = s.fade(s.band(r.standard_normal(len(t)), 280, 1700) * np.clip(t / .12, 0, 1) * np.exp(-np.maximum(t - .25, 0) / .4), .01, .4)
    gulps = [(at, s.drip(f, .9, seed=int(f)), .7) for at, f in ((.02, 250), (.13, 310), (.27, 280))]
    return tune(2.3, gulps + [(0, take(r, "default_gravel_dig", .8, 200, 4000, .05), .7), (0, thud(r, 170, .03), .6), (0, rush, .5), (.08, bubbles(r, 1.6, 90, 300, 1300, 0, .4), .8), (.1, debris(r, .5, 8, "default_gravel_dig", .7, 1.2, .03, .03, 300, 4000), .3)], .9, .14)


@once("monkeys_bathe", -21, 3)
def _(r):
    """Somebody warm and contented moves an arm: the water folds over, and drops run off the fur."""
    parts = [(0, swish(r, .7, 300, 1500, .35), .35), (.05, bubbles(r, .8, 14, 320, 900), .7)]
    parts += [(.75 + .13 * k + r.uniform(0, .07), s.drip(r.uniform(700, 1500), r.uniform(.3, .7), seed=k), .5 * .85 ** k) for k in range(r.integers(3, 7))]
    return tune(2.0, parts, 1.0, .16)


@steady("kiln_fire_loop", 7, -18)
def _(r, loop, n):
    """A deep fire drawn up the hill through brick: a slow roar under small knocks of wood."""
    for _ in range(60):
        loop.add(burst(r, r.uniform(500, 900), r.uniform(1800, 3800), r.uniform(.003, .010), .07), r.uniform(0, n) * SR, r.uniform(.1, 1) ** 2 * 1.2)
    for _ in range(7):
        loop.add(wood(r, r.uniform(260, 420), .5), r.uniform(0, n) * SR, r.uniform(.15, .35))
    slow = s.looping_noise(n * SR, "draught", lambda f: (f > 0) * (f < 3))
    return s.looping_noise(n * SR, "kiln fire", shape(170, 750)) * (1 + .4 * np.clip(slow, -2, 2)) * .11
