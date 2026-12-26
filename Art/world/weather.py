"""The village by time of day and in weather. Usage: weather.py PARTSDIR      writes PARTSDIR/Weather, PARTSDIR/VillageSnow and Assets/World/skies.json

Weather holds what falls, what shines and what grows: rain, snow, petals and leaves, the sun and moons, stars, storm clouds, a rainbow,
puddles, and cherry and maple trees. VillageSnow holds snow that lies on the street: snow_NAME fits the building NAME exactly (same pivot, same
scale; in the scene street_snow `over` is the number of the street placement it is drawn right after, and `rides` the tag it moves with), and snow_pine_pad_N sits on a pine pad. Load only the one that is needed.
skies.json has the inks of each hour: `sky` as (height from 0 at the top to 1 at the ground, colour), `light` that multiplies the street,
`far` that multiplies things with depth below 1, `lamps` from 0 to 1 for glowing paper, and `haze` as a colour and how much of it covers far things.
FALLING says how each thing falls: tiles a second to the right and down, how many on a screen 8 tiles wide, and how it turns.
weather_play.py shows all of it moving.
"""
import street as R
from parts import *
from cedar_roots import blob, path
VILLAGE, STREET = dict(PARTS), list(PLACES['street']); PARTS.clear(); PLACES.clear()
from variety import limb, leaf, flower, ring
from cedar_roots import blob
PARTS.clear(); PLACES.clear(); PAL.update(sakura1='#fbe4e2', sakura2='#f3bcc4', sakura3='#d98a9c', snow1='#fbf8f0', snow2='#c3d2d6')
SKIES = dict(
 evening=dict(sky=[(0, '234a70'), (.07, '3c6484'), (.24, 'a9b2a0'), (.36, 'dccda2'), (.55, 'd6c79e'), (.74, '9ba59c'), (.90, '5f7a88'), (1, '5f7a88')], light='ffffff', far='ffffff', lamps=1, haze=('dccda2', 0)),
 dawn=dict(sky=[(0, '3c4c7c'), (.10, '6c6c94'), (.28, 'c88c94'), (.44, 'eab48c'), (.60, 'f6d8a4'), (.80, 'd8b8a0'), (1, '94909c')], light='f2dcd4', far='f4d4cc', lamps=.7, haze=('f0c4a0', .22)),
 day=dict(sky=[(0, '3f7ca4'), (.12, '6aa0b4'), (.34, 'a8c8bc'), (.56, 'dce0c0'), (.78, 'e8dfb8'), (1, 'a8bcb0')], light='fffaf0', far='f6fcf8', lamps=.12, haze=('d8e0c4', .12)),
 dusk=dict(sky=[(0, '2c2c5c'), (.10, '54407c'), (.26, '9c5474'), (.42, 'd87858'), (.58, 'f0a860'), (.76, 'c88878'), (1, '64587c')], light='ecc0ac', far='e0a89c', lamps=1, haze=('d88468', .18)),
 night=dict(sky=[(0, '0c1838'), (.18, '14284e'), (.45, '243f68'), (.70, '3c5c7c'), (1, '2c4a6a')], light='7c90b8', far='6c84ac', lamps=1, haze=('2c4c74', .25)),
 rain=dict(sky=[(0, '34445c'), (.16, '4c6074'), (.40, '788c90'), (.66, 'a0aca0'), (1, '6c8088')], light='b4c0c4', far='a4b4b8', lamps=.9, haze=('8c9c9c', .42)),
 snow=dict(sky=[(0, '5c7488'), (.18, '8498a4'), (.44, 'b8c4bc'), (.70, 'dcdcc8'), (1, 'b4c0bc')], light='dce4e4', far='d4e0e0', lamps=1, haze=('ccd4c8', .40)),
 blossom=dict(sky=[(0, '5c8cac'), (.14, '90b0b8'), (.36, 'd4ccc0'), (.56, 'f0d4c4'), (.78, 'ecdcc0'), (1, 'b4b8b0')], light='fff4ec', far='fcecec', lamps=.25, haze=('f0d0c4', .20)),
 autumn=dict(sky=[(0, '4c7494'), (.16, '88a0a0'), (.40, 'd4c49c'), (.60, 'ecc88c'), (.80, 'd8b48c'), (1, '988c84')], light='fff0d8', far='f8e4c8', lamps=.4, haze=('e8c898', .20)))
