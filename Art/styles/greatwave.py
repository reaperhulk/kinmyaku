"""The chosen look: a weathered print after Hokusai's Great Wave.

Prussian blues, buff paper and a few faded earth colours. The key line is blue, not black. Rock is
cut in heaving bands, and freshly cut edges carry a lip of foam. Lamplight
turns blue ink to bare warm paper. Wear: thin ink, broken line, plank grain, foxing, toned paper.
Only the look comes from that print. Nothing in the game shows the wave itself.
Usage: greatwave.py OUT.png
"""
from kit import *
from sea import *
S = load(); solid, sd, mat, back = S['solid'], S['sd'], S['mat'], S['back']
PAPER = rgb('ead9b0'); INK = rgb('14284a'); INK_DARK = rgb('41658a')
# Four inks for each material: night, edge of the light, lit, close to the lamp.
SOIL = ['1b3354', '3a5672', 'a5875c', 'cfb27c']; CLAY = ['18305a', '355880', 'b06a48', 'd89a68']
STONE = ['1c3c5e', '44708c', '8fa9a6', 'cdcba8']; HARD = ['1e2f5c', '46578a', '7d82a6', 'b9b0bc']
CAVE = ['11223f', '294a70', '8ba5a4', 'dfca98']; CAVE2 = ['102040', '27456c', '7f9aa2', 'd9c596']
SPRITE = [(.40, .50, .66), (.62, .70, .80), (.94, .92, .86), (1.02, .99, .92)]
STEPS = (.055, .19, .46)
P = pal('''wood:94683f wood2:3a3a48 steel:c2cbc0 straw:cfa964 trousers:55667c trousers2:3b4d68 boot:8a5236 boot2:5e3c36 coat:24517f trim:ecdcb6 collar:ecdcb6 sash:b8492f
skin:efd3a6 skin2:cfa273 blush:dc9474 white:f4e8c8 hair:1c1c3c lip:ab4030 streak:7d4aa8 streak2:b48ccc glow_paper:e2a24c glow_core:f8df9c rib:a8623a dark:1c2a44
seal:4b3a3c cream:efe0ba cream2:cdb88e ear:966258 glow_eye:62aec8 nose:b27868 tile:27486e tile2:4f7690 wall:dfcc9e stone:7e9094 noren:27517e leaf:4c6b58 leaf2:7f9468 root:8a6644
cu1:e0a47a cu2:b86a44 cu3:7c4236 ag1:ece4c8 ag2:a9bab8 ag3:5f7a90 au1:f4dd92 au2:d6a544 au3:98682e am1:cbb4d8 am2:8464ac am3:4c4684 gold:d8a640 gold1:f6e4a4 fuji:46698a snow:efe2bf
sea1:1d3f68 sea2:44708f sea3:93b0b0 foam:efe2bf foam2:a3bab4''')

grain = np.sin((py + 34 * fbm(301, 150, 2.4, 1) + 4 * noise(305, 14, 6, 1)) / 4.6)      # the plank's grain
fibre = noise(310, 1.3) * .5 + noise(311, 2.2, 7, 1) * .5
swell = .5 + .5 * np.clip(fbm(320, 46) * 1.1, -1, 1)                                     # how hard the chisel pressed

def steps(L):
    """Which ink each point takes. The edges of the light are cut shapes, not a blur."""
    L = L + .020 * fbm(330, 34) * smooth(L, 0, .2) + .003 * grain; return [smooth(L, s - .006, s + .006) for s in STEPS]
lamp = S['light'][[0, 1, 2, 4]].sum(0); crystal = S['light'][3]; L = np.maximum(lamp, crystal); B = steps(L)
VIOLET = np.array([.98, .84, 1.12], f); by_crystal = near(0, (crystal - lamp) * 60) * B[0]                      # crystals light the rock violet
def aa(m): return G(m.astype(f), .8)                                                     # soften stair-steps on cut edges
def ink(names, b=None):
    out = np.zeros((H, W, 3), f) + rgb(names[0])
    for n, m in zip(names[1:], b or B): out = mix(out, rgb(n), m)
    return mix(out, out * VIOLET, by_crystal)

def heave(seed, amp):
    """Bends level strata into swells with pointed crests."""
    t = wx / 2.3 + .55 * fbm(seed, T * 1.5) + wy * .21; return T * amp * (1 - np.abs(np.sin(np.pi * t))) ** 1.4 + T * .20 * fbm(seed + 5, T * 1.1, 1.6, .9)

