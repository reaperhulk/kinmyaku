"""The village theme, the five layer loops and the hall of gold.

All seven share one tempo, one length and one chord plan, so any of them can play at the same time.
The village uses the miyako-bushi scale on D (D Eb G A Bb, with C in passing). Those notes are also
in the D Hijaz scale of the Rose City loop, which is why the two can overlap without clashing. Red Earth and Edge of the Sea use G minor, which holds
the same notes and adds F.
"""
import numpy as np

import synth as s
from synth import SR

BEAT = 45000  # 64 beats a minute, a whole number of samples
BEATS = 128
LENGTH = BEAT * BEATS  # two minutes

# One chord for every eight beats: the root and the notes above it.
G, E, C, D, B = (43, (55, 62, 67, 70)), (39, (55, 58, 63, 70)), (36, (55, 60, 63, 67)), (38, (50, 57, 62, 69)), (46, (58, 62, 67, 70))
CHORDS = [G, E, C, D, G, E, B, D, E, B, C, G, C, E, D, D]


class Part(s.Loop):
    def __init__(self, name, beats=BEATS, chords=CHORDS):
        super().__init__(beats * BEAT)
        self.r = s.rng(name)
        self.chords = chords

    def at(self, beat, x, gain=1.0, pan=0.0, send=0.3, loose=0.012):
        """Places a sound on a beat, a few milliseconds early or late as a player would."""
        self.add(x, beat * BEAT + self.r.normal(0, loose) * SR, gain * self.r.uniform(0.9, 1.05), pan, send)

    def pads(self, gain, octave=0, send=0.5, notes=slice(None), **kind):
        for i, (_, chord) in enumerate(self.chords):
            for j, note in enumerate(chord[notes]):
                x = s.pad(note + octave, 8 * BEAT / SR + 2.4, seed=f"{i}{j}", **kind)
                self.at(i * 8 - 0.6, x, gain, send=send, loose=0)


def held(beats):
    return beats * BEAT / SR


# (beat, note, loudness, and for some notes a press of the string in cents)
KOTO_A = [
    (0, 74, .85), (1, 70, .6), (1.5, 69, .55), (2, 67, .75), (4, 69, .55), (5, 70, .6), (6, 74, .8, 60),
    (8, 75, .8), (9, 74, .65), (9.5, 70, .55), (10, 67, .7), (13, 70, .5), (14, 74, .65),
    (16, 75, .7), (17.5, 74, .6), (18, 79, .85, 40), (20, 75, .6), (21, 74, .55), (22, 72, .6),
    (24, 74, .7), (25, 70, .55), (25.5, 69, .5), (26, 69, .7, 50), (29, 62, .4), (29.5, 69, .45), (30, 74, .55),
]
KOTO_A2 = [
    (32, 74, .8), (33, 79, .8), (34, 75, .7), (34.5, 74, .6), (35, 70, .6), (37, 69, .5), (37.5, 70, .5), (38, 74, .7, 60),
    (40, 79, .85), (41, 82, .75), (42, 81, .7), (42.5, 79, .6), (43, 75, .65), (45, 74, .5), (46, 70, .6),
    (48, 74, .75), (49.5, 70, .55), (50, 79, .8, 40), (52, 74, .55), (53, 72, .5), (54, 70, .6),
    (56, 69, .7), (57, 70, .5), (57.5, 69, .5), (58, 62, .65),
]
KOTO_END = [
    (96, 72, .6), (97, 75, .7), (98, 79, .8), (100, 75, .55), (101, 74, .5), (102, 72, .55),
    (104, 70, .6), (105, 74, .65), (106, 79, .75, 40), (109, 75, .5), (110, 74, .55),
    (112, 69, .65), (113, 70, .5), (113.5, 69, .45), (114, 62, .6), (118, 63, .4), (119, 62, .5), (120, 57, .5),
]
FLUTE = [
    (64, 3.6, 67), (68, 1.4, 70), (69.5, 2.4, 74), (72, 1.8, 74), (74, 1, 72), (75, 4, 70),
    (80, 1.9, 72), (82, 1.4, 75), (83.5, 3.8, 74), (88, 1.8, 70), (90, 1, 69), (91, 4, 67),
    (28, 3, 69), (59.5, 1.3, 69), (61, 2.7, 74), (115, 2.6, 69), (122, 4.5, 62),
]


