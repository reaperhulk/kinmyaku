"""Music and sounds for the story scenes, timed to the pictures."""
import numpy as np

import synth as s
from effects import _add, burst, chips, crumbs, put, thud, tune, wide
from synth import SR, band, seconds


def opening():
    """24 seconds, to the second: evening, the earthquake, the fall past five layers, the spark, and the way down."""
    parts = []
    # 0 to 5: the family tune in G major, on the porch.
    for at, n, v in [(0.2, 74, .75), (0.95, 71, .6), (1.3, 69, .55), (1.7, 67, .7), (2.8, 69, .55), (3.4, 71, .6), (4.0, 74, .75)]:
        parts.append((at, s.koto(n, 4, v), 0.42))
    for at, n in [(0.2, 43), (0.6, 55), (1.0, 59), (1.4, 62), (2.2, 42 + 12), (2.6, 57), (3.0, 62), (3.4, 66), (4.0, 55), (4.3, 59), (4.6, 64)]:
        parts.append((at, s.harp(n, 4, 0.45), 0.28))
    parts += [(0, s.pad(n, 5.8, seed="porch", attack=0.6, release=1.4), 0.07) for n in (55, 59, 62, 67)]
    parts.append((1.7, s.flute(67, 2.6, 0.7, breath=0.3), 0.10))
    # 5.0: the first tremor turns the harmony cold. 6.2: the shock.
    parts += [(5.0, s.pad(n, 4.4, seed="cold", attack=0.9, release=1.2, rolloff=1.4), g) for n, g in ((38, 0.20), (50, 0.12), (51, 0.10), (57, 0.07))]
    parts.append((5.0, s.bowed(75, 1.6, 0.7, vibrato=3), 0.08))
    for k, at in enumerate([6.2, 6.75, 7.2, 7.75, 8.1, 8.5]):
        parts.append((at, s.drum(56 + 4 * (k % 3), 0.95 - 0.06 * k, 1.8, 0.5, 0.4, 1.0, seed="shock"), 0.62))
        parts += [(at, s.oud(n, 2, 0.8, seed="shock"), 0.24) for n in (38, 50, 51, 57)]
    parts += [(6.2, s.choir(n, 2.7, seed="shock"), 0.12) for n in (50, 51, 57)]
    # 9 to 14: falling. Each layer passes in its own voice, a second apart and always lower.
    voices = [lambda n: s.marimba(n, 0.75), lambda n: s.glass(n + 12, 0.7, 3), lambda n: s.oud(n, 2, 0.75),
              lambda n: s.kalimba(n, 0.8), lambda n: s.harp(n, 3, 0.75)]
    gains = [0.42, 0.24, 0.42, 0.42, 0.46]
    scale = [82, 79, 75, 74, 70, 69, 67, 63, 62, 58, 57, 55, 51, 50]
    for layer in range(5):
        for k in range(6):
            parts.append((9 + layer + k / 6, voices[layer](scale[layer + k + (k > 3)]), gains[layer] * (1 - 0.05 * k)))
        parts.append((9 + layer, s.drum(66 - 3 * layer, 0.5, 1.4, 0.2, decay=0.9), 0.40))
    parts += [(9, s.pad(n, 5.0, seed="fall", attack=3.5, release=0.25), 0.10) for n in (50, 57, 63)]
    # 14.0: the bowl breaks, and almost nothing is left. A spark climbs out of it.
    parts += [(14.0, s.bowl(50, 0.9, 6), 0.42), (14.0, s.warp(s.bowl(62, 0.9, 6), np.full(6 * SR, -35.0)), 0.26), (14.0, s.drum(46, 0.9, 2.4, 0.2, 0.3, 1.8), 0.6)]
    parts += [(14.9 + 0.16 * k, s.glass(n, 0.4 + 0.05 * k), 0.17) for k, n in enumerate([74, 79, 81, 86, 87, 91, 93])]
    # 16 to 20: the spark drifts through the village with the tune in minor.
    for at, n in [(16.1, 86), (16.8, 82), (17.15, 81), (17.5, 79), (18.2, 81), (18.6, 82)]:
        parts.append((at, s.glass(n, 0.7), 0.21))
        parts.append((at, s.koto(n - 12, 4, 0.5), 0.26))
    parts += [(16, s.pad(n, 4.6, seed="drift", attack=1.0, release=1.2), 0.07) for n in (43, 55, 62, 70)]
    # 19.0: Elara leaps.
    parts += [(19.0 + 0.055 * k, s.koto(n, 3, 0.5 + 0.05 * k), 0.32) for k, n in enumerate([67, 70, 74, 79, 82])]
    parts.append((19.0, s.drum(80, 0.5, 1.0, 0.3), 0.35))
    # 20 to 24: the pickaxe, a pulse that gathers, and a chord on D that leans into the G of the next piece.
    for k in range(12):
        parts.append((20 + 0.234 * k, s.drum(64 if k % 4 == 0 else 84, 0.4 + 0.045 * k, 1.2, 0.35, decay=0.7), 0.45))
        parts.append((20 + 0.234 * k, s.koto([50, 57, 62, 57, 51, 58, 63, 58, 48, 55, 60, 63][k], 2.4, 0.45 + 0.03 * k, seed="low"), 0.32))
    for at, n in [(20, 74), (20.7, 70), (21.05, 69), (21.4, 67), (21.87, 75), (22.34, 79)]:
        parts.append((at, s.koto(n, 4, 0.85), 0.40))
    parts.append((20, s.flute(67, 1.8, 0.8), 0.10))
    parts.append((21.87, s.flute(72, 0.95, 0.8), 0.10))
    parts += [(22.81 + 0.03 * k, s.koto(n, 3.6, 0.85), 0.36) for k, n in enumerate([38, 50, 57, 62, 66, 69, 74])]
    parts += [(22.81, s.drum(56, 0.9, 2.2, 0.35, decay=1.4), 0.65), (22.81, s.bowl(62, 0.8, 4), 0.35), (22.81, s.flute(74, 2.0, 0.85), 0.11)]
    parts += [(22.6, s.choir(n, 2.6, seed="down"), 0.10) for n in (50, 57, 62)]
    return wide(26.4, parts, 2.8, 0.28)


