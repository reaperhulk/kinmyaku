"""What she hears most: the pickaxe in every kind of ground, her feet, jumps, landings, coins and taps in menus.

Each blow has three layers. A sharp edge from a recording says what the pickaxe is made of and how hard the ground is.
Under it a body gives it weight, high enough to be heard from a phone. Then loose pieces fall, bounce and come to rest.
What rings (ice, tiles, opal, gold) keeps a soft note of its own from `ground.ring`, so that every place stays itself.
"""
import numpy as np

import synth as s
from effects import _add, bubbles, put
from ground import crack, ring, sum_at, tear
from recorded import debris, glue, loudest, take
from synth import SR, band, seconds

TAKES = 5
STEP_TAKES = 6


def weight(r, f, decay, gain=1.0):
    """The push behind a blow. It falls in pitch as it dies, and never settles on a note."""
    t = seconds(decay * 6)
    p = f * (0.75 + 1.1 * np.exp(-t / 0.009)) * (1 + 0.03 * np.cumsum(r.standard_normal(len(t))) / SR ** 0.5)
    x = np.sin(2 * np.pi * np.cumsum(p) / SR) * np.exp(-t / decay)
    x += 0.35 * band(r.standard_normal(len(t)), f * 0.7, f * 2.6) * np.exp(-t / (decay * 0.8))
    return s.fade(gain * x, 0.0006, decay)


# Hits: (when, layer, gain). They last at most 0.3 seconds, because they repeat five times a second.

def earth(r, v, dull, dust, stones):
    """Soft ground: a blade going in, and crumbs."""
    return [(0, take(r, "impactPunch_medium", 1.25 * v, hi=1800, decay=.05), .75), (0, take(r, "default_gravel_dig", .62 * v, 180, dull, .035), .85),
            (0, weight(r, 165 * v, .028), .45), (.012, take(r, "default_sand_footstep", .8 * v, 300, dust, .05), .4),
            (0, debris(r, .2, stones, "default_gravel_dug", .45, .9, .03, .025, 250, 4200), .42)]


def rock(r, v, hard, bright, stones):
    """Hard ground: steel on stone, and chips. `hard` is the pitch of the stone."""
    return [(0, take(r, "impactPlate_light", 1.15 * hard * v, 260, bright, .045), .85), (0, take(r, "default_dug_metal", 1.2 * hard * v, 1600, 7500, .018), .34),
            (0, take(r, "impactMining", 2.1 * v, 160, 3500, .05), .5), (0, weight(r, 190 * v, .024), .4), (0, take(r, "default_gravel_dig", .95 * hard * v, 500, bright, .03), .55),
            (0, debris(r, .22, stones, "default_gravel_dug", .6 * hard, 1.25 * hard, .028, .03, 500, 7000), .36)]


