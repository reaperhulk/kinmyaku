"""What each kind of ground sounds like: under the pickaxe, when it breaks, and under a sandal.

A hit lasts at most 0.3 seconds, because it repeats five times a second. Every ground keeps the weight of the rock it
stands for, so that soft ground still sounds soft. GROUNDS says which picture in Assets/World/Ground uses which sound.
"""
import numpy as np

import synth as s
from effects import _add, bubbles, burst, chips, crumbs, layers, put, thud
from neighbours import creak
from synth import band, seconds


def ring(r, f, ratios, decays, dur, spread=0.02):
    """One struck piece, with each overtone weaker than the last."""
    return s.fade(s.modal(ratios, [1 / (1 + 0.7 * k) for k in range(len(ratios))], decays, f, dur, r, spread), 0.0006, min(0.06, dur / 3))


def crunch(r, dur, count, lo, hi):
    """Packed snow or ash giving way: grains that press together, thickest just after the start."""
    out = np.zeros(int((dur + 0.08) * s.SR))
    for _ in range(count):
        at = dur * r.beta(1.5, 3)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        put(out, burst(r, f * 0.75, f * 1.4, 0.004, 0.03), at, r.uniform(0.2, 1))
    return out


def tiles(r, dur, count, lo, hi, long=1.0):
    """Glazed pieces falling on each other."""
    out = np.zeros(int((dur + 0.25) * s.SR))
    for _ in range(count):
        at = min(0.01 + r.exponential(0.3 * dur), dur)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        put(out, ring(r, f, [1, 2.32, 4.25], np.array([0.13, 0.07, 0.04]) * long * r.uniform(0.6, 1.4), 0.22, 0.03), at,
            r.uniform(0.15, 0.8) * np.exp(-at / dur * 1.3))
    return out


def tear(r, dur, lo, hi, rate=55):
    """Roots and moss ripping: a rough row of small snaps."""
    t = seconds(dur)
    x = band(r.standard_normal(len(t)), lo, hi) * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.6 * np.exp(-t / dur * 1.5)
    return s.fade(x * np.clip(1 + 9 * band(r.standard_normal(len(t)), hi=rate), 0.1, 3), 0.002, dur * 0.4)


def crack(r, f, dur=0.3):
    """Ice splitting. High notes run ahead of low ones, so it arrives as a chirp."""
    t = seconds(dur)
    p = f * (1 + 4 * np.exp(-t / 0.012) + 0.4 * np.exp(-t / 0.08))
    return s.fade(np.sin(2 * np.pi * np.cumsum(p) / s.SR) * np.exp(-t / 0.05), 0.0006, 0.08)


