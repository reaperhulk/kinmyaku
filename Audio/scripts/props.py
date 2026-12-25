"""Things in the scenery that move: chimes, bells, fires, water and cloth. Also the five arches between the layers.

Play these where the thing stands, quieter with distance. The steady ones are loops, and their names end in _loop.
"""
import numpy as np

import synth as s
from effects import _add, bubbles, burst, chips, crumbs, layers, put, thud, tune, wide
from ground import crack, crunch, ring, sum_at, tear, tiles
from neighbours import creak, metal, pour, swish, voice, wood
from synth import SR, band, seconds

LOOPS = {}


def once(name, peak, takes=1):
    """Registers a sound that plays once. With several takes, the files are numbered."""
    def keep(make):
        for i in range(1, takes + 1):
            _add(f"{name}_{i}" if takes > 1 else name, lambda i=i: make(s.rng(f"{name} {i}")), peak)
        return make
    return keep


def steady(name, length, peak):
    def keep(make):
        def render():
            loop = s.Loop(length * SR)
            x = make(s.rng(name), loop, length)
            return loop.dry[0] + (0 if x is None else x)
        _add(name, render, peak, True)
        return make
    return keep


def flutter(r, dur, lo, hi, rate):
    """Cloth or paper in the wind."""
    x = np.zeros(int((dur + .15) * SR))
    at = 0.0
    while at < dur:
        put(x, swish(r, r.uniform(.06, .12), lo, hi, .3), at, r.uniform(.4, 1) * np.sin(np.pi * (at + .03) / (dur + .06)))
        at += r.uniform(.7, 1.3) / rate
    return x


def skin(r):
    """The part of a big drum that a phone can play: the slap, and the head ringing above its note."""
    return layers(.5, (s.modal([1, 1.36, 1.87, 2.4], [1, .7, .5, .3], [.32, .24, .18, .12], 330, .45, r, .01), .6), (burst(r, 300, 1800, .022), 1.0))


def shape(low, high):
    return lambda f: (f > 30) / (1 + (low / np.maximum(f, 1)) ** 4) ** .5 / (1 + (f / high) ** 4) ** .5 / np.maximum(f, 40) ** .35


# The village

for _k, _notes in enumerate(([93, 98], [98, 91, 93], [93]), 1):
    _add(f"wind_chime_{_k}", lambda notes=_notes: tune(2.6, [(.31 * k, s.glass(n, .55 - .1 * k), .5) for k, n in enumerate(notes)], 1.4, .2), -18)


@once("carp_flap", -20, 3)
def _(r): return flutter(r, .7, 250, 1700, 11)


@once("cloth_flap", -21, 2)
def _(r): return flutter(r, .5, 500, 3200, 14)


@once("pinwheel", -22)
def _(r): return s.fade(flutter(r, 1.3, 1200, 5200, 26), .1, .5)


@once("lift_wheel", -18)
def _(r): return sum_at([(0, creak(r, 1.1, 420, 24), .8)] + [(.18 * k, wood(r, 820, .4), .4) for k in range(6)], 1.4)


@once("boat_rocks", -17, 2)
def _(r): return sum_at([(0, creak(r, .9, 270, 16), .7), (.25, bubbles(r, .9, 12, 420, 1100), .6), (.3, swish(r, .8, 350, 1800, .3), .4)], 1.4)


@once("scale_tips", -19)
def _(r): return sum_at([(0, metal(r, 1650, .7), .5), (.24, metal(r, 1560, .5), .3), (.02, creak(r, .3, 900, 40), .15)], 1.1)


@once("festival_drum", -10)
def _(r): return tune(1.8, [(0, s.drum(60, .95, 1.6, .5, decay=1.1), .5), (0, skin(r), .9), (0, wood(r, 520, .5), .3)], 1.2, .14)


@steady("windmill_loop", 6, -18)
def _(r, loop, n):
    for k in range(5):  # one sail passing every 1.2 seconds
        loop.add(swish(r, 1.0, 220, 1300, .5), 1.2 * k * SR, 1.0)
        loop.add(creak(r, .4, 360 + 25 * (k % 2), 22), (1.2 * k + .5) * SR, .22)


