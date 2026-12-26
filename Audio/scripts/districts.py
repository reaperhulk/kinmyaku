"""The parts of the long village street: harbour, market, craftspeople's quarter and temple hill.

Each has air of its own, `ambient_town_<part>`, which plays on top of the village's own weather. `ambient_town_empty` is
the same street while nobody has come back yet. Each also has musicians of its own, `music_town_<part>`: a part without
a tune, for any of the village pieces, whose chords and beat it shares. So the theme goes on as she walks, and only the
players change.
"""
import numpy as np

import ambience
import music as m
import synth as s
from ambience import Place, sing, surf
from effects import burst, chips, thud
from music import Part, held
from neighbours import creak, metal, swish, voice, wood
from pieces import PIECES, THIRD, line, low
from synth import SR, band, seconds
from weather import VALLEY

# Air


def scattered(p, visits, least, make, gain, pan, send=0.6, wander=0.2):
    for k, at in enumerate(p.times(visits, least)):
        side = pan[k % len(pan)] if isinstance(pan, (list, tuple)) else pan
        p.put(at, make(k), gain * p.r.uniform(.6, 1), float(np.clip(side + p.r.normal(0, wander), -1, 1)), send)


def gull(r):
    """A gull over the masts: a few calls that break upward and fall."""
    f, n = r.uniform(1050, 1300), r.integers(2, 6)
    points, at = [(0, f, 0)], .02
    for k in range(n):
        long = .34 - .03 * k
        points += [(at, f * .95, 0), (at + .05, f * 1.42, .9 - .1 * k), (at + long * .5, f * 1.3, .8 - .1 * k), (at + long, f * .95, 0)]
        at += long + .07
    return sing(points, at + .05, (1, .7, .45, .28, .12))


def crow(r):
    """A crow on a gable, some way off."""
    out = np.zeros(int(1.6 * SR))
    for k in range(r.integers(2, 4)):
        x = voice(61, .34, [2, 3, 0], "aa", 1.1, .5, 1.6, f"crow{k}{r.integers(99)}")
        i = int(.46 * k * SR)
        out[i:i + len(x)] += x * (1 - .15 * k)
    return band(out, 500, 2600)


def dove(r):
    """A turtle dove in the cedars: two low notes and two short ones, over and over."""
    f = r.uniform(430, 470)
    points = []
    for k in range(r.integers(2, 4)):
        for at, long, pitch in ((0, .30, 1.0), (.42, .34, 1.12), (.90, .15, .94), (1.10, .15, .94)):
            a = 1.55 * k + at
            points += [(a, f * pitch * .96, 0), (a + long * .4, f * pitch, 1), (a + long, f * pitch * .97, 0)]
    return sing(points, points[-1][0] + .05, (1, .10, .03))


def murmur(p, count, gain, high):
    """People talking further along the street. Only the melody of speech gets this far, never a word."""
    who = [(48, .95), (52, .95), (60, 1.1), (63, 1.1), (57, 1.05)]
    for k in range(count):
        at, (midi, size), side = p.r.uniform(0, p.length), who[p.r.integers(5)], p.r.uniform(-.9, .9)
        for j in range(p.r.integers(2, 7)):
            dur = p.r.uniform(.12, .30)
            x = voice(midi + p.r.integers(-2, 5), dur, list(p.r.uniform(-1, 5, 2)), "".join(p.r.choice(list("aoeu"), 2)), size, .2, .2, f"{k}{j}")
            p.put(at, band(x, 200, high), gain * p.r.uniform(.4, 1), side, .9)
            at += dur * p.r.uniform(.9, 1.6)


