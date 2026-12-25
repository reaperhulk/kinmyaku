"""Ground materials for every layer, in the Great Wave look. Usage: ground.py OUTDIR [NAME ...]

Each NAME.png is 1024 px, repeats on both axes and covers 6 by 6 game tiles.
  red    key line
  green  form: 0 shaded, 128 plain, 255 raised
  blue   second ink: pebbles, lava, gold, glaze
materials.json holds four inks for each (night, edge, lit, close) and the same for the second ink.
"glow" means the second ink gives off light and ignores the lamp.
"""
import json, sys, os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
P = 1024; TILES = 6; T = 128; N = T * TILES; U = N / P; f = np.float32; TAU = 2 * np.pi     # drawn in units of 1/128 tile; U is one pixel
yy, xx = np.mgrid[0:P, 0:P].astype(f) * U
def G(a, s): return gaussian_filter(a, np.array(s) / U, mode='wrap')
def noise(seed, s, ax=1., ay=1.): a = G(np.random.default_rng(seed).standard_normal((P, P)).astype(f), (s * ay, s * ax)); return (a - a.mean()) / a.std()
def fbm(seed, s, ax=1., ay=1., o=4): return sum(noise(seed + i, max(s / 2 ** i, 1), ax, ay) * .5 ** i for i in range(o)) / 1.4
def smooth(a, lo, hi): t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def near(d, w): return np.clip((w - d) / U + .5, 0, 1)
def aa(m): return G(m.astype(f), .7)
def cells(seed, spacing, ax=1., ay=1., warp=0., pts=None, ws=50):
    """Nearest two points on a wrapped plane: distances, point number, offset to it."""
    r = np.random.default_rng(seed); p = r.random((int(N * N / spacing ** 2), 2)) * N if pts is None else pts; n = len(p)
    if pts is None:                                               # push points apart so cells are even in size
        for _ in range(4):
            q = r.random((6000, 2)) * N; w = np.concatenate([p + [i * N, j * N] for i in (-1, 0, 1) for j in (-1, 0, 1)]); k = cKDTree(w * [ax, ay]).query(q * [ax, ay])[1]
            s = np.zeros((9 * n, 2)); c = np.bincount(k, minlength=9 * n)[:, None]; np.add.at(s, k, q); m = s / np.maximum(c, 1); d = np.where(c > 0, m - w, 0).reshape(9, n, 2); cc = c.reshape(9, n, 1); p = (p + (d * cc).sum(0) / np.maximum(cc.sum(0), 1) * .7) % N
    w = np.concatenate([p + [i * N, j * N] for i in (-1, 0, 1) for j in (-1, 0, 1)]); x, y = xx + warp * fbm(seed + 50, ws), yy + warp * fbm(seed + 60, ws)
    d, i = cKDTree(w * [ax, ay]).query(np.stack([x * ax, y * ay], -1), k=2, workers=-1); return d[..., 0].astype(f), d[..., 1].astype(f), i[..., 0] % n, x - w[i[..., 0], 0], y - w[i[..., 0], 1]
swell = .5 + .5 * np.clip(fbm(320, 40) * 1.1, -1, 1)
def heave(seed, amp, waves=2, lean=1): t = (xx / N * waves + lean * yy / N) + .5 * fbm(seed, T * 1.2, 1, 2.2); return T * amp * (1 - np.abs(np.sin(np.pi * t))) ** 1.4 + T * .18 * fbm(seed + 5, T, 1.5, 1.7)
def bands(seed, amp, rows, waves=2): g = (yy + heave(seed, amp, waves)) * rows / N; return g % 1, np.floor(g).astype(int) % rows
def out3(line, low, high, second=None): return np.clip(line, 0, 1), np.clip(.5 - .5 * aa(low) + .5 * aa(high) * (1 - aa(low)), 0, 1), np.zeros((P, P), f) if second is None else np.clip(second, 0, 1)
def rnd(seed, i, lo=0, hi=1): return np.random.default_rng(seed).uniform(lo, hi, i.max() + 1)[i]

# ---- layer 1
def soil():
    d, _, i, dx, dy = cells(400, T * .30, 1, 1.35, 6); r = rnd(1, i); R = T * (.045 + .075 * r) * (r > .52); u = np.abs(dy + dx * .3)
    return out3(np.maximum(near(abs(d - R), 1.4 * (R > 0)), near(u, 1.6 * (1 - np.abs(dx) / (T * .09))) * (r < .34)), (d < R) & (dy + dx * .4 > R * .15), d < 0, aa(d < R))
