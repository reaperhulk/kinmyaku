"""Music for the village at night, in snow and in spring, and for the shop, the hand-made rooms, Finn's room and the credits.

The three village pieces keep the chords of music.py, so they can fade in over any stage of the village's mending.
"""
import numpy as np

import music as m
import synth as s
from music import Part, held
from pieces import HOME, HOME_TUNE, PIECES, THIRD, line, low

NIGHT = line(["74:5 72 70:2", "67:6 -:2", "72:3 70 67:4", "69:7 -", "70:3 74 79:4", "75:5 74 70:2", "74:4 72 70:3", "69:3 67 62:4",
              "79:5 75 74:2", "74:3 70 77:4", "75:3 74 72:4", "70:6 -:2", "67:3 72 75:4", "74:2 70 67:4 -", "69:3 70 69 67 66:2", "62:7 -"])


def village_night():
    """Everyone asleep but one flute player on the terrace, and one string now and then."""
    p = Part("night", 128)
    p.pads(0.034, send=0.8, notes=slice(0, 3), rolloff=2.2, attack=3, release=3.4)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        p.at(at, s.koto(low(root), 6, 0.45, seed="bass"), 0.26, -0.1, 0.45)
        for beat, note in ((3, chord[2]), (3.5, chord[3])) if i % 2 else ((5, chord[1] + 12),):
            p.at(at + beat, s.koto(note, 5, 0.32, seed="low"), 0.34, -0.35, 0.55)
        for k, beat in enumerate((2, 6.5)):  # stars
            p.at(at + beat, s.glass([chord[3], chord[2]][k] + 24, 0.32, seed=k), 0.085, 0.7 * (-1) ** (i + k), 1.0)
        if i % 4 == 0:
            p.at(at, s.bowl(62 if i % 8 == 0 else 67, 0.55), 0.085, 0.4, 0.8)
        if 8 <= i < 14:
            p.at(at, s.choir(chord[0], held(7.4) + 0.8, seed="night"), 0.055, send=0.9, loose=0.02)
    for beat, beats, note in NIGHT:
        p.at(beat, s.flute(note - 12 if beat < 32 else note, held(beats) + 0.2, 0.75, breath=0.42, scoop=-110, vibrato=20), 0.070, 0.15, 0.75, loose=0.03)
    return p, s.room("sleeping valley", 3.8, 3000, 0.04)


def village_snow():
    """Snow on every roof. The tune is played on little bells, with a harp turning slowly in threes."""
    p = Part("snow", 128)
    p.pads(0.030, octave=12, send=0.7, notes=slice(0, 3), rolloff=2.4, partials=4, attack=3, release=3.2)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        p.at(at, s.harp(low(root), 6, 0.5, "bass"), 0.26, 0, 0.4)
        ring = [chord[1], chord[2], chord[3], chord[2] + 12, chord[3], chord[2]]
        for k in range(1, 12):
            p.at(at + k * 2 * THIRD, s.harp(ring[k % 6], 4, 0.34 if k % 3 else 0.42), 0.20, -0.4, 0.45)
        if i % 2 == 0:
            for k in range(4):  # sleigh bells a long way off
                p.at(at + 4 + k, s.jingle(0.3, seed=k), 0.06, 0.6, 0.6)
        if 4 <= i < 14:
            p.at(at, s.bowed(chord[3], held(7) + 0.6, vibrato=9), 0.030, -0.5, 0.8)
    for beat, note, vel, *_ in m.KOTO_A + m.KOTO_A2 + m.KOTO_END:
        p.at(beat, s.glass(note + 12, vel * 0.85, seed="box"), 0.16, 0.2, 0.55, loose=0.02)
        if beat % 2 == 0:
            p.at(beat, s.koto(note, 5, vel * 0.55), 0.24, -0.15, 0.5)
    for beat, beats, note in m.FLUTE:
        if 64 <= beat < 96:
            p.at(beat, s.flute(note, held(beats) + 0.1, 0.7, breath=0.4), 0.058, 0.1, 0.8)
    return p, s.room("snowed in", 2.8, 5200, 0.03)


PETALS = line(["79 81 82 79 75:3 -", "75:1/2 77:1/2 79 82:2 77:3 -", "79 75 72 75 79:3 -", "81 79:1/2 77:1/2 74:2 70:3 -"], start=64)


