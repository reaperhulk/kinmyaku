"""Layer 1, Cedar Roots: things found in the caves under the village. Usage: cedar_roots.py OUTDIR [PART ...]"""
from parts import *
from animals import foam
from sea import claw
S = 'cedar_roots'; H = UNIT / 2
def arc(cx, cy, rx, ry, a0, a1, n=24): t = np.radians(np.linspace(a0, a1, n)); return np.stack([cx + rx * np.cos(t), cy + ry * np.sin(t)], 1)
def blob(seed, rx, ry, k=.10, n=60, lobes=5):
    r = random.Random(seed); p = [(r.uniform(0, 6.28), r.uniform(.4, 1)) for _ in range(lobes)]; t = np.linspace(0, 2 * np.pi, n, endpoint=False); q = 1 + k * sum(w * np.sin((i + 2) * t + a) for i, (a, w) in enumerate(p)) / 1.6
    return np.stack([rx * q * np.cos(t), ry * q * np.sin(t)], 1)
def path(p): return 'M' + 'L'.join(f'{x:.1f},{y:.1f}' for x, y in p)

# ---- roots
def old_root(pts, w0, w1, seed, twigs=3):
    """A thick cedar root with bark lines that follow it, tapering to a point."""
    r = random.Random(seed); a = Art(); c = np.concatenate([curve(*pts[i:i + 4]) [(1 if i else 0):] for i in range(0, len(pts) - 1, 3)]); n = len(c); w = np.linspace(w0, w1, n) * (1 + .10 * np.sin(np.linspace(0, 11, n) + seed)); d = np.gradient(c, axis=0); nn = np.stack([-d[:, 1], d[:, 0]], 1) / np.hypot(*d.T)[:, None]
    for _ in range(twigs):
        i = r.randrange(int(n * .2), int(n * .85)); s = r.choice([-1, 1]); L = r.uniform(40, 80); q = c[i]; e = q + nn[i] * s * L * .5 + [r.uniform(-14, 14), L * .8]; m = q + nn[i] * s * L * .45; a.fill(taper(curve(q, m, (m + e) / 2 + [0, 8], e), np.linspace(w[i] * .45, 2, 24)), 'bark', .85)
    a.fill(taper(c, w), 'bark')
    a.fill(taper(c + nn * w[:, None] * -.27, w * .34), 'root', 0)
    for k in (-.18, .10, .32):
        i0 = r.randrange(0, n // 4); i1 = r.randrange(n * 2 // 3, n - 4); a.line(path((c + nn * (w * (k + .05 * np.sin(np.linspace(0, 14, n) + k * 9)))[:, None])[i0:i1:2]), .5)
    i = int(n * r.uniform(.35, .6)); x, y = c[i]; return a.ell(x, y, w[i] * .17, w[i] * .24, 'bark2', .8)
part('old_root_1', old_root([(0, -14), (10, 60), (-60, 110), (-30, 190), (-6, 250), (-50, 290), (-34, 350)], 54, 5, 1, 4), motion=[bend(.03, 6.3, 2)], gust=True)
part('old_root_2', old_root([(0, -14), (-14, 50), (46, 90), (30, 160), (20, 200), (54, 230), (62, 268)], 40, 4, 4, 3), motion=[bend(.035, 5.4, 2)], gust=True)
part('root_arch', old_root([(-170, 12), (-180, -110), (-70, -150), (10, -120), (90, -92), (150, -80), (176, 14)], 46, 26, 7, 2))
part('root_knot', old_root([(-110, 14), (-70, -50), (-20, -66), (20, -30), (50, 0), (90, -20), (128, 16)], 34, 16, 9, 1))
for i, L in enumerate((120, 180, 240)): part(f'root_{i+1}', root(70 + i, L), motion=[bend(.05 + .02 * i, 4.1 + .6 * i, 1.6)], gust=True)
def hair(seed, n, L):
    r = random.Random(seed); a = Art()
    for i in range(n): x = (i - n / 2) * 11 + r.uniform(-4, 4); q = L * r.uniform(.45, 1); b = r.uniform(-18, 18); a.fill(taper(curve((x, -6), (x + b, q * .3), (x - b, q * .7), (x + b * .5, q)), np.linspace(5.5, 1.6, 24)), 'root', .6)
    return a
for i, (n, L) in enumerate(((6, 90), (9, 130), (13, 74))): part(f'root_hair_{i+1}', hair(i + 2, n, L), motion=[bend(.06, 3.1 + .6 * i, 1.5, .2)], gust=True)

# ---- mushrooms, moss, ferns
def mushroom(x, y, h, w, lean=0, top='red', dots=True, glow=None):
    a = Art(); tx = x + lean; a.fill(taper(curve((x, y + 3), (x, y - h * .4), (tx, y - h * .6), (tx, y - h + 4)), np.linspace(w * .34, w * .24, 24)), 'cream', .8)
    a.fill(f'M{tx-w*.52},{y-h+5}Q{tx},{y-h+w*.2+5} {tx+w*.52},{y-h+5}L{tx+w*.40},{y-h-2}H{tx-w*.40}Z', glow or 'cream2', .8)
    for i in range(-3, 4): a.line(f'M{tx+i*w*.13},{y-h+2}L{tx+i*w*.10},{y-h+w*.10+3}', .4)
    a.fill(f'M{tx-w*.56},{y-h+5}C{tx-w*.56},{y-h-w*.55} {tx+w*.56},{y-h-w*.55} {tx+w*.56},{y-h+5}Q{tx},{y-h-w*.06} {tx-w*.56},{y-h+5}Z', top); a.fill(f'M{tx+w*.14},{y-h-w*.36}C{tx+w*.44},{y-h-w*.30} {tx+w*.52},{y-h-w*.1} {tx+w*.53},{y-h+3}Q{tx+w*.40},{y-h-w*.01} {tx+w*.28},{y-h-w*.02}C{tx+w*.34},{y-h-w*.16} {tx+w*.26},{y-h-w*.28} {tx+w*.14},{y-h-w*.36}Z', 'red2' if top == 'red' else 'bark2' if top == 'bark' else 'teal2', 0)
    if dots: [a.ell(tx + u * w, y - h - v * w, w * s, w * s * .7, 'cream', .5) for u, v, s in ((-.28, .10, .06), (-.08, .27, .075), (.12, .10, .05), (-.40, .0, .035))]
    return a
def bunch(L, **k):
    a = Art(); [a.add(mushroom(*q, **k)) for q in L]; return a
part('mushroom_1', bunch([(-30, 0, 40, 40, -8), (26, 0, 34, 34, 8), (0, 2, 66, 58, 0)]), motion=[sway(1.4, 4.7)], gust=True)
part('mushroom_2', bunch([(-24, 0, 58, 44, -10), (22, 2, 40, 50, 6), (46, 2, 24, 28, 6)], top='bark', dots=False), motion=[sway(1.2, 5.2)], gust=True)
part('mushroom_glow', bunch([(-36, 0, 38, 32, -10), (34, 0, 52, 36, 12), (12, 2, 28, 26, 2), (-6, 0, 74, 46, -4)], top='teal', glow='glow_teal'), motion=[sway(1.6, 4.1)], gust=True)
def shelf():
    """Bracket fungi on a wall, each a fan with rings of color, and a pale growing edge."""
    a = Art()
    for y, w, h, c in ((36, 42, 22, ('cu1', 'cu2', 'cu3', 'cu2')), (-36, 46, 23, ('cu1', 'cu2', 'cu3', 'cu2')), (0, 64, 29, ('cream', 'cu1', 'cu2', 'cu3'))):
        fan = lambda k: f'M0,{y + h * .30 * k}V{y - h * .52 * k}C{w * .34 * k},{y - h * .96 * k} {w * .80 * k},{y - h * .72 * k} {w * .98 * k},{y - h * .20 * k}C{w * 1.04 * k},{y + h * .06 * k} {w * .86 * k},{y + h * .20 * k} {w * .66 * k},{y + h * .20 * k}C{w * .44 * k},{y + h * .36 * k} {w * .2 * k},{y + h * .22 * k} 0,{y + h * .30 * k}Z'
        a.fill(fan(1), c[0]); [a.fill(fan(k), c[i + 1], .3) for i, k in enumerate((.86, .66, .44))]; a.fill(f'M{w * .08},{y + h * .27}C{w * .3},{y + h * .36} {w * .55},{y + h * .32} {w * .76},{y + h * .16}C{w * .6},{y + h * .5} {w * .25},{y + h * .56} {w * .08},{y + h * .27}Z', 'cream2', .6)
    return a
part('mushroom_shelf', shelf())
def moss(seed, w):
    """A cushion of moss: soft heaps under one outline, short blades along the top, and spore stalks above."""
    r = random.Random(seed); a = Art(); n = int(w / 17); heaps = []
    for i in range(n): u = (i + .5) / n * 2 - 1; heaps.append((u * w * .46, 20 * (1 - .55 * u * u) * r.uniform(.8, 1.2)))
    for i in range(int(w / 17)): x = r.uniform(-w * .38, w * .38); h = r.uniform(26, 40); d = r.choice((-1, 1)) * r.uniform(4, 8); a.stroke(f'M{x:.1f},-8Q{x:.1f},{-h * .8:.1f} {x + d:.1f},{-h:.1f}', 'leaf2', 2).add(Art().ell(0, 0, 2.8, 4.8, 'straw', .5), x + d * 1.4, -h - 1, 1, False, 30 if d > 0 else -30)
    for o in (1, 0):
        for x, R in heaps: a.fill(f'M{x - R * 1.15:.1f},4C{x - R * 1.25:.1f},{-R * .9:.1f} {x - R * .5:.1f},{-R * 1.15:.1f} {x:.1f},{-R * 1.15:.1f}C{x + R * .5:.1f},{-R * 1.15:.1f} {x + R * 1.25:.1f},{-R * .9:.1f} {x + R * 1.15:.1f},4Z', 'pine2', o)
        for x, R in heaps: [a.fill(taper([(x + k * R * .24, -R * (1.02 - .035 * k * k)), (x + k * R * .32 + r.uniform(-1, 1), -R * (1.42 - .06 * k * k))], [4.4, 1]), 'leaf', o * .8) for k in range(-3, 4)] if o else None
    for x, R in heaps: a.ell(x - R * .08, -R * .62, R * .92, R * .50, 'leaf', 0).fill(taper(curve((x - R * .78, -R * .56), (x - R * .5, -R * 1.06), (x + R * .2, -R * 1.08), (x + R * .5, -R * .78)), np.sin(np.linspace(.1, 3, 24)) * R * .32), 'leaf2', 0)
    for _ in range(int(w / 7)): x = r.uniform(-w * .46, w * .46); a.line(f'M{x:.0f},{r.uniform(-14, -2):.0f}q2,-4 4,0', .45)
    return a
for i, w in enumerate((90, 150)): part(f'moss_{i+1}', moss(i, w), motion=[bend(.012, 4.4 + i, 1.4)], gust=True)
def beard(seed, n):
    """Moss that hangs in a fringe, long strands behind and short ones in front, each with wisps at its sides."""
    r = random.Random(seed); a = Art()
    for row, (c, m, k0, k1) in enumerate((('pine2', n + 2, 70, 116), ('leaf', n + 2, 46, 92), ('leaf2', n, 22, 58))):
        for i in range(m):
            x = (i - (m - 1) / 2) * 104 / m + r.uniform(-3, 3); L = r.uniform(k0, k1) * (1 - .30 * abs(x) / 56); p = curve((x, -8), (x + r.uniform(-6, 6), L * .3), (x + r.uniform(-8, 8), L * .7), (x + r.uniform(-6, 6), L))
            for k in (8, 12, 16): s = r.choice((-1, 1)); a.fill(taper([p[k], p[k] + [s * 5, 7], p[k] + [s * 7, 15]], [3.4, 3, .8]), c, .45)
            a.fill(taper(p, np.interp(np.linspace(0, 1, 24), [0, .25, 1], [12, 9, 1.4])), c, .6)
    return a
part('moss_hanging', beard(3, 7), motion=[bend(.07, 3.7, 1.5, .15)], gust=True)
def fern(seed, n=7):
    r = random.Random(seed); a = Art()
    for i in sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2)):
        s = (i - (n - 1) / 2) / ((n - 1) / 2); L = 104 * (1 - .22 * abs(s)) * r.uniform(.9, 1.1); c = curve((s * 5, 3), (s * 18, -L * .7), (s * 60, -L * 1.0), (s * 92, -L * .62)) if abs(s) > .1 else curve((0, 3), (-4, -L * .4), (6, -L * .8), (16, -L)); d = np.gradient(c, axis=0); N = np.stack([-d[:, 1], d[:, 0]], 1) / np.hypot(*d.T)[:, None]; o1, o2 = [], []
        for j in range(3, 24, 2): w = 23 * math.sin(math.pi * min(j / 24 * .92 + .06, 1)) ** .8; f = d[j] / np.hypot(*d[j]); o1 += [c[j] + N[j] * w * .34, c[j] + N[j] * w + f * 10]; o2 += [c[j] - N[j] * w * .34, c[j] - N[j] * w + f * 10]
        a.fill(path(np.array([c[0], *o1, c[-1], *o2[::-1]])) + 'Z', 'leaf2' if i % 2 else 'leaf', .6); a.line(path(c[::2]), .6)
    return a
