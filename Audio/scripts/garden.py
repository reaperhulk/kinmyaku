"""The herb gardener's walled garden: bronze mirrors that hand daylight on, seeds that have waited for it, and an old almond tree."""
import numpy as np

import ambience
import music as m
import synth as s
from ambience import Place, trickle
from districts import dove, scattered
from effects import _add, burst, chips, crumbs, layers, put, thud, tune, wide
from ground import tear
from music import Part, held
from neighbours import chime, creak, metal, swish
from pieces import PIECES, line, low
from props import flutter, once, steady
from recorded import debris, take
from synth import SR, seconds

# Mirrors, seeds and the tree


def bronze(r, f, long=1.0, vel=1.0):
    """A small cast mirror. The two halves of its ring are a hair apart, so it shimmers."""
    x = s.modal([1, 1.004, 2.31, 2.33, 4.1, 6.2], [1, .8, .55, .4, .22, .12], np.array([.9, .8, .42, .38, .16, .07]) * long, f, 1.5 * long, r, .003)
    return s.fade(x, .0006, .3 * long) * vel


@once("mirror_turns", -10, 3)
def _(r):
    """The pick taps the rim, the mirror swings round on its dry pin, clicks home, and the light is off to the next one."""
    f = r.uniform(840, 900)
    parts = [(0, take(r, "impactMetal_light", .9, 700, 8000, .02), .32), (0, bronze(r, f, .8), .50), (.05, creak(r, .32, r.uniform(620, 700), 44), .40), (.05, swish(r, .36, 700, 3200, .6), .34)]
    parts += [(.40, metal(r, 1900, .05), .40), (.40, thud(r, 260, .02), .4), (.42, s.glass(86, .6, 2), .34), (.49, s.glass(93, .6, 2), .36)]
    return tune(.98, parts, .5, .12)


def roots(r, dur, count):
    """Something slow and strong under the floor: fibres stretch, and slabs grate and settle."""
    t = seconds(dur)
    grind = s.band(r.standard_normal(len(t)), 160, 1100) * np.clip(.35 + s.band(r.standard_normal(len(t)), hi=22) * 14, 0, 1.6) * np.sin(np.pi * t / dur) ** .8
    out = s.fade(.5 * grind, .02, .15)
    for at in np.sort(r.uniform(.08, .82, count)) * dur:
        put(out, take(r, "impactMining", r.uniform(.55, .8), 70, 2600, .06), at, r.uniform(.3, .6))
    put(out, tear(r, dur * .7, 500, 3000, 34), dur * .1, .35)
    return out


def unfolding(r, dur, count, low_=900, high=4200):
    """Leaves opening, each with a small soft push."""
    out = np.zeros(int((dur + .3) * SR))
    for at in np.sort(r.beta(1.6, 1.8, count)) * dur:
        f = np.exp(r.uniform(np.log(low_), np.log(high)))
        put(out, swish(r, r.uniform(.05, .16), f * .7, f * 1.5, .25), at, r.uniform(.25, 1))
    return out


@once("seed_blooms", -9, 3)
def _(r):
    """The husk cracks, leaves unfold one after another, and below them the roots push two slabs apart."""
    turn = int(r.integers(3))
    notes = [[62, 67, 70, 74, 79], [63, 67, 70, 75, 79], [62, 66, 69, 74, 78]][turn]
    parts = [(0, take(r, "impactWood_light", 2.0, 900, 9000, .015), .7), (.05, chips(r, .12, 5, 1800, 4200, .012), .35), (.12, unfolding(r, 1.0, 26), .7),
             (.62, roots(r, 1.15, 5), .75), (1.62, thud(r, 105, .07), .7), (1.62, take(r, "impactPlate_heavy", .75, 120, 2600, .06), .35), (1.5, debris(r, .5, 12, "default_gravel_dig", .7, 1.3, .03, .02, 300, 5000), .3)]
    parts += [(.2 + .13 * k, s.harp(n, 3, .55 + .05 * k), .34) for k, n in enumerate(notes)] + [(.2 + .13 * 4, s.glass(notes[-1] + 12, .5, 3), .18)]
    return tune(2.7, parts, 1.4, .18)