def village_blossom():
    """Spring: petals coming down in quick, light runs, and everybody out in the street with a cup of tea."""
    p = Part("blossom", 128)
    p.pads(0.028, send=0.5, rolloff=2.1)
    r = s.rng("petals")
    for i, (root, chord) in enumerate(p.chords):
        at, middle = i * 8, 2 <= i < 15
        p.at(at, s.koto(low(root), 5, 0.5, seed="bass"), 0.30, 0, 0.25)
        p.at(at + 4, s.koto(low(root) + 12, 4, 0.35, seed="bass"), 0.20, 0, 0.3)
        steps = [chord[1], chord[2], chord[3], chord[1] + 12, chord[2] + 12, chord[3], chord[2], chord[3]]
        for k in range(16):
            if middle or k % 2 == 0:
                p.at(at + k / 2, s.valiha(steps[k % 8], vel=0.42 if k % 4 else 0.52), 0.24, 0.45, 0.35)
        if i % 2:  # a handful of petals let go together
            fall = sorted({n + o for n in chord for o in (12, 24)}, reverse=True)[:7]
            for k, note in enumerate(fall):
                p.at(at + 6 + 0.21 * k, s.harp(note, 3, 0.42 - 0.03 * k), 0.17, 0.6 - 0.2 * k, 0.6)
        if middle:
            for beat, vel in [(0, .45), (2.5, .25), (4, .38), (6.5, .28)]:
                p.at(at + beat, s.drum(78, vel, 1.0, 0.16, decay=0.55), 0.24, -0.05, 0.25)
            for k, beat in enumerate([1.5, 3, 5.5, 7]):
                p.at(at + beat, s.marimba(chord[[2, 3, 1, 3][k]] + 12, 0.4), 0.11, -0.55, 0.35)
    for beat, note, vel, *press in m.KOTO_A + m.KOTO_A2 + m.KOTO_END:
        p.at(beat, s.koto(note, vel=vel, press=press[0] if press else 0), 0.36, -0.2, 0.32)
    for beat, beats, note in PETALS:
        p.at(beat, s.flute(note, held(beats) + 0.05, breath=0.22, scoop=-40, flick=200 if beats >= 2 else 0), 0.065, 0.2, 0.55)
    for beat, beats, note in m.FLUTE:
        if beat >= 64:
            p.at(beat, s.bowed(note, held(beats) + 0.2), 0.026, -0.45, 0.6)
    for k in range(26):
        p.at(r.uniform(0, 128), s.glass([91, 93, 98, 103][k % 4], 0.3), 0.045, r.uniform(-0.9, 0.9), 0.9)
    return p, s.room("orchard", 2.4, 4800, 0.025)


SHOP = line(["67 70:1/2 74:1/2 - 74:1/2 72:1/2 70 67 -:2", "- 63:1/2 67:1/2 70 75 74:1/2 70:1/2 67 -:2", "72 75:1/2 79:1/2 - 75 74 72 -:2", "69 70:1/2 69:1/2 67 66 62:2 -:2",
             "67 70:1/2 74:1/2 - 79 77:1/2 74:1/2 70 -:2", "75:1/2 74:1/2 72 70 67 63:2 -:2", "70 74 77 74:1/2 70:1/2 72 70 -:2", "69 66 62 66:1/2 69:1/2 62:2 -:2"])


def shop():
    """Browsing: plucked strings and wooden blocks with a small skip in their step."""
    p = Part("shop", 64, m.CHORDS[:8])
    p.pads(0.020, send=0.35, notes=slice(1, 3), rolloff=2.2)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        for k, beat in enumerate((0, 2, 4, 6)):  # a round, short bass that walks
            p.at(at + beat, s.kalimba([low(root), low(root) + 7, low(root) + 12, low(root) + 7][k], 0.6, 1.6), 0.42, 0, 0.15)
        for beat in (1, 3, 5, 7):
            for note in chord[1:3]:
                p.at(at + beat + 0.02, s.koto(note, 0.6, 0.4, seed="low"), 0.34, 0.4, 0.2)
        for k in range(8):
            p.at(at + k, s.shaker(0.35, k % 5), 0.15, 0.6, 0.2)
            p.at(at + k + 2 * THIRD, s.shaker(0.22, (k + 2) % 5), 0.15, 0.6, 0.2)
        for beat, vel in [(1, .4), (3 + 2 * THIRD, .3), (5, .4), (7, .35), (7 + 2 * THIRD, .3)]:
            p.at(at + beat, s.tek(vel, 700, seed=int(beat)), 0.26, -0.5, 0.25)
        p.at(at + 7, s.glass(chord[3] + 12, 0.4), 0.07, 0.5, 0.6)
        p.at(at + 7 + 2 * THIRD, s.glass(chord[2] + 24, 0.35), 0.06, 0.5, 0.6)
    for beat, beats, note in SHOP:
        swung = beat + THIRD / 2 if beat % 1 == 0.5 else beat
        p.at(swung, s.marimba(note, 0.75), 0.28, -0.2, 0.25)
        p.at(swung, s.koto(note + (12 if beat >= 32 else 0), 2, 0.6), 0.36, -0.1, 0.25)
    return p, s.room("small shop", 0.9, 4200, 0.01)