def ground():
    """Colour blocks, a second darker block for form, and carved line, for each material."""
    lower = steps(L * .52); up = steps(L * 1.7 + .01)
    out = np.zeros((H, W, 3), f); line = np.zeros((H, W), f)
    # soil: pebbles and short cuts
    d1, _, i, dx, dy = voronoi(400, T * .30, 1, 1.35, 6); r = np.random.default_rng(1).random(i.max() + 1)[i]; R = T * (.045 + .075 * r) * (r > .52)
    c = ink(SOIL); c = mix(c, ink(STONE), aa(d1 < R)); c = mix(c, ink(STONE, lower), aa((d1 < R) & (dy + dx * .4 > R * .15)))
    k = near(abs(d1 - R), 1.5 * (R > 0)); u = np.abs(dy + dx * .3); k = np.maximum(k, near(u, 1.7 * (1 - np.abs(dx) / (T * .09))) * (r < .34)); w = mat == 0; out[w] = c[w]; line[w] = k[w]
    # clay: strata cut as long tapering strokes
    g = (py + heave(410, .62)) / (T * .235); v = g % 1; row = np.floor(g).astype(int)
    gap = noise(420, T * .42, 2.2, .35); wid = 3.1 * smooth(gap, -.9, .9) + .4; d = np.minimum(v, 1 - v) * T * .235
    c = ink(CLAY); s = (v < .30 + .10 * gap) & (gap > -.6); c = mix(c, ink(CLAY, lower), aa(s)); hi = (v > .80) & (gap > .5); c = mix(c, ink(CLAY, up), aa(hi))
    k = near(d, wid) * (gap > -1.); w = mat == 1; out[w] = c[w]; line[w] = k[w]
    # stone: fitted blocks, shaded on their lower side
    for n, inks, seed, size, ax, ay in ((2, STONE, 430, .80, 1, 1.3), (3, HARD, 440, .62, 1.25, 1)):
        d1, d2, i, dx, dy = voronoi(seed, T * size, ax, ay, 9, 50); e = d2 - d1; tilt = np.random.default_rng(seed).uniform(-.7, .7, i.max() + 1)[i]
        c = ink(inks); s = dy + tilt * dx > T * .10 + 5 * noise(seed + 5, 9); c = mix(c, ink(inks, lower), aa(s)); hi = (dy + tilt * dx < -T * .20) & (e > 9); c = mix(c, ink(inks, up), aa(hi))
        k = near(e / 1.5, 1.2 + 2.6 * swell)
        q = (dx * .8 + dy * .6 if n == 3 else dx * .35 + dy) / 11.; hatch = near(np.abs(q - np.round(q)) * 11, 1.5) * s * (e > 8) * (noise(seed + 9, 13) > -.1); k = np.maximum(k, hatch * .8); w = mat == n; out[w] = c[w]; line[w] = k[w]
    e = np.abs(np.gradient(mat.astype(f))[0]) + np.abs(np.gradient(mat.astype(f))[1]) > 0; line = np.maximum(line, np.clip(G((e & (wy > .75)).astype(f), 1.1) * 3.2, 0, 1))
    rim = (sd > 0) & (sd < .085 + .03 * swell); c = np.zeros_like(out)
    for n, inks in enumerate((SOIL, CLAY, STONE, HARD)): c = np.where((mat == n)[..., None], ink(inks, up), c)
    out = mix(out, c, aa(rim)); line *= np.clip((sd - .085) * 40, 0, 1)
    # foam lip: round lobes along every cut edge the lamp can see
    c = np.argwhere(np.abs(sd * T - 3) < 1.2); r = np.random.default_rng(47); c = c[r.permutation(len(c))]; c = c[np.unique(c // 15, axis=0, return_index=True)[1]]; R = r.uniform(5, 15, len(c)) * (.75 + .25 * swell[c[:, 0], c[:, 1]])
    band = (sd > -.02) & (sd < .25); d, i = cKDTree(c).query(np.argwhere(band), k=6); lobe = np.full((H, W), -9, f); lobe[band] = (R[i] - d).max(1); lobe = np.maximum(lobe, 6 - sd * T)
    foam = np.clip(lobe + .5, 0, 1) * solid * B[1]
    edge = near(np.abs(lobe), 1.5) * solid * B[1]; out = mix(out, mix(mix(np.zeros_like(out) + rgb('9fb8b2'), PAPER, B[2]), out, .10), foam); line = np.maximum(line * (1 - foam), edge)
    return out, line

def cave():
    lower = steps(L * .45); c = np.where((back == 1)[..., None], ink(CAVE), ink(CAVE2)); d = np.where((back == 1)[..., None], ink(CAVE, lower), ink(CAVE2, lower))
    g = (py + heave(450, .85)) / (T * .36); v = g % 1; gap = noise(455, T * .5, 2.4, .4)
    s = ((v < .22 + .1 * gap) & (gap > .1)) | (sd > -.10 - .05 * swell); c = mix(c, d, aa(s)); return c, near(np.minimum(v, 1 - v) * T * .42, 2.4 * smooth(gap, -.1, 1.1)) * (gap > -.1) * .75

def sky():
    c = grad((wy - Y0) / -Y0 + .014 * fbm(460, 60, 4, 1) + .005 * grain, [(0, '234a70'), (.07, '3c6484'), (.24, 'a9b2a0'), (.36, 'dccda2'), (.55, 'd6c79e'), (.74, '9ba59c'), (.90, '5f7a88'), (1, '5f7a88')])
    m = np.hypot(px - X(MOON[0]), py - Y(MOON[1])); R = MOON[2] * T; return mix(mix(c, INK, near(np.abs(m - R), 1.3) * .8), rgb('f3e6c0'), near(m, R))

def stamp(im, art, tint=None, ox=2, oy=1, fade=None, weight=3.2, mask=1., line=INK):
    c, a, k, g = layer(art, P, weight); c, a, g = shift(c, ox, oy), shift(a, ox, oy) * mask, shift(g, ox, oy)
    if fade is not None: c = fade(c)
    if tint is not None: c = c * mix(tint, np.ones(3, f), np.clip(g / np.maximum(a, .01), 0, 1))
    im = mix(im, c, a); return mix(im, line, k * mask * .95)

im = sky(); wipe = lambda name, lo, hi, k=1.: lambda c: mix(c, rgb(name), smooth(wy + .006 * grain, lo, hi) * k)
im = stamp(im, Art().add(fuji(), X(11.75) - .60 * X(10.9), GROUND * .40 - .42 * T, .60), fade=wipe('a9b2a2', -1.9, -.9, .8), weight=2.6)
for at, deep, seed, fill, band in ((-1.1, 90, 2, 'sea3', 'sea2'), (-.62, 100, 5, 'sea1', 'sea2')): im = stamp(im, Art().add(water(W, deep, seed, fill, band, rise=5), 0, Y(at)), weight=2.2)
g, gl = ground(); c, cl = cave(); under = solid[..., None]; body = np.where(under, g, c); line = np.where(solid, gl, cl)
dusk = np.exp(-np.clip(wy, 0, 9) * 1.5)[..., None] * .55 * (1 - B[1][..., None]); body = body * (1 - dusk) + (np.where(under, rgb('6a6a68'), rgb('4a6c88'))) * dusk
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
# Wear. Thin ink lets the plank and paper through; people and lanterns are printed cleaner.
clean = np.clip(layer(people(), P, 0)[1] + layer(lanterns(), P, 0)[1], 0, 1) * .75; worn = smooth(fbm(500, T * 1.1), -.5, 1.4)
mottle = smooth(noise(501, 1.1) + .7 * grain + 1.3 * worn, 1.0, 3.2) * (.10 + .26 * worn); rub = smooth(noise(503, 2.2, 5, 1) + 1.3 * worn, 2.3, 3.0) * .42
im = mix(im, mix(im, PAPER * .92, .8), np.clip(mottle + rub, 0, .7) * (1 - clean) * (.22 + .78 * im.mean(-1) ** .6))
im = im * (1 + .030 * grain * (1 - clean) + .028 * fibre)[..., None]
r = np.random.default_rng(51); fox = np.zeros((H, W), f)
for _ in range(46): x, y, q = r.random() * W, r.random() * H, r.uniform(3, 13); fox = np.maximum(fox, np.exp(-(np.hypot(px - x, py - y) / q) ** 2) * r.uniform(.2, .55))
im = mix(im, im * rgb('c79a62'), fox * (1 - clean)); edge = np.minimum(np.minimum(px, W - px), np.minimum(py, H - py)) / T + .12 * fbm(505, 60)
im = mix(im, im * rgb('e6cc9c'), .35 + .45 * (1 - smooth(edge, 0, .7))); finish(im, sys.argv[1])