def harbour():
    """Water slapping the sea wall, boats leaning on their ropes, gulls, and a bell buoy far out."""
    p = Place("town harbour", 74)
    p.air("wind", 350, 2400, .014, .25)
    for at in p.times(17, 2.6):
        p.put(at, surf(p.r, p.r.uniform(2.2, 3.6), 260, 4200, .22), .15, send=.25)
    for k in range(520):  # and the drops that run back off the stones
        p.put(p.r.uniform(0, p.length), s.drip(np.exp(p.r.uniform(np.log(600), np.log(1900))), p.r.uniform(.2, .8), seed=k), .030, p.r.uniform(-.8, .8), .4)
    scattered(p, 10, 4, lambda k: creak(p.r, p.r.uniform(.6, 1.1), p.r.uniform(240, 330), 15), .055, [-.6, .5, -.2])
    scattered(p, 7, 5, lambda k: wood(p.r, p.r.uniform(230, 300), .6), .05, [-.5, .6])
    scattered(p, 6, 8, lambda k: gull(p.r), .020, [.7, -.4, .1, -.8], 1.4)
    for at in p.times(6, 7):  # a line tapping on a mast
        for j in range(p.r.integers(3, 8)):
            p.put(at + j * p.r.uniform(.34, .42), metal(p.r, 1980, .10), .012, .75, .5)
    scattered(p, 4, 13, lambda k: s.bowl([74, 69, 74, 67][k], .6, 5), .020, -.9, 1.5, 0)
    return p, ("harbour", 1.8, 3400, .04)


def market():
    """A busy street that keeps its voice down: talk, wooden sandals, an abacus, coins and somebody's wooden clappers."""
    p = Place("town market", 77)
    p.air("street", 250, 1300, .016, .45)
    murmur(p, 66, .085, 1500)
    murmur(p, 16, .075, 2300)
    for at in p.times(11, 3.5):  # wooden sandals going by
        side, way, pace = p.r.uniform(-.9, .9), p.r.choice([-1, 1]), p.r.uniform(.36, .46)
        for j in range(p.r.integers(6, 13)):
            p.put(at + j * pace, wood(p.r, 700 + 90 * (j % 2), .5), .030 * np.sin(np.pi * (j + 1) / 14), float(np.clip(side + way * j * .1, -1, 1)), .4)
    for at in p.times(8, 5):  # beads pushed along their rods
        for j in range(p.r.integers(4, 11)):
            p.put(at, chips(p.r, .01, 1, 2300, 3100, .010), .10, .5, .3)
            at += p.r.choice([.07, .09, .22])
    for at in p.times(6, 7):
        for j in range(p.r.integers(2, 5)):
            p.put(at + .07 * j, metal(p.r, p.r.uniform(3200, 4800), .16), .011, -.55, .4)
    for at in p.times(3, 16):
        for j, wait in enumerate((0, .55)):
            p.put(at + wait, wood(p.r, 1180, .9), .040, -.8, 1.3)
    scattered(p, 5, 9, lambda k: s.glass([93, 98, 91, 95, 98][k], .4, 1.2), .010, [.3, -.3])
    return p, ("market street", 1.1, 2800, .02)


def crafts():
    """Work on every side: hammers near and far, a saw, a plane, chisels and slow bellows."""
    p = Place("town crafts", 79)
    p.air("wind", 250, 1700, .012, .3)
    for f, ringing, pan, gain, visits, pace in ((1080, .45, -.7, .030, 7, .62), (820, .6, .85, .012, 6, .8)):  # two smiths, one much further off
        for at in p.times(visits, 7):
            for j in range(p.r.integers(3, 8)):
                p.put(at + pace * j * p.r.normal(1, .015), metal(p.r, f * p.r.normal(1, .006), ringing), gain * p.r.uniform(.6, 1), pan, 1.0 if pan > 0 else .6)
    for f, pan, gain, visits in ((560, .35, .055, 7), (470, -.2, .030, 6)):  # a mallet
        for at in p.times(visits, 6):
            for j in range(p.r.integers(2, 6)):
                p.put(at + .31 * j * p.r.normal(1, .03), wood(p.r, f, .7), gain * p.r.uniform(.6, 1), pan, .6)
    for at in p.times(6, 8):  # a saw, pushed and pulled
        for j in range(p.r.integers(4, 9)):
            t = seconds(.42)
            x = swish(p.r, .42, 1300 if j % 2 else 1000, 4800, .5) * (1 + .5 * np.sin(2 * np.pi * 52 * t))
            p.put(at + .47 * j, x, .020 if j % 2 else .014, .7, .4)
    for at in p.times(5, 9):  # a plane, and the shaving that curls off it
        for j in range(p.r.integers(2, 4)):
            p.put(at + 1.05 * j, swish(p.r, .55, 1800, 7000, .7), .013, -.35, .4)
    for at in p.times(7, 6):  # a small chisel in stone
        for j in range(p.r.integers(5, 14)):
            p.put(at + .17 * j * p.r.normal(1, .02), chips(p.r, .008, 1, 2300, 2900, .022), .07, .1, .6)
    for at in p.times(9, 5):  # bellows breathe low, nothing like steam
        p.put(at, swish(p.r, 1.5, 200, 900, .45), .030, -.75, .3)
    scattered(p, 4, 12, lambda k: s.pot(.5, [110, 130, 98, 120][k]), .035, [.6, .4])
    return p, ("workshops", 1.4, 3000, .025)