def clay():
    v, _ = bands(410, .62, 26); h = N / 26; gap = noise(420, T * .42, 2.2, .35)
    return out3(near(np.minimum(v, 1 - v) * h, 3 * smooth(gap, -.9, .9) + .4) * (gap > -1), (v < .30 + .1 * gap) & (gap > -.6), (v > .8) & (gap > .5))
def blocks(seed, size, ax, ay, turn):
    d1, d2, i, dx, dy = cells(seed, T * size, ax, ay, 8); e = d2 - d1; tilt = rnd(seed, i, -.7, .7); s = dy + tilt * dx > T * .1 + 5 * noise(seed + 5, 8); q = (dx * .8 + dy * .6 if turn else dx * .35 + dy) / 10
    return out3(np.maximum(near(e / 1.5, 1.2 + 2.4 * swell), near(np.abs(q - np.round(q)) * 10, 1.4) * s * (e > 8) * (noise(seed + 9, 12) > -.1) * .8), s, (dy + tilt * dx < -T * .2) & (e > 9))
def stone(): return blocks(430, .80, 1, 1.3, 0)
def hard(): return blocks(440, .62, 1.25, 1, 1)
def wall(seed=450, rows=16, amp=.85):
    v, _ = bands(seed, amp, rows); gap = noise(seed + 5, T * .5, 2.4, .4)
    return out3(near(np.minimum(v, 1 - v) * N / rows, 2.3 * smooth(gap, -.1, 1.1)) * (gap > -.1) * .75, (v < .22 + .1 * gap) & (gap > .1), v < 0)

# ---- layer 2: Fire and Ice
def ice():
    """Long leaning shards, each split into a lit and a shaded face, with fine cracks and trapped air."""
    p = xx + .5 * yy; d1, d2, i, dx, dy = cells(610, T * .92, 1.25, .62, 5); a = rnd(611, i, -.45, .45); side = dx + a * dy; e = d2 - d1
    ridge = near(np.abs(side), 1.5) * (e > 7); c = noise(612, 26, .5, 2.4); crack = near(np.abs(c) * 9, 1.0) * (noise(613, 40) > .7); b, _, j, _, _ = cells(614, T * .22); r = rnd(615, j); R = (2 + 5 * r) * (r > .80) * (noise(616, 70) > .2)
    return out3(np.maximum.reduce([near(e / 1.5, 1.2 + 1.8 * swell), ridge, crack * .7, near(np.abs(b - R), 1.2) * (R > 0)]), side > 3, (side < -T * .16) & (e > 10), aa((side < -3) & (side > -T * .13) & (dy < T * .2) & (e > 12) & (rnd(617, i) > .45)))
def snow():
    """Packed snow in soft scalloped drifts, after the foam."""
    rows = 12; h = N / rows; y = yy + T * .16 * np.sin(TAU * xx / N * 2) + 7 * fbm(620, 60); line = np.zeros((P, P), f); low = np.zeros((P, P), bool); done = np.zeros((P, P), bool)
    row = np.floor(y / h)
    for k in (1, 0, -1):                                              # the drift below sits in front
        q = row + k; w = N / 8; x = (xx + (q % 2) * w / 2) % w - w / 2; dy = y - q * h; d = np.hypot(x / 1.0, (dy - 14) * .86); R = w * .5; inside = (d < R) & (dy > -h) & ~done
        line = np.where(~done & (d < R + 1), np.maximum(near(np.abs(d - R), 1.9), near(np.abs(d - R * .80), 1.1) * (x > 0) * .7), line); low |= inside & (d > R * .82) & (x > 0); done |= inside
    b, _, j, _, _ = cells(621, T * .28); r = rnd(622, j); return out3(np.maximum(line * (noise(623, 30) > -1.2), near(b, 1.8) * (r > .6)), low, d < 0)
