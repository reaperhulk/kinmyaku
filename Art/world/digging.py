"""What flies, splits and shines when ground is dug. Usage: digging.py PARTSDIR      writes PARTSDIR/Digging and Assets/World/digging.json

Every part goes into the set Common, by its first word:
  bits_KIND_1..4    pieces that fly from the ground            powder_KIND_1..2  a puff of its dust
  split_KIND_1..3   cracks that light or colour changes        swing_1..3        the pale arc that a tool leaves, reaching to the right of the hand
  hit_1..3, hit_gold  a burst of cut strokes, shown for a tenth of a second and growing            sparkle_1..4   gold and gem light
  splash_1..4       a crown of water as four pictures in turn   splash_ring, splash_drop_1..3       ripple and drops
digging.json gives each ground its KIND of bits, powder and split (none means the plain crack_1..3), how fast its pieces fall (`fall`, tiles a second
squared), how high they jump (`jump`), how many (`count`) and how strongly it sparkles (`sparkle`, 0 to 1).
"""
from parts import *
from cedar_roots import blob, path
from variety import ring, leaf
PARTS.clear(); PLACES.clear()
PAL.update((k, '#' + v) for k, v in (p.split(':') for p in '''de1:cfb27c de2:a5875c de3:6e5a4c dr1:e08a50 dr2:b4502f dr3:7c3440 ds1:cdcba8 ds2:8fa9a6 ds3:44708c di1:eef2dc di2:a6d2d0 di3:5c9cb0
 dn1:fbf6e6 dn2:c8d6d0 db1:6a6876 db2:3c3f58 db3:20243e dd1:eccb90 dd2:d0a870 dd3:9c7c60 dc1:e6a682 dc2:bc6a5c dc3:7c4a64 dl1:f0e8cc dl2:c4c0a4 dl3:7c8c90 dg1:a8b870 dg2:648a58 dg3:2e5c58 da1:a8a498 da2:6c7680 da3:3c4a60'''.split()))