def temple():
    """Wind in old pines, doves, small bells at the corners of the roof, and a wooden fish being struck behind the doors."""
    p = Place("town temple", 82)
    p.air("pines", 500, 3400, .026, .10)
    p.air("hill", 180, 800, .010, .3)
    scattered(p, 6, 8, lambda k: dove(p.r), .040, [-.6, .7, -.2], 1.2)
    for k, at in enumerate(p.times(12, 3)):
        for j in range(p.r.integers(1, 4)):
            p.put(at + j * p.r.uniform(.3, .8), s.glass([86, 93, 91, 98][(k + j) % 4], .4 * .75 ** j, 3.5), .024, [-.7, .6, .2][k % 3], .9)
    for at in p.times(4, 14):  # the wooden fish starts slowly, hurries, and stops
        wait, beat = 0.0, .72
        for j in range(14):
            p.put(at + wait, s.marimba(50, .7, .4) + .25 * s.marimba(62, .5, .4), .030 * (.6 + .4 * j / 13), .35, 1.0)
            wait, beat = wait + beat, beat * .93
    for k, at in enumerate(p.times(2, 30)):
        p.put(at, s.bowl([50, 55][k], .8, 9) + .4 * s.bowl([62, 67][k], .7, 9), .028, -.3, 1.4)
    for at in p.times(6, 7):  # a ladle set down beside the stone basin
        p.put(at, s.drip(p.r.uniform(620, 900), .7, seed=int(at)), .05, -.4, .7)
        p.put(at + .12, s.drip(p.r.uniform(700, 1000), .5, seed=int(at) + 1), .05, -.4, .7)
    return p, ("temple hill", 2.8, 3200, .045)


def empty():
    """Nobody home. Wind through the gaps in the boards, a loose shutter, a rope end, and a crow on somebody's roof."""
    p = Place("town empty", 80)
    p.air("wind", 220, 1500, .024, .08)
    for k, (f, pan) in enumerate(((590, -.6), (780, .5), (880, .1))):  # it finds a note in the cracks, always one of the music's
        f = s.hz([62, 67, 69][k]) * 2
        x = s.looping_noise(p.n, f"gap{k}", lambda q, f=f: np.exp(-((q - f) / (f * .022)) ** 2))
        p.add(x * p.swell(f"gap{k}", 0) ** 3, 0, .010, pan, .7)
    for at in p.times(9, 5):  # the shutter
        for j in range(p.r.integers(1, 4)):
            p.put(at + j * p.r.uniform(.3, .7), wood(p.r, p.r.uniform(270, 320), .6), .050 * .7 ** j, -.4, .8)
    scattered(p, 8, 5, lambda k: creak(p.r, p.r.uniform(.5, 1.0), p.r.uniform(330, 460), 17), .032, [.5, -.7, .1], .8)
    for at in p.times(7, 5):  # a torn curtain
        for j in range(p.r.integers(2, 6)):
            p.put(at + .13 * j, swish(p.r, .11, 400, 2400, .3), .028 * p.r.uniform(.5, 1), .7, .4)
    scattered(p, 3, 18, lambda k: crow(p.r), .030, [.8, -.8, .4], 1.8)
    return p, VALLEY