for i in range(2): part(f'fern_{i+1}', fern(i + 5, 7 - 2 * i), motion=[bend(.06, 3.3 + .7 * i, 1.5)], gust=True)

# ---- people's things
part('lantern_hung', Art().stroke('M0,-6V60', 'dark', 3).add(lantern(), 0, 116, .56), motion=[sway(3.2, 4.4)], gust=True)
def torn():
    a = Art().add(lantern(), 0, 0, .56); a.items = [(k, d, dict(glow_paper='cream2', glow_core='cream').get(c, c), w, t) for k, d, c, w, t in a.items]; a.fill('M-8,-12L14,-26L30,-4L20,20L2,10L-10,16Z', 'dark', .8); return a.stroke('M4,-19L6,12M16,-22L15,15', 'rib', 2)
part('lantern_lost', torn().add(Art(), 0, 0), (0, 40), motion=[]); part('lantern_lost_hung', Art().stroke('M0,-6V60', 'dark', 3).add(torn(), 0, 116), motion=[sway(4.5, 4.9)], gust=True)
def stone_lamp():
    a = Art(); a.fill('M-40,4L-34,-14H34L40,4Z', 'stone').fill('M-14,-14C-10,-40 -10,-60 -16,-78H16C10,-60 10,-40 14,-14Z', 'stone2').fill('M-34,-78H34L28,-94H-28Z', 'stone').fill('M-26,-94H26V-134H-26Z', 'stone2').fill('M-15,-126H15V-100H-15Z', 'glow_paper', .8).ell(0, -110, 7, 9, 'glow_core', 0)
    a.fill('M-54,-130C-30,-138 -18,-150 -12,-164H12C18,-150 30,-138 54,-130C58,-138 60,-140 60,-142C62,-128 52,-120 44,-120H-44C-52,-120 -62,-128 -60,-142C-60,-140 -58,-138 -54,-130Z', 'stone').ell(0, -172, 10, 11, 'stone2'); [a.ell(x, y, 9, 5, 'leaf2', .5) for x, y in ((-34, -124), (-18, -14), (26, -80))]; return a
