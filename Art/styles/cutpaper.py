"""Style 2: layered cut paper, like a paper theatre lit from inside.

Every shape is a sheet of coloured paper with fibres, a pale cut edge and a soft shadow on the sheet
behind. Tunnels step back through several sheets toward the light, and each ground material is a
paper printed with a traditional Japanese pattern. Usage: cutpaper.py OUT.png
"""
from kit import *
S = load(); solid, sd, mat = S['solid'], S['sd'], S['mat']
SKY = ['16163f', '221d58', '35276c', '51337e', '78448c', 'a35c92', 'd08a96']
GROUND = [('5a3340', '8a5254'), ('b8432f', 'd9684a'), ('2f6d80', '4f93a0'), ('4a3a96', '6d5cbc')]                       # paper, printed pattern
WALL = ['f0a84a', 'c8743e', '7a4452', '3a2e58']                                                                         # far sheet to near sheet
P = pal('''wood:b87a48 wood2:4c2a3e steel:cfdadb straw:e6b868 trousers:4a4a78 trousers2:35345c boot:9c4c30 boot2:6a3028 coat:1f7f9c trim:fff2d8 collar:fff2d8 sash:e84a36
skin:ffdcb8 skin2:e2ac84 blush:f49a84 white:ffffff hair:241a40 lip:cf3f3c streak:9a4ad8 streak2:d09cf6 glow_paper:ffb04a glow_core:ffe9a4 rib:d4742e dark:2a2040
seal:553440 cream:fff0d6 cream2:e2c8a8 ear:b86a68 glow_eye:5ad0ff nose:d08078 tile:2c4c8c tile2:4470b4 wall:f4dcb4 stone:8a86a8 noren:1f6a9c leaf:2f8a72 leaf2:5cb080 pine:1c4a62 pine2:2a6678 root:a0623c
cu1:ffb48c cu2:ec7a48 cu3:a8452e ag1:ffffff ag2:bccfe0 ag3:7c92bc au1:fff0a8 au2:ffc43c au3:d0801e am1:e8c4ff am2:aa66ec am3:6c3cb8 gold:ffc440 gold1:fff0b0 fuji:6a58a8 snow:fff4ea hill:3c4a94''')
fibre = noise(601, 1.2) * .55 + noise(602, 2., 9, 1) * .35 + noise(603, 2., 1, 9) * .35
strand = np.clip(np.abs(noise(604, 7, 3, .8)) * -26 + 1.1, 0, 1) * (noise(605, 30) > .9)                                 # long fibres in washi
def paper(c): return c * (1 + .032 * fibre + .10 * strand)[..., None]
def drop(im, a, d, s, k=.55):
    """The shadow a sheet throws on what lies behind it."""
    return im * (1 - k * np.clip(soft(shift(a, int(d * .7), int(d)), s), 0, 1))[..., None]
def edge(a): return np.clip(a - shift(a, 2, 2), 0, 1)                                                                    # cut edge facing the light
def sheet(im, a, col, d=9, s=7, k=.5, lit=.5): im = drop(im, a, d, s, k); im = mix(im, paper(col), a); return im + (edge(a) * lit)[..., None] * np.clip(im * .9 + .05, 0, 1)

def seigaiha(w):
    h = w * .25; out = np.zeros((H, W), f); done = np.zeros((H, W), bool); j0 = np.floor(py / h)
    for k in range(3, -2, -1):                                             # nearest row of fans covers the ones behind
        j = j0 + k; cx = (np.round(px / w - .5 * (j % 2)) + .5 * (j % 2)) * w; r = np.hypot(px - cx, py - j * h) / (w / 2); m = (r < 1) & (py <= j * h) & ~done
        l = np.minimum.reduce([np.abs(r - q) for q in (.96, .70, .44)]) * w / 2; out[m] = near(l, 2.)[m]; done |= m
    return out
def lattice(s):
    """Barycentric position in a tiling of triangles."""
    u = px / s - py / (s * np.sqrt(3)); v = py * 2 / (s * np.sqrt(3)); a, b = u % 1, v % 1; up = a + b < 1; return np.where(up, a, 1 - a), np.where(up, b, 1 - b)
def asanoha(s):
    a, b = lattice(s); c = 1 - a - b; q = np.sort(np.stack([a, b, c]), 0); return np.maximum(near(q[0] * s * .87, 1.7), near((q[1] - q[0]) * s * .5, 1.5))
def kikko(s):
    h = s * np.sqrt(3); d = [np.stack([(px + o * s * 1.5) % (s * 3) - s * 1.5, (py + o * h / 2) % h - h / 2]) for o in (0, 1)]; r = [np.hypot(*q) for q in d]; q = np.where(r[0] < r[1], d[0], d[1])
    e = np.maximum(np.abs(q[1]), np.abs(q[0]) * .866 + np.abs(q[1]) * .5); m = h / 2 - e; return np.maximum(near(m, 1.7), near(np.abs(m - 9), 1.3))
def komon(s): o = np.floor(py / s) % 2; return near(np.hypot((px + o * s / 2) % s - s / 2, py % s - s / 2), s * .15)

lamp = S['light'][[0, 1, 2, 4]].sum(0); crystal = S['light'][3]; lamp = soft(lamp, 7)
light = np.array([.20, .20, .40], f) + np.clip(lamp, 0, 1)[..., None] ** .8 * np.array([1.12, .92, .60], f) + crystal[..., None] * np.array([.62, .42, 1.15], f)
light += np.exp(-np.clip(wy, 0, 9) * 1.3)[..., None] * np.array([.20, .16, .22], f)

