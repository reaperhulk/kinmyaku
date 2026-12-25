"""Short sounds for every game event, plus the village, tools, water and steady loops."""
import numpy as np
from scipy.fft import irfft, rfft

import synth as s
from synth import SR, band, seconds


def put(out, x, at, gain=1.0):
    i = int(at * SR)
    n = min(len(x), len(out) - i)
    if n > 0:
        out[i:i + n] += gain * x[:n]


def echo(x, length, amount, bright=3000, seed="fx"):
    ir = s.room(seed, length, bright, 0.008)[0]
    n = len(x) + len(ir)
    wet = irfft(rfft(x, n) * rfft(ir, n), n)
    wet[:len(x)] += x / max(amount, 1e-9)
    return wet * amount


def thud(r, f, decay, vel=1.0):
    t = seconds(decay * 5)
    p = f * (1 + 0.8 * np.exp(-t / 0.012))
    return s.fade(vel * np.sin(2 * np.pi * np.cumsum(p) / SR) * np.exp(-t / decay), 0.0004, decay * 1.5)


def burst(r, lo, hi, decay, dur=None):
    t = seconds(dur or decay * 7)
    pad = int(0.02 * SR)
    x = band(r.standard_normal(len(t) + pad), lo, hi)[pad:]
    return x / x.std() * 0.3 * np.exp(-t / decay) * np.minimum(1, t / 0.0007)


def crumbs(r, dur, count, lo, hi, size, fall=0.35):
    """Loose bits falling: many tiny grains, thick at first and then thinning out."""
    out = np.zeros(int((dur + 0.1) * SR))
    for _ in range(count):
        at = min(r.exponential(fall * dur), dur)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        grain = burst(r, f * 0.7, min(f * 1.5, 20000), size * r.uniform(0.5, 1.6), 0.05)
        put(out, grain * r.uniform(0.2, 1) * np.exp(-at / dur * 1.6), at)
    return out


def chips(r, dur, count, lo, hi, ring, fall=0.35):
    """Pieces of rock knocking together, each with a short, uneven ring."""
    out = np.zeros(int((dur + 0.15) * SR))
    for _ in range(count):
        at = min(r.exponential(fall * dur), dur)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        x = s.modal([1, 1.47, 2.09, 2.83], [1, 0.7, 0.45, 0.3], np.array([1, 0.8, 0.6, 0.4]) * ring * r.uniform(0.6, 1.4), f, 0.14, r, 0.05)
        put(out, s.fade(x, 0.0006, 0.03) * r.uniform(0.15, 0.8) * np.exp(-at / dur * 1.6), at)
    return out


def layers(dur, *parts):
    out = np.zeros(int(dur * SR))
    for x, gain in parts:
        put(out, x, 0, gain)
    return out


# Hits are short because they repeat five times a second while the player digs.


def hit(material, r):
    v = r.uniform(0.92, 1.08)
    if material == "soil":
        return layers(0.20, (thud(r, 150 * v, 0.024), 0.8), (burst(r, 300, 1500 * v, 0.022), 1.0),
                      (crumbs(r, 0.09, 16, 900, 4500, 0.006), 0.7))
    if material == "clay":
        return layers(0.20, (thud(r, 190 * v, 0.030), 1.0), (burst(r, 240, 800 * v, 0.030), 1.1),
                      (crumbs(r, 0.07, 6, 500, 1600, 0.010), 0.6))
    if material == "sand":
        return layers(0.20, (thud(r, 135 * v, 0.018), 0.5), (burst(r, 700, 3200 * v, 0.026), 0.9),
                      (crumbs(r, 0.11, 45, 2200, 8000, 0.004), 0.9))
    if material == "denserock":  # heavier and duller than hard rock
        knock = s.modal([1, 1.47, 2.38, 3.6], [1, 0.7, 0.4, 0.2], [0.14, 0.10, 0.06, 0.04], 1150 * v, 0.24, r, 0.02)
        return layers(0.26, (thud(r, 200 * v, 0.022), 0.9), (burst(r, 700, 4200, 0.007), 1.0),
                      (knock, 0.42), (chips(r, 0.08, 4, 1200, 3000, 0.04), 0.25))
    if material == "ancientrock":  # so old and tight that it rings like a buried bell
        bell = s.modal([1, 1.503, 2.01, 3.02, 4.17], [1, 0.55, 0.45, 0.25, 0.12], [0.30, 0.24, 0.18, 0.11, 0.07], 880 * v, 0.3, r, 0.006)
        return layers(0.30, (thud(r, 170 * v, 0.024), 0.9), (burst(r, 1200, 7000, 0.005), 0.9), (bell, 0.42))
    pick = s.modal([1, 1.52, 2.31, 3.4], [1, 0.6, 0.4, 0.22], [0.11, 0.08, 0.05, 0.03], 1500 * v, 0.2, r, 0.04)
    if material == "stone":
        return layers(0.22, (thud(r, 230 * v, 0.018), 0.7), (burst(r, 900, 5000, 0.007), 1.0),
                      (pick, 0.30), (chips(r, 0.08, 5, 1800, 4200, 0.035), 0.35))
    ping = s.modal([1, 1.504, 2.737, 4.1], [1, 0.6, 0.35, 0.18], [0.20, 0.15, 0.09, 0.05], 2350 * v, 0.24, r, 0.015)
    return layers(0.26, (thud(r, 270 * v, 0.014), 0.6), (burst(r, 1500, 8000, 0.005), 1.0),
                  (ping, 0.34), (chips(r, 0.09, 6, 3000, 6500, 0.04), 0.25))