def village():
    p = Part("village")
    p.pads(0.034, send=0.6)
    for beat, note, vel, *press in KOTO_A + KOTO_A2 + KOTO_END:
        p.at(beat, s.koto(note, vel=vel, press=press[0] if press else 0), 0.34, -0.22, 0.30)
    # A second, softer koto walks up the chord. It thins out at the start and end.
    for i, (root, chord) in enumerate(CHORDS):
        walk = [(0, root + 12), (1, chord[1]), (2, chord[2]), (3, chord[3]), (4.5, chord[2]), (6, chord[1])]
        if i in (0, 1, 14, 15):
            walk = walk[:1] + walk[2:3] + walk[-1:]
        if 8 <= i < 12:  # under the flute it moves twice as often
            walk += [(1.5, chord[3]), (2.5, chord[1]), (5.25, chord[3]), (6.75, chord[2])]
        for beat, note in walk:
            p.at(i * 8 + beat, s.koto(note, vel=0.38, seed="low"), 0.24, 0.34, 0.36)
    for k, note in enumerate([50, 55, 57, 58, 62, 67, 69, 70, 74]):  # a run of strings into the flute
        p.at(63 + k * 0.105, s.koto(note, vel=0.3 + 0.03 * k), 0.20, 0.1, 0.4, loose=0.004)
    for beat, beats, note in FLUTE:
        p.at(beat, s.flute(note, held(beats), breath=0.30), 0.10 if 64 <= beat < 96 else 0.065, 0.12, 0.55)
    for beat, note in [(0, 62), (32, 67), (64, 62), (96, 67)]:
        p.at(beat, s.bowl(note, 0.7), 0.085, 0.45, 0.6)
    return p, s.room("garden", 2.6, 4200)


def cedar_roots():
    """Layer 1: hollow wood, a slow heartbeat drum and water falling into a buried jar."""
    p = Part("cedar")
    p.pads(0.06, octave=-12, send=0.35, notes=slice(1, 3), rolloff=1.6)
    for i, (root, chord) in enumerate(CHORDS):
        at = i * 8
        p.at(at, s.koto(root if root > 40 else root + 12, 5, 0.6, seed="bass"), 0.42, -0.1, 0.18)
        p.at(at + 5, s.koto(root + 12, 4, 0.4, seed="bass"), 0.26, -0.1, 0.2)
        for beat, vel in [(0, 0.75), (0.75, 0.42), (4, 0.6)] + ([(6.5, 0.35), (7.25, 0.45)] if i % 2 else []):
            p.at(at + beat, s.drum(66, vel, 1.3, 0.16), 0.36, 0, 0.22)
        # Two wooden patterns that fit into each other's gaps, busier in the middle of the loop.
        tune = [chord[1], chord[2], chord[3], chord[2], chord[0] + 12, chord[2]]
        busy = 4 <= i < 12
        for k, beat in enumerate([0.5, 1.5, 2, 3.5, 4.5, 5.5] if busy else [1.5, 3.5, 5.5]):
            p.at(at + beat, s.marimba(tune[k], 0.5 + 0.12 * (k % 2)), 0.20, -0.45, 0.3)
        for k, beat in enumerate([2.75, 3, 6.5, 7] if busy else [3, 6.5]):
            p.at(at + beat, s.marimba(tune[(k + 2) % 6] + 12, 0.42), 0.13, 0.5, 0.4)
    for beat, beats, note in [(10, 3, 58), (13.5, 2, 55), (43, 4, 62), (76, 2, 58), (78.5, 3.5, 55), (107, 4, 58)]:
        p.at(beat, s.flute(note, held(beats), breath=0.38), 0.085, 0.25, 0.6)
    scale = [74, 75, 79, 81, 82, 86, 87, 91]
    for k in range(46):  # drops land wherever they like
        beat = p.r.uniform(0, BEATS)
        f = s.hz(scale[p.r.integers(len(scale))])
        for echo in range(p.r.integers(1, 4)):
            p.at(beat + echo * p.r.uniform(0.16, 0.3), s.drip(f, 0.8 * 0.6 ** echo, seed=k), 0.10, p.r.uniform(-0.8, 0.8), 1.1)
    return p, s.room("hollow", 3.4, 2600, 0.03)