@steady("spring_loop", 5, -20)
def _(r, loop, n):
    for k in range(420):
        loop.add(s.drip(np.exp(r.uniform(np.log(380), np.log(1700))), r.uniform(.15, .8), seed=k), r.uniform(0, n) * SR, .4)
    return s.looping_noise(n * SR, "spring", shape(700, 3200)) * .035


# Cedar Roots


@once("deer_scarer", -13)
def _(r):
    """A bamboo spout fills, tips, and knocks on its stone."""
    return tune(1.9, [(0, pour(r, .5, 700, 1300), .35), (.62, s.marimba(62, .9, .5), .8), (.62, wood(r, 640), .5), (1.0, s.marimba(62, .4, .4), .22)], 1.1, .16)


@once("bamboo_knocks", -18, 3)
def _(r): return sum_at([(at, s.marimba(int(n), v, .4), .7) for at, n, v in zip(np.cumsum(r.uniform(.05, .28, 4)), r.choice([62, 67, 69, 74], 4), r.uniform(.3, .8, 4))], 1.4)


@once("shrine_bell", -15)
def _(r): return tune(1.5, [(.07 * k + r.uniform(0, .02), metal(r, r.uniform(1700, 2700), .3), .3 * (1 - .06 * k)) for k in range(10)], 1.0, .15)


@once("wish_plaques", -19, 2)
def _(r): return sum_at([(at, wood(r, r.uniform(700, 1200), .5), r.uniform(.3, .9)) for at in np.sort(r.uniform(0, .5, 7))], .8)


@once("well_bucket", -15)
def _(r): return tune(2.2, [(0, creak(r, .8, 480, 20), .5), (1.0, layers(.3, (thud(r, 150, .04), .8), (burst(r, 400, 2200, .03), .8)), .8), (1.03, bubbles(r, .9, 20, 350, 1000), .7)], 1.8, .3)


@once("umbrella_opens", -16)
def _(r): return sum_at([(0, flutter(r, .16, 700, 4200, 40), .6), (.18, layers(.2, (thud(r, 210, .02), .8), (burst(r, 500, 3000, .02), 1.0)), .9), (.2, wood(r, 900, .4), .4)], .5)


@once("paper_cranes", -23, 2)
def _(r): return flutter(r, .8, 1800, 7000, 18)


@once("mushroom_glows", -20)
def _(r): return tune(1.8, [(.09 * k, s.kalimba(n, .5), .4) for k, n in enumerate((74, 81, 86))], 1.8, .3)


@steady("waterfall_loop", 7, -15)
def _(r, loop, n):
    for k in range(260):
        loop.add(s.drip(np.exp(r.uniform(np.log(500), np.log(2200))), r.uniform(.2, .9), seed=k), r.uniform(0, n) * SR, .22)
    slow = s.looping_noise(n * SR, "fall sway", lambda f: (f > 0) * (f < 3))
    return s.looping_noise(n * SR, "fall", shape(420, 4200)) * (1 + .12 * np.clip(slow, -2, 2)) * .16


@steady("rain_drips_loop", 9, -20)
def _(r, loop, n):
    """Seepage under the village on a wet day."""
    for k in range(16):
        loop.add(s.drip(s.hz([74, 79, 81, 86][r.integers(4)]) * 2, r.uniform(.3, .9), seed=k), r.uniform(0, n) * SR, .8)
    for k in range(90):
        loop.add(s.drip(r.uniform(700, 1700), r.uniform(.1, .5), seed=k), r.uniform(0, n) * SR, .25)


# Fire and Ice


@once("ice_chimes", -18, 3)
def _(r): return tune(2.2, [(at, s.glass(int(n), v), .35) for at, n, v in zip(np.sort(r.uniform(0, .9, 5)), r.choice([91, 93, 98, 103, 105], 5), r.uniform(.3, .7, 5))], 2.4, .32)


