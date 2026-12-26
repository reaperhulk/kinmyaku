"""The places behind the doorways in the street, and the promises that lead there.

The Lantern Path, the hot spring, the climbing kiln and the cave by the sea each have air, `ambient_<place>`, and a
piece of music that plays alone, `music_<place>`. The five stone lanterns sing the village tune, one more note each.
"""
import numpy as np

import ambience
import music as m
import synth as s
from ambience import Place, surf, trickle
from districts import scattered
from effects import _add, bubbles, burst, chips, crumbs, layers, thud, tune, wide
from ground import ring, sum_at, tear
from music import Part, held
from neighbours import chime, creak, metal, swish, wood
from pieces import HOME, PIECES, SECOND, THIRD, line, low
from synth import SR, seconds

# Air


def flames(p, count, gain, pan):
    """Small flames moving in still air: soft flutters, never a hiss."""
    for at in p.times(count, 1):
        p.put(at, swish(p.r, p.r.uniform(.25, .6), 260, 1300, .3), gain * p.r.uniform(.4, 1), pan + p.r.normal(0, .3), .5)


def lantern_path():
    """An old stair under the village: slow drops in a long dark, a small flame, and the stream passing overhead."""
    p = Place("lantern path", 78)
    p.air("draught", 180, 900, .014, .1, .3)
    trickle(p, 420, 420, 1300, .016, -.6, 1.4)
    for at in p.times(22, 1.8):
        f = s.hz([74, 79, 81, 86, 69][p.r.integers(5)])
        for j in range(p.r.integers(1, 3)):
            p.put(at + .27 * j, s.drip(f, .8 * .5 ** j, seed=int(at * 10)), .055, p.r.uniform(-.9, .9), 1.8)
    flames(p, 26, .020, .3)
    scattered(p, 5, 11, lambda k: s.bowl([50, 57, 62, 55, 50][k], .4, 8), .016, [-.4, .5], 1.6)
    return p, ("old stair", 4.6, 2400, .05)


def hot_spring():
    """Warm water finding its way over stones, fat slow bubbles, and a bamboo spout."""
    p = Place("hot spring", 72)
    p.air("vapour", 200, 1000, .012, .4)
    trickle(p, 2300, 420, 1700, .030, -.3)
    trickle(p, 700, 260, 700, .040, .4)
    for at in p.times(12, 3):  # a bubble comes up from the deep
        for j in range(p.r.integers(2, 6)):
            p.put(at + .11 * j, s.drip(p.r.uniform(230, 420), .8, seed=int(at) + j), .085, .25 + p.r.normal(0, .2), .5)
    for at in p.times(5, 11):
        p.put(at, s.marimba(62, .8, .5), .055, -.65, .8)
        p.put(at + .02, wood(p.r, 640, .5), .03, -.65, .8)
    scattered(p, 5, 9, lambda k: s.glass([86, 93, 91, 98, 86][k], .4, 3), .022, [.6, -.2], .9)
    return p, ("bath cave", 2.4, 2600, .035)


def climbing_kiln():
    """Fire deep in brick. It mutters and ticks, and now and then a glaze pings as it settles."""
    p = Place("climbing kiln", 76)
    p.air("fire", 110, 620, .040, .55)
    for _ in range(560):
        f = np.exp(p.r.uniform(np.log(700), np.log(3200)))
        p.put(p.r.uniform(0, p.length), burst(p.r, f * .7, f * 1.4, p.r.uniform(.002, .006), .05), .10 * p.r.uniform(.1, 1) ** 2, p.r.normal(0, .3), .3)
    flames(p, 40, .034, 0)
    for at in p.times(18, 2):
        p.put(at, ring(p.r, p.r.uniform(1900, 3300), [1, 2.32, 4.25], [.5, .3, .15], .7), .018, p.r.uniform(-.8, .8), 1.0)
    scattered(p, 6, 8, lambda k: s.pot(.5, [96, 120, 104, 132, 110, 124][k]), .040, [-.6, .5], .5)
    return p, ("brick vault", 1.6, 1900, .02)


