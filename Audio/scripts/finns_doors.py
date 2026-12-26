"""The last door in the mountain and the three behind it, which open because Finn says so, and the pebble that he keeps there."""
import numpy as np

import ambience
import synth as s
from ambience import Place, creak as groan
from company import beads, cloth
from districts import scattered
from effects import burst, layers, thud, tune, wide
from ground import ring
from neighbours import chime, creak, swish, wood
from props import once
from recorded import take
from synth import SR, seconds

ROLL = .5  # seconds that a door takes to roll up, as in FinnsDoors.swift
# The doors answer with his lullaby's first steps, one more each time, and the smallest one finishes them.
ANSWERS = [[79], [79, 83], [79, 83, 86, 91]]


@once("door_listens", -16, 2)
def _(r):
    """Somebody small has said something to a door. It thinks: a dry little creak that rises like a question."""
    f = r.uniform(520, 600)
    return tune(.8, [(0, wood(r, f * 1.6, .4), .5), (.05, creak(r, .14, f, 26), .6), (.26, creak(r, .2, f * 1.32, 30), .7)], .7, .12)


def rolls_up(r, k):
    """Slat after slat runs over the roller, fastest halfway, then the end of the blind claps home. Smaller doors are higher and lighter."""
    slats, f = (15, 12, 9)[k], (430, 600, 830)[k]
    # The door eases in and out, so the moments at which slats pass come from turning that curve round.
    t = np.linspace(0, 1, 400)
    parts = [(ROLL * float(np.interp((j + .5) / slats, t * t * (3 - 2 * t), t)), layers(.12, (wood(r, f * r.uniform(.94, 1.06) * (1 + .3 * j / slats), .5), .8), (burst(r, 900, 4500, .004), .35)), r.uniform(.75, 1.05)) for j in range(slats)]
    parts += [(0, wood(r, f * 1.5, .6), .6), (0, creak(r, .16, f * .8, 30), .4), (.02, swish(r, ROLL, 400, 2400, .5), .4)]
    parts += [(ROLL, layers(.3, (wood(r, f * .7), .9), (thud(r, 105 + 45 * k, .05), .9), (take(r, "impactWood_light", .9 + .2 * k, 150, 6000, .06), .6)), .6), (ROLL + .13, wood(r, f * .8, .5), .4), (ROLL + .21, wood(r, f * .84, .4), .2)]
    at = [(ROLL + .32 + .17 * j, n) for j, n in enumerate(ANSWERS[k])]
    parts += [(a, s.glass(n, .7, seed="box"), .5) for a, n in at] + [(a, s.kalimba(n - 12, .5), .22) for a, n in at]
    if k == 2:
        parts += [(at[-1][0], s.harp(n, 3, .5), .28) for n in (55, 62, 71)]
    return tune(2.2 + .17 * len(at), parts, 1.2, .18)


for _k in range(3):
    once(f"door_obeys_{_k + 1}", -8)(lambda r, k=_k: rolls_up(r, k))


@once("way_opens", -8)
def _(r):
    """In the great hall a wall turns to light in half a second, without a stone moving. It is a very big thing to do for somebody so small."""
    t = seconds(1.6)
    light = s.fade(s.band(r.standard_normal(len(t)), 500, 3800) * np.clip(t / ROLL, 0, 1) ** 2 * np.exp(-np.maximum(t - ROLL, 0) / .28), .02, .4)
    parts = [(0, light, .16), (0, thud(r, 120, .05), .25)] + [(.06 * k, s.harp(n, 3, .35 + .05 * k), .28) for k, n in enumerate((62, 67, 69, 74, 79, 81, 86))]
    parts += [(ROLL, s.bowl(62, .8, 6), .36), (ROLL, s.bowl(74, .6, 5), .22), (ROLL, s.drum(62, .6, 1.6, .3, decay=1.2), .4)]
    parts += [(.1, s.pad(n, 3.8, seed="finns way", attack=.5, release=2.2), .09) for n in (55, 62, 67, 71)] + [(ROLL, s.choir(n, 2.6, seed="finns way"), .07) for n in (62, 67)]
    parts += [(1.25 + at, s.glass(n, .7, seed="box"), .36) for at, n in ((0, 79), (.2, 83), (.4, 86), (.8, 91))]
    return wide(5.6, parts + chime([91, 95, 98], ROLL + .05, .1, .45, .14), 3.2, .28)


@once("pebble_given", -8)
def _(r):
    """He holds it out, and it is laid in her palm. His music box says it, her harp says it back, and they end together."""
    parts = [(0, ring(r, 1150, [1, 1.7, 2.9], [.03, .02, .012], .1), .5), (.05, cloth(r, 1.2, .08), .4), (.30, ring(r, 980, [1, 1.7, 2.9], [.035, .02, .012], .1), .7), (.30, thud(r, 210, .03), .35), (.42, beads(r, 3, .14), .3)]
    box, harp = [(.75, 83), (1.0, 86), (1.25, 83)], [(1.75, 71), (2.0, 74), (2.25, 79)]
    parts += [(at, s.glass(n, .65, seed="box"), .52) for at, n in box] + [(at, s.harp(n, 4, .6), .46) for at, n in harp]
    parts += [(2.95, s.harp(n, 5, .55), .34) for n in (55, 62, 67, 71)] + [(2.95, s.glass(91, .5, seed="box"), .40), (2.95, s.bowl(67, .4, 4), .16)]
    parts += [(1.6, s.pad(n, 2.6, seed="pebble", attack=1.0, release=1.5)[0], .06) for n in (62, 67, 71)]
    return tune(5.4, parts, 1.8, .24)


def finns_doors():
    """Low rooms that somebody small has filled: still, warm air, a paper star that stirs, blocks that settle, and a drop of gold far below."""
    p = Place("finns doors", 83)
    p.air("warm room", 180, 800, .020, .4, .2)
    p.air("under the doors", 500, 1700, .006, .05, .4)
    scattered(p, 9, 5, lambda k: swish(p.r, p.r.uniform(.25, .6), 1300, 4600, .4), .012, [.4, .5, -.6], .4)
    scattered(p, 7, 6, lambda k: wood(p.r, p.r.uniform(620, 1050), .5), .020, [-.7, -.3, .6], .4)
    scattered(p, 3, 18, lambda k: groan(p.r, p.r.uniform(300, 420), p.r.uniform(.5, .9)), .012, [-.5, .7, .1], .6)
    scattered(p, 5, 11, lambda k: s.bowl([67, 74, 62, 71, 79][k], .35, 7), .012, [.3, -.4, 0], 1.2)
    return p, ("finns doors", 1.2, 3000, .03)


ambience.PLACES["ambient_finns_doors"] = lambda: (lambda p, space: (p, s.room(*space)))(*finns_doors())


@once("pebble_handed", -12, 3)
def _(r):
    """Every few minutes there is another one: his beads, a small stone in her palm, and one note of his music box."""
    f = r.uniform(950, 1500)
    return tune(1.6, [(0, beads(r, 3, .12), .4), (.10, ring(r, f, [1, 1.7, 2.9], [.035, .02, .012], .1), .8), (.16, ring(r, f * 1.05, [1, 1.7, 2.9], [.025, .015, .01], .08), .3), (.20, cloth(r, 1.3, .05), .3),
                      (.42, s.glass(int(r.choice([79, 86, 91])), .5, seed="box"), .35)], 1.2, .2)
