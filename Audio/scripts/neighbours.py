"""Sounds for the village and those who live there: each mended building, the charms, Elara, Finn, menus and voices."""
import numpy as np

import synth as s
from effects import _add, bubbles, burst, chips, crumbs, layers, purr, put, thud, tune
from recorded import take
from synth import SR, band, seconds

# Voices. A row of overtones shaped by the mouth, so nothing is ever a word.

VOWELS = {"a": (800, 1200, 2600), "o": (480, 850, 2550), "u": (340, 800, 2400), "e": (480, 1950, 2650), "i": (310, 2500, 3100), "m": (250, 1000, 2200)}


def voice(midi, dur, pitch, mouth, size=1.0, breath=0.12, rasp=0.0, seed=0, loud=None):
    """`pitch` is a row of semitones above `midi`, and `mouth` a row of vowels. Both are spread evenly over the time.

    `size` scales the mouth: larger numbers are smaller people. `loud` is a row of levels.
    """
    r = s.rng(f"voice{midi}{dur}{mouth}{seed}")
    t = seconds(dur)
    n = len(t)
    spread = lambda row: np.interp(t / dur, np.linspace(0, 1, len(row)), row)
    soft = lambda row: np.convolve(np.pad(spread(row), 960, "edge"), np.hanning(1921) / np.hanning(1921).sum(), "valid")
    drift = s.unit(band(r.standard_normal(n + SR), hi=6)[SR:]) * 0.18
    shake = 0.16 * np.sin(2 * np.pi * 5.3 * t + r.uniform(0, 6)) * np.clip(t / 0.4, 0, 1)
    f0 = s.hz(midi) * 2 ** ((soft(pitch) + drift + shake) / 12)
    phase = 2 * np.pi * np.cumsum(f0 * (1 + rasp * 0.02 * band(r.standard_normal(n), hi=90) / 0.06)) / SR
    formants = [soft([VOWELS[v][k] * size for v in mouth]) for k in range(3)]
    open_mouth = soft([0.12 if v == "m" else 1 for v in mouth])
    gains = (1.0, 0.55 * open_mouth, 0.16 * open_mouth)
    widths = (85, 120, 220)
    x = np.zeros(n)
    for k in range(1, 40):
        p = f0 * k
        if p.min() > 7000:
            break
        shape = sum(g / (1 + ((p - c) / (w * size)) ** 2) for c, w, g in zip(formants, widths, gains))
        x += (shape + 0.03) / k ** 0.55 * np.sin(k * phase + r.uniform(0, 0.5)) * (p < 7000)
    air = band(r.standard_normal(n), 900 * size, 5000)
    x = x / (x.std() + 1e-9) * 0.2 + breath * air * open_mouth * 0.25
    env = np.sin(np.pi / 2 * np.clip(t / 0.05, 0, 1)) ** 2 * np.sin(np.pi / 2 * np.clip((dur - t) / min(0.16, dur / 2), 0, 1)) ** 2
    return x * env * (soft(loud) if loud else 1)


PEOPLE = {"elder": (45, 0.90, 0.20), "man": (50, 0.92, 0.10), "woman": (62, 1.08, 0.14), "child": (70, 1.28, 0.16)}


def villager(who, saying):
    midi, size, breath = PEOPLE[who]
    pace = {"elder": 1.25, "man": 1.0, "woman": 0.95, "child": 0.82}[who]
    say = lambda dur, pitch, mouth, loud=None: voice(midi, dur * pace, pitch, mouth, size, breath, 0.4 if who == "elder" else 0, saying, loud)
    parts = {
        "hello": [(0, say(0.26, [2, 4], "mo")), (0.27, say(0.55, [7, 5, 2], "oa", [1, 1, 0.5]))],
        "hum": [(0, say(0.9, [7, 10, 9, 7] if who == "man" else [0, 3, 2, 0], "mmmm", [0.6, 1, 0.8, 0.3]))],
        "ask": [(0, say(0.24, [2, 1], "eo")), (0.25, say(0.5, [2, 4, 9], "ou", [0.8, 1, 0.8]))],
        "thanks": [(0, say(0.3, [5, 6], "ai")), (0.29, say(0.26, [4, 3], "ia")), (0.55, say(0.6, [5, 2, 0], "oou", [1, 0.8, 0.3]))],
        "laugh": [(0.17 * k, say(0.15, [8 - k, 5 - k], "ae", [1 - 0.13 * k, 0.5])) for k in range(4)],
        "wonder": [(0, say(1.0, [3, 8, 9, 6], "ouoo", [0.5, 1, 1, 0.3]))],
    }[saying]
    return tune(1.7, [(at * pace, x, 0.7) for at, x in parts], 0.7, 0.10)


