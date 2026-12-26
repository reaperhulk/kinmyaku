"""The hall of bells below the pagoda. It sings a short phrase, and she knocks the same bells in the same order.

The five bells are D, G, B flat, C and F. Any two of them sound well together, no two are an octave apart, so that nobody mistakes
one for another, and the last phrase, 5 3 4 1 2, comes home to G.
"""
import numpy as np

import ambience
import music as m
import synth as s
from ambience import Place, creak as groan
from districts import scattered
from effects import burst, layers, thud, tune
from music import Part, held
from neighbours import swish, wood
from pieces import PIECES, line, low
from props import once
from synth import SR

BELLS = [62, 67, 70, 72, 77]


def bell(r, k, vel=1.0, long=1.0):
    """Thick bronze struck from outside: a clear note with its octave and twelfth, a hum below it, and a slow shimmer."""
    f, size = s.hz(BELLS[k]), 1.15 - .09 * k
    x = s.modal([.5, 1, 1.0016, 2, 2.004, 3.0, 4.21, 5.43], [.16, 1.0, .24, .42, .16, .20, .10 * vel, .06 * vel],
                np.array([5.5, 6.0, 5.5, 3.4, 3.0, 1.7, .7, .4]) * size * long, f, 3.9 * long, r, .0004)
    tap = layers(.1, (burst(r, 1500, 6000, .004), .5), (thud(r, 170 + 25 * k, .02), .5))
    x = s.fade(x, .002, 1.2 * long) * vel
    x[:len(tap)] += .30 * vel * tap
    return x


for _k in range(5):
    once(f"song_bell_{_k + 1}", -8)(lambda r, k=_k: tune(4.2, [(0, bell(r, k), .8)], 2.6, .16))


@once("song_wrong", -9)
def _(r):
    """A padded beam nudges a post, twice, the second time a little higher: and once more?"""
    knock = lambda f, v: layers(.4, (wood(r, f, v), .8), (thud(r, f * .8, .04), .3))
    return tune(1.3, [(0, knock(330, .8), .8), (.24, knock(392, .6), .6)], 1.4, .2)


@once("song_done", -7)
def _(r):
    """All five answer from the lowest to the highest, and ring out together."""
    parts = [(.10 * k, bell(r, k, .75, .8), .42) for k in range(5)] + [(.62, bell(r, k, .6, .8), .34) for k in (1, 2, 4)]
    parts += [(.62, s.harp(n, 3, .6), .30) for n in (43, 55, 62, 67)] + [(.62, s.drum(62, .5, 1.6, .3, decay=1.0), .35)]
    return tune(3.6, parts, 2.4, .2)


def bell_hall():
    """A tall room that holds its breath: still air, a rope that takes the weight of a beam, dust that sifts down, one drop now and then."""
    p = Place("bell hall", 84)
    p.air("tall room", 130, 620, .022, .5, .3)
    p.air("doorway", 400, 1400, .005, .05, .4)
    scattered(p, 6, 9, lambda k: groan(p.r, p.r.uniform(230, 330), p.r.uniform(.5, 1.1)), .012, [-.6, .5, .1], .7)
    scattered(p, 7, 7, lambda k: swish(p.r, p.r.uniform(.4, .9), 1800, 5200, .25), .007, [.7, -.3, -.8, .2], .5)
    scattered(p, 5, 12, lambda k: s.drip(p.r.uniform(480, 760), .5, seed=k), .018, [-.8, .8, .3], 1.2)
    return p, ("bell hall", 4.2, 2600, .05)


ambience.PLACES["ambient_bell_hall"] = lambda: (lambda p, space: (p, s.room(*space)))(*bell_hall())

# Only notes that the bells have, all below them, and no instrument that rings like one
HUSH = [(43, (55, 62, 65, 70)), (46, (53, 58, 62, 70)), (36, (55, 60, 65, 67)), (38, (50, 55, 60, 62)), (43, (55, 58, 62, 65)), (46, (53, 60, 62, 65)), (36, (55, 60, 62, 67)), (43, (50, 55, 62, 67))]
WAITING = line(["-:4 55:4", "-:4 58:2 53:2", "-:4 55:4", "-:8", "-:4 62:2 58:2", "-:4 60:4", "-:2 58:2 55:4", "-:8"])


def bell_music():
    """Hardly music: low voices breathing in and out, and a bowed string that begins to say something and then listens."""
    p = Part("bell hall", 64, HUSH)
    p.pads(.030, octave=-12, send=.6, notes=slice(0, 3), rolloff=1.6, attack=3.2, release=3.4)
    for i, (root, chord) in enumerate(p.chords):
        at = i * 8
        p.at(at, s.harp(low(root), 6, .4, "bass"), .22, -.1, .5)
        p.at(at, s.choir(chord[0], held(7) + .8, seed="hall"), .050, send=.9, loose=.03)
        p.at(at + 4, s.harp(chord[1], 5, .25), .14, .3, .6)
    for beat, beats, note in WAITING:
        p.at(beat, s.bowed(note, held(beats) + .5, vibrato=14), .040, -.25, .9, loose=.02)
    return p, s.room("bell hall", 4.2, 2600, .05)


PIECES["music_bell_hall"] = (bell_music, -27.0)
