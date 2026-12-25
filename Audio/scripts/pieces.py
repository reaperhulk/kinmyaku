"""More music: the village as it is mended, a second piece for each layer, the title, the opening, the family scene
and two layers of tension.

All of it keeps the beat of music.py. The village versions also keep its chords, so they can fade into each other at
any moment. The second pieces share a chord plan of their own, so they fade into each other but not into the village.
"""
from fractions import Fraction

import numpy as np

import music as m
import synth as s
from music import BEATS, C, D, E, G, Part, held
from synth import SR

THIRD = 1 / 3
F, B = (41, (57, 60, 65, 69)), (46, (58, 62, 65, 70))
SECOND = [G, B, F, C, E, B, C, D, E, F, G, G, C, E, D, D]
# G major, for the days before the earthquake and the evening after the last repair.
HOME = [(43, (55, 59, 62, 67)), (42, (57, 62, 66, 69)), (40, (55, 59, 64, 67)), (36, (55, 60, 64, 67)),
        (43, (55, 59, 62, 67)), (47, (59, 62, 66, 71)), (36, (55, 60, 64, 67)), (38, (57, 62, 66, 69))]


def line(rows, unit=1, start=0):
    """Reads a tune, one row for each chord. "74:3" is note 74 for three units, "74" for one, and "-" is a rest."""
    out = []
    for i, row in enumerate(rows):
        at = Fraction(0)
        for word in row.split():
            note, _, length = word.partition(":")
            length = Fraction(length or 1) * Fraction(unit).limit_denominator(12)
            if note != "-":
                out.append((start + i * 8 + float(at), float(length), int(note)))
            at += length
        assert at == 8, f"row {i} lasts {float(at)} beats: {row}"
    return out


def low(root):
    return root if root > 40 else root + 12


# The village, from cracked to mended


def village_broken():
    """One koto remembering the tune, with long gaps where the rest of the village should be."""
    p = Part("broken")
    p.pads(0.026, send=0.8, notes=slice(0, 2), rolloff=2.2, attack=3, release=3.2)
    for beat, note, vel, *press in m.KOTO_A + m.KOTO_END:
        if beat % 2 == 0 or beat % 8 == 1:
            p.at(beat, s.koto(note, 5.5, vel * 0.75, press[0] if press else 0), 0.34, -0.15, 0.55, loose=0.03)
    for beat, note, vel, *_ in m.KOTO_A2:
        if beat % 4 == 0:
            p.at(beat, s.koto(note - 12, 5.5, vel * 0.6), 0.30, -0.15, 0.6, loose=0.03)
    for beat, beats, note in m.FLUTE[:6]:
        p.at(beat, s.flute(note, held(beats) + 0.3, 0.7, breath=0.42), 0.06, 0.3, 0.9)
    for i in range(0, 16, 2):
        p.at(i * 8, s.koto(low(p.chords[i][0]), 6, 0.4, seed="bass"), 0.22, 0, 0.5)
    for beat, note in [(0, 62), (64, 55)]:
        p.at(beat, s.bowl(note, 0.6), 0.10, 0.4, 0.8)
    return p, s.room("empty street", 3.6, 3400, 0.03)


def village_waking():
    """The first lights: the whole tune is back, and a second koto starts to walk beside it."""
    p = Part("waking")
    p.pads(0.032, send=0.65)
    for beat, note, vel, *press in m.KOTO_A + m.KOTO_A2 + m.KOTO_END:
        p.at(beat, s.koto(note, vel=vel * 0.9, press=press[0] if press else 0), 0.34, -0.2, 0.38)
    for i, (root, chord) in enumerate(p.chords):
        walk = [(0, root + 12), (2, chord[2]), (6, chord[1])]
        if 4 <= i < 12:
            walk += [(4, chord[3]), (5, chord[2])]
        for beat, note in walk:
            p.at(i * 8 + beat, s.koto(note, vel=0.36, seed="low"), 0.23, 0.34, 0.42)
    for beat, beats, note in m.FLUTE:
        if beat >= 64:
            p.at(beat, s.flute(note, held(beats), breath=0.34), 0.075, 0.15, 0.65)
    for beat, note in [(0, 62), (64, 62), (96, 67)]:
        p.at(beat, s.bowl(note, 0.65), 0.085, 0.45, 0.6)
    return p, s.room("garden", 2.9, 4000)