def fire_and_ice():
    """Layer 2: glass and bowed ice above, a slow glow of lava below, and voices in bare fifths."""
    p = Part("ice")
    p.pads(0.034, octave=12, send=0.8, notes=slice(1, 4), rolloff=2.6, partials=4, attack=3.0, release=3.4)
    for i, (root, chord) in enumerate(CHORDS):
        at = i * 8
        bass = root if root > 40 else root + 12
        p.at(at - 0.4, s.pad(bass, held(8) + 2, seed=f"sub{i}", rolloff=1.5, partials=6), 0.15, send=0.2, loose=0)
        for beat, vel in [(0, 0.8), (3, 0.35)] + ([(5.5, 0.4), (6, 0.55)] if i % 4 == 3 else []):
            p.at(at + beat, s.drum(52, vel, 2.0, 0.10, 0.25, 1.6), 0.36, 0, 0.5)
        ups = [chord[1], chord[2], chord[3], chord[1] + 12, chord[2] + 12, chord[3] + 12]
        order = [0, 2, 1, 3, 4, 5] if i % 2 else [5, 3, 4, 2, 1, 0]
        beats = [0, .5, 1, 1.5, 2.5, 4] if i % 2 else [0.5, 1, 2, 3, 3.5, 5]
        for k, (beat, o) in enumerate(zip(beats, order)):
            p.at(at + beat, s.glass(ups[o] + 12, 0.75 - 0.07 * k, seed=o), 0.15, -0.7 + 0.28 * k, 0.7)
    # Parallel fifths, after the old two-part singing of Iceland.
    for beat, beats, note in [
        (16, 4, 60), (20, 3.5, 55), (24, 6.5, 50), (48, 7, 55), (56, 6.5, 50),
        (64, 4, 55), (68, 3.5, 51), (72, 7, 55), (80, 4, 60), (84, 3.5, 55), (88, 7, 55), (112, 6, 50), (118, 6, 50)]:
        for note in (note, note + 7):
            p.at(beat, s.choir(note, held(beats) + 0.8), 0.11, send=0.7, loose=0.02)
    glow = s.looping_noise(LENGTH, "lava", lambda f: (f > 30) / (1 + (f / 170) ** 3))
    wind = s.looping_noise(LENGTH, "wind", lambda f: np.exp(-((np.log2(np.maximum(f, 1) / 1500)) ** 2) / 0.5))
    turn = 2 * np.pi * np.arange(LENGTH) / LENGTH
    p.add(glow * (0.6 + 0.4 * np.sin(4 * turn)), 0, 0.013, 0, 0.1)
    p.add(wind * (0.5 + 0.5 * np.sin(5 * turn)) ** 2, 0, 0.0035, -0.5, 0.4)
    p.add(wind[::-1] * (0.5 + 0.5 * np.sin(3 * turn + 2)) ** 2, 0, 0.0035, 0.5, 0.4)
    return p, s.room("ice", 5.0, 5200, 0.035)


OUD = [
    (0, 55, .8), (1, 57, .5), (1.5, 58, .65), (2, 62, .8), (3.5, 60, .5), (4, 58, .6), (4.5, 57, .5), (5, 55, .7),
    (8, 58, .75), (9.5, 57, .5), (10, 55, .7), (11, 58, .55), (12, 63, .75), (13, 62, .65), (14, 58, .5),
    (16, 60, .75), (17, 62, .55), (17.5, 63, .6), (18, 67, .8), (19.5, 63, .5), (20, 62, .6), (21, 60, .6),
    (24, 62, .8), (24.75, 63, .5), (25, 62, .5), (25.5, 60, .5), (26, 57, .6), (27, 54, .75), (28, 55, .5), (28.5, 54, .5), (29, 50, .8),
]
NEY = [
    (32, 3, 67), (35, .9, 69), (36, 3.4, 70), (40, 2, 70), (42, .9, 69), (43, 4, 67), (48, 2, 70), (50, .8, 72), (51, 4, 74),
    (56, 1.4, 74), (57.5, .7, 75), (58.2, .7, 74), (59, 1, 72), (60, 3.6, 69),
    (96, 3, 72), (99, .9, 74), (100, 3.5, 75), (104, 2, 74), (106, .9, 72), (107, 4, 70),
    (112, 1.8, 69), (114, .8, 70), (114.8, .8, 69), (115.6, 4, 66), (121, 5.5, 62),
]