part('stone_lantern', stone_lamp())
def hokora():
    a = Art(); a.fill('M-62,4L-56,-22H56L62,4Z', 'stone').fill('M-44,-90H44V-22H-44Z', 'stone2').fill('M-26,-80H26V-22H-26Z', 'dark', .8).fill('M-16,-22V-44C-16,-58 16,-58 16,-44V-22Z', 'gold', .7).ell(0, -42, 7, 7, 'glow_core', .5)
    a.fill('M-72,-84C-40,-94 -20,-112 0,-134C20,-112 40,-94 72,-84L68,-72C40,-80 -40,-80 -68,-72Z', 'stone').line('M-46,-88C-26,-98 -12,-110 0,-122C12,-110 26,-98 46,-88', .6); a.fill(taper([(x, -76 + 9 * (1 - (x / 34) ** 2)) for x in np.linspace(-34, 34, 20)], [6] * 20), 'straw', .6)
    for x in (-18, 0, 18): a.fill(f'M{x-3},-68h6v6h4v8h-5v6h-6v-7h-2Z', 'white', .5)
    a.ell(-48, -4, 8, 6, 'white', .6).fill('M34,-22v-10q5,-6 10,0v10Z', 'white', .6); return a
part('little_shrine', hokora())
def fox(flip=1):
    a = Art(); a.fill('M-30,4H34V-8H-30Z', 'stone'); a.fill('M22,-10C48,-24 50,-60 36,-80C32,-60 24,-50 14,-40Z', 'cream', .9).fill('M36,-80C44,-68 46,-56 43,-46L31,-54Z', 'cream2', 0); a.fill('M-20,-8C-24,-40 -14,-62 -2,-70C18,-64 28,-36 24,-8Z', 'cream'); a.fill('M-22,-8V-46H-12V-8Z', 'cream', .8)
    a.fill('M-34,-82C-26,-100 6,-104 12,-86C14,-72 2,-62 -10,-62C-20,-64 -36,-74 -46,-74C-44,-80 -38,-80 -34,-82Z', 'cream').fill('M-18,-94L-20,-120L-4,-100ZM-2,-100L6,-122L12,-92Z', 'cream', .9); a.line('M-22,-84q6,-5 12,-1', .9).stroke('M-40,-76L-30,-74', 'dark', 3); return a.fill('M-22,-66C-10,-56 8,-58 16,-68L18,-56C6,-44 -12,-46 -24,-56Z', 'red', .8)