HITS = {
    "soil": lambda r, v: earth(r, v, 2600, 2600, 7),
    "clay": lambda r, v: [(0, take(r, "impactPunch_medium", .95 * v, hi=1500, decay=.06), .9), (0, take(r, "footstep_carpet", .85 * v, 150, 2200, .05), .6), (0, weight(r, 150 * v, .032), .5),
                          (.01, take(r, "cloth", .8 * v, 300, 1500, .05), .3), (0, debris(r, .16, 3, "default_gravel_dug", .4, .6, .035, .04, 200, 1800), .25)],
    "stone": lambda r, v: rock(r, v, 1.0, 6000, 6),
    "hardrock": lambda r, v: rock(r, v, 1.3, 7500, 6) + [(0, ring(r, 2350 * v, [1, 1.504, 2.737], [.09, .06, .03], .2, .015), .10)],
    "denserock": lambda r, v: rock(r, .92 * v, .8, 4200, 4) + [(0, take(r, "impactPlate_heavy", 1.3 * v, 180, 3000, .06), .5)],
    "ancientrock": lambda r, v: rock(r, .9 * v, .9, 6500, 4) + [(0, ring(r, 880 * v, [1, 1.503, 2.01, 3.02, 4.17], [.22, .18, .13, .08, .05], .29, .006), .30)],
    "sand": lambda r, v: [(0, take(r, "default_sand_footstep", 1.05 * v, 400, 7000, .07), .9), (0, take(r, "impactPunch_medium", 1.2 * v, hi=1200, decay=.035), .55),
                          (.01, take(r, "footstep_snow", 1.5 * v, 500, 6000, .06), .4)],
    "snow": lambda r, v: [(0, take(r, "footstep_snow", 1.15 * v, 200, 5200, .08), .9), (0, take(r, "default_snow_footstep", 1.3 * v, 300, 6000, .1), .55), (0, take(r, "impactPunch_medium", 1.1 * v, hi=1000, decay=.04), .55)],
    "ice": lambda r, v: [(0, take(r, "impactGlass_medium", 1.1 * v, 300, 8000, .04), .7), (0, take(r, "default_dug_metal", 1.35 * v, 2000, 8000, .014), .3), (0, take(r, "impactPlate_light", 1.4 * v, 300, 6000, .035), .55),
                         (0, weight(r, 200 * v, .02), .35), (0, crack(r, 620 * v, .2), .12), (0, ring(r, 1900 * v, [1, 1.62, 2.71, 4.3], [.12, .09, .05, .03], .24), .08),
                         (0, debris(r, .22, 6, "impactGlass_light", 1.3, 2.4, .035, .03, 1200, 9000), .32)],
    "basalt": lambda r, v: rock(r, v, 1.1, 5500, 5) + [(0, take(r, "impactPlate_medium", 1.35 * v, 220, 5000, .05), .5)],
    "ember": lambda r, v: rock(r, v, 1.0, 5500, 4) + [(.01, take(r, "default_dig_snappy", 1.1 * v, 900, 7000, .1), .32)],
    "sandstone": lambda r, v: rock(r, .95 * v, .85, 4200, 3) + [(.004, take(r, "default_sand_footstep", 1.1 * v, 600, 6500, .07), .55)],
    "tile": lambda r, v: [(0, take(r, "impactPlate_light", 1.5 * v, 350, 7000, .035), .8), (0, take(r, "chips-stack", .55 * v, 900, 8000, .03), .4), (0, take(r, "impactPunch_medium", 1.3 * v, hi=1200, decay=.035), .45),
                          (0, ring(r, 1650 * v, [1, 2.32, 4.25], [.07, .04, .02], .18), .12), (0, debris(r, .22, 6, "chips-", .45, .8, .03, .03, 900, 7000), .32)],
    "redearth": lambda r, v: earth(r, .92 * v, 2200, 2000, 9),
    "opal": lambda r, v: rock(r, v, 1.15, 6500, 4) + [(0, ring(r, 1480 * v, [1, 1.5, 2.25, 3.01], [.12, .09, .06, .04], .24), .08), (.015, s.glass([98, 103, 105][r.integers(3)], .5, .2), .07)],
    "limestone": lambda r, v: rock(r, v, .95, 5000, 8) + [(.005, take(r, "default_sand_footstep", 1.3 * v, 800, 7000, .04), .25)],
    "moss": lambda r, v: [(0, take(r, "footstep_grass", .8 * v, 120, 2400, .05), .8), (0, take(r, "impactPunch_medium", .95 * v, hi=1300, decay=.05), .7), (0, weight(r, 140 * v, .03), .4), (.012, take(r, "default_dig_snappy", .75 * v, 700, 4500, .06), .35)],
    "ash": lambda r, v: [(0, take(r, "default_snow_footstep", 1.0 * v, 200, 4500, .09), .7), (0, take(r, "default_sand_footstep", 1.2 * v, 600, 6000, .05), .45), (0, take(r, "impactPunch_medium", 1.0 * v, hi=900, decay=.04), .6)],
    "gravel": lambda r, v: [(0, take(r, "default_gravel_dig", .85 * v, 200, 7000, .07), .95), (0, take(r, "impactPunch_medium", 1.2 * v, hi=1200, decay=.04), .5), (0, debris(r, .24, 14, "default_gravel_dug", .6, 1.2, .03, .02, 400, 7000), .6)],
    "brick": lambda r, v: rock(r, .9 * v, .78, 3600, 5) + [(0, take(r, "footstep_concrete", .8 * v, 200, 3000, .04), .5), (.006, take(r, "default_sand_footstep", 1.0 * v, 600, 5000, .05), .3)],
    "wood": lambda r, v: [(0, take(r, "default_dig_choppy", .95 * v, 150, 7000, .08), .95), (0, take(r, "impactPlank_medium", 1.4 * v, 150, 4000, .06), .5), (0, weight(r, 170 * v, .022), .3), (.012, tear(r, .08, 1200, 4200), .12)],
    "gold": lambda r, v: [(0, take(r, "impactPlate_light", 1.15 * v, 260, 6000, .04), .7), (0, take(r, "impactMetal_light", 1.0 * v, 400, 7000, .05), .4), (0, weight(r, 185 * v, .024), .4),
                          (0, ring(r, 1175 * v, [1, 1.5, 2.0, 3.0, 4.1], [.24, .19, .15, .09, .05], .28, .004), .16), (0, debris(r, .24, 5, "chip-lay", .7, 1.2, .04, .03, 1200, 9000), .22)],
}


