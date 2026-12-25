"""Large things for the hall of the Seam and its side rooms. Usage: wonders.py PARTSDIR      writes PARTSDIR/SeamWonders

mural_LAYER       five lacquer screens in gold on black, 3 tiles wide and 2 high, that tell of the layers the player came through; hang them on the wall
koi_*             two golden carp that swim through the air; copy the families `koi_1` and `koi_2`, which drift around the place they are put
gold_tree         a cherry of cracked porcelain with leaves of gold, 5 tiles wide and 4 high, the family `tree`
moon_gate_*       a round gate, broken or mended, 4 tiles wide and high, to walk through
shard_ring        pieces of the bowl that turn slowly in the air, for before the great bowl is joined
sand_clock_*      a tall hourglass whose sand is gold, the family `clock`
"""
from parts import *
from cedar_roots import blob, path
from variety import ring, leaf, flower
from landmarks import box, arch, lit, courses, mound
PARTS.clear(); PLACES.clear()
G1, G2, G3 = 'gold', 'gold1', 'gold2'
def gl(a, d, w=2.6, c=G1): return a.stroke(d, c, w)
def screen():
    a = Art(); box(a, -214, -292, 214, 0, 'gold2', 1); box(a, -206, -284, 206, -8, 'vault2'); [a.line(f'M{x},-284V-8', 1) for x in (-103, 0, 103)]; [a.fill(f'M{gx*214},{y}h{-gx*30}l{gx*30},{30 if y < -100 else -30}Z', 'gold', .6) for gx in (-1, 1) for y in (-292, 0)]; return a
def dust(a, seed, n=60): r = random.Random(seed); [a.ell(r.uniform(-200, 200), r.uniform(-278, -14), q, q, r.choice((G1, G2, G3)), 0) for q in [r.uniform(.8, 2) for _ in range(n)]]; return a
def m_cedar():
    a = dust(screen(), 1)
    for x, w in ((-150, 34), (-60, 26), (70, 30), (158, 38)): a.fill(taper([(x, -284), (x + 4, -170), (x - 2, -90)], [w, w * .8, w * .7]), 'root', .6); [a.fill(taper(curve((x, -96), (x + q * .4, -80), (x + q * .5, -40), (x + q, -14), n=16), np.linspace(w * .4, 3, 16)), 'root', .5) for q in (-52, -18, 22, 56)]; [gl(a, f'M{x+d},-280Q{x+d+4},-180 {x+d-1},-94', 1.6) for d in (-6, 5)]
    for x, y in ((-104, -196), (10, -226), (118, -186)): a.line(f'M{x},-284V{y}', .5); a.ell(x, y + 14, 15, 17, 'glow_paper', .6).fill(f'M{x-8},{y-4}h16v4h-16ZM{x-8},{y+29}h16v4h-16Z', G3, .4)
    a.fill('M-24,-12V-44H-18V-60L8,-76L34,-60H28V-44V-12Z', 'red', .6).fill('M-30,-56L4,-86L40,-56L34,-54L4,-76L-24,-54Z', G1, .5); [a.ell(-190 + 22 * i, -14 - 3 * (i % 2), 13, 8, ('pine2', 'leaf')[i % 2], .4) for i in range(18)]; return a
