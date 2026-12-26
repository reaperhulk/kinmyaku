"""What passes close to the eye: dark shapes in front of everything, for depth. Usage: fronts.py PARTSDIR      writes PARTSDIR/Front<Layer> and PARTSDIR/FrontVillage

low_* rise from the bottom edge of the screen (pivot at their foot), high_* hang from the top edge (pivot at the top), and side_* reach in from the left edge
(pivot at the edge; flip them for the right). They are cut from two or three dark inks with almost no line, so that they never hide what matters or look like things to touch.
Place them by the edges of the screen, not of the room, at depth 1.5: they slide half as fast again as the world. Keep the middle 60 % of the screen clear, draw them over the
figures and under the buttons, and let one or two at a time be in view. The scene front_LAYER lists all of a layer with y counted from the edge they belong to.
"""
from parts import *
from cedar_roots import blob, path
from variety import ring
PARTS.clear(); PLACES.clear(); SETS = {}
PAL.update((k, '#' + v) for k, v in (p.split(':') for p in '''fv1:14243f fv2:1d3553 fv3:2b4a68 fc1:18233a fc2:263650 fc3:3a4c5c fi1:12294a fi2:1d4468 fi3:32698c fr1:2a2144 fr2:46305a fr3:6c4462 fe1:2c1c3c fe2:4e2a46 fe3:74404a fs1:0f2744 fs2:17405e fs3:2a6076 fg1:17193a fg2:292c56 fg3:8a6a3c'''.split()))
L_ = .25                                                          # weight of the few lines there are
def done(name): SETS[name] = dict(PARTS), dict(PLACES); PARTS.clear(); PLACES.clear()
def blade(a, x, L, lean, w, c): return a.fill(taper(curve((x, 12), (x + lean * .1, -L * .45), (x + lean * .4, -L * .85), (x + lean, -L), n=18), np.interp(np.linspace(0, 1, 18), [0, .4, 1], [w * .7, w, 1])), c, L_)
def lay(scene):
    i = 0
    for n in PARTS: x = 3 + 4.6 * i; place(scene, n, x, 0, depth=1.5); i += 1
def fern(a, x, y, ang, L, c1, c2, n=13):
    """A frond that arches: leaflets along a curved rib."""
    t = math.radians(ang); g = 1 if math.cos(t) >= 0 else -1; q = curve((x, y), (x + L * .3 * math.cos(t), y + L * .5 * math.sin(t)), (x + L * .75 * math.cos(t), y + L * .8 * math.sin(t)), (x + L * math.cos(t) * 1.05, y + L * .55 * math.sin(t)), n=n * 3)
    for i in range(3, n * 3 - 1, 2):
        p, d = q[i], q[min(i + 1, n * 3 - 1)] - q[i - 1]; d = d / np.hypot(*d); m = np.array([-d[1], d[0]]); k = L * .21 * math.sin(math.pi * (i / (n * 3)) ** .7) + 5
        for s, c in ((1, c1), (-1, c2)): e = p + (m * s + d * .55) * k; o = p + (m * s * .5 + d * .75) * k * .5; a.fill(path(np.array([p - d * 3, o - d * k * .12, e, (p + e) / 2 - d * k * .02])) + 'Z', c, L_)
    return a.fill(taper(q, np.linspace(6, 1.5, len(q))), c1, 0)

# ---- the village: grass and plumes at the foot, eaves and a door curtain above
a = Art(); r = random.Random(1); [blade(a, r.uniform(-170, 170), r.uniform(60, 190), r.uniform(-70, 70), r.uniform(9, 16), ('fv1', 'fv2')[i % 2]) for i in range(38)]; part('low_grass', a, motion=[bend(.16, 3.1, 1.5)], gust=True)
a = Art()
for x, L, g in ((-60, 330, -1), (-14, 390, 1), (34, 350, 1), (72, 280, 1)):
    c = curve((x, 12), (x, -L * .5), (x + g * 10, -L * .8), (x + g * 60, -L), n=30); a.fill(taper(c, np.linspace(7, 3, 30)), 'fv1', 0)
    for i in range(12): t = i / 11; p = c[int(17 + 12 * t)]; [a.fill(taper(curve(p, (p[0] + k * (9 - 4 * t), p[1] - 12), (p[0] + k * (13 - 6 * t) + g * 4, p[1] - 30), (p[0] + k * (10 - 5 * t) + g * 12, p[1] - 52 + 14 * t), n=8), 9 * np.sin(np.linspace(.5, 3.05, 8)) + .6), ('fv3', 'fv2')[i % 2], L_) for k in (-1, 1)]