def add_street(p):
    """Busy hands: wood blocks, a soft drum, seeds in a pod and a harp where the flute plays."""
    for i, (root, chord) in enumerate(p.chords):
        at, middle = i * 8, 4 <= i < 14
        for beat, vel in [(0, 0.6), (4, 0.45)] + ([(2.5, 0.3), (6.5, 0.35)] if middle else []):
            p.at(at + beat, s.drum(74, vel, 1.2, 0.18, decay=0.7), 0.26, 0, 0.25)
        for k, beat in enumerate([0.5, 1.5, 3, 4.5, 5.5, 7] if middle else [1.5, 5.5]):
            note = [chord[2], chord[3], chord[1], chord[3], chord[2], chord[1]][k]
            p.at(at + beat, s.marimba(note + 12, 0.42 + 0.1 * (k % 2)), 0.11, -0.55, 0.3)
        if middle:
            for k in range(16):
                p.at(at + k / 2, s.shaker([0.42, 0.2, 0.32, 0.2][k % 4], k % 5), 0.10, 0.6, 0.2)
        if 8 <= i < 12:
            for k, note in enumerate([root + 12, chord[1], chord[2], chord[3], chord[1] + 12, chord[3], chord[2], chord[1]]):
                p.at(at + k, s.harp(note, 4, 0.4), 0.17, -0.4, 0.45)


def village_lively():
    p, space = m.village()
    add_street(p)
    return p, space