FALLING = dict(
 rain=dict(parts=['rain_1', 'rain_2', 'rain_3'], right=-2.2, down=15, count=70, lean=8.3, turns=0),
 snow=dict(parts=['snow_flake_1', 'snow_flake_2', 'snow_flake_3', 'snow_flake_4'], right=.35, down=.9, count=80, sway=.35, turns=.1),
 blossom=dict(parts=['petal_1', 'petal_2', 'petal_3', 'petal_4'], right=.9, down=.7, count=46, sway=.5, turns=.35),
 autumn=dict(parts=['fall_leaf_1', 'fall_leaf_2', 'fall_leaf_3', 'fall_leaf_4'], right=.7, down=.9, count=26, sway=.6, turns=.3))

# ---- what falls
for i, L in enumerate((120, 200, 290)): part(f'rain_{i+1}', Art().fill(taper([(0, -L / 2), (0, 0), (0, L / 2)], [1, 2.6, 1.6]), ('foam2', 'dark', 'dark')[i], 0))
part('rain_splash', Art().fill(taper(curve((-2, 0), (-8, -12), (-16, -14), (-22, -6), n=12), np.linspace(4, 1.4, 12)), 'foam', .5).fill(taper(curve((2, 0), (8, -14), (16, -16), (24, -7), n=12), np.linspace(4, 1.4, 12)), 'foam', .5).ell(0, -15, 3, 3.6, 'foam', .5), motion=[squash(.42, x=(.4, 1.1), y=(.1, 1.1))])
part('ripple', Art().stroke('M-24,0a24,5.6 0 1,0 48,0a24,5.6 0 1,0 -48,0', 'foam', 2.4).stroke('M-12,0a12,2.8 0 1,0 24,0a12,2.8 0 1,0 -24,0', 'foam2', 2), motion=[squash(.8, x=(.2, 1.15), y=(.2, 1.15))])
for i, w in enumerate((120, 200)): part(f'puddle_{i+1}', Art().fill(path(blob(3 + i, w / 2, 8, .10, lobes=4)) + 'Z', 'sea2', .8).fill(path(blob(5 + i, w / 3.2, 3.4, .1) + [-w * .06, -1]) + 'Z', 'sea3', 0))
part('snow_flake_1', Art().ell(0, 0, 5, 5, 'snow1', .4)); part('snow_flake_2', Art().ell(0, 0, 8, 7.4, 'snow1', .5)); part('snow_flake_3', Art().ell(-4, 2, 8, 7, 'snow1', .5).ell(5, -3, 8, 8, 'snow1', .5).ell(0, 0, 7, 7, 'snow1', 0))
a = Art(); [a.fill(taper([(0, 0), (16 * math.cos(t), 16 * math.sin(t))], [4, 2.4]), 'snow1', .5) for t in np.linspace(0, 6.283, 7)[:-1]]; [a.ell(16 * math.cos(t), 16 * math.sin(t), 3, 3, 'snow1', .4) for t in np.linspace(0, 6.283, 7)[:-1]]; part('snow_flake_4', a.ell(0, 0, 3, 3, 'snow1', 0))
PETAL = 'M0,12C-12,4 -11,-10 -4,-14L0,-9L4,-14C11,-10 12,4 0,12Z'
for i, (c, x, y) in enumerate((('sakura2', 1, 1), ('sakura1', 1, .8), ('sakura1', .8, 1), ('sakura3', .45, 1))): b = Art().fill(PETAL, c, .6).line('M0,9V-3', .4); part(f'petal_{i+1}', Art().add(b, 0, 0, .9) if x == 1 else Art().fill(f'M0,11C{-12*x},4 {-11*x},-9 0,-13C{11*x},-9 {12*x},4 0,11Z', c, .6))
MAPLE = 'M0,-20Q3,-12 4,-6L14,-14Q11,-6 8,-1L20,2Q12,5 7,5L10,14Q5,11 0,8Q-5,11 -10,14L-7,5Q-12,5 -20,2L-8,-1Q-11,-6 -14,-14L-4,-6Q-3,-12 0,-20Z'
part('fall_leaf_1', Art().fill(MAPLE, 'red', .7).stroke('M0,-8V24', 'red2', 2)); part('fall_leaf_2', Art().fill(MAPLE, 'orange', .7).stroke('M0,-8V24', 'cu3', 2)); a = Art().fill('M0,14C-8,8 -20,2 -18,-8C-10,-16 -4,-12 0,-6C4,-12 10,-16 18,-8C20,2 8,8 0,14Z', 'gold', .7).stroke('M0,-4V26', 'gold2', 2); part('fall_leaf_3', a); part('fall_leaf_4', leaf(Art(), (0, -18), (6, 0), (0, 18), 13, 'cu2').line('M0,-14Q4,0 0,16', .5))

