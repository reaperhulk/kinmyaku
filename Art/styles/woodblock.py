"""Style 1: woodblock print, after the night scenes of the shin-hanga printmakers.

Flat inks from a fixed set, lamplight cut into four steps, a carved key line that swells and
tapers, bokashi (hand-wiped gradients) in the sky, wood grain and paper, and colour blocks printed
a hair out of register with the line. Usage: woodblock.py OUT.png
"""
from kit import *
S = load(); solid, sd, mat, back = S['solid'], S['sd'], S['mat'], S['back']
PAPER = rgb('f3e6c8'); INK = rgb('0c1226'); INK_DARK = rgb('2b4270')
# Four inks for each material: night, edge of the light, lit, close to the lamp.
SOIL = ['121b38', '33303f', '7a5238', 'b98348']; CLAY = ['161d3e', '562e3c', 'a84a31', 'dd8347']
STONE = ['11203f', '2c4767', '5b8089', 'b3bd98']; HARD = ['17194a', '342f69', '6552a0', 'a893c8']
CAVE = ['0a1128', '16294a', '3a5564', 'bb9f63']; CAVE2 = ['0a1028', '182448', '45507a', 'b59a6a']
SPRITE = [(.27, .34, .56), (.55, .60, .78), (.90, .84, .78), (1.04, .98, .88)]
STEPS = (.055, .20, .46)
P = pal('''wood:9a6238 wood2:3f2a2c steel:b9c6c6 straw:d0a058 trousers:4c4f66 trousers2:33364c boot:8a452c boot2:5c2c24 coat:1f5594 trim:f3e6c8 collar:f3e6c8 sash:cf4428
skin:f6d6ae skin2:dba87e blush:ea9a7c white:fbf3e0 hair:191530 lip:c03a30 streak:8a44c0 streak2:c48ae8 glow_paper:f2a640 glow_core:ffe39a rib:c0642c dark:1a1a2a
seal:4a3030 cream:f3e6c8 cream2:d2ba98 ear:9a5c56 glow_eye:62c6f0 nose:c07c70 tile:24457a tile2:3f6a9c wall:e2cfa4 stone:7c8290 noren:1f4c8c leaf:3d6a4a leaf2:6c9454 pine:17334a pine2:23505a root:8c5a38
cu1:f6ac7c cu2:d06c3e cu3:8c3a2a ag1:f3efe0 ag2:a9bcc4 ag3:62799a au1:ffe48c au2:ecae34 au3:b06a1c am1:d8b0f4 am2:9458d0 am3:5630a0 gold:eab03c gold1:ffeeb0 fuji:56699c snow:f6ecd8 hill:35507e''')

grain = np.sin((py + 34 * fbm(301, 150, 2.4, 1) + 4 * noise(305, 14, 6, 1)) / 4.6)      # the plank's grain
fibre = noise(310, 1.3) * .5 + noise(311, 2.2, 7, 1) * .5
swell = .5 + .5 * np.clip(fbm(320, 46) * 1.1, -1, 1)                                     # how hard the chisel pressed

def steps(L):
    """Which ink each point takes. The edges of the light are cut shapes, not a blur."""
    L = L + .020 * fbm(330, 34) * smooth(L, 0, .2) + .003 * grain; return [smooth(L, s - .006, s + .006) for s in STEPS]
lamp = S['light'][[0, 1, 2, 4]].sum(0); crystal = S['light'][3]; L = np.maximum(lamp, crystal); B = steps(L)
VIOLET = np.array([.92, .72, 1.35], f); by_crystal = near(0, (crystal - lamp) * 60) * B[0]                      # crystals light the rock violet
def aa(m): return G(m.astype(f), .8)                                                     # soften stair-steps on cut edges
def ink(names, b=None):
    out = np.zeros((H, W, 3), f) + rgb(names[0])
    for n, m in zip(names[1:], b or B): out = mix(out, rgb(n), m)
    return mix(out, out * VIOLET, by_crystal)

