"""What she does all the time: swinging the pickaxe, meeting animals with it, picking up ore, selling, buying and going home.

Adds to effects.EFFECTS. The better a thing is, the longer it rings: copper is over in half a second, and gold and the
first of each ore take their time. Whatever can come many times in a row is short, quiet and has several takes.
"""
import numpy as np

import synth as s
from creatures import feet, flaps, hiss, pop, row, snort
from effects import _add, bubbles, burst, chips, crumbs, layers, put, thud, tune, wide
from ground import sum_at, tear
from recorded import debris, take
from neighbours import chime, creak, metal, swish, voice, wood
from synth import SR, band, seconds

# The pickaxe through the air, and what it meets


def swing(r, fine):
    """Air parting around the head. The pickaxes of the last three levels sing a little on the way."""
    v = r.uniform(.92, 1.08)
    t = seconds(.24)
    x = np.zeros_like(t)
    for k, f in enumerate(np.geomspace(700, 2900 if fine else 2100, 6)):  # the pitch rises as it speeds up
        x += band(r.standard_normal(len(t)), f * v * .75, f * v * 1.35) * np.exp(-((t - .035 - .017 * k) / .028) ** 2) / (1 + .12 * k)
    if fine:
        x += .16 * metal(r, 2650 * v, .16, dur=.24) * np.exp(-((t - .10) / .05) ** 2)
    return s.fade(x, .004, .07)


STRIKES = {  # a bonk rather than a blow: nobody is hurt, only surprised
    "soft": lambda r, v: [(0, take(r, "impactPunch_medium", 1.15 * v, 90, 2600, .07), 1.0), (0, take(r, "footstep_carpet", .9 * v, 150, 3000, .04), .5), (.01, swish(r, .10, 900, 3600, .2), .35), (0, s.marimba(57, .5, .2), .35)],
    "shell": lambda r, v: [(0, take(r, "impactWood_light", 1.2 * v, 150, 5000, .06), .9), (0, take(r, "impactPlate_light", 1.5 * v, 400, 6000, .04), .5), (.002, s.modal([1, 1.58, 2.7], [1, .5, .3], [.05, .04, .02], 1480 * v, .16, r, .02), .2)],
    "wet": lambda r, v: [(0, take(r, "impactPunch_medium", 1.0 * v, 80, 2000, .06), .9), (0, take(r, "footstep_snow", 1.5 * v, 300, 4000, .05), .6), (.012, bubbles(r, .16, 6, 700, 1900), .6)],
    "spines": lambda r, v: [(0, take(r, "impactPunch_medium", 1.2 * v, 90, 2200, .05), .9), (.004, debris(r, .16, 12, "impactWood_light", 2.0, 3.6, .02, 0, 800, 8000), .7)],
}