PARTS = {"harbour": harbour, "market": market, "crafts": crafts, "temple": temple, "empty": empty}
for _name, _make in PARTS.items():
    ambience.PLACES[f"ambient_town_{_name}"] = lambda make=_make: (lambda p, space: (p, s.room(*space)))(*make())


# Musicians. The village's own tune is busy in chords 0 to 7 and 12 to 14, and its flute sings in 8 to 11, so these
# answer at the ends of its lines and move while it holds a note.

SHANTY = line(["-:4 70:3 67", "-:4 67:3 63", "-:4 63:2 67:2", "-:3 62:5", "-:4 74:3 70", "-:4 70:4", "-:4 74:2 70:2", "-:4 69:4",
               "67:7 -", "62:7 -", "63:7 -", "62:7 -", "-:4 67:3 63", "-:4 70:4", "-:3 69:5", "-:2 62:6"])


def harbour_music():
    """A harp that rolls like a swell, and a low whistle and a fiddle out on the quay."""
    p = Part("town harbour")
    for i, (root, chord) in enumerate(p.chords):
        at, bass = i * 8, low(root)
        roll = [bass, chord[0], chord[1], chord[2], chord[3], chord[2], chord[3], chord[2], chord[1], chord[2], chord[1], chord[0]]
        for k in range(24):
            if k % 12 not in (1, 8) or 8 <= i < 12:
                p.at(at + k * THIRD, s.harp(roll[k % 12], 4, .32 + .18 * np.sin(np.pi * (k % 12) / 11)), .22, -.5 + .08 * (k % 12), .4)
        for half in (0, 4):
            p.at(at + half, s.drum(58, .42 - half / 40, 1.8, .10, .2, 1.2, seed="hull"), .24, 0, .35)
    for beat, beats, note in SHANTY:
        if 64 <= beat < 96:
            p.at(beat, s.bowed(note, held(beats) + .3), .060, .4, .55)
        else:
            p.at(beat, s.flute(note, held(beats) + .1, breath=.22, scoop=-50, flick=200 if beats >= 2 else 0), .085, .45, .6)
    return p, s.room("quay", 2.8, 4000, .03)


def market_music():
    """Short plucked strings and wooden bars trading a pattern across the street, with seeds, rims and small coins."""
    p = Part("town market")
    for i, (root, chord) in enumerate(p.chords):
        at, middle = i * 8, 2 <= i < 15
        for k, beat in enumerate((0, 1.5, 2.5, 4, 5.5, 6.5) if middle else (0, 2.5, 4, 6.5)):  # answers on the off beats
            for note in ((low(root) + 12,) if beat % 4 == 0 else chord[1:3]):
                p.at(at + beat, s.koto(note, .8, .36, seed="low"), .34, .5, .2)
        ladder = [chord[1], chord[2], chord[3], chord[2], chord[1] + 12, chord[3], chord[2], chord[3]]
        for k in range(16):
            if middle and k % 8 not in (0, 5):
                p.at(at + k / 2, s.marimba(ladder[(k + i) % 8] + 12, .34 + .12 * (k % 4 == 2)), .13, -.6, .25)
        for k in range(16):
            p.at(at + k / 2, s.shaker([.2, .4, .24, .36][k % 4], k % 5), .09, .7, .15)
        for beat, vel in [(1, .4), (2.75, .25), (3, .4), (5, .4), (6.5, .3), (7, .45)] if middle else [(1, .3), (5, .3)]:
            p.at(at + beat, s.tek(vel, 660, seed=int(beat * 4) % 5), .20, -.3, .2)
        if i % 2:
            for k, note in enumerate((chord[3] + 12, chord[2] + 12, chord[3] + 24)):
                p.at(at + 7 + k / 4, s.glass(note, .4, 1.6), .055, .35, .5)
    return p, s.room("small shop", .9, 4200, .01)