# Elara is a Siamese, so she talks: long, low and a little hoarse.


def meow(take):
    midi, dur, pitch, mouth = [(72, 0.75, [0, 5, 4, -3], "ieau"), (70, 1.05, [1, 6, 5, 3, -4], "ieaao"), (75, 0.42, [0, 5, 2], "iea")][take - 1]
    return tune(dur + 0.3, [(0, voice(midi, dur, pitch, mouth, 1.35, 0.10, 1.0, take, [0.5, 1, 0.9, 0.35]), 0.8)], 0.6, 0.08)


def chirrup():
    """The rolled greeting a cat gives when it jumps up beside you."""
    x = voice(71, 0.38, [0, 2, 9], "mei", 1.35, 0.08, 0.3, "chirrup", [0.7, 1, 0.8])
    t = np.arange(len(x)) / SR
    return tune(0.6, [(0, x * (1 - 0.6 * (t < 0.24) * (0.5 + 0.5 * np.sin(2 * np.pi * 27 * t))), 0.8)], 0.5, 0.07)


def elara_in(layer):
    """Finding her asleep, a little different in every layer: two notes from the place, a chirrup and a purr."""
    play = [lambda n: s.marimba(n, 0.75), lambda n: s.glass(n + 12, 0.6), lambda n: s.oud(n, 2.5, 0.7), lambda n: s.kalimba(n, 0.75), lambda n: s.harp(n, 4, 0.75)][layer]
    notes = [(at, play(n), 0.5 if layer != 1 else 0.3) for at, n in [(0, 69), (0.18, 74), (0.42, 79)]]
    x = tune(3.0, notes + [(0.85, chirrup(), 0.5)], 1.7, 0.24)
    rumble = purr()[:int(1.6 * SR)]
    put(x, s.fade(rumble / np.abs(rumble).max(), 0.3, 0.6), 1.35, 0.5 * np.abs(x).max())
    return x


def finn_toy(r):
    """A wooden rattle, shaken with great concentration."""
    x = np.zeros(int(1.3 * SR))
    for at in (0, 0.17, 0.31, 0.62, 0.78):
        for _ in range(7):
            put(x, s.fade(s.modal([1, 2.3, 3.9], [1, .4, .2], [.05, .03, .02], r.uniform(1150, 1700), .08, r, .02), .0006, .02), at + abs(r.normal(0, .02)), r.uniform(.2, .7))
    return tune(1.3, [(0, x, 0.8)], 0.4, 0.06)


def finn_steps(r):
    """Small bare feet on wood, nearly running, and a sit-down."""
    x = np.zeros(int(1.7 * SR))
    for k, at in enumerate([0, .19, .36, .58, .73, .95]):
        put(x, layers(0.14, (thud(r, 205, .012), .7), (burst(r, 350, 1700, .009), .7)), at, r.uniform(.6, 1))
    put(x, layers(0.4, (thud(r, 130, .05), 1.0), (burst(r, 250, 1100, .03), .8)), 1.2, 1.0)
    return x


def finn_box():
    """His music box playing the start of the family tune."""
    notes = [(0, 74), (.55, 71), (.83, 69), (1.1, 67), (2.2, 69), (2.75, 71), (3.35, 74)]
    return tune(5.2, [(at, s.glass(n + 12, .7, seed="box"), .4) for at, n in notes] + [(at, s.marimba(n, .4), .3) for at, n in notes] + [(3.35, s.harp(n, 4, .4), .3) for n in (55, 62, 67)], 1.8, .26)