def knocked(kind, r):
    """Pushed back: a small, cross or astonished word from each animal, and how it lands."""
    say = lambda midi, dur, pitch, mouth, size, rasp=.4, breath=.15: voice(midi, dur, pitch, mouth, size, breath, rasp, "knocked")
    dur, parts = {
        "piglet": lambda: (.6, [(0, say(78, .2, [6, 0], "ie", 1.4), .8), (.24, snort(r, 470), .7), (.38, snort(r, 430, .1), .5)]),
        "bat": lambda: (.6, [(0, flaps(r, .45, 19, 600, 3600), 1.0), (.02, s.warp(s.modal([1], [1], [.05], 4600, .09), np.linspace(300, -500, int(.09 * SR))), .3)]),
        "tanuki": lambda: (.7, [(0, pop(r, False), .8), (.02, say(66, .26, [5, 2, 0], "oau", 1.15), .6), (.3, s.marimba(62, .5, .3), .5), (.38, s.marimba(57, .4, .3), .4)]),
        "newt": lambda: (.55, [(0, say(84, .16, [4, 0], "ei", 1.5), .5), (.05, crumbs(r, .38, 60, 2600, 9000, .003, .5), .8), (.05, hiss(r, .4, 3000, 9500, .1), .3)]),
        "penguin": lambda: (.7, [(0, say(66, .22, [4, 0], "oa", 1.15, 1.0), .8), (.22, feet(r, .4, 13, 210, .9), .7)]),
        "fox": lambda: (.55, [(0, say(82, .15, [7, 0], "ia", 1.4), .8), (.17, swish(r, .3, 700, 3600, .3), .5)]),
        "scorpion": lambda: (.5, [(.035 * k, s.modal([1, 1.7, 2.6], [1, .6, .4], [.018, .012, .008], r.uniform(2200, 2900), .04, r, .02), .7 - .04 * k) for k in range(11)]),
        "scarab": lambda: (.6, [(0, wood(r, 1150, .6), .6), (.05, chips(r, .3, 12, 1500, 3200, .012, .6), .6), (.12, feet(r, .36, 21, 560, .4), .8)]),
        "jerboa": lambda: (.5, [(0, say(88, .11, [0, 6], "ie", 1.5), .6), (.1, s.fade(s.unit(s.warp(s.string(392, .3, .25, .2, .2, 2600, r), np.linspace(500, -300, int(.3 * SR)))), .001, .1), .4)]),
        "echidna": lambda: (.65, [(0, chips(r, .3, 26, 1800, 5200, .012, .5), 1.0), (.18, snort(r, 600, .1), .7), (.33, snort(r, 560, .09), .5)]),
        "frilledlizard": lambda: (.65, [(0, say(75, .28, [4, 6, 0], "ea", 1.4, 1.0, .3), .6), (.25, feet(r, .34, 19, 300, .8), .8)]),
        "meerkat": lambda: (.5, [(0, say(87, .1, [6, 0], "ie", 1.45), .7), (.13, say(85, .1, [5, -1], "ie", 1.45), .6), (.25, feet(r, .2, 20, 300, .7), .7)]),
        "puffer": lambda: (.6, [(0, pop(r), .7), (.05, bubbles(r, .5, 20, 480, 1500), .9)]),
        "seal": lambda: (.7, [(0, band(say(59, .3, [6, 2, 0], "oau", 1.0, .8), hi=1700), 1.0), (.12, bubbles(r, .5, 16, 480, 1300), .6)]),
        "hermitcrab": lambda: (.6, [(0, wood(r, 900, .7), .7), (.12, wood(r, 800, .5), .6), (.21, wood(r, 960, .4), .5), (.3, wood(r, 860, .3), .4)]),
    }[kind]()
    return row(dur, *parts)


KINDS = ("piglet", "bat", "tanuki", "newt", "penguin", "fox", "scorpion", "scarab", "jerboa", "echidna", "frilledlizard", "meerkat", "puffer", "seal", "hermitcrab")
for _i in (1, 2, 3):
    _add(f"swing_{_i}", lambda i=_i: swing(s.rng(f"swing {i}"), False), -19)
    _add(f"swing_fine_{_i}", lambda i=_i: swing(s.rng(f"fine swing {i}"), True), -18)
    for _k in STRIKES:
        _add(f"strike_{_k}_{_i}", lambda k=_k, i=_i: sum_at(STRIKES[k](s.rng(f"strike {k} {i}"), s.rng(f"weight {k} {i}").uniform(.93, 1.07)), .26), -9)
for _k in KINDS:
    _add(f"creature_{_k}_knocked", lambda k=_k: knocked(k, s.rng(f"knocked {k}")), -13)


# Ore. `collected_<ore>` is in effects.py. The takes from _2 on are for the next pieces in a quick row, each a step higher.

COPPER = [(81, 82), (82, 86), (86, 91), (91, 93)]
SILVER = [(82, 86), (86, 91), (91, 93)]
AMETHYST = [(79, 82, 86, 91), (82, 86, 91, 94)]


def copper(a, b):
    return tune(.7, [(0, s.marimba(a, .8), .7), (0, s.glass(a, .5), .35), (.05, s.marimba(b, .6), .5)])


def silver(a, b):
    return tune(.9, [(0, s.glass(a, .7), .6), (.07, s.glass(b, .8), .7)])


def amethyst(*notes):
    return tune(1.3, [(k * .055, s.glass(n, .8), .55) for k, n in enumerate(notes)], 1.8)


for _k, _notes in enumerate(COPPER, 2):
    _add(f"collected_copper_{_k}", lambda n=_notes: copper(*n), -9)