part('fox_statue', fox())
def pot(kind):
    a = Art(); c = {'jar': ('boot', 'boot2'), 'tall': ('ag3', 'sea1'), 'mended': ('cream', 'cream2')}[kind]; s = 'M-24,-74C-26,-66 -48,-58 -48,-32C-48,-10 -30,2 -24,4H24C30,2 48,-10 48,-32C48,-58 26,-66 24,-74Z' if kind != 'tall' else 'M-16,-104C-18,-90 -34,-80 -34,-50C-34,-20 -22,0 -18,4H18C22,0 34,-20 34,-50C34,-80 18,-90 16,-104Z'; y = -74 if kind != 'tall' else -104; w = 24 if kind != 'tall' else 16
    a.fill(s, c[0]); a.fill(f'M{w*.5},{y+4}C{w},{y+16} {w*1.6},{y+30} {w*1.5},{y*.5}C{w*1.4},{y*.2} {w},0 {w*.6},3H{w}C{w*1.3},0 {w*1.95},{y*.12} {w*1.95},{y*.45}C{w*1.95},{y+22} {w*1.05},{y+10} {w},{y}Z', c[1], 0); a.ell(0, y, w + 5, 7, c[0]).ell(0, y, w - 2, 3.6, 'dark', 0)
    if kind == 'mended': [a.stroke(d, 'gold', q) for d, q in (('M-14,-66L-6,-44L-26,-28L-20,2', 5), ('M-6,-44L20,-36L30,-10', 4.4), ('M20,-36L40,-48', 3.6))]; [a.line(d, .0) for d in ()]
    elif kind == 'jar': a.fill(taper([(x, -46 + 5 * math.sin(x / 7)) for x in np.linspace(-41, 41, 30)], [6] * 30), 'cream2', 0); a.fill(taper([(x, -30) for x in (-47, 0, 47)], [3] * 3), 'cream2', 0)
    else: [a.stroke(f'M{-30+i*3},{-60+i*16}q12,-14 24,0q12,14 30,-2', 'sea3', 3) for i in range(3)]
    return a
for k in ('jar', 'tall', 'mended'): part(f'pot_{k}', pot(k))
part('pot_broken', Art().fill('M-46,4C-52,-14 -46,-34 -34,-44L-24,-30L-12,-42L2,-22L14,-34L22,-16L38,-24C42,-12 36,2 30,4Z', 'boot').fill('M-34,-44L-24,-30L-12,-42L2,-22L14,-34L22,-16L38,-24L30,-4C10,-14 -20,-14 -40,-6C-46,-20 -42,-36 -34,-44Z', 'boot2', .7).fill('M52,4L60,-14L78,-10L82,4Z', 'boot').fill('M-78,4L-72,-10L-58,2Z', 'boot'))
part('daruma', Art().fill('M0,-74C34,-74 46,-46 44,-26C42,-4 26,4 0,4C-26,4 -42,-4 -44,-26C-46,-46 -34,-74 0,-74Z', 'red').ell(0, -42, 27, 19, 'cream').ell(-10, -43, 7, 7, 'white', .8).ell(10, -43, 7, 7, 'white', .8).ell(-10, -43, 3.2, 3.2, 'dark', 0).stroke('M-22,-56Q-12,-62 -4,-54M22,-56Q12,-62 4,-54', 'dark', 4).stroke('M-6,-30Q0,-27 6,-30', 'dark', 2.4).stroke('M-20,-14Q0,-2 20,-14M0,-16V-2', 'gold', 4), (0, 2), motion=[sway(2.6, 3.3)], gust=True)
def crate():
    """A crate of worn planks: gaps between them, a brace nailed across, iron corners, and one board split at the end."""
    r = random.Random(4); a = Art().fill('M-46,-74H46V2H-46Z', 'bark2')
    for i, (y0, y1) in enumerate(((-73, -55), (-53, -37), (-35, -18), (-16, 1))):
        x1 = 45 if i != 1 else 30; a.fill(f'M-45,{y0}H{x1}L{x1 - 5 * (i == 1)},{(y0 + y1) / 2}L{x1},{y1}H-45Z', 'wood' if i % 2 else 'cu2', .6)
        for _ in range(3): x, y = r.uniform(-32, -4), r.uniform(y0 + 4, y1 - 4); a.line(f'M{x:.0f},{y:.0f}q{r.uniform(8, 14):.0f},{r.uniform(-2, 2):.1f} {r.uniform(20, 32):.0f},0', .45)
    a.fill('M-34,-12L24,-73H35V-63L-23,1H-34Z', 'cu3', .8).line('M-26,-10L28,-66M-22,-4L2,-30', .45).fill('M-46,-74H-34V2H-46ZM34,-74H46V2H34Z', 'cu3', .8).fill('M42,-74H46V2H42ZM-38,-74H-34V2H-38Z', 'bark2', 0)
    for x in (-46, 30):
        for y in (-76, -10): a.fill(f'M{x},{y}h16v14h-16Z', 'iron2', .7).ell(x + 8, y + 7, 2, 2, 'ag2', 0)
    return a