def tide_cave():
    """The sea breathing in and out of a cave, and shells rolling back with every wave."""
    p = Place("tide cave", 84)
    p.air("wind", 180, 900, .012, .15, .4)
    for at in p.times(11, 5):
        p.put(at, surf(p.r, p.r.uniform(5, 7), 110, 2300, .4), .17, send=.8)
        for _ in range(26):  # what the water drags with it
            p.put(at + 3.1 + p.r.beta(2, 3) * 2.4, ring(p.r, p.r.uniform(1500, 3600), [1, 1.9, 3.1], [.05, .03, .02], .09), .020 * p.r.uniform(.2, 1), p.r.uniform(-.8, .8), .6)
    for at in p.times(24, 1.5):
        p.put(at, s.drip(s.hz([74, 77, 79, 82, 86][p.r.integers(5)]), .7, seed=int(at * 10)), .045, p.r.uniform(-.9, .9), 1.5)
    trickle(p, 500, 420, 1500, .020, .5, .9)
    return p, ("sea cave", 3.8, 3000, .045)


for _make in (lantern_path, hot_spring, climbing_kiln, tide_cave):
    ambience.PLACES[f"ambient_{_make.__name__}"] = lambda make=_make: (lambda p, space: (p, s.room(*space)))(*make())


# Music, 64 beats each

TELLER = line(["50 57 62:2 63 62 57:2", "55:2 58 57:1/2 55:1/2 51:2 -:2", "60:2 63 62 60:2 55:2", "57:2 58 57 54:2 50:2",
               "62:2 67 63 62:2 58:2", "63:2 62 58 55:2 -:2", "62 67 70:2 69 67 62:2", "57 58 57 54 50:3 -"])
PATH = line(["-:8", "-:6 74 70", "67:4 -:4", "-:4 69 70 74:2", "75:3 74 70 67:3", "-:8", "74:3 72 70 69 67:2", "66:3 67 62:3 -"])


def path_music():
    """An old story, told by one low string in the dark. Whoever listens answers on a flute, and the lanterns hang above."""
    p = Part("lantern path", 64, m.CHORDS[:8])
    p.pads(.032, octave=-12, send=.7, notes=slice(1, 3), rolloff=1.7, attack=3, release=3.2)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        p.at(at, s.bowl([50, 55][i % 2], .6), .09, -.3, .9)
        for note in (low(root) + 12, low(root) + 19 if root != 39 else 58):
            p.at(at, s.choir(note, held(7.4) + .8, seed="long ago"), .055, send=.9, loose=.03)
        p.at(at, s.drum(54, .5, 2.0, .10, .2, 1.4, seed="heart"), .28, 0, .4)
        p.at(at + 1.5, s.drum(54, .3, 2.0, .10, .2, 1.4, seed="heart"), .28, 0, .4)
        for k in range(5):  # five lanterns, one after the other
            p.at(at + 3 + k, s.glass([chord[1], chord[2], chord[3], chord[2], chord[1]][k] + 24, .34, seed=k), .075, -.8 + .4 * k, 1.0)
    for beat, beats, note in TELLER:
        p.at(beat, s.oud(note, min(3.5, held(beats) + 1.6), .75, "teller", -50 if beats >= 2 else 0), .62, -.25, .4, loose=.02)
    for beat, beats, note in PATH:
        p.at(beat, s.flute(note, held(beats) + .1, .75, breath=.45, scoop=-110, vibrato=20), .078, .35, .85, loose=.02)
    return p, s.room("old stair", 4.6, 2800, .05)


BATHERS = ["71:2 74 76:2 74 71:3 67:3 69:2 71 74:2 71 69:6", "69:2 71 74:2 71 69:3 66:3 67:2 69 71:2 69 66:6",
           "67:2 71 76:2 74 71:3 67:3 71:2 69 67:2 64 67:6", "64:2 67 72:2 71 67:3 64:3 67:2 69 71:2 72 74:6",
           "74:2 76 79:2 76 74:3 71:3 74:2 76 79:2 81 83:6", "81:2 79 78:2 76 74:3 71:3 74:2 71 69:2 66 71:6",
           "72:2 74 76:2 79 76:3 72:3 71:2 72 74:2 71 67:6", "69:2 71 69:2 66 62:3 66:3 69:2 71 72:2 69 66:3 -:3"]