@once("ice_sings", -19, 3)
def _(r): return tune(2.4, [(0, crack(r, r.uniform(420, 640), .9), .8), (r.uniform(.12, .3), crack(r, r.uniform(500, 800), .7), .35)], 3.0, .5)


@once("lava_blob", -17, 3)
def _(r):
    t = seconds(.45)
    f = r.uniform(170, 260) * (1 + 1.1 * (t / .45) ** .6)
    return layers(.6, (s.fade(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / .45) * np.exp(-t / .12), .003, .1), 1.0), (burst(r, 350, 1600, .03), .45), (crunch(r, .3, 14, 1800, 5000), .3))


@once("weather_cups", -21)
def _(r): return s.fade(sum_at([(.21 * k, creak(r, .16, 1150 + 60 * (k % 2), 45), .6) for k in range(7)], 1.6), .1, .4)


@once("aurora", -22)
def _(r): return s.fade(wide(5.5, [(.35 * k, s.pad(n, 4.2, seed="aurora", attack=1.8, release=2.2), .14) for k, n in enumerate((74, 81, 86))] + [(.5 + .4 * k, s.glass(n, .3), .10) for k, n in enumerate((98, 93, 103, 98, 105))], 4.0, .4)[0], .3, 1.5)


@steady("lava_loop", 8, -17)
def _(r, loop, n):
    """Thick and slow. It mutters rather than hisses, because hissing means a vent."""
    for k in range(46):
        t = seconds(.4)
        f = r.uniform(180, 380) * (1 + .8 * (t / .4) ** .6)
        loop.add(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / .4) * np.exp(-t / .1), r.uniform(0, n) * SR, r.uniform(.2, .8))
    for k in range(70):
        loop.add(burst(r, 1500, 5000, .004, .03), r.uniform(0, n) * SR, r.uniform(.05, .3))
    return s.looping_noise(n * SR, "lava", shape(160, 620)) * .10


# Rose City


@steady("fire_loop", 7, -18)
def _(r, loop, n):
    """A torch, a brazier or a camp fire."""
    for k in range(120):
        f = np.exp(r.uniform(np.log(900), np.log(5000)))
        loop.add(burst(r, f * .6, f * 1.5, r.uniform(.002, .008), .06), r.uniform(0, n) * SR, r.uniform(.1, 1) ** 2 * 1.3)
    slow = s.looping_noise(n * SR, "flame", lambda f: (f > 0) * (f < 9))
    return s.looping_noise(n * SR, "burn", shape(280, 1100)) * (1 + .35 * np.clip(slow, -2, 2)) * .07


@steady("fountain_loop", 6, -18)
def _(r, loop, n):
    for k in range(700):
        loop.add(s.drip(np.exp(r.uniform(np.log(800), np.log(3000))), r.uniform(.15, .8), seed=k), r.uniform(0, n) * SR, .35)
    return s.looping_noise(n * SR, "fountain", shape(1300, 5200)) * .035


@steady("sand_fall_loop", 5, -23)
def _(r, loop, n):
    slow = s.looping_noise(n * SR, "sand sway", lambda f: (f > 0) * (f < 6))
    return s.looping_noise(n * SR, "sand fall", shape(2400, 8500)) * (1 + .15 * np.clip(slow, -2, 2)) * .1


@once("lamp_catches", -16)
def _(r): return sum_at([(0, chips(r, .03, 3, 2200, 4200, .03), .5), (.12, swish(r, .5, 350, 2400, .12), .8), (.2, s.glass(81, .3, .8), .12)], .9)


@once("tea_poured", -17)
def _(r): return sum_at([(0, pour(r, 1.5, 700, 1700), .8), (1.62, s.glass(93, .5, .8), .25)], 2.2)


@once("camel_grumbles", -17)
def _(r): return tune(1.2, [(0, voice(43, .85, [0, 4, 2, -3], "uoau", .72, .2, 2.2, "camel", [.5, 1, .9, .3]), .8)], .9, .12)


@once("brass_star", -19, 2)
def _(r): return tune(1.8, [(at, metal(r, f, .7), .3) for at, f in zip((0, .13, .31), r.uniform(1400, 2700, 3))], 1.8, .24)