# ---- what shines
part('sun', Art().ell(0, 0, 70, 70, 'red', .6)); part('sun_pale', Art().ell(0, 0, 62, 62, 'white', .5)); part('moon_new', Art().fill('M18,-62C-26,-52 -52,-16 -40,22C-30,54 8,70 42,56C2,54 -22,28 -20,-6C-18,-32 -2,-52 18,-62Z', 'moon', .6)); part('moon_halo', Art().fill(ring(0, 0, 104, 100), 'moon', 0).fill(ring(0, 0, 134, 131.5), 'moon', 0), motion=[squash(9, x=(.985, 1.015), y=(.985, 1.015))])
for i in range(3): r = random.Random(20 + i); a = Art(); [a.fill(f'M{x},{y-q}L{x+q*.24},{y-q*.24}L{x+q},{y}L{x+q*.24},{y+q*.24}L{x},{y+q}L{x-q*.24},{y+q*.24}L{x-q},{y}L{x-q*.24},{y-q*.24}Z', 'glow_core', 0) if q > 6 else a.ell(x, y, q * .4, q * .4, 'white', 0) for x, y, q in ((r.uniform(-260, 260), r.uniform(-110, 110), r.choice((4, 4.6, 5.4, 7, 9))) for _ in range(15))]; part(f'stars_{i+1}', a, motion=[])
part('twinkle', Art().fill('M0,-15L3,-3L15,0L3,3L0,15L-3,3L-15,0L-3,-3Z', 'glow_core', 0), motion=[squash(2.7, x=(.2, 1), y=(.2, 1))])
a = Art(); part('falling_star', a.fill(taper([(-150, -60), (-70, -28), (0, 0)], [.6, 3, 7]), 'glow_core', 0).ell(0, 0, 5, 5, 'white', 0))
a = Art(); [a.fill(taper([(520 * math.cos(t) * k, -500 * math.sin(t) * k) for t in np.linspace(.02, 3.12, 60)], [24] * 60), c, 0) for k, c in ((1, 'coral'), (.954, 'gold1'), (.908, 'cham1'), (.862, 'sea3'), (.816, 'am1'))]; part('rainbow', a, fade=('y', .75, .35))
def storm(seed, w, rows):
    r = random.Random(seed); a = Art(); top = 0
    for j in range(rows):
        y = -j * 34; ww = w * (1 - .22 * j); n = max(3, int(ww / 46))
        for i in range(n): x = (i + .5) / n * ww - ww / 2 + r.uniform(-8, 8); q = r.uniform(30, 42) * (1 - .4 * abs(x) / ww); a.ell(x, y, q, q * .72, ('ag3', 'stone2')[j % 2], .8).fill(f'M{x-q*.6},{y-q*.2}C{x-q*.4},{y-q*.6} {x+q*.1},{y-q*.66} {x+q*.3},{y-q*.5}C{x},{y-q*.4} {x-q*.3},{y-q*.2} {x-q*.6},{y-q*.2}Z', 'stone', 0)
        a.fill(f'M{-ww/2},{y}H{ww/2}V{y+20}H{-ww/2}Z', ('ag3', 'stone2')[j % 2], 0)
    return a.fill(f'M{-w/2-20},14H{w/2+20}C{w/2},30 {w/4},24 0,30C{-w/4},24 {-w/2},30 {-w/2-20},14Z', 'stone2', .7)
for i, (w, n) in enumerate(((420, 2), (560, 3))): part(f'storm_cloud_{i+1}', storm(5 + i, w, n), motion=[drift(.10 + .05 * i, 30), bob(0, .03, 6.1 + i)])
part('lightning', Art().fill('M10,-150L-34,-20L-6,-24L-40,110L34,-52L6,-46L44,-150Z', 'glow_hot', .8))