def spring_music():
    """Up to her shoulders in warm water: a lilting tune on wooden bars and harp, going round like ripples."""
    p = Part("hot spring", 64, HOME)
    p.pads(.036, send=.6, notes=slice(0, 3), rolloff=2.2, attack=2.6, release=3)
    r = s.rng("ripples")
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        ripple = [low(root), chord[1], chord[2], chord[3], chord[2], chord[1]]
        for k in range(24):
            p.at(at + k * THIRD, s.harp(ripple[k % 6] + (12 if k % 12 == 9 else 0), 4, .46 if k % 6 == 0 else .30), .21, -.4 + .03 * k, .4)
        p.at(at + 4, s.pot(.4, 96), .16, .3, .3)
        if i >= 4:
            p.at(at, s.bowed(chord[2] if i % 2 else chord[1], held(7.4) + .4, vibrato=9), .032, .5, .7)
        for _ in range(5):
            note = chord[r.integers(1, 4)] + 24
            p.at(at + r.uniform(0, 8), s.drip(s.hz(note), .7, seed=int(r.integers(999))), .075, r.uniform(-.8, .8), 1.0)
    for beat, beats, note in line(BATHERS, THIRD):
        p.at(beat, s.marimba(note, .7 if beats >= .9 else .55), .27, .1, .35)
        p.at(beat, s.kalimba(note + 12, .4, 1.8), .09, .25, .5)
        if beat >= 32 and beats > .9:
            p.at(beat, s.flute(note, held(beats), .7, breath=.35), .050, -.2, .7)
    return p, s.room("bath cave", 2.4, 4000, .03)


CLIMB = ["67:2 70 74:3 -:2 74:1 72 70 67 70:3 67:3 -:3 -:3", "67:2 70 75:3 -:2 75 74 70 67 70:3 63:3 -:3 -:3", "67:2 72 75:3 -:2 79 77 75 72 75:3 67:3 -:3 -:3", "69:2 74 78:3 -:2 81 79 78 74 78:3 69:3 -:3 -:3",
         "70:2 74 79:3 -:2 79 81 82 79 74:3 70:3 -:3 -:3", "70:2 75 79:3 -:2 82 79 75 70 75:3 67:3 -:3 -:3", "74:2 79 82:3 -:2 86 82 79 74 82:3 79:3 -:3 -:3", "81:2 79 78:3 -:2 74 78 81 84 81:3 78:3 74:3 -:3"]


def kiln_music():
    """Seven chambers up a hillside: clay pots and wooden bars, and a bass that climbs one more step with every firing."""
    p = Part("climbing kiln", 64, m.CHORDS[:8])
    p.pads(.028, send=.4, notes=slice(1, 3), rolloff=1.8)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        p.at(at - .3, s.drone(low(root), held(8) + 1.2, i, SR / m.BEAT / 2), .055, 0, .2, loose=0)
        scale = [low(root), chord[0], chord[1], chord[2], chord[1], chord[2], chord[3], chord[3]]
        for k in range(8):
            p.at(at + k, s.kalimba(scale[k], .6, 1.8, seed="step"), .30, -.15, .2)
        for beat, vel, f in [(0, .85, 92), (1.67, .45, 128), (2.67, .4, 128), (4, .7, 92), (5.33, .4, 128), (6, .5, 104), (6.67, .5, 128), (7.33, .5, 116)]:
            p.at(at + beat, s.pot(vel, f), .28, .15, .2)
        for beat, vel in [(0, .8), (4, .6)] + ([(7, .5), (7.33, .4), (7.67, .55)] if i % 2 else []):
            p.at(at + beat, s.drum(60, vel, 1.7, .5, .3, 1.0, seed="kiln"), .20, 0, .3)
        for k in range(24):
            p.at(at + k * THIRD, s.shaker([.45, .2, .3][k % 3], k % 5), .13, .6, .2)
        for k, beat in enumerate((2.33, 3, 6.33, 7)):  # finished bowls being tapped
            p.at(at + beat, s.glass(chord[1 + k % 3] + 12, .42, 1.6), .075, -.6, .5)
    for beat, beats, note in line(CLIMB, THIRD):
        p.at(beat, s.marimba(note, .75), .30, .25, .3)
        p.at(beat, s.koto(note, 2.4, .6), .26, .2, .3)
    return p, s.room("brick vault", 1.7, 3200, .02)


TIDE = ["74:2 79 77 74 70:2 74", "77:2 74 70 74:3 -", "72 77 81:2 79 77 72:2", "75:2 74 72 67:3 -",
        "79:2 82 79 75 74 70:2", "77 74 70 65:2 70 74:2", "72:2 75 79 77 75 72:2", "74:2 72 69 66 69 74:2"]


