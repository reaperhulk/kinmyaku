"""Flourishes: light, air and small moments that the game can leave out on phones with less room to spare.

Usage: flourishes.py PARTSDIR      writes PARTSDIR/VillageFlourishes and PARTSDIR/CaveFlourishes

VillageFlourishes
  light_lamp, light_small       what a lantern throws on the wall behind it, in three cuts of ink. The game puts one behind every lantern.
  path_moon_N, path_sun_N       the moon and the low sun on the sea. In the scene `paths`, drawn over the swell.
  fuji_red                      the mountain at dawn, as in the old prints. It lies exactly over the part `fuji`.
  firework_N, firework_spark    over the festival at night
  gleam                         the scene `gleams` has the places where the gold in a mended roof catches the light
CaveFlourishes
  spot_LAYER_N                  what the lamps of each place throw on its walls: leaves, ice, cut brass, dry grass and water
  beam_LAYER                    light that falls through the great distances
Flourishes.swift says when and where each of them is there.
"""
import re
import street as R
from parts import *
from cedar_roots import blob, path
from village import fuji
STREET, DRAWN = list(PLACES['street']), dict(PARTS)
import story
FIRE = {i: PARTS[f'firework_{i}']['art'] for i in range(1, 5)}
PARTS.clear(); PLACES.clear()

def thin(name, hex_, alpha): PAL[name] = f'rgba({int(hex_[:2], 16)},{int(hex_[2:4], 16)},{int(hex_[4:], 16)},{alpha})'; return name
def shape(seed, w, h, rough=.05): return path(blob(seed, w, h, rough)) + 'Z'

# ---- lantern light
for name, k, seed in (('light_lamp', 1., 3), ('light_small', .56, 8)):
    a = Art()
    for i, (w, h, y, c, o) in enumerate(((168, 182, 34, 'f09838', .15), (112, 124, 20, 'f8a848', .24), (62, 70, 8, 'ffdc90', .32))): a.fill(shape(seed + i, w * k, h * k) if not y else path(blob(seed + i, w * k, h * k, .05) + [0, y * k]) + 'Z', thin(f'halo{i}', c, o), 0)
    part(name, a, motion=[squash(5.3, x=(.975, 1.025), y=(.975, 1.025))])

# ---- the moon and the sun on the sea: strokes that grow longer and farther apart toward the shore
for kind, colours in (('moon', ('f6ecc8', 'dfe2c4')), ('sun', ('fbd890', 'f09a58'))):
    r = random.Random(5); rows = []; y = 0; i = 0
    while y < 205: k = y / 205; rows.append((r.uniform(-1, 1) * (5 + 26 * k), y, r.uniform(.55, 1.1) * (30 + 74 * k), 2.2 + 4.6 * k)); y += 7 + 11 * k; i += 1
    for n in range(3):
        a = Art()
        for j, (x, y, w, h) in enumerate(rows):
            if j % 3 == n: a.fill(taper([(x + w * t, y + 1.5 * math.sin(4 * t + j)) for t in np.linspace(-1, 1, 24)], h * (1 - np.linspace(-1, 1, 24) ** 2) ** .6 + .3), thin(f'path_{kind}{j % 2}', colours[j % 2], .85), 0)
        part(f'path_{kind}_{n+1}', a, motion=[squash((2.3, 2.9, 3.7)[n], x=(.55, 1.1), y=(1, 1)), bob(.02, 0, 3.1 + n)])
        place('paths', f'path_{kind}_{n+1}', dict(moon=12.75, sun=13.)[kind], -2.0, depth=0, phase=n * .33)

# ---- red Fuji
RED = dict(fuji='b4523a', far1='843c3c', far3='d67c50', snow='fdebcc', cloud2='eab890')
for k, v in RED.items(): PAL[f'dawn_{k}'] = '#' + v
a = fuji(); a.items = [(k, d, c and f'dawn_{c}', w, t) for k, d, c, w, t in a.items]
part('fuji_red', a, weight=1.5, fade=('y', .10, 1.45))
q = next(q for q in STREET if q['part'] == 'fuji'); place('dawn', 'fuji_red', q['x'], q['y'], q['depth'], scale=q['scale'])

# ---- fireworks, a little smaller than in the story
for i, art in FIRE.items(): part(f'firework_{i}', Art().add(art, 0, 0, .62))
part('firework_spark', Art().fill(taper([(0, 0), (0, 34), (0, 74)], [7, 4, .6]), 'glow_fire1', 0).ell(0, 0, 5, 5, 'glow_hot', 0))

