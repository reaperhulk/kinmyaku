"""Style 3: ink and gold, after sumi-e brush painting and gold-leaf screens.

Light is bare paper and darkness is ink wash. Almost everything is grey, so the few colours carry
meaning: gold leaf, lantern flame, the purple in her hair and Elara's eyes. Usage: inkgold.py OUT.png
"""
from kit import *
S = load(); solid, sd, mat = S['solid'], S['sd'], S['mat']
PAPER = rgb('efe6d2'); INK = rgb('14141a')
P = pal('''wood:6a6460 wood2:2e2c30 steel:d8d6d0 straw:a8a296 trousers:4a4a50 trousers2:33333a boot:3c3a3e boot2:2a292e coat:565a66 trim:efe8d8 collar:efe8d8 sash:d23c26
skin:f2e4cc skin2:c8b8a2 blush:e0a890 white:fffaf0 hair:131218 lip:c8382a streak:8436c4 streak2:be84ee glow_paper:e8a030 glow_core:f8d680 rib:b06a1c dark:1a1a20
seal:2c2a2e cream:f4ecdc cream2:c0b8aa ear:7a706c glow_eye:3cb0f0 nose:8a7a76 tile:3a3c46 tile2:62646e wall:d6cebe stone:8a8882 noren:2e3038 leaf:4c4e4a leaf2:74766e pine:3a3e42 pine2:54585a root:4a4644
cu1:cfae98 cu2:96705c cu3:4c3a34 ag1:f6f2ea ag2:aeb0b2 ag3:5a5c64 au1:ffe69a au2:dca42e au3:94601a am1:dcb8f6 am2:9048cc am3:4c2280 gold:e0a42c gold1:ffe490 fuji:7c7e88 snow:f6eee0 hill:62656e''')
fibre = noise(701, 1.2) * .5 + noise(702, 2., 8, 1) * .4; wet = fbm(710, 90); bloom = fbm(715, 34)
dry = noise(720, 2.2, 12, .8)                                             # bristles running dry
lamp = S['light'][[0, 1, 2, 4]].sum(0); crystal = S['light'][3]; L = np.clip(soft(np.maximum(lamp, crystal * .8), 6) + .05 * bloom * smooth(lamp, .02, .25), 0, 1)
def wash(v):
    """Turn a lightness into diluted ink on paper, pooling where the wash dried."""
    v = v + .045 * wet + .035 * bloom; pool = np.exp(-((v % .22) / .02) ** 2) * .035; return np.clip(v - pool, 0, 1)
def tone(v): return mix(np.zeros((H, W, 3), f) + INK, PAPER, np.clip(v, 0, 1))
def put(im, art, lum=None, mask=1., weight=3.4, fade=None, keep=.25, line=INK, lk=.92):
    c, a, k, g = layer(art, P, weight); a = a * mask; sat = np.clip((c.max(-1) - c.min(-1) - .22) * 5, 0, 1); c = c * (1 + .10 * bloom * (1 - sat))[..., None]
    if lum is not None: c = c * mix(lum, 1., np.maximum(np.clip(g / np.maximum(a, .01), 0, 1), sat * keep))[..., None]
    if fade is not None: c = fade(c)
    return mix(mix(im, c, a), line, k * mask * lk * np.clip(1.15 + .5 * dry, .35, 1))