# ---- cherry and maple, built as the pine is: a trunk, and heads of blossom that ride on it
def bough(seed, c1='bark', c2='bark2'):
    a = Art(); c = np.concatenate([curve((0, 8), (-16, -60), (26, -110), (4, -180)), curve((4, -180), (-10, -230), (26, -260), (18, -310))[1:]])
    for q, w in (((-2, -110, -130, -196), 17), ((10, -140, 128, -226), 17), ((0, -210, -84, -292), 12), ((12, -236, 96, -310), 12)): a.fill(taper(curve(q[:2], (q[0] * .6 + q[2] * .4, q[1] - 34), (q[0] * .3 + q[2] * .7, q[3] + 30), q[2:]), np.linspace(w, 4, 24)), c1, .9)
    a.fill(taper(c, np.linspace(42, 9, len(c))), c1); a.fill(taper(c + [7, 0], np.linspace(14, 2, len(c))), c2, 0); [a.line(f'M{c[i][0]-12:.0f},{c[i][1]:.0f}q8,5 18,1', .7) for i in range(4, 26, 3)]; return a
def head(seed, w, h, cols, dot, shape):
    """A cloud of blossom or leaves: scalloped rounds in three tones with loose flowers at the rim."""
    r = random.Random(seed); a = Art(); P = [(r.gauss(0, w * .25), r.gauss(0, h * .24)) for _ in range(20)]; P.sort(key=lambda q: -q[1])
    [a.fill(path(blob(seed * 31 + i, 33, 27, .12, 28, 7) + [x, y]) + 'Z', cols[min(2, int((i + r.random() * 5) / 9))], .65) for i, (x, y) in enumerate(P)]
    for _ in range(26): t = r.uniform(0, 6.283); k = r.uniform(.15, 1.02); x, y = w * .56 * k * math.cos(t), h * .58 * k * math.sin(t); flower(a, x, y, r.uniform(7, 10), dot, 5, 'red2') if shape == 'flower' else a.add(Art().fill(MAPLE, r.choice(dot), .5), x, y, .6, False, r.uniform(0, 90))
    return a
HEADS = ((190, 110), (150, 96), (120, 80)); AT = ((1, -118, -206), (2, 118, -236), (3, -66, -300), (2, 60, -326), (1, 6, -262))
for kind, cols, dot, shape in (('cherry', ('sakura3', 'sakura2', 'sakura1'), 'white', 'flower'), ('maple', ('red2', 'red', 'orange'), ('gold', 'orange', 'red'), 'leaf')):
    part(f'{kind}_trunk', bough(1), motion=[bend(.02, 6.9, 2)]); [part(f'{kind}_head_{i+1}', head(3 + i, w, h, cols, dot, shape), motion=[sway(1.5, 4.7 + i), bob(.015, .02, 4.7 + i)], gust=True) for i, (w, h) in enumerate(HEADS)]
    part(f'{kind}_branch', Art().fill(taper(curve((0, 0), (60, 10), (120, -10), (190, 30)), np.linspace(15, 3, 24)), 'bark').add(head(9, 110, 60, cols, dot, shape), 90, 4).add(head(11, 90, 56, cols, dot, shape), 176, 30, .9), motion=[bend(.04, 4.4, 1.6, .1, 'x')], gust=True)
    a = Art(); r = random.Random(4); [a.add(Art().fill(PETAL if shape == 'flower' else MAPLE, r.choice(cols), .6), r.gauss(0, 62), -5 * r.random(), .62, False, r.uniform(0, 180)) for _ in range(34)]; part(f'{kind}_drift', a)
def put_tree(scene, kind, x, y, s, flip=False):
    f_ = -1 if flip else 1; t = f'{kind}{x}'; place(scene, f'{kind}_trunk', x, y, scale=s, flip=flip, tag=t); [place(scene, f'{kind}_head_{n}', x + f_ * dx * s / UNIT, y + dy * s / UNIT, scale=s, flip=flip, parent=t) for n, dx, dy in AT]; place(scene, f'{kind}_drift', x, y + .02, scale=s)