def m_ice():
    a = dust(screen(), 2)
    for i, c in enumerate(('teal', 'am2', 'teal')): a.fill(taper(curve((-206, -230 + 22 * i), (-80, -290 + 34 * i), (60, -170 + 14 * i), (206, -250 + 20 * i), n=40), 16 + 7 * np.sin(np.linspace(0, 9, 40))), c, 0); gl(a, path(curve((-206, -238 + 22 * i), (-80, -298 + 34 * i), (60, -178 + 14 * i), (206, -258 + 20 * i), n=40)), 1.8)
    a.fill('M-206,-8V-70L-150,-128L-118,-96L-84,-140L-30,-60L0,-8Z', 'ice3', .8).fill('M-150,-128L-118,-96L-130,-70L-160,-84ZM-84,-140L-52,-92L-76,-76L-100,-104Z', 'ice1', .4); a.fill('M10,-8L92,-170H126L206,-24V-8Z', 'basalt3', .8).fill('M92,-170H126L132,-156C124,-140 128,-110 118,-90C112,-60 122,-40 114,-8H96C104,-50 92,-90 100,-120C102,-140 94,-150 92,-170Z', 'glow_lava', .4)
    for x, y, q in ((96, -196, 14), (116, -214, 18), (142, -226, 15)): a.ell(x, y, q, q * .8, 'ag2', .5)
    [a.fill(f'M{x-9},-10C{x-14},-40 {x-8},-50 {x},-50C{x+8},-50 {x+14},-40 {x+9},-10Z', 'vault2', .7).fill(f'M{x-6},-12C{x-8},-34 {x+8},-34 {x+6},-12Z', 'ag1', 0).fill(f'M{x+5},-42l9,3l-8,3Z', G1, .3) for x in (-54, -26, -2)]; return a
def m_rose():
    a = dust(screen(), 3); a.ell(120, -214, 32, 32, G1, .6)
    for i, c in enumerate(('rose4', 'rose3', 'rose2')): a.poly([(-206, -8), *[(x, -150 + 38 * i - 24 * math.sin(x / (60 + 9 * i) + i * 2)) for x in np.linspace(-206, 206, 50)], (206, -8)], c, .5); gl(a, path(np.array([(x, -150 + 38 * i - 24 * math.sin(x / (60 + 9 * i) + i * 2)) for x in np.linspace(-204, 204, 50)])), 1.8)
    a.fill('M-170,-40L-110,-150L-50,-40Z', 'sand2', .8).fill('M-110,-150L-50,-40H-90Z', 'sand3', 0).fill('M-76,-34L-36,-106L4,-34Z', 'sand2', .8)
    for x, s in ((40, 1), (104, .9), (164, .8)):                      # a line of camels
        k = Art().stroke('M-22,-30V0M-14,-30V0M16,-30V0M24,-30V0', G1, 4).fill('M-28,-26C-30,-46 -14,-62 0,-62C12,-62 26,-46 30,-30C32,-40 34,-60 44,-66L58,-62L56,-56L48,-54C44,-40 40,-24 28,-22C10,-18 -14,-18 -28,-26Z', G1, .7).fill('M-14,-54L0,-66L14,-52L10,-38H-12Z', 'red', .5); a.add(k, x, -14, s * .9)
    return a
def m_earth():
    a = dust(screen(), 4); a.ell(-130, -190, 44, 44, 'orange', .6); a.fill('M-206,-8V-44C-120,-58 100,-58 206,-44V-8Z', 'red_e', .6); gl(a, 'M-204,-46C-120,-60 100,-60 204,-46', 2)
    for x, s in ((60, 1.0), (140, .72)): a.fill(path(np.array([(-18, 0), (-20, -90), (-52, -128), (-46, -132), (-12, -108), (-14, -146), (-6, -146), (0, -112), (18, -150), (26, -146), (14, -108), (50, -130), (56, -124), (22, -90), (20, 0)]) * s + [x, -48]) + 'Z', 'roo', .8); [a.ell(x + u * s, -48 + v * s, 24 * s, 11 * s, 'cham', .5) for u, v in ((-54, -134), (-12, -152), (26, -154), (58, -132))]; gl(a, f'M{x-6},-60V{-48-80*s:.0f}M{x+5},-64V{-48-70*s:.0f}', 1.6)
    k = Art().stroke('M-22,-40V0M-12,-40V0M14,-40V0M24,-40V0', G1, 5).fill('M-30,-34C-30,-56 -10,-60 10,-60C20,-84 30,-120 42,-140L62,-134L60,-126L50,-126C46,-100 38,-60 30,-36C10,-28 -14,-28 -30,-34Z', G1, .8); [k.ell(x, y, 4, 4, 'cu3', 0) for x, y in ((-18, -46), (-4, -50), (8, -44), (22, -52), (28, -72), (34, -92), (40, -112))]; a.add(k, -76, -46, 1.05)
    for i, c in enumerate(('glass1', 'pinkf', 'glass4', 'glass1', 'pinkf')): x = -170 + 82 * i; a.poly([(x - 14, -18), (x - 4, -30), (x + 12, -26), (x + 16, -16), (x, -11)], c, .5)
    return a
