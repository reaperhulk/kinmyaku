"""The villagers at their trades: one stroke each, to play in time with the movement. Dry and quiet, two takes of each."""
import numpy as np

import synth as s
from effects import _add, bubbles, burst, chips, crumbs, layers, thud
from ground import sum_at, tear
from impacts import coins
from neighbours import creak, metal, pour, swish, voice, wood
from props import flutter, skin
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
# The people who stand in the street all day. Each stroke is shorter than one round of the movement.
WORK |= {
    "shopkeeper": lambda r: [(.42 * k, scrub(r, .4, 1500, 5200, 0, .5), .5 - .05 * (k % 2)) for k in range(4)] + [(1.3, s.glass(91, .3, .5), .06)],
    "oldminer": lambda r: [(0, swish(r, .28, 1100, 4200, .75), .35), (.24, bubbles(r, .2, 5, 700, 1500), .3), (.75, metal(r, 1500, .08), .10), (1.15, voice(45, 1.1, [4, 3, 0], "aaa", .92, .55, .3, f"tea {r.integers(99)}", [.3, 1, .1]), .42)],
    "oilgirl": lambda r: [(at, layers(.12, (metal(r, 1700, .035, dur=.08), .6), (burst(r, 900, 3800, .004), .6)), .7) for at in (0, .34)] + [(.62 + .4 * k, s.drip(r.uniform(900, 1250), .7, seed=int(r.integers(999))), .35) for k in range(3)] + [(1.9, creak(r, .5, 760, 22), .16)],
    "whittler": lambda r: [(0, scrub(r, .55, 1500, 6200, 60, .7), .7), (.5, tear(r, .16, 2200, 7000, 90), .5)],
    "kendamaboy": lambda r: [(0, swish(r, .3, 700, 2600, .5), .22), (.44, wood(r, 820, .9), 1.0), (.53, wood(r, 900, .4), .5)],
    # With one of the two she sings to the baby. The other is only the blanket, or the street would hear the song all day.
    "mother": (lambda r: [(0, flutter(r, 1.7, 1300, 5200, 22), .4), (1.6, voice(76, .55, [0, 5, 3], "uoa", 1.45, .16, .1, "coo", [.4, 1, .3]), .5), (2.3, voice(79, .35, [0, 3], "ou", 1.45, .16, .1, "coo again", [.5, .8]), .35)],
               lambda r: [(0, flutter(r, 1.7, 1300, 5200, 22), .4), (1.9, swish(r, .5, 600, 2600, .5), .2)]),
    "noodlecook": lambda r: [(0, bubbles(r, 1.7, 46, 320, 950, 0, .7), .8), (.35, scrub(r, .7, 350, 1700, 0, .5), .4), (1.25, metal(r, 1240, .2), .16), (1.3, wood(r, 620, .5), .4)],
    "bubblegirl": lambda r: [(0, scrub(r, .95, 700, 2400, 0, .45), .35)] + [(at, s.drip(r.uniform(1900, 2900), .6, seed=int(r.integers(999))), .32) for at in np.sort(r.uniform(1.2, 2.9, 5))],
    "painter": lambda r: [(0, scrub(r, .6, 900, 3400, 0, .3), .6), (.72, scrub(r, .32, 1100, 3900, 0, .3), .45), (1.35, scrub(r, .8, 800, 3000, 0, .6), .55)],
    "teaseller": lambda r: [(0, pour(r, 2.0, 700, 1900), .7), (2.25, s.glass(96, .45, 1.0), .16), (2.55, s.glass(98, .3, .8), .09)],
    "florist": lambda r: [(0, tear(r, .5, 1500, 5600, 70), .5), (.5, flutter(r, .7, 1400, 6200, 13), .5), (1.6, layers(.12, (metal(r, 3100, .03, dur=.07), .5), (burst(r, 1800, 7000, .004), .8)), .7), (1.68, crumbs(r, .15, 6, 1500, 4500, .006), .4)],
    "umbrellamaker": lambda r: [(0, creak(r, .8, 980, 34), .28), (.1, tear(r, .7, 1300, 4600, 60), .3)] + [(1.1 + .13 * k, wood(r, 1250 + 35 * k, .4), .5) for k in range(8)] + [(2.3, flutter(r, .2, 700, 3600, 30), .4)],
}
LENGTH = {"shopkeeper": 1.9, "oldminer": 2.6, "oilgirl": 2.6, "whittler": .9, "mother": 2.8, "noodlecook": 2.0, "bubblegirl": 3.1, "painter": 2.3, "teaseller": 3.2, "florist": 2.0, "umbrellamaker": 2.7,
          "pagoda": 2.2, "herbgarden": 1.4, "glassworks": 1.6, "pottery": 1.3, "festivalhall": 1.0, "forge": .8, "bathhouse": 1.0, "boathouse": .8, "shrine": .9}

def make(maker, take):
    """Most people do the same thing twice, a little differently. A pair has one for each take."""
    return maker[take - 1] if isinstance(maker, tuple) else maker

for _k in WORK:
    for _i in (1, 2):
        _add(f"work_{_k}_{_i}", lambda k=_k, i=_i: sum_at(make(WORK[k], i)(s.rng(f"work {k} {i}")), LENGTH.get(k, .7)),
             -15 if _k in ("festivalhall", "forge", "windmill", "workshop") else -18)