def basalt():
    """Broken six-sided columns seen side on: upright joints with stepped caps."""
    c = 9; w = N / c; u = (xx + 5 * noise(630, 40, .6, 3)) / w; col = np.floor(u).astype(int) % c; v = u % 1; r = np.random.default_rng(631); off = r.random(c)[col]; n = 3; h = N / n; g = (yy / h + off * n) + .10 * np.abs(v - .5) * 2; k = (np.floor(g).astype(int) % n + col * 7) % 97; t = g % 1
    edge = np.minimum(v, 1 - v) * w; cap = t * h; tt = np.random.default_rng(632).random(97)[k]; hatch = near(np.abs((t * h / 9 + .3 * v) % 1 - .5) * 9, 1.0) * (v > .70) * (noise(633, 16) > .0) * (cap > 22)
    return out3(np.maximum.reduce([near(edge, 1.3 + 1.6 * swell), near(np.abs(cap - 1.5), 2.2), near(np.abs(cap - 14 - 6 * np.abs(v - .5)), 1.2), near(np.abs(v - .66) * w, 1.1) * (cap > 16) * .8, hatch * .8]), (v > .66) & (cap > 16), ((cap < 15 + 6 * np.abs(v - .5)) & (edge > 2)) | ((v < .16) & (tt > .5)))
def ember():
    """Cooled crust over lava. The second ink is the lava in the joints, and it glows."""
    d1, d2, i, dx, dy = cells(640, T * .66, 1, 1.12, 14); e = (d2 - d1) / 1.5; hot = smooth(noise(641, T * .9), -.5, .9); w = 1.6 + 9.5 * hot * (.6 + .4 * swell); s = dy + .4 * dx > T * .10; q = (dy * .8 + dx * .5) / 11
    v = near(e, w); return out3(np.maximum(near(np.abs(e - w - 1.4), 1.5), near(np.abs(q - np.round(q)) * 11, 1.3) * s * (e > w + 7) * (noise(642, 14) > .1) * .8), s & (e > w + 2), (e > w + 3) & (e < w + 8) & ~s, v)
def icewall():
    """Scooped ice-cave wall: overlapping shallow bowls melted by the warm air."""
    d1, d2, i, dx, dy = cells(650, T * 1.02, .72, 1.25, 8); e = (d2 - d1) / 1.5; arc = d1 / (T * .16); k = near(np.abs(arc - np.round(arc)) * T * .16, 1.2) * (dy > T * .06) * (noise(651, 30) > .1) * (e > 6)
    return out3(np.maximum(near(e, .8 + 1.9 * swell) * .8, k * .55), (dy > T * .12) & (e < 17), (dy < -T * .12) & (e < 11) & (e > 3))

# ---- layer 3: Rose City
def rose():
    """Petra's banded sandstone: many thin ribbons that fold and pinch, some in the second ink."""
    rows = 22; g = (yy + heave(710, .95, 2, 1) + T * .22 * fbm(715, T * .8)) * rows / N; v = g % 1; r = np.floor(g).astype(int) % rows; h = N / rows; gap = noise(712, T * .5, 2.4, .4); q = np.random.default_rng(713).random(rows)[r]
    return out3(near(np.minimum(v, 1 - v) * h, 2.0 * smooth(gap, -1.2, .8) + .3) * (gap > -1.3), (v < .26) & (q > .35), (q < .2) & (v > .3), aa(q > .70))