# ---- sky: one graded wash, the moon left unpainted
m = np.hypot(px - X(MOON[0]), py - Y(MOON[1])); R = MOON[2] * T; v = np.interp((wy - Y0) / -Y0, [0, .25, .6, 1], [.20, .38, .74, .92]).astype(f); im = tone(wash(v + .30 * np.exp(-np.maximum(m - R, 0) / (R * 1.2)))); im = mix(im, PAPER * 1.05, near(m, R))
fog = lambda lo, hi, q=1.: (lambda c: mix(c, PAPER * .95, smooth(wy + .06 * bloom, lo, hi) * q))
im = put(im, fuji(), fade=fog(-3.1, -1.35), weight=2.2, line=rgb('4a4c56'), lk=.7); im = put(im, hills(), fade=fog(-1.75, -.65), weight=0.01); im = put(im, trees(), fade=fog(-1.5, .2, .45), weight=1.6, lk=.6)
# ---- rock: brush strokes over wash
cavev = wash(.035 + .98 * smooth(L, 0, .62)); rockv = wash(.115 + .50 * smooth(L, 0, .75)); st = np.zeros((H, W), f); sh = np.zeros((H, W), f)
g = (py + T * .4 * fbm(730, T * 1.2, 1.6, .9)) / (T * .30); v = g % 1; gap = noise(735, T * .4, 2, .4); d = np.minimum(v, 1 - v) * T * .30; q = near(d, 5.5 * smooth(gap, -.4, 1.4)) * (gap > -.4) * np.clip(1.2 + .9 * dry, 0, 1); st = np.where(mat == 1, q, st); sh = np.where(mat == 1, np.clip(1 - v * 1.6, 0, 1) * .35, sh)
d1, _, i, dx, dy = voronoi(740, T * .26, 1, 1.4, 6); r = np.random.default_rng(2).random(i.max() + 1)[i]; st = np.where(mat == 0, near(d1, T * .055 * r) * (r > .45) * .8, st); sh = np.where(mat == 0, .12 * bloom, sh)
for n, seed, size in ((2, 750, .95), (3, 760, .72)):
    d1, d2, i, dx, dy = voronoi(seed, T * size, 1, 1.25, 14, 50); e = d2 - d1; q = near(e / 1.5, .5 + 5.5 * smooth(noise(seed + 3, 40), -1.2, 1.4)) * np.clip(1.25 + .8 * dry, 0, 1); axe = near(np.abs(((dx * .7 + dy * .7) / 15) % 1 - .5) * 15, 2.4) * (dy > 4) * (noise(seed + 4, 14) > .1) * np.clip(.9 + dry, 0, 1)
    st = np.where(mat == n, np.maximum(q, axe * .7), st); sh = np.where(mat == n, np.clip(dy / (T * size), -.4, .6) * .55 + (n == 3) * .10, sh)
lit = smooth(L, .03, .22); rock = rockv * (1 - sh); rock = rock * (1 - st * lit * .85) + st * (1 - lit) * .12                 # strokes are ink in the light, pale in the dark
back = near(d := np.minimum((py + T * .5 * fbm(770, T * 1.5, 1.5, 1)) / (T * .7) % 1, 1 - (py + T * .5 * fbm(770, T * 1.5, 1.5, 1)) / (T * .7) % 1) * T * .7, 7 * smooth(noise(775, T * .5, 2.4, .4), .2, 1.6)) * np.clip(.7 + dry, 0, 1); cavev = cavev * (1 - .28 * back); cavev *= 1 - .45 * np.exp(sd / .12) * (sd < 0)
a = np.clip(G(solid.astype(f), 1.) * 2 - .5, 0, 1); u = tone(cavev * (1 - a) + rock * a)
warm = smooth(lamp, .15, 1.) ; u *= mix(np.ones((H, W, 3), f), np.array([1.03, .93, .74], f), warm); u *= mix(np.ones((H, W, 3), f), np.array([.95, .82, 1.2], f), smooth(crystal, .05, .4))
brush = near(np.abs(sd * T - 3), 3.5 + 5 * smooth(noise(780, 60), -1.2, 1.5)) * np.clip(1.5 + .8 * noise(781, 3) * smooth(noise(782, 70), -.2, 1), .1, 1); u = mix(u, INK, brush * (.35 + .6 * lit)); u = mix(u, PAPER * .45, near(np.abs(sd * T + 1), 1.4) * (1 - lit) * .55)
# ---- gold leaf, laid in squares
gx, gy = (px + .3 * py) % 58, (py - .3 * px) % 58; leaf = near(np.minimum(np.minimum(gx, 58 - gx), np.minimum(gy, 58 - gy)), 1.2); lr = noise(790, 5); vc, va, _, _ = layer(vein(), P, 0); va = va * solid
u += (soft(va, 30) * .55)[..., None] * np.array([.42, .25, .06]); u = mix(u, vc * (.92 + .10 * lr - .18 * leaf)[..., None], va * (lr > -1.9))
fleck = (noise(795, 2.4) > 2.35) * smooth(soft(va, 34), .05, .22) * solid; u = mix(u, rgb('eab440'), fleck.astype(f))
lum = np.clip(.26 + 1.0 * L, 0, 1); u = put(u, ores(), np.clip(lum + .22, 0, 1), keep=.75, weight=3.); u = put(u, roots(), np.clip(.35 + .9 * L, 0, 1), weight=2.6)
im = np.where((wy > 0)[..., None], u, im); im = put(im, village(), weight=2.6)
im = put(im, lanterns(), lum, weight=3.); im = put(im, people(), np.clip(lum + .25, 0, 1), weight=3., keep=.7)
im *= (1 + .024 * fibre)[..., None]; finish(im, sys.argv[1])