# Red Earth


@once("windpump", -18)
def _(r): return sum_at([(0, creak(r, .7, 620, 20), .6), (.75, metal(r, 480, .25), .35), (1.0, creak(r, .5, 560, 18), .4), (1.55, metal(r, 480, .25), .25)], 2.0)


@once("tank_drip", -20, 3)
def _(r): return tune(1.0, [(0, s.drip(r.uniform(520, 760), .8), .7), (0, metal(r, r.uniform(700, 820), .3), .10)], 1.6, .35)


@once("gourds_knock", -18, 2)
def _(r): return sum_at([(at, s.pot(v, int(f)), .7) for at, v, f in zip(np.sort(r.uniform(0, .5, 4)), r.uniform(.3, .7, 4), r.uniform(130, 210, 4))], 1.2)


@once("seed_pods", -21, 2)
def _(r): return sum_at([(at, s.shaker(v, k), .8) for k, (at, v) in enumerate(zip(np.sort(r.uniform(0, .6, 6)), r.uniform(.2, .8, 6)))], .9)


@once("tyre_swing", -19)
def _(r): return sum_at([(0, creak(r, .8, 330, 15), .7), (1.1, creak(r, .7, 300, 15), .5)], 1.9)


@once("elephant_rumbles", -16)
def _(r): return tune(1.9, [(0, voice(38, 1.5, [0, 2, 3, 0, -2], "uuoou", .62, .1, 2.0, "elephant", [.4, 1, 1, .8, .2]), .8)], 1.4, .2)


@once("truck_ticks", -21)
def _(r): return sum_at([(at, metal(r, 1900 + 90 * k, .07), .5) for k, at in enumerate((0, .55, 1.2))], 1.5)


@once("billy_boils", -20)
def _(r): return sum_at([(0, bubbles(r, 1.4, 46, 500, 1300, .02, .6), .7), (.3, sum_at([(.11 * k, metal(r, 1500, .05), .3) for k in range(8)], 1.0), .4)], 1.5)


@once("opal_shimmers", -20)
def _(r): return tune(2.0, [(.07 * k, s.warp(s.glass(n, .45), np.full(4 * SR, d)), .3) for k, (n, d) in enumerate([(91, 0), (91, 16), (98, 0), (98, 14), (103, 8)])], 2.4, .34)


# Edge of the Sea


@once("buoy_bell", -17, 2)
def _(r): return tune(2.8, [(0, metal(r, 740, 1.8, 1, 2.2), .5), (r.uniform(.5, .9), metal(r, 740, 1.5, .6, 2.0), .4)], 2.4, .3)


@once("harp_brushed", -17)
def _(r): return tune(2.8, [(.05 * k, s.harp(n, 3, .5), .35) for k, n in enumerate((62, 67, 69, 74, 79, 81, 86))], 2.0, .24)


@once("bagpipe_sighs", -17)
def _(r):
    """Somebody has left them under a rock, and they still have a little air in them."""
    x = s.flute(62, 1.3, .7, .15, -260, 6, reed=.6)
    return tune(1.8, [(0, s.fade(s.warp(x, np.interp(np.arange(len(x)) / SR, [0, .5, .9, 1.3], [-200, 0, 0, -500])), .01, .25), .7)], 1.0, .14)


@once("shell_bunting", -20, 2)
def _(r): return sum_at([(at, tiles(r, .03, 2, 1800, 4200, .7), .8) for at in np.sort(r.uniform(0, .7, 6))], 1.1)


@once("glass_floats", -19, 2)
def _(r): return sum_at([(at, ring(r, f, [1, 2.7, 5.1], [.2, .1, .05], .3), .6) for at, f in zip((0, .16, .47), r.uniform(900, 1500, 3))], .9)


@once("clam_opens", -16)
def _(r): return tune(1.8, [(0, creak(r, .5, 340, 18), .5), (.35, bubbles(r, .8, 16, 500, 1500), .6), (.55, s.glass(86, .5), .25), (.68, s.glass(93, .5), .22)], 1.6, .22)