def broke(material, r):
    v = r.uniform(0.92, 1.08)
    if material == "soil":
        return layers(0.50, (thud(r, 115 * v, 0.045), 1.0), (burst(r, 220, 1300, 0.045), 1.1),
                      (crumbs(r, 0.36, 75, 700, 5000, 0.007), 0.9))
    if material == "clay":
        return layers(0.50, (thud(r, 135 * v, 0.055), 1.1), (burst(r, 200, 750, 0.055), 1.2),
                      (crumbs(r, 0.32, 26, 350, 1700, 0.014), 1.0))
    if material == "stone":
        return layers(0.62, (thud(r, 125 * v, 0.050), 1.0), (burst(r, 350, 4000, 0.028), 1.2),
                      (chips(r, 0.42, 34, 900, 3600, 0.05), 0.55), (crumbs(r, 0.42, 45, 900, 5000, 0.006), 0.6))
    if material == "sand":
        return layers(0.60, (thud(r, 105 * v, 0.040), 0.6), (burst(r, 500, 2600, 0.050), 1.0),
                      (crumbs(r, 0.48, 260, 2000, 8500, 0.004, 0.4), 0.9))
    if material == "denserock":
        return layers(0.80, (thud(r, 92 * v, 0.070), 1.2), (burst(r, 300, 3600, 0.032), 1.3),
                      (chips(r, 0.55, 34, 800, 3000, 0.07), 0.6), (crumbs(r, 0.5, 40, 800, 4500, 0.007), 0.6))
    if material == "ancientrock":
        ring = s.modal([1, 1.503, 2.01, 3.02], [1, 0.6, 0.45, 0.25], [0.75, 0.55, 0.4, 0.22], 440 * v, 0.9, r, 0.006)
        return layers(0.95, (thud(r, 84 * v, 0.080), 1.2), (burst(r, 400, 6000, 0.026), 1.3), (ring, 0.40),
                      (chips(r, 0.6, 44, 1300, 5200, 0.10), 0.5), (crumbs(r, 0.55, 40, 1200, 6000, 0.006), 0.5))
    if material == "hardrock":
        return layers(0.72, (thud(r, 105 * v, 0.055), 1.0), (burst(r, 500, 6500, 0.022), 1.2),
                      (chips(r, 0.5, 40, 1700, 6000, 0.075), 0.5), (crumbs(r, 0.45, 40, 1500, 7000, 0.005), 0.5))
    return layers(1.05, (thud(r, 78 * v, 0.11), 1.2), (burst(r, 160, 2600, 0.075), 1.4),
                  (chips(r, 0.8, 60, 420, 2400, 0.07), 0.7), (crumbs(r, 0.8, 90, 400, 3800, 0.010), 0.9))


def too_hard(r):
    v = r.uniform(0.96, 1.04)
    dull = s.modal([1, 1.41, 2.2], [1, 0.5, 0.25], [0.10, 0.07, 0.05], 620 * v, 0.2, r, 0.02)
    return layers(0.20, (dull, 0.8), (thud(r, 210 * v, 0.02), 0.7), (burst(r, 1200, 3500, 0.004), 0.7))


def tune(dur, notes, reverb=1.2, amount=0.22):
    """notes: (start, finished sound, gain)"""
    out = np.zeros(int(dur * SR))
    for at, x, gain in notes:
        put(out, x, at, gain)
    return echo(out, reverb, amount)[:int(dur * SR)]


def collected(ore):
    if ore == "copper":
        return tune(0.7, [(0, s.marimba(79, 0.8), 0.7), (0, s.glass(79, 0.5), 0.35), (0.05, s.marimba(81, 0.6), 0.5)])
    if ore == "silver":
        return tune(0.9, [(0, s.glass(81, 0.7), 0.6), (0.07, s.glass(86, 0.8), 0.7)])
    if ore == "amethyst":
        return tune(1.3, [(k * 0.055, s.glass(n, 0.8), 0.55) for k, n in enumerate([74, 79, 82, 86])], 1.8)
    if ore == "opal":  # each note is a pair that shimmers, like the colours in the stone
        pairs = [(k * 0.06, s.glass(n, 0.8), 0.45) for k, n in enumerate([79, 82, 86, 91, 94])]
        pairs += [(k * 0.06 + 0.02, s.warp(s.glass(n, 0.7, seed="opal"), np.full(4 * SR, 14.0)), 0.35) for k, n in enumerate([79, 82, 86, 91, 94])]
        return tune(1.5, pairs, 2.0, 0.26)
    if ore == "pearl":
        return tune(1.7, [(0, s.drip(s.hz(81), 0.9), 0.5), (0.05, s.harp(74, 3, 0.8), 0.5), (0.13, s.harp(81, 3, 0.8), 0.5),
                          (0.23, s.bowl(86, 0.8, 3), 0.45), (0.23, s.glass(93, 0.5), 0.22)], 2.2, 0.3)
    climb = [(k * 0.065, s.koto(n, 2, 0.8), 0.5) for k, n in enumerate([62, 67, 69, 74, 79])]
    return tune(2.2, climb + [(0.33, s.bowl(81, 0.8, 3), 0.40), (0.33, s.glass(86, 0.8), 0.45), (0.42, s.glass(93, 0.6), 0.25)], 2.2, 0.3)


