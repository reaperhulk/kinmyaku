"""Style 4: painted storybook, in thick opaque paint like a picture-book or film background.

No outlines. Rock is built from planes that turn toward or away from the lamp, with cool shadows,
warm light and visible brush strokes. Usage: storybook.py OUT.png
"""
from kit import *
S = load(); solid, sd, mat, back = S['solid'], S['sd'], S['mat'], S['back']
EARTH = [('5a3c34', '8c6248'), ('8e4230', 'd07a48'), ('4a6a72', '9ab0a0'), ('4c3f82', '8f78bc')]; WALL = [('3c4a4c', '7a7a62'), ('343f5c', '68708a')]
P = pal('''wood:9a6a42 wood2:4a322e steel:c4ced0 straw:d4a860 trousers:50506a trousers2:3a394e boot:8a5034 boot2:5e3628 coat:2c6a8c trim:f2e2c4 collar:f2e2c4 sash:d04a34
skin:f8d4b0 skin2:d8a480 blush:ee9c84 white:fdf6e8 hair:241c34 lip:c04a40 streak:8c48c4 streak2:c890ea glow_paper:ffb448 glow_core:ffe8a0 rib:cc7c34 dark:26222e
seal:54382e cream:f4e4ca cream2:d4bc9a ear:a0685c glow_eye:64ccf4 nose:c4847a tile:34507a tile2:5478a2 wall:e4cfa8 stone:88868c noren:2a5a8e leaf:4a7a4a leaf2:7aa256 pine:22484c pine2:36665e root:8a5c3c
cu1:f8b48a cu2:cf7446 cu3:8a4030 ag1:f4f6f2 ag2:b0c2cc ag3:6c80a0 au1:ffe894 au2:f0b43a au3:b4701e am1:dab6f6 am2:9a60d6 am3:5c36a4 gold:f6b83c gold1:fff0b4 fuji:6c7ab0 snow:fbeee4 hill:4c6690''')
lamp = soft(S['light'][[0, 1, 2, 4]].sum(0), 8); crystal = S['light'][3]
wsum = sum(S['light'][i] for i in range(5)) + 1e-4; tx = sum(S['light'][i] * (X(l[0]) - px) for i, l in enumerate(LAMPS)) / wsum; ty = sum(S['light'][i] * (Y(l[1]) - py) for i, l in enumerate(LAMPS)) / wsum; n = np.hypot(tx, ty) + T * .5; tx, ty = tx / n, ty / n
def light(face): return np.array([.10, .15, .30], f) + (np.clip(lamp * (.42 + 1.05 * face), 0, 1.5) ** .85)[..., None] * np.array([1.45, 1.02, .55], f) + (crystal * (.5 + face))[..., None] * np.array([.75, .42, 1.35], f)
def planes(seed, size, ax=1., ay=1., warp=14):
    """Which way each painted plane faces, as a slope, and the gap between planes."""
    d1, d2, i, dx, dy = voronoi(seed, T * size, ax, ay, warp, 40); r = np.random.default_rng(seed); k = i.max() + 1; return r.uniform(-1, 1, k)[i] + dx / (T * size) * 1.1, r.uniform(-1, 1, k)[i] + dy / (T * size) * 1.1, r.random(k)[i], d2 - d1
def rock():
    out = np.zeros((H, W, 3), f); face = np.zeros((H, W), f)
    for n, (seed, size, ax, ay) in enumerate(((800, .20, 1, 1.4), (810, .55, .55, 1.9), (820, .62, 1, 1.25), (830, .48, 1.2, 1))):
        a, b, t, e = planes(seed, size, ax, ay); a2, b2, t2, _ = planes(seed + 5, size * .42, ax, ay); nx, ny = a * .7 + a2 * .4, b * .7 + b2 * .4; q = np.clip(.42 + .55 * (nx * tx + ny * ty) - .10 * ny, 0, 1.2) * (.45 + .55 * smooth(e, 0, 9)); w = mat == n
        c = mix(np.zeros((H, W, 3), f) + rgb(EARTH[n][0]), rgb(EARTH[n][1]), np.clip(t * .55 + t2 * .45, 0, 1)); out[w] = c[w]; face[w] = q[w]
    rim = np.exp(-np.maximum(sd, 0) / .07); gy, gx = np.gradient(soft(sd, 5)); s = np.hypot(gx, gy) + 1e-6; face += rim * np.clip(-(gx * tx + gy * ty) / s, -.3, 1) * .75; return out * light(face)
def cave():
    a, b, t, e = planes(840, .95, .8, 1.3, 26); a2, b2, t2, _ = planes(845, .36); q = np.clip(.30 + .30 * ((a + .6 * a2) * tx + (b + .6 * b2) * ty), 0, 1) * (.75 + .25 * smooth(e, 0, 12)); c = np.where((back == 1)[..., None], *[mix(np.zeros((H, W, 3), f) + rgb(w[0]), rgb(w[1]), t * .5 + t2 * .5) for w in WALL]); return c * light(q) * (1 - .55 * np.exp(sd / .16) * (sd < 0))[..., None]