HITS = {
    "snow": lambda r, v: [(thud(r, 140 * v, 0.022), 0.7), (crunch(r, 0.11, 60, 500, 3200), 0.9), (burst(r, 300, 1300, 0.018), 0.5)],
    "ice": lambda r, v: [(thud(r, 250 * v, 0.014), 0.6), (burst(r, 2000, 9000, 0.004), 0.9), (ring(r, 1900 * v, [1, 1.62, 2.71, 4.3], [0.18, 0.13, 0.08, 0.05], 0.24), 0.4),
                         (crack(r, 620 * v, 0.2), 0.3), (tiles(r, 0.06, 3, 3200, 6500, 0.6), 0.35)],
    "basalt": lambda r, v: [(thud(r, 205 * v, 0.02), 0.9), (burst(r, 700, 3800, 0.007), 1.0), (ring(r, 1280 * v, [1, 1.41, 2.24, 3.3], [0.10, 0.08, 0.05, 0.03], 0.2), 0.42),
                            (chips(r, 0.07, 4, 1300, 2900, 0.03), 0.35)],
    "ember": lambda r, v: [(thud(r, 190 * v, 0.022), 0.9), (burst(r, 900, 4500, 0.006), 0.9), (ring(r, 1050 * v, [1, 1.53, 2.6], [0.12, 0.08, 0.05], 0.2), 0.35),
                           (crunch(r, 0.16, 26, 2600, 7500), 0.65), (burst(r, 3000, 8500, 0.05), 0.35)],
    "sandstone": lambda r, v: [(thud(r, 185 * v, 0.024), 0.9), (burst(r, 500, 2400, 0.014), 1.0), (ring(r, 900 * v, [1, 1.6, 2.4], [0.05, 0.04, 0.03], 0.12), 0.3),
                               (crumbs(r, 0.10, 34, 1800, 6500, 0.004), 0.7)],
    "tile": lambda r, v: [(thud(r, 230 * v, 0.016), 0.7), (burst(r, 1400, 6000, 0.005), 0.9), (ring(r, 1650 * v, [1, 2.32, 4.25], [0.12, 0.07, 0.04], 0.2), 0.5),
                          (tiles(r, 0.07, 4, 2200, 4800, 0.7), 0.4)],
    "redearth": lambda r, v: [(thud(r, 160 * v, 0.03), 1.0), (burst(r, 260, 1100, 0.024), 1.1), (crumbs(r, 0.08, 14, 700, 3000, 0.008), 0.7)],
    "opal": lambda r, v: [(thud(r, 235 * v, 0.017), 0.8), (burst(r, 1000, 5500, 0.006), 1.0), (ring(r, 1480 * v, [1, 1.5, 2.25, 3.01], [0.13, 0.1, 0.07, 0.05], 0.22), 0.35),
                          (s.glass([98, 103, 105][r.integers(3)], 0.5, 0.2), 0.10)],
    "limestone": lambda r, v: [(thud(r, 215 * v, 0.02), 0.8), (burst(r, 600, 3200, 0.009), 1.0), (ring(r, 1150 * v, [1, 1.47, 2.2], [0.07, 0.05, 0.03], 0.14), 0.35),
                               (chips(r, 0.07, 5, 1400, 3400, 0.025), 0.4), (crumbs(r, 0.08, 10, 1500, 5000, 0.005), 0.4)],
    "moss": lambda r, v: [(thud(r, 145 * v, 0.03), 1.0), (burst(r, 260, 1000, 0.026), 0.8), (tear(r, 0.11, 900, 3600), 0.6)],
    "ash": lambda r, v: [(thud(r, 125 * v, 0.02), 0.6), (crunch(r, 0.10, 40, 900, 5200), 0.7), (burst(r, 500, 2600, 0.03), 0.6)],
    "gravel": lambda r, v: [(thud(r, 165 * v, 0.018), 0.6), (burst(r, 700, 3000, 0.008), 0.7), (chips(r, 0.13, 16, 1100, 3600, 0.022, 0.5), 0.7)],
    "brick": lambda r, v: [(thud(r, 175 * v, 0.028), 1.0), (burst(r, 380, 1700, 0.016), 1.0), (ring(r, 640 * v, [1, 1.7, 2.6], [0.06, 0.04, 0.03], 0.12), 0.45),
                           (crumbs(r, 0.09, 20, 1200, 4500, 0.005), 0.5)],
    "wood": lambda r, v: [(thud(r, 180 * v, 0.022), 0.8), (burst(r, 600, 2800, 0.007), 0.7), (ring(r, 520 * v, [1, 2.57, 4.9], [0.10, 0.06, 0.03], 0.16, 0.03), 0.8),
                          (tear(r, 0.08, 1200, 4200), 0.3)],
    "gold": lambda r, v: [(thud(r, 210 * v, 0.02), 0.8), (burst(r, 1100, 6000, 0.005), 0.9), (ring(r, 1175 * v, [1, 1.5, 2.0, 3.0, 4.1], [0.26, 0.2, 0.16, 0.1, 0.06], 0.28, 0.004), 0.38),
                          (tiles(r, 0.06, 3, 3000, 5600, 0.8), 0.25)],
}