part('crate', crate())
def cart():
    a = Art().fill('M-86,-96H86L68,-26H-68Z', 'wood'); [a.line(f'M{-83+i*6},{-96+i*23}H{83-i*6}', .7) for i in (1, 2)]; [a.fill(f'M{s*88-5},-100h10L{s*70+5},-22h-10Z', 'steel', .8) for s in (-1, 1)]; a.fill('M-92,-104H92V-92H-92Z', 'steel', .8).fill('M-70,-28H70V-18H-70Z', 'bark2', .8); return a.fill('M-60,-104C-50,-124 -34,-122 -26,-110C-14,-132 10,-132 18,-112C28,-126 52,-124 60,-104Z', 'stone2', .9)
part('cart', cart()); part('cart_wheel', Art().ell(0, 0, 21, 21, 'steel').ell(0, 0, 13, 13, 'ag3', .8).stroke('M-13,0H13M0,-13V13', 'steel', 5).ell(0, 0, 4, 4, 'dark', 0)); part('rail', Art().fill('M-70.3,-7H70.3V0H-70.3Z', 'steel', .7).fill('M-50,0h28v12h-28ZM22,0h28v12h-28Z', 'wood', .7))
def props():
    a = Art(); a.fill('M-128,4L-120,-250H-98L-104,4Z', 'wood').fill('M128,4L120,-250H98L104,4Z', 'wood').fill('M-150,-272H150V-246H-150Z', 'wood').line('M-140,-262H-20M20,-256H140M-112,-230L-116,-40M112,-200L116,-60', .5); [a.fill(f'M{s*104},-206L{s*66},-246H{s*84}L{s*108},-222Z', 'cu3', .8) for s in (-1, 1)]; return a.ell(-88, -259, 5, 5, 'steel', .5).ell(88, -259, 5, 5, 'steel', .5)
part('timber_frame', props())
def ladder(): a = Art().fill('M-30,-282L-21,-282L-24,2H-34ZM30,-282L21,-282L24,2H34Z', 'wood'); [a.fill(f'M{-29-y*-.01:.0f},{y}H29V{y+8}H-29Z', 'cu1', .8) for y in range(-262, -10, 36)]; return a
part('ladder', ladder())
part('old_pick', Art().fill(taper([(0, 0), (34, -96)], [10, 8]), 'wood').fill('M-6,-86C14,-116 58,-122 86,-94C60,-102 26,-98 -6,-86Z', 'steel').ell(35, -102, 8, 7, 'bark2', .7))
def kite(): return Art().fill('M0,-60L40,0L0,60L-40,0Z', 'cream').fill('M0,-60L40,0H0ZM0,60L-40,0H0Z', 'red', .7).line('M0,-60V60M-40,0H40', .8).stroke('M0,60C16,84 -16,100 2,126', 'dark', 2)
part('lost_kite', kite(), (0, -20), motion=[sway(3, 3.9)], gust=True)

# ---- creatures
part('moth', Art().fill('M-3,-12C-2,-16 2,-16 3,-12L2,14H-2Z', 'cream2', .7).stroke('M-1,-14Q-5,-22 -10,-23M1,-14Q5,-22 10,-23', 'dark', 1.6), motion=[bob(.42, .30, 2.9, 4.7), bob(.10, .16, .83, 1.13)])
part('moth_wing', Art().fill('M0,-8C10,-28 32,-26 34,-14C34,-4 20,0 4,2C18,4 22,14 14,18C6,20 0,8 0,2Z', 'cream', .8).ell(22, -13, 4, 4, 'red', .5), motion=[squash(.19, x=(1, .15))])
part('firefly', Art().ell(0, 0, 4.6, 4.6, 'glow_hot', 0), motion=[bob(.5, .35, 5.3, 7.9), bob(.12, .2, 1.9, 2.3)])
def bat(): return Art().fill('M-4,-4C-26,4 -24,40 -12,56C-6,62 6,62 12,56C24,40 26,4 4,-4Z', 'bark2').fill('M-4,-2C-16,14 -14,36 -2,54L0,20ZM4,-2C16,14 14,36 2,54L0,20Z', 'crust', .7).ell(0, 62, 14, 13, 'bark').fill('M-13,66L-18,84L-3,74ZM13,66L18,84L3,74Z', 'bark', .8).ell(-5, 62, 2.6, 3, 'glow_core', 0).ell(5, 62, 2.6, 3, 'glow_core', 0).ell(0, 57, 2.4, 1.8, 'nose', 0).stroke('M-5,-10V2M5,-10V2', 'dark', 3)
part('bat', bat(), (0, -8), motion=[sway(4, 3.6)], gust=True)
part('mole', Art().fill('M-40,10C-46,-40 -28,-70 0,-70C28,-70 46,-40 40,10Z', 'bark2').ell(0, -28, 22, 16, 'nose').ell(0, -36, 8, 6, 'blush', .7).ell(-15, -48, 3, 3.6, 'dark', 0).ell(15, -48, 3, 3.6, 'dark', 0).ell(-14, -49.4, 1.1, 1.2, 'white', 0).ell(16, -49.4, 1.1, 1.2, 'white', 0).stroke('M-8,-25L-34,-30M-8,-22L-34,-20M8,-25L34,-30M8,-22L34,-20', 'cream2', 1.8).fill('M-38,-56C-34,-92 34,-92 38,-56C20,-66 -20,-66 -38,-56Z', 'gold').ell(0, -76, 9, 9, 'glow_core', .8).fill('M-46,8C-50,-8 -34,-14 -26,-4L-22,8ZM46,8C50,-8 34,-14 26,-4L22,8Z', 'nose', .9), (0, 10), motion=[squash(2.6, y=(.97, 1.03))])
part('mole_mound', Art().fill('M-76,8C-66,-10 -52,-8 -46,-18C-34,-12 -28,-14 -20,-6C-8,-2 8,-2 20,-6C28,-16 36,-10 46,-20C54,-8 66,-10 76,8Z', 'boot').line('M-52,-4q8,-6 16,0M34,-6q8,-6 16,0', .6))