@once("chest_opens", -14)
def _(r): return tune(2.2, [(0, wood(r, 420), .7), (.1, creak(r, .7, 380, 24), .7), (.75, wood(r, 330, .6), .5)] + [(.8 + .07 * k, s.glass(n, .55), .22) for k, n in enumerate((81, 86, 91, 93))], 1.3, .18)


@once("ship_wheel", -18)
def _(r): return sum_at([(.13 * k, wood(r, 700 - 25 * k, .6), .5) for k in range(7)] + [(0, creak(r, .9, 360, 18), .5)], 1.3)


@once("lighthouse_horn", -20)
def _(r):
    x = sum(s.fade(np.sin(2 * np.pi * s.hz(n) * k * seconds(2.2)) / k ** 1.3, .25, .7) for n in (50, 57) for k in range(1, 9))
    return tune(4.0, [(0, x, .3)], 3.6, .5)


@once("sheep_bleats", -17, 2)
def _(r):
    dur = r.uniform(.55, .75)
    x = voice(int(r.integers(57, 61)), dur, [0, 3, 2, -1], "eaae", .95, .1, 1.2, f"sheep{dur}", [.6, 1, .9, .3])
    return tune(1.2, [(0, x * (1 - .45 * (.5 + .5 * np.sin(2 * np.pi * 9.5 * seconds(dur)[:len(x)]))), .8)], .8, .1)


@once("highland_cow", -16)
def _(r): return tune(2.0, [(0, voice(43, 1.35, [-2, 2, 3, 1, -2], "muoou", .74, .1, 1.0, "cow", [.4, .9, 1, .8, .2]), .8)], 1.4, .16)


@once("whale_song", -19, 2)
def _(r):
    up = r.random() < .5
    pitch = [0, 1, 7, 12, 10] if up else [12, 11, 5, 3, 0]
    return tune(5.0, [(0, voice(48, 3.0, pitch, "uuouu", .8, .02, 0, f"whale{up}", [.2, .8, 1, .7, .1]), .7)], 5.0, .7)


@once("bubbles_rise", -19, 3)
def _(r): return bubbles(r, 1.0, 14, 500, 1700, .0, .5)


@steady("kelp_loop", 8, -24)
def _(r, loop, n):
    slow = s.looping_noise(n * SR, "kelp sway", lambda f: (f > 0) * (f < .6))
    for k in range(22):
        loop.add(s.drip(r.uniform(500, 1400), r.uniform(.2, .7), seed=k), r.uniform(0, n) * SR, .3)
    return s.looping_noise(n * SR, "kelp", shape(280, 1100)) * (1 + .5 * np.tanh(slow)) * .1


# The Seam


@once("shards_chime", -18, 3)
def _(r): return tune(2.2, [(at, ring(r, f, [1, 2.32, 4.25], [.6, .35, .2], .8, .01), .35) for at, f in zip(np.sort(r.uniform(0, .7, 4)), s.hz(1) * 0 + np.array([s.hz(int(n)) for n in r.choice([86, 91, 93, 98], 4)]))], 3.0, .34)


@once("candle_lit", -18)
def _(r): return tune(1.6, [(0, swish(r, .3, 700, 3600, .12), .7), (.1, s.bowl(81, .35, 2.5), .25)], 2.4, .3)


@once("gold_mote", -23, 3)
def _(r): return tune(1.4, [(0, s.glass(int(r.choice([98, 103, 105])), .35), .4)], 3.0, .5)


@once("pillar_mended", -12)
def _(r):
    """One of the hall's five pillars lighting up."""
    parts = [(.07 * k, s.koto(n, 3.5, .5, seed="pillar"), .36) for k, n in enumerate((50, 57, 62, 69, 74))]
    return wide(4.2, parts + [(.4, s.bowl(62, .8, 6), .45), (.4, s.drum(62, .6, 1.4), .4)] + [(.5 + .12 * k, s.glass(n, .55), .2) for k, n in enumerate((86, 93, 98))], 3.6)