for _k, _notes in enumerate(SILVER, 2):
    _add(f"collected_silver_{_k}", lambda n=_notes: silver(*n), -9)
for _k, _notes in enumerate(AMETHYST, 2):
    _add(f"collected_amethyst_{_k}", lambda n=_notes: amethyst(*n), -8)


def first(ore):
    """The very first piece of each ore. The stone is turned over once in the light of the lamp."""
    r = s.rng(f"first {ore}")
    t = seconds(1.4)
    light = band(r.standard_normal(len(t)), 5000, 11000) * np.sin(np.pi * t / 1.4) ** 2
    dur, parts, space = {
        "copper": lambda: (2.2, [(.11 * k, s.marimba(n, .7), .5) for k, n in enumerate([67, 74, 79])] + [(.36, s.koto(74, 3, .7), .4), (.36, s.glass(91, .5), .2)], 1.6),
        "silver": lambda: (2.6, [(.12 * k, s.glass(n, .7), .4) for k, n in enumerate([74, 81, 86])] + [(.42, s.koto(81, 3, .7), .35), (.42, s.glass(93, .6), .25)], 2.0),
        "amethyst": lambda: (3.2, [(.09 * k, s.glass(n, .7), .34) for k, n in enumerate([67, 70, 74, 79, 82, 86])] + [(.62, s.bowl(74, .7, 4), .3), (.62, s.koto(79, 3, .75), .35)] + chime([91, 94, 98], .8, .13, .5, .18), 2.4),
        "opal": lambda: (3.6, [(.10 * k + d, s.warp(s.glass(n, .7), np.full(4 * SR, c)), g) for k, n in enumerate([70, 74, 79, 82, 86, 91]) for d, c, g in ((0, 0.0, .3), (.025, 15.0, .24))]
                         + [(.72, s.bowl(79, .8, 5), .32), (.72, s.kalimba(74, .8), .3), (.86, s.kalimba(79, .7), .28), (1.0, s.kalimba(82, .7), .26)], 2.6),
        "pearl": lambda: (4.0, [(0, s.drip(s.hz(74), .9), .4), (.18, s.drip(s.hz(81), .8), .35)] + [(.4 + .13 * k, s.harp(n, 4, .7), .34) for k, n in enumerate([62, 69, 74, 77, 81, 86])]
                          + [(1.2, s.bowl(86, .8, 5), .36), (1.2, s.bowl(74, .7, 5), .3)] + chime([93, 98, 101], 1.45, .16, .5, .17), 3.0),
        "gold": lambda: (4.4, [(.075 * k, s.koto(n, 3, .5 + .04 * k), .36) for k, n in enumerate([50, 57, 62, 67, 69, 74, 79])] + [(.62, s.koto(n, 4, .85), .36) for n in (62, 69, 74)]
                         + [(.62, s.bowl(74, .9, 6), .42), (.62, s.bowl(62, .7, 6), .3), (.62, s.drum(66, .6, 1.4), .4)] + [(1.2, s.koto(70, 3, .7), .36), (1.42, s.koto(69, 3, .65), .36), (1.64, s.koto(74, 4, .85), .42)] + chime([86, 91, 93, 98], 1.7, .12, .6, .2), 2.8),
    }[ore]()
    return tune(dur, parts + [(.1, light, .035)], space, .28)


for _o, _p in [("copper", -9), ("silver", -8), ("amethyst", -7), ("opal", -6), ("pearl", -6), ("gold", -5)]:
    _add(f"first_{_o}", lambda o=_o: first(o), _p)


# The sale. The app counts for up to two seconds, one kind of ore after the other.

COUNTS = {"copper": 74, "silver": 79, "amethyst": 82, "opal": 86, "pearl": 91}


def counted(ore, r):
    """One coin laid on the pile. Dearer ore gives a brighter, purer coin."""
    f = s.hz(COUNTS[ore] + 24) * r.uniform(.985, 1.015)
    ringing = .10 + .03 * list(COUNTS).index(ore)
    return layers(.22, (take(r, "chip-lay", .8 + .1 * list(COUNTS).index(ore), 700, 9500, .04), .8), (metal(r, min(f, 5600), ringing, dur=.2), .16), (s.marimba(COUNTS[ore], .6, .2), .4))