TREES = [(x, -1.53, z, i % 3 == 1) for i, (x, z) in enumerate(((-12.4, .95), (-7.6, .9), (-1.5, .95), (2.3, .9), (9.2, 1.05), (12.4, .95), (22.2, .95), (32.4, .9), (35.6, .84), (41.3, .95), (50., 1.05), (53.7, .9), (60., .9), (68.7, 1.), (72.6, .95), (79., 1.)))]
TREES += [(x, .02, z, i % 2 == 1) for i, (x, z) in enumerate(((-38.1, .95), (-30.3, .9), (-25.6, .8), (-18.9, .8), (6.4, .82), (13.6, .72), (20.9, .8), (37.9, .72), (58.5, .8), (63.4, .72)))]
for kind in ('cherry', 'maple'): [put_tree(kind, kind, *q) for q in TREES]
def lies(x, room): return not any(a - room < x < b + room for a, b in R.OPEN)
for i, x in enumerate(np.arange(-39.7, 80, 3.7)):
    if lies(x, .55): place('puddles', f'puddle_{1 + i % 2}', x, .08); place('puddles', 'ripple', x + .1, .08, scale=.8, phase=(i * .37) % 1); place('puddles', 'ripple', x - .2, .09, scale=.5, phase=(i * .61) % 1)
for i in range(9): place('stars', f'stars_{1 + i % 3}', 2 + i * 3.6, -4.2 - .5 * (i % 2), depth=.02 + 1e-3 * i); place('stars', 'twinkle', 3.1 + i * 3.4, -3.9 - .7 * ((i * 2) % 3) / 2, depth=.02, phase=(i * .37) % 1, scale=.8)
WEATHER = dict(PARTS), dict(PLACES); PARTS.clear(); PLACES.clear()

# ---- snow that lies on the street
def caps(p, seed, thick=15, low=-30):
    """Snow for every part of a drawing that faces up, found from the drawing itself."""
    s = .5; R_ = 520; m = raster(Art().add(p['art'], R_ * s, R_ * s, s), (int(2 * R_ * s),) * 2, PAL)[..., 3] > .5; a = Art(); r = random.Random(seed); n = 0
    tops = np.full(m.shape[1], -1); has = m.any(0); tops[has] = np.argmax(m[:, has], 0); run = []
    def lay(run):
        nonlocal n
        x = np.array([q[0] for q in run]) / s - R_; y = np.array([q[1] for q in run]) / s - R_; w = x[-1] - x[0]
        if w < 15: return
        k = np.sin(np.linspace(.04, 3.1, len(x))) ** .42; t = min(thick, w * .24); lump = 1 + .22 * np.sin(x / 13 + seed) + .14 * np.sin(x / 5.3 + seed * 2); y = np.convolve(np.pad(y, 3, 'edge'), np.ones(7) / 7, 'valid'); slope = np.gradient(y, x); drip = np.maximum(0, np.sin(x / 9 + seed)) * t * .36
        a.poly([*zip(x, y - t * k * lump * .72 + 1), *zip(x[::-1], (y + t * k * .42 + drip * k + 1)[::-1])], 'snow1', .7); a.fill(taper([*zip(x[2:-2], (y + t * k * .22)[2:-2])], 3.4 * k[2:-2]), 'snow2', 0) if len(x) > 14 else None; n += 1
    for i in range(m.shape[1]):
        if tops[i] < 0 or tops[i] / s - R_ > low or (run and abs(tops[i] - run[-1][1]) > 2.4): lay(run) if len(run) > 3 else None; run = []
        if tops[i] >= 0 and tops[i] / s - R_ <= low: run.append((i, tops[i]))
    if len(run) > 3: lay(run)
    return a if n else None
seen = {}
for i, q in enumerate(STREET):
    n = q['part']; standing = q.get('depth', 1) >= .8
    if standing and (n.endswith(('_broken', '_mended', '_worn', '_ruin', '_home')) or n.startswith('pine_pad') or n in ('bush_1', 'bush_2', 'torii', 'stone_lantern', 'stone_lamp', 'little_torii', 'jizo', 'camellia', 'hydrangea', 'woodpile', 'barrels', 'crates', 'handcart', 'notice_board', 'sea_light')) and n not in seen: a = caps(VILLAGE[n], len(seen) + 1, *((15, -30) if n[:4] != 'pine' else (20, 20))); seen[n] = a; a and part(f'snow_{n}', a, motion=VILLAGE[n]['motion'], gust=VILLAGE[n]['gust'])
for i, q in enumerate(STREET):
    if seen.get(q['part']): o = {k: v for k, v in q.items() if k not in ('tag', 'parent')}; PLACES.setdefault('street_snow', []).append({**o, 'part': 'snow_' + q['part'], 'over': i, **({'rides': q['parent']} if 'parent' in q else {})})