def wings(r):
    """Two doves clap up out of the branches and away."""
    out = np.zeros((2, int(1.7 * SR)))
    for bird, side in ((0, -.6), (.17, .3)):
        for k in range(11):
            x = swish(r, .055, 500, 3000, .25) + .5 * np.pad(burst(r, 700, 2400, .006, .05), (0, 400))[:int(.055 * SR)]
            pan = np.clip(side + .07 * k, -1, 1)
            for c, g in enumerate((1 - pan, 1 + pan)):
                put(out[c], x, bird + .105 * k, .5 * g * .86 ** k)
    return out


def garden_blooms(r):
    """Roots run under the whole garden, every leaf opens, and at 1.9 seconds the almond tree is in flower."""
    top = 1.9
    parts = [(0, take(r, "impactWood_light", 1.4, 400, 8000, .03), .4), (0, thud(r, 120, .05), .35), (.05, roots(r, 1.9, 9), .7), (.2, unfolding(r, 1.9, 90), .6), (.9, creak(r, .8, 330, 18), .22)]
    parts += [(.25 + .118 * k, s.harp(n, 4, .5 + .025 * k), .30) for k, n in enumerate([50, 54, 57, 62, 66, 69, 74, 75, 78, 81, 82, 86, 87, 90])]
    parts += [(.4, s.pad(n, 5.6, seed="almond", attack=1.4, release=2.6), .10) for n in (55, 62, 67, 71)] + [(top, s.choir(n, 2.8, seed="almond"), .10) for n in (55, 62, 71)]
    parts += [(top + .02 * k, s.koto(n, 4.5, .8), .34) for k, n in enumerate([43, 55, 62, 67, 71, 74, 79])] + [(top, s.drum(62, .7, 1.8, .3, decay=1.2), .42), (top, s.bowl(67, .7, 6), .30)]
    parts += [(top, flutter(r, 1.9, 1600, 6000, 22), .16), (top + .25, wings(r), .30)] + [(top + .45 + at, s.flute(n, d, .75, breath=.35), .10) for at, d, n in ((0, .3, 74), (.32, .3, 76), (.64, 1.7, 79))]
    return wide(6.2, parts + chime([95, 98, 103, 98, 91], top + .2, .17, .5, .15), 2.6, .24)


_add("garden_blooms", lambda: garden_blooms(s.rng("garden blooms")), -5)


@steady("almond_bees_loop", 9, -24)
def _(r, loop, n):
    """Bees in the open blossom: near, far, landing and off again."""
    for k in range(18):
        dur = r.uniform(.7, 2.4)
        t = seconds(dur)
        f = r.uniform(205, 262) * (1 + .03 * np.sin(2 * np.pi * r.uniform(1, 2.4) * t + k) + .07 * np.exp(-t / .1))
        phase = 2 * np.pi * np.cumsum(f) / SR
        buzz = sum(np.sin(h * phase) / h ** .7 for h in range(1, 12)) * np.sin(np.pi * t / dur) ** 1.4
        loop.add(s.band(buzz, 180, 2600), (k + r.uniform(0, .8)) * n / 18 * SR, r.uniform(.15, .8))
    for _ in range(16):
        loop.add(swish(r, r.uniform(.1, .3), 1100, 4200, .3), r.uniform(0, n) * SR, r.uniform(.1, .4))


# Air


def walled_garden():
    """High walls keep the desert out: doves on a ledge, a thread of water in a stone channel, dry leaves, and bronze that ticks in the sun."""
    p = Place("walled garden", 82)
    p.air("over the wall", 300, 1500, .012, .1, .3)
    trickle(p, 1000, 620, 2100, .018, .55, .7)
    for at in p.times(24, 1.5):
        p.put(at, unfolding(p.r, p.r.uniform(.4, 1.3), p.r.integers(4, 14), 1200, 4600), .020 * p.r.uniform(.3, 1), p.r.uniform(-.9, .9), .4)
    scattered(p, 6, 9, lambda k: dove(p.r), .034, [-.7, .5, -.3], 1.0)
    scattered(p, 7, 7, lambda k: bronze(p.r, s.hz([81, 86, 79, 91, 86, 81, 93][k]), 1.3), .013, [-.6, -.1, .4, .8], 1.3)
    return p, ("walled garden", 2.1, 3200, .03)