BREAKS = {
    "snow": (0.55, lambda r, v: [(thud(r, 105 * v, 0.045), 0.9), (crunch(r, 0.32, 200, 400, 3600), 0.9), (burst(r, 220, 1400, 0.06), 0.9)]),
    "ice": (0.85, lambda r, v: [(thud(r, 130 * v, 0.045), 0.9), (burst(r, 900, 8000, 0.018), 1.2), (crack(r, 430 * v, 0.4), 0.55), (tiles(r, 0.55, 46, 2100, 6800), 0.55)]),
    "basalt": (0.72, lambda r, v: [(thud(r, 100 * v, 0.06), 1.1), (burst(r, 300, 3600, 0.03), 1.3), (chips(r, 0.5, 34, 800, 2700, 0.045), 0.7), (crumbs(r, 0.42, 36, 700, 3600, 0.007), 0.6)]),
    "ember": (0.95, lambda r, v: [(thud(r, 95 * v, 0.06), 1.1), (burst(r, 400, 4500, 0.03), 1.2), (chips(r, 0.45, 22, 900, 3200, 0.05), 0.5), (crunch(r, 0.8, 90, 2200, 8000), 0.7),
                                  (burst(r, 2600, 9000, 0.16), 0.55)]),
    "sandstone": (0.62, lambda r, v: [(thud(r, 112 * v, 0.05), 1.0), (burst(r, 350, 2600, 0.04), 1.2), (chips(r, 0.35, 16, 700, 2000, 0.025), 0.6), (crumbs(r, 0.45, 170, 1500, 7000, 0.004), 0.8)]),
    "tile": (0.8, lambda r, v: [(thud(r, 118 * v, 0.045), 0.9), (burst(r, 700, 6000, 0.02), 1.2), (tiles(r, 0.55, 48, 1400, 5000, 1.1), 0.6), (crumbs(r, 0.4, 40, 1500, 6000, 0.005), 0.4)]),
    "redearth": (0.55, lambda r, v: [(thud(r, 108 * v, 0.055), 1.1), (burst(r, 200, 1000, 0.055), 1.2), (crumbs(r, 0.38, 60, 450, 3000, 0.010), 1.0)]),
    "opal": (0.95, lambda r, v: [(thud(r, 112 * v, 0.05), 1.0), (burst(r, 500, 5500, 0.024), 1.2), (chips(r, 0.45, 26, 1300, 4600, 0.06), 0.5),
                                 (sum_at([(0.05 + 0.06 * k, s.glass(n, 0.6, 0.6), 0.5) for k, n in enumerate(r.permutation([91, 93, 98, 103]))], 0.9), 0.34)]),
    "limestone": (0.65, lambda r, v: [(thud(r, 120 * v, 0.05), 1.0), (burst(r, 380, 3400, 0.028), 1.2), (chips(r, 0.42, 30, 900, 3000, 0.035), 0.6), (crumbs(r, 0.42, 60, 1100, 5200, 0.006), 0.6)]),
    "moss": (0.55, lambda r, v: [(thud(r, 105 * v, 0.05), 1.0), (burst(r, 200, 900, 0.05), 1.0), (tear(r, 0.3, 700, 3800), 1.0), (crumbs(r, 0.34, 34, 600, 2600, 0.009), 0.7),
                                 (bubbles(r, 0.5, 6, 700, 1500, 0.08), 0.25)]),
    "ash": (0.6, lambda r, v: [(thud(r, 95 * v, 0.04), 0.7), (burst(r, 350, 2600, 0.09), 1.0), (crunch(r, 0.4, 150, 900, 6000), 0.7)]),
    "gravel": (0.7, lambda r, v: [(thud(r, 112 * v, 0.045), 0.8), (burst(r, 400, 3000, 0.03), 0.9), (chips(r, 0.55, 80, 800, 3600, 0.028, 0.45), 0.8), (crumbs(r, 0.5, 60, 800, 4000, 0.007), 0.6)]),
    "brick": (0.62, lambda r, v: [(thud(r, 108 * v, 0.055), 1.1), (burst(r, 300, 1900, 0.04), 1.2), (chips(r, 0.35, 14, 450, 1200, 0.03), 0.8), (crumbs(r, 0.42, 100, 1000, 5000, 0.006), 0.7)]),
    "wood": (0.7, lambda r, v: [(thud(r, 112 * v, 0.05), 1.0), (burst(r, 400, 3400, 0.02), 1.1), (ring(r, 330 * v, [1, 2.4, 4.6], [0.16, 0.09, 0.05], 0.25, 0.03), 0.9),
                                (tear(r, 0.35, 900, 4600), 0.9), (chips(r, 0.35, 12, 500, 1500, 0.03), 0.5)]),
    "gold": (1.2, lambda r, v: [(thud(r, 108 * v, 0.055), 1.0), (burst(r, 600, 6500, 0.02), 1.1), (ring(r, 587 * v, [1, 1.5, 2.0, 3.0, 4.0], [0.9, 0.7, 0.5, 0.3, 0.2], 1.1, 0.003), 0.4),
                                (tiles(r, 0.7, 40, 2300, 5800, 1.4), 0.45)]),
}