def ground():
    """Colour blocks, a second darker block for form, and carved line, for each material."""
    lower = steps(L * .52); up = steps(L * 1.7 + .01)
    out = np.zeros((H, W, 3), f); line = np.zeros((H, W), f)
    # soil: pebbles and short cuts
    d1, _, i, dx, dy = voronoi(400, T * .30, 1, 1.35, 6); r = np.random.default_rng(1).random(i.max() + 1)[i]; R = T * (.045 + .075 * r) * (r > .52)
    c = ink(SOIL); c = mix(c, ink(STONE), aa(d1 < R)); c = mix(c, ink(STONE, lower), aa((d1 < R) & (dy + dx * .4 > R * .15)))
    k = near(abs(d1 - R), 1.5 * (R > 0)); u = np.abs(dy + dx * .3); k = np.maximum(k, near(u, 1.7 * (1 - np.abs(dx) / (T * .09))) * (r < .34)); w = mat == 0; out[w] = c[w]; line[w] = k[w]
    # clay: strata cut as long tapering strokes
    g = (py + T * .34 * fbm(410, T * 1.3, 1.6, .9) + T * .05 * fbm(415, T * .3, 2, 1)) / (T * .235); v = g % 1; row = np.floor(g).astype(int)
    gap = noise(420, T * .42, 2.2, .35); wid = 3.1 * smooth(gap, -.9, .9) + .4; d = np.minimum(v, 1 - v) * T * .235
    c = ink(CLAY); s = (v < .30 + .10 * gap) & (gap > -.6); c = mix(c, ink(CLAY, lower), aa(s)); hi = (v > .80) & (gap > .5); c = mix(c, ink(CLAY, up), aa(hi))
    k = near(d, wid) * (gap > -1.); w = mat == 1; out[w] = c[w]; line[w] = k[w]
    # stone: fitted blocks, shaded on their lower side
    for n, inks, seed, size, ax, ay in ((2, STONE, 430, .80, 1, 1.3), (3, HARD, 440, .62, 1.25, 1)):
        d1, d2, i, dx, dy = voronoi(seed, T * size, ax, ay, 9, 50); e = d2 - d1; tilt = np.random.default_rng(seed).uniform(-.7, .7, i.max() + 1)[i]
        c = ink(inks); s = dy + tilt * dx > T * .10 + 5 * noise(seed + 5, 9); c = mix(c, ink(inks, lower), aa(s)); hi = (dy + tilt * dx < -T * .20) & (e > 9); c = mix(c, ink(inks, up), aa(hi))
        k = near(e / 1.5, 1.2 + 2.6 * swell)
        q = (dx * .8 + dy * .6 if n == 3 else dx * .35 + dy) / 11.; hatch = near(np.abs(q - np.round(q)) * 11, 1.5) * s * (e > 8) * (noise(seed + 9, 13) > -.1); k = np.maximum(k, hatch * .8); w = mat == n; out[w] = c[w]; line[w] = k[w]
    e = np.abs(np.gradient(mat.astype(f))[0]) + np.abs(np.gradient(mat.astype(f))[1]) > 0; line = np.maximum(line, np.clip(G(e.astype(f), 1.1) * 3.2, 0, 1))
    rim = (sd > 0) & (sd < .085 + .03 * swell); c = np.zeros_like(out)
    for n, inks in enumerate((SOIL, CLAY, STONE, HARD)): c = np.where((mat == n)[..., None], ink(inks, up), c)
    out = mix(out, c, aa(rim)); line *= np.clip((sd - .085) * 40, 0, 1); return out, line

def cave():
    lower = steps(L * .45); c = np.where((back == 1)[..., None], ink(CAVE), ink(CAVE2)); d = np.where((back == 1)[..., None], ink(CAVE, lower), ink(CAVE2, lower))
    g = (py + T * .5 * fbm(450, T * 1.6, 1.5, 1)) / (T * .42); v = g % 1; gap = noise(455, T * .5, 2.4, .4)
    s = ((v < .22 + .1 * gap) & (gap > .1)) | (sd > -.10 - .05 * swell); c = mix(c, d, aa(s)); return c, near(np.minimum(v, 1 - v) * T * .42, 2.4 * smooth(gap, -.1, 1.1)) * (gap > -.1) * .75

def sky():
    c = grad((wy - Y0) / -Y0 + .012 * fbm(460, 60, 4, 1) + .004 * grain, [(0, '0f1d4c'), (.10, '16306c'), (.34, '3f62a0'), (.56, '9a94b8'), (.74, 'efb492'), (.88, 'f6d3a0'), (1, 'f6d3a0')])
    r = np.random.default_rng(5)
    for _ in range(70): x, y, q = r.random() * W, r.random() ** 1.6 * 330, r.uniform(1.2, 2.8); c = mix(c, PAPER, near(np.hypot(px - x, py - y), q))
    m = np.hypot(px - X(MOON[0]), py - Y(MOON[1])); R = MOON[2] * T; c = mix(c, rgb('6f86b4'), near(m, R * 1.55) * .45); return mix(c, rgb('fbf0d2'), near(m, R))