[blade(a, x, L, g, 11, 'fv1') for x, L, g in ((-90, 150, -50), (-40, 180, -30), (20, 170, 44), (90, 160, 66))]; part('low_plumes', a, motion=[bend(.26, 3.9, 1.5)], gust=True)
a = Art(); r = random.Random(4); a.fill(taper([(-330, -8), (330, -8)], [56, 56]), 'fv1', 0); [a.fill(f'M{x-22},14a22,22 0 1,0 44,0a22,22 0 1,0 -44,0Z', 'fv2', .6).ell(x, 14, 11, 11, 'fv1', 0) for x in range(-300, 320, 50)]; part('high_eaves', a)
a = Art(); a.fill('M-190,-14H190V2H-190Z', 'fv1', 0); [a.fill(f'M{x},0H{x+88}L{x+86},{118 + 6*(i%2)}Q{x+44},{128 + 6*(i%2)} {x+3},{118 + 6*(i%2)}Z', 'fv2', L_).fill(f'M{x+8},{96}H{x+80}V{102}H{x+8}Z', 'fv3', 0) for i, x in enumerate(range(-186, 180, 94))]; a.fill(ring(0, 52, 26, 20), 'fv3', 0); part('high_curtain', a, motion=[bend(.07, 3.3, 1.3)], gust=True)
a = Art(); a.line('M0,-20V40', 2).fill('M-36,40H36L42,54H-42Z', 'fv1', 0).ell(0, 116, 66, 72, 'fv2', L_).fill('M-40,176H40L34,192H-34Z', 'fv1', 0); [a.stroke(f'M{-66*math.sin(k):.0f},{116-72*math.cos(k):.0f}Q0,{116-72*math.cos(k)+12:.0f} {66*math.sin(k):.0f},{116-72*math.cos(k):.0f}', 'fv1', 2.4) for k in np.linspace(.6, 2.5, 7)]; a.fill('M-6,192H6L12,244H-12Z', 'fv1', 0); part('high_lantern', a, (0, -20), motion=[sway(3, 4.3)], gust=True)
a = Art(); q = curve((-20, -40), (120, -80), (190, 20), (330, -26), n=40); a.fill(taper(q, np.linspace(34, 6, 40)), 'fv1', 0); r = random.Random(6)
for i in range(6, 40, 4): x, y = q[i]; [a.fill(path(blob(i * 9 + k, 40 - i * .3, 13, .08, 20, 9) + [x + r.uniform(-24, 24), y - 14 + 15 * k]) + 'Z', ('fv2', 'fv3')[k % 2] if k else 'fv1', L_) for k in range(2)]
part('side_pine', a, (-20, -40), motion=[sway(1.3, 5.3)], gust=True); lay('front_village'); done('FrontVillage')

# ---- 1 Cedar Roots
a = Art(); [fern(a, x, 14, g, L, *(('fc2', 'fc1') if i % 2 else ('fc3', 'fc2'))) for i, (x, g, L) in enumerate(((0, -150, 210), (0, -34, 220), (-6, -122, 230), (6, -62, 240), (0, -92, 200)))]; part('low_fern', a, motion=[bend(.09, 4.7, 1.4)], gust=True)
a = Art(); a.fill('M-260,16C-230,-20 -190,-20 -160,-54C-120,-106 -60,-110 -14,-70C20,-40 70,-46 110,-80C160,-110 220,-70 270,16Z', 'fc1', 0).fill('M-160,-54C-120,-106 -60,-110 -14,-70C-60,-88 -110,-80 -150,-38ZM110,-80C160,-110 220,-70 250,-20C210,-66 160,-76 112,-62Z', 'fc2', 0)
for x, y, h, q in ((-86, -92, 70, 40), (-38, -80, 46, 27), (170, -88, 56, 33)): a.fill(taper([(x, y + 14), (x + 3, y - h)], [15, 10]), 'fc2', L_).fill(f'M{x-q},{y-h}C{x-q},{y-h-q*1.1} {x+q},{y-h-q*1.1} {x+q},{y-h}Q{x},{y-h+9} {x-q},{y-h}Z', 'fc3', L_)
part('low_root', a)
def roots(seed, n, w, L, c): 
    r = random.Random(seed); a = Art(); a.fill(f'M{-w-30},-30H{w+30}C{w},8 {w*.5:.0f},14 0,16C{-w*.5:.0f},14 {-w},8 {-w-30},-30Z', c[0], 0)
    for i in range(n): x = (i / (n - 1) - .5) * 2 * w; l = L * r.uniform(.45, 1); g = r.uniform(-34, 34); a.fill(taper(curve((x, -10), (x + g, l * .3), (x - g, l * .65), (x + g * .6, l), n=24), np.linspace(r.uniform(14, 26), 2, 24)), c[i % len(c)], L_)
    return a