# Breaks: the crack, the push as it gives way, and everything coming down.

def fall(r, dur, count, low, high, dust=.35, bright=6500):
    return [(.02, debris(r, dur, count, "default_gravel_dug", low, high, .04, .01, 250, bright), .6), (.03, debris(r, dur * .7, count // 3, "default_gravel_dig", low * .8, high * .7, .06, .02, 160, bright * .7, .3), .45),
            (.015, take(r, "default_sand_footstep", .7, 300, bright * .8, dur * .22), dust)]


def split(r, v, hard, bright):
    """Rock coming apart: two or three cracks so close together that they are one."""
    parts = [(0, take(r, "impactPlate_medium", .95 * hard * v, 150, bright, .07), .9), (0, take(r, "impactMining", 1.35 * v, 70, 5000, .10), .8), (0, weight(r, 120 * v, .055), .55), (0, take(r, "default_gravel_dig", .7 * hard * v, 250, bright, .06), .7)]
    for k in range(2):
        parts.append((r.uniform(.018, .034) * (k + 1), take(r, "impactPlate_light", r.uniform(.75, 1.1) * hard, 220, bright, .035), .5 - .15 * k))
    return parts


def crumble(r, v, dull):
    """Earth giving way: a soft, heavy push, and lumps."""
    return [(0, take(r, "impactPunch_heavy", 1.2 * v, 60, 1600, .09), .8), (0, take(r, "default_gravel_dig", .5 * v, 120, dull, .08), .9), (0, weight(r, 115 * v, .05), .5), (.02, take(r, "footstep_snow", .7 * v, 150, dull, .10), .5)]


def chime(r, notes, gain):
    return [(.04 + .06 * k, s.glass(n, .6, .6), gain) for k, n in enumerate(r.permutation(notes))]


BREAKS = {
    "soil": (.62, lambda r, v: crumble(r, v, 2800) + fall(r, .45, 18, .4, .85, .45, 4200)),
    "clay": (.55, lambda r, v: crumble(r, .9 * v, 1800) + [(.01, take(r, "cloth", .7 * v, 250, 1500, .09), .4), (.03, debris(r, .38, 9, "default_gravel_dig", .35, .6, .07, .02, 130, 1900, .3), .7)]),
    "stone": (.78, lambda r, v: split(r, v, 1.0, 6000) + fall(r, .58, 22, .6, 1.2)),
    "hardrock": (.85, lambda r, v: split(r, v, 1.2, 7500) + fall(r, .62, 24, .75, 1.5, .25, 7500) + [(0, ring(r, 1900 * v, [1, 1.504, 2.737], [.14, .09, .05], .3, .015), .10)]),
    "sand": (.68, lambda r, v: [(0, take(r, "impactPunch_heavy", 1.3 * v, 60, 1200, .06), .7), (0, take(r, "default_sand_footstep", .75 * v, 250, 6500, .12), .9), (.05, take(r, "default_sand_footstep", 1.0 * v, 700, 7500, .12), .6),
                                (.02, take(r, "footstep_snow", .9 * v, 300, 5000, .10), .4)]),
    "denserock": (.98, lambda r, v: split(r, .85 * v, .78, 4600) + [(0, take(r, "impactPlate_heavy", .85 * v, 90, 4000, .12), .7)] + fall(r, .72, 24, .45, 1.0, .3, 5000)),
    "ancientrock": (1.1, lambda r, v: split(r, .85 * v, .9, 6500) + fall(r, .8, 26, .6, 1.4, .25, 7000) + [(0, ring(r, 440 * v, [1, 1.503, 2.01, 3.02], [.7, .5, .36, .2], .95, .006), .22)]),
    "boulder": (1.25, lambda r, v: split(r, .7 * v, .62, 4000) + [(0, take(r, "impactMining", .8 * v, 45, 3000, .2), .9), (.02, take(r, "tnt_explode", 1.2 * v, 60, 1600, .12), .3)] + fall(r, 1.0, 34, .35, .95, .4, 4500)),
    "snow": (.62, lambda r, v: [(0, take(r, "impactPunch_heavy", 1.1 * v, 60, 1100, .07), .7), (0, take(r, "footstep_snow", .7 * v, 120, 4200, .14), .9), (.04, take(r, "default_snow_footstep", .85 * v, 200, 5000, .16), .7), (.09, take(r, "default_snow_footstep", 1.1 * v, 300, 6000, .12), .4)]),
    "ice": (.95, lambda r, v: [(0, take(r, "impactGlass_medium", .75 * v, 180, 8000, .09), .8), (.012, take(r, "impactPlate_medium", 1.2 * v, 180, 7000, .06), .7), (0, weight(r, 130 * v, .045), .45), (0, crack(r, 430 * v, .4), .18), (.03, take(r, "impactGlass_medium", 1.2 * v, 400, 8000, .05), .45),
                               (0, debris(r, .75, 30, "impactGlass_light", .9, 2.2, .06, .03, 700, 9000), .6), (.02, debris(r, .5, 12, "default_gravel_dug", .9, 1.6, .03, .02, 700, 8000), .3)]),
    "basalt": (.88, lambda r, v: split(r, .95 * v, 1.0, 5500) + fall(r, .66, 24, .55, 1.1, .3, 5500) + [(.05, debris(r, .5, 6, "impactPlate_light", 1.1, 1.8, .06, .03, 400, 6000), .4)]),
    "ember": (1.0, lambda r, v: split(r, .95 * v, .95, 5500) + fall(r, .6, 18, .55, 1.1, .3, 5500) + [(.04, take(r, "default_dig_snappy", .8 * v, 800, 7000, .3), .4), (.22, take(r, "default_dig_snappy", 1.1 * v, 900, 7000, .3), .25)]),
    "sandstone": (.8, lambda r, v: split(r, .92 * v, .82, 4400) + fall(r, .5, 14, .5, 1.0, .75, 5500)),
    "tile": (.9, lambda r, v: [(0, take(r, "impactPlate_medium", 1.25 * v, 180, 7000, .06), .8), (0, weight(r, 125 * v, .04), .45), (.01, take(r, "impactGlass_medium", .8 * v, 300, 6000, .05), .5),
                               (0, debris(r, .7, 24, "chips-", .38, .8, .05, .02, 500, 7000), .6), (.02, debris(r, .6, 10, "impactPlate_light", 1.5, 2.4, .05, .02, 500, 7000), .45)]),
    "redearth": (.65, lambda r, v: crumble(r, .92 * v, 2300) + fall(r, .46, 22, .35, .8, .4, 3400)),
    "opal": (1.05, lambda r, v: split(r, v, 1.1, 6500) + fall(r, .62, 18, .75, 1.5, .2, 7000) + chime(r, [91, 93, 98, 103], .10)),
    "limestone": (.8, lambda r, v: split(r, v, .92, 5000) + fall(r, .58, 26, .6, 1.2, .45, 6000)),
    "moss": (.68, lambda r, v: crumble(r, .95 * v, 2000) + [(.01, take(r, "footstep_grass", .65 * v, 150, 3000, .10), .6), (.02, take(r, "default_dig_snappy", .6 * v, 500, 4000, .16), .5), (.04, debris(r, .42, 9, "default_gravel_dig", .4, .7, .06, .02, 150, 2400, .3), .5), (.1, bubbles(r, .4, 5, 700, 1500, .05), .10)]),
    "ash": (.66, lambda r, v: [(0, take(r, "impactPunch_heavy", 1.1 * v, 60, 1000, .06), .65), (0, take(r, "default_snow_footstep", .7 * v, 150, 4000, .16), .85), (.03, take(r, "default_sand_footstep", .7 * v, 400, 5000, .12), .6), (.03, debris(r, .4, 8, "default_gravel_dug", .5, 1.0, .03, .02, 400, 4500), .25)]),
    "gravel": (.82, lambda r, v: [(0, take(r, "impactPunch_heavy", 1.2 * v, 60, 1400, .07), .7), (0, take(r, "default_gravel_dig", .7 * v, 160, 6000, .12), .9)] + fall(r, .66, 46, .5, 1.25, .3, 7000)),
    "brick": (.8, lambda r, v: split(r, .9 * v, .75, 3800) + fall(r, .55, 20, .45, .9, .55, 4400)),
    "wood": (.8, lambda r, v: [(0, take(r, "default_dig_choppy", .7 * v, 100, 6500, .12), .95), (.018, take(r, "impactPlank_medium", .9 * v, 90, 5000, .10), .7), (0, weight(r, 120 * v, .045), .4), (.02, take(r, "default_dig_snappy", .8 * v, 700, 6000, .12), .45),
                               (.05, debris(r, .6, 12, "impactWood_light", .8, 1.6, .07, .03, 200, 5000), .3)]),
    "gold": (1.25, lambda r, v: split(r, v, 1.05, 6500) + [(0, ring(r, 587 * v, [1, 1.5, 2.0, 3.0, 4.0], [.8, .6, .45, .28, .18], 1.1, .003), .22), (.03, debris(r, .85, 26, "chip", .6, 1.3, .06, .03, 900, 9000), .45), (.03, debris(r, .5, 10, "default_gravel_dug", .7, 1.3, .03, .02, 500, 7000), .3)]),
}

HIT_LENGTH = {"sand": .24, "snow": .26, "ash": .24, "clay": .22, "moss": .22}
SOFT = {"snow", "ash", "moss", "redearth", "sandstone", "soil", "clay", "sand"}


def level(loud, ceiling):
    """As loud as this to the ear, unless that takes the peak past the ceiling. Both in dB."""
    return lambda x: min(loud - loudest(x[0]), ceiling)


def hit(kind, r):
    return glue(sum_at(HITS[kind](r, r.uniform(.95, 1.05)), HIT_LENGTH.get(kind, .29)), 1.4 if kind in SOFT else 1.8, 90)


def broke(kind, r):
    dur, parts = BREAKS[kind]
    return glue(sum_at(parts(r, r.uniform(.95, 1.05)), dur), 1.7 if kind in SOFT else 2.1, 60)


# Feet: the heel, then the sole. A landing is both feet at once with the whole of her behind them, and her pack settling.

STEPS = {
    "": lambda r, v: [(0, take(r, "footstep0", 1.0 * v, 140, 3600, .05), .9), (.035, take(r, "default_gravel_dig", .8 * v, 700, 4500, .02), .16)],
    "snow": lambda r, v: [(0, take(r, "footstep_snow", 1.05 * v, 150, 6000, .12), .95), (.05, take(r, "default_snow_footstep", 1.15 * v, 300, 6000, .10), .35)],
    "ice": lambda r, v: [(0, take(r, "footstep_concrete", 1.25 * v, 200, 6000, .03), .9), (0, take(r, "impactGlass_light", .9 * v, 500, 6000, .02), .16), (.045, take(r, "default_sand_footstep", 1.5 * v, 1500, 8000, .03), .2)],
    "rock": lambda r, v: [(0, take(r, "footstep_concrete", 1.05 * v, 160, 6000, .04), .95), (.04, take(r, "footstep_carpet", 1.3 * v, 700, 5000, .025), .25)],
    "sand": lambda r, v: [(0, take(r, "default_sand_footstep", .95 * v, 300, 6500, .10), .85), (0, take(r, "footstep_carpet", .9 * v, 140, 1500, .03), .35)],
    "gravel": lambda r, v: [(0, take(r, "default_gravel_dig", 1.1 * v, 300, 7000, .05), .6), (0, take(r, "footstep_concrete", .95 * v, 160, 3000, .03), .5), (0, debris(r, .14, 9, "default_gravel_dug", .8, 1.5, .02, .015, 700, 7500), .55)],
    "moss": lambda r, v: [(0, take(r, "footstep_grass", .95 * v, 130, 3600, .07), .95), (.03, take(r, "cloth", 1.2 * v, 600, 3500, .04), .2)],
    "tile": lambda r, v: [(0, take(r, "footstep_concrete", 1.35 * v, 200, 6500, .03), .9), (0, take(r, "chips-stack", .45 * v, 700, 6000, .02), .20), (.04, take(r, "footstep_carpet", 1.5 * v, 800, 5500, .02), .2)],
    "wood": lambda r, v: [(0, take(r, "footstep_wood", 1.5 * v, 220, 5000, .07), .8), (0, take(r, "impactWood_light", 1.0 * v, 200, 4000, .05), .55), (.04, take(r, "footstep_carpet", 1.3 * v, 700, 5000, .025), .2)],
    "wet": lambda r, v: [(0, take(r, "footstep_grass", .8 * v, 130, 3000, .05), .7), (0, take(r, "footstep_snow", 1.4 * v, 400, 5000, .05), .5), (.02, bubbles(r, .16, 5, 800, 2200), .25)],
    "leaves": lambda r, v: [(0, take(r, "footstep_grass", 1.1 * v, 150, 4500, .06), .7), (.01, take(r, "default_dig_snappy", 1.3 * v, 1200, 7000, .07), .5)],
}


def step(kind, r):
    return glue(sum_at(STEPS[kind](r, r.uniform(.94, 1.06)), .24), 1.3, 100)


def landed(kind, r, hard=False):
    x = np.zeros(int((.55 if hard else .36) * SR))
    put(x, take(r, "impactPunch_heavy", .95 if hard else 1.35, 60, 1500, .09 if hard else .05), 0, .9 if hard else .5)
    put(x, weight(r, 115 if hard else 145, .05 if hard else .03), 0, .5 if hard else .3)
    for k in range(3 if hard else 2):
        put(x, step(kind, r), .022 * k * r.uniform(.7, 1.3), .8 - .15 * k)
    put(x, take(r, "dropLeather" if hard else "handleSmallLeather", 1.1, 300, 4000, .08), .04, .3)
    if hard:
        put(x, debris(r, .4, 12, "default_gravel_dug", .5, 1.1, .03, .02, 300, 5000), .02, .4)
    return glue(x, 1.7, 60)


def jumped(r):
    """She pushes off, and her clothes and the pack go with her."""
    v = r.uniform(.94, 1.06)
    t = seconds(.2)
    air = band(r.standard_normal(len(t)), 500, 2200) * np.sin(np.pi * t / .2) ** 2 * np.exp(-t / .07)
    return glue(sum_at([(0, take(r, "footstep_carpet", 1.1 * v, 180, 3500, .03), .6), (.01, take(r, "cloth", 1.5 * v, 350, 5000, .07), .75), (.02, s.unit(air), .3), (.05, take(r, "handleSmallLeather", 1.3 * v, 500, 4500, .04), .2)], .28), 1.2, 140)


def wall_slide():
    """Her sandals and a hand against the rock on the way down: an uneven scrape, with grit coming loose. Three seconds that repeat."""
    r = s.rng("wall slide")
    n = 3 * SR
    loop = s.Loop(n)
    for k in range(90):
        x = take(r, "default_sand_footstep", r.uniform(.7, 1.0), 350, 4200)
        x = x[:int(.2 * SR)]
        loop.add(x * np.hanning(len(x)), (k + r.uniform(-.3, .3)) * n / 90, r.uniform(.4, .8))
    for k in range(24):
        loop.add(debris(r, .1, 2, "default_gravel_dug", .7, 1.3, .03, 0, 600, 6000), r.uniform(0, n), r.uniform(.15, .45))
    return loop.dry[0]


def too_hard(r):
    """Steel glancing off: bright and thin, with no weight and nothing falling, so that it is clear that nothing gave."""
    v = r.uniform(.96, 1.04)
    return glue(sum_at([(0, take(r, "impactMetal_light", .85 * v, 400, 6000, .045), .8), (0, take(r, "impactTin_medium", 1.1 * v, 250, 4000, .03), .5), (0, take(r, "default_dug_metal", 1.0 * v, 300, 5000, .02), .5)], .24), 1.5, 150)


def boulder_landed(r):
    return glue(sum_at(BREAKS["boulder"][1](r, .85) + [(0, take(r, "tnt_explode", 1.0, 50, 1200, .16), .5), (0, weight(r, 85, .11), .8)], 1.3), 2.2, 45)


# Ore coming loose, heard under the notes of `collected_<ore>`. The notes stay in tune with the music, and the piece itself
# never sounds twice the same. Copper is only a tick. Each better ore is clearer, has more pieces and takes longer to settle.

CLINKS = {
    "copper": (.22, lambda r, v: [(0, take(r, "chip-lay", .62 * v, 500, 6000, .03), .6), (0, take(r, "impactTin_medium", 1.5 * v, 400, 5000, .025), .35)]),
    "silver": (.35, lambda r, v: [(0, take(r, "chip-lay", .9 * v, 900, 9000, .05), .6), (.05, take(r, "chip-lay", 1.15 * v, 1000, 9500, .04), .35)]),
    "amethyst": (.55, lambda r, v: [(0, take(r, "impactGlass_light", 1.5 * v, 700, 9000, .05), .5), (.02, debris(r, .45, 7, "impactGlass_light", 1.6, 2.8, .05, .02, 1200, 10000), .5)]),
    "opal": (.8, lambda r, v: [(0, take(r, "impactGlass_light", 1.25 * v, 600, 9000, .06), .5), (.02, debris(r, .7, 14, "impactGlass_light", 1.3, 3.0, .06, .02, 1000, 11000), .55)]),
    "pearl": (.6, lambda r, v: [(0, take(r, "impactWood_light", 1.9 * v, 500, 7000, .03), .5), (.09, take(r, "chip-lay", 1.0 * v, 800, 8000, .03), .3), (.15, take(r, "chip-lay", 1.08 * v, 800, 8000, .03), .18)]),
    "gold": (1.1, lambda r, v: [(0, weight(r, 130 * v, .09), .5), (0, take(r, "impactMetal_medium", .9 * v, 200, 6000, .08), .35), (.05, take(r, "handleCoins", .9 * v, 700, 9000), .55), (.1, debris(r, .9, 16, "chip-lay", .7, 1.5, .06, .02, 900, 10000), .4)]),
}


def clink(ore, r):
    dur, parts = CLINKS[ore]
    return glue(sum_at(parts(r, r.uniform(.94, 1.06)), dur), 1.1, 90)


# Coins and menus


def coins(r):
    """A handful poured into the till."""
    x = sum_at([(0, take(r, "handleCoins", 1.0, 700, 9000, spread=.01), .8), (.05, take(r, "handleCoins2", 1.05, 900, 9000, spread=.02), .5), (0, take(r, "handleSmallLeather", 1.0, 250, 3000), .3),
                (.02, debris(r, .55, 14, "chip-lay", .8, 1.3, .06, .01, 900, 8000, .4), .4)], 1.0)
    return glue(x, 1.2, 150)


def menu_tap(r):
    """A fingertip on a small wooden box."""
    return glue(sum_at([(0, take(r, "impactWood_light", 1.5, 200, 5000, .03, .01), .8), (0, s.marimba(86, .6, .12), .3)], .13), 1.1, 150)


for _k in HITS:
    for _i in range(1, TAKES + 1):
        _add(f"hit_{_k}_{_i}", lambda k=_k, i=_i: hit(k, s.rng(f"hit {k} {i}")), level(-26.5 if _k in SOFT else -25.5, -9))
        _add(f"broke_{_k}_{_i}", lambda k=_k, i=_i: broke(k, s.rng(f"broke {k} {i}")), level(-20.5 if _k in SOFT else -19.5, -5))
for _i in range(1, TAKES + 1):
    _add(f"broke_boulder_{_i}", lambda i=_i: broke("boulder", s.rng(f"broke boulder {i}")), level(-16.5, -3))
for _k in STEPS:
    for _i in range(1, STEP_TAKES + 1):
        _add(f"step_{_k}_{_i}" if _k else f"step_{_i}", lambda k=_k, i=_i: step(k, s.rng(f"step {k} {i}")), level(-37.5, -18))
    _add(f"landed_{_k or 'soft'}", lambda k=_k: landed(k, s.rng(f"landed {k}")), level(-26.5, -9))
_add("landed_hard", lambda: landed("", s.rng("heavy"), True), level(-22.5, -6))
for _i in (1, 2, 3):
    _add(f"jumped_{_i}", lambda i=_i: jumped(s.rng(f"jump{i}")), level(-32, -14))
    _add(f"too_hard_{_i}", lambda i=_i: too_hard(s.rng(f"hard{i}")), level(-27.5, -12))
_add("boulder_landed", lambda: boulder_landed(s.rng("drop")), level(-15.5, -2.5))
for _k, _loud in [("copper", -33), ("silver", -31), ("amethyst", -29), ("opal", -28), ("pearl", -30), ("gold", -24)]:
    for _i in (1, 2, 3, 4):
        _add(f"clink_{_k}_{_i}", lambda k=_k, i=_i: clink(k, s.rng(f"clink {k} {i}")), level(_loud, -10))
_add("wall_slide_loop", wall_slide, -26, True)
_add("coins", lambda: coins(s.rng("coins")), level(-22.5, -7))
_add("menu_tap", lambda: menu_tap(s.rng("menu")), level(-28, -13))