def quake():
    """The mountain moving for three and a half seconds: a jolt, a long shudder, and timber and stone inside it."""
    r = s.rng("quake")
    out = []
    t = seconds(3.9)
    env = np.minimum(1, t / 0.04) * np.where(t < 2.4, 1, np.clip((3.9 - t) / 1.5, 0, 1) ** 1.6)
    shudder = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(9 + 3 * np.sin(2.1 * t)) / SR)
    stones = chips(r, 3.0, 110, 350, 2200, 0.07, 0.6) * 0.9
    timber = np.zeros(len(t))
    for _ in range(9):
        at = r.uniform(0.2, 2.6)
        for k in range(r.integers(4, 9)):  # a beam groaning, in quick slips
            put(timber, s.modal([1, 1.9, 3.1], [1, .6, .3], [.06, .04, .02], r.uniform(260, 420), 0.1, r, .02), at + k * 0.028, 0.5)
    for side in range(2):
        rumble = band(r.standard_normal(len(t)), 45, 240) * 2.6 + band(r.standard_normal(len(t)), 240, 1100) * 1.0
        x = rumble * env * shudder
        put(x, thud(r, 62, 0.22), 0, 1.5)
        put(x, burst(r, 200, 2400, 0.09), 0, 1.4)
        put(x, np.roll(stones, 300 * side), 0.1, 0.8)
        put(x, timber, 0, 0.5 + 0.3 * side)
        put(x, crumbs(r, 3.0, 200, 700, 4500, 0.006, 0.7), 0.3, 0.7)
        out.append(x)
    return np.stack(out)