def village_festival():
    """Every roof mended: big drums, small bells, voices, and an instrument from each layer come up to join in."""
    p, space = m.village()
    add_street(p)
    for i, (root, chord) in enumerate(p.chords):
        at, full = i * 8, i not in (0, 7, 15)
        for beat, vel in [(0, 0.85), (3, 0.45), (3.5, 0.55), (4, 0.7)] + ([(1.5, 0.4), (6, 0.5), (7, 0.45), (7.5, 0.55)] if full else []):
            p.at(at + beat, s.drum(60, vel, 1.7, 0.22, 0.3, 1.1, seed="taiko"), 0.33, -0.05, 0.35)
        if full:
            for beat, vel in [(0.5, .4), (1, .55), (2, .4), (2.5, .5), (4.5, .4), (5, .55), (6.5, .4), (7, .5)]:
                p.at(at + beat, s.tek(vel, 620, seed=int(beat * 2) % 4), 0.12, 0.35, 0.3)
            for k in range(8):
                p.at(at + k + 0.5, s.jingle(0.45, seed=k % 4), 0.06, -0.6, 0.35)
        if 4 <= i < 12:
            for note in (chord[0], chord[2]):
                p.at(at, s.choir(note, held(7.4) + 0.8, seed="street"), 0.055, send=0.6, loose=0.02)
    for beat, note, vel, *_ in m.KOTO_A + m.KOTO_A2:  # the tune again, an octave down and in other hands
        if beat < 16:
            p.at(beat, s.oud(note - 12, 2.6, vel), 0.28, 0.4, 0.3)
        elif beat < 32:
            p.at(beat, s.kalimba(note, vel), 0.24, 0.45, 0.35)
        elif beat < 48 and beat % 1 == 0:
            p.at(beat, s.glass(note + 12, vel * 0.8), 0.09, 0.5, 0.6)
        elif beat >= 48:
            p.at(beat, s.valiha(note, vel=vel), 0.34, 0.45, 0.35)
    for beat, beats, note in m.FLUTE:  # a fiddle under the flute, a sixth or so below it
        if 64 <= beat < 96:
            chord = p.chords[int(beat) // 8][1]
            under = min((n + o for n in chord for o in (-12, 0)), key=lambda n: abs(n - (note - 8)))
            p.at(beat, s.bowed(under, held(beats) + 0.2), 0.05, -0.35, 0.5)
    for beat, beats, note in m.FLUTE[6:9]:
        p.at(beat + 32, s.mandolin(note, held(beats)), 0.45, 0.5, 0.4)
    return p, space


# A second piece for each layer

RAIN = line(["67:3 69 70:3 -", "74:2 72 70 67:3 -", "69:3 72 69:3 -", "67:3/2 70:1/2 72 75 72:3 -",
             "70:3 75 74:3 -", "74 72:1/2 70:1/2 67:2 70:3 -", "72:2 70 67 63:3 -", "62:2 63 67 69:3 -"])
RAIN_KOTO = line(["79 77 75 74 75:3 -", "77 75 74 72 69:3 -", "74 70 69 67 70 74 79:2", "82 81:1/2 79:1/2 74:2 70:3 -"], start=64)
RAIN_END = line(["75:2 74 72 67:3 -", "70:2 67 63 67:3 -", "69:2 70 69 62:3 -", "- 62 63 62:5"], start=96)


def cedar_roots_rain():
    """Layer 1 again: rain finding its way down through the roots, under a long flute."""
    p = Part("cedar rain", chords=SECOND)
    p.pads(0.045, send=0.45, notes=slice(0, 3), rolloff=1.8)
    r = s.rng("rain")
    for i, (root, chord) in enumerate(p.chords):
        at, open_air = i * 8, 8 <= i < 12
        p.at(at, s.koto(low(root), 5.5, 0.55, seed="bass"), 0.38, -0.05, 0.2)
        p.at(at + 4, s.koto(low(root) + 7, 4, 0.35, seed="bass"), 0.22, -0.05, 0.25)
        ring = [chord[0], chord[2], chord[1], chord[3], chord[2], chord[1]]
        for k in range(24):  # drops of wood, three to a beat, with some always missing
            if r.random() < (0.85 if open_air else 0.55) and k:
                p.at(at + k * THIRD, s.marimba(ring[k % 6] + 12, 0.28 + 0.16 * (k % 3 == 0), 1.2), 0.15, -0.6 + 0.24 * (k % 6), 0.45)
        for beat, vel in [(0, 0.55), (5, 0.3)] + ([(2.67, 0.3), (3, 0.42), (7, 0.35)] if 3 < i < 14 else []):
            p.at(at + beat, s.drum(70, vel, 1.3, 0.12, decay=0.8), 0.30, 0.1, 0.3)
    for beat, beats, note in RAIN + RAIN_END:
        p.at(beat, s.flute(note, held(beats) + 0.15, breath=0.4, scoop=-90, vibrato=20), 0.088, 0.12, 0.7)
    for beat, beats, note in RAIN_KOTO:
        p.at(beat, s.koto(note, vel=0.75, press=40 if beats >= 2 else 0), 0.36, -0.2, 0.4)
    for beat, beats, note in RAIN + RAIN_END:  # the koto keeps the flute company at the end of each line
        if beats >= 3:
            for k, step in enumerate((12, 0)):
                p.at(beat + 1 + k * 0.5, s.koto(note + step - 12, vel=0.4), 0.22, -0.3, 0.45)
    for k in range(70):
        p.at(r.uniform(0, BEATS), s.drip(s.hz([79, 82, 86, 87, 91][r.integers(5)]), 0.6, seed=k), 0.07, r.uniform(-0.9, 0.9), 1.2)
    return p, s.room("hollow", 3.6, 2900, 0.03)


AURORA = line(["74:6 72 70", "74:4 77:4", "72:6 69:2", "67:4 72:4", "70:6 67:2", "65:4 70:4", "72:4 75:4", "74:7 -",
               "79:4 77:2 75:2", "77:4 72:4", "74:6 75 77", "79:7 -", "75:4 72:4", "70:4 67:4", "69:6 67 66", "62:7 -"])


def fire_and_ice_aurora():
    """Layer 2 again: a slow bowed line like lights in the sky, over ice that ticks in threes across the beat."""
    p = Part("aurora", chords=SECOND)
    p.pads(0.030, octave=12, send=0.8, notes=slice(0, 3), rolloff=2.5, partials=4, attack=3, release=3.4)
    for i, (root, chord) in enumerate(p.chords):
        at, high = i * 8, 8 <= i < 12
        p.at(at - 0.4, s.pad(low(root), held(8) + 2, seed=f"deep{i}", rolloff=1.5, partials=6), 0.13, send=0.2, loose=0)
        p.at(at, s.harp(low(root), 6, 0.6, "bass"), 0.26, 0, 0.4)
        ring = [chord[3], chord[1], chord[2]]
        for k in range(11 if high or i % 2 else 8):  # every three quarters of a beat
            p.at(at + 0.75 * k, s.glass(ring[k % 3] + 12 + 12 * (k % 4 == 3), 0.6 - 0.12 * (k % 3 > 0), seed=k % 4), 0.11, 0.7 * np.sin(k * 1.3), 0.7)
        for beat, vel in [(0, 0.7), (4, 0.35)] + ([(6, 0.35), (7, 0.5)] if high else []):
            p.at(at + beat, s.drum(54, vel, 2.0, 0.10, 0.25, 1.5), 0.33, 0, 0.5)
        if 4 <= i < 14:
            for note in (chord[0], chord[0] + 7 if root != 38 else 57):
                p.at(at, s.choir(note, held(7.2) + 0.8, seed="far"), 0.055, send=0.9, loose=0.02)
    for beat, beats, note in AURORA:
        p.at(beat, s.bowed(note, held(beats) + 0.35, vibrato=10), 0.085, -0.15, 0.8)
        if 64 <= beat < 96:
            p.at(beat, s.flute(note, held(beats) + 0.1, breath=0.3), 0.05, 0.4, 0.9)
    return p, s.room("ice", 5.0, 4800, 0.035)


CARAVAN = line(["67 66:1/2 67:1/2 69 70 69:1/2 67:1/2 66 67:2", "70 72:1/2 74:1/2 74:2 72:1/2 70:1/2 69 70:2",
                "72 69:1/2 72:1/2 77 75 74:1/2 72:1/2 69 72:2", "75 74:1/2 72:1/2 70 72 67:3 -",
                "67:1/2 70:1/2 75:2 74:1/2 72:1/2 70 67:3", "70:1/2 74:1/2 77:2 75:1/2 74:1/2 72 70:3",
                "72 75 74:1/2 72:1/2 70 72 67:2 -", "69:1/2 70:1/2 69:1/2 66:1/2 62:2 66 69 62:2"])
CARAVAN_END = line(["63 67:1/2 72:1/2 75:2 74 72 67:2", "70 67 63:2 67 70 75:2",
                    "74:1/2 75:1/2 74:1/2 72:1/2 70 69 66:2 69:2", "62 63:1/2 66:1/2 69 66 62:4"], start=96)
NIGHT = line(["75:4 74 72 70:2", "72:5 74 75 77", "79:4 77 75 74:2", "74:3 72:1/2 70:1/2 67:4"], start=64)


def rose_city_caravan():
    """Layer 3 again: a night walk between the red walls, with the oud in front and a long, even step."""
    p = Part("caravan", chords=SECOND)
    p.pads(0.042, octave=-12, send=0.35, notes=slice(1, 3), rolloff=1.6)
    for i, (root, chord) in enumerate(p.chords):
        at, night = i * 8, 8 <= i < 12
        bright = [54 if n == 0 and root == 38 else c for n, c in enumerate(chord)]
        for half in (0, 4):
            p.at(at + half, s.oud(low(root), 3.4, 0.65 - half / 20, "bass"), 0.36, 0, 0.18)
        for beat, vel in [(0, .8), (1, .6), (4, .7)] + ([(5.5, .3)] if i % 2 else []):
            p.at(at + beat, s.drum(78, vel, 1.0, 0.4, 0.25, 0.7), 0.32, 0.05, 0.3)
        for beat, vel in [(3, .7), (6, .65), (7, .5)] + ([(2.5, .3), (3.5, .3), (6.5, .3), (7.5, .35)] if i > 1 else []):
            p.at(at + beat, s.tek(vel, seed=int(beat * 2) % 5), 0.20, 0.25, 0.4)
        if i > 3:
            for k in range(16):
                p.at(at + k / 2, s.jingle(0.2 + 0.2 * (k % 4 == 2), seed=k % 4), 0.06, -0.55, 0.3)
        # A zither shimmers behind the tune, and spreads out under the flute.
        for k in range(16 if night else 8):
            beat = k / 2 if night else 4 + k / 2
            note = [bright[3], bright[2], bright[1], bright[2]][k % 4] + (12 if k % 8 > 3 else 0)
            p.at(at + beat, s.valiha(note, vel=0.38), 0.20, 0.5, 0.4)
    for beat, beats, note in CARAVAN + CARAVAN_END:
        slide = -60 if beats >= 2 else 0
        p.at(beat, s.oud(note, 2.6, 0.62 + 0.18 * (beats >= 1), slide=slide), 0.40, -0.25, 0.3)
        if beats >= 2:  # long notes are struck again, softly, the way a player keeps them alive
            for k in range(1, int(beats * 2)):
                p.at(beat + k / 2, s.oud(note - 12 * (k % 2), 1.6, 0.3, seed=k), 0.24, -0.25, 0.3)
    for beat, beats, note in NIGHT:
        p.at(beat, s.flute(note, held(beats) + 0.1, breath=0.5, scoop=-110, vibrato=22, reed=0.12), 0.080, 0.15, 0.65)
    return p, s.room("hall", 3.4, 3200, 0.04)


CALLS = ["74:4/3 72:2/3 70:2 -:4", "70:4/3 72:2/3 74:2 -:4", "72:2/3 74:2/3 72:2/3 69:2 -:4", "67:4/3 70:2/3 72:2 -:4",
         "75:4/3 74:2/3 70:2 -:4", "74:4/3 72:2/3 70:2 -:4", "72:2/3 70:2/3 67:2/3 63:2 -:4", "62:4/3 67:2/3 69:2 -:4",
         "70:4/3 72:2/3 75:2 -:4", "77:4/3 75:2/3 72:2 -:4", "74:2/3 77:2/3 74:2/3 70:2 -:4", "67:4 -:4",
         "75:4/3 72:2/3 67:2 -:4", "70:4/3 67:2/3 63:2 -:4", "69:4/3 67:2/3 62:2 -:4", "62:4 -:4"]


def red_earth_gathering():
    """Layer 4 again: voices call, wooden keys answer, and the clay pots roll along in threes."""
    p = Part("gathering", chords=SECOND)
    p.pads(0.026, send=0.4, notes=slice(1, 3), rolloff=1.9)
    calls = line(CALLS)
    for i, (root, chord) in enumerate(p.chords):
        at, full, middle = i * 8, 8 <= i < 12, 2 <= i < 14
        # Two players share one rolling pattern. Neither plays the whole of it.
        first = [root + 12, chord[2], chord[1], chord[3], chord[2], chord[1]]
        for k in range(24):
            if k % 3 != 1 and (middle or k % 6 < 3):
                p.at(at + k * THIRD, s.marimba(first[k % 6], 0.55 if k % 3 == 0 else 0.36), 0.22, -0.45, 0.25)
            elif middle and k % 3 == 1:
                p.at(at + k * THIRD, s.marimba(first[(k + 2) % 6] + 12, 0.36), 0.15, 0.45, 0.3)
        for beat, vel, f in [(0, .75, 92), (2, .4, 104), (2.67, .45, 128), (4, .65, 92), (6, .4, 104), (6.67, .5, 128)] + (
                [(1.33, .3, 128), (3.33, .3, 104), (5.33, .3, 128), (7.33, .35, 104)] if middle else []):
            p.at(at + beat, s.pot(vel, f), 0.32, 0.1, 0.2)
        if middle:
            for k in range(24):
                p.at(at + k * THIRD, s.shaker([0.48, 0.18, 0.34][k % 3], k % 5), 0.13, 0.6, 0.2)
        if full:
            p.at(at - 0.3, s.drone(root, held(8) + 1.2, i, SR / m.BEAT / 2), 0.055, 0, 0.2, loose=0)
    for beat, beats, note in calls:
        chord = p.chords[int(beat) // 8][1]
        under = max((n + o for n in chord for o in (-12, 0, 12) if n + o < note - 2))
        for k, voice in enumerate((note, under)):
            p.at(beat, s.choir(voice, held(beats) + 0.6, seed=k), 0.15 if k == 0 else 0.10, send=0.5, loose=0.02)
        # The answer is the same shape, drawn from the notes of the chord.
        near = min((n + o for n in chord for o in (0, 12)), key=lambda n: abs(n - note))
        for octave, gain in ((0, 0.42), (12, 0.20)):
            p.at(beat + 4, s.kalimba(near + octave, 0.75, 3), gain, 0.2, 0.35)
        p.at(beat + 4, s.valiha(near, vel=0.6), 0.32, 0.3, 0.35)
    return p, s.room("red cave", 2.3, 3200, 0.02)


JIG = ["67:2 70 74:2 70 72:2 70 67:3 62:2 67 70:2 67 69:2 67 70:3", "74:2 77 74:2 72 70:2 72 74:3 77:2 79 77:2 74 72:2 70 72:3",
       "72:2 69 72:2 74 77:2 74 72:3 69:2 72 69:2 67 65:2 67 69:3", "67:2 72 75:2 72 74:2 72 67:3 63:2 67 72:2 70 67:6",
       "70:2 67 70:2 75 79:2 77 75:3 74:2 75 74:2 70 67:6", "65:2 70 74:2 70 77:2 74 70:3 72:2 74 72:2 70 65:6",
       "67:2 63 67:2 72 75:2 74 72:3 70:2 72 70:2 67 63:6", "62:2 66 69:2 66 74:2 72 69:3 66:2 69 66:2 63 62:6",
       "79:2 75 79:2 82 79:2 77 75:3 74:2 75 77:2 75 74:2 72 70:3", "77:2 72 77:2 81 79:2 77 72:3 74:2 72 69:2 72 77:6",
       "79:2 74 79:2 82 81:2 79 74:3 77:2 75 74:2 72 70:2 72 74:3", "70:2 74 79:2 74 77:2 74 70:3 67:12",
       "72:2 75 72:2 67 63:2 67 72:3 70:2 72 70:2 67 63:6", "67:2 70 67:2 63 70:2 67 63:3 62:2 63 67:2 70 67:6",
       "69:2 66 62:2 66 69:2 72 74:3 72:2 69 66:2 69 62:6", "62:6 66:6 69:6 62:6"]


def edge_of_the_sea_dance():
    """Layer 5 again: an unhurried jig. The harp has it first, then the fiddle, then the whistle on top."""
    p = Part("dance", chords=SECOND)
    p.pads(0.030, send=0.55, notes=slice(0, 3), rolloff=2.0, attack=2.4, release=2.8)
    for i, (root, chord) in enumerate(p.chords):
        at, middle = i * 8, 4 <= i < 14
        third = 54 if root == 38 else chord[1]
        for half in (0, 4):
            p.at(at + half, s.harp(low(root), 5, 0.65 - half / 25, "bass"), 0.32, -0.1, 0.25)
        for beat in (1, 2, 3, 5, 6, 7):
            for note in (third, chord[2]):
                p.at(at + beat, s.harp(note, 3, 0.32), 0.15, -0.4, 0.35)
        if middle:
            for k in range(24):
                p.at(at + k * THIRD, s.drum(88, [.55, .24, .36][k % 3], 0.8, 0.35, 0.18, 0.5, seed="tipper"), 0.42, 0.2, 0.25)
        p.at(at, s.drum(56, 0.5, 1.8, 0.08, 0.2, 1.3, seed="skin"), 0.26, 0, 0.4)
    for beat, beats, note in line(JIG, THIRD):
        long = beats >= 0.9
        if beat < 32 or beat >= 96:
            p.at(beat, s.harp(note, 4, 0.72 if long else 0.6), 0.40, 0.1, 0.35)
        if 32 <= beat < 96:
            p.at(beat, s.bowed(note - 12 if beat >= 64 else note, held(beats) + 0.12, vibrato=13 if long else 0), 0.085, -0.25, 0.4)
        if beat >= 64:
            p.at(beat, s.flute(note, held(beats) + 0.04, breath=0.2, scoop=-30, flick=200 if long else 0), 0.088, 0.2, 0.55)
        if 64 <= beat < 96 and long:
            p.at(beat, s.mandolin(note, held(beats)), 0.45, 0.45, 0.4)
    return p, s.room("sea cave", 3.4, 4200, 0.03)


# The title, the opening and the family scene

HOME_TUNE = ["74 71:1/2 69:1/2 67:2 69 71 74:2", "76 74:1/2 71:1/2 69:3 66 69:2", "76:3/2 74:1/2 79:2 76 74 71:2",
             "72 74:1/2 76:1/2 74 71 67:3 -", "74 79 76:1/2 74:1/2 71 69:1/2 71:1/2 74:3", "79 78 76:1/2 74:1/2 71 74:4",
             "76 74:1/2 72:1/2 71 67 69 71 72:2", "71 69 66 67 69:4"]


def title():
    """Lamplight on gold: the village tune, wide and slow to unfold, with the whole mountain humming under it."""
    p = Part("title", 64, m.CHORDS[:8])
    p.pads(0.044, send=0.7, rolloff=1.9, attack=3, release=3.2)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        p.at(at - 0.4, s.pad(low(root), held(8) + 2, seed=f"title{i}", rolloff=1.5, partials=6), 0.09, send=0.2, loose=0)
        roll = [low(root), chord[1], chord[2], chord[3], chord[1] + 12, chord[3], chord[2], chord[1]]
        for k, note in enumerate(roll):
            p.at(at + k, s.harp(note, 5, 0.5 if k == 0 else 0.36), 0.26, -0.4 + 0.1 * k, 0.45)
        p.at(at, s.drum(54, 0.45 + 0.05 * i, 2.2, 0.1, 0.25, 1.6, seed="hall"), 0.30, 0, 0.5)
        for note in (chord[0], chord[2]) if i >= 2 else ():
            p.at(at, s.choir(note, held(7.4) + 0.8, seed="title"), 0.050 + 0.008 * i, send=0.8, loose=0.02)
        for k, note in enumerate([chord[1], chord[2], chord[3], chord[1] + 12]):
            p.at(at + 6 + k * THIRD, s.glass(note + 12, 0.45), 0.075, -0.6 + 0.4 * k, 0.9)
    for beat, note, vel, *press in m.KOTO_A + m.KOTO_A2:
        p.at(beat, s.koto(note, 5, vel, press[0] if press else 0), 0.38, -0.12, 0.42)
    for beat, beats, note in [(16, 3, 67), (19, 1, 70), (20, 3.6, 75), (24, 3, 74), (27, 1, 72), (28, 3.6, 69), (32, 3, 74), (35, 1, 75),
                              (36, 3.6, 70), (40, 3, 79), (43, 1, 77), (44, 3.6, 74), (48, 3, 74), (51, 1, 72), (52, 3.6, 70), (56, 3, 69), (59, 4.4, 62)]:
        p.at(beat, s.flute(note, held(beats) + 0.1, breath=0.28), 0.075, 0.2, 0.7)
    for beat, note in [(0, 50), (0, 62), (32, 55), (32, 67)]:
        p.at(beat, s.bowl(note, 0.8), 0.10, 0.35, 0.7)
    return p, s.room("great hall", 4.6, 4600, 0.04)


def opening_before():
    """The village on an ordinary bright morning, before the earthquake."""
    p = Part("before", 32, HOME[:4])
    p.pads(0.030, send=0.5, rolloff=2.0)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        for k, note in enumerate([low(root) + (12 if root < 43 and low(root) < 50 else 0), chord[1], chord[2], chord[3], chord[2], chord[1], chord[2], chord[3]]):
            p.at(at + k, s.koto(note, vel=0.4, seed="low"), 0.25, 0.35, 0.35)
        for k in range(16):
            p.at(at + k / 2, s.shaker([0.4, 0.2, 0.3, 0.2][k % 4], k % 5), 0.09, 0.6, 0.2)
        for beat, vel in [(0, .55), (2.5, .3), (4, .45), (6.5, .3)]:
            p.at(at + beat, s.drum(76, vel, 1.1, 0.18, decay=0.6), 0.26, 0, 0.25)
        for k, beat in enumerate([0.5, 1.5, 3, 5.5, 7]):
            p.at(at + beat, s.marimba([chord[2], chord[3], chord[1], chord[3], chord[2]][k] + 12, 0.45), 0.12, -0.55, 0.3)
    for beat, beats, note in line(HOME_TUNE[:4]):
        p.at(beat, s.koto(note, vel=0.8 if beats >= 1 else 0.6), 0.36, -0.2, 0.32)
        if beats >= 2:
            p.at(beat, s.flute(note, held(beats) + 0.1, breath=0.28), 0.07, 0.15, 0.55)
    return p, s.room("garden", 2.4, 4600)


def family():
    """Home again. A music box has the tune, then the village takes it up around it."""
    p = Part("family", 128, HOME * 2)
    p.pads(0.036, send=0.6, rolloff=2.0, attack=2.6, release=3)
    for i, (root, chord) in enumerate(p.chords):
        at, second = i * 8, i >= 8
        roll = [low(root), chord[1], chord[2], chord[3], chord[1] + 12, chord[3], chord[2], chord[1]]
        for k, note in enumerate(roll):
            p.at(at + k, s.harp(note, 5, 0.52 if k == 0 else 0.36), 0.28, -0.35, 0.4)
        if second:
            for k in range(8):
                p.at(at + k + 0.5, s.koto(roll[(k + 3) % 8] if k % 8 != 5 else chord[2], vel=0.32, seed="low"), 0.18, 0.45, 0.4)
            p.at(at, s.drum(64, 0.45, 1.8, 0.1, decay=1.2), 0.26, 0, 0.4)
            p.at(at + 4, s.drum(64, 0.28, 1.8, 0.1, decay=1.2), 0.26, 0, 0.4)
            for note in (chord[0], chord[2]):
                p.at(at, s.choir(note, held(7.4) + 0.8, seed="home"), 0.055, send=0.7, loose=0.02)
    for beat, beats, note in line(HOME_TUNE):
        p.at(beat, s.glass(note + 12, 0.7, seed="box"), 0.17, 0.15, 0.5, loose=0.02)
        p.at(beat, s.marimba(note, 0.5), 0.16, 0.15, 0.4)
    for beat, beats, note in line(HOME_TUNE, start=64):
        p.at(beat, s.koto(note, 5, 0.8 if beats >= 1 else 0.62, press=30 if beats >= 3 else 0), 0.38, -0.2, 0.4)
        if beats >= 1:
            p.at(beat, s.flute(note, held(beats) + 0.08, breath=0.26), 0.070, 0.2, 0.6)
        if beats >= 2:
            p.at(beat, s.glass(note + 12, 0.6, seed="box"), 0.10, 0.5, 0.7)
            under = max(n for n in p.chords[int(beat) // 8][1] if n < note - 2)
            p.at(beat, s.bowed(under, held(beats) + 0.3), 0.042, -0.4, 0.6)
    for beat, note in [(0, 67), (64, 55), (64, 67)]:
        p.at(beat, s.bowl(note, 0.7), 0.09, 0.4, 0.6)
    return p, s.room("garden", 3.0, 4400)


# Tension, played on top of whatever music is running. Built on D and its close neighbour E flat, which sit in every chord plan.


def low_lamp():
    """The light is going: a heartbeat, a high thread of sound and a slow tick."""
    p = Part("low lamp", 32, [D] * 4)
    for i in range(4):
        at = i * 8
        for beat in (0, 2, 4, 6):
            p.at(at + beat, s.drum(64, 0.6, 1.2, 0.12, decay=0.7), 0.40, 0, 0.35)
            p.at(at + beat + 0.4, s.drum(64, 0.35, 1.2, 0.10, decay=0.6), 0.40, 0, 0.35)
        for k in range(8):
            p.at(at + k, s.glass(86 if k % 4 else 87, 0.35 - 0.1 * (k % 2)), 0.07, 0.5 * (-1) ** k, 0.9)
        p.at(at, s.bowed(74, held(8) + 1, vibrato=4), 0.040, -0.4, 0.9)
        p.at(at + 4, s.bowed(75, held(3.5), vibrato=4, seed="near"), 0.030, 0.4, 0.9)
        p.at(at, s.pad(50, held(8) + 2, seed=f"dim{i}", rolloff=1.4), 0.06, send=0.3)
    return p, s.room("dark", 3.6, 3000, 0.03)


def danger():
    """Something is wrong: drums that won't settle, and low strings turning on two notes."""
    p = Part("danger", 32, [D] * 4)
    for i in range(4):
        at = i * 8
        for k in range(16):
            accent = k in (0, 3, 6, 8, 11, 14)
            p.at(at + k / 2, s.drum(62 if accent else 84, 0.75 if accent else 0.32, 1.1, 0.35, 0.3, 0.7, seed="alarm"), 0.32, 0.1 * (-1) ** k, 0.25)
            p.at(at + k / 2, s.oud([50, 50, 51, 50, 57, 50, 51, 50][k % 8], 1.2, 0.62 if accent else 0.42, seed="low"), 0.30, -0.3, 0.2)
        for beat in (1, 3, 5, 7, 7.5, 7.75):
            p.at(at + beat, s.tek(0.5, 520, seed=int(beat)), 0.14, 0.45, 0.35)
        for beat, note in [(0, 62), (4, 63)]:
            p.at(at + beat, s.bowed(note, held(4) + 0.2, vibrato=5), 0.065, 0.3, 0.5)
        p.at(at + 6, s.choir(50, held(2), seed="warn"), 0.08, send=0.6)
    return p, s.room("dark", 2.4, 3200, 0.02)


# name: (what makes it, loudness). A mended village is louder as well as fuller.
PIECES = {
    "music_village_broken": (village_broken, -23.0),
    "music_village_waking": (village_waking, -21.5),
    "music_village_lively": (village_lively, -20.0),
    "music_village_festival": (village_festival, -19.0),
    "music_title": (title, -19.0),
    "music_opening_before": (opening_before, -20.0),
    "music_family": (family, -20.0),
    "music_layer1_cedar_roots_2": (cedar_roots_rain, -20.0),
    "music_layer2_fire_and_ice_2": (fire_and_ice_aurora, -20.0),
    "music_layer3_rose_city_2": (rose_city_caravan, -20.0),
    "music_layer4_red_earth_2": (red_earth_gathering, -20.0),
    "music_layer5_edge_of_the_sea_2": (edge_of_the_sea_dance, -20.0),
    "music_low_lamp": (low_lamp, -26.0),
    "music_danger": (danger, -23.0),
}


def render(name):
    part, space = PIECES[name][0]()
    return part.mix(space)