part('high_roots', roots(2, 9, 190, 280, ('fc1', 'fc2', 'fc1', 'fc3')), motion=[bend(.05, 5.9, 1.6)], gust=True)
a = Art(); r = random.Random(3)
for i in range(13): x = -150 + 25 * i; l = r.uniform(70, 230); a.fill(taper([(x, -10), (x + 3, l)], [3, 2]), 'fc1', 0); [a.ell(x + s * 9, y, 10, 5.4, ('fc2', 'fc3')[j % 2], 0) for j, y in enumerate(np.arange(8, l, 13)) for s in ((-1) ** j,)]
part('high_vines', a, motion=[bend(.09, 4.9, 1.4)], gust=True)
a = Art(); q = curve((-30, 60), (90, -30), (170, 60), (330, -40), n=40); a.fill(taper(q, np.linspace(92, 8, 40)), 'fc1', 0); a.fill(taper(q[:34] - [0, 14], np.linspace(18, 3, 34)), 'fc2', 0); [a.fill(taper(curve(q[i], q[i] + [20, 40], q[i] + [-6, 80], q[i] + [14, 120 - i], n=16), np.linspace(15, 2, 16)), 'fc2' if i % 2 else 'fc1', L_) for i in (8, 15, 21, 28)]; part('side_root', a, (-30, 60)); lay('front_cedar_roots'); done('FrontCedarRoots')

# ---- 2 Fire and Ice
def crystals(rows, c, down=False):
    a = Art(); g = -1 if not down else 1
    for i, (x, L, w, lean) in enumerate(rows): t = (x + lean, g * L); a.poly([(x - w, -g * 14), (x - w * .7 + lean * .6, g * L * .66), t, (x + w * .8 + lean * .6, g * L * .6), (x + w, -g * 14)], c[i % len(c)], L_); a.poly([(x - w * .1, -g * 14), (x - w * .1 + lean * .6, g * L * .64), t, (x + w * .8 + lean * .6, g * L * .6), (x + w, -g * 14)], c[(i + 1) % len(c)], 0)
    return a
part('low_ice', crystals(((-150, 90, 40, -50), (-96, 170, 44, -44), (-36, 240, 48, -14), (30, 190, 44, 26), (90, 120, 40, 50), (146, 70, 36, 56)), ('fi1', 'fi2'))); part('low_basalt', (lambda a: [a.poly([(x - 27, 14), (x - 27, -h), (x - 10, -h - 13), (x + 18, -h - 8), (x + 27, -h + 3), (x + 27, 14)], 'fi1', 0).poly([(x - 27, -h), (x - 10, -h - 13), (x + 18, -h - 8), (x + 27, -h + 3), (x + 4, -h + 11)], 'fi2', 0) for x, h in zip(range(-162, 170, 54), (60, 120, 180, 140, 90, 130, 50))] and a)(Art()))
part('high_icicles', crystals([(x, L, 15, 0) for x, L in zip(range(-190, 200, 27), (90, 190, 130, 250, 160, 80, 210, 290, 140, 100, 230, 120, 180, 90, 130))], ('fi1', 'fi2', 'fi1', 'fi3'), True))
a = Art().fill('M-280,16C-220,-46 -140,-66 -60,-52C20,-84 130,-80 180,-44C230,-40 266,-14 290,16Z', 'fi2', 0).fill('M-280,16C-220,-46 -140,-66 -60,-52C-130,-44 -190,-20 -220,16ZM-60,-52C20,-84 130,-80 180,-44C100,-62 30,-52 -20,-24Z', 'fi3', 0); part('low_snow', a)
a = Art(); [a.poly([(-30, y - h), (L * .7, y - h * .3), (L, y), (L * .6, y + h * .5), (-30, y + h)], c, 0) for y, h, L, c in ((-70, 46, 180, 'fi1'), (30, 56, 290, 'fi2'), (110, 34, 150, 'fi1'))]; a.poly([(-30, -16), (170, 4), (290, 30), (160, 26), (-30, 30)], 'fi3', 0); part('side_ice', a, (-30, 30)); lay('front_fire_and_ice'); done('FrontFireAndIce')