def bowl_breaks():
    """A great glazed bowl: one clear note that cracks, and heavy pieces settling."""
    r = s.rng("bowl breaks")
    ring = s.bowl(62, 0.9, 1.6) * np.exp(-seconds(1.6) / 0.35)
    pieces = np.zeros(int(2.4 * SR))
    for _ in range(38):
        at = min(0.02 + r.exponential(0.42), 2.0)
        f = np.exp(r.uniform(np.log(700), np.log(3400)))
        x = s.modal([1, 2.32, 4.25], [1, .45, .2], np.array([.26, .13, .06]) * r.uniform(.6, 1.4), f, 0.4, r, .03)
        put(pieces, s.fade(x, 0.0006, 0.1), at, r.uniform(.2, .9) * np.exp(-at / 1.1))
    crack = s.fade(thud(r, 96, 0.09), 0.0004, 0.1)
    return tune(3.0, [(0, crack, 1.1), (0, burst(r, 500, 6500, 0.02), 1.4), (0, ring, 0.6), (0, pieces, 0.6), (0.05, crumbs(r, 1.5, 90, 1500, 6500, 0.005), 0.4)], 2.4, 0.24)


def spark_rises():
    r = s.rng("spark")
    t = seconds(1.8)
    glow = band(r.standard_normal(len(t)), 5000, 11000) * np.sin(np.pi * t / 1.8) ** 2
    notes = [(0.13 * k, s.glass(n, 0.4 + 0.05 * k), 0.4) for k, n in enumerate([74, 79, 81, 86, 87, 91, 93, 98])]
    return tune(2.4, notes + [(0, glow, 0.07)], 2.2, 0.32)


def lantern_out(r):
    t = seconds(0.35)
    puff = band(r.standard_normal(len(t)), 500, 3000) * np.minimum(1, t / 0.02) * np.exp(-t / 0.06)
    return tune(0.8, [(0, puff, 1.0), (0.06, s.glass(74, 0.4, 2), 0.18), (0.02, crumbs(r, 0.15, 14, 1800, 6000, 0.003), 0.4)], 0.8, 0.15)


def scroll_unrolls(r):
    """Stiff paper opening for 2.2 seconds, and the wooden rod tapping to a stop."""
    t = seconds(2.05)
    slide = band(r.standard_normal(len(t)), 1400, 7000) * np.clip(t / 0.25, 0, 1) * np.clip((2.05 - t) / 0.3, 0, 1)
    slide *= 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(7 - 2.4 * t) / SR) ** 2
    x = np.zeros(int(2.4 * SR))
    put(x, slide, 0, 0.8)
    for _ in range(60):  # small crackles where the paper lets go
        put(x, burst(r, 1800, 8000, 0.003, 0.03), r.uniform(0.05, 1.95), r.uniform(0.1, 0.8))
    put(x, s.marimba(62, 0.8, 0.3), 2.05, 0.6)
    put(x, s.marimba(57, 0.5, 0.3), 2.17, 0.35)
    return x


def firework(r):
    """Far away over the valley: a soft thump, and gold crackling as it falls."""
    v = r.uniform(0.88, 1.12)
    x = layers_at(2.6, (0, thud(r, 170 * v, 0.07), 0.5), (0, burst(r, 380, 1700 * v, 0.09), 1.4))
    for _ in range(110):
        at = 0.22 + min(r.exponential(0.45), 1.8)
        put(x, burst(r, 1600, 6500, 0.004, 0.04), at, r.uniform(0.05, 0.5) * np.exp(-at / 0.9))
    return tune(2.6, [(0, band(x, hi=5200), 1.0)], 2.6, 0.45)


def layers_at(dur, *parts):
    out = np.zeros(int(dur * SR))
    for at, x, gain in parts:
        put(out, x, at, gain)
    return out


_add("music_opening", opening, -3)
_add("quake", quake, -5)
_add("bowl_breaks", bowl_breaks, -5)
_add("spark_rises", spark_rises, -10)
_add("lantern_out", lambda: lantern_out(s.rng("lantern out")), -14)
_add("scroll_unrolls", lambda: scroll_unrolls(s.rng("scroll")), -11)
for _i in (1, 2, 3):
    _add(f"firework_{_i}", lambda i=_i: firework(s.rng(f"firework{i}")), -15)
