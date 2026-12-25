"""Mixes a short tour of the game's sound into Audio/out/preview.m4a, for listening only."""
import subprocess

import numpy as np

from build import MARGIN, OUT, decode, write_wav
from synth import SR, rng

STAGE = 30  # seconds in each place
SCENES = [
    ("music_village", "soil", ["menu_tap", "coins", "repair"]),
    ("music_layer1_cedar_roots", "clay", ["collected_copper", "collected_gold", "boulder_loosened", "boulder_landed"]),
    ("music_layer2_fire_and_ice", "stone", ["collected_silver", "steam", "lamp_out", "cat_purr_loop"]),
    ("music_layer3_rose_city", "hardrock", ["collected_amethyst", "too_hard_1", "hurt", "collected_gold"]),
]


def main():
    n = STAGE * len(SCENES) * SR
    t = np.arange(n) / SR
    out = np.zeros((2, n))
    r = rng("preview")
    load = lambda name: decode(OUT / "wav" / f"{name}.wav")
    for i, (theme, material, extras) in enumerate(SCENES):
        up = np.clip((t - i * STAGE) / 3 + 0.5, 0, 1) if i else 1
        down = np.clip(((i + 1) * STAGE - t) / 3 + 0.5, 0, 1) if i + 1 < len(SCENES) else 1
        level = np.sin(np.pi / 2 * up * down) * (0.35 + 0.65 * (down if i == 0 else 1))
        out += load(theme)[:, MARGIN:MARGIN + n] * level
        at = i * STAGE + 5.0
        for k, extra in enumerate(extras):
            hits = [] if i == 0 else [f"hit_{material}_{j % 3 + 1}" for j in range(3)] + [f"broke_{material}_{k % 3 + 1}"]
            for j, name in enumerate(hits + [extra]):
                x = load(name)
                start = int((at + 0.2 * min(j, 3) + (0.75 if name == "boulder_landed" else 0)) * SR)
                x = x[:, :n - start]
                out[:, start:start + x.shape[1]] += x * r.uniform(0.9, 1)
            at += 5.5
    out *= np.clip((STAGE * len(SCENES) - t) / 2, 0, 1) * np.clip(t / 0.5, 0, 1)
    out *= min(1, 0.85 / np.abs(out).max())
    wav = OUT / "preview.wav"
    write_wav(wav, out)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "aac", "-b:a", "192k",
                    "-movflags", "+faststart", OUT / "preview.m4a"], check=True)
    wav.unlink()


if __name__ == "__main__":
    main()
