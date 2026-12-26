"""Things that ring, tear and crunch, for other sounds to be made of, and which ground sounds like what.

GROUNDS says which picture in Assets/World/Ground uses which sound. The sounds themselves are in impacts.py.
"""
import numpy as np

import synth as s
from effects import burst, put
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


def sum_at(parts, dur):
    out = np.zeros(int(dur * s.SR))
    for at, x, gain in parts:
        put(out, x, at, gain)
    return out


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