def tide_music():
    """Waves in and out: bamboo strings running up the beach, a harp drawing back, and something large singing far below."""
    p = Part("tide cave", 64, SECOND[:8])
    p.pads(.032, send=.6, notes=slice(0, 3), rolloff=2.0, attack=3, release=3.2)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        p.at(at, s.harp(low(root), 6, .65, "bass"), .32, -.1, .3)
        up = [chord[0], chord[1], chord[2], chord[3], chord[1] + 12, chord[2] + 12]
        for k, note in enumerate(up):
            p.at(at + .5 + k * THIRD, s.valiha(note, vel=.36 + .06 * k), .34, -.6 + .2 * k, .4)
        for k, note in enumerate(up[::-1]):
            p.at(at + 4 + k * .5, s.harp(note, 4, .46 - .04 * k), .22, .6 - .2 * k, .5)
        p.at(at, s.drum(56, .5, 2.0, .08, .2, 1.4, seed="swell"), .28, 0, .45)
        p.at(at + 4, s.shaker(.4, i % 5), .16, .5, .4)
        if i % 2 == 0:
            x = s.bowed(chord[0] - 12 if chord[0] > 55 else chord[0], held(7) + .4, vibrato=22)
            p.at(at + .5, s.warp(x, 180 * np.sin(np.pi * np.linspace(0, 1, len(x))) ** 2), .050, .35, 1.0)
    for beat, beats, note in line(TIDE):
        p.at(beat, s.valiha(note, 3, .8), .46, .15, .35)
        if beats >= 2:
            p.at(beat, s.flute(note, held(beats) + .2, .75, breath=.3, flick=200), .066, -.3, .7)
            p.at(beat, s.glass(note + 12, .5), .07, .4, .8)
    return p, s.room("sea cave", 3.8, 4000, .035)


PIECES.update({
    "music_lantern_path": (path_music, -22.0),
    "music_hot_spring": (spring_music, -21.0),
    "music_climbing_kiln": (kiln_music, -21.0),
    "music_tide_cave": (tide_music, -21.0),
})


# The five lanterns. Each sings the village tune as far as it goes: one note, then two, and at last the whole line.

VERSE = [(0, 74), (.36, 70), (.54, 69), (.72, 67), (1.26, 74)]


def lantern(count):
    r = s.rng(f"stone lantern {count}")
    parts = [(0, layers(.12, (ring(r, 1500, [1, 1.6, 2.7], [.05, .03, .02], .1), .6), (burst(r, 1800, 6500, .004), .6)), .5), (.06, swish(r, .5, 420, 2400, .12), .5)]
    for k, (at, note) in enumerate(VERSE[:count]):
        last = k == count - 1
        parts += [(.16 + at, s.koto(note, 4, .85 if last else .6), .44 if last else .32), (.16 + at, s.glass(note + 12, .6), .22 if last else .12)]
        if last:
            parts += [(.16 + at, s.bowl(note - 12, .6, 5), .24)]
    return tune(2.2 + VERSE[count - 1][0], parts, 2.8, .3)


def hall_opens(r):
    """Old boards slide away one after another, and all the light in the stair falls into the great hall."""
    boards = [(.38 * k, layers(.9, (creak(r, .5, 300 + 24 * k, 20), .4), (swish(r, .55, 250, 1500, .5), .8)), .55) for k in range(4)]
    boards += [(.38 * k + .5, layers(.4, (wood(r, 260), .8), (thud(r, 110, .06), .9)), .7) for k in range(4)]
    tail = 2.0
    parts = boards + [(tail - .7 + .06 * k, s.koto(n, 4, .5 + .03 * k), .30) for k, n in enumerate([50, 55, 57, 62, 67, 69, 74, 79, 81, 86])]
    parts += [(tail, s.drum(58, .9, 2.2, .3, .3, 1.6), .6), (tail, s.bowl(50, .8, 7), .4), (tail, s.bowl(62, .7, 7), .34)]
    parts += [(tail - .2, s.pad(n, 5.4, seed="great hall", attack=1.2, release=2.6), .10) for n in (50, 57, 62, 69)] + [(tail, s.choir(n, 4.2, seed="great hall"), .09) for n in (50, 57, 62)]
    # The answer to what the lanterns sang.
    parts += [(tail + .5 + at, s.koto(n, 4, .85), .40) for at, n in [(0, 75), (.36, 74), (.54, 70), (.72, 67), (1.26, 69), (1.62, 74)]]
    parts += [(tail + 1.26, s.flute(69, .4, .7), .10), (tail + 1.62, s.flute(74, 2.6, .8), .13)] + chime([86, 91, 93, 98], tail + 1.7, .15, .6, .18)
    return wide(7.6, parts, 4.0, .30)


