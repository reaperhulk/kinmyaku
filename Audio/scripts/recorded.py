"""Real recordings, cut and pitched to become layers of our own effects.

All of them are public domain (CC0 1.0). Audio/recordings/README.md says who made each and where it comes from.
"""
import subprocess
from functools import lru_cache
from pathlib import Path

import numpy as np
from scipy.signal import fftconvolve

import synth as s
from synth import SR, band

FOLDER = Path(__file__).resolve().parent.parent / "recordings"
FILES = {f.stem: f for f in FOLDER.glob("*/*") if f.suffix in (".mp3", ".ogg")}


@lru_cache(None)
def rec(name):
    """One recording from the moment it starts, with a peak of 1."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", FILES[name], "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = band(np.frombuffer(raw, "<f4").astype(float), 35)
    x /= np.abs(x).max()
    start = max(0, np.argmax(np.abs(x) > 0.04) - 24)
    return s.fade(x[start:], 0.0003, 0.01)


def family(start):
    """Every take of one thing."""
    found = sorted(n for n in FILES if n.startswith(start))
    assert found, start
    return found


def pitched(x, ratio):
    """Played faster or slower. Slower is also bigger and heavier."""
    at = np.arange(0, len(x) - 1, ratio)
    return np.interp(at, np.arange(len(x)), band(x, hi=0.45 * SR / ratio) if ratio > 1.05 else x)


def take(r, start, ratio=1.0, lo=None, hi=None, decay=None, spread=0.05):
    """One of the takes of a thing, never at quite the same pitch. `decay` shortens it."""
    names = family(start)
    x = pitched(rec(names[r.integers(len(names))]), ratio * r.uniform(1 - spread, 1 + spread))
    if lo or hi:
        x = band(x, lo, hi)
    if decay:
        # Some feet roll slowly onto the ground. A blow must be there at once.
        level = np.convolve(np.abs(x), np.ones(240) / 240, "same")
        x = x[max(0, int(np.argmax(level > 0.5 * level.max())) - 360):]
        x = x * np.exp(-np.maximum(np.arange(len(x)) / SR - 0.004, 0) / decay)
        x = x[:int(decay * 7 * SR)]
    return s.fade(x / np.abs(x).max(), 0.0003, min(0.02, len(x) / SR / 4))


@lru_cache(None)
def grains(start, size):
    """Every clear little knock in the takes of a thing, cut out one by one."""
    out = []
    n = int(size * SR)
    for name in family(start):
        x = rec(name)
        level = np.convolve(np.abs(x), np.ones(96) / 96, "same")
        for _ in range(14):
            i = int(level.argmax())
            if level[i] < 0.02:
                break
            a = max(0, i - 60)
            g = x[a:a + n]
            if len(g) > n // 2:
                out.append(s.fade(g / np.abs(g).max(), 0.0004, size * 0.6))
            level[max(0, i - n):i + n] = 0
    return out


def debris(r, dur, count, start, low=0.7, high=1.4, size=0.03, first=0.01, lo=None, hi=None, bounce=0.5):
    """Loose pieces coming down. Big ones are low, loud and early. Many of them bounce, each time sooner and softer."""
    out = np.zeros(int((dur + 0.12) * SR))
    pool = grains(start, size)
    for _ in range(count):
        at = first + min(r.exponential(0.3 * dur), dur * 0.9)
        small = r.random()
        g = pitched(pool[r.integers(len(pool))], low * (high / low) ** small)
        gain = r.uniform(0.35, 1) * (1 - 0.6 * small) * np.exp(-at / dur * 3)
        gap = r.uniform(0.035, 0.085)
        while at < dur and gain > 0.02:
            i = int(at * SR)
            n = min(len(g), len(out) - i)
            out[i:i + n] += gain * g[:n]
            if r.random() > bounce:
                break
            at, gap, gain = at + gap, gap * 0.62, gain * 0.5
    if lo or hi:
        out = band(out, lo, hi)
    return s.fade(out / max(np.abs(out).max(), 1e-9), 0.0004, 0.05)


def glue(x, drive=1.6, low=60):
    """Presses the layers into one blow, as tape would, and takes off the rumble that no phone can play."""
    x = band(x, low)
    x = x / np.abs(x).max()
    return np.tanh(x * drive) / np.tanh(drive)


def loudest(x, window=0.05):
    """The loudest moment as the ear would weigh it, in dB. Quiet lows count for little."""
    y = band(x, 250) + 0.4 * band(x, hi=250)
    return 10 * np.log10(fftconvolve(y ** 2, np.ones(int(window * SR)) / int(window * SR)).max() + 1e-12)