def crafts_music():
    """Hammers that have found the beat: an anvil tuned to the chord, mallets on wood, and a thumb piano turning like a wheel."""
    p = Part("town crafts")
    for i, (root, chord) in enumerate(p.chords):
        at, middle = i * 8, 2 <= i < 15
        anvil = s.modal([1, 2.756, 5.404], [1, .35, .15], [.9, .35, .15], s.hz(chord[2] + 24), 1.1)
        for beat, vel in [(1, .7), (3, .5), (3.5, .7), (5, .7), (7, .55), (7.5, .4)] if middle else [(3, .5), (7, .5)]:
            hit = s.fade(anvil, .0008, .3) * vel
            hit[:2400] += .22 * vel * burst(p.r, 1800, 7000, .005, .05)
            p.at(at + beat, hit, .085, -.55, .45, loose=.006)
        for beat, vel in [(0, .8), (1.5, .4), (2, .6), (4, .8), (5.5, .4), (6, .6), (6.5, .4)] if middle else [(0, .6), (4, .5)]:
            p.at(at + beat, s.marimba(low(root) + 12 if beat % 4 == 0 else chord[0], .6 * vel + .2, .5), .24, .15, .2)
            p.at(at + beat, s.drum(92, vel * .7, .6, .6, .2, .4, seed="mallet"), .16, .15, .2)
        wheel = [chord[1], chord[3], chord[2], chord[3], chord[1] + 12, chord[2]]
        for k in range(12):
            if middle or k % 3 == 0:
                p.at(at + 2 * THIRD * k, s.kalimba(wheel[k % 6], .5 - .14 * (k % 3 > 0), 1.8, seed="wheel"), .18, .55, .3)
        if middle and i % 2 == 0:  # a long stroke of the saw into the next bar
            t = seconds(held(1))
            x = band(p.r.standard_normal(len(t)), 1800, 5200) * np.sin(np.pi * t / t[-1]) ** 2 * (1 + .5 * np.sin(2 * np.pi * 34 * t))
            p.at(at + 7, x, .045, .7, .25)
    return p, s.room("workshop", 1.3, 3600, .015)


CHANT = line(["-:5 74 72 70", "67:4 -:4", "-:5 67 70 72", "69:6 -:2", "-:4 79:2 75 74", "70:5 -:3", "-:5 74 72 70", "69:6 -:2",
              "-:8", "-:8", "-:8", "-:4 70 69 67:2", "-:4 72 75:3", "74:4 -:4", "-:4 70 69 67 66", "62:7 -"])


def temple_music():
    """Open fifths from the hall, a wooden fish, great bowls, and a long breath of bamboo flute between the lines."""
    p = Part("town temple")
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        for note in (low(root) + 12, low(root) + 19 if root != 39 else 58):
            p.at(at, s.choir(note, held(7.6) + .8, seed="monks"), .060, send=.8, loose=.03)
        for beat, vel in [(0, .7), (2, .5), (4, .6), (6, .5), (7, .4)]:
            p.at(at + beat, s.marimba(50, vel, .6) + .35 * s.marimba(62, vel * .7, .6), .19, .35, .5)
        if i % 4 == 0:
            p.at(at, s.bowl(50 if i % 8 else 55, .8), .13, -.35, .8)
        if i % 4 == 2:
            p.at(at, s.bowl(67 if i == 2 or i == 10 else 62, .6), .085, .4, .8)
        for k, beat in enumerate((3.5, 7.5)):  # bells at the corners of the roof
            p.at(at + beat, s.glass([chord[3], chord[1]][(i + k) % 2] + 24, .32), .055, .75 * (-1) ** (i + k), 1.0)
    for beat, beats, note in CHANT:
        p.at(beat, s.flute(note, held(beats) + .15, .8, breath=.45, scoop=-120, vibrato=22), .085, -.15, .8, loose=.03)
    return p, s.room("temple", 4.2, 3000, .045)


# The fiddler who sits in the street. Every village piece has these chords, so he is always in tune with it.