def gold_counted(r):
    return tune(.5, [(0, s.koto(74, 1.5, .7), .5), (0, s.glass(86, .6), .3), (0, take(r, "chips-stack", .8, 500, 9000), .4)], .8, .14)


def total(r, big):
    """The sum at the end. After a great haul the whole purse is shaken out."""
    parts = [(0, wood(r, 300), .4), (0, take(r, "handleCoins2" if not big else "handleCoins", 1.0, 700, 9500, spread=.01), .45)] + ([(.25, take(r, "handleCoins", 1.08, 800, 9500, spread=.01), .35)] if big else [])
    start = .5 if big else .12
    parts += [(start + .06 * k, s.koto(n, 3, .7), .36) for k, n in enumerate([62, 67, 74, 79] if big else [67, 74, 79])]
    parts += [(start + .24, s.glass(86, .7), .3)]
    if big:
        parts += [(start + .24, s.bowl(74, .7, 4), .35), (start + .24, s.drum(66, .6, 1.2), .4)] + chime([91, 93, 98], start + .4, .1, .6, .2)
    return tune(2.8 if big else 1.5, parts, 1.6 if big else 1.0, .2)


for _i in (1, 2, 3):
    for _o in COUNTS:
        _add(f"count_{_o}_{_i}", lambda o=_o, i=_i: counted(o, s.rng(f"count {o} {i}")), -17)
    _add(f"count_gold_{_i}", lambda i=_i: gold_counted(s.rng(f"count gold {i}")), -13)
_add("sale_total", lambda: total(s.rng("sum"), False), -9)
_add("sale_total_big", lambda: total(s.rng("great sum"), True), -6)


# The shop. `made_<tool>` is how it is made, and `level_<n>` follows it at once: the better the tool, the fuller the chord.


def made(tool):
    r = s.rng(f"made {tool}")
    dur, parts = {
        "pickaxe": lambda: (1.5, [(0, metal(r, 1150, .5), .5), (0, thud(r, 170, .03), .7), (.24, metal(r, 1150, .6), .6), (.24, thud(r, 170, .03), .8), (.5, swish(r, .4, 3000, 9500, .8), .5), (.86, metal(r, 2320, .8), .32)]),
        "lamp": lambda: (1.5, [(0, metal(r, 1900, .12), .4), (.16, metal(r, 1700, .1), .3), (.34, swish(r, .3, 700, 3400, .12), .7), (.38, s.glass(86, .6, 1.5), .3), (.5, swish(r, .5, 400, 1800, .3), .25)]),
        "pack": lambda: (1.4, [(0, swish(r, .28, 500, 2600, .6), .7), (.3, swish(r, .2, 900, 4200, .7), .6), (.5, thud(r, 140, .04), .9), (.5, burst(r, 300, 1700, .03), .9), (.72, creak(r, .25, 620, 44), .4), (1.0, metal(r, 1500, .08), .4)]),
        "boots": lambda: (1.4, [(0, wood(r, 480), .8), (.2, wood(r, 500), .8), (.44, creak(r, .3, 700, 46), .4), (.84, layers(.25, (thud(r, 150, .03), 1.0), (burst(r, 300, 1700, .02), .8)), .9), (1.02, layers(.25, (thud(r, 160, .03), 1.0), (burst(r, 300, 1700, .02), .8)), .9)]),
        "rope": lambda: (1.2, [(0, swish(r, .3, 700, 3400, .4), .6), (.2, swish(r, .3, 800, 3800, .4), .5), (.46, thud(r, 145, .03), .8), (.46, burst(r, 400, 2200, .03), .8), (.6, s.koto(67, 2, .7), .4), (.7, s.koto(74, 2, .7), .4)]),
        "crackers": lambda: (1.2, [(0, swish(r, .3, 1500, 6000, .5), .5), (.22, tear(r, .2, 1500, 5200, 70), .4), (.42, crumbs(r, .3, 26, 1400, 5000, .005), .6), (.6, s.koto(69, 2, .7), .4), (.7, s.koto(74, 2, .7), .4)]),
        "rocket": lambda: (2.6, [(0, swish(r, .3, 1200, 5500, .5), .5), (.3, wood(r, 520), .7), (.48, wood(r, 540), .7), (.7, metal(r, 1500, .1), .4), (.95, s.drum(60, .8, 1.5, .5), .5)]
                           + [(.95 + .08 * k, s.koto(n, 3, .7), .36) for k, n in enumerate([62, 67, 69, 74, 79, 86])] + chime([91, 93, 98], 1.45, .11, .6, .2)),
    }[tool]()
    return tune(dur, parts, .7, .1)