def rooms():
    """A hand-made room: something here was built by someone, and it wants to be worked out. Clockwork, and a question."""
    p = Part("rooms", 64, m.CHORDS[:8])
    p.pads(0.034, send=0.6, notes=slice(0, 2), rolloff=1.8)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        p.at(at, s.harp(low(root), 5, 0.55, "bass"), 0.28, 0, 0.35)
        wheel = [chord[1], chord[3], chord[2], chord[1] + 12, chord[3]]  # five notes going round against eight
        for k in range(16):
            p.at(at + k / 2, s.kalimba(wheel[(i * 16 + k) % 5], 0.5 if k % 4 == 0 else 0.34, 1.8), 0.14, -0.45, 0.4)
        if i >= 2:
            for k in range(10):  # a second wheel, turning more slowly
                p.at(at + 0.75 * k, s.marimba([chord[2], chord[1], chord[3]][k % 3] + 12, 0.32), 0.13, 0.5, 0.4)
        for k in range(8):
            p.at(at + k, s.tek(0.24 if k % 2 else 0.34, 900 if k % 2 else 760, seed=k % 3), 0.20, 0.25, 0.4)
        p.at(at, s.drum(60, 0.4, 1.6, 0.08, decay=1.1), 0.26, 0, 0.4)
    for beat, beats, note in line(["-:2 74 75 79:3 -", "-:2 74 70 67:3 -", "-:2 72 75 79:3 -", "-:2 74 70 69:3 -", "-:2 81 82 79:3 -", "-:2 79 77 75:3 -", "-:2 77 74 70:3 -", "-:2 69 66 62:3 -"]):
        p.at(beat, s.glass(note + 12, 0.6), 0.12, 0.1, 0.8)
        if beats >= 3:
            p.at(beat, s.flute(note, held(beats), 0.7, breath=0.4), 0.06, 0.3, 0.8)
    return p, s.room("hidden room", 3.0, 3800, 0.03)


LULLABY = ["71:2 74 71:2 69 67:2", "69:2 74 69:2 67 66:2", "67:2 71 74:2 71 76:2", "74:2 72 71:2 69 67:2", "71:2 74 79:2 78 74:2", "76:2 74 71:2 69 71:2", "72:2 71 69:2 67 64:2", "66:2 69 66:4 -"]


def finns_room():
    """A lullaby on a wind-up music box, slowing for nobody, with a warm hum beneath it."""
    p = Part("finn", 64, HOME)
    p.pads(0.040, send=0.5, notes=slice(0, 3), rolloff=2.3, attack=2.6, release=3)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        # The box: a broken chord in high, plucked steel, always the same strength.
        for k, note in enumerate([chord[1], chord[2], chord[3], chord[2]] * 2):
            p.at(at + k, s.glass(note + 12, 0.42, 2.0, seed="box"), 0.10, 0.25, 0.4, loose=0.006)
        p.at(at, s.harp(low(root), 6, 0.45, "bass"), 0.24, -0.1, 0.35)
        p.at(at + 4, s.harp(chord[1], 5, 0.3), 0.18, -0.2, 0.4)
        if i >= 4:
            p.at(at, s.choir(chord[0], held(7.4) + 0.8, seed="hush"), 0.05, send=0.7, loose=0.02)
    for beat, beats, note in line(LULLABY):
        p.at(beat, s.glass(note + 12, 0.72, seed="box"), 0.18, 0, 0.45, loose=0.008)
        p.at(beat, s.marimba(note, 0.45), 0.15, 0, 0.35, loose=0.008)
    return p, s.room("nursery", 1.4, 4200, 0.012)


