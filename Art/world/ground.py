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
GLOW = ('ember', 'seamrock')
def main():
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for k in sys.argv[2:] or MATERIALS: Image.fromarray((np.stack(MATERIALS[k][0](), -1) * 255 + .5).astype('u1')).save(f'{out}/{k}.png')
    if not sys.argv[2:]: json.dump({k: dict(inks=a, second=b, glow=k in GLOW, tiles=TILES) for k, (_, a, b) in MATERIALS.items()}, open(f'{out}/materials.json', 'w'), indent=1)
if __name__ == '__main__': main()