# ---- sky: rings of paper round the moon
mx, my, R = X(MOON[0]), Y(MOON[1]), MOON[2] * T; m = np.hypot(px - mx, (py - my) * 1.08); im = paper(np.zeros((H, W, 3), f) + rgb(SKY[0]))
for i, (c, r) in enumerate(zip(SKY[1:], (9.4, 7.2, 5.3, 3.7, 2.5, 1.65))): im = sheet(im, near(m + 4 * np.sin(np.arctan2(py - my, px - mx) * 7 + i * 2), r * R), rgb(c), 8, 9, .38, .16)
im = sheet(im, near(m, R), rgb('fff3cf'), 6, 9, .3, .1); im += np.exp(-(np.maximum(m - R, 0) / (R * 1.1)))[..., None] * np.array([.22, .13, .05]) * (m > R)[..., None]
r = np.random.default_rng(4)
for _ in range(34):
    x, y, q = r.random() * W, r.random() * 300, r.uniform(4, 9); a = near((np.abs(px - x) ** .55 + np.abs(py - y) ** .55) ** (1 / .55), q); im = mix(im, rgb('ffe9b0'), a * (m > R * 2))
def cloud(x, y, w, h):
    a = np.zeros((H, W), f)
    for dx, dy, l in ((0, 0, 1), (-.32, -.8, .52), (.24, -.8, .60), (-.02, -1.6, .34), (.46, .8, .5)): qx = np.maximum(np.abs(px - X(x) - dx * w * T) - l * w * T / 2, 0); a = np.maximum(a, near(np.hypot(qx, py - Y(y) - dy * h * T), h * T / 2))
    return a
def put(im, art, d=9, s=7, k=.5, lm=None, mask=1., cut=.30, grade=None, lit=.45):
    c, a, ln, g = layer(art, P, 2.4); a = a * mask; c = c if grade is None else grade(c); im = drop(im, a, d, s, k); c = paper(c) * (1 - cut * ln)[..., None]
    if lm is not None: c = c * mix(lm, np.ones(3, f) * 1.06, np.clip(g / np.maximum(a, .01), 0, 1))
    im = mix(im, c, a); return im + (edge(a) * lit)[..., None] * im
im = sheet(im, cloud(7.9, -3.55, 2.2, .24), rgb('f7b49a'), 8, 9, .35, .25); im = put(im, fuji(), 10, 12, .4, cut=.12, grade=lambda c: mix(c, rgb('e88a90'), smooth(wy, -2.9, -.9) * .75))
im = sheet(im, cloud(11.6, -2.05, 2.6, .22), rgb('ffd0ac'), 8, 9, .35, .25); im = put(im, hills(), 9, 11, .42); im = sheet(im, cloud(9.6, -1.1, 1.9, .2), rgb('f2a8a0'), 7, 8, .35, .25); im = put(im, trees(), 8, 8, .45, cut=.22)

# ---- underground: far sheet first, then nearer and nearer
wob = fbm(620, T * .30); c = np.zeros((H, W, 3), f) + rgb(WALL[0]); u = paper(c) * light * 1.12
for i, (t, c) in enumerate(zip((-.70, -.42, -.18), WALL[1:])): u = sheet(u, near(-(sd - t) * T, .5 + 5 * wob), rgb(c) * light, 12, 10, .55, .30)
a = solid.astype(f); a = np.clip(G(a, 1.) * 2 - .5, 0, 1); g = np.zeros((H, W, 3), f)
prints = [komon(26), seigaiha(74), kikko(30), asanoha(86)]
for n in (1, 0, 2, 3):
    q = np.clip((G((mat == n).astype(f), 9) - .5) * 16 + .5, 0, 1) if n != 1 else np.ones((H, W), f); c = mix(np.zeros((H, W, 3), f) + rgb(GROUND[n][0]), rgb(GROUND[n][1]), prints[n] * .85); g = drop(g, q, 9, 8, .5) if n != 1 else g; g = mix(g, paper(c) * light, q); g += (edge(q) * .35)[..., None] * g
vc, va, _, _ = layer(vein(), P, 0); g = mix(g * (1 - .5 * soft(shift(va, 3, 5), 4))[..., None], mix(g * 0 + vc, vc * light, .45), va) + soft(va, 22)[..., None] * np.array([.30, .17, .04])
u = drop(u, a, 16, 13, .62); u = mix(u, g, a); u += (edge(a) * .8)[..., None] * light * np.array([.9, .7, .5]) * .7 + (near(np.abs(sd * T - 2), 1.6) * .35)[..., None] * light
u = put(u, ores(), 7, 6, .55, mix(light, np.ones(3, f), .12)); u = put(u, roots(), 14, 9, .5, light)
im = np.where((wy > 0)[..., None], u, im); im = put(im, village(), 10, 10, .5, cut=.45)
glow = np.exp(-np.hypot(px - X(9.35), py - Y(5.35)) / (T * .55)) + .8 * np.exp(-np.hypot(px - X(14.1), py - Y(9.85)) / (T * .5)) + .9 * np.exp(-np.hypot(px - X(HX + .69), py - Y(HY - .94)) / (T * .42)); im += glow[..., None] * np.array([.42, .24, .06])
im = put(im, lanterns(), 12, 9, .45, light); im = put(im, people(), 14, 9, .5, mix(light, np.ones(3, f), .22), cut=.5, lit=.3)
finish(rolloff(im * 1.04), sys.argv[1])