# ---- rock: boulder, cracks, stalactites
def boulder(seed):
    a = Art(); p = blob(seed, 64, 62, .07); a.fill(path(p) + 'Z', 'stone2'); a.fill(path(p * [.93, .92] + [-4, -5]) + 'Z', 'stone', 0); hi = p[(p[:, 0] < 14) & (p[:, 1] < 6)]; a.fill(path(np.concatenate([p[33:52] * .86, p[33:52][::-1] * .66 + [-3, -2]])) + 'Z', 'cloud2', 0)
    r = random.Random(seed); [a.line(path(np.array([[x0 + i * 9, y0 + i * 7 * s + r.uniform(-4, 4)] for i in range(5)])), .8) for x0, y0, s in ((-14, -34, 1), (-46, 6, .5), (6, 22, -.3))]; [a.line(f'M{20+i*7},{44-i*5}l12,-9', .5) for i in range(4)]; return a.ell(-38, -45, 11, 6, 'leaf2', .6).ell(-24, -53, 13, 6, 'leaf', .6)
for i in range(2): part(f'boulder_{i+1}', boulder(3 + 4 * i))
def cracks(n):
    r = random.Random(6); a = Art()
    for i in range(3 + 2 * n):
        t = i / (3 + 2 * n) * 6.283 + r.uniform(-.3, .3); L = (18 + 15 * n) * r.uniform(.8, 1.15); p = [(0, 0)]
        for k in range(1, 5): p.append((L * k / 4 * math.cos(t) + r.uniform(-7, 7), L * k / 4 * math.sin(t) + r.uniform(-7, 7)))
        a.fill(taper(p, np.array([8, 6.5, 5, 3, 1]) * (.6 + .2 * n)), 'sea1', 0)
        if n > 1: x, y = p[2 + i % 2]; q = t + r.choice([-1, 1]) * .9; a.fill(taper([(x, y), (x + L * .2 * math.cos(q), y + L * .2 * math.sin(q)), (x + L * .42 * math.cos(q + .2), y + L * .42 * math.sin(q + .2))], [5, 3.5, 1]), 'sea1', 0)
    return a
for n in (1, 2, 3): part(f'crack_{n}', cracks(n))
STONE = ('stone', 'cloud2', 'stone2')
part('stalactite_1', dripstone(3, ((-37, 62, 34), (0, 128, 46), (36, 84, 32)), STONE)); part('stalactite_2', dripstone(5, ((-62, 118, 42), (-26, 56, 30), (12, 88, 38), (44, 40, 26), (70, 74, 30)), STONE))
part('stalagmite_1', dripstone(7, ((-34, 46, 44), (6, 82, 50), (42, 34, 38)), STONE, True)); part('stalagmite_2', dripstone(8, ((-46, 108, 52), (-8, 58, 44), (30, 78, 46), (62, 30, 34)), STONE, True))

# ---- ores, three of each, and a loose piece to pick up
def cubes(kind, seed, L=None):
    """Silver: blocky crystals stacked at angles, each with three faces."""
    r = random.Random(seed); a = Art()
    for x, y, s in L or ((-32, 16, 22), (30, 18, 21), (0, -20, 27), (-34, -20, 13), (38, -14, 14), (2, 24, 22)):
        q = r.uniform(-.35, .35); R = lambda u, v: (x + s * (u * math.cos(q) - v * math.sin(q)), y + s * (u * math.sin(q) + v * math.cos(q))); c = .87; v = [R(c * (abs(1.5 - ((i + 1.5) % 3)) * 0 + math.sin(math.radians(60 * i)) / .87), -math.cos(math.radians(60 * i))) for i in range(6)]; o = R(0, 0)
        a.poly(v, kind + '2'); a.poly([o, v[5], v[0], v[1]], kind + '1', 0); a.poly([o, v[1], v[2], v[3]], kind + '3', 0); [a.line('M%.1f,%.1fL%.1f,%.1f' % (*o, *v[i]), .55) for i in (1, 3, 5)]
    return a
def leafgold(seed):
    a = nuggets('au', seed); b = Art(); r = random.Random(seed)
    for i in range(5): t = i / 5 * 6.28 + r.uniform(-.3, .3); b.fill(taper([(30 * math.cos(t), 26 * math.sin(t)), (52 * math.cos(t + .15), 46 * math.sin(t + .15)), (68 * math.cos(t), 60 * math.sin(t))], [9, 6, 1]), 'gold', .8)
    return b.add(a, 0, 0, .92)
for i in range(3):
    part(f'ore_copper_{i+1}', nuggets('cu', 11 + i * 7)); part(f'ore_silver_{i+1}', cubes('ag', 20 + i)); part(f'ore_amethyst_{i+1}', Art().add(crystals('am', 30 + i * 3), 0, 14, 1.02)); part(f'ore_gold_{i+1}', leafgold(40 + i))
def one(kind):
    if kind == 'ag': return cubes('ag', 3, [(0, 0, 25)])
    if kind == 'am': return Art().poly([(-13, 22), (-15, -8), (-3, -30), (14, -10), (12, 22), (0, 29)], 'am2').poly([(-13, 22), (-15, -8), (-3, -30), (-3, 27)], 'am1', 0).poly([(7, 25), (8, -13), (-3, -30), (14, -10), (12, 22)], 'am3', 0).line('M-3,-8V27M-15,-8L-3,-8L14,-10', .5)
    a = nuggets(kind, 5); b = Art(); b.items = a.items[-10:]; return a_piece(kind)