ambience.PLACES["ambient_walled_garden"] = lambda: (lambda p, space: (p, s.room(*space)))(*walled_garden())

# Music, 64 beats

GARDENER = line(["62 67 69 70:3 69 67", "70 69 67 63:3 -:2", "63 67 69 72:3 70 69", "70 69 67 66:2 62:3",
                 "70 74 75 74:3 72 70", "75 74 72 70:3 67:2", "72 75 74 72 70 69 67:2", "69 70 69 66:2 69 62:2"])
SHADE = line(["-:8", "-:6 70 72", "75:3 74 72:4", "-:8", "-:6 74 77", "79:3 77 75 74 72:2", "75:3 74 72 70 67:2", "69:4 66 67 69:2"])


def garden_music():
    """An unhurried tune on the oud. After every line a spark of light jumps from mirror to mirror, and the harp opens under it leaf by leaf."""
    p = Part("walled garden", 64, [m.G, m.E, m.C, m.D, m.B, m.E, m.C, m.D])
    p.pads(.022, octave=-12, send=.5, notes=slice(1, 3), rolloff=1.7, attack=2.6, release=3)
    for i, (root, chord) in enumerate(p.chords):
        at, awake = i * 8, i >= 4
        third = [54 if root == 38 and n == 0 else c for n, c in enumerate(chord)]
        if root == 38:
            p.at(at - .4, s.pad(66, held(8) + 2, seed="bright third"), .026, send=.6, loose=0)
        for beat, vel in ((0, .7), (3, .45), (6, .5)):  # three, three and two
            p.at(at + beat, s.oud(low(root) + (12 if beat == 6 and root < 45 else 0), 3.2, vel, "bass"), .30, -.05, .2)
            p.at(at + beat, s.drum(84, vel * .8, .9, .35, .25, .6), .24, .05, .3)
        for beat, vel in [(1.5, .3), (4.5, .4), (7, .45)] + ([(2, .3), (5, .35), (7.5, .3)] if awake else []):
            p.at(at + beat, s.tek(vel, seed=int(beat * 2) % 5), .15, .25, .4)
        leaves = [third[0], third[1], third[2], third[3], third[2] + 12, third[3], third[2], third[1]]
        for k in range(16 if awake else 8):
            p.at(at + (k / 2 if awake else k), s.harp(leaves[k % 8] + (12 if k >= 8 else 0), 4, .42 - .08 * (k % 2)), .19, .45 - .04 * k, .45)
        spark = [third[1] + 12, third[2] + 12, third[3] + 12, third[1] + 24, third[2] + 24, third[3] + 24]
        for k, note in enumerate(spark):
            p.at(at + 5.5 + k * .25, s.glass(note, .34 + .05 * k), .072, (-1) ** i * (-.85 + .34 * k), .9, loose=.004)
    for beat, beats, note in GARDENER:
        p.at(beat, s.oud(note, min(3.2, held(beats) + 1.5), .62 + .14 * (beats >= 2), slide=-60 if beats >= 3 else 0), .46, -.25, .3)
        if beats >= 2:
            for k in range(1, int(beats * 2)):
                p.at(beat + k / 2, s.valiha(note, 1.6, .28, k), .12, .1, .4)
    for beat, beats, note in SHADE:
        p.at(beat, s.flute(note, held(beats) + .1, .72, breath=.48, scoop=-100, vibrato=20, reed=.1), .062, .35, .75, loose=.02)
    return p, s.room("walled garden", 2.3, 3800, .03)


PIECES["music_walled_garden"] = (garden_music, -21.0)