# Buildings. Each is the sound of the place starting work again, made to follow or overlap `repair`.


def wood(r, f=420, vel=1.0):
    knock = take(r, "impactWood_light", np.clip(f / 330, .6, 2.6), 110, 8000, .06, .02)
    return layers(0.22, (knock, .8 * vel), (s.modal([1, 1.71, 2.9], [1, .5, .25], [.08, .05, .03], f, .2, r, .02), .28 * vel))


def metal(r, f, ring, vel=1.0, dur=None):
    x = s.modal([1, 1.49, 2.13, 2.87, 4.1], [1, .6, .5, .3, .15], np.array([1, .8, .6, .4, .25]) * ring, f, dur or ring * 1.2, r, .008)
    touch = take(r, "impactMetal_light", np.clip(f / 1500, .6, 2), 1200, 9000, .012)[:len(x)]
    x[:len(touch)] += .3 * np.abs(x).max() * touch
    return s.fade(x, .0006, min(.1, len(x) / SR / 2)) * vel


def swish(r, dur, lo, hi, peak=0.5):
    t = seconds(dur)
    env = np.where(t < dur * peak, np.sin(np.pi / 2 * t / (dur * peak)), np.cos(np.pi / 2 * (t - dur * peak) / (dur * (1 - peak)))) ** 2
    return band(r.standard_normal(len(t)), lo, hi) * env


def creak(r, dur, f, rate=30):
    x = np.zeros(int(dur * SR))
    at = 0.0
    while at < dur - 0.05:
        put(x, s.modal([1, 1.9, 3.1], [1, .6, .3], [.03, .02, .012], f * (1 + .2 * at / dur), .05, r, .02), at, np.sin(np.pi * at / dur) ** .5)
        at += 1 / (rate * (.6 + .6 * np.sin(np.pi * at / dur)))
    return x


def short_harp(note, vel):
    return s.harp(note, 3, vel)


def pour(r, dur, start=500, end=1100):
    """Water into a cup or a tub: many small bubbles whose pitch climbs as it fills."""
    x = np.zeros(int((dur + .2) * SR))
    for _ in range(int(dur * 60)):
        at = r.uniform(0, dur)
        put(x, s.drip((start + (end - start) * at / dur) * r.uniform(.8, 1.3), r.uniform(.2, .8), seed=int(r.integers(1e6))), at, .5)
    return x + .12 * band(r.standard_normal(len(x)), 1500, 6000) * np.clip(np.minimum(np.arange(len(x)), len(x) - np.arange(len(x))) / (.15 * SR), 0, 1)


def chime(notes, at=0.0, gap=.12, vel=.6, gain=.3, play=s.glass):
    return [(at + gap * k, play(n, vel), gain) for k, n in enumerate(notes)]