def sum_at(parts, dur):
    out = np.zeros(int(dur * s.SR))
    for at, x, gain in parts:
        put(out, x, at, gain)
    return out


HIT_LENGTH = {"ice": 0.26, "ember": 0.26, "opal": 0.26, "gold": 0.30}


def hit(kind, r):
    return layers(HIT_LENGTH.get(kind, 0.22), *HITS[kind](r, r.uniform(0.92, 1.08)))


def broke(kind, r):
    dur, parts = BREAKS[kind]
    return layers(dur, *parts(r, r.uniform(0.92, 1.08)))


# Footsteps: the heel, then the sole a moment later. A landing is both feet at once, and lower.

STEPS = {
    "snow": lambda r, v: [(0, thud(r, 130 * v, 0.012), 0.35), (0, crunch(r, 0.09, 50, 500, 2600), 0.9), (0.06, crunch(r, 0.07, 26, 700, 3400), 0.5)],
    "ice": lambda r, v: [(0, thud(r, 230 * v, 0.010), 0.6), (0, ring(r, 1500 * v, [1, 1.62, 2.7], [0.06, 0.04, 0.03], 0.08), 0.35), (0.03, burst(r, 2600, 8000, 0.012, 0.07), 0.3)],
    "rock": lambda r, v: [(0, thud(r, 210 * v, 0.010), 0.7), (0, burst(r, 700, 3200, 0.006), 0.8), (0.03, burst(r, 1500, 5000, 0.013, 0.07), 0.25)],
    "sand": lambda r, v: [(0, thud(r, 120 * v, 0.012), 0.35), (0, burst(r, 900, 4200, 0.022), 0.6), (0.02, crumbs(r, 0.09, 40, 2400, 8000, 0.003), 0.6)],
    "gravel": lambda r, v: [(0, thud(r, 160 * v, 0.010), 0.4), (0, chips(r, 0.10, 14, 1200, 3600, 0.016, 0.5), 0.9), (0.05, chips(r, 0.06, 6, 1500, 4000, 0.014, 0.5), 0.5)],
    "moss": lambda r, v: [(0, thud(r, 125 * v, 0.018), 0.8), (0, burst(r, 300, 1300, 0.018), 0.6), (0.02, tear(r, 0.08, 1200, 4200), 0.35)],
    "tile": lambda r, v: [(0, thud(r, 240 * v, 0.008), 0.6), (0, ring(r, 980 * v, [1, 2.32, 4.25], [0.05, 0.03, 0.02], 0.08), 0.6), (0.035, burst(r, 1800, 5500, 0.010, 0.06), 0.25)],
    "wood": lambda r, v: [(0, thud(r, 170 * v, 0.014), 0.8), (0, ring(r, 370 * v, [1, 2.57, 4.9], [0.08, 0.05, 0.03], 0.13, 0.03), 0.9), (0.03, burst(r, 900, 3600, 0.010, 0.06), 0.25)],
    "wet": lambda r, v: [(0, thud(r, 150 * v, 0.010), 0.5), (0, burst(r, 600, 4500, 0.020), 0.7), (0.02, bubbles(r, 0.16, 5, 800, 2200), 0.5)],
    "leaves": lambda r, v: [(0, thud(r, 145 * v, 0.010), 0.4), (0, crunch(r, 0.12, 34, 1500, 5600), 0.9), (0.05, tear(r, 0.08, 1500, 5000), 0.4)],
}