def pack_full(r):
    cloth = burst(r, 500, 2600, 0.05) * 0.5
    return tune(0.55, [(0, cloth, 0.5), (0.0, s.marimba(62, 0.8), 0.8), (0.13, s.marimba(57, 0.8), 0.8)], 0.5, 0.12)


def jumped(r):
    t = seconds(0.20)
    air = band(r.standard_normal(len(t)), 500, 2400) * np.sin(np.pi * t / 0.20) ** 2 * np.exp(-t / 0.08)
    p = 210 * r.uniform(0.94, 1.06) * (1 + 0.9 * t / 0.2)
    hop = np.sin(2 * np.pi * np.cumsum(p) / SR) * np.exp(-t / 0.045)
    return s.fade(air * 1.1 + hop * 0.5, 0.004, 0.04)


def landed(r, hard):
    if hard:
        return layers(0.40, (thud(r, 105, 0.055), 1.1), (burst(r, 200, 1500, 0.035), 1.1), (crumbs(r, 0.25, 30, 800, 3500, 0.007), 0.6))
    return layers(0.20, (thud(r, 150, 0.025), 0.8), (burst(r, 300, 1600, 0.018), 0.8), (crumbs(r, 0.08, 7, 900, 3000, 0.006), 0.4))


def boulder_loosened(r):
    """Lasts 0.7 seconds, the time a boulder shakes before it drops."""
    t = seconds(0.75)
    grind = band(r.standard_normal(len(t)), 110, 900) * (0.55 + 0.45 * np.sin(2 * np.pi * 17 * t + 2 * np.sin(9 * t)))
    grind *= np.minimum(1, t / 0.08) * (0.5 + 0.7 * t / 0.7)
    out = grind * 1.3
    for _ in range(26):
        at = 0.68 * r.random() ** 0.8
        put(out, chips(r, 0.02, 1, 500, 2200, 0.05), at, 0.5)
        put(out, burst(r, 900, 3500, 0.005), at, 0.5)
    return s.fade(out, 0.01, 0.06)


def boulder_landed(r):
    return layers(0.95, (thud(r, 72, 0.13), 1.4), (thud(r, 190, 0.06), 1.0), (burst(r, 250, 2200, 0.07), 2.1),
                  (chips(r, 0.55, 20, 450, 2000, 0.06), 0.5), (crumbs(r, 0.6, 45, 500, 3000, 0.009), 0.6))


def hurt(r):
    return tune(0.6, [(0, thud(r, 170, 0.05), 0.9), (0, burst(r, 350, 1700, 0.025), 0.7),
                      (0.02, s.koto(63, 1.5, 0.9), 0.6), (0.10, s.koto(57, 1.5, 0.8), 0.6)], 0.6, 0.12)


def fainted():
    fall = [(k * 0.17, s.koto(n, 3, 0.75 - 0.05 * k), 0.6) for k, n in enumerate([74, 70, 69, 67, 63, 62])]
    return tune(3.6, fall + [(1.0, s.bowl(50, 0.8, 5), 0.5)], 2.6, 0.32)


def lamp_out(r):
    t = seconds(0.9)
    puff = band(r.standard_normal(len(t)), 350, 2600) * np.minimum(1, t / 0.03) * np.exp(-t / 0.10)
    for at in (0.0, 0.11, 0.19):  # the flame flutters before it goes
        i = int(at * SR)
        puff[i:i + 1500] *= 0.35
    return tune(1.8, [(0, puff, 1.0), (0.30, s.glass(74, 0.5), 0.30), (0.48, s.glass(69, 0.45), 0.30), (0.70, s.bowl(62, 0.5, 4), 0.16)], 1.8, 0.28)


def coins(r):
    """A small stack poured out: thin metal discs, each ringing at its own pitch."""
    out = np.zeros(int(1.0 * SR))
    for k in range(9):
        f = r.uniform(3100, 5200)
        x = s.modal([1, 1.38, 2.12, 2.9], [1, 0.7, 0.4, 0.2], [0.28, 0.20, 0.12, 0.08], f, 0.35, r, 0.03)
        at = 0.055 * k * r.uniform(0.8, 1.2) + (0.05 if k > 5 else 0)
        put(out, s.fade(x, 0.0006, 0.08), at, 0.45 * r.uniform(0.6, 1))
        put(out, burst(r, 1500, 5000, 0.004), at, 0.3)
    return echo(out, 0.5, 0.08)[:len(out)]


def wide(dur, parts, reverb=2.8, amount=0.30):
    """Like `tune`, in stereo: each part sits a little to one side. Parts may be stereo already."""
    dry = np.zeros((2, int(dur * SR)))
    for k, (at, x, gain) in enumerate(parts):
        side = 0.35 * np.sin(k * 2.1) if x.ndim == 1 else 0
        left, right = (x, x) if x.ndim == 1 else x
        put(dry[0], left, at, gain * (1 - side))
        put(dry[1], right, at, gain * (1 + side))
    return np.stack([echo(dry[c], reverb, amount, seed=f"fix{c}")[:dry.shape[1]] for c in range(2)])


