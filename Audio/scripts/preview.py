"""Mixes tours of the game's sound, for listening only.

out/preview.m4a visits every place with its music, its ambience and some effects.
out/preview_ambience.m4a plays the ambient loops alone, much louder than in the game.
"""
import subprocess

import numpy as np

import ambience
from build import MARGIN, OUT, decode, write_wav
from synth import SR, rng

STAGE = 28  # seconds in each place
# Name of the place, second of the music to start from, rock, and effects to play.
SCENES = [
    ("village", 0, None, ["menu_tap", "coins", "repair"]),
    ("layer1_cedar_roots", 30, "clay", ["collected_copper", "collected_gold", "boulder_loosened", "boulder_landed"]),
    ("layer2_fire_and_ice", 60, "stone", ["collected_silver", "steam", "lamp_out", "cat_purr_loop"]),
    ("layer3_rose_city", 88, "hardrock", ["collected_amethyst", "too_hard_1", "hurt", "collected_gold"]),
    ("layer4_red_earth", 52, "hardrock", ["collected_amethyst", "collected_gold", "jumped_1", "landed_hard"]),
    ("layer5_edge_of_the_sea", 52, "stone", ["collected_silver", "found_stamp", "jumped_2", "landed_soft"]),
    ("seam", 54, None, ["reached_seam", "collected_gold", "collected_gold"]),
]


def load(name):
    return decode(OUT / "wav" / f"{name}.wav")


def loop(name, start, n):
    x = load(name)
    return np.take(x[:, MARGIN:-MARGIN], np.arange(start * SR, start * SR + n), axis=1, mode="wrap")


def tour(pieces, stage, overlap=3):
    """Plays stereo pieces one after another, each fading into the next."""
    fade = overlap * SR
    out = np.zeros((2, len(pieces) * stage * SR + fade))
    ramp = np.sin(np.linspace(0, np.pi / 2, fade))
    for i, x in enumerate(pieces):
        x[:, :fade] *= ramp
        x[:, -fade:] *= ramp[::-1]
        out[:, i * stage * SR:][:, :x.shape[1]] += x
    return out * min(1, 0.85 / np.abs(out).max())


def scene(place, start, material, extras):
    r = rng(f"preview{place}")
    n = (STAGE + 3) * SR
    out = loop(f"music_{place}", start, n) + loop(f"ambient_{place}", 0, n)
    at = 5.0
    for k, extra in enumerate(extras):
        hits = [f"hit_{material}_{j % 3 + 1}" for j in range(3)] + [f"broke_{material}_{k % 3 + 1}"] if material else []
        for j, name in enumerate(hits + [extra]):
            i = int((at + 0.2 * min(j, 3) + (0.75 if name == "boulder_landed" else 0)) * SR)
            x = load(name)[:, :n - i]
            out[:, i:i + x.shape[1]] += x * r.uniform(0.9, 1)
        at += 5.5
    return out


def save(name, x):
    wav = OUT / f"{name}.wav"
    write_wav(wav, x)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "aac", "-b:a", "192k",
                    "-movflags", "+faststart", OUT / f"{name}.m4a"], check=True)
    wav.unlink()


if __name__ == "__main__":
    save("preview", tour([scene(*s) for s in SCENES], STAGE))
    save("preview_ambience", tour([loop(name, 0, 15 * SR) * 4 for name in ambience.PLACES], 12))