for _k in range(1, 6):
    _add(f"lantern_lit_{_k}", lambda k=_k: lantern(k), -8)
_add("hall_opens", lambda: hall_opens(s.rng("hall opens")), -4)


# The paintings: a page of the old story each, in the voice of the string that tells it.

PAINTINGS = [[50, 57, 62], [55, 58, 62, 67], [51, 55, 58, 63], [50, 57, 62, 66, 69, 74]]


def painting(k):
    parts = [(.17 * j, s.oud(n, 3.4, .7, "teller"), .5) for j, n in enumerate(PAINTINGS[k])] + [(0, s.bowl([50, 55, 51, 50][k], .5, 6), .22)]
    if k == 3:  # the great bowl, and everybody's hands on it
        parts += [(1.1, s.choir(n, 2.6, seed="all hands"), .12) for n in (50, 57, 62, 66)]
        parts = [(at, x[0] if x.ndim == 2 else x, g) for at, x, g in parts] + chime([86, 90, 93], 1.2, .14, .5, .16)
    return tune(4.2 if k == 3 else 2.8, parts, 3.0, .3)


for _k in range(4):
    _add(f"painting_{_k + 1}", lambda k=_k: painting(k), -12)


# Promises, letters and doorways


def promise_made(r):
    """Two little fingers hooked together: a question and its answer, a step apart."""
    return tune(1.7, [(0, s.koto(67, 3, .65), .42), (.18, s.koto(74, 3, .7), .42), (.46, s.harp(69, 3, .65), .38), (.64, s.harp(74, 3, .7), .38), (.64, s.glass(86, .45), .16)], 1.6, .24)


def promise_kept(r):
    """The same two, and this time they meet on one warm chord."""
    parts = [(0, s.koto(67, 3, .75), .40), (.16, s.koto(74, 3, .8), .40), (.36, s.harp(69, 4, .75), .36), (.52, s.harp(74, 4, .8), .36)]
    parts += [(.86 + .03 * k, s.koto(n, 4.5, .8), .34) for k, n in enumerate([43, 55, 62, 67, 71, 74, 79])] + [(.86, s.bowl(67, .8, 6), .34), (.86, s.drum(66, .6, 1.4), .42)]
    parts += [(.9, s.flute(79, 1.5, .75, flick=200), .11)] + chime([83, 86, 91, 95], 1.05, .13, .6, .2)
    return tune(3.8, parts, 2.2, .26)


def letter_found(r):
    """Paper worked loose from the rock, and four notes with the last one left open."""
    return tune(2.2, [(0, tear(r, .16, 1800, 6500, 80), .3), (.1, swish(r, .28, 1500, 6500, .6), .5)] + [(.34 + .15 * k, s.harp(n, 4, .7), .42) for k, n in enumerate([74, 75, 79, 82])] + [(.8, s.glass(94, .45), .16)], 1.8, .26)


def letter_given(r):
    """A knock at the door, the letter unfolded, and the tune comes to rest."""
    parts = [(0, wood(r, 460), .7), (.17, wood(r, 470), .75), (.62, swish(r, .3, 1500, 6500, .6), .5)]
    parts += [(1.0 + .16 * k, s.harp(n, 4, .7), .42) for k, n in enumerate([82, 79, 75, 74])] + [(1.66, s.koto(n, 4, .7), .32) for n in (62, 67, 70)] + [(1.66, s.glass(86, .5), .2)]
    return tune(3.6, parts, 1.8, .26)


def doorway(r, inside):
    """Going in, the street closes behind her. Coming out, it is all there again."""
    door = [(0, creak(r, .3, 420, 34), .35), (.05, swish(r, .45, 300, 1700, .5), .7)]
    if inside:
        return tune(1.9, door + [(.46, wood(r, 280), .8), (.46, thud(r, 105, .06), .7), (.5, s.koto(57, 3, .55), .36), (.68, s.koto(50, 4, .6), .4), (.68, s.bowl(50, .5, 5), .24)], 2.8, .34)
    return tune(1.7, door + [(.42, wood(r, 330), .6), (.44, s.koto(62, 3, .55), .36), (.58, s.koto(69, 3, .6), .38), (.72, s.koto(74, 3, .6), .38), (.72, s.glass(93, .4), .16)], 1.2, .2)