def level(n):
    """From a plain fifth at level 2 to the whole village cheering at level 6."""
    r = s.rng(f"level {n}")
    chord = [62, 69, 74, 79, 81, 86][:n]
    parts = [(.06 * k, s.koto(m, 3.5, .65 + .03 * n), .36) for k, m in enumerate(chord)]
    top = .06 * len(chord)
    parts += [(top, s.glass(chord[-1] + 12, .6), .24), (top, s.bowl(62 if n < 4 else 74, .5 + .07 * n, 5), .14 + .04 * n)]
    if n >= 3:
        parts += [(top + .14, s.glass(93, .5), .16), (top + .26, s.glass(98, .5), .16)]
    if n >= 4:
        parts += [(0, s.drum(66, .6, 1.3), .4), (top, s.drum(62, .7, 1.6), .5)]
    if n >= 5:
        parts += [(top + .4 + .2 * k, s.koto(m, 3, .8), .38) for k, m in enumerate([70, 69, 74])]
    if n == 6:
        parts += [(top + .8, s.drum(58, .9, 1.8, .5, decay=1.2), .5), (top + .8, s.jingle(.6), .3), (top + .8, s.flute(86, 1.4, .8, flick=200), .16), (top + .8, s.flute(79, 1.4, .8), .14)]
        parts += [(top + .9 + .07 * k, s.jingle(.5, seed=k), .2) for k in range(5)] + chime([91, 93, 98, 103], top + .95, .1, .6, .18)
    return tune(1.6 + .45 * (n - 2), parts, 1.4 + .25 * n, .22)


for _t in ("pickaxe", "lamp", "pack", "boots", "rope", "crackers", "rocket"):
    _add(f"made_{_t}", lambda t=_t: made(t), -9)
for _n in range(2, 7):
    _add(f"level_{_n}", lambda n=_n: level(n), -9 + .8 * (_n - 2))


# Going home


def rope_home(r):
    """The rope snaps taut, she flies up through the dark, and there is the village. The picture changes near 0.8 seconds."""
    ratchet = [(.06 + .045 * k, s.modal([1, 1.9, 3.3], [1, .6, .35], [.03, .02, .012], 900 + 24 * k, .045, r, .02), .30 * min(1, .4 + k / 10)) for k in range(18)]
    t = seconds(1.0)
    rush = np.zeros_like(t)
    for k, f in enumerate(np.geomspace(380, 3600, 9)):
        rush += band(r.standard_normal(len(t)), f * .75, f * 1.3) / f ** .3 * np.exp(-((t - .18 - .075 * k) / .12) ** 2)
    line = s.fade(s.unit(s.string(147, .5, .5, .3, .2, 2400, r)), .001, .2)
    parts = [(0, wood(r, 300), .5), (0, line, .35), (.05, s.fade(s.unit(rush), .02, .2), .34)] + ratchet
    parts += [(.10 + .085 * k, s.harp(n, 3, .5 + .02 * k), .26) for k, n in enumerate([50, 55, 62, 67, 69, 74, 79, 81])]
    parts += [(.95, s.bowl(62, .7, 5), .34), (.95, s.koto(74, 4, .8), .40), (1.27, s.koto(70, 3, .65), .34), (1.43, s.koto(69, 3, .6), .34), (1.6, s.koto(74, 4, .8), .40)]
    parts += [(.95, s.koto(n, 4, .5), .26) for n in (50, 57, 62)] + chime([86, 93], 1.75, .16, .5, .18)
    return wide(3.8, parts, 2.2, .24)


