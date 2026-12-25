"""The villagers at their trades: one stroke each, to play in time with the movement. Dry and quiet, two takes of each."""
import numpy as np

import synth as s
from effects import _add, bubbles, burst, chips, coins, crumbs, layers, thud
from ground import sum_at, tear
from neighbours import creak, metal, pour, swish, wood
from props import skin
from synth import seconds


def scrub(r, dur, lo, hi, rate=0, peak=0.5):
    """Something drawn along something else. With a rate, it chatters."""
    x = swish(r, dur, lo, hi, peak)
    return x * (1 + 0.6 * np.sin(2 * np.pi * rate * seconds(dur)[:len(x)])) if rate else x


WORK = {
    "lanterns": lambda r: [(0, swish(r, .35, 600, 3000, .15), .6), (.12, s.glass(86, .4, .8), .12)],
    "workshop": lambda r: [(0, wood(r, 540 * r.uniform(.95, 1.05)), .9), (.004, metal(r, 2100, .06), .25)],
    "lift": lambda r: [(.14 * k, wood(r, 900 + 80 * (k % 2), .5), .5) for k in range(4)] + [(0, creak(r, .6, 460), .3)],
    "teahouse": lambda r: [(0, wood(r, 760, .5), .5), (.05, metal(r, 2300, .12), .14), (.14, s.glass(98, .3, .4), .10)],
    "bathhouse": lambda r: [(0, bubbles(r, .9, 18, 350, 900, .02), .6), (0, scrub(r, .8, 400, 2200, 0, .4), .5)],
    "forge": lambda r: [(0, metal(r, 1080 * r.uniform(.98, 1.02), .6), .6), (0, thud(r, 170, .03), .8), (.02, crumbs(r, .3, 14, 3000, 8000, .004), .35)],
    "stampoffice": lambda r: [(0, layers(.25, (thud(r, 165, .035), 1.0), (burst(r, 700, 3000, .012), .6)), 1.0), (.16, scrub(r, .12, 1800, 6000), .25)],
    "assayoffice": lambda r: [(0, coins(r)[:int(.3 * s.SR)] * np.linspace(1, 0, int(.3 * s.SR)), .5), (.2, metal(r, 1650, .5), .25)],
    "storehouse": lambda r: [(0, scrub(r, .4, 400, 2600, 0, .3), .5), (.36, layers(.4, (thud(r, 110, .06), 1.1), (burst(r, 200, 1500, .04), 1.0)), 1.0)],
    "carpenter": lambda r: [(0, scrub(r, .5, 1100, 5600, 46, .6), .9)],
    "toolmaker": lambda r: [(0, scrub(r, .6, 2600, 8500, 21, .5), .7), (.05, metal(r, 2380, .5), .08)],
    "herbgarden": lambda r: [(0, scrub(r, 1.2, 1500, 6500, 0, .4), .3), (.1, bubbles(r, 1.1, 34, 900, 2600, .02, .5), .5)],
    "observatory": lambda r: [(0, creak(r, .5, 520, 26), .5)] + [(.12 * k, metal(r, 2100, .05), .3) for k in range(5)],
    "glassworks": lambda r: [(0, scrub(r, 1.3, 350, 1700, 0, .5), .8), (.9, s.glass(91, .4, .8), .12)],
    "pottery": lambda r: [(0, scrub(r, 1.2, 250, 1000, 5, .5), .9)],
    "windmill": lambda r: [(0, wood(r, 320), 1.0), (0, thud(r, 130, .04), .6), (.03, crumbs(r, .25, 24, 1500, 5000, .004), .4)],
    "fishmarket": lambda r: [(0, bubbles(r, .5, 10, 800, 2000, .02), .5), (0, layers(.2, (thud(r, 210, .02), .8), (burst(r, 700, 3500, .02), .8)), .7)],
    "boathouse": lambda r: [(0, scrub(r, .7, 900, 4200, 0, .5), .8), (.3, creak(r, .3, 300, 20), .25)],
    "pagoda": lambda r: [(0, wood(r, 980), .5), (0, s.bowl(74, .5, 2.4), .5)],
    "festivalhall": lambda r: [(0, s.drum(68 * r.uniform(.98, 1.02), .9, 1.0, .55, decay=.7), .45), (0, skin(r), .8), (0, wood(r, 700, .4), .3)],
    "shrine": lambda r: [(0, scrub(r, .8, 1500, 6500, 0, .35), .9), (.1, tear(r, .5, 2500, 8000, 90), .4)],
}
LENGTH = {"pagoda": 2.2, "herbgarden": 1.4, "glassworks": 1.6, "pottery": 1.3, "festivalhall": 1.0, "forge": .8, "bathhouse": 1.0, "boathouse": .8, "shrine": .9}

for _k in WORK:
    for _i in (1, 2):
        _add(f"work_{_k}_{_i}", lambda k=_k, i=_i: sum_at(WORK[k](s.rng(f"work {k} {i}")), LENGTH.get(k, .7)),
             -15 if _k in ("festivalhall", "forge", "windmill", "workshop") else -18)