REEL = ["74:2 70 67:2 70 74:3 75 74 72 70:2 72 74:2 70 67:3 62:3", "75:2 74 70:2 67 70:3 67 70 74 75:2 79 75 74 70 67:6",
        "72:2 75 79:2 75 72:3 75 74 72 70:2 72 75 74 72 67:6", "69:2 74 69 67 69 74:3 72 70 69 70:2 69 67:2 69 62:6",
        "67 70 74 79:3 74 70 74 79:2 81 82:2 81 79:2 74 70:3 74:3", "79:2 75 70:2 75 79:3 82 81 79 75:2 74 70:2 67 70:6",
        "74:2 70 74:2 79 82:3 81 79 74 72:2 74 70:2 67 70:6", "69 70 69 67:2 69 74:3 69 67 66 62:2 66 69:2 72 74:6",
        "70:9 -:3 67:9 -:3", "74:9 -:3 70:9 -:3", "75:6 74:3 72:3 67:9 -:3", "70:6 69:3 67:3 62:9 -:3",
        "72:2 75 79:2 75 72:3 75 74 72 70 72 74 75:2 79 67:6", "79:2 75 70:2 75 79:3 82 81 79 75:2 74 70:2 67 70:6",
        "69:2 74 69 67 69 74:3 72 70 69 70 72 70 69:2 67 69:6", "69:2 70 69:2 67 66:3 67 66 63 62:12"]


def fiddle(p, tune):
    """One player and one bow: notes run into each other, the bow turns every beat, and long notes get a finger flick and a little life."""
    n = p.n
    pitch, bow, long = np.zeros(n), np.zeros(n), np.zeros(n)
    r = s.rng("fiddler")
    last = 67.0
    for beat, beats, note in tune:
        a = int(beat * m.BEAT)
        b = a + int(beats * m.BEAT)
        t = np.arange(b - a) / SR
        curve = note + (last - note) * np.exp(-t / .012)
        turn = abs(beat - round(beat)) < .01
        if beats > .6:  # flick the finger above, once at the front of the note
            curve += 2 * np.exp(-((t - .075) / .020) ** 4)
        if beats >= 1:
            long[a:b] = np.clip((t - .3) / .5, 0, 1)
        pitch[a:b] = curve
        level = (.95 if turn else .78) * r.uniform(.92, 1.05)
        env = np.minimum(1, .30 + t / (.045 if turn else .02)) if turn else np.minimum(1, .72 + t / .05)
        env = env * (1 - .22 * np.clip(t / (beats * held(1)), 0, 1))
        rest = np.minimum(1, (b - a - np.arange(b - a)) / (.10 * SR)) if beats >= 1.9 else 1
        bow[a:b] = level * env * rest
        last = note
    gaps = pitch == 0
    pitch[gaps] = np.interp(np.flatnonzero(gaps), np.flatnonzero(~gaps), pitch[~gaps]) if gaps.any() else 0
    smooth = np.hanning(481) / np.hanning(481).sum()
    bow = np.convolve(bow, smooth, "same")
    t = np.arange(n) / SR
    pitch = pitch + long * .13 * np.sin(2 * np.pi * 5.4 * t)
    phase = 2 * np.pi * np.cumsum(s.hz(pitch)) / SR
    f = s.hz(pitch)
    peaks = [(290, 60, 1.2), (470, 90, 1.0), (900, 260, .55), (1500, 400, .3), (2700, 700, .55)]
    x = np.zeros(n)
    for k in range(1, 24):
        g = (.35 + sum(a / (1 + ((f * k - c) / w) ** 2) for c, w, a in peaks)) / k ** 1.1
        x += g * np.sin(k * phase + r.uniform(0, 6)) * bow ** (1 + .05 * k) * (f * k < 8000)
    return x + .07 * band(r.standard_normal(n), 1400, 6500) * bow


def fiddler():
    p = Part("fiddler")
    p.add(s.unit(fiddle(p, line(REEL, THIRD))), 0, .5, 0, .22)
    for beat in range(m.BEATS):  # his foot
        if beat % 2 == 0 and not 64 <= beat < 96:
            p.at(beat, wood(p.r, 210, .7), .05, 0, .2)
    return p, s.room("street corner", 1.0, 3600, .012)


PIECES.update({
    "music_town_fiddler": (fiddler, -24.0),
    "music_town_harbour": (harbour_music, -25.0),
    "music_town_market": (market_music, -27.0),
    "music_town_crafts": (crafts_music, -27.0),
    "music_town_temple": (temple_music, -25.0),
})
