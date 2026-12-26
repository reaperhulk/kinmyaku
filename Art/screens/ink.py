"""Printing tools for the screens: noise, rock, gold and paper at any size, in the look set by Art/styles/STYLE.md."""
import math, random, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt as EDT, gaussian_filter as G, zoom
from scipy.spatial import cKDTree
ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / 'Art/styles'), str(ROOT / 'Art/world')]
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont
from parts import Art, PAL, curve, raster, taper
f = np.float32
def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], f)
PAPER, INK, INK_DARK, GOLD, SEAL = rgb('ead9b0'), rgb('14284a'), rgb('41658a'), rgb('d8a640'), rgb('b8492f')
SOIL = ['1b3354', '3a5672', 'a5875c', 'cfb27c']; CLAY = ['18305a', '355880', 'b06a48', 'd89a68']
STONE = ['1c3c5e', '44708c', '8fa9a6', 'cdcba8']; HARD = ['1e2f5c', '46578a', '7d82a6', 'b9b0bc']
CAVE = ['11223f', '294a70', '8ba5a4', 'dfca98']
STEPS = (.055, .19, .46)

def smooth(a, lo, hi): t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, m): m = m[..., None] if np.ndim(m) == 2 else m; return a * (1 - m) + b * m
def near(d, w): return np.clip(w - d + .5, 0, 1)
def blur(a, s): q = max(1, int(s / 4)); return G(a, s) if q == 1 else zoom(G(a[::q, ::q], s / q), q, order=1)[:a.shape[0], :a.shape[1]] if a.shape[0] % q == a.shape[1] % q == 0 else np.asarray(Image.fromarray(G(a[::q, ::q], s / q).astype(f)).resize(a.shape[::-1], 2))