def drift_(seed, w, h): x = np.linspace(-1, 1, 50); r = random.Random(seed); y = -h * np.maximum(np.cos(x * 1.5707), 0) ** .7 * (1 + .16 * np.sin(5 * x + seed)); a = Art().poly([*zip(x * w / 2, y + 3), (w / 2, 8), (-w / 2, 8)], 'snow1'); m = slice(26, 47); return a.fill(taper([*zip(x[m] * w / 2, y[m] * .55 + 3)], np.sin(np.linspace(.1, 3, 21)) * h * .3), 'snow2', 0)
for i, (w, h) in enumerate(((130, 20), (230, 30), (360, 26))): part(f'snow_drift_{i+1}', drift_(i + 1, w, h))
part('snow_ground', Art().poly([(x, -9 - 4 * math.sin(x / (3 * UNIT) * 6.283) - 2.4 * math.sin(x / UNIT * 6.283 + 1)) for x in np.linspace(-20, 6 * UNIT + 20, 200)] + [(6 * UNIT + 20, 8), (-20, 8)], 'snow1').fill(taper([(x, 3 + 1.5 * math.sin(x / UNIT * 6.283)) for x in np.linspace(-20, 6 * UNIT + 20, 100)], [4] * 100), 'snow2', 0), period=6 * UNIT)
part('eave_icicles', Art()); [PARTS['eave_icicles']['art'].fill(f'M{x-6},-5L{x},{L}L{x+6},-5Z', 'ice1', .6) for x, L in ((-52, 20), (-38, 34), (-24, 16), (-9, 42), (6, 24), (20, 36), (35, 14), (49, 28))]
part('snow_rabbit', Art().fill('M-38,5C-42,-24 -14,-34 8,-32C30,-30 42,-14 38,5Z', 'snow1').fill('M12,-30C2,-50 -10,-58 -20,-54C-20,-42 -6,-32 6,-26ZM22,-28C18,-46 10,-58 -2,-60C-4,-46 6,-34 16,-26Z', 'leaf', .8).ell(26, -14, 3.4, 3.4, 'red', .5).fill('M-38,5C-41,-12 -34,-22 -24,-27C-28,-12 -14,0 4,5Z', 'snow2', 0))
part('snow_pair', Art().ell(-22, -22, 26, 24, 'snow1').ell(-22, -58, 18, 17, 'snow1').ell(26, -14, 17, 16, 'snow1').ell(26, -38, 12, 11, 'snow1').fill('M-40,-48C-30,-40 -14,-40 -4,-48L-4,-40C-14,-34 -30,-34 -40,-40Z', 'red', .7).fill('M14,-32C20,-26 32,-26 38,-32L38,-26C32,-21 20,-21 14,-26Z', 'streak', .7).ell(-27, -62, 2, 2.4, 'dark', 0).ell(-17, -62, 2, 2.4, 'dark', 0).ell(22, -40, 1.6, 2, 'dark', 0).ell(30, -40, 1.6, 2, 'dark', 0).fill('M-22,-58l12,3l-12,2Z', 'orange', .5).fill('M26,-37l8,2l-8,1Z', 'orange', .4))
place('street_ground_snow', 'snow_ground', 0, .06, repeat=True); [place('street_ground_snow', f'snow_drift_{1 + i % 3}', x, .08, scale=.8) for i, x in enumerate(np.arange(-40, 80, 2.9)) if lies(x, 1.1)]; [place('street_ground_snow', 'snow_rabbit', x, .05, scale=.6) for x in (-25.4, 9.05, 58.6)]; [place('street_ground_snow', 'snow_pair', x, .05, scale=.9) for x in (-3.9, 20.6, 37.9)]
SNOW = dict(PARTS), dict(PLACES)
if __name__ == '__main__':
    for folder, (parts, places) in (('Weather', WEATHER), ('VillageSnow', SNOW)): PARTS.clear(); PARTS.update(parts); PLACES.clear(); PLACES.update(places); export(f'{sys.argv[1]}/{folder}')
    json.dump(dict(skies={k: {**v, 'sky': [list(q) for q in v['sky']]} for k, v in SKIES.items()}, falling=FALLING), open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../Assets/World/skies.json'), 'w'), indent=1)