# ---- gold that catches the light. The places lie on the cracks themselves.
part('gleam', Art().fill('M0,-30L3.4,-3.4L17,0L3.4,3.4L0,30L-3.4,3.4L-17,0L-3.4,-3.4Z', 'glow_gold1', 0).ell(0, 0, 4.6, 4.6, 'white', 0))
r = random.Random(11)
for q in STREET:
    if not q.get('mended') or q.get('depth', 1) != 1 or q['part'] not in DRAWN: continue
    seams = [[tuple(map(float, p.split(','))) for p in re.findall(r'-?[\d.]+,-?[\d.]+', d)] for k, d, c, w, t in DRAWN[q['part']]['art'].items if k == 'fill' and c == 'glow_gold' and w == .42 and not t.strip()]
    s, g = q.get('scale', 1) / UNIT, -1 if q.get('flip') else 1
    for seam in r.sample(seams, min(3, len(seams))):
        x, y = seam[r.randrange(len(seam) // 2)]; place('gleams', 'gleam', q['x'] + g * x * s, q['y'] + y * s, scale=r.uniform(.6, 1), phase=r.random()); PLACES['gleams'][-1].update(repair=q['repair'], mended=True)
VILLAGE = dict(PARTS), dict(PLACES); PARTS.clear(); PLACES.clear()

# ---- what lamps throw on the walls of each place
def turned(points, g): c, s = math.cos(g), math.sin(g); return [(x * c - y * s, x * s + y * c) for x, y in points]
def cedar(r, a):                                                 # the shade of leaves
    for _ in range(9): x, y = r.gauss(0, 34), r.gauss(0, 30); q = r.uniform(7, 17); a.fill(path(blob(r.randrange(999), q, q * r.uniform(.6, .9), .12) + [x, y]) + 'Z', r.choice(LIGHT), 0)
def ice(r, a):                                                   # long splinters, each split into three colours
    for _ in range(4):
        x, y, g, L, w = r.gauss(0, 26), r.gauss(0, 26), r.uniform(-.5, -.2), r.uniform(34, 62), r.uniform(5, 9)
        for j, c in enumerate(LIGHT): a.poly([(x + u, y + v) for u, v in turned([(-L, (j - 1) * w), (0, (j - 1.5) * w * 1.3), (L, (j - 1) * w * .6), (0, (j - .5) * w * 1.3)], g)], c, 0)
def rose(r, a):                                                  # stars and drops cut in brass
    for i in range(7):
        g = i * math.tau / 6; x, y = (0, 0) if i == 6 else (52 * math.cos(g), 46 * math.sin(g)); q = 21 if i == 6 else r.uniform(9, 13); n = 16 if i == 6 else 8
        a.poly([(x + q * (1 if j % 2 == 0 else .52) * math.cos(j * math.tau / n), y + q * (1 if j % 2 == 0 else .52) * math.sin(j * math.tau / n)) for j in range(n)], LIGHT[i % 3], 0)
def red(r, a):                                                   # the shade of dry grass
    for _ in range(8): x, y = r.gauss(0, 34), r.gauss(0, 26); L = r.uniform(18, 40); a.fill(taper(curve((x - L, y + L * .35), (x - L * .3, y - 2), (x + L * .3, y - L * .2), (x + L, y - L * .28)), 8 * np.sin(np.linspace(.1, 3.04, 24))), r.choice(LIGHT), 0)
def sea(r, a):                                                   # the net that water throws
    P = np.array([(x * 40 + (y % 2) * 20 + r.uniform(-11, 11), y * 34 + r.uniform(-9, 9)) for y in range(-3, 4) for x in range(-3, 4)])
    from scipy.spatial import Voronoi
    v = Voronoi(P)
    for i, j in v.ridge_vertices:
        if min(i, j) < 0: continue
        p, q = v.vertices[i], v.vertices[j]; m = (p + q) / 2; far = np.hypot(m[0] / 78, m[1] / 62)
        if far > 1: continue
        mid = m * (1 - .06) ; a.fill(taper(curve(p, p * .5 + mid * .5, mid * .5 + q * .5, q, n=10), 7.5 * (1 - far ** 3) * (.55 + .45 * np.abs(np.linspace(-1, 1, 10)))), LIGHT[1], 0); a.fill(taper(curve(p, p * .5 + mid * .5, mid * .5 + q * .5, q, n=10), [2.6] * 10), LIGHT[0], 0)
for name, draw, colours, alpha, beam in (('cedar', cedar, ('2c6a5c', '3c7c60', '24566a'), .52, 'f4f0b0'), ('ice', ice, ('3c9cbc', 'f8f0c8', 'c8709c'), .72, 'b4ecd4'), ('rose', rose, ('d8862c', '2c8c8c', 'c04c44'), .68, 'fffbe4'),
                                 ('red', red, ('7c3040', '8c4038', '6c2c48'), .52, 'fff0c0'), ('sea', sea, ('f0fce8', '2c8890', '2c8890'), .74, 'd4f8e8')):
    LIGHT = [thin(f'spot_{name}{i}', c, alpha) for i, c in enumerate(colours)]
    for n in range(3): a = Art(); draw(random.Random(40 + n), a); part(f'spot_{name}_{n+1}', a, motion=[sway(5, 7.3 + n), bob(.05, .03, 4.9 + n, 6.7)])
    a = Art()                                                    # at half its size, for there is nothing sharp in it
    for x, w, L in ((0, 34, 330), (46, 15, 290), (70, 7, 240)): a.fill(f'M{x},0h{w}L{x + w * 1.7 - 96},{L}h{-w * 1.7}Z', thin(f'beam_{name}', beam, .85), 0)
    part(f'beam_{name}', Art().add(a, 0, 0, .5), fade=('y', .12, 1))
CAVES = dict(PARTS), dict(PLACES)
if __name__ == '__main__':
    for folder, (parts, places) in (('VillageFlourishes', VILLAGE), ('CaveFlourishes', CAVES)): PARTS.clear(); PARTS.update(parts); PLACES.clear(); PLACES.update(places); export(f'{sys.argv[1]}/{folder}')
