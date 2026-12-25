"""The first scene, measured once and shared by every style: ground shape, materials, lamplight
and the placed drawings. Same layout, tile grid and lamp positions as Art/scripts/scene.py.

These are the buffers the game's renderer has each frame, so a style built from them can stay live
while the player digs and the lamp moves.
"""
import os, random
import numpy as np
from scipy.ndimage import gaussian_filter as G, distance_transform_edt as EDT, map_coordinates, zoom
from scipy.spatial import cKDTree
from draw import *
W, H = 1320, 2868; T = W / 9.4; X0, Y0 = 5.3, -5.3; f = np.float32
py, px = np.mgrid[0:H, 0:W].astype(f); wx, wy = px / T + X0, py / T + Y0
def X(x): return (x - X0) * T
def Y(y): return (y - Y0) * T
GROUND = int(Y(0))
def smooth(a, lo, hi): t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def noise(seed, s, ax=1., ay=1.):
    q = max(1, int(min(s * ax, s * ay) / 3)); sh = (H // q + 3, W // q + 3); a = G(np.random.default_rng(seed).standard_normal(sh).astype(f), (s * ay / q, s * ax / q)); a /= a.std()
    return zoom(a, q, order=1)[:H, :W] if q > 1 else a[:H, :W]
def fbm(seed, s, ax=1., ay=1., o=4): return sum(noise(seed + i, max(s / 2 ** i, 1), ax, ay) * .5 ** i for i in range(o)) / 1.4
def voronoi(seed, spacing, ax=1., ay=1., warp=0., ws=60, y0=0):
    """Distances to the two nearest points, the nearest point's number and the offset to it."""
    r = np.random.default_rng(seed); n = int(W * H / spacing ** 2 * 1.3); p = r.random((n, 2)) * [W * 1.14, H * 1.14] - [W * .07, H * .07]
    x = px + fbm(seed + 50, ws) * warp; y = py + fbm(seed + 60, ws) * warp
    d, i = cKDTree(p * [ax, ay]).query(np.stack([x * ax, y * ay], -1), k=2, workers=-1); return d[..., 0].astype(f), d[..., 1].astype(f), i[..., 0], x - p[i[..., 0], 0], y - p[i[..., 0], 1]

ROWS = '''
........................
sssssssss..sssssssssssss
sssccssss..ccsssssscssss
sscccccss..scccsscccccss
stccccccc..cccccccctttcc
cttccc.......cccccctttcc
ccccc.........ccBccctccc
ccctc.........ccccc....c
cccttccc...cccccc.......
cccctttc..ccccccc......c
tccccctc..............cc
ttccccctc............ccc
tttchhcttcccc..cccccccct
tthhhhcctttcc..cchhccctt
thhhhhhctttt....hhhhcttt
tthhhhtttt.......hhhhttt
ttthhttttt......tthhhttt
tttttthhhtttttttttthhhtt'''.split()
HX, HY = 11.25, 7.0
LAMPS = [(HX + .73, HY - .86, 6.4, 1.0, 'lamp'), (9.35, 5.35, 3.4, .62, 'lamp'), (14.1, 9.85, 3.3, .58, 'lamp'), (8.0, 13.8, 2.9, .62, 'crystal'), (10.55, 13.1, 2.2, .42, 'lamp')]

def _build():
    grid = np.array([list(r) for r in ROWS]); gh, gw = grid.shape; n1, n2 = fbm(1, T * .35), fbm(7, T * .9)
    cell = lambda x, y: (np.clip(np.floor(y + 1).astype(int), 0, gh - 1), np.clip(np.floor(x).astype(int), 0, gw - 1))
    soft = G(((grid != '.')[cell(wx, wy)] & (wy > 0)).astype(f), T * .15) + n1 * .06 + noise(9, T * .05) * .012
    top = wy + .05 * n1; solid = (soft > .5) & (wy > .0)
    # the grass line is straight, so do not let the smoothing round it off away from the shaft
    solid |= (wy > 0) & (wy < .3) & (np.abs(wx - 10) > 1.15); solid = G(solid.astype(f), 3) > .5
    sd = ((EDT(solid) - EDT(~solid)) / T).astype(f)
    kind = np.vectorize({'.': 1, 's': 0, 'c': 1, 't': 2, 'h': 3, 'B': 2}.get)(grid)
    # big soft regions of each material rather than squares
    w = np.stack([G((kind[cell(wx, wy)] == i).astype(f), T * .42) + .10 * fbm(30 + i, T * .5) for i in range(4)]); w[0] += (wy < .5) * .5; mat = w.argmax(0).astype(np.uint8)
    back = np.where(wy + n2 * .4 < 6, 1, 2).astype(np.uint8)
    q = 9; occ = solid[::q, ::q].astype(f); oh, ow = occ.shape; oy, ox = np.mgrid[0:oh, 0:ow].astype(f)
    light = np.zeros((len(LAMPS), H, W), f)
    for i, (lx, ly, R, I, _) in enumerate(LAMPS):
        cx, cy = X(lx) / q, Y(ly) / q; d = np.hypot(ox - cx, oy - cy) * q / T; acc = np.zeros_like(occ)
        for k in range(40): t = (k + .5) / 40; acc += map_coordinates(occ, [cy + (oy - cy) * t, cx + (ox - cx) * t], order=1, mode='nearest')
        s = np.exp(-np.maximum(acc / 40 * d - .30, 0) * 2.1); s = G(s, 1.4) * np.clip(1 - d / R, 0, 1) ** 1.25 * I
        light[i] = map_coordinates(s, [py / q, px / q], order=1, mode='nearest')
    return dict(solid=solid, sd=sd, mat=mat, back=back, light=light)

def load():
    p = os.environ.get('SCENE_CACHE', '/tmp/kinmyaku-scene.npz')
    if not os.path.exists(p): np.savez(p, **_build())
    return dict(np.load(p))

# ---------------------------------------------------------------- placed drawings, far to near
ORES = [('cu', 7.4, 2.4), ('cu', 6.3, 2.75), ('cu', 12.5, 2.45), ('ag', 13.95, 4.35), ('cu', 13.6, 1.75), ('au', 5.95, 3.5), ('ag', 6.5, 7.6), ('cu', 7.45, 8.7), ('au', 6.45, 10.4), ('ag', 11.6, 8.35), ('ag', 12.35, 11.5), ('cu', 10.6, 11.35), ('au', 12.6, 13.35), ('am', 7.55, 13.6), ('am', 8.5, 14.5)]
FY = lambda x: -3.62 + max(abs(x - 10.9) - .42, 0) ** .80 * 1.10

def fuji():
    a = Art(); xs = np.linspace(X0 - .2, X0 + 9.6, 90); a.poly([(X(x), Y(FY(x) + .02 * math.sin(x * 40))) for x in xs] + [(W + 20, GROUND + 10), (-20, GROUND + 10)], 'fuji')
    # snow runs down the gullies in long points
    r = random.Random(3); L, R = 9.52, 12.28; n = 15; low = []
    for i in range(n + 1):
        x = L + (R - L) * i / n; b = FY(x); m = 1 - abs(i / n - .5) * 2; low += [(X(x), Y(b + (.10 + .30 * m) * 1.)), (X(x + (R - L) / n / 2), Y(FY(x + .09) + (.30 + .75 * m) * r.uniform(.75, 1.2)))]
    a.poly([(X(x), Y(FY(x) + .02 * math.sin(x * 40))) for x in np.linspace(L, R, 40)] + low[:-1][::-1], 'snow', .7)
    for i in range(17):
        x = 8.2 + 5.4 * i / 16; s = (x - 10.9); t = np.linspace(.35, 1, 12); a.line('M' + 'L'.join('%.1f,%.1f' % (X(10.9 + s * u ** 1.15 * 1.05), Y(-3.5 + 2.75 * u ** 1.25 + .28 * abs(s) * u - .28 * abs(s))) for u in t if -3.5 + 2.75 * u ** 1.25 > FY(10.9 + s * u ** 1.15 * 1.05) + .14 or True), .42) if abs(s) < 1.3 else None
    return a
def hills():
    a = Art(); xs = np.linspace(X0 - .1, X0 + 9.5, 120); y = -1.72 + .42 * np.sin(xs * 1.05 + 2.1) + .16 * np.sin(xs * 2.6 + 1)
    return a.poly([(X(x), Y(v)) for x, v in zip(xs, y)] + [(W + 20, GROUND + 10), (-20, GROUND + 10)], 'hill')
def trees():
    a = Art(); r = random.Random(8); a.fill(f'M-10,{Y(-.42)}H{W+10}V{GROUND+12}H-10Z', 'pine', 0)
    for i in range(30): x = X0 + 9.6 * i / 29 + r.uniform(-.1, .1); a.add(cedar(r.uniform(105, 215) * (1.25 - .35 * math.exp(-((x - 10.3) / 1.6) ** 2)), i), X(x), Y(-.16 + r.uniform(0, .12)))
    return a
def village():
    a = Art(); a.add(house(), X(6.72), GROUND, .92); a.add(house(), X(14.35), GROUND, .74)
    a.add(bush(1), X(9.0), GROUND, .8); a.add(bush(2, 130, 74), X(12.25), GROUND, .8); a.add(grass(X(9.0), 1), 0, GROUND); a.add(grass(W - X(11.05), 2), X(11.05), GROUND); return a
def roots():
    a = Art(); r = random.Random(12)
    for x, y, L in ((8.75, 4.05, 230), (9.9, 4.02, 160), (12.25, 4.02, 285), (12.75, 4.7, 170), (6.2, 5.0, 210), (13.45, 5.0, 170), (8.35, 4.05, 120), (6.8, 5.05, 110)): a.add(root(int(x * 100), L), X(x), Y(y), 1., r.random() < .5)
    return a
def ores():
    a = Art()
    for i, (k, x, y) in enumerate(ORES): a.add((crystals if k == 'am' else nuggets)(k, i), X(x), Y(y), 1. if k != 'am' else 1.25, i % 2 == 1, 0 if k == 'am' else (i * 67) % 80 - 40)
    return a
def lanterns(): return Art().add(lantern(), X(9.35), Y(5.35), .52).add(lantern(), X(14.1), Y(9.85), .46)
def people(): return Art().add(cat(), X(13.35) - 48, Y(11.02) - 122, .50).add(heroine(), X(HX) - 142, Y(HY) - 262, .575)

def vein():
    """The gold seam as cracks in the rock: thick runs that thin out, with splinters."""
    r = random.Random(21); a = Art()
    def run(p, ang, L, w, depth=0, drift=None, thin=False):
        n = max(5, int(L / 26)); pts = [p]; an = ang
        for i in range(n): an += r.uniform(-.55, .55); an = an * .8 + (drift or ang) * .2; pts.append((pts[-1][0] + math.cos(an) * L / n, pts[-1][1] + math.sin(an) * L / n))
        t = np.linspace(0, 1, len(pts)); ws = [max(1.5, w * (.5 + .7 * r.random()) * (1 - .92 * k ** 1.6)) for k in t]
        if thin: ws[0] = 2; ws[1] *= .6
        if depth < 2:
            for i in range(1, len(pts) - 1):
                if r.random() < (.42 if depth == 0 else .25): run(pts[i], an + r.choice([-1, 1]) * r.uniform(.5, 1.1), L * r.uniform(.16, .34), w * .5, depth + 1)
        a.fill(taper(pts, ws), 'gold')                             # after its splinters, so the joins are hidden
        if w > 9: a.fill(taper([(x - 1, y - w * .14) for x, y in pts], [v * .28 for v in ws]), 'gold1', 0)
    y = lambda x: 12.45 + .42 * math.sin(x * .95 + .4)
    run((X(5.1), Y(y(5.1))), .15, 620, 24, 0, .05); run((X(15.1), Y(12.75)), math.pi + .15, 560, 23, 0, math.pi); run((X(7.8), Y(12.35)), -.12, 420, 20, 0, -.05, True)
    run((X(14.9), Y(3.4)), 1.75, 620, 19, 0, 1.6); run((X(10.45), Y(12.3)), 1.45, 420, 19, 0, 1.5, True)
    return a