def building(name):
    r = s.rng(f"building {name}")
    hits = lambda make, times, gain=.8: [(at, make(), gain * r.uniform(.8, 1)) for at in times]
    seconds_long, parts, space = {
        "lanterns": lambda: (2.2, [(.35 * k, swish(r, .3, 500, 2600, .2), .5) for k in range(4)] + chime([74, 79, 81, 86], .08, .35), 1.4),
        "workshop": lambda: (2.0, hits(lambda: wood(r, 520), (0, .22, .44)) + [(.8 + .3 * k, swish(r, .24, 900, 4200, .6), .7) for k in range(3)] + [(1.7, wood(r, 380), .8)], .6),
        "lift": lambda: (2.2, [(0, wood(r, 340), .9), (.15, creak(r, 1.3, 460), .5)] + hits(lambda: wood(r, 900, .5), np.arange(.2, 1.5, .13), .5) + [(1.6, metal(r, 1250, .5), .4)], .7),
        "teahouse": lambda: (2.6, [(0, pour(r, 1.5), .9), (1.75, metal(r, 1900, .25), .3), (1.75, wood(r, 700, .6), .5)] + chime([81, 86], 1.9, .14), .7),
        "bathhouse": lambda: (2.8, [(0, pour(r, 1.6, 320, 620), 1.0), (0, swish(r, 2.4, 1500, 7000, .4), .16), (1.75, wood(r, 300), 1.0), (1.9, wood(r, 330, .5), .8), (.9, bubbles(r, 1.4, 24, 350, 900), .5)], 1.8),
        "forge": lambda: (2.4, hits(lambda: metal(r, 1080, .7), (0, .5, .75, 1.0), .6) + hits(lambda: thud(r, 170, .03), (0, .5, 1.0), .8) + [(1.45, swish(r, .8, 2200, 9000, .08), .8)], .9),
        "stampoffice": lambda: (1.6, [(0, swish(r, .22, 1800, 7000, .5), .4)] + hits(lambda: layers(.25, (thud(r, 165, .035), 1.0), (burst(r, 700, 3000, .012), .6)), (.3, .62), 1.0) + chime([86], .95, vel=.8, gain=.5), .7),
        "assayoffice": lambda: (2.0, [(.09 * k, metal(r, r.uniform(2600, 4200), .25), .25) for k in range(6)] + [(.8, metal(r, 1650, .8), .4), (1.05, metal(r, 1650, .6), .22)] + chime([79, 86], 1.2, .15), .8),
        "storehouse": lambda: (2.0, [(0, creak(r, .9, 300, 22), .8), (.95, layers(.5, (thud(r, 95, .08), 1.2), (burst(r, 200, 1400, .04), 1)), 1.0), (1.25, metal(r, 780, .16), .6), (1.4, wood(r, 330), .7)], 1.1),
        "carpenter": lambda: (2.1, [(.42 * k, swish(r, .36, 1300, 6500, .75), .9) for k in range(3)] + hits(lambda: wood(r, 610), (1.35, 1.5, 1.72)), .5),
        "toolmaker": lambda: (2.1, [(0, swish(r, 1.1, 2800, 9000, .3) * (1 + .5 * np.sin(2 * np.pi * 21 * seconds(1.1))), .6), (1.2, metal(r, 1900, .9), .5), (1.5, metal(r, 2380, .8), .35)], .8),
        "herbgarden": lambda: (2.6, [(0, swish(r, 1.3, 1500, 7000, .5), .4), (.9, swish(r, 1.4, 1200, 5000, .4), .3)] + [(.3 + .14 * k, s.warp(s.flute(98 + k % 2 * 3, .11, .7, .05, 0, 0, seed=k), np.linspace(150, -150, int(.11 * SR))), .3) for k in (0, 1, 2, 6, 7, 8)] + chime([74, 81], 1.5, .2, play=short_harp, gain=.35), 1.0),
        "observatory": lambda: (3.0, hits(lambda: metal(r, 2100, .05), np.arange(0, 1.4, .1), .4) + [(0, creak(r, 1.3, 520, 26), .3)] + chime([86, 93, 91, 98, 105], 1.4, .15, gain=.28), 2.2),
        "glassworks": lambda: (2.6, [(0, swish(r, .9, 400, 1900, .6), .7)] + chime([79, 83, 86, 91, 95], .9, .11, .8, .35), 1.6),
        "pottery": lambda: (2.3, [(0, swish(r, 1.2, 250, 900, .5) * (1 + .6 * np.sin(2 * np.pi * 5 * seconds(1.2))), .9)] + [(1.15, s.pot(.7, 120), .8), (1.4, s.pot(.6, 160), .7), (1.65, metal(r, 980, .35), .45)], .8),
        "windmill": lambda: (3.0, [(.6 * k, swish(r, .75, 250, 1500, .5), .9) for k in range(4)] + [(.25 + 1.2 * k, creak(r, .5, 380), .5) for k in range(2)] + [(2.1, wood(r, 310, .7), .8)], .9),
        "fishmarket": lambda: (2.3, [(0, metal(r, 1420, .8), .5), (.28, metal(r, 1420, .8), .5)] + [(.7, bubbles(r, .7, 18, 700, 1900), .7), (.7, swish(r, .4, 900, 5000, .1), .7), (1.2, wood(r, 420), .9), (1.45, wood(r, 380), .8)], .7),
        "boathouse": lambda: (3.0, [(0, creak(r, .9, 260, 18), .7), (1.5, creak(r, .8, 290, 18), .5)] + [(.4 + 1.1 * k, swish(r, 1.2, 300, 1800, .3), .8) for k in range(2)] + [(.6, bubbles(r, 1.8, 18, 450, 1200), .4), (2.3, wood(r, 280), .7)], .8),
        "pagoda": lambda: (4.0, [(0, s.bowl(62, .9, 7), .7), (0, s.bowl(55, .9, 7), .3), (0, thud(r, 200, .03), .4)] + chime([93, 98, 91, 95, 98], .7, .23, .45, .2), 3.0),
        "festivalhall": lambda: (2.8, [(at, s.drum(64, v, 1.5, .55, decay=.9), .9) for at, v in [(0, .9), (.38, .5), (.57, .6), (.76, .9), (1.33, 1.0)]] + [(at, metal(r, 1880, .1), .4) for at in (.19, .57, .95, 1.33)] + [(.76, s.flute(86, .5, .7), .22), (1.33, s.flute(91, 1.1, .8, flick=200), .22)], 1.2),
        "shrine": lambda: (3.6, [(.04 * k + (.5 if k > 8 else 0), metal(r, r.uniform(1900, 3200), .22), .22) for k in range(18)] + hits(lambda: layers(.2, (burst(r, 700, 3800, .014), 1.2), (thud(r, 260, .01), .5)), (1.45, 1.95), 1.0) + [(2.3, s.bowl(62, .7, 5), .5)], 2.4),
    }[name]()
    return tune(seconds_long, parts, space, 0.18)