def m_sea():
    a = dust(screen(), 5)
    for i, c in enumerate(('sea1', 'teal2', 'teal')):
        y = -150 + 44 * i; P = [(x, y - 13 * abs(math.sin((x + 30 * i) / 34)) ** .7) for x in np.linspace(-206, 206, 90)]; a.poly([(-206, -8), *P, (206, -8)], c, .5); gl(a, path(np.array([(np.clip(u, -204, 204), v) for u, v in P])), 2); gl(a, path(np.array([(np.clip(u, -204, 204), v + 11) for u, v in P])), 1)
    a.fill('M-190,-140V-216H-178V-206H-166V-232H-154V-206H-142V-216H-130V-140Z', 'marb3', .7).fill('M-160,-232L-160,-256L-140,-249L-160,-242Z', 'red', .4); a.fill('M60,-150C54,-176 58,-226 66,-236H98C106,-226 110,-176 104,-150Z', 'moai', .8).fill('M78,-216L74,-190H92L88,-216Z', 'moai1', .5).line('M66,-218H80M86,-218H100M74,-176H92', .9)
    a.fill('M-54,-120C-20,-104 40,-104 66,-122L50,-92H-34Z', 'red', .8).fill('M4,-122V-214L52,-134H4ZM-2,-134V-200L-36,-134Z', 'cream', .7)
    for x, y, s, g in ((-120, -50, 1, 1), (100, -66, .8, -1), (10, -34, .8, 1)): a.fill(f'M{x-g*28*s},{y}C{x-g*10*s},{y-17*s} {x+g*14*s},{y-15*s} {x+g*26*s},{y}C{x+g*14*s},{y+14*s} {x-g*10*s},{y+15*s} {x-g*28*s},{y}L{x-g*46*s},{y-14*s}L{x-g*41*s},{y}L{x-g*46*s},{y+14*s}Z', G1, .7).ell(x + g * 15 * s, y - 3, 2, 2, 'dark', 0).line(f'M{x+g*4*s},{y-11*s}q{g*6},{11*s} 0,{21*s}', .7)
    return a
for n, d in (('cedar', m_cedar), ('ice', m_ice), ('rose', m_rose), ('earth', m_earth), ('sea', m_sea)): part(f'mural_{n}', d())
part('mural_glint', Art().fill('M0,-20L3,-3L20,0L3,3L0,20L-3,3L-20,0L-3,-3Z', 'glow_gold1', 0), motion=[squash(3.3, x=(-.5, 1), y=(-.5, 1))])
# ---- golden carp: the head leads, the body bends and the tail follows
def koi(c1, c2, c3):
    a = Art(); a.fill('M150,0C140,-34 96,-52 40,-46C-20,-40 -80,-20 -128,-7V7C-80,20 -20,40 40,46C96,52 140,34 150,0Z', c1)
    for i in range(11):
        for j in range(-3, 4): x = 84 - 18 * i + (9 if j % 2 else 0); w = 40 * (1 - (max(0, 60 - x) / 210)) ; y = j * 11; (a.stroke(f'M{x},{y-6}q-9,6 0,12', c3, 1.8) if abs(y) < w - 9 else None)
    a.fill('M20,-47C0,-74 -40,-76 -62,-58C-50,-48 -44,-40 -40,-32Z', c2, .8).line('M8,-48L-20,-66M-6,-44L-38,-62M-20,-40L-52,-58', .7); a.fill('M150,0C140,-34 112,-46 96,-49C82,-30 82,30 96,49C112,46 140,34 150,0Z', c2, .9).ell(120, -14, 7, 7, 'white', .7).ell(122, -14, 3.6, 3.6, 'dark', 0); return a.stroke('M146,8C158,12 162,22 158,30M142,14C148,22 148,30 142,36', c3, 3)