# ---- 3 Rose City
a = Art(); [fern(a, 0, -150, g, L, 'fr2', 'fr1', 11) for g, L in ((-160, 200), (-20, 210), (-120, 200), (-58, 210), (170, 150), (10, 160))]; a.fill(taper(curve((14, 14), (-10, -50), (10, -110), (0, -156)), np.linspace(30, 19, 24)), 'fr1', 0); part('low_palm', a, motion=[bend(.05, 5.1, 1.3)], gust=True)
a = Art(); a.fill('M-240,16V-20C-220,-44 -170,-44 -150,-20H-70V-130H-84V-150H20V-130H6V-20H70C100,-54 190,-54 240,16Z', 'fr1', 0).fill('M-84,-150H20V-130H-84Z', 'fr3', 0).fill('M-22,-130H-8V-20H-22ZM-50,-130H-40V-20H-50Z', 'fr2', 0).fill('M70,-20C100,-54 190,-54 240,16H200C170,-26 110,-30 70,-20Z', 'fr2', 0); part('low_column', a)
a = Art(); 
for x, L, s in ((-120, 60, .9), (0, 130, 1.25), (120, 40, .8)): a.fill(f'M{x-2},-20H{x+2}V{L}H{x-2}Z', 'fr1', 0).fill(f'M{x-13*s:.0f},{L}H{x+13*s:.0f}L{x+30*s:.0f},{L+28*s:.0f}H{x-30*s:.0f}ZM{x-30*s:.0f},{L+28*s:.0f}H{x+30*s:.0f}L{x+24*s:.0f},{L+92*s:.0f}H{x-24*s:.0f}ZM{x-24*s:.0f},{L+92*s:.0f}H{x+24*s:.0f}L{x},{L+124*s:.0f}Z', 'fr1', L_); [a.ell(x + u * s, L + v * s, 4.4 * s, 6 * s, 'fr3', 0) for u in (-15, 0, 15) for v in (44, 62, 80)]
part('high_lamps', a, (0, -20), motion=[sway(1.8, 4.7)], gust=True)
a = Art().fill('M-300,-30H300V10C290,24 270,34 252,34V24C200,30 176,66 172,110H150C140,60 80,34 0,34C-80,34 -140,60 -150,110H-172C-176,66 -200,30 -252,24V34C-270,34 -290,24 -300,10Z', 'fr1', 0); [a.fill(f'M{x-9},4L{x},-7L{x+9},4L{x},15Z', 'fr3', 0) for x in range(-270, 280, 36)]; part('high_arch', a)
a = Art(); a.fill('M-30,-170C50,-150 80,-96 74,-40C120,-30 150,4 136,50C160,90 130,150 -30,170Z', 'fr1', 0); [a.fill(taper(curve((-30, y), (30, y - 16), (60, y + 10), (L, y - 4), n=20), 11 * np.sin(np.linspace(1.6, 3.1, 20))), c, 0) for y, L, c in ((-116, 48, 'fr2'), (-66, 66, 'fr3'), (-10, 108, 'fr2'), (44, 128, 'fr3'), (96, 118, 'fr2'))]; part('side_rock', a, (-30, 0)); lay('front_rose_city'); done('FrontRoseCity')