def credits():
    """Everyone she met on the way down takes a turn with the tune: ice, desert, red earth and sea, then all together."""
    p = Part("credits", 128, HOME * 2)
    p.pads(0.034, send=0.5, rolloff=2.0, attack=2.4, release=2.8)
    tune = line(HOME_TUNE)
    for i, (root, chord) in enumerate(p.chords):
        at, full = i * 8, i >= 8
        for k, note in enumerate([low(root), chord[1], chord[2], chord[3], chord[1] + 12, chord[3], chord[2], chord[1]]):
            p.at(at + k, s.harp(note, 5, 0.55 if k == 0 else 0.38), 0.26, -0.35, 0.35)
        for beat, vel in [(0, .6), (2.5, .35), (4, .5), (6.5, .35)]:
            p.at(at + beat, s.drum(74, vel, 1.2, 0.18, decay=0.7), 0.27, 0, 0.25)
        for k in range(16):
            if i >= 2:
                p.at(at + k / 2, s.shaker([0.42, 0.2, 0.32, 0.2][k % 4], k % 5), 0.10, 0.6, 0.2)
        for k, beat in enumerate([0.5, 1.5, 3, 5.5, 7]) if i >= 4 else ():
            p.at(at + beat, s.marimba([chord[2], chord[3], chord[1], chord[3], chord[2]][k] + 12, 0.45), 0.12, -0.55, 0.3)
        if full:
            for beat, vel in [(0, .8), (3, .4), (3.5, .5), (4, .7), (7, .45), (7.5, .55)]:
                p.at(at + beat, s.drum(60, vel, 1.7, 0.5, 0.3, 1.1, seed="taiko"), 0.27, -0.05, 0.35)
            for k in range(8):
                p.at(at + k + 0.5, s.jingle(0.4, seed=k % 4), 0.10, -0.6, 0.35)
            for note in (chord[0], chord[2]):
                p.at(at, s.choir(note, held(7.4) + 0.8, seed="street"), 0.060, send=0.6, loose=0.02)
    for beat, beats, note in tune:
        turn = int(beat // 16)  # two chords each
        play, gain, pan = [(lambda n: s.koto(n, vel=0.8), 0.38, -0.2), (lambda n: s.glass(n + 12, 0.75), 0.17, 0.3),
                           (lambda n: s.oud(n, 2.6, 0.75), 0.60, -0.3), (lambda n: s.kalimba(n, 0.8), 0.22, 0.25)][turn]
        p.at(beat, play(note), gain, pan, 0.4)
        if turn in (1, 3):
            p.at(beat, s.marimba(note, 0.5), 0.16, pan, 0.3)
        # The second time round, everyone has it.
        late = beat + 64
        p.at(late, s.koto(note, vel=0.85, press=30 if beats >= 3 else 0), 0.36, -0.2, 0.35)
        p.at(late, s.flute(note, held(beats) + 0.05, breath=0.24, flick=200 if beats >= 2 else 0), 0.066, 0.15, 0.55)
        if beats >= 1:
            under = max(n + o for n in p.chords[int(late) // 8][1] for o in (0, -12) if n + o < note - 2)
            p.at(late, s.bowed(under, held(beats) + 0.2), 0.038, -0.4, 0.55)
            p.at(late, s.valiha(note, vel=0.6), 0.36, 0.5, 0.35)
        if beats >= 2:
            p.at(late, s.mandolin(note, held(beats)), 0.36, 0.5, 0.4)
            p.at(late, s.glass(note + 12, 0.6), 0.09, 0.4, 0.6)
    for beat, note in [(0, 67), (64, 55), (64, 67)]:
        p.at(beat, s.bowl(note, 0.75), 0.09, 0.4, 0.6)
    return p, s.room("garden", 2.6, 4600)


PIECES.update({
    "music_village_night": (village_night, -23.0),
    "music_village_snow": (village_snow, -22.0),
    "music_village_blossom": (village_blossom, -20.0),
    "music_shop": (shop, -21.0),
    "music_rooms": (rooms, -21.0),
    "music_finns_room": (finns_room, -22.0),
    "music_credits": (credits, -19.0),
})