def repair():
    """Molten gold running into the crack, then the village answering."""
    r = s.rng("repair")
    run = [57, 62, 63, 67, 69, 70, 74, 75, 79, 81]
    parts = [(0.07 * k, s.koto(n, 3, 0.5 + 0.03 * k, seed="fix"), 0.42) for k, n in enumerate(run)]
    parts += [(0.95, s.koto(n, 4, 0.8, seed="fix"), 0.45) for n in (50, 62, 69, 74)]
    parts += [(0.95, s.bowl(62, 0.9, 5), 0.6), (0.98, s.bowl(74, 0.6, 5), 0.25), (0.95, s.drum(66, 0.7), 0.5)]
    parts += [(1.1 + 0.13 * k, s.glass(n, 0.6), 0.22) for k, n in enumerate([86, 91, 93, 98])]
    t = seconds(1.0)
    shimmer = band(r.standard_normal(len(t)), 5000, 11000) * np.sin(np.pi * t) ** 2
    return wide(4.5, parts + [(0, shimmer, 0.05)])


def reached_layer():
    """A low bowl and two notes. Quiet, because the music changes at the same moment."""
    return tune(2.4, [(0, s.bowl(62, 0.6, 5), 0.45), (0, s.koto(57, 3, 0.45), 0.35), (0.22, s.koto(69, 3, 0.5), 0.35)], 2.2, 0.3)


def reached_seam():
    """The hall of gold opening out: a deep stroke, then light running up the walls."""
    parts = [(0, s.drum(58, 0.9, 2.2, 0.3, 0.3, 1.6), 0.8), (0, s.bowl(50, 0.8, 7), 0.45), (0, s.bowl(62, 0.7, 7), 0.4)]
    parts += [(0.1, s.pad(n, 6.4, seed="hall", attack=2.4, release=2.6), 0.13) for n in (50, 57, 62, 69, 74)]
    parts += [(0.5 + 0.12 * k, s.koto(n, 3.5, 0.45 + 0.03 * k, seed="hall"), 0.34)
              for k, n in enumerate([50, 57, 62, 67, 69, 74, 79, 81, 86])]
    parts += [(1.62, s.bowl(74, 0.8, 5), 0.4), (1.62, s.koto(74, 4, 0.8), 0.35)]
    parts += [(1.7 + 0.17 * k, s.glass(n, 0.75 - 0.03 * k), 0.24)
              for k, n in enumerate([86, 81, 91, 93, 86, 98, 93, 91, 98, 86, 93])]
    return wide(6.8, parts, 3.8)


def lift_ride(r):
    """A wooden cage on a rope: the latch, a turning ratchet, a creak, and a bell on arrival."""
    latch = layers(0.3, (s.marimba(64, 0.9, 0.3), 0.8), (chips(r, 0.03, 2, 700, 1600, 0.06), 0.6), (burst(r, 500, 2500, 0.01), 0.6))
    t = seconds(0.88)
    creak = np.zeros(len(t))
    at = 0.0
    while at < 0.83:  # wood sticks and slips many times a second, slowing toward each end
        put(creak, s.modal([1, 1.9, 3.1], [1, 0.6, 0.3], [0.03, 0.02, 0.012], 480, 0.05, r, 0.02), at, r.uniform(0.5, 1))
        at += 1 / (24 + 40 * np.sin(np.pi * at / 0.88))
    notes = [(0, latch, 0.9), (0.12, s.fade(creak, 0.2, 0.3), 0.14), (1.0, latch, 0.55), (1.04, s.glass(81, 0.7), 0.3)]
    notes += [(0.2 + 0.155 * k, s.marimba(69 + 5 * (k % 2), 0.5, 0.3, seed=k), 0.35) for k in range(5)]
    return tune(1.78, notes, 0.8, 0.14)


