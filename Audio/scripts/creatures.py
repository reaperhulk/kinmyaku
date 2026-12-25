"""The mountain's animals. All small and gentle: breath, paper, wood and a little voice.

Files are named creature_<kind>_<act>, where the act is notice, act, settle or bump.
"""
import numpy as np

import synth as s
from effects import _add, bubbles, burst, chips, crumbs, layers, put, thud, tune
from neighbours import creak, swish, voice, wood
from synth import SR, band, seconds


def row(dur, *parts):
    """parts: (start, sound, gain)"""
    out = np.zeros(int(dur * SR))
    for at, x, gain in parts:
        put(out, x, at, gain)
    return out


def feet(r, dur, rate, f=260, soft=0.6, slow=0.0):
    """Tiny feet. `slow` below zero speeds up, above zero slows down."""
    x = np.zeros(int((dur + .1) * SR))
    at = 0.0
    while at < dur:
        put(x, layers(.05, (thud(r, f * r.uniform(.9, 1.1), .007), .6), (burst(r, 700, 3200, .005, .04), .8)), at, soft * r.uniform(.6, 1))
        at += r.normal(1, .08) / (rate * (1 - slow * at / dur))
    return x


def flaps(r, dur, rate, lo, hi):
    """Skin or paper beating the air."""
    x = np.zeros(int((dur + .1) * SR))
    for k in range(int(dur * rate)):
        put(x, swish(r, .85 / rate, lo * r.uniform(.9, 1.1), hi, .3), k / rate, (1 - .6 * k / (dur * rate)) * r.uniform(.7, 1))
    return x


def snort(r, f=420, dur=.13):
    t = seconds(dur)
    return s.fade(band(r.standard_normal(len(t)), f, f * 4.5) * (.6 + .4 * np.sin(2 * np.pi * 48 * t)) * np.sin(np.pi * t / dur) ** .8, .006, .03)


def pop(r, up=True):
    t = seconds(.14)
    f = 330 * (1 + 1.4 * (t / .14 if up else 1 - t / .14))
    return s.fade(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .035), .001, .03)


def hiss(r, dur, lo=2400, hi=8500, attack=.1):
    return swish(r, dur, lo, hi, attack)


# Cedar Roots


def piglet(r, act):
    if act == "notice":
        scrape = row(.5, (0, swish(r, .15, 500, 2600, .6), .7), (.19, swish(r, .15, 500, 2600, .6), .6))
        return row(.85, (0, snort(r), .9), (.16, snort(r, 480, .1), .7), (.34, scrape, .8))
    if act == "bump":
        return row(.5, (0, thud(r, 170, .03), .9), (.04, voice(76, .2, [5, 0], "ea", 1.35, .15, .6, "oof"), .8), (.27, snort(r, 460), .5))
    return row(1.15, (0, feet(r, .95, 13, 230), 1.0), (.12, voice(79, .30, [0, 7, 3], "iei", 1.4, .12, .7, "squeal"), .55), (.55, voice(81, .18, [0, 5], "ie", 1.4, .12, .7, "squeak"), .35))


def bat(r, act):
    twitter = row(.5, *[(.06 * k, s.warp(s.modal([1], [1], [.03], 5200, .05), np.linspace(200, -300, int(.05 * SR))), .5) for k in range(4)])
    return row(1.2, (0, flaps(r, 1.0, 15, 500, 3200), 1.2), (.08, twitter, 1), (.5, twitter, .5))


def tanuki(r, act):
    if act == "settle":
        return tune(.6, [(0, pop(r, False), .9), (.03, swish(r, .3, 600, 3000, .2), .35), (.12, s.marimba(62, .5, .4), .4)], .5, .1)
    lid = s.modal([1, 1.51, 2.6], [1, .5, .3], [.35, .2, .12], 1450, .5, r, .01)
    return tune(1.0, [(0, pop(r), .9), (.02, swish(r, .35, 700, 4200, .15), .45), (.16, lid, .35), (.27, lid, .22), (.34, lid, .12)], .6, .1)


# Fire and Ice


def newt(r, act):
    sizzle = lambda dur, count: crumbs(r, dur, count, 2600, 9500, .003, .5)
    if act == "bump":
        return row(.6, (0, hiss(r, .5, 2600, 9500, .06), .8), (0, sizzle(.4, 60), .7), (0, thud(r, 210, .02), .4))
    return row(1.0, (0, sizzle(.85, 130), 1.0), (0, hiss(r, .9, 3200, 9500, .35), .22), (.1, s.glass(86, .3, .8), .12))