def a_piece(kind):
    r = random.Random(9); v = [(27 * math.cos(6.283 * i / 7) * r.uniform(.9, 1.1), 23 * math.sin(6.283 * i / 7) * r.uniform(.9, 1.1)) for i in range(7)]; a = Art().poly(v, kind + '2'); c = (-4, -5); v += v[:1]
    for i in range(7):
        d = -(v[i][0] + v[i + 1][0]) / 2 - 1.3 * (v[i][1] + v[i + 1][1]) / 2
        if abs(d) > 9: a.poly([c, v[i], v[i + 1]], kind + ('1' if d > 0 else '3'), 0)
    return a.line('M%.0f,%.0fL%.0f,%.0f' % (*c, *v[0]), .5).line('M%.0f,%.0fL%.0f,%.0f' % (*c, *v[3]), .5)
for n, k in (('copper', 'cu'), ('silver', 'ag'), ('amethyst', 'am'), ('gold', 'au')): part(f'piece_{n}', one(k), motion=[bob(0, .035, 1.9)])
part('glint', Art().fill('M0,-26C2,-6 6,-2 26,0C6,2 2,6 0,26C-2,6 -6,2 -26,0C-6,-2 -2,-6 0,-26Z', 'glow_hot', 0), motion=[squash(2.3, x=(-.4, 1), y=(-.4, 1))])

# ---- gold vein: one-tile pieces that join at the middle of each side
def vein(sides, seed):
    """sides is any of n, e, s, w. Every piece crosses its edge square on, at the same width, so all of them join, turned or not."""
    r = random.Random(seed); a = Art(); V = dict(n=(0, -1), e=(1, 0), s=(0, 1), w=(-1, 0)); W = 19; hub = np.array([r.uniform(-15, 15), r.uniform(-15, 15)]); runs = []
    def crack(p, ang, L, w, depth=0):
        """A splinter that forks like a crack in a glaze and ends in a point."""
        n = max(3, int(L / 13)); q = [np.array(p, float)]; k = ang
        for i in range(n): k = ang * .6 + k * .4 + r.uniform(-.42, .42); q.append(q[-1] + L / n * np.array([math.cos(k), math.sin(k)]))
        if depth < 1 and L > 34: i = r.randrange(1, n); crack(q[i], ang + r.choice([-1, 1]) * r.uniform(.6, 1.1), L * .5, w * .55, depth + 1)
        a.fill(taper(q, np.linspace(w, 1, n + 1) * [1] + np.array([0] + [r.uniform(-.12, .12) * w for _ in range(n - 1)] + [0])), 'gold', .8)
    for s in sides:
        v = np.array(V[s], float); m = np.array([-v[1], v[0]]); e = v * (H - 5); n = 5; p = [v * (H + 14), v * H, e]; w = [W, W, W]
        for i in range(1, n): t = i / n; p.append(e * (1 - t) + hub * t + m * r.uniform(-9.5, 9.5) * math.sin(math.pi * t) ** .5 + v * r.uniform(-3, 3)); w.append(W * r.uniform(.55, 1.3))
        p.append(hub); w.append(W * (r.uniform(.8, 1.15) if len(sides) > 1 else .8)); i = r.randrange(4, 7); side = r.choice([-1, 1]); g = math.atan2(*(m * side - v * .5)[::-1]); crack(p[i], g, r.uniform(30, 52), 10)
        if len(sides) == 1:                                        # a loose end narrows to a point
            q = hub
            for i in range(1, 5): q = q - v * 13 + m * r.uniform(-9, 9); p.append(q); w.append(W * (.7 - .16 * i))
        runs.append((np.array(p), np.array(w)))
    for i in range(4 - len(sides)): crack(hub, r.uniform(0, 6.28), r.uniform(26, 48), 9)
    for p, w in runs: a.fill(taper(p, w), 'gold')
    if len(sides) > 1: a.ell(*hub, W * .5, W * .5, 'gold', 0)
    for p, w in runs: a.fill(taper(p, np.maximum(w * .30, .6)), 'gold1', 0)
    return a
for sides, n in (('ew', 3), ('es', 3), ('e', 2), ('esw', 2), ('nesw', 1)):
    for i in range(n): part(f'vein_{sides}_{i+1}', vein(sides, 60 + 9 * i + len(sides)), cell=True, weight=2.3)

# ---- water
def rill(name, out, W, Hh, ox, oy):
    import cv2; y, x = np.mgrid[0:Hh, 0:W]; w = 40 * D; g = np.dstack([np.zeros((Hh, W)), (y - PAD) / (Hh - 2 * PAD), ((x - ox) / w + 1) / 2]); cv2.imwrite(f'{out}/{name}_flow.png', (g.clip(0, 1) * 65535).astype('u2')); return dict(flow=f'{name}_flow.png')