# ---- 4 Red Earth
a = Art(); r = random.Random(9); [blade(a, r.uniform(-150, 150), r.uniform(80, 250), r.uniform(-90, 90), r.uniform(6, 10), ('fe1', 'fe2', 'fe3')[i % 3]) for i in range(46)]; part('low_dry_grass', a, motion=[bend(.18, 2.9, 1.5)], gust=True)
a = Art().fill('M-150,16C-140,-60 -110,-80 -100,-150C-92,-190 -66,-190 -60,-150C-50,-200 -30,-250 -6,-250C16,-250 26,-200 32,-140C44,-170 66,-168 72,-130C84,-80 120,-50 140,16Z', 'fe1', 0).fill('M-6,-250C16,-250 26,-200 32,-140C44,-60 60,-20 70,16H30C20,-80 10,-180 -6,-250Z', 'fe2', 0); [a.ell(x, y, 7, 9, 'fe3', 0) for x, y in ((-80, -90), (-20, -160), (-40, -60), (6, -90), (84, -50), (-100, -30))]; part('low_termites', a)
def leaves(seed, n, L, c, w): 
    r = random.Random(seed); a = Art(); 
    for i in range(n):
        x = (i / (n - 1) - .5) * 330; l = L * r.uniform(.5, 1); q = curve((x * .8, -20), (x, l * .3), (x + 18, l * .6), (x + r.uniform(-30, 30), l), n=20); a.fill(taper(q, np.linspace(6, 2, 20)), c[0], 0)
        for j in range(3, 20, 2): p = q[j]; s = (-1) ** (j // 2); a.fill(f'M{p[0]:.0f},{p[1]:.0f}C{p[0]+s*w*.6:.0f},{p[1]-4:.0f} {p[0]+s*w:.0f},{p[1]+w*.5:.0f} {p[0]+s*w*1.05:.0f},{p[1]+w*1.5:.0f}C{p[0]+s*w*.4:.0f},{p[1]+w*1.1:.0f} {p[0]:.0f},{p[1]+w*.6:.0f} {p[0]:.0f},{p[1]:.0f}Z', c[1 + (i + j) % 2], L_)
    return a
part('high_gum_leaves', leaves(5, 9, 240, ('fe1', 'fe1', 'fe2'), 22), motion=[bend(.10, 4.3, 1.4)], gust=True); part('high_baobab_roots', roots(8, 8, 200, 250, ('fe1', 'fe2', 'fe1')), motion=[bend(.04, 6.1, 1.6)], gust=True)
a = Art(); q = curve((-30, 40), (80, 10), (160, -30), (290, -20), n=30); a.fill(taper(q, np.linspace(60, 8, 30)), 'fe1', 0); [a.fill(taper(curve(q[i], q[i] + [20, -30], q[i] + [40, -60], q[i] + [70, -78], n=12), np.linspace(16, 4, 12)), 'fe1', 0) for i in (12, 19)]; [a.fill(path(blob(i * 7, 66, 19, .07, 24, 7) + [x, y]) + 'Z', c, L_) for i, (x, y, c) in enumerate(((176, -106, 'fe2'), (232, -110, 'fe1'), (300, -34, 'fe2'), (246, -60, 'fe3')))]; part('side_acacia', a, (-30, 40), motion=[sway(1.1, 5.7)], gust=True); lay('front_red_earth'); done('FrontRedEarth')

# ---- 5 Edge of the Sea
a = Art()
for x, L, g, c in ((-110, 210, -30, 'fs1'), (-64, 320, 24, 'fs2'), (-16, 260, -20, 'fs1'), (34, 360, 30, 'fs2'), (84, 240, -16, 'fs1'), (126, 170, 30, 'fs3')):
    t = np.linspace(0, 1, 40); X = x + g * t + 15 * np.sin(t * 9 + x); w = 26 * np.sin(np.clip(t * 2.8 + .5, 0, 3.0)) + 3; w = w * (1 + .22 * np.sin(t * 40)); a.fill(taper(np.c_[X, 12 - L * t], w), c, L_)
part('low_kelp', a, motion=[bend(.24, 5.3, 1.5, .5)], gust=True)
def coral(seed, c):
    r = random.Random(seed); a = Art()
    def grow(x, y, g, L, w, d):
        u, v = x + L * math.cos(g), y + L * math.sin(g); a.fill(taper(curve((x, y), (x + L * .3 * math.cos(g), y + L * .4 * math.sin(g)), (u - L * .2 * math.cos(g), v - L * .3 * math.sin(g)), (u, v), n=10), np.linspace(w, w * .78, 10)), c[d % len(c)], 0); a.ell(u, v, w * .42, w * .42, c[d % len(c)], 0)
        if d < 3: [grow(u, v, g + s + r.uniform(-.2, .2), L * .74, w * .72, d + 1) for s in (-.55, .5)]
    [grow(x, 16, g, 80, 32, 0) for x, g in ((-60, -1.9), (0, -1.5), (64, -1.2))]; return a
part('low_coral', coral(3, ('fs1', 'fs1', 'fs2', 'fs3')))
a = Art(); [a.poly([(x - 30, 14), (x - 30, -h), (x - 14, -h - 13), (x + 16, -h - 13), (x + 30, -h), (x + 30, 14)], 'fs1', 0).poly([(x - 30, -h), (x - 14, -h - 13), (x + 16, -h - 13), (x + 30, -h), (x + 14, -h + 11), (x - 16, -h + 11)], 'fs3', 0) for x, h in zip(range(-150, 160, 60), (50, 110, 80, 150, 100, 40))]; part('low_columns', a)
a = Art(); a.stroke(''.join(f'M{x},-20Q{x+26},{60} {x+4},{150 + 30 * math.sin(x / 40):.0f}M{x},-20Q{x-26},{60} {x-4},{150 + 30 * math.sin(x / 40):.0f}' for x in range(-150, 160, 30)), 'fs2', 3).stroke(''.join(f'M-164,{y}Q0,{y+30} 164,{y}' for y in (20, 56, 92, 126)), 'fs2', 3); [a.ell(x, 4 + 9 * math.cos(x / 70), 15, 15, 'fs1', 0).ell(x - 4, 9 * math.cos(x / 70), 5, 5, 'fs3', 0) for x in range(-150, 160, 60)]; part('high_net', a, motion=[bend(.05, 5.1, 1.4)], gust=True)
part('high_stalactites', roots(12, 10, 200, 190, ('fs1', 'fs2', 'fs1')))
a = Art(); a.fill('M-30,-120C60,-120 100,-60 70,-10C130,10 120,90 60,100C30,140 0,150 -30,150Z', 'fs1', 0); [a.fill(taper(curve((x, y), (x + 60, y - 30), (x + 80, y + 10), (x + L, y - 14), n=20), np.linspace(20, 3, 20)), c, L_) for x, y, L, c in ((50, -70, 150, 'fs2'), (70, 10, 190, 'fs1'), (60, 60, 140, 'fs3'))]; part('side_weed', a, (-30, 10), motion=[sway(1.6, 5.9)], gust=True); lay('front_edge_of_the_sea'); done('FrontEdgeOfTheSea')

# ---- the Seam: edges of broken bowls with their mends in dull gold
def bowl(R, a0, a1, w, c):
    t = np.radians(np.linspace(a0, a1, 50)); a = Art(); a.poly([*zip(R * np.cos(t), R * np.sin(t)), *zip((R - w) * np.cos(t[::-1]), (R - w) * np.sin(t[::-1]))], c, 0); a.poly([*zip((R - w) * np.cos(t), (R - w) * np.sin(t)), *zip((R - w - 11) * np.cos(t[::-1]), (R - w - 11) * np.sin(t[::-1]))], 'fg3', 0); r = random.Random(R)
    for k in (.2, .46, .74): g = np.radians(a0 + (a1 - a0) * k); p = [((R - w * u) * math.cos(g + r.uniform(-.05, .05)), (R - w * u) * math.sin(g + r.uniform(-.05, .05))) for u in (0, .3, .6, 1)]; a.fill(taper(p, [5, 7, 6, 8]), 'fg3', 0)
    return a
part('low_bowl', Art().add(bowl(330, 25, 155, 90, 'fg1'), 0, -310)); part('high_bowl', Art().add(bowl(300, 205, 335, 84, 'fg1'), 0, 292)); part('high_cranes', (lambda a: [a.fill(f'M{x-1.5},-20H{x+1.5}V{L}H{x-1.5}Z', 'fg1', 0) and [a.fill(f'M{x-26},{y-12}L{x-4},{y}L{x},{y-24}L{x+7},{y}L{x+30},{y-14}L{x+10},{y+12}L{x-6},{y+12}Z', ('fg2', 'fg1', 'fg3')[(j + i) % 3], L_) for j, y in enumerate(range(20, L, 36))] for i, (x, L) in enumerate(((-130, 130), (-66, 230), (0, 170), (64, 260), (130, 140)))] and a)(Art()), (0, -20), motion=[bend(.06, 5.3, 1.4)], gust=True)
a = Art(); [a.poly([(x + u * s, y + v * s) for u, v in ((-60, 30), (-30, -50), (34, -62), (62, 8), (10, 44))], c, 0).fill(taper([(x - 30 * s, y - 50 * s), (x + 4 * s, y - 10 * s), (x + 10 * s, y + 44 * s)], [6, 8, 6]), 'fg3', 0) for x, y, s, c in ((-150, -10, 1, 'fg1'), (-40, -26, 1.3, 'fg2'), (80, -14, 1.1, 'fg1'), (170, 0, .8, 'fg2'))]; part('low_shards', a); lay('front_the_seam'); done('FrontTheSeam')
if __name__ == '__main__':
    for folder, (parts, places) in SETS.items(): PARTS.clear(); PARTS.update(parts); PLACES.clear(); PLACES.update(places); export(f'{sys.argv[1]}/{folder}')