def penguin(r, act):
    if act == "notice":
        return row(.85, (0, voice(64, .24, [0, 4, 1], "oao", 1.15, .12, 1.0, "honk"), .8), (.29, voice(66, .42, [0, 5, 0], "oau", 1.15, .12, 1.0, "honk2"), .9))
    if act == "bump":
        return row(.4, (0, thud(r, 150, .03), .8), (.02, voice(62, .26, [4, -3], "ou", 1.15, .25, .3, "oof"), .7))
    slide = swish(r, 1.0, 1300, 6500, .12) * (1 + .3 * np.sin(2 * np.pi * 13 * seconds(1.0)))
    return row(1.3, (0, layers(.3, (thud(r, 165, .03), .8), (burst(r, 400, 1800, .02), .8)), 1), (.06, slide, .9), (.35, voice(69, .4, [0, 5, 3], "ueu", 1.2, .1, .6, "whee"), .3))


def fox(r, act):
    if act == "notice":
        return row(.45, (0, voice(80, .13, [0, 6, -2], "iae", 1.4, .12, .4, "yip"), .9), (.2, voice(82, .11, [0, 5, -3], "iae", 1.4, .12, .4, "yip2"), .6))
    snow = row(.7, (0, burst(r, 500, 3200, .05), 1.2), (.01, crumbs(r, .45, 120, 1500, 6000, .006), 1.0), (0, thud(r, 130, .035), .6))
    return row(1.05, (0, swish(r, .26, 500, 2200, .4), .5), (.34, snow, 1))


# Rose City


def scorpion(r, act):
    if act == "bump":
        return row(.18, (0, s.modal([1, 1.6, 2.7], [1, .6, .3], [.03, .02, .015], 1900, .1, r, .02), .7), (0, burst(r, 2000, 7000, .002), .8))
    x = np.zeros(int(.8 * SR))
    for k in range(20):
        put(x, s.modal([1, 1.7, 2.6], [1, .6, .4], [.018, .012, .008], r.uniform(2100, 2700), .04, r, .02), .034 * k + r.uniform(0, .004), np.sin(np.pi * (k + 1) / 21) * r.uniform(.7, 1))
    return x


def scarab(r, act):
    t = seconds(1.2)
    roll = band(r.standard_normal(len(t)), 240, 1500) * (.45 + .55 * np.sin(np.pi * 5.5 * t) ** 2) * np.sin(np.pi * t / 1.2) ** .6
    return row(1.25, (0, roll, .9), (0, crumbs(r, 1.0, 40, 900, 3200, .006, .6), .5), (0, feet(r, 1.05, 19, 520, .35), .6))


def jerboa(r, act):
    spring = lambda f: s.warp(s.string(f, .25, .2, .2, .2, 2600, r), np.linspace(500, -200, int(.25 * SR)))
    return row(.7, *[(at, s.fade(s.unit(spring(f)), .001, .08), g) for at, f, g in [(0, 330, .5), (.24, 392, .4), (.45, 440, .3)]],
               *[(at + .17, layers(.06, (thud(r, 260, .008), .6), (burst(r, 900, 4000, .006, .05), .7)), .5) for at in (0, .24, .45)])


# Red Earth


def echidna(r, act):
    spines = lambda dur, n: chips(r, dur, n, 1700, 5200, .012, .5)
    if act == "notice":
        return row(.9, *[(at, snort(r, 620, .09), g) for at, g in [(0, .6), (.13, .8), (.27, .5), (.55, .7), (.67, .5)]])
    if act == "bump":
        return row(.3, (0, burst(r, 2200, 8000, .003), .8), (0, spines(.12, 9), .9), (0, s.koto(75, .3, .4), .25))
    return row(.95, (0, spines(.7, 60), 1.1), (0, swish(r, .6, 1200, 5000, .5), .45), (.62, thud(r, 175, .025), .5))


def frilled_lizard(r, act):
    if act == "settle":
        return feet(r, 1.0, 17, 300, .8, -.4)
    snap = row(.35, *[(.012 * k, burst(r, 900, 5500, .006, .05), .4 + .05 * k) for k in range(9)], (.11, layers(.2, (burst(r, 300, 2600, .025), 1.2), (thud(r, 190, .02), .7)), 1))
    silly = voice(74, .5, [0, 3, -2], "ea", 1.4, .5, 1.0, "hah", [.4, 1, .3])
    return row(1.15, (0, snap, 1), (.2, hiss(r, .75, 2200, 8000, .12) * (1 + .4 * np.sin(2 * np.pi * 14 * seconds(.75))), .7), (.22, silly, .22))