part('waterfall', Art().fill('M-34,-10C-30,70 -42,150 -36,250C-32,340 -42,430 -40,564H40C44,430 32,340 38,250C42,150 30,70 34,-10Z', 'sea2'), motion=[dict(type='flow', bands=7, speed=0, wobble=.45, waves=2.4, run=1.1, rough=.4)], extra=rill)
part('waterfall_foam', foam(((-46, 0, 22, 14), (46, 0, 22, 14), (-24, -9, 24, 20), (25, -8, 23, 19), (0, -16, 25, 23), (0, 2, 42, 13)), ((-52, -30, 4), (-26, -44, 3), (14, -52, 4.4), (48, -32, 3.4))), motion=[squash(.9, x=(.94, 1.06), y=(.9, 1.12))])
def pool(): a = Art(); xs = np.linspace(-20, 6 * UNIT + 20, 200); a.poly([(x, 3.5 * math.sin(x / UNIT * 6.283 / 1.5)) for x in xs] + [(xs[-1], 90), (xs[0], 90)], 'sea1'); [a.fill(taper([(x, 14 + 15 * j + 4 * math.sin(x / UNIT * 6.283 / 1.5 + j)) for x in xs], 5 + 3 * np.sin(xs / UNIT * 6.283 / 3 + j * 2)), 'sea2' if j % 2 else 'sea3', .5) for j in range(4)]; return a
part('pool', pool(), period=6 * UNIT, motion=[drift(.09, 6), bob(0, .012, 3.1)])

def bent_strip(seed, w, L, cols):
    """A frozen or cloth-like fall: long folds side by side, from 0,0 down."""
    r = random.Random(seed); a = Art(); n = 5
    for i in sorted(range(n), key=lambda i: r.random()): x = (i - (n - 1) / 2) * w * .42; l = L * r.uniform(.72, 1); q = w * r.uniform(.42, .6); a.fill(f'M{x-q*.4},-10C{x-q*.7},{l*.4} {x-q*.5},{l*.8} {x-q*.1},{l}C{x+q*.4},{l*.9} {x+q*.7},{l*.4} {x+q*.4},-10Z', cols[1]).fill(f'M{x-q*.32},-8C{x-q*.55},{l*.4} {x-q*.38},{l*.75} {x-q*.1},{l*.93}C{x-q*.2},{l*.6} {x-q*.2},{l*.3} {x-q*.08},-8Z', cols[0], 0).fill(f'M{x+q*.2},-8C{x+q*.35},{l*.4} {x+q*.2},{l*.8} {x},{l*.96}C{x+q*.36},{l*.86} {x+q*.6},{l*.4} {x+q*.38},-8Z', cols[2], 0)
    return a

def drop_base(a, n=2):
    """The same drawing without its first n shapes."""
    b = Art(); b.items = a.items[n:]; return b

# ---- an example room, laid over the test map in ../styles/scene.py. y is depth below the ground line.
def P(n, x, y, **k): place(S, n, x, y, **k)
for n, x, y in (('old_root_1', 7.15, 4.05), ('old_root_2', 12.55, 4.05), ('root_1', 6.45, 3.96), ('root_2', 11.35, 3.96), ('root_hair_2', 8.45, 4.05), ('root_hair_1', 11.8, 4.05), ('root_hair_3', 13.45, 5.05), ('moss_hanging', 5.45, 5.05), ('stalactite_1', 18.3, 6.97), ('stalactite_2', 21.0, 6.97), ('root_3', 19.6, 6.96), ('moss_hanging', 17.35, 7.05), ('bat', 20.3, 7.12)): P(n, x, y)
P('timber_frame', 15.4, 11.0); P('little_shrine', 6.35, 7.0); P('fox_statue', 7.25, 7.0, scale=.85); P('stone_lantern', 5.55, 7.0, scale=.95); P('pot_mended', 13.3, 7.0, scale=.8); P('pot_tall', 12.75, 7.0, scale=.85); P('pot_broken', 11.9, 7.0, scale=.7)
P('lantern_hung', 9.35 - .55, 4.0); P('lantern_hung', 19.05, 7.0); P('lantern_lost_hung', 22.3, 7.0); P('cart_wheel', 17.55, 10.86); P('cart_wheel', 18.25, 10.86); P('cart', 17.9, 10.78); [P('rail', 16.5 + i, 11.0) for i in range(6)]
P('crate', 20.2, 10.95, scale=.8); P('daruma', 20.2, 10.52, scale=.55); P('mole', 20.95, 11.05, scale=.7); P('mole_mound', 20.95, 11.02, scale=.8)
for n, x, y, q in (('mushroom_1', 7.85, 7.0, .8), ('mushroom_glow', 11.45, 7.0, .9), ('fern_1', 5.05, 7.02, .9), ('fern_2', 13.85, 7.02, .8), ('moss_1', 6.8, 7.03, .8), ('moss_2', 12.4, 7.03, .8), ('mushroom_glow', 16.35, 10.98, 1), ('fern_1', 19.5, 11.02, .8), ('mushroom_2', 19.2, 11., .8), ('moss_2', 18.6, 11.04, .8), ('mushroom_shelf', 5.0, 6.1, .8)): P(n, x, y, scale=q)
for i, (x, y) in enumerate(((9.1, 5.0), (19.3, 8.3))): t = f'moth{i}'; P('moth', x, y, tag=t, scale=.8); P('moth_wing', x, y - .02, parent=t, scale=.8, phase=.1); P('moth_wing', x, y - .02, parent=t, scale=.8, flip=True, phase=.1)
for i in range(9): P('firefly', 6 + i * 1.7, 5.2 + (i * 37 % 10) / 5 + (4 if i > 5 else 0))
for i, (k, x, y) in enumerate((('copper', 7.4, 2.4), ('copper', 6.3, 2.75), ('copper', 12.5, 2.45), ('silver', 13.95, 4.35), ('copper', 13.6, 1.75), ('gold', 5.95, 3.5), ('silver', 6.5, 7.6), ('copper', 7.45, 8.7), ('gold', 6.45, 10.4), ('silver', 11.6, 8.35), ('silver', 12.35, 12.5), ('copper', 15.4, 6.1), ('gold', 16.6, 5.4), ('silver', 18.4, 5.9), ('copper', 21.4, 12.8), ('amethyst', 15.5, 7.6))): P(f'ore_{k}_{i%3+1}', x, y)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