BUILDINGS = ["lanterns", "workshop", "lift", "teahouse", "bathhouse", "forge", "stampoffice", "assayoffice", "storehouse", "carpenter", "toolmaker",
             "herbgarden", "observatory", "glassworks", "pottery", "windmill", "fishmarket", "boathouse", "pagoda", "festivalhall", "shrine"]

# Charms: a second or so of each place, in the instrument its layer plays, for finding or wearing its stamp.

CHARMS = {
    "japan": ("koto", [69, 70, 74, 79], .11), "iceland": ("glass", [74, 81, 86], .16), "antarctica": ("glass", [86, 93, 98, 93], .10),
    "jordan": ("oud", [62, 66, 67, 69], .10), "egypt": ("oud", [57, 62, 63, 66, 69], .085), "morocco": ("oud", [62, 69, 67, 66, 62], .085),
    "australia": ("kalimba", [62, 62, 69, 74], .13), "madagascar": ("valiha", [67, 74, 77, 79, 82], .08), "botswana": ("kalimba", [67, 70, 74, 70, 79], .10),
    "tanzania": ("marimba", [62, 67, 70, 74, 79], .08), "ireland": ("harp", [67, 74, 72, 70, 74], .10), "scotland": ("whistle", [74, 72, 74], .15),
    "rapanui": ("pot", [62, 67, 70], .17), "chile": ("whistle", [67, 74, 79], .14), "italy": ("mandolin", [74, 79], .22),
}