def shard(r, R, c, thin=1.0, n=5):
    """A broken piece: a face, a lit side and a dark side, so that it reads as solid while it turns."""
    t = np.sort(np.linspace(0, 6.283, n, endpoint=False) + r.uniform(0, 1) + np.array([r.uniform(-.34, .34) for _ in range(n)])); p = np.array([(math.cos(k) * R * r.uniform(.82, 1.12), math.sin(k) * R * thin * r.uniform(.82, 1.12)) for k in t]); m = np.array([r.uniform(-.2, .2) * R, r.uniform(-.2, .2) * R * thin]); a = Art().poly(p, c[1])
    k = int(np.argmin((p[:, 0] + p[:, 1]) + (np.roll(p, -1, 0)[:, 0] + np.roll(p, -1, 0)[:, 1]))); j = (k + n // 2) % n
    a.poly([p[k], p[(k + 1) % n], m], c[0], .6); a.poly([p[j], p[(j + 1) % n], m], c[2], .6); return a
def clod(r, R, c, seed):
    p = blob(seed, R, R * .84, .16, 24, 5); a = Art().fill(path(p) + 'Z', c[1]); a.fill(path(p * .62 + [-R * .16, -R * .2]) + 'Z', c[0], 0); [a.ell(r.uniform(-.5, .5) * R, r.uniform(-.1, .5) * R, 2.2, 2, c[2], 0) for _ in range(3)]; return a
E_, RD, ST, IC, BA, SD, RO, LI, MO, AS = [(f'd{k}1', f'd{k}2', f'd{k}3') for k in 'ersibdclga']
def bits(kind, i, r):
    R = (15, 20, 25, 31)[i]; s = sum(map(ord, kind)) + i * 7
    if kind == 'soil': a = clod(r, R, E_, s); return a.fill(taper(curve((R * .5, 0), (R * .9, -6), (R * 1.2, 4), (R * 1.5, -8), n=10), np.linspace(4, 1, 10)), 'de3', .5) if i in (1, 3) else a
    if kind == 'red': return clod(r, R, RD, s) if i < 2 else shard(r, R, RD, .8)
    if kind == 'stone': return shard(r, R, ST, r.uniform(.7, 1), 5 + i % 2)
    if kind == 'dark': return shard(r, R, BA, r.uniform(.6, .9), 5 + i % 2)
    if kind == 'ice': a = shard(r, R * 1.15, IC, .42 + .1 * (i % 2), 6); return a.stroke(f'M{-R*.5:.1f},{-R*.1:.1f}L{R*.2:.1f},{-R*.16:.1f}', 'white', 2.4)
    if kind == 'snow': a = Art(); [a.ell(r.uniform(-.4, .4) * R, r.uniform(-.3, .3) * R, R * .6, R * .54, 'dn1', .7) for _ in range(3)]; return a.ell(0, 0, R * .6, R * .5, 'dn1', 0).ell(R * .1, R * .28, R * .5, R * .2, 'dn2', 0)
    if kind == 'ember': a = shard(r, R, BA, .85, 5); return a.fill(taper([(-R * .7, R * .1), (-R * .2, -R * .1), (R * .1, R * .16), (R * .7, -R * .08)], [2, 5, 5, 2]), 'glow_hot', .4)
    if kind == 'sand': a = Art(); [a.ell(r.gauss(0, R * .55), r.gauss(0, R * .45), q, q * .9, c, .4) for q, c in ((r.uniform(3, 6.4), r.choice(SD)) for _ in range(5 + 2 * i))]; return a
    if kind == 'rose': a = Art(); h = R * .34; [a.poly([(-R + r.uniform(0, 7) + 5 * k, (k - 1.5) * h), (R - r.uniform(0, 9) + 3 * k, (k - 1.5) * h - 3), (R - r.uniform(0, 7), (k - .5) * h), (-R + r.uniform(0, 7), (k - .5) * h + 1)], RO[(k + i) % 3], .6) for k in range(3)]; return a
    if kind == 'tile': c = ('teal', 'gold', 'white', 'red')[i]; q = R * .74; return Art().poly([(-q, -q * .9), (q * .9, -q), (q, q * .9), (q * .1, q * .7), (-q * .9, q)], c).fill(f'M{-q*.7:.0f},{-q*.62:.0f}H{q*.5:.0f}L{q*.3:.0f},{-q*.3:.0f}H{-q*.7:.0f}Z', 'dn1', 0)
    if kind == 'pale': return shard(r, R, LI, .85, 5) if i % 2 else Art().fill(f'M0,{R}C{-R*1.3},{R*.2} {-R},{-R} 0,{-R}C{R},{-R} {R*1.3},{R*.2} 0,{R}Z', 'dl1').line(''.join(f'M0,{R*.8:.0f}L{x*R:.0f},{-R*.7:.0f}' for x in (-.5, 0, .5)), .6)
    if kind == 'moss': return leaf(leaf(Art(), (0, R * .8), (-R * .8, 0), (-R * .5, -R), R * .5, 'dg2'), (0, R * .8), (R * .8, 0), (R * .6, -R * .8), R * .5, 'dg1') if i % 2 else clod(r, R, MO, s)
    if kind == 'ash': a = clod(r, R * .9, AS, s); return a
    if kind == 'gold': a = shard(r, R, ('glow_core', 'gold', 'gold2'), .6 + .1 * i, 5); return a
KINDS = dict(soil=E_, red=RD, stone=ST, dark=BA, ice=IC, snow=('dn1', 'dn1', 'dn2'), ember=BA, sand=SD, rose=RO, tile=LI, pale=LI, moss=MO, ash=AS, gold=('glow_core', 'gold', 'gold2'))
for kind, c in KINDS.items():
    r = random.Random(kind); [part(f'bits_{kind}_{i+1}', bits(kind, i, r)) for i in range(4)]
def powder(seed, c):
    """A rolling cloud of dust in the shape of the foam: round heads over a lit body, with one curl cut into it."""
    r = random.Random(seed); a = Art(); n = 7
    for i in range(n): t = i / n * 6.283 + r.uniform(-.2, .2); q = r.uniform(15, 23); a.ell(26 * math.cos(t), 20 * math.sin(t), q, q * .9, c[1] if math.sin(t) > .1 else c[0], .7)
    a.ell(0, 0, 27, 21, c[0], 0).ell(2, 9, 24, 12, c[1], 0); return a.stroke('M16,0C14,-18 -14,-18 -13,0C-12,10 2,10 3,3', c[2], 3)
POWDER = dict(soil=E_, red=RD, stone=ST, dark=('da2', 'db1', 'db2'), snow=('dn1', 'dn2', 'ds2'), sand=SD, rose=RO, pale=LI, moss=('dg1', 'dg2', 'dg3'), gold=('glow_core', 'gold', 'gold2'))
for kind, c in POWDER.items(): [part(f'powder_{kind}_{i+1}', powder(5 * i + len(kind), c)) for i in range(2)]
# ---- cracks: each step holds the one before it, so that a block seems to split further
def split(n, seed, rays, wide, inks, stiff=0, rim=None):
    r = random.Random(seed); a = Art(); L = []
    for i in range(rays):
        t = i / rays * 6.283 + r.uniform(-.28, .28); far = r.uniform(.84, 1.12) * 66; p = [(0, 0)] + [(far * k / 5 * math.cos(t) + r.uniform(-1, 1) * (3 if stiff else 7), far * k / 5 * math.sin(t) + r.uniform(-1, 1) * (3 if stiff else 7)) for k in range(1, 6)]; b = r.choice((-1, 1)); q = t + b * (1.05 if stiff else .8); L.append((p, q, i))
    for ink, grow in ([(rim, 1.0)] if rim else []) + [(inks, 0)]:
        for p, q, i in L:
            if i >= rays * (.5 + .25 * (n - 1)): continue
            k = 2 + n if n < 3 else 6; k = min(6, k); w = np.array([1, .84, .66, .5, .32, .1])[-k:] * wide * (.62 + .2 * n); w[-1] = 1; w = w + grow * 5; a.fill(taper(p[:k], w), ink, 0)
            if n > 1 and k > 3: x, y = p[2 + i % 2]; a.fill(taper([(x, y), (x + 13 * math.cos(q), y + 13 * math.sin(q)), (x + 25 * math.cos(q + .2), y + 25 * math.sin(q + .2))], np.array([.55, .4, .12]) * wide + grow * 5), ink, 0)
    return a
SPLIT = dict(ice=(6, 7, 'white', 1, 'di3'), pale=(7, 8, 'ds3', 0, None), ember=(7, 9, 'glow_hot', 0, 'db3'), gold=(7, 9, 'glow_core', 0, 'gold2'), dark=(6, 9, 'db3', 1, 'da2'), red=(7, 9, 'dr3', 0, None))
for kind, (rays, wide, ink, stiff, rim) in SPLIT.items(): [part(f'split_{kind}_{n}', split(n, len(kind) * 3 + rays, rays, wide, ink, stiff, rim)) for n in (1, 2, 3)]
# ---- tool, blow and light
def swing(R, a0, a1, w, tails):
    A = Art(); t = np.radians(np.linspace(a0, a1, 40)); k = np.linspace(0, 1, 40); A.fill(taper(np.c_[R * np.cos(t), R * np.sin(t)], w * np.sin(k * 3.0416 + .05) * (k * .7 + .5)), 'foam', .8)
    for d, u, v in tails: m = slice(int(u * 40), int(v * 40)); q = t[m]; A.fill(taper(np.c_[(R - d) * np.cos(q), (R - d) * np.sin(q)], 6 * np.sin(np.linspace(.05, 3.09, len(q)))), 'foam2', .4)
    return A
part('swing_1', swing(118, -78, 40, 26, ((25, .3, .9), (39, .5, .95)))); part('swing_2', swing(112, 6, 118, 26, ((25, .2, .8), (38, .4, .9)))); part('swing_3', swing(112, -150, -34, 26, ((25, .2, .8), (38, .4, .9))))
def burst(seed, n, R0, R1, c, wide=7):
    r = random.Random(seed); a = Art()
    for i in range(n): t = i / n * 6.283 + r.uniform(-.12, .12); u, v = R0 * r.uniform(.8, 1.2), R1 * (1 if i % 2 else .66) * r.uniform(.86, 1.1); a.fill(taper([(u * math.cos(t), u * math.sin(t)), ((u + v) / 2 * math.cos(t), (u + v) / 2 * math.sin(t)), (v * math.cos(t), v * math.sin(t))], [1.5, wide * (1 if i % 2 else .7), 1]), c, .7)
    return a
for i, (n, a, b) in enumerate(((9, 16, 58), (11, 22, 72), (13, 28, 88))): part(f'hit_{i+1}', burst(i + 2, n, a, b, 'foam', 7 + i))
part('hit_gold', burst(9, 14, 24, 86, 'glow_hot', 8))
def star(p, thin, c, core=True): a = Art().fill('M' + 'L'.join(f'{(R if i % 2 == 0 else R * thin) * math.cos(i / (2 * p) * 6.283 - 1.571):.1f},{(R if i % 2 == 0 else R * thin) * math.sin(i / (2 * p) * 6.283 - 1.571):.1f}' for R in (30,) for i in range(2 * p)) + 'Z', c, 0); return a.ell(0, 0, 4, 4, 'white', 0) if core else a
for i, a in enumerate((star(4, .16, 'glow_core'), star(8, .3, 'glow_hot'), Art().ell(0, 0, 7, 7, 'glow_core', 0).fill(ring(0, 0, 17, 14.4), 'glow_hot', 0), Art().fill(taper([(0, -30), (0, 0), (0, 30)], [1, 6, 1]), 'glow_core', 0))): part(f'sparkle_{i+1}', a)
# ---- water
def crown(h, w, fingers, body, seed, drops):
    """A crown of water: round tongues that lean outward, each with a drop at its tip."""
    r = random.Random(seed); a = Art()
    for back in (True, False):
        for i in range(fingers):
            s = (i + (.5 if back else 0)) / max(fingers - 1, 1) * 2 - 1
            if abs(s) > 1: continue
            x = s * w * .8; H = h * (1 - .3 * abs(s)) * r.uniform(.8, 1.1) * (.86 if back else 1); lean = s * w * .55 + r.uniform(-4, 4); c = curve((x * .8, 4), (x, -H * .4), (x + lean * .4, -H * .7), (x + lean, -H), n=22); a.fill(taper(c, np.interp(np.linspace(0, 1, 22), [0, .5, 1], [22, 11, 6]) * body), 'sea3' if back else 'foam', .8).ell(x + lean, -H, 7 * body ** .5, 8 * body ** .5, 'sea3' if back else 'foam', .8).ell(x + lean * .97, -H + 4, 3 * body, 6 * body, 'sea3' if back else 'foam', 0)
        if back: a.ell(0, 1, w * .84, 9 * body + 2, 'sea2', .8)
    a.fill(f'M{-w*.9:.0f},2C{-w*.5:.0f},{-14*body:.0f} {w*.5:.0f},{-14*body:.0f} {w*.9:.0f},2C{w*.5:.0f},{13*body:.0f} {-w*.5:.0f},{13*body:.0f} {-w*.9:.0f},2Z', 'foam', .8)
    [a.ell(r.uniform(-1, 1) * w * 1.1, -h * r.uniform(.9, 1.35), q, q * 1.1, 'foam', .6) for q in [r.uniform(3, 6) for _ in range(drops)]]; return a
for i, q in enumerate(((36, 26, 5, .8, 1, 0), (84, 42, 6, 1, 2, 3), (104, 58, 6, .72, 3, 6), (54, 72, 5, .42, 4, 7))): part(f'splash_{i+1}', crown(*q))
part('splash_ring', Art().stroke('M-60,0a60,13 0 1,0 120,0a60,13 0 1,0 -120,0', 'foam', 4).stroke('M-36,0a36,7.4 0 1,0 72,0a36,7.4 0 1,0 -72,0', 'foam2', 3))
for i, q in enumerate((5, 8, 11)): part(f'splash_drop_{i+1}', Art().fill(f'M0,{-q*2.2}C{q*.5},{-q} {q},{-q*.4} {q},{q*.2}A{q},{q} 0 1,1 {-q},{q*.2}C{-q},{-q*.4} {-q*.5},{-q} 0,{-q*2.2}Z', 'foam', .7).ell(q * .2, q * .4, q * .5, q * .4, 'sea3', 0))
# ---- which ground gives what: bits, powder, split, fall, jump, count, sparkle
G = {k: v for names, v in (
 ('soil frostroot strata', ('soil', 'soil', None, 17, 1, 7, 0)), ('clay tidemud', ('red', 'soil', None, 18, .8, 6, 0)), ('gravel', ('stone', 'soil', None, 18, 1.1, 10, 0)), ('stone wall1 wall2 cedarwall causeway drystone', ('stone', 'stone', None, 18, 1.1, 7, 0)), ('hard seamrock seamwall', ('dark', 'stone', 'dark', 19, 1.1, 7, .1)),
 ('ice icewall bluewall', ('ice', 'snow', 'ice', 16, 1.3, 9, .7)), ('snow', ('snow', 'snow', None, 11, .8, 9, .2)), ('basalt basaltwall meltstone', ('dark', 'dark', 'dark', 19, 1, 7, 0)), ('ember', ('ember', 'dark', 'ember', 15, 1.3, 9, .5)), ('ash', ('ash', 'dark', 'dark', 9, .7, 8, 0)),
 ('rose rosewall tombwall glyphwall', ('rose', 'rose', None, 17, 1, 7, 0)), ('zellige mosaic', ('tile', 'pale', 'pale', 17, 1.2, 9, .3)), ('sand mudbrick', ('sand', 'sand', None, 14, .8, 11, .1)), ('redsand', ('sand', 'red', None, 14, .8, 11, .1)), ('redearth redwall ochre rootwall baobab', ('red', 'red', 'red', 17, 1, 7, 0)), ('quartz opal', ('red', 'red', 'pale', 17, 1.1, 8, .8)),
 ('fossil limestone coralrock seawall', ('pale', 'pale', 'pale', 17, 1, 7, .1)), ('mossbank grottowall', ('moss', 'moss', None, 14, .9, 8, 0)), ('goldreef', ('gold', 'gold', 'gold', 15, 1.2, 9, 1))) for k in names.split() for v in [v]}
if __name__ == '__main__':
    export(f'{sys.argv[1]}/Digging'); root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../Assets/World'); grounds = json.load(open(root + '/Ground/materials.json')); assert grounds.keys() == G.keys(), grounds.keys() ^ G.keys()
    for k, (b, p, s, *_) in G.items(): assert f'bits_{b}_1' in PARTS and f'powder_{p}_1' in PARTS and (s is None or f'split_{s}_1' in PARTS), k
    json.dump({k: dict(zip(('bits', 'powder', 'split', 'fall', 'jump', 'count', 'sparkle'), G[k])) for k in grounds}, open(root + '/digging.json', 'w'), indent=1)