def strokes(im, length, wide, seed, amount=.85, jitter=.045):
    """Repaint an image as short flat strokes that follow a slow flow, each one colour with bristle marks."""
    flow = np.floor((fbm(seed, 210) * 1.2 + 2) % 4).astype(int); out = np.zeros_like(im)
    for k in range(4):
        w = flow == k; a = np.pi * k / 4 + .2; c, s = np.cos(a), np.sin(a); u, v = px * c + py * s, -px * s + py * c; r = np.random.default_rng(seed + k); lo, hi = np.array([u.min(), v.min()]) - 90, np.array([u.max(), v.max()]) + 90; p = lo + r.random((int(np.prod(hi - lo) / (length * wide)), 2)) * (hi - lo)
        _, i = cKDTree(p / [length, wide]).query(np.stack([u[w] / length, v[w] / wide], -1), workers=-1); q = p[i]; sx, sy = q[:, 0] * c - q[:, 1] * s, q[:, 0] * s + q[:, 1] * c
        col = im[np.clip(sy, 0, H - 1).astype(int), np.clip(sx, 0, W - 1).astype(int)]; bristle = np.sin((v[w] + 3 * np.sin(u[w] / 37)) * 1.9 + i) * .030 + r.normal(0, jitter, len(p))[i]; out[w] = col * (1 + bristle)[:, None]
    return mix(im, out, amount)
def put(im, art, lm=None, mask=1., grade=None, tex=.07):
    c, a, k, g = layer(art, P, 2.2); a = a * mask; b = 1 + tex * noise(870, 5, 3, 1) + tex * .6 * noise(871, 16); c = c * b[..., None] * (1 - .34 * k)[..., None]
    if lm is not None: c = c * mix(lm, np.ones(3, f) * 1.05, np.clip(g / np.maximum(a, .01), 0, 1))
    return mix(im, c if grade is None else grade(c), a)
# ---- sky
t = (wy - Y0) / -Y0; im = grad(t + .03 * fbm(880, 140, 2.6, 1), [(0, '17204e'), (.3, '3c4a8a'), (.55, '8a6ea2'), (.78, 'e49a86'), (1, 'ffcf94')]); m = np.hypot(px - X(MOON[0]), py - Y(MOON[1])); R = MOON[2] * T
for i, y in enumerate((-4.2, -3.2, -2.35, -1.5)): q = fbm(885 + i, 120, 3.2, .8); a = smooth(q, .0, 1.2) * np.exp(-((wy - y) / .34) ** 2); im = mix(im, rgb(['5a5c9c', 'b58ab0', 'f0b098', 'ffd8a8'][i]), a * .85)
im += np.exp(-np.maximum(m - R, 0) / (R * .9))[..., None] * np.array([.30, .24, .18]); im = strokes(im, 80, 26, 890, .75, .018); im = mix(im, rgb('fff4d6') * (1 + .03 * noise(872, 14))[..., None], near(m, R))
haze = lambda c0, lo, hi, q: (lambda c: mix(c, rgb(c0), smooth(wy + .05 * fbm(895, 60), lo, hi) * q))
q = put(im, fuji(), grade=haze('eba596', -3.0, -1.2, .85)); q = put(q, hills(), grade=haze('d9a4a0', -1.7, -.3, .8)); q = mix(q, strokes(q, 30, 11, 900, .8, .03), .45); im = put(q, trees(), grade=haze('8a8a98', -1.3, .3, .5), tex=.12)
# ---- underground, painted wall and rock separately so edges stay clean
a = np.clip(G(solid.astype(f), 1.) * 2 - .5, 0, 1); u = mix(strokes(cave(), 38, 21, 910, .8, .03), strokes(rock(), 24, 14, 920, .78, .03), a)
vc, va, _, _ = layer(vein(), P, 0); va *= solid; u = u + soft(va, 34)[..., None] * np.array([.62, .30, .06]) + soft(va, 9)[..., None] * np.array([.20, .10, .0]); u = mix(u, vc * (1.0 + .10 * noise(930, 5) + .14 * noise(931, 11))[..., None], va)
lm = light(np.full((H, W), .62, f)); u = u * (1 - .4 * soft(shift(layer(ores(), P, 0)[1], 3, 7), 7))[..., None]; u = put(u, ores(), np.clip(mix(lm, np.ones(3, f), .22), 0, 1.15)); u = put(u, roots(), np.clip(lm, 0, 1.1), tex=.12)
dusk = np.exp(-np.clip(wy, 0, 9) * 1.4)[..., None]; u += dusk * np.array([.10, .07, .10]); im = np.where((wy > 0)[..., None], u, im); im = put(im, village(), tex=.09)
wg = soft(layer(village(), P, 0)[3], 40); im += wg[..., None] * np.array([.30, .15, .03]) * (wy < .5)[..., None]
glow = sum(k * np.exp(-np.hypot(px - X(x), py - Y(y)) / (T * s)) for x, y, k, s in ((9.35, 5.35, .55, .6), (14.1, 9.85, .5, .5), (HX + .69, HY - .94, .6, .5))); im += glow[..., None] * np.array([.62, .34, .08])
im = put(im, lanterns(), np.clip(lm, 0, 1.1)); im = put(im, people(), np.clip(mix(lm, np.ones(3, f), .30), 0, 1.12), tex=.04); im *= (1 + .018 * noise(940, 1.3))[..., None]; finish(rolloff(im * 1.05), sys.argv[1])
