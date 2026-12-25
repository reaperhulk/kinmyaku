"""Small helpers the style scripts share."""
import sys
from scene import *
def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], f)
def pal(text): return dict((k, '#' + v) for k, v in (p.split(':') for p in text.split()))
def mix(a, b, m): m = m[..., None] if np.ndim(m) == 2 and np.ndim(a) != 2 else m; return a * (1 - m) + b * m
def grad(t, stops):
    p = [s[0] for s in stops]; c = np.array([rgb(s[1]) for s in stops]); return np.stack([np.interp(t, p, c[:, k]) for k in range(3)], -1).astype(f)
def shift(a, dx, dy):
    pad = [(max(dy, 0), max(-dy, 0)), (max(dx, 0), max(-dx, 0))] + [(0, 0)] * (a.ndim - 2); b = np.pad(a, pad, mode='edge'); y, x = max(-dy, 0), max(-dx, 0); return b[y:y + H, x:x + W]
def near(d, w): return np.clip(w - d + .5, 0, 1)
def soft(a, s):
    q = max(1, int(s / 3)); return G(a, s) if q == 1 else map_coordinates(G(a[::q, ::q], s / q), [py / q, px / q], order=1, mode='nearest')
def layer(art, palette, weight=3.2):
    c = raster(art, (W, H), palette); return c[..., :3], c[..., 3], raster(art, (W, H), palette, 'key', weight) if weight else None, raster(art, (W, H), palette, 'glow')
def rolloff(im, k=.80): return np.where(im > k, k + (1 - k) * np.tanh((im - k) / (1 - k)), im)      # keep bright areas from clipping
def finish(im, path): Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype('u1')).save(path)
MOON = (12.75, -4.25, .47)