def step(kind, r):
    return sum_at(STEPS[kind](r, r.uniform(0.9, 1.1)), 0.2)


def landed(kind, r):
    x = np.zeros(int(0.42 * s.SR))
    put(x, thud(r, 105, 0.045), 0, 0.9)
    put(x, burst(r, 250, 1500, 0.025), 0, 0.5)
    for k in range(4):
        put(x, step(kind, r), 0.022 * k * r.uniform(0.7, 1.2), 0.95 - 0.15 * k)
    if kind == "moss":
        put(x, tear(r, 0.16, 900, 3600), 0.01, 0.9)
    if kind == "wood":
        put(x, creak(r, 0.2, 420, 40), 0.08, 0.25)
    return x


SOFT = {"snow": -12, "ash": -12, "moss": -11, "redearth": -11, "sandstone": -11}
for _k in HITS:
    for _i in (1, 2, 3):
        _add(f"hit_{_k}_{_i}", lambda k=_k, i=_i: hit(k, s.rng(f"hit {k} {i}")), SOFT.get(_k, -10))
        _add(f"broke_{_k}_{_i}", lambda k=_k, i=_i: broke(k, s.rng(f"broke {k} {i}")), SOFT.get(_k, -10) + 4)
for _k in STEPS:
    for _i in (1, 2, 3, 4):
        _add(f"step_{_k}_{_i}", lambda k=_k, i=_i: step(k, s.rng(f"step {k} {i}")), -22 if _k in ("snow", "sand", "leaves") else -20)
    _add(f"landed_{_k}", lambda k=_k: landed(k, s.rng(f"landed {k}")), -10)

# Every picture of ground: the sound of digging it, and of walking on it. No name for digging means that the material's
# own sound fits; no name for walking means plain packed earth, step_1 to step_4.
GROUNDS = {
    "soil": (None, None), "clay": (None, None), "stone": (None, "rock"), "hard": (None, "rock"),
    "gravel": ("gravel", "gravel"), "strata": (None, None), "mossbank": ("moss", "moss"), "drystone": ("limestone", "rock"),
    "snow": ("snow", "snow"), "ice": ("ice", "ice"), "frostroot": ("wood", "snow"), "basalt": ("basalt", "rock"),
    "ember": ("ember", "rock"), "meltstone": ("basalt", "rock"), "ash": ("ash", "snow"),
    "sand": ("sand", "sand"), "rose": ("sandstone", "rock"), "zellige": ("tile", "tile"), "mudbrick": ("brick", "rock"),
    "redearth": ("redearth", None), "redsand": ("sand", "sand"), "ochre": ("redearth", None), "opal": ("opal", "rock"),
    "quartz": ("opal", "rock"), "fossil": ("limestone", "rock"), "baobab": ("wood", "wood"),
    "limestone": ("limestone", "rock"), "coralrock": ("limestone", "gravel"), "causeway": ("basalt", "rock"),
    "tidemud": ("moss", "wet"), "mosaic": ("tile", "tile"), "seamrock": ("gold", "rock"), "goldreef": ("gold", "tile"),
}