def zellige():
    """Mosaic of eight-pointed stars and crosses, one star to each game tile."""
    x, y = (xx % T) - T / 2, (yy % T) - T / 2; j = (xx // T + TILES * (yy // T)).astype(int); s = T * .335
    a = np.maximum(np.abs(x), np.abs(y)) - s; b = (np.abs(x) + np.abs(y)) / np.sqrt(2) - s; star = np.minimum(a, b); inner = np.minimum(np.maximum(np.abs(x), np.abs(y)), (np.abs(x) + np.abs(y)) / np.sqrt(2)) - s * .52
    cx, cy = ((xx + T / 2) % T) - T / 2, ((yy + T / 2) % T) - T / 2; cross = np.minimum(np.maximum(np.abs(cx), np.abs(cy)), (np.abs(cx) + np.abs(cy)) / np.sqrt(2)) - T * .085
    joint = np.minimum(np.abs(np.abs(x) - T / 2), np.abs(np.abs(y) - T / 2)) + 99 * (star < 0); chip = noise(721, 16); line = np.maximum.reduce([near(np.abs(star), 1.9), near(np.abs(inner), 1.5), near(np.abs(cross), 1.5), near(joint, 1.2) * (cross > 0)])
    r = np.random.default_rng(722).random(64)[j]; ray = np.abs(((np.arctan2(y, x) / TAU * 8) % 1) - .5); line = np.maximum(line, near(ray * np.hypot(x, y) * TAU / 8, 1.1) * (star < 0) * (inner > 0) * .8)
    return out3(line, (((x + y) > s * .55) & (star < 0) & (inner > 0)) | ((chip > 1.9)), (((x + y) < -s * .75) & (star < 0) & (inner > 0) & (r > .3)), aa(((star < 0) & (inner > 0)) | (cross < 0)) * (chip < 1.9))
def seamrock():
    """The Seam: dark rock broken into large pieces and mended with gold. The gold glows."""
    d1, d2, i, dx, dy = cells(730, T * 1.25, 1, 1, 16, ws=34); e = (d2 - d1) / 1.5; w = 1.4 + 6.5 * smooth(noise(731, T * .55), -.6, 1.2); g = near(e, w); s = dy + rnd(732, i, -.6, .6) * dx > T * .16; q = (dy + .5 * dx) / 12
    b, b2, _, _, _ = cells(733, T * .42, 1, 1, 8); hair = near((b2 - b) / 1.5, .9) * (noise(734, 50) > .5)
    return out3(np.maximum.reduce([near(np.abs(e - w - 1.3), 1.4), hair * (e > w + 4) * .8, near(np.abs(q - np.round(q)) * 12, 1.3) * s * (e > w + 9) * (noise(735, 16) > .1) * .8]), s & (e > w + 2), (e > w + 3) & (e < w + 8) & ~s, g)
def seamwall():
    """The far wall of the hall of gold: overlapping wave scales worn into dark stone, with threads of gold running through."""
    q = T * .5; j0 = np.round(yy / (q / 2)); best = np.full(xx.shape, 1e9); lit = np.zeros(xx.shape)
    for k in (2, 1, 0, -1):                                       # rows of round scales, each row half covering the one above
        j = np.floor(yy / (q / 2)) + k; off = (j % 2) * q / 2; cx = np.round((xx - off) / q) * q + off; cy = (j + 1) * q / 2; d = np.hypot(xx - cx, yy - cy); on = d < q * .5; ring = np.minimum(np.abs(d - q * .5), np.minimum(np.abs(d - q * .34), np.abs(d - q * .18))); best = np.where(on, ring, best); lit = np.where(on, d / q, lit)
    worn = noise(761, T * .7) + .35 * noise(762, 40); d1, d2, i, dx, dy = cells(763, T * 2.4, 1, 1, 16, ws=60); e = (d2 - d1) / 1.5; gate = smooth(noise(764, T * .8), -.2, .7); g = near(e, .3 + 3.0 * gate) * (gate > .02)
    return out3(np.maximum(near(best, 1.15) * (worn > -.1) * .75, near(np.abs(e - 3.4 * gate - 1), 1.1) * .8), (worn + .5 * noise(765, 90) > .25), (worn < -.7), g)
def sand():
    """Loose sand: long wind ripples and grains."""
    rows = 20; g = (yy + T * .16 * np.sin(TAU * (xx / N * 3 + .2 * fbm(740, 90))) + T * .10 * fbm(741, 70, 2, 1)) * rows / N; v = g % 1; gap = noise(742, T * .35, 3, .4); b, _, j, _, _ = cells(743, T * .16); r = rnd(744, j)
    return out3(np.maximum(near(np.minimum(v, 1 - v) * N / rows, 1.7 * smooth(gap, -.2, 1)) * (gap > -.2), near(b, 1.5 + r) * (r > .72)), (v < .22) & (gap > .3), v < 0)
def tombwall():
    """Painted tomb wall: a lotus frieze between banded borders every four tiles, dressed stone between."""
    H = N // 2; y = yy % H; line = np.zeros((P, P), f); sec = np.zeros((P, P), bool); low = np.zeros((P, P), bool); worn = fbm(750, 34)
    for b0, b1 in ((8, 20), (150, 162)): line = np.maximum(line, np.maximum(near(np.abs(y - b0), 1.4), near(np.abs(y - b1), 1.4))); sec |= (y > b0) & (y < b1) & ((xx // 16) % 2 == 0); line = np.maximum(line, near(np.abs((xx + 8) % 16 - 8), 1.1) * (y > b0) * (y < b1))
    w = T; x = (xx % w) - w / 2; yb = 146 - y; z = (y > 24) & (y < 148)                      # open lotus on each tile, buds between
    for a in (-52, 52, -27, 27, 0):
        t = np.radians(a); u, v = x * np.cos(t) - (yb - 30) * np.sin(t), x * np.sin(t) + (yb - 30) * np.cos(t); L = 74 if a == 0 else 68; wd = 15 * np.sin(np.pi * np.clip(v / L, 0, 1)) ** .8; ins = (np.abs(u) < wd) & (v > 0) & (v < L); line = np.where(ins, 0, line); sec = np.where(ins, a in (0, -52, 52), sec); low = np.where(ins, u > wd * .35, low); line = np.maximum(line, near(np.abs(np.abs(u) - wd), 1.6) * (v > 0) * (v < L))
    line = np.maximum(line, near(np.abs(np.abs(x) - 1), 2.2) * z * (yb < 30)); x2 = ((xx + w / 2) % w) - w / 2; wd = 9 * np.sin(np.pi * np.clip((yb - 34) / 52, 0, 1)); bud = (np.abs(x2) < wd) & (yb > 34) & (yb < 86); sec |= bud; line = np.maximum.reduce([line, near(np.abs(np.abs(x2) - wd), 1.5) * (yb > 34) * (yb < 86), near(np.abs(x2 - 3 * np.sin(yb / 9)), 1.4) * (yb > 0) * (yb < 34)])
    s = y > 170; h = (H - 170) / 3; r = np.floor((y - 170) / h); jx = (xx + (r % 2) * T) % (T * 2); jy = (y - 170) % h; jd = np.minimum(np.minimum(jx, T * 2 - jx), np.minimum(jy, h - jy)) + 2 * worn; line = np.where(s, near(jd, 1.5) * .8, line); low |= s & (((jx < 10) & (jx > 3)) | ((jy < 10) & (jy > 3))); keep = worn < 1.15; return out3(line * (.35 + .65 * keep), low & keep, y < 0, aa(sec & keep & (worn < .95)))
def rosewall(): return wall(760, 20, .55)


# ---- layer 4: Red Earth
def redearth():
    """Dry red earth: cracked plates near level, with pale nodules in the second ink."""
    d1, d2, i, dx, dy = cells(810, T * .74, .62, 1.5, 12); e = (d2 - d1) / 1.5; b, _, j, bx, by = cells(811, T * .34); r = rnd(812, j); R = T * (.03 + .05 * r) * (r > .74) * (e > 12); u = np.abs(dy + 5 * noise(813, 20, 2, .6))
    return out3(np.maximum.reduce([near(e, .9 + 2.4 * swell), near(np.abs(b - R), 1.3) * (R > 0), near(np.abs(u - T * .10), 1.2) * (e > 9) * (noise(814, 26, 2.4, .5) > .35) * .8]), (dy > T * .09 + 4 * noise(815, 10)) & (b > R), (dy < -T * .10) & (e > 5) & (e < 15), aa(b < R))
def opal():
    """Opal in ironstone: clouded patches that hold bands of colour. The second ink shifts as the lamp moves."""
    d1, d2, i, dx, dy = cells(820, T * .84, 1, 1.2, 12); e = (d2 - d1) / 1.5; r = rnd(821, i); g = r > .42; q = (dx * np.cos(6 * r) + dy * np.sin(6 * r)) / 13 + .5 * noise(822, 24); v = q % 1; w = near(4 - e, 0)
    return out3(np.maximum.reduce([near(e, 1. + 2.2 * swell), near(np.abs(e - 9), 1.4) * g, near(np.minimum(v, 1 - v) * 13, 1.1) * g * (e > 10) * .75, near(np.abs(q * 1.4 - np.round(q * 1.4)) * 9, 1.2) * ~g * (dy > T * .08) * (e > 6) * .8]), ((v < .4) & g & (e > 9)) | (~g & (dy > T * .08)), (v > .78) & g & (e > 9), aa(g & (e > 9)))
def fossil():
    """Fossil bed: pale layered silt with ammonites, fern leaves and small bones pressed into it."""
    v, row = bands(830, .24, 12); h = N / 12; gap = noise(831, T * .5, 2.6, .4); line = near(np.minimum(v, 1 - v) * h, 2.4 * smooth(gap, -.7, 1)) * (gap > -.8); low = (v < .20) & (gap > -.3); sec = np.zeros((P, P), f); r = np.random.default_rng(832); spots = [(r.random() * .9 * T + (k % 3) * 2 * T, r.random() * .9 * T + (k // 3) * 2 * T, r.uniform(0, 6.28), k % 3) for k in range(9)]
    for sx, sy, a, kind in spots:
        x = (xx - sx + N / 2) % N - N / 2; y = (yy - sy + N / 2) % N - N / 2; x, y = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a); d = np.hypot(x, y); t = np.arctan2(y, x)
        if kind == 0: R = 42; ins = d < R * (1 + .06 * np.cos(t)); s = (np.log(np.maximum(d, 2) / R) / .52 + t / TAU) % 1; k = np.maximum(near(np.minimum(s, 1 - s) * d * .52, 1.6) * (d > 5), near(np.abs((t * 16 / TAU) % 1 - .5) * d * TAU / 16, 1.1) * (s > .35) * (d > 13)) * ins; k = np.maximum(k, near(np.abs(d - R * (1 + .06 * np.cos(t))), 1.8)); lo = (x + y > 14) & (s > .5)
        elif kind == 1: L = 62; u = np.clip(x / L, -1, 1); wd = 23 * np.sqrt(np.maximum(1 - u ** 2, 0)) * (.75 - .25 * u); z = (x + np.abs(y) * .9) / 12; ins = (np.abs(y) < wd * (.72 + .28 * np.abs((z % 1) - .5) * 2)) & (np.abs(x) < L); k = np.maximum(near(np.abs(y), 1.3) * (np.abs(x) < L + 10), near(np.minimum(z % 1, 1 - z % 1) * 9, 1.2) * ins); lo = y > 2
        else: L = 40; e = np.minimum(np.hypot(np.abs(x) - L, y - 7), np.hypot(np.abs(x) - L, y + 7)) - 9; e = np.minimum(e, np.maximum(np.abs(y) - 6, np.abs(x) - L)); ins = e < 0; k = near(np.abs(e), 1.5); lo = y > 2
        near_it = ins | (k > 0); line = np.where(near_it, 0, line) + k * near_it; low = np.where(ins, lo, low); sec = np.maximum(sec, aa(ins))
    return out3(line, low, (v > .84) & (gap > .4) & (sec < .1), sec)
def baobab():
    """Inside a baobab root: thick upright fibres that swell round knots."""
    c = 13; k1, _, i, dx, dy = cells(840, T * 2.1); push = np.exp(-(k1 / (T * .42)) ** 2) * np.sign(dx) * T * .20; g = (xx - push + T * .16 * np.sin(TAU * yy / N) + T * .15 * fbm(841, T * .7, .8, 2.4)) * c / N; v = g % 1; gap = noise(842, T * .4, .4, 2.6); h = N / c; r = rnd(843, i); R = T * .15 * (.6 + .6 * r); ring = near(np.abs((k1 % 9) - 4.5), 1.2) * (k1 < R); q = (yy + .5 * v * h) / 15
    return out3(np.maximum.reduce([near(np.minimum(v, 1 - v) * h, 3.0 * smooth(gap, -1, .9) + .5) * (k1 > R), ring, near(np.abs(k1 - R), 2.2), near(np.abs(q - np.round(q)) * 15, 1.2) * (v > .55) * (v < .9) * (noise(844, 18) > .65) * (k1 > R + 6) * .8]), ((v < .30) & (k1 > R)) | (k1 < R * .5), (v > .74) & (gap > .2) & (k1 > R), aa(k1 < R))
def redwall(): return wall(850, 15, .42)
def rootwall():
    c = 9; g = (xx + T * .34 * np.sin(TAU * yy / N) + T * .25 * fbm(860, T, .8, 2.2)) * c / N; v = g % 1; gap = noise(861, T * .5, .4, 2.6); h = N / c
    return out3(near(np.minimum(v, 1 - v) * h, 2.6 * smooth(gap, -.2, 1.1)) * (gap > -.2) * .8, (v < .26) & (gap > -.1), v < 0)

# ---- layer 5: Edge of the Sea
def causeway():
    """Six-sided basalt seen from above, as at the Giant's Causeway, with pools standing in the hollows."""
    s = T * .335; R = np.sqrt(3) * s; ny, nx = 12, 14; hx, hy = N / nx, N / ny; p = np.array([((i + .5 * (j % 2)) * hx, j * hy) for j in range(ny) for i in range(nx)]) + np.random.default_rng(910).uniform(-4, 4, (nx * ny, 2)); d1, d2, i, dx, dy = cells(910, 0, 1, 1, 2, p % N); e = (d2 - d1) / 1.6; r = rnd(911, i); pool = r > .80; w = np.abs(((dy + 5 * np.sin(dx / 9)) / 10) % 1 - .5) * 10
    return out3(np.maximum.reduce([near(e, 1.2 + 1.8 * swell), near(np.abs(e - 6.5), 1.2) * (r > .25), near(w, 1.2) * pool * (e > 10) * .7, near(np.abs((dx + dy) / 9 - np.round((dx + dy) / 9)) * 9, 1.1) * (r < .22) * (dx + dy > 6) * (e > 9) * .7]), ((dx + dy > 9) & (e > 6) & (r < .5)) | ((e < 6.5) & (dx + dy > 0)), (e < 6.5) & (dx + dy < -8), aa(pool & (e > 6.5)))
def limestone():
    """Wet limestone: rounded blocks with solution hollows and thin runs of water."""
    d1, d2, i, dx, dy = cells(920, T * 1.05, .85, 1.25, 18); e = (d2 - d1) / 1.5; b, _, j, bx, by = cells(921, T * .30, 1, 1.5); r = rnd(922, j); R = T * (.03 + .06 * r) * (r > .62) * (e > 14); run = np.abs(xx + 6 * noise(923, 40, .8, 3) - (np.round(xx / (T * .75)) * T * .75)); on = noise(924, T * .5, .6, 2.6) > .55
    return out3(np.maximum.reduce([near(e, 1.1 + 2.6 * swell), near(np.abs(b - R), 1.4) * (R > 0), near(np.abs(run - 3.2), 1.0) * on * (e > 4) * .8]), ((dy > T * .20 + 6 * noise(925, 14)) & (e > 3)) | ((b < R) & (by < R * .2)), ((dy < -T * .22) & (e > 4) & (e < 18)), aa((run < 3.2) & on & (e > 3)))
def mossbank():
    """Deep moss in soft cushions with sprigs; stone shows between."""
    d1, d2, i, dx, dy = cells(930, T * .46, 1, 1.25, 6); e = (d2 - d1) / 1.5; r = rnd(931, i); stone_ = r > .86; q = np.abs(((np.arctan2(dy + T * .1, dx) / TAU * 16) % 1) - .5); lobe = 5 * np.abs(np.sin(np.arctan2(dy, dx) * 5)); b, _, j, bx, by = cells(932, T * .13); rr = rnd(933, j); sprig = near(np.abs(bx + by * .3), 1.1) * (np.abs(by) < 8) * (rr > .45)
    return out3(np.maximum.reduce([near(np.abs(e - lobe * ~stone_), 1.7) * (e < 9), sprig * (e > 7) * ~stone_ * .85, near(e, 1.6) * stone_]), (dx + dy > T * .10) & (e > 2), (dx + dy < -T * .12) & (e > 5), aa(stone_))
def mosaic():
    """A Roman sea floor: small square stones laid in waves, with a dolphin-blue swell in the second ink."""
    q = 48; s = N / q; y = yy + T * .20 * np.sin(TAU * xx / N * 2) + T * .07 * np.sin(TAU * xx / N * 5 + 1); cy = np.floor(y / s); fx = (xx + (cy % 2) * s * .5) / s; cx = np.floor(fx); u = np.minimum(fx % 1, 1 - fx % 1) * s; v = np.minimum((y / s) % 1, 1 - (y / s) % 1) * s; r = np.random.default_rng(941).random((q, q))[cy.astype(int) % q, cx.astype(int) % q]; m = cy.astype(int) % 16
    wave = (m < 4) | (m == 6) | ((m == 9) & (cx.astype(int) % 4 < 2)); lost = noise(942, 13) + .8 * r > 2.35
    return out3(np.where(lost, near(np.minimum(u, v), .6) * .4, near(np.minimum(u, v), 1.25)), (r > .74) | lost, (r < .16) & ~lost, aa(wave & ~lost & (np.minimum(u, v) > 1)))
def seawall(): return wall(950, 15, .78)
def grottowall():
    d1, d2, i, dx, dy = cells(960, T * 1.35, .8, 1.1, 22); e = (d2 - d1) / 1.5; g = (yy + T * .10 * np.sin(TAU * xx / N * 3) + 5 * noise(961, 50, 2, .7)) / (N / 14); v = g % 1; gap = noise(962, T * .4, 2.8, .4)
    return out3(np.maximum(near(e, .7 + 2 * swell) * .8, near(np.minimum(v, 1 - v) * N / 14, 1.5) * (gap > .5) * .7), (dy > T * .22) & (e < 24), v < 0)

I = lambda *a: list(a)
MATERIALS = dict(
 soil=(soil, I('1b3354', '3a5672', 'a5875c', 'cfb27c'), I('1c3c5e', '44708c', '8fa9a6', 'cdcba8')), clay=(clay, I('18305a', '355880', 'b06a48', 'd89a68'), None),
 stone=(stone, I('1c3c5e', '44708c', '8fa9a6', 'cdcba8'), None), hard=(hard, I('1e2f5c', '46578a', '7d82a6', 'b9b0bc'), None),
 wall1=(wall, I('11223f', '294a70', '8ba5a4', 'dfca98'), None), wall2=(lambda: wall(456, 16, .7), I('102040', '27456c', '7f9aa2', 'd9c596'), None),
 ice=(ice, I('1a3e66', '3d7898', '8fc0c0', 'd8e2c8'), I('21507a', '5c97ac', 'b9d6cc', 'f0ead0')), snow=(snow, I('24466c', '6590a6', 'c2cfc0', 'f0e6c8'), None),
 basalt=(basalt, I('14223e', '2c3f5e', '62707c', 'a59f8c'), None), ember=(ember, I('1a1e38', '372f48', '6e4a48', 'a87458'), I('d8502c', 'e8743a', 'f29a48', 'f8c868')),
 icewall=(icewall, I('10294c', '2a5c80', '7fb0b6', 'd6dcc0'), None), basaltwall=(lambda: wall(660, 14, .5), I('0e1a34', '22334f', '58656f', 'b8a684'), None),
 rose=(rose, I('2a2c54', '5e4a70', 'bc6a5c', 'e6a682'), I('342e50', '744e68', 'd08a70', 'f0c8a0')), zellige=(zellige, I('1c3a5c', '4a7088', 'c9c09a', 'f0e2ba'), I('16305e', '24588a', '2c7a94', '4c9c9c')),
 sand=(sand, I('2c3a58', '66647a', 'd0a870', 'eccb90'), None), seamrock=(seamrock, I('121a36', '26304e', '505a72', '9a8f86'), I('c08a30', 'd8a640', 'eec468', 'f8e4a4')),
 rosewall=(rosewall, I('1c2044', '463c62', 'a86e64', 'e4b48c'), None), tombwall=(tombwall, I('1a2646', '3c4a68', 'b89a72', 'e8cf98'), I('1c3560', '2c5c84', '3c8490', 'b45038')))
MATERIALS.update(
 redearth=(redearth, I('2a2448', '5c3448', 'b4502f', 'e08a50'), I('3a3454', '7a5458', 'cf9464', 'f0c890')), opal=(opal, I('241f40', '4c3448', '8a5440', 'c08a5c'), I('1c4a68', '3c8a94', '8cc8b4', 'f0dcc4')),
 fossil=(fossil, I('2c3050', '5e586c', 'b89c78', 'e2c998'), I('3c4260', '7c7880', 'd8c49c', 'f4e6c0')), baobab=(baobab, I('28284c', '544058', '9a6a50', 'cf9e70'), I('3a3050', '6e4c50', 'b88058', 'e8bc84')),
 redwall=(redwall, I('1c1c40', '4a2e4a', 'b06a48', 'ecb884'), None), rootwall=(rootwall, I('1a1e40', '40344e', '947058', 'd8b080'), None),
 causeway=(causeway, I('16263e', '34495c', '707e80', 'b4b096'), I('1c4a68', '3a7c8c', '7cb8b0', 'c8dcc0')), limestone=(limestone, I('26405a', '5c7888', 'b0b4a0', 'e6dcb8'), I('24587a', '4c90a0', '94c8be', 'dcecd0')),
 mossbank=(mossbank, I('14384a', '2e5c58', '648a58', 'a8b870'), I('26405a', '5c7888', 'a4a898', 'd8d0b0')), mosaic=(mosaic, I('2a4058', '64788a', 'd0c4a0', 'f2e6c4'), I('143a66', '225f8c', '2e84a0', '58b0b0')),
 seawall=(seawall, I('0e2442', '1f4c6e', '5c9298', 'cfdcb8'), None), grottowall=(grottowall, I('0c2640', '1c5068', '4c9094', 'b4d4b8'), None),
 seamwall=(seamwall, I('161c40', '343c68', '8c8298', 'e8d0a4'), I('a8782c', 'cc9a3c', 'e8bc5c', 'f8e4a4')))
GLOW = ('ember', 'seamrock', 'seamwall')
def main():
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for k in sys.argv[2:] or MATERIALS: Image.fromarray((np.stack(MATERIALS[k][0](), -1) * 255 + .5).astype('u1')).save(f'{out}/{k}.png')
    if not sys.argv[2:]: json.dump({k: dict(inks=a, second=b, glow=k in GLOW, tiles=TILES) for k, (_, a, b) in MATERIALS.items()}, open(f'{out}/materials.json', 'w'), indent=1)
if __name__ == '__main__': main()