@steady("gold_fall_loop", 8, -20)
def _(r, loop, n):
    for k in range(150):
        note = [86, 91, 93, 98, 103, 105][r.integers(6)]
        loop.add(s.glass(note, r.uniform(.1, .5), 1.2, seed=k), r.uniform(0, n) * SR, .10)
    return s.looping_noise(n * SR, "gold", shape(600, 3000)) * .05


# Finn's room


@once("mobile_turns", -19)
def _(r): return tune(3.0, [(.42 * k, s.glass(n, .45, seed="box"), .35) for k, n in enumerate((86, 81, 79, 86, 91))], 1.6, .24)


@once("toy_train", -15)
def _(r):
    whistle = sum(s.flute(n, .32, .7, .3, 0, 0) for n in (81, 86))
    return sum_at([(.17 * k, wood(r, 900 if k % 2 else 760, .5), .5) for k in range(8)] + [(1.45, whistle, .25), (1.85, whistle, .22)], 2.4)


@once("toy_ball", -15)
def _(r): return sum_at([(at, layers(.2, (thud(r, 240, .03), 1.0), (s.drip(420, .5), .5)), v) for at, v in ((0, 1), (.42, .7), (.72, .48), (.93, .3), (1.07, .2))], 1.4)


@once("blocks_tumble", -14)
def _(r): return sum_at([(at, wood(r, r.uniform(650, 1250), .7), r.uniform(.5, 1)) for at in (0, .07, .12, .2, .31, .36, .5, .7)], 1.0)


@once("star_lamp", -17)
def _(r): return tune(2.0, [(0, wood(r, 1100, .3), .4)] + [(.08 + .1 * k, s.glass(n, .5, seed="box"), .3) for k, n in enumerate((79, 86, 91))], 1.6, .24)


# The arches where one layer meets the next: the instrument being left, then the one ahead.

GATES = {  # into Fire and Ice, Rose City, Red Earth, Edge of the Sea and the Seam
    1: [(s.koto, 62, 0), (s.koto, 69, .18), (s.glass, 81, .42), (s.glass, 86, .58), (s.glass, 93, .76)],
    2: [(s.glass, 86, 0), (s.glass, 81, .18), (s.oud, 62, .42), (s.oud, 66, .56), (s.oud, 69, .72)],
    3: [(s.oud, 57, 0), (s.oud, 62, .16), (s.kalimba, 69, .40), (s.kalimba, 74, .56), (s.kalimba, 81, .74)],
    4: [(s.kalimba, 74, 0), (s.kalimba, 69, .16), (s.harp, 62, .40), (s.harp, 74, .54), (s.harp, 79, .68), (s.harp, 86, .84)],
    5: [(s.harp, 74, 0), (s.harp, 69, .16), (s.koto, 62, .40), (s.bowl, 74, .56), (s.koto, 79, .56), (s.glass, 86, .74), (s.glass, 93, .92)],
}


def gate(k):
    r = s.rng(f"gate {k}")
    parts = [(at + .1, play(n, vel=.65), .4) for play, n, at in GATES[k]]
    t = seconds(1.8)
    air = band(r.standard_normal(len(t)), 300, 1600) * np.sin(np.pi * t / 1.8) ** 2
    return wide(4.0, parts + [(0, s.bowl(50, .7, 6), .4), (0, air, .16), (.1, s.drum(62, .5, 1.4), .35)], 3.0)


for _k in GATES:
    _add(f"gate_{_k}", lambda k=_k: gate(k), -13)


# Hand-made rooms: stepping into one, and taking what it hides.


@once("room_entered", -17)
def _(r): return tune(2.4, [(0, s.bowl(69, .5, 4), .35), (.12, s.kalimba(74, .5), .4), (.3, s.kalimba(75, .45), .35), (.52, s.kalimba(81, .5), .35)], 2.6, .36)


@once("room_solved", -9)
def _(r): return wide(3.0, [(.09 * k, s.koto(n, 3, .7, seed="solved"), .4) for k, n in enumerate((62, 67, 69, 74, 79))] + [(.5, s.glass(n, .6), .24) for n in (86, 91)] + [(.5, s.bowl(74, .7, 4), .35)], 2.0)