class Sheet:
    """A sheet of `w` by `h` pixels to print on. `t` is the size of one tile in pixels; every texture follows it."""
    def __init__(self, w, h, t=168): self.w, self.h, self.t = w, h, t; self.y, self.x = np.mgrid[0:h, 0:w].astype(f)
    def noise(self, seed, s, ax=1., ay=1.):
        q = max(1, int(min(s * ax, s * ay) / 3)); sh = (self.h // q + 3, self.w // q + 3)
        a = G(np.random.default_rng(seed).standard_normal(sh).astype(f), (s * ay / q, s * ax / q)); a /= a.std()
        return np.asarray(Image.fromarray(a).resize((sh[1] * q, sh[0] * q), 2))[:self.h, :self.w] if q > 1 else a[:self.h, :self.w]
    def fbm(self, seed, s, ax=1., ay=1., o=4): return sum(self.noise(seed + i, max(s / 2 ** i, 1), ax, ay) * .5 ** i for i in range(o)) / 1.4
    @property
    def grain(self):
        if not hasattr(self, '_g'): self._g = np.sin((self.y + .2 * self.t * self.fbm(301, 1.1 * self.t, 2.4, 1) + 4 * self.noise(305, 14, 6, 1)) / 5.5)
        return self._g
    def steps(self, L, k=1.): L = L + .020 * self.fbm(330, .25 * self.t) * smooth(L, 0, .2) + .003 * self.grain; return [smooth(L * k, s - .006, s + .006) for s in STEPS]
    def ink(self, names, b):
        out = np.zeros((self.h, self.w, 3), f) + rgb(names[0])
        for n, m in zip(names[1:], b): out = mix(out, rgb(n), m)
        return out
    def slabs(self, seed, size):
        """The sheet broken into slanting blocks: each block's number, the distance to its nearest edge, and the way across it from its middle."""
        T = self.t * size; r = np.random.default_rng(seed); g = np.argwhere(np.ones((int(self.h / T) + 4, int(self.w / T / 1.5) + 4))) - 1.5
        p = np.stack([(g[:, 1] + .25 * (g[:, 0] % 2)) * 1.5, g[:, 0] * 1.], -1) + r.uniform(-.34, .34, (len(g), 2)); u = self.x / T + .05 * self.fbm(seed + 1, self.t * .5, o=2); v = self.y / T + .05 * self.fbm(seed + 2, self.t * .5, o=2)
        d, i = cKDTree(p * [.72, 1]).query(np.stack([(u + v * .22) * .72, v], -1), k=2, workers=-1); return i[..., 0], ((d[..., 1] - d[..., 0]) * T / 1.6).astype(f), (u - p[i[..., 0], 0]).astype(f) * T
    def strata(self, L, inks=CLAY, seed=410, amp=.62, row=.235):
        """Rock in flat beds, broken into slabs that have slipped and tipped, as in Art/world/ground.py. Curling crests would look like the sea."""
        T = self.t; r = np.random.default_rng(seed); block, edge, across = self.slabs(seed, 1.5); n = block.max() + 1; slip, tip = r.uniform(-.4, .4, n).astype(f)[block], r.uniform(-.24, .24, n).astype(f)[block]
        g = (self.y + T * amp * .6 * slip + tip * across + T * .05 * self.fbm(seed + 5, T * .8, 2, .8, 2)) / (T * row); v = g % 1; gap = self.noise(seed + 10, T * .42, 2.2, .35)
        a, b, c = self.steps(L), self.steps(L, .52), self.steps(L * 1.7 + .01); aa = lambda m: G(m.astype(f), .8)
        o = mix(mix(self.ink(inks, a), self.ink(inks, b), aa((v < .26 + .10 * gap) & (gap > -.6))), self.ink(inks, c), aa((v > .80) & (gap > .5)))
        k = np.maximum(near(np.minimum(v, 1 - v) * T * row, (2.7 * smooth(gap, -.9, .9) + .4) * T / 140) * (gap > -1.), near(edge, (.7 + 1.5 * smooth(gap, -1.2, 1.2)) * T / 140))
        o = np.pad(o, ((1, 0), (2, 0), (0, 0)), 'edge')[:-1, :-2]; line = mix(np.zeros_like(o) + INK_DARK, INK, a[0]); return mix(o, line, k * (.60 + .32 * a[0]))
    def lip(self, sd, L, seed=47):
        """Foam along a cut edge. `sd` is the distance into the rock in pixels. Returns colour, cover and line."""
        T = self.t; k = T / 140; B = self.steps(L); c = np.argwhere(np.abs(sd - 3) < 1.2); r = np.random.default_rng(seed); c = c[r.permutation(len(c))]; n = int(15 * k); c = c[np.unique(c // n, axis=0, return_index=True)[1]]; R = r.uniform(5, 15, len(c)) * k
        band = (sd > -.02 * T) & (sd < .25 * T); d, i = cKDTree(c).query(np.argwhere(band), k=6); lobe = np.full((self.h, self.w), -9, f); lobe[band] = (R[i] - d).max(1); lobe = np.maximum(lobe, 6 * k - sd)
        rock = np.clip(sd + .5, 0, 1); return mix(np.zeros((self.h, self.w, 3), f) + rgb('9fb8b2'), PAPER, B[2]), np.clip(lobe + .5, 0, 1) * rock * B[1], near(np.abs(lobe), 1.5 * k) * rock * B[1]
    def draw(self, art, weight=2.6, pal=PAL, ox=2, oy=1):
        """A drawing as premultiplied colour, cover and glow, with the colour printed slightly off the line."""
        s = (self.w, self.h); c = raster(art, s, pal); k = raster(art, s, pal, 'key', weight); g = raster(art, s, pal, 'glow')
        m = lambda a: np.pad(a, ((oy, 0), (ox, 0)) + ((0, 0),) * (a.ndim - 2), 'edge')[:-oy, :-ox]; c, g = m(c), m(g); a = c[..., 3]; k = k * .95
        return mix(c[..., :3] * a[..., None], INK, k), a + k * (1 - a), g
    def wear(self, im, k=1., clean=0):
        worn = smooth(self.fbm(500, self.t * 1.1), -.5, 1.4); mottle = smooth(self.noise(501, 1.1) + .7 * self.grain + 1.3 * worn, 1.0, 3.2) * (.10 + .26 * worn); rub = smooth(self.noise(503, 2.2, 5, 1) + 1.3 * worn, 2.3, 3.0) * .42
        im = mix(im, mix(im, PAPER * .92, .8), np.clip(mottle + rub, 0, .7) * k * (1 - clean) * (.22 + .78 * np.clip(im.mean(-1), 0, 1) ** .6)); return im * (1 + k * (.030 * self.grain * (1 - clean) + .028 * (self.noise(310, 1.3) + self.noise(311, 2.2, 7)) * .5))[..., None]

def over(im, c, a): return im * (1 - a[..., None]) + c
def save(path, colour, alpha=None, quality=None, premultiplied=False):
    """Writes straight alpha PNG, or JPEG when `quality` is given."""
    q = lambda v: (np.clip(v, 0, 1) * 255 + .5).astype('u1'); path = Path(path); path.parent.mkdir(parents=True, exist_ok=True)
    if alpha is None: Image.fromarray(q(colour)).save(path, **(dict(quality=quality, subsampling=0) if quality else {})); return
    if premultiplied: colour = colour / np.maximum(alpha, 1e-4)[..., None]
    Image.fromarray(np.dstack([q(colour), q(alpha)])).save(path)

_fonts = {}
def glyphs(text, font, size, x=0, y=0, gap=0):
    """The outline of some text as one path, starting at x with its baseline at y, and its width."""
    if font not in _fonts: t = TTFont(font); _fonts[font] = t, t.getGlyphSet(), t.getBestCmap()
    t, gs, cmap = _fonts[font]; s = size / t['head'].unitsPerEm; from fontTools.pens.transformPen import TransformPen; pen = SVGPathPen(gs, lambda v: f'{v:.2f}'); at = x
    for ch in text: n = cmap[ord(ch)]; gs[n].draw(TransformPen(pen, (s, 0, 0, -s, at, y))); at += gs[n].width * s + gap
    return pen.getCommands(), at - x - gap