def mist(im, y, seed, color, lo, hi):
    """A flat bank of cloud with a cut top edge, wiped away below."""
    t = y + .16 * np.sin(wx * 1.3 + seed) + .05 * np.sin(wx * 3.9 + seed * 2); a = smooth(wy, t - .012, t + .012) * (1 - smooth(wy, t + lo, t + hi)); return mix(im, rgb(color), a * .92)

def stamp(im, art, tint=None, ox=2, oy=1, fade=None, weight=3.2, mask=1., line=INK):
    c, a, k, g = layer(art, P, weight); c, a, g = shift(c, ox, oy), shift(a, ox, oy) * mask, shift(g, ox, oy)
    if fade is not None: c = fade(c)
    if tint is not None: c = c * mix(tint, np.ones(3, f), np.clip(g / np.maximum(a, .01), 0, 1))
    im = mix(im, c, a); return mix(im, line, k * mask * .95)

im = sky(); im = mist(im, -3.35, 1.3, 'e9b9a8', .05, .55)
im = stamp(im, fuji(), fade=lambda c: mix(c, rgb('e8b8a4'), smooth(wy + .006 * grain, -2.7, -1.35)), weight=2.8, line=rgb('24335e')); im = mist(im, -2.05, 4.1, 'f3cfae', .10, .60)
im = stamp(im, hills(), fade=lambda c: mix(c, rgb('9fb0bc'), smooth(wy + .006 * grain, -1.7, -.7)), weight=2.8, line=rgb('1c2c54')); im = mist(im, -.98, 7.7, 'f0d4b4', .04, .42)
im = stamp(im, trees(), weight=2.2)
g, gl = ground(); c, cl = cave(); under = solid[..., None]; body = np.where(under, g, c); line = np.where(solid, gl, cl)
dusk = np.exp(-np.clip(wy, 0, 9) * 1.5)[..., None] * .55 * (1 - B[1][..., None]); body = body * (1 - dusk) + (np.where(under, rgb('4a4258'), rgb('3a4f7c'))) * dusk
lc = mix(np.zeros((H, W, 3), f) + INK_DARK, INK, B[0]); lc = mix(lc, INK, dusk[..., 0] * 1.5 > .3); body = mix(shift(body, 2, 1), lc, line * (.60 + .32 * B[0]))
tint = np.zeros((H, W, 3), f) + np.array(SPRITE[0], f)
for q, m in zip(SPRITE[1:], B): tint = mix(tint, np.array(q, f), m)
body = stamp(body, vein(), mix(tint, np.array([1.04, .98, .88], f), .80), mask=solid.astype(f), weight=2.2)
body = stamp(body, ores(), mix(tint, np.ones(3, f), .22), weight=3.); body = mix(body, INK, near(np.abs(sd * T), 2.2 + 2.2 * swell) * (wy > .04))
body = stamp(body, roots(), tint, weight=3.)
im = np.where((wy > 0)[..., None], body, im); im = stamp(im, village(), weight=2.7)
for x, y, w, q in ((9.35, 5.35, .85, .55), (14.1, 9.85, .76, .5)): im = mix(im, rgb('ffcf70'), near(np.hypot(px - X(x), py - Y(y)), w * T * .62) * .38)
hx, hy = X(HX + .69), Y(HY - .94); im = mix(im, rgb('ffdc8a'), near(np.hypot(px - hx, py - hy), T * .34) * .42)
im = stamp(im, lanterns(), tint, weight=3.); im = stamp(im, people(), mix(tint, np.ones(3, f), .25), 1, 1, weight=2.6)
# paper and plank show through every ink
im = im * (1 + .020 * grain + .022 * fibre)[..., None]; bare = smooth(noise(340, 1.6), 2.05, 2.6) * .35; im = mix(im, PAPER * .9 * (im.mean(-1, keepdims=True) + .25), bare); im = mix(im, im * PAPER * 1.04, .45)
finish(im, sys.argv[1])