def finale():
    """The repair sound grown into an ending: the gold runs in, the village tune comes back, and it ends in G major."""
    run = [50, 57, 62, 63, 67, 69, 70, 74, 75, 79, 81, 86]
    parts = [(0.08 * k, s.koto(n, 3.5, 0.45 + 0.03 * k, seed="fix"), 0.36) for k, n in enumerate(run)]
    parts += [(1.05, s.koto(n, 4.5, 0.8, seed="fix"), 0.36) for n in (50, 62, 69, 74)]
    parts += [(1.05, s.bowl(62, 0.9, 6), 0.45), (1.05, s.drum(62, 0.8, 1.8, decay=1.3), 0.6)]
    start, beat = 2.7, 0.8
    end = start + 12 * beat
    # The opening of the village tune, with the flute joining halfway.
    tune_notes = [(0, 74), (1, 70), (1.5, 69), (2, 67), (4, 75), (5, 74), (5.5, 70), (6, 79), (8, 75), (9, 74), (9.5, 72), (10, 69), (11, 74)]
    parts += [(start + b * beat, s.koto(n, 4, 0.8, press=40 if n == 79 else 0, seed="end"), 0.42) for b, n in tune_notes]
    parts += [(start + b * beat, s.flute(n, held * beat, breath=0.28, seed="end"), 0.13)
              for b, held, n in [(4, 1.9, 67), (6, 1.9, 70), (8, 1.9, 72), (10, 2.1, 69), (12, 5, 74)]]
    for b, length, chord in [(0, 4, (43, 55, 62, 70)), (4, 4, (51, 58, 67, 70)), (8, 2, (48, 60, 63, 67)), (10, 2, (50, 57, 62, 66)), (12, 7.4, (43, 55, 59, 62, 67))]:
        for n in chord:
            parts.append((start + b * beat - 0.3, s.pad(n, length * beat + 1.2, seed="end", attack=0.9, release=1.4), 0.09))
        for k, n in enumerate(chord[1:4]):
            parts.append((start + (b + k * 0.5) * beat, s.koto(n, 3.5, 0.4, seed="low"), 0.26))
        parts.append((start + b * beat, s.drum(62, 0.5 + b / 40, 1.6, decay=1.1), 0.5))
    # B natural turns the minor tune warm for the last chord, and the gold rises out of it.
    parts += [(end + 0.05 * k, s.koto(n, 5, 0.75, seed="end"), 0.36) for k, n in enumerate([43, 55, 62, 67, 71, 74, 79])]
    parts += [(end, s.bowl(67, 0.9, 7), 0.45), (end, s.bowl(55, 0.8, 7), 0.4)]
    parts += [(end, s.choir(n, 5.2, seed="end"), 0.10) for n in (55, 59, 62)]
    parts += [(end + 0.35 + 0.19 * k, s.glass(n, 0.7 - 0.03 * k), 0.20) for k, n in enumerate([79, 83, 86, 91, 95, 98, 95, 103])]
    return wide(18.6, parts, 3.4)


# Tools


def grapple_hit(r):
    """An iron hook biting rock, and the line snapping tight behind it."""
    iron = s.modal([1, 1.58, 2.41, 3.83], [1, 0.7, 0.45, 0.25], [0.16, 0.12, 0.08, 0.05], 1720, 0.3, r, 0.01)
    line = s.fade(s.string(196, 0.35, 0.35, 0.3, 0.2, 2600, r), 0.001, 0.15)
    x = layers(0.45, (thud(r, 190, 0.022), 0.8), (burst(r, 900, 6000, 0.006), 1.0), (iron, 0.45), (chips(r, 0.18, 9, 1800, 5000, 0.05), 0.4))
    put(x, line / np.abs(line).max(), 0.03, 0.45)
    return x


def grapple_miss(r):
    """The hook glances off, and the line falls slack."""
    x = layers(0.42, (s.modal([1, 1.58, 2.41], [1, 0.5, 0.3], [0.05, 0.04, 0.03], 1250, 0.15, r, 0.02), 0.6), (burst(r, 900, 3500, 0.005), 0.6))
    t = seconds(0.34)
    out = np.zeros_like(t)
    for k, f in enumerate(np.geomspace(2600, 600, 6)):
        out += band(r.standard_normal(len(t)), f * 0.75, f * 1.3) * np.exp(-((t - 0.05 - 0.04 * k) / 0.05) ** 2)
    put(x, s.fade(out, 0.01, 0.06), 0.04, 0.9)
    return x


def grapple_reel():
    """A small wooden ratchet, 20 clicks a second, with the line humming through it."""
    r = s.rng("reel")
    loop = s.Loop(2 * SR)
    for k in range(40):
        click = s.modal([1, 1.9, 3.3], [1, 0.6, 0.35], [0.03, 0.02, 0.012], 940 if k % 2 else 1060, 0.045, r, 0.02)
        click += 0.4 * burst(r, 1800, 6000, 0.002, 0.045)
        loop.add(s.fade(click, 0.0008, 0.015), (k / 20 + r.normal(0, 0.0012)) * SR, r.uniform(0.7, 1.0))
    line = s.looping_noise(2 * SR, "line", lambda f: np.exp(-((f - 620) / 90) ** 2) + 0.4 * np.exp(-((f - 1240) / 150) ** 2))
    return loop.dry[0] + 0.05 * line


def seal_lit(r):
    """Light warming old tiles for 0.8 seconds: four notes that climb and grow until the seal gives way."""
    t = seconds(0.95)
    glow = band(r.standard_normal(len(t)), 3500, 9500) * np.clip(t / 0.8, 0, 1) ** 2
    notes = [(0.18 * k, s.glass(n, 0.35 + 0.15 * k), 0.32 + 0.09 * k) for k, n in enumerate([74, 79, 81, 86])]
    notes += [(0, s.pad(74, 0.95, seed="seal", attack=0.75, release=0.2)[0], 0.35), (0, s.fade(glow, 0.01, 0.14), 0.12)]
    return tune(0.95, notes, 0.8, 0.16)


def seal_broken(r):
    """A tiled shell letting go: a crack, glazed pieces raining down, and the dust after them."""
    tiles = np.zeros(int(1.7 * SR))
    for _ in range(60):
        at = min(0.03 + r.exponential(0.32), 1.35)
        f = np.exp(r.uniform(np.log(1300), np.log(4800)))
        x = s.modal([1, 2.32, 4.25], [1, 0.45, 0.2], np.array([0.13, 0.07, 0.04]) * r.uniform(0.6, 1.4), f, 0.2, r, 0.03)
        put(tiles, s.fade(x, 0.0006, 0.05), at, r.uniform(0.15, 0.8) * np.exp(-at / 0.8))
    crack = layers(0.5, (thud(r, 118, 0.06), 1.0), (burst(r, 500, 5500, 0.022), 1.4))
    notes = [(0, crack, 1.0), (0, tiles, 0.55), (0.05, crumbs(r, 1.2, 160, 1800, 7500, 0.005), 0.6)]
    notes += [(0.06 + 0.07 * k, s.glass(n, 0.6), 0.22) for k, n in enumerate([86, 91, 93, 98])]
    return tune(1.8, notes, 1.4, 0.16)