def tail(c2): return Art().fill('M8,-7C-20,-14 -50,-44 -92,-52C-76,-30 -70,-12 -62,0C-70,12 -76,30 -92,52C-50,44 -20,14 8,7Z', c2).line('M0,-3C-30,-10 -56,-30 -78,-42M0,3C-30,10 -56,30 -78,42M-4,0H-56', .7)
def fin(c2): return Art().fill('M0,-8C-10,6 -34,34 -62,40C-58,16 -42,-6 -14,-16Z', c2).line('M-8,-6C-22,8 -36,22 -52,30M-14,-10C-28,0 -42,14 -54,20', .6)
for i, (c1, c2, c3) in enumerate((('glow_gold', 'gold1', 'gold2'), ('white', 'red', 'ag3'))):
    part(f'koi_{i+1}', koi(c1, c2, c3), motion=[bob(1.3 - .2 * i, .34, 9.7 + i, 17.3 + 2 * i), sway(6, 9.7 + i)]); part(f'koi_{i+1}_tail', tail(c2), motion=[sway(17, 1.7 + .2 * i), bend(.10, 1.7 + .2 * i, 1.3, .5, 'x')]); part(f'koi_{i+1}_fin', fin(c2), motion=[sway(12, 2.3)])
# ---- a tree of porcelain, joined with gold
def trunk():
    a = Art(); c = np.concatenate([curve((0, 10), (-34, -80), (52, -170), (6, -270)), curve((6, -270), (-14, -320), (20, -360), (12, -420))[1:]]); lim = [((-2, -150), (-60, -190), (-120, -200), (-206, -262)), ((22, -190), (80, -210), (140, -250), (214, -268)), ((4, -270), (-50, -310), (-90, -350), (-142, -392)), ((8, -300), (60, -330), (90, -370), (140, -410))]
    [a.fill(taper(curve(*q), np.linspace(24, 6, 24)), 'white') for q in lim]; a.fill(taper(c, np.linspace(58, 14, len(c))), 'white'); a.fill(taper(c + [11, 0], np.linspace(17, 3, len(c))), 'pearl2', 0); a.fill('M-86,10C-50,0 -36,-14 -27,-40C-10,-34 10,-36 27,-46C36,-20 58,-4 96,10Z', 'white').fill('M27,-46C36,-20 58,-4 96,10H40C32,-8 26,-20 14,-41Z', 'pearl2', 0); r = random.Random(5)
    for i in range(5, 44, 5): x, y = c[i]; w = 26 - i * .4; q = [(x - w, y + r.uniform(-9, 9)), (x - w * .3, y + r.uniform(-12, 12)), (x + w * .3, y + r.uniform(-12, 12)), (x + w, y + r.uniform(-9, 9))]; a.fill(taper(q, [6, 5, 6, 4]), 'glow_seam', .4)
    for q in lim:
        k = curve(*q)
        for i in (6, 13): x, y = k[i]; a.fill(taper([(x - 7, y - 12), (x + 2, y), (x - 3, y + 12)], [4, 5, 4]), 'glow_seam', .3)
    [a.fill(path(np.array([(-7, -5), (0, -8), (7, -4), (6, 5), (-3, 7)]) * 1.5 + [x, y]) + 'Z', 'glaze', .5) for x, y in ((-6, -60), (14, -120), (22, -180), (-60, -186), (120, -238), (4, -240))]; return a