def gave_up(r):
    """She comes home with empty hands, and the street is glad to see her all the same."""
    return tune(3.0, [(0, s.koto(69, 3, .55), .45), (.24, s.koto(67, 3, .5), .45), (.48, s.koto(62, 4, .55), .45), (1.05, s.bowl(62, .5, 4), .25), (1.05, s.koto(69, 3, .5), .35), (1.25, s.koto(74, 3, .5), .35)], 2.2, .28)


def pack_sent(r):
    """The storehouse hauls the pack up on its rope, and it lands upstairs with a clink."""
    parts = [(0, wood(r, 360), .6)] + [(.08 + .05 * k, wood(r, 820 + 14 * k, .35), .4) for k in range(13)] + [(.05, creak(r, .7, 440, 30), .3)]
    return tune(1.7, parts + [(.95, thud(r, 130, .05), .9), (.95, burst(r, 300, 1600, .03), .8)] + [(1.0 + .04 * k, metal(r, r.uniform(3000, 5000), .2), .18) for k in range(6)], 1.0, .15)


def halfway(r):
    """A stop on the way: the cage knocks against its landing and a small bell says that it will wait here."""
    return tune(2.0, [(0, wood(r, 380), .6), (.02, thud(r, 130, .04), .5), (.16, metal(r, 1760, .8), .3), (.16, s.glass(86, .5), .2), (.4, s.koto(67, 3, .5), .32), (.55, s.koto(74, 3, .5), .32)], 1.8, .26)


def hatch(r):
    """The boards of the hatch give under her and clap shut again."""
    return tune(.9, [(0, creak(r, .16, 520, 50), .5), (.13, wood(r, 270), .8), (.13, thud(r, 125, .04), .7), (.42, wood(r, 300, .7), .6), (.52, wood(r, 280, .4), .4)], .6, .12)


_add("rope_home", lambda: rope_home(s.rng("rope home")), -6)
_add("gave_up", lambda: gave_up(s.rng("empty hands")), -11)
_add("pack_sent", lambda: pack_sent(s.rng("hoist")), -10)
_add("reached_halfway", lambda: halfway(s.rng("landing")), -13)
_add("hatch", lambda: hatch(s.rng("hatch")), -13)


# Achievements. They come while she plays, so they are bright but short, and they never sound like a find.


def achievement(r, kind):
    seal = layers(.25, (thud(r, 175, .03), 1.0), (s.marimba(57, .9, .25), .6), (burst(r, 700, 3000, .012), .6))
    if kind == "secret":  # the paper is unfolded first
        parts = [(0, swish(r, .3, 1500, 6500, .6), .4), (.34, seal, .7)] + [(.42 + .11 * k, s.glass(n, .6), .3) for k, n in enumerate([75, 79, 82, 87])]
        return tune(2.6, parts + [(.9, s.bowl(74, .6, 4), .25), (.95, s.koto(74, 3, .7), .38)], 2.2, .28)
    if kind == "all":
        parts = [(.16 * k, seal, .6) for k in range(3)] + [(.55 + .07 * k, s.koto(n, 4, .6 + .03 * k), .34) for k, n in enumerate([50, 57, 62, 66, 69, 74, 78, 81, 86])]
        parts += [(1.2, s.drum(60, .9, 1.8, .5, decay=1.2), .55), (1.2, s.bowl(62, .9, 7), .4), (1.2, s.bowl(74, .7, 6), .3)] + [(1.2, s.choir(n, 3.2, seed="proud"), .09) for n in (57, 62, 66)]
        parts += [(1.25 + .1 * k, s.jingle(.5, seed=k), .2) for k in range(8)] + chime([86, 90, 93, 98, 102], 1.35, .13, .6, .2)
        return wide(5.2, parts, 3.0, .28)
    return tune(1.8, [(0, seal, .7), (.13, s.koto(74, 3, .75), .42), (.24, s.koto(81, 3, .8), .45), (.24, s.glass(93, .5), .2), (.38, s.glass(98, .45), .16)], 1.6, .22)


_add("achievement", lambda: achievement(s.rng("print"), "plain"), -11)
_add("achievement_secret", lambda: achievement(s.rng("folded print"), "secret"), -10)
_add("achievement_all", lambda: achievement(s.rng("last print"), "all"), -5)