# Sand, water and feet


def sand_pour(r):
    """Heard often and at length, so it is only a breath of fine grains."""
    t = seconds(0.7)
    grains = np.zeros(len(t))
    for _ in range(420):
        at = 0.6 * r.beta(1.6, 2.4)
        put(grains, burst(r, 2800, 9500, 0.0016, 0.012), at, r.uniform(0.1, 1))
    bed = band(r.standard_normal(len(t)), 1800, 6500) * np.sin(np.pi * t / 0.7) ** 1.5
    return s.fade(grains * 0.5 + bed * 0.35, 0.02, 0.2)


def bubbles(r, dur, count, low, high, start=0.0, fall=0.4):
    out = np.zeros(int(dur * SR))
    for k in range(count):
        at = start + min(r.exponential(fall * (dur - start)), dur - start - 0.05)
        put(out, s.drip(np.exp(r.uniform(np.log(low), np.log(high))), r.uniform(0.2, 0.9), seed=f"{k}{count}"), at, np.exp(-(at - start) / dur * 1.5))
    return out


def splash_in(r, hard):
    size = 1.6 if hard else 1.0
    dur = 1.3 if hard else 0.8
    t = seconds(dur)
    spray = band(r.standard_normal(len(t)), 900, 7000) * np.minimum(1, t / 0.006) * np.exp(-t / (0.09 * size))
    body = band(r.standard_normal(len(t)), 220, 1100 / size) * np.minimum(1, t / 0.004) * np.exp(-t / (0.07 * size))
    fallback = band(r.standard_normal(len(t)), 1200, 5500) * np.exp(-((t - 0.24 * size) / (0.09 * size)) ** 2)
    return layers(dur, (thud(r, 120 / size, 0.05 * size), 0.9 * size), (body, 1.6 * size), (spray, 0.9), (fallback, 0.25),
                  (bubbles(r, dur, int(26 * size), 380, 1500, 0.06), 0.45))


def splash_out(r):
    """Breaking the surface: a quick rush upward, then drops falling back."""
    t = seconds(0.8)
    rush = band(r.standard_normal(len(t)), 700, 5500) * np.clip(t / 0.05, 0, 1) ** 1.5 * np.exp(-np.maximum(t - 0.05, 0) / 0.09)
    return layers(0.8, (rush, 1.0), (bubbles(r, 0.8, 22, 900, 2600, 0.10, 0.35), 0.5))


def swim(r):
    """One stroke, heard from under the water."""
    t = seconds(0.55)
    v = r.uniform(0.9, 1.1)
    push = band(r.standard_normal(len(t)), 260 * v, 950 * v) * np.sin(np.pi * np.clip(t / 0.45, 0, 1)) ** 2
    return s.fade(layers(0.55, (push, 1.2), (bubbles(r, 0.55, 6, 420, 950, 0.12), 0.3)), 0.01, 0.12)


def breath_low(r):
    """Two soft, round notes and a few escaping bubbles. A nudge rather than an alarm."""
    notes = [(0, s.marimba(74, 0.6), 0.7), (0, s.flute(74, 0.3, 0.5, 0.1), 0.12), (0.2, s.marimba(69, 0.6), 0.7), (0.2, s.flute(69, 0.45, 0.5, 0.1), 0.12)]
    return tune(0.95, notes + [(0.05, bubbles(r, 0.7, 8, 600, 1300), 0.22)], 0.9, 0.2)


def step(r):
    """A straw sandal on packed earth: the heel, then the scuff of the sole."""
    v = r.uniform(0.9, 1.1)
    x = layers(0.16, (thud(r, 165 * v, 0.012), 0.7), (burst(r, 350, 1500 * v, 0.010), 0.8))
    put(x, burst(r, 1400, 4800, 0.016, 0.08), 0.028, 0.25)
    put(x, crumbs(r, 0.05, 5, 1500, 5000, 0.004), 0.02, 0.35)
    return x


def underwater():
    """The world with water in its ears: a dull, slow surge and a few bubbles going by."""
    r = s.rng("underwater")
    n = 10 * SR
    loop = s.Loop(n)
    murk = s.looping_noise(n, "murk", lambda f: (f > 40) / (1 + (f / 420) ** 4) * (np.maximum(f, 1) / 300) ** 0.3)
    surge = s.looping_noise(n, "surge", lambda f: (f > 0) * np.exp(-(f / 0.35) ** 2))
    for k in range(16):
        cluster = r.uniform(0, 10)
        for j in range(r.integers(1, 5)):
            loop.add(s.drip(r.uniform(420, 900), r.uniform(0.2, 0.8), seed=f"{k}{j}"), (cluster + j * r.uniform(0.05, 0.12)) * SR, 1.4)
    return murk * (1 + 0.3 * np.tanh(surge)) + loop.dry[0]