def spring_returns(r):
    """A plug of old stone gives way, the pipe coughs twice, and the warm water comes."""
    t = seconds(4.4)
    flow = s.fade(s.band(r.standard_normal(len(t)), 260, 1500) * np.clip((t - 1.1) / .7, 0, 1) ** 1.5 * np.exp(-np.maximum(t - 1.9, 0) / 1.2), .01, .5)
    parts = [(0, layers(.8, (thud(r, 115, .06), 1.0), (chips(r, .5, 26, 700, 2600, .05), .7)), .9), (.45, bubbles(r, .5, 14, 240, 600), .8), (.85, bubbles(r, .5, 18, 260, 700), .9), (0, flow, .8), (1.2, bubbles(r, 3.0, 150, 330, 1500, 0, .5), .6)]
    parts += [(1.75 + .09 * k, s.harp(n, 4, .6 + .02 * k), .30) for k, n in enumerate([55, 59, 62, 67, 71, 74, 79, 83])] + [(2.5, s.bowl(67, .8, 6), .32)]
    parts += [(2.5 + .32 * k, s.marimba(n, .75), .42) for k, n in enumerate([71, 74, 76, 74])]
    return wide(5.4, parts, 2.4, .24)


def kiln_lit(r):
    """The first chamber takes, then the next, and the next, up the hill."""
    parts = []
    for k in range(5):
        at = .42 * k
        parts += [(at, swish(r, .8, 160 + 20 * k, 1100 + 160 * k, .25), .9), (at + .05, thud(r, 96 + 9 * k, .08), .7), (at + .1, crumbs(r, .7, 26, 900, 3600, .006, .6), .5), (at + .1, s.pot(.7, 92 + 12 * k), .5), (at + .1, s.marimba([50, 57, 62, 69, 74][k], .8), .45)]
    parts += [(2.1, s.koto(n, 4, .8), .34) for n in (50, 62, 69, 74)] + [(2.1, s.drum(60, .8, 1.8, .4, decay=1.2), .5)]
    return wide(4.4, parts, 1.8, .2)


def kiln_opened(r):
    """Bricks taken out of the door, and the new bowls ringing as the cool air reaches them."""
    bricks = [(.24 * k, layers(.3, (thud(r, 175, .03), .8), (burst(r, 400, 1900, .014), .8)), .6) for k in range(3)]
    rings = [(.9 + float(at), ring(r, s.hz(int(n)), [1, 2.32, 4.25], [1.3, .7, .3], 1.6, .002), .26) for at, n in zip(np.sort(r.uniform(0, 1.9, 13)), r.choice([79, 81, 86, 91, 93, 98], 13))]
    return wide(4.4, bricks + rings + [(1.5, s.koto(n, 4, .7), .32) for n in (55, 62, 67, 74)] + [(1.5, s.bowl(67, .7, 6), .3)], 2.0, .24)


def tide_turns(r):
    """The water draws out of the cave with a long breath, and shells ring on the wet floor."""
    back = surf(r, 3.6, 130, 2600, .2)
    parts = [(0, back, .7)] + [(.8 + float(at), ring(r, r.uniform(1500, 3400), [1, 1.9, 3.1], [.10, .06, .03], .2), .22) for at in np.sort(r.beta(2, 2.5, 22) * 2.4)]
    return wide(4.6, parts + [(1.4 + .13 * k, s.valiha(n, vel=.7), .40) for k, n in enumerate([62, 67, 70, 74, 77, 79, 82])] + [(2.4, s.harp(n, 4, .7), .3) for n in (55, 62, 70)] + [(2.4, s.glass(86, .6), .2)], 2.8, .28)


for _name, _make, _peak in [
        ("promise_made", promise_made, -12), ("promise_kept", promise_kept, -6), ("letter_found", letter_found, -8), ("letter_given", letter_given, -8),
        ("doorway_in", lambda r: doorway(r, True), -12), ("doorway_out", lambda r: doorway(r, False), -13),
        ("spring_returns", spring_returns, -6), ("kiln_lit", kiln_lit, -6), ("kiln_opened", kiln_opened, -7), ("tide_turns", tide_turns, -7)]:
    _add(_name, lambda make=_make, name=_name: make(s.rng(name)), _peak)
