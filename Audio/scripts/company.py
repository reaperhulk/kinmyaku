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
from ground import ring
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


# The kiln catches fire room by room, 2.5 seconds apart

HEARTHS = [[50, 55, 62], [46, 53, 58, 62], [48, 55, 63, 67], [50, 57, 62, 69, 74, 79]]


def hearth(r, k):
    """The fire takes in one room: a deep breath of air, logs that catch, and one more step of a climbing chord."""
    parts = [(0, layers(.12, (burst(r, 900, 3600, .006), .7), (thud(r, 140, .02), .5)), .6), (.04, swish(r, 1.2, 260 + 25 * k, 1200 + 260 * k, .28), .5), (.10, thud(r, 88 + 9 * k, .11), .4),
             (.18, crumbs(r, 1.7, 60, 900, 3800, .006, .5), .5), (.55, wood(r, 330 + 30 * k, .6), .3)]
    parts += [(.22 + .09 * j, s.marimba(n, .8), .62) for j, n in enumerate(HEARTHS[k])] + [(.22 + .09 * j, s.kalimba(n + 12, .5), .24) for j, n in enumerate(HEARTHS[k])] + [(.22, s.pot(.7, 92 + 10 * k), .22)]
    if k == 3:  # the chimney draws
        parts += [(.62, s.koto(n, 3, .75), .40) for n in (50, 62, 69, 74)] + [(.62, s.drum(60, .8, 1.8, .4, decay=1.2), .42)]
    return tune(3.4 if k == 3 else 2.7, parts, 1.6, .18)


for _k in range(4):
    once(f"kiln_hearth_{_k + 1}", -7)(lambda r, k=_k: hearth(r, k))


# The sea in Tovo's cave turns every twenty seconds, so it has no tune


def shells(r, start, dur, count):
    return [(start + float(at), ring(r, r.uniform(1500, 3400), [1, 1.9, 3.1], [.08, .05, .03], .16), r.uniform(.06, .16)) for at in np.sort(r.beta(2, 2.4, count) * dur)]


@once("tide_rises", -17)
def _(r):
    """The first wave of the flood pushes in and slaps the back wall."""
    wave = ambience.surf(r, 3.4, 120, 2300, .5)
    return wide(4.4, [(0, wave, .8), (1.7, thud(r, 130, .07), .4), (1.7, bubbles(r, 1.6, 50, 320, 1300, 0, .5), .5)] + shells(r, .5, 1.2, 8), 2.4, .24)


@once("tide_falls", -17)
def _(r):
    """The sea lets go of the cave with a long breath, and rolls the shells after it."""
    return wide(4.6, [(0, ambience.surf(r, 3.8, 130, 2500, .2), .8), (.4, bubbles(r, 2.6, 46, 380, 1500, 0, .6), .4)] + shells(r, .7, 2.6, 26), 2.4, .24)


# What he finds in his ten jars. Each thing makes its own small noise, and his music box says thank you

BOX = [(0, 79), (.14, 83), (.28, 86)]


def knocks(r, f, times, make=wood, gain=.7):
    return [(at, make(r, f * r.uniform(.96, 1.04)), gain * v) for at, v in times]


def jingles(r, f, at):
    """A small round bell with its clapper gone: the shell only ticks."""
    return [(at + .11 * k, ring(r, f, [1, 1.7, 2.6], [.025, .018, .01], .08), .5) for k in range(5)]


KEEPSAKES = {
    "sock": lambda r: [(0, cloth(r, 1.1), .9), (.2, cloth(r, 1.35, .06), .5)],
    "spoon": lambda r: [(0, take(r, "impactMining", 1.5, 200, 6000, .03), .5)] + knocks(r, 820, ((0, .8), (.17, 1))) + [(.34, thud(r, 180, .03), .8), (.34, wood(r, 700), .5), (.55, wood(r, 1040), .9)],
    "lid": lambda r: [(.30 * (1 - .8 ** k), ring(r, 1250 + 14 * k, [1, 2.32, 4.25], [.09, .05, .03], .16), .7 * .86 ** k) for k in range(12)],
    "acorn": lambda r: knocks(r, 1350, ((0, .9), (.13, .6), (.21, .4), (.26, .25))) + [(.42, cloth(r, 1.3, .05), .6), (.62, cloth(r, 1.2, .05), .5)],
    "bell": lambda r: jingles(r, 1700, 0) + jingles(r, 1760, .62),
    "smaller_jar": lambda r: [(0, ring(r, 980, [1, 2.32, 4.25], [.14, .08, .04], .3), .7), (.22, take(r, "impactWood_light", 1.35, 200, 7000, .06), .7)],
    "button": lambda r: [(0, ring(r, 2300, [1, 2.4, 4.1], [.02, .014, .01], .06), .8), (.09, ring(r, 2380, [1, 2.4, 4.1], [.02, .014, .01], .06), .5), (.15, ring(r, 2420, [1, 2.4, 4.1], [.02, .014, .01], .06), .3), (.32, cloth(r, 1.3, .06), .5)],
    "feather": lambda r: [(0, swish(r, .30, 700, 3200, .25), .5), (.32, swish(r, .45, 1600, 5200, .5), .3), (.80, beads(r, 3, .1), .5)],
    "other_sock": lambda r: [(0, cloth(r, 1.1), .9), (.24, cloth(r, 1.1), .9), (.42, cloth(r, 1.35, .06), .5)],
    "empty_jar": lambda r: [(0, ring(r, 560, [1, 2.32, 4.25], [.16, .09, .05], .35), .5), (.12, cloth(r, .9, .14), .7), (.42, ring(r, 520, [1, 2.32, 4.25], [.12, .07, .04], .3), .4), (.55, thud(r, 170, .04), .6), (.62, beads(r, 4, .3), .4)],
}


def keepsake(r, name):
    noise = [(at, x / np.abs(x).max(), gain) for at, x, gain in KEEPSAKES[name](r)]
    after = max(at for at, _, _ in noise) + (.9 if name == "empty_jar" else .24)  # he waits to be found
    return tune(after + 1.9, noise + [(after + at, s.glass(n, .7, seed="box"), .75) for at, n in BOX] + [(after + .28, s.harp(67, 2, .5), .45)], 1.3, .2)


for _name in KEEPSAKES:
    once(f"keepsake_{_name}", -11)(lambda r, name=_name: keepsake(r, name))