def menu_tap(r):
    return layers(0.12, (s.marimba(86, 0.7, 0.12), 0.7), (burst(r, 900, 3000, 0.004), 0.5))


def steam(r):
    """One vent, which blows for the 1.2 seconds the rules give it and then thins out."""
    t = seconds(1.7)
    n = r.standard_normal(len(t))
    env = np.minimum(1, t / 0.035) * (0.55 + 0.45 * np.exp(-t / 0.18)) * np.clip((1.7 - t) / 0.6, 0, 1) ** 1.6
    flutter = 1 + 0.25 * band(r.standard_normal(len(t)), hi=18) / 0.03
    x = band(n, 1800, 9000) + 0.8 * band(n, 350, 1300) * np.exp(-t / 0.35)
    return s.fade(x * env * np.clip(flutter, 0.4, 1.7), 0.003, 0.05)


def steam_lift(r):
    """The player thrown upward: a rush of air that climbs in pitch."""
    t = seconds(0.7)
    n = r.standard_normal(len(t))
    out = np.zeros_like(t)
    for k, f in enumerate(np.geomspace(350, 3600, 9)):
        out += band(n, f * 0.75, f * 1.3) / f ** 0.35 * np.exp(-((t - 0.05 - 0.045 * k) / 0.09) ** 2)
    return s.fade(out, 0.004, 0.1)


def found_elara():
    """Three soft notes, and she starts to purr."""
    x = tune(2.8, [(0, s.koto(69, 3, 0.6), 0.5), (0.18, s.koto(74, 3, 0.65), 0.5),
                   (0.42, s.koto(79, 3, 0.7, press=50), 0.5), (0.42, s.glass(86, 0.5), 0.22)], 1.8, 0.26)
    rumble = purr()[:int(2.2 * SR)]
    put(x, s.fade(rumble / np.abs(rumble).max(), 0.3, 0.6), 0.6, 0.55 * np.abs(x).max())
    return x


def found_stamp(r):
    """A wooden stamp pressed on paper, then a small bell like the one at a station."""
    press = layers(0.25, (thud(r, 165, 0.035), 1.0), (s.marimba(55, 0.9, 0.25), 0.7), (burst(r, 700, 3000, 0.012), 0.6))
    return tune(1.8, [(0, press, 0.9), (0.24, s.glass(81, 0.7), 0.42), (0.38, s.glass(86, 0.75), 0.48), (0.38, s.bowl(74, 0.5, 4), 0.25)], 1.6, 0.24)


def found_finn():
    """A music box with uneven, toddling steps."""
    steps = [(0, 74), (0.30, 79), (0.66, 81), (0.92, 79), (1.34, 86), (1.72, 82), (2.02, 81), (2.50, 79)]
    notes = [(at, s.glass(n, 0.75, seed="box"), 0.42) for at, n in steps]
    notes += [(at, s.marimba(n - 12, 0.5), 0.35) for at, n in steps[::2]]
    notes += [(2.50, s.koto(n, 4, 0.5), 0.35) for n in (55, 62, 70)]
    return tune(4.6, notes, 2.2, 0.3)


def nursery_opened(r):
    """Stone sliding aside somewhere in the mountain, and light behind it."""
    t = seconds(1.5)
    grind = band(r.standard_normal(len(t)), 130, 1100) * (0.7 + 0.3 * np.sin(2 * np.pi * 11 * t))
    grind = s.fade(grind * np.sin(np.pi * np.clip(t / 1.5, 0, 1)) ** 0.7, 0.05, 0.3)
    notes = [(0, grind, 1.1), (1.45, thud(r, 120, 0.07), 0.6), (1.4, s.bowl(62, 0.7, 5), 0.3)]
    notes += [(1.45 + 0.14 * k, s.glass(n, 0.7), 0.36) for k, n in enumerate([74, 79, 81, 86, 91])]
    return tune(4.2, notes, 2.6, 0.3)


def steam_loop():
    n = 4 * SR
    hiss = s.looping_noise(n, "hiss", lambda f: (f / 2600) ** 1.5 / (1 + (f / 2600) ** 2.4) * (f < 13000) * (f > 150))
    slow = s.looping_noise(n, "flutter", lambda f: (f > 0.3) * (f < 7.0))
    return hiss * (1 + 0.16 * np.clip(slow, -2, 2))


def purr():
    """Two breaths of a cat. Each pulse of the throat rings the chest; breathing in is softer and quicker."""
    r = s.rng("elara")
    loop = s.Loop(6 * SR)
    at, end = 0.0, 6.0
    while at < end - 0.02:
        phase = (at % 3.0) / 3.0
        out_breath = phase < 0.55
        part = phase / 0.55 if out_breath else (phase - 0.55) / 0.45
        level = (1.0 if out_breath else 0.62) * (0.18 + 0.82 * np.sin(np.pi * part) ** 0.7)
        rate = 25.0 if out_breath else 28.0
        t = seconds(0.075)
        v = r.uniform(0.93, 1.07) * (1 if out_breath else 1.16)
        x = np.zeros_like(t)
        for f, gain, d in [(88, 1, .020), (176, .9, .016), (310, .75, .011), (540, .5, .008), (980, .22, .005)]:
            x += gain * np.sin(2 * np.pi * f * v * t + r.uniform(0, 0.6)) * np.exp(-t / d)
        x += 0.5 * burst(r, 250, 1800, 0.007, 0.075)
        loop.add(s.fade(x, 0.003, 0.015), at * SR, level * r.uniform(0.8, 1.1))
        at += r.normal(1, 0.035) / rate
    breath = s.looping_noise(6 * SR, "breath", lambda f: np.exp(-(np.log2(np.maximum(f, 1) / 900) ** 2) / 0.9))
    cycle = np.arange(6 * SR) / SR % 3 / 3
    return loop.dry[0] + breath * 0.022 * np.sin(np.pi * cycle) ** 2