part('gold_tree', trunk())
def crown(seed, w, h):
    r = random.Random(seed); a = Art(); P = sorted(((r.gauss(0, w * .25), r.gauss(0, h * .25)) for _ in range(46)), key=lambda q: -q[1])
    for i, (x, y) in enumerate(P): t = r.uniform(0, 6.283); q = 21; a.add(Art().fill('M0,-13C-10,-8 -15,2 -8,11C-4,14 4,14 8,11C15,2 10,-8 0,-13Z', ('glow_seam', 'gold', 'glow_seam1', 'gold1', 'gold2')[int(i / 46 * 3 + r.random() * 2)], .8).line('M0,-8V12', .4), x, y, 1.12, False, math.degrees(t))
    return a
for i, (w, h) in enumerate(((210, 120), (170, 100), (140, 90))): part(f'gold_crown_{i+1}', crown(4 + i, w, h), motion=[sway(1.8, 5.1 + i), bob(.012, .02, 5.1 + i)], gust=True)
part('gold_leaf_fall', Art().fill('M0,-13C-10,-8 -15,2 -8,11C-4,14 4,14 8,11C15,2 10,-8 0,-13Z', 'glow_seam', .7), motion=[bob(.5, .9, 7.3, 4.1), sway(70, 2.9), squash(2.3, x=(.3, 1))])
# ---- the round gate
def gate(m):
    a = Art(); cy = -238; r = random.Random(3); N = 18
    for i in range(N):
        t0, t1 = [math.radians(100 + 340 * k / N) for k in (i, i + 1)]; gone = not m and i in (6, 7, 11); 
        if gone: continue
        d = 0 if m else r.uniform(-7, 7); q = [(d + R * math.cos(t), cy + d * .6 + R * math.sin(t)) for R, T in ((232, np.linspace(t0, t1, 6)), (176, np.linspace(t1, t0, 6))) for t in T]; a.poly(q, ('vault1', 'farseam3')[i % 2]); t = (t0 + t1) / 2; a.ell(d + 204 * math.cos(t), cy + d * .6 + 204 * math.sin(t), 11, 11, 'glaze', .6).ell(d + 204 * math.cos(t), cy + d * .6 + 204 * math.sin(t), 5, 5, 'white', .3)
    if m:
        for i in range(N + 1): t = math.radians(100 + 340 * i / N); k = r.uniform(-.03, .03); a.fill(taper([(174 * math.cos(t), cy + 174 * math.sin(t)), (204 * math.cos(t + k), cy + 204 * math.sin(t + k)), (234 * math.cos(t), cy + 234 * math.sin(t))], [6, 8, 6]), 'glow_seam', .4)
        a.fill(ring(0, cy, 177, 171), 'glow_seam1', 0)
    box(a, -252, -34, 252, 8, 'vault'); box(a, -266, -10, 266, 8, 'vault1'); [a.line(f'M{x},-34v24', .5) for x in range(-200, 240, 56)]
    if m: a.fill(taper([(-190, -34), (-172, -20), (-180, -8), (-160, 8)], [6, 7, 5, 6]), 'glow_seam', .3).fill(taper([(120, -34), (138, -22), (128, -8), (146, 8)], [6, 7, 5, 6]), 'glow_seam', .3)
    else: a.poly([(-128, -8), (-140, -44), (-104, -66), (-78, -34), (-90, -8)], 'farseam3').poly([(92, -8), (84, -40), (122, -56), (146, -30), (140, -8)], 'vault1')
    return a
part('moon_gate_broken', gate(False)); part('moon_gate_mended', gate(True))
part('moon_gate_veil', Art().ell(0, 0, 172, 172, 'glow_seam1', 0), fade=('y', .30, .06), motion=[squash(4.3, x=(.985, 1), y=(.985, 1))])
a = Art(); r = random.Random(8)
for i in range(16):
    t = i / 16 * 6.283; R = 210 + r.uniform(-24, 24); q = np.array([(math.cos(k) * r.uniform(17, 34), math.sin(k) * r.uniform(13, 28)) for k in np.linspace(0, 6.283, 6)[:-1]]) + [R * math.cos(t), R * math.sin(t)]; a.poly(q, ('white', 'glaze', 'white', 'pearl2')[i % 4]); a.fill(taper([q[0], q[1], q[2]], [4, 5, 4]), 'glow_seam', .3)