def charm(place):
    kind, notes, gap = CHARMS[place]
    play = {"koto": lambda n: s.koto(n, 3, .75), "glass": lambda n: s.glass(n, .7), "oud": lambda n: s.oud(n, 2.2, .75), "kalimba": lambda n: s.kalimba(n, .75),
            "valiha": lambda n: s.valiha(n, vel=.8), "marimba": lambda n: s.marimba(n, .75), "harp": lambda n: s.harp(n, 4, .75),
            "whistle": lambda n: layers(1.2, (s.flute(n, .34, .7, .2, -40, flick=200), 1), (s.harp(n, 2, .6), .6)), "pot": lambda n: s.marimba(n, .7) + .8 * np.pad(s.pot(.6, s.hz(n) / 3), (0, int(.9 * SR))),
            "mandolin": lambda n: s.mandolin(n, .2 if n == 74 else .7) * 2}[kind]
    parts = [(gap * k, play(n), .5) for k, n in enumerate(notes)]
    return tune(1.8, parts + [(gap * len(notes), s.glass(notes[-1] + 12 if notes[-1] < 90 else notes[-1], .45), .22)], 1.5, .24)


def charm_off():
    return tune(.7, [(0, s.koto(74, 2, .5), .5), (.1, s.koto(67, 2, .45), .5)], .8, .15)


def ability(r):
    """A tool that changes everything: a slow turn of light, then an open chord with the village tune's first notes."""
    run = [(.07 * k, s.harp(n, 4, .5 + .03 * k), .35) for k, n in enumerate([50, 57, 62, 67, 69, 74, 79])]
    hit = [(.75, s.koto(n, 4, .85), .4) for n in (50, 62, 69, 74)] + [(.75, s.drum(62, .8, 1.8, .4, decay=1.2), .5), (.75, s.bowl(74, .8, 5), .4)]
    tail = [(1.15, s.koto(70, 3, .7), .4), (1.35, s.koto(69, 3, .65), .4), (1.55, s.koto(74, 4, .85), .45)] + chime([86, 91, 93, 98], 1.6, .12)
    return tune(4.0, run + hit + tail, 2.4, .3)


# Menus, the stamp book and the shop. Paper, wood and cloth.


def page(r):
    v = r.uniform(.9, 1.1)
    x = swish(r, .34, 1500 * v, 7000, .65)
    put(x, burst(r, 900, 4500, .008), .27, .6)
    return x


def book(r, opening):
    flop = layers(.3, (thud(r, 150 if opening else 125, .03), .9), (burst(r, 400, 2200, .016), .9))
    if opening:
        return tune(.95, [(0, swish(r, .3, 900, 4500, .7), .7), (.27, flop, .7), (.36, swish(r, .3, 1800, 7500, .4), .35), (.42, s.koto(74, 2, .4), .3)], .5, .08)
    return tune(.6, [(0, swish(r, .22, 1000, 4500, .8), .6), (.2, flop, 1.0)], .4, .06)


def menu(kind):
    r = s.rng(f"menu {kind}")
    dur, parts = {
        "open": lambda: (.5, [(0, swish(r, .22, 700, 3200, .6), .45), (.12, s.marimba(74, .6, .4), .6), (.19, s.marimba(81, .6, .4), .5)]),
        "close": lambda: (.45, [(0, s.marimba(81, .55, .4), .5), (.07, s.marimba(74, .55, .4), .6), (.05, swish(r, .22, 600, 2600, .3), .4)]),
        "back": lambda: (.22, [(0, s.marimba(74, .6, .2), .7), (0, burst(r, 700, 2400, .004), .4)]),
        "select": lambda: (.3, [(0, s.marimba(81, .7, .3), .7), (.05, s.marimba(86, .6, .25), .5)]),
        "slide": lambda: (.09, [(0, s.marimba(91, .5, .09), .5), (0, burst(r, 1500, 5000, .002), .4)]),
        "on": lambda: (.3, [(0, wood(r, 700, .7), .6), (.04, s.marimba(86, .6, .25), .5)]),
        "off": lambda: (.3, [(0, wood(r, 560, .7), .6), (.04, s.marimba(74, .6, .25), .5)]),
        "refused": lambda: (.35, [(0, wood(r, 260, .8), .7), (.11, wood(r, 230, .7), .7)]),
    }[kind]()
    return tune(dur, parts, .35, .05)


