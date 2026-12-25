"""Makes Assets/World/noise.png, the tiling noise that bends edges, moves light cuts and wears the print.

Red and green: smooth. Blue: smooth with finer detail. Alpha: grains a few pixels wide.
"""
from pathlib import Path
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(7)
f = np.hypot(np.fft.fftfreq(N)[:, None], np.fft.fftfreq(N)[None]) * N

def band(low, high, slope=0.):
    """Noise that tiles, holding only waves between two sizes, spread evenly from 0 to 1."""
    wave = np.fft.fft2(rng.normal(size=(N, N))) * ((f >= low) & (f <= high)) * np.where(f > 0, f, 1) ** -slope
    v = np.fft.ifft2(wave).real
    v = v / v.std() / 5 + .5
    return (v.clip(0, 1) * 255).astype(np.uint8)

out = np.dstack([band(2, 9, .5), band(2, 9, .5), band(2, 60, 1.6), band(50, 150)])
Image.fromarray(out).save(Path(__file__).resolve().parents[2] / "Assets/World/noise.png")