part('shard_ring', a, motion=[spin(5), squash(7.3, x=(.97, 1.03), y=(.97, 1.03))])
# ---- the clock of gold sand
a = Art().fill('M-66,8H66V-10H-66ZM-66,-292H66V-310H-66Z', 'glaze').fill('M-58,-10H58V-20H-58ZM-58,-282H58V-292H-58Z', 'gold', .7); [a.fill(f'M{x-6},-20V-282H{x+6}V-20Z', 'glaze1', .8).ell(x, -151, 9, 9, 'gold', .6) for x in (-52, 52)]
glass = 'M-40,-22C-44,-80 -6,-120 -5,-151C-6,-182 -44,-222 -40,-280H40C44,-222 6,-182 5,-151C6,-120 44,-80 40,-22Z'; a.fill(glass, 'glass4', .8).fill('M-37,-236C-30,-210 -8,-184 -5,-152H5C8,-184 30,-210 37,-236Q0,-226 -37,-236Z', 'glow_seam', .5).fill('M-39,-22C-38,-38 -34,-50 -28,-60Q0,-92 28,-60C34,-50 38,-38 39,-22Z', 'glow_seam', .5).stroke('M-30,-270C-34,-236 -22,-212 -12,-190M-31,-34C-32,-60 -20,-88 -10,-110', 'white', 3.4); part('sand_clock', a)
part('sand_clock_stream', Art().fill('M-2.4,0H2.4L3.4,78H-3.4Z', 'glow_seam1', 0), motion=[squash(.37, x=(.7, 1.2)), sway(.8, .9)]); part('sand_clock_grains', Art().ell(-9, -3, 2.4, 2.4, 'glow_seam1', 0).ell(8, -6, 2, 2, 'glow_seam1', 0).ell(1, -11, 2.4, 2.4, 'glow_seam1', 0), motion=[squash(.53, x=(.3, 1.3), y=(.1, 1.2))])
S = 'seam_wonders'; W = lambda *q, **k: place(S, *q, **k); u = 1 / UNIT
for i, n in enumerate(('cedar', 'ice', 'rose', 'earth', 'sea')): W(f'mural_{n}', 2 + 3.5 * i, 0, tag=f'mural_{n}'); [W('mural_glint', 2 + 3.5 * i + dx * u, dy * u, scale=.7, parent=f'mural_{n}', phase=(i * .23 + k * .5) % 1) for k, (dx, dy) in enumerate(((-150 + 40 * i, -200), (90 - 30 * i, -90)))]
W('gold_tree', 21, 0, tag='tree'); [W(f'gold_crown_{n}', 21 + x * u, y * u, scale=s, parent='tree') for n, x, y, s in ((1, -190, -276, .9), (2, 200, -282, .95), (3, -136, -400, .95), (2, 130, -424, .9), (1, 4, -452, .86), (3, 30, -330, .8))]; [W('gold_leaf_fall', 21 + x * u, y * u, scale=.8, parent='tree') for x, y in ((-150, -130), (70, -160), (190, -110))]
W('moon_gate_broken', 26.4, 0); W('moon_gate_veil', 31, -1.695); W('moon_gate_mended', 31, 0)
for i, (x, y, s) in enumerate(((36, -2.2, .74), (36.6, -.9, .60))): k = f'koi_{i+1}'; h = s * u; W(k + '_tail', x - 122 * h, y, scale=s, parent=k); W(k, x, y, scale=s, tag=k); W(k + '_fin', x + 62 * h, y + 24 * h, scale=s, parent=k)
W('shard_ring', 40.6, -1.9); W('sand_clock', 43.6, 0, tag='clock'); W('sand_clock_stream', 43.6, -152 * u, parent='clock'); W('sand_clock_grains', 43.6, -76 * u, parent='clock')
if __name__ == '__main__': export(f'{sys.argv[1]}/SeamWonders')