def game_start(r):
    """Leaving the title: a drum, a rising strum and the bowl opening up."""
    parts = [(0, s.drum(60, .8, 2, .4, decay=1.3), .7), (0, s.bowl(62, .8, 6), .4)]
    parts += [(.05 * k, s.koto(n, 4, .55 + .04 * k), .36) for k, n in enumerate([50, 57, 62, 67, 69, 74, 79])]
    return tune(3.4, parts + chime([86, 91, 98], .5, .15), 2.6, .3)


def shop(kind):
    r = s.rng(f"shop {kind}")
    dur, parts = {
        "open": lambda: (1.5, [(0, creak(r, .4, 420), .4), (.3, metal(r, 2350, .6), .3), (.42, metal(r, 2800, .6), .28), (.62, metal(r, 2350, .5), .18)]),
        "close": lambda: (1.0, [(0, metal(r, 2800, .4), .22), (.1, metal(r, 2350, .4), .2), (.35, wood(r, 300), .8)]),
        "buy": lambda: (1.3, [(.05 * k, metal(r, r.uniform(3100, 5000), .2), .22) for k in range(5)] + [(.36, s.koto(67, 2, .7), .4), (.46, s.koto(74, 2, .75), .45), (.56, s.koto(79, 2, .8), .45)]),
    }[kind]()
    return tune(dur, parts, .7, .1)


def tool_made(r):
    """A better tool: two strokes on the anvil, a long edge drawn, and it shines."""
    parts = [(0, metal(r, 1150, .5), .5), (0, thud(r, 170, .03), .7), (.26, metal(r, 1150, .6), .6), (.26, thud(r, 170, .03), .8)]
    parts += [(.55, swish(r, .45, 3000, 9500, .8), .5), (.95, metal(r, 2320, 1.1), .32)]
    return tune(2.4, parts + chime([74, 79, 81, 86], .95, .07, .7, .35), 1.4, .2)


def message(r):
    return tune(.8, [(0, swish(r, .2, 1500, 6000, .5), .3), (.08, s.harp(79, 2, .6), .5), (.2, s.harp(86, 2, .6), .45)], .8, .14)


for _b in BUILDINGS:
    _add(f"repair_{_b}", lambda b=_b: building(b), -8)
for _p in CHARMS:
    _add(f"charm_{_p}", lambda p=_p: charm(p), -9)
_add("charm_off", charm_off, -13)
_add("found_ability", lambda: ability(s.rng("ability")), -5)
for _k in range(5):
    _add(f"found_elara_{_k + 1}", lambda k=_k: elara_in(k), -6)
for _i in (1, 2, 3):
    _add(f"elara_meow_{_i}", lambda i=_i: meow(i), -12)
_add("elara_chirrup", chirrup, -13)
_add("finn_toy", lambda: finn_toy(s.rng("rattle")), -14)
_add("finn_steps", lambda: finn_steps(s.rng("toddler")), -15)
_add("finn_music_box", finn_box, -10)
for _i in (1, 2, 3):
    _add(f"page_turn_{_i}", lambda i=_i: page(s.rng(f"page{i}")), -16)
_add("book_open", lambda: book(s.rng("book"), True), -12)
_add("book_close", lambda: book(s.rng("book shut"), False), -13)
for _k, _p in [("open", -14), ("close", -15), ("back", -15), ("select", -13), ("slide", -20), ("on", -15), ("off", -15), ("refused", -13)]:
    _add(f"menu_{_k}", lambda k=_k: menu(k), _p)
_add("game_start", lambda: game_start(s.rng("start")), -5)
for _k, _p in [("open", -13), ("close", -14), ("buy", -9)]:
    _add(f"shop_{_k}", lambda k=_k: shop(k), _p)
_add("tool_made", lambda: tool_made(s.rng("tool")), -7)
_add("message", lambda: message(s.rng("message")), -13)
for _w in PEOPLE:
    for _g in ("hello", "hum", "ask", "thanks", "laugh", "wonder"):
        _add(f"villager_{_w}_{_g}", lambda w=_w, g=_g: villager(w, g), -13 if _g != "hum" else -16)