def rose_city():
    """Layer 3: oud, reed flute and frame drum in Hijaz, with the gold of the Seam at the end."""
    p = Part("rose")
    p.pads(0.05, octave=-12, send=0.3, notes=slice(1, 3), rolloff=1.5)
    for i, (root, _) in enumerate(CHORDS):
        if root == 38:  # the bright third that gives the scale its colour
            for note in (54, 57):
                p.at(i * 8 - 0.4, s.pad(note, held(8) + 2, seed=f"third{i}"), 0.045, send=0.5, loose=0)
        p.at(i * 8, s.oud(root if root > 40 else root + 12, 3.5, 0.7, "bass"), 0.36, -0.05, 0.15)
        p.at(i * 8 + 4, s.oud(root + 12, 3, 0.45, "bass"), 0.22, -0.05, 0.2)
    # The oud tune comes back lower and fuller under the third section.
    for shift, vel_scale in ((0, 1), (64, 0.9)):
        for beat, note, vel in OUD:
            i = int(beat + shift) // 8
            if shift and CHORDS[i][0] != CHORDS[int(beat) // 8][0]:
                root, chord = CHORDS[i]
                note = min((n + o for n in chord for o in (-12, 0, 12)), key=lambda n: abs(n - note))
            p.at(beat + shift, s.oud(note, vel=vel * vel_scale, slide=-60 if vel > .72 else 0), 0.33, -0.3, 0.25)
    for beat, beats, note in NEY:
        p.at(beat, s.flute(note, held(beats), breath=0.5, scoop=-110, vibrato=20, reed=0.12), 0.07, 0.3, 0.55)
    for bar in range(BEATS // 4):
        at, full = bar * 4, bar % 8 not in (0, 7)
        for beat, vel in [(0, 0.8), (2, 0.6)] + ([(1.75, 0.3)] if full else []):
            p.at(at + beat, s.drum(82, vel, 0.9, 0.5, 0.25, 0.6), 0.30, 0.05, 0.25)
        for beat, vel in [(0.5, 0.6), (1.5, 0.7), (3, 0.75)] + ([(2.75, 0.3), (3.5, 0.4), (3.75, 0.3)] if full else []):
            p.at(at + beat, s.tek(vel, seed=int(beat * 4)), 0.21, 0.2, 0.35)
        if full:
            for k in range(8):
                p.at(at + k / 2, s.jingle(0.30 + 0.25 * (k % 2), seed=k % 4), 0.075, -0.55, 0.3)
    for beat in (112, 116, 120, 124):  # flecks of gold
        for k, note in enumerate([74, 78, 81, 86]):
            p.at(beat + 0.5 + k * 0.25, s.glass(note, 0.6), 0.05, -0.5 + 0.33 * k, 0.8)
    return p, s.room("hall", 3.6, 3400, 0.04)


VALIHA = [
    (32, 74, .8), (32.67, 79, .7), (33.33, 77, .6), (34, 74, .75), (35, 70, .55), (35.67, 72, .55), (36, 74, .7), (37.33, 70, .55), (38, 67, .65),
    (40, 75, .8), (40.67, 79, .7), (41.33, 77, .6), (42, 75, .75), (43, 70, .55), (43.67, 72, .55), (44, 75, .7), (45.33, 74, .55), (46, 70, .65),
    (48, 74, .8), (48.67, 77, .65), (49.33, 79, .7), (50, 82, .85), (51, 79, .6), (51.67, 77, .55), (52, 74, .7), (53.33, 72, .55), (54, 70, .65),
    (56, 69, .75), (56.67, 74, .7), (57.33, 72, .55), (58, 69, .7), (59, 67, .5), (59.67, 69, .55), (60, 74, .7), (62, 69, .5),
    (96, 75, .7), (97.33, 72, .55), (98, 67, .65), (100, 72, .55), (100.67, 74, .55), (101.33, 75, .6), (102, 79, .7),
    (104, 79, .7), (105.33, 75, .55), (106, 70, .65), (108, 72, .5), (108.67, 70, .5), (109.33, 67, .5), (110, 70, .6),
    (112, 74, .65), (113.33, 69, .5), (114, 72, .55), (116, 69, .5), (118, 67, .4), (120, 69, .5), (122, 62, .45),
]
# Two voices a third or a fourth apart, moving together.
SINGING = [
    (64, 3, 63, 67), (67, 1, 62, 65), (68, 2.8, 58, 63), (72, 3, 62, 65), (75, 1, 63, 67), (76, 2.8, 62, 65),
    (80, 3, 63, 67), (83, 1, 62, 65), (84, 2.8, 60, 63), (88, 3, 58, 62), (91, 1, 57, 60), (92, 3.4, 55, 58),
]


def red_earth():
    """Layer 4: thumb pianos in threes against twos, bamboo zither, clay pots, a breathing drone and singing."""
    p = Part("red earth")
    p.pads(0.030, send=0.4, notes=slice(1, 3), rolloff=1.8)
    third = 1 / 3
    for i, (root, chord) in enumerate(CHORDS):
        at = i * 8
        full, middle = 8 <= i < 12, 3 <= i < 13
        p.at(at - 0.3, s.drone(root, held(8) + 1.2, i, SR / BEAT / 2), 0.07, 0, 0.2, loose=0)
        # The left thumb keeps the beat and the right thumb plays three notes to every two of them.
        low = [root + 12, chord[1], chord[2], chord[1], root + 12, chord[2], chord[1], chord[2]]
        for k, note in enumerate(low):
            if middle or k % 2 == 0:
                p.at(at + k, s.kalimba(note, 0.62 if k % 4 == 0 else 0.48, seed="left"), 0.27, -0.35, 0.25)
        high = [chord[3], chord[2], chord[3], chord[1], chord[2], chord[3] - 12 if i % 2 else chord[2]]
        for k in range(12):
            if middle or k % 3 != 1:
                p.at(at + k * 2 * third, s.kalimba(high[k % 6] + 12, 0.55 - 0.12 * (k % 3 > 0), seed="right"), 0.17, 0.35, 0.35)
        if full:  # a second player falls into the gaps
            for k in range(8):
                p.at(at + k + third, s.kalimba(high[(k * 2 + 1) % 6] + 12, 0.34, seed="third"), 0.13, 0.65, 0.4)
        for beat, vel, f in [(0, 0.8, 92), (1.67, 0.4, 128), (4, 0.65, 92), (6.67, 0.45, 128)] + (
                [(2.67, 0.35, 128), (3, 0.5, 104), (5.33, 0.35, 128), (7.33, 0.45, 104)] if middle else []):
            p.at(at + beat, s.pot(vel, f), 0.36, 0.12, 0.2)
        if middle:
            for k in range(24):
                p.at(at + k * third, s.shaker([0.5, 0.2, 0.32][k % 3], k % 5), 0.16, -0.6, 0.2)
    for beat, note, vel in VALIHA:
        p.at(beat, s.valiha(note, vel=vel), 0.52, 0.18, 0.32)
    for beat, beats, *notes in SINGING:
        for k, note in enumerate(notes):
            p.at(beat, s.choir(note, held(beats) + 0.7, seed=k), 0.16, send=0.5, loose=0.02)
    for i in range(8, 12):  # the zither answers each line of the singing
        chord = CHORDS[i][1]
        for k, note in enumerate([chord[2], chord[3], chord[1] + 12, chord[3], chord[2]]):
            p.at(i * 8 + 6 + k * third, s.valiha(note + 12 if note < 60 else note, vel=0.62 - 0.05 * k), 0.44, 0.18, 0.35)
    return p, s.room("red cave", 2.4, 3000, 0.02)


WHISTLE = [
    (0, 2.9, 67), (3, .9, 70), (4, 2.6, 74), (6.67, .6, 72), (7.33, .6, 70), (8, 2.9, 70), (11, .9, 67), (12, 3.6, 63),
    (16, 1.9, 67), (18, .9, 72), (19, .9, 74), (20, 2.6, 75), (22.67, .6, 74), (23.33, .6, 72), (24, 2.9, 74), (27, .9, 72), (28, 3.6, 69),
    (64, 1.9, 79), (66, .9, 77), (67, .9, 75), (68, 2.6, 75), (70.67, .6, 77), (71.33, .6, 79), (72, 2.9, 82), (75, .9, 79), (76, 3.5, 77),
    (80, 1.9, 79), (82, .9, 77), (83, .9, 75), (84, 2.6, 72), (86.67, .6, 74), (87.33, .6, 75), (88, 2.9, 74), (91, .9, 72), (92, 3.8, 70),
]
MANDOLIN = [
    (32, 3, 82), (35, 1, 81), (36, 3.4, 79), (40, 3, 79), (43, 1, 77), (44, 3.4, 75),
    (48, 3, 77), (51, 1, 79), (52, 3.4, 74), (56, 3, 74), (59, 1, 72), (60, 3.2, 69),
]
FIDDLE = [
    (38, 1.9, 62), (46, 1.9, 58), (54, 1.9, 65), (62, 1.9, 62),
    (64, 3.9, 70), (68, 3.9, 67), (72, 3.9, 74), (76, 3.9, 70), (80, 3.9, 72), (84, 3.9, 67), (88, 3.9, 70), (92, 3.9, 62),
    (96, 3.9, 63), (100, 3.9, 67), (104, 3.9, 70), (108, 3.9, 67), (112, 3.9, 69), (116, 3.9, 66), (120, 6.5, 62),
]


def edge_of_the_sea():
    """Layer 5: a slow air for harp and low whistle, with mandolin, fiddle, a skin drum and knocked stones."""
    p = Part("sea")
    p.pads(0.036, send=0.6, notes=slice(0, 3), rolloff=2.0, attack=3.0, release=3.2)
    third = 1 / 3
    for i, (root, chord) in enumerate(CHORDS):
        at, middle = i * 8, 4 <= i < 12
        bass = root if root > 40 else root + 12
        for half in (0, 4):
            p.at(at + half, s.harp(bass, 6, 0.7 - half / 25, "bass"), 0.34, -0.1, 0.25)
        # The harp rolls like a swell, up and back, twice in each chord.
        roll = [bass + 12, chord[1], chord[2], chord[3], chord[1] + 12, chord[3], chord[2], chord[3], chord[2], chord[1], chord[2], chord[1]]
        for k, note in enumerate(roll + roll):
            if k and (middle or k % 12 not in (1, 5, 8, 10)):
                p.at(at + k * third, s.harp(note, 4, 0.36 + 0.16 * np.sin(np.pi * (k % 12) / 11)), 0.25, -0.45 + 0.05 * (k % 12), 0.4)
        p.at(at, s.drum(56, 0.55, 1.8, 0.08, 0.2, 1.3, seed="skin"), 0.30, 0, 0.4)
        if middle:
            for beat, vel in [(0, .6), (.67, .28), (1, .42), (1.67, .28), (2, .5), (2.67, .28), (3, .42), (3.33, .22), (3.67, .3)]:
                for half in (0, 4):
                    p.at(at + half + beat, s.drum(88, vel, 0.8, 0.35, 0.18, 0.5, seed="tipper"), 0.60, 0.2, 0.25)
        if 8 <= i < 12:
            for beat in (1.67, 3, 5.67, 7, 7.33):
                stone = s.modal([1, 1.71, 2.6], [1, 0.5, 0.25], [0.09, 0.06, 0.04], 1250 if beat % 1 else 1020, 0.2)
                p.at(at + beat, s.fade(stone, 0.0008, 0.05), 0.10, -0.6, 0.6)
    for beat, beats, note in WHISTLE:
        x = s.flute(note, held(beats), breath=0.20, scoop=-45, vibrato=14, flick=200 if beats > 0.8 else 0)
        p.at(beat, x, 0.085, 0.15, 0.6)
    for beat, beats, note in MANDOLIN:
        p.at(beat, s.mandolin(note, held(beats)), 0.75, 0.42, 0.4)
        p.at(beat, s.mandolin(min((n for n in CHORDS[int(beat) // 8][1] if n < note - 2), key=lambda n: note - n), held(beats), 0.6), 0.52, 0.55, 0.4)
    for beat, beats, note in FIDDLE:
        p.at(beat, s.bowed(note, held(beats) + 0.3), 0.055, -0.3, 0.5)
    return p, s.room("sea cave", 4.2, 4000, 0.035)


def seam():
    """The Seam: the village tune, slowed and spread through a vast hall, with a voice from every layer on the way down."""
    p = Part("seam")
    p.pads(0.036, send=0.7, notes=slice(0, 4), rolloff=2.1, attack=3.0, release=3.4)
    third = 1 / 3
    for i, (root, chord) in enumerate(CHORDS):
        at, high = i * 8, 8 <= i < 12
        bass = root if root > 40 else root + 12
        p.at(at - 0.4, s.pad(bass, held(8) + 2, seed=f"deep{i}", rolloff=1.5, partials=6), 0.11, send=0.2, loose=0)
        p.at(at, s.koto(bass, 6, 0.6, seed="bass"), 0.32, 0, 0.35)
        p.at(at, s.drum(50, 0.7 if high else 0.45, 2.4, 0.08, 0.22, 1.8, seed="hall"), 0.32, 0, 0.6)
        # Light running along the gold: up in one chord, back down in the next.
        run = [chord[1], chord[2], chord[3], chord[1] + 12, chord[2] + 12, chord[3] + 12]
        for k, note in enumerate(run if i % 2 == 0 else run[::-1]):
            p.at(at + 4 + k * third, s.glass(note + 12, 0.35 + 0.05 * k, 5, seed=k), 0.10, -0.75 + 0.3 * k, 0.9)
        if high:  # the harp opens the hall out under the flute
            for k in range(24):
                note = [bass + 12, chord[1], chord[2], chord[3], chord[2], chord[1]][k % 6] + (12 if k % 12 > 6 else 0)
                p.at(at + k * third, s.harp(note, 4, 0.34 + 0.12 * (k % 6 == 0)), 0.20, -0.4 + 0.07 * (k % 12), 0.5)
    for beat, note in [(0, 50), (0, 62), (32, 55), (64, 55), (64, 67), (96, 60)]:
        p.at(beat, s.bowl(note, 0.8), 0.13, 0.3, 0.7)
    # Only the notes of the tune that fall on a beat, so each one has room to ring.
    for beat, note, vel, *press in KOTO_A + KOTO_END:
        if beat == int(beat):
            p.at(beat, s.koto(note, 5.5, vel * 0.9, press[0] if press else 0), 0.34, -0.15, 0.6)
    # Each layer remembers the tune in its own instrument: wood, ice, oud and thumb piano.
    for beat, note, vel, *_ in KOTO_A2:
        if beat < 40:
            p.at(beat, s.marimba(note, vel), 0.34, -0.4, 0.6)
            p.at(beat, s.marimba(note - 12, vel * 0.7), 0.26, -0.3, 0.6)
        elif beat < 48:
            p.at(beat, s.glass(note + 12, vel, 5), 0.17, 0.4, 0.9)
        elif beat < 56:
            p.at(beat, s.oud(note, 3, vel, slide=-60 if vel > .72 else 0), 0.75, -0.3, 0.5)
        else:
            p.at(beat, s.kalimba(note, vel, seed="hall"), 0.40, 0.3, 0.6)
            p.at(beat + third, s.kalimba(note + 12, vel * 0.5, seed="hall"), 0.24, 0.6, 0.7)
    for beat, beats, note in FLUTE:
        if 64 <= beat < 96:
            p.at(beat, s.flute(note, held(beats) + 0.2, breath=0.24), 0.105, 0.1, 0.8)
    for beat, beats, *notes in [(40, 7, 58, 63), (56, 6.5, 57, 62), (64, 7.4, 58, 63), (72, 7.4, 58, 62), (80, 7.4, 60, 67), (88, 7.4, 55, 62), (112, 7, 50, 57), (120, 6, 50, 57)]:
        for k, voice in enumerate(notes):
            p.at(beat, s.choir(voice, held(beats) + 0.8, seed=k), 0.085, send=0.8, loose=0.02)
    for beat, beats, note in [(64, 7.6, 67), (72, 7.6, 70), (80, 7.6, 67), (88, 3.8, 67), (92, 5, 62)]:
        p.at(beat, s.bowed(note, held(beats) + 0.3), 0.045, -0.4, 0.7)
    return p, s.room("great hall", 5.6, 4600, 0.045)


THEMES = {
    "music_village": village,
    "music_layer1_cedar_roots": cedar_roots,
    "music_layer2_fire_and_ice": fire_and_ice,
    "music_layer3_rose_city": rose_city,
    "music_layer4_red_earth": red_earth,
    "music_layer5_edge_of_the_sea": edge_of_the_sea,
    "music_seam": seam,
}


def render(name):
    part, space = THEMES[name]()
    return part.mix(space)