# name: (what makes it, loudest sample in dBFS, whether it loops). Hits stay well under the big events.
EFFECTS = {}


def _add(name, make, peak, looped=False):
    EFFECTS[name] = (make, peak, looped)


for _m, _p in [("soil", -11), ("clay", -11), ("stone", -10), ("hardrock", -10), ("sand", -12), ("denserock", -10), ("ancientrock", -9)]:
    for _i in (1, 2, 3):
        _add(f"hit_{_m}_{_i}", lambda m=_m, i=_i: hit(m, s.rng(f"hit{m}{i}")), _p)
for _m, _p in [("soil", -7), ("clay", -7), ("stone", -6), ("hardrock", -6), ("boulder", -4), ("sand", -8), ("denserock", -5), ("ancientrock", -5)]:
    for _i in (1, 2, 3):
        _add(f"broke_{_m}_{_i}", lambda m=_m, i=_i: broke(m, s.rng(f"broke{m}{i}")), _p)
for _o, _p in [("copper", -9), ("silver", -9), ("amethyst", -8), ("opal", -7), ("pearl", -7), ("gold", -5)]:
    _add(f"collected_{_o}", lambda o=_o: collected(o), _p)
_add("pack_full", lambda: pack_full(s.rng("pack")), -9)
for _i in (1, 2, 3):
    _add(f"too_hard_{_i}", lambda i=_i: too_hard(s.rng(f"hard{i}")), -11)
for _i in (1, 2, 3):
    _add(f"jumped_{_i}", lambda i=_i: jumped(s.rng(f"jump{i}")), -14)
_add("landed_soft", lambda: landed(s.rng("soft"), False), -14)
_add("landed_hard", lambda: landed(s.rng("heavy"), True), -8)
_add("boulder_loosened", lambda: boulder_loosened(s.rng("loose")), -8)
_add("boulder_landed", lambda: boulder_landed(s.rng("drop")), -3)
_add("found_elara", found_elara, -6)
_add("found_stamp", lambda: found_stamp(s.rng("stamp")), -6)
_add("found_finn", found_finn, -6)
_add("nursery_opened", lambda: nursery_opened(s.rng("nursery")), -6)
_add("steam_lift", lambda: steam_lift(s.rng("lift")), -8)
_add("hurt", lambda: hurt(s.rng("hurt")), -6)
_add("fainted", fainted, -6)
_add("lamp_out", lambda: lamp_out(s.rng("lamp")), -8)
_add("coins", lambda: coins(s.rng("coins")), -9)
_add("repair", repair, -4)
_add("reached_layer", reached_layer, -14)
_add("reached_seam", reached_seam, -4)
_add("lift_ride", lambda: lift_ride(s.rng("lift ride")), -10)
_add("finale", finale, -3)
_add("menu_tap", lambda: menu_tap(s.rng("menu")), -14)
_add("steam", lambda: steam(s.rng("steam")), -9)
_add("grapple_hit", lambda: grapple_hit(s.rng("hook")), -8)
_add("grapple_miss", lambda: grapple_miss(s.rng("slack")), -14)
_add("seal_lit", lambda: seal_lit(s.rng("beam")), -10)
_add("seal_broken", lambda: seal_broken(s.rng("tiles")), -5)
for _i in (1, 2, 3):
    _add(f"sand_pour_{_i}", lambda i=_i: sand_pour(s.rng(f"sand{i}")), -24)
_add("splash_in", lambda: splash_in(s.rng("splash"), False), -10)
_add("splash_in_hard", lambda: splash_in(s.rng("plunge"), True), -6)
_add("splash_out", lambda: splash_out(s.rng("surface")), -12)
for _i in (1, 2, 3):
    _add(f"swim_{_i}", lambda i=_i: swim(s.rng(f"swim{i}")), -17)
_add("breath_low", lambda: breath_low(s.rng("breath")), -15)
for _i in (1, 2, 3, 4):
    _add(f"step_{_i}", lambda i=_i: step(s.rng(f"step{i}")), -20)
_add("grapple_reel", grapple_reel, -17, True)
_add("underwater", underwater, -15, True)
_add("steam_loop", steam_loop, -14, True)
_add("cat_purr_loop", purr, -8, True)


def render(name):
    make, peak, looped = EFFECTS[name]
    x = np.atleast_2d(make())
    if not looped:
        # The echoes are cut at the end of the file, so let the last part die away.
        n = x.shape[1]
        x = np.stack([s.fade(c, 0.0004, max(min(0.25, n / SR * 0.3), n / SR * 0.12)) for c in x])
    x = x - x.mean(1, keepdims=True) if looped else x
    return x / np.abs(x).max() * 10 ** (peak / 20)