def meerkat(r, act):
    if act == "notice":
        return row(.6, *[(at, voice(86, .09, [0, 5, -1], "iei", 1.45, .08, .2, f"chirp{at}"), g) for at, g in [(0, .8), (.14, .7), (.34, .9)]])
    return row(.95, (0, feet(r, .55, 18, 280, .8, -.3), 1), (.5, crumbs(r, .3, 40, 1100, 4800, .005), .8), (.5, swish(r, .3, 400, 1800, .3), .6))


# Edge of the Sea


def puffer(r, act):
    if act == "bump":
        t = seconds(.35)
        rubber = np.sin(2 * np.pi * np.cumsum(270 * (1 + .35 * np.exp(-t / .03) + .06 * np.sin(2 * np.pi * 17 * t))) / SR) * np.exp(-t / .07)
        return row(.4, (0, s.fade(rubber, .001, .05), .9), (.05, bubbles(r, .3, 4, 700, 1300), .4))
    if act == "settle":
        t = seconds(.9)
        buzz = band(r.standard_normal(len(t)), 350, 1500) * (.5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(34 - 18 * t) / SR))) * (1 - t / .9)
        return row(1.2, (0, bubbles(r, 1.1, 44, 420, 1500, 0, .4), .9), (0, band(buzz, hi=1800), .4))
    x = np.zeros(int(.95 * SR))
    for k in range(4):  # four gulps, each rounder than the last
        t = seconds(.17)
        f = (300 + 70 * k) * (1 + .5 * t / .17)
        put(x, s.fade(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / .17), .004, .04), .17 * k, .5 + .1 * k)
    return row(.95, (0, x, .8), (0, swish(r, .75, 400, 1600, .8), .4), (.72, s.drip(520, .9), .5))


def seal(r, act):
    if act == "notice":  # softened, because it comes through water
        bark = row(.75, (0, voice(57, .2, [0, 5, 0], "oao", 1.0, .1, .8, "bark"), .9), (.28, voice(59, .3, [0, 5, -1], "oao", 1.0, .1, .8, "bark2"), .8))
        return row(.9, (0, band(bark, hi=1500), 1.2), (.1, bubbles(r, .7, 9, 500, 1100), .3))
    return row(1.2, (0, swish(r, 1.0, 260, 1000, .4), 1.1), (.15, swish(r, .8, 700, 2200, .5), .35), (.1, bubbles(r, 1.0, 22, 450, 1300), .5))


def hermit_crab(r, act):
    if act == "settle":
        return row(.8, (0, feet(r, .65, 23, 620, .5), .8), (.1, chips(r, .5, 9, 1600, 3000, .012, .6), .5))
    return row(.4, (0, wood(r, 980, .8), .9), (.09, wood(r, 860, .6), .7), (.02, creak(r, .1, 900, 60), .3))


# kind: (what makes it, {act: loudest sample in dBFS})
CREATURES = {
    "piglet": (piglet, {"notice": -14, "act": -12, "bump": -11}),
    "bat": (bat, {"act": -15}),
    "tanuki": (tanuki, {"act": -11, "settle": -13}),
    "newt": (newt, {"act": -18, "bump": -14}),
    "penguin": (penguin, {"notice": -12, "act": -13, "bump": -12}),
    "fox": (fox, {"notice": -14, "act": -12}),
    "scorpion": (scorpion, {"notice": -15, "bump": -13}),
    "scarab": (scarab, {"act": -17}),
    "jerboa": (jerboa, {"act": -15}),
    "echidna": (echidna, {"notice": -17, "act": -14, "bump": -13}),
    "frilledlizard": (frilled_lizard, {"act": -11, "settle": -15}),
    "meerkat": (meerkat, {"notice": -14, "act": -14}),
    "puffer": (puffer, {"act": -12, "settle": -14, "bump": -12}),
    "seal": (seal, {"notice": -13, "act": -15}),
    "hermitcrab": (hermit_crab, {"act": -13, "settle": -16}),
}
for _kind, (_make, _acts) in CREATURES.items():
    for _act, _peak in _acts.items():
        _add(f"creature_{_kind}_{_act}", lambda k=_kind, m=_make, a=_act: m(s.rng(f"{k} {a}"), a), _peak)
