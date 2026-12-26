"""What only the places beside the mountain have, and their doorways in the street. Usage: places.py PARTSDIR      writes PARTSDIR/Places

place_doorway        the way home: a small red gate with daylight in it, 1.5 tiles wide and 2 high, standing on the floor
place_stair          the same gate in the street, over steps that go down
place_rope           straw rope with paper across it, while nobody can go in yet
place_gate           one tile of a shut trapdoor of boards; the game puts it over each tile of a gate
stone_light          a stone lantern about a tile high, dark. stone_light_flame is its light, 0.62 tiles above the ground
letter               a lost letter on the floor
path_painting_1..3   old paintings on a worn patch of plaster, 3.4 tiles wide and 2.4 high, hung by the middle of the lower edge
path_bowl, path_crowd, path_gold_1..2, path_wall, path_sun       the last painting in pieces: the great bowl with gold in its cracks, a line of people, and
                     gold that runs away into the rock
garden_beam          one tile of daylight, falling down from its pivot. The game stretches and turns it.
"""
from parts import *
from variety import leaf
from cedar_roots import blob
PARTS.clear(); PLACES.clear()
PAL.update(dict(fresco='#d9c69c', fresco2='#c4ad84', worn='#a98f6c', pig1='#2f5674', pig2='#b4553a', pig3='#d29a3c', pig4='#5e7a5c', pig5='#7c4c64', pig6='#8a6a4c', pink='#2a3354', flesh='#e4bd8c'))

def torii(a, w=92, h=236, c='red', dark='red2'):
    """A small gate of red posts, with its foot at 0."""
    for g in (-1, 1): a.poly([(g * w - 9, -h + 30), (g * w + 9, -h + 30), (g * w + 13, 4), (g * w - 9, 4)], c).fill(f'M{g*w+3},{-h+30}H{g*w+9}L{g*w+13},4H{g*w+4}Z', dark, 0).fill(f'M{g*w-15},6V-16H{g*w+17}V6Z', 'stone2', .8)
    a.fill(f'M{-w-22},{-h+52}H{w+22}V{-h+66}H{-w-22}Z', c).fill(f'M{-w-40},{-h-4}Q0,{-h+18} {w+40},{-h-4}L{w+32},{-h+22}Q0,{-h+40} {-w-32},{-h+22}Z', c).fill(f'M{-w-46},{-h-12}Q0,{-h+12} {w+46},{-h-12}L{w+41},{-h}Q0,{-h+22} {-w-41},{-h}Z', 'wood2', .8)
    return a.fill(f'M-15,{-h+18}H15V{-h+54}H-15Z', 'cream', .8).ell(0, -h + 36, 8, 8, 'gold', .5)
def rope(a, y, w):
    c = curve((-w, y), (-w * .4, y + 24), (w * .4, y + 24), (w, y), n=30); a.fill(taper(c, [8] * 30), 'straw'); a.line('M' + 'M'.join(f'{x-3:.0f},{q-3:.0f}l6,7' for x, q in c[1:-1:2]), .45)
    for k in (6, 14, 22): x, q = c[k]; a.fill(f'M{x-4:.0f},{q+4:.0f}h11l-7,12h9l-8,12h7l-12,18l3,-13h-7l5,-11h-8Z', 'white', .55)
    return a
# ---- doorways
a = Art().fill('M-78,4V-172H78V4Z', 'glow_core', .6).fill('M-78,4V-60C-40,-78 40,-78 78,-60V4Z', 'glow_paper', 0)
[a.fill(f'M{-78+q*13},{4-q*20}H{78-q*13}V{-16-q*20}H{-78+q*13}Z', ('stone', 'stone2')[q % 2], .7) for q in range(5)]; torii(a); rope(a, -164, 84); part('place_doorway', a)
a = Art().fill('M-80,6V-166H80V6Z', 'dark', .6); [a.fill(f'M{-80+q*12},{6-q*0}V{-22+q*3}H{80-q*12}V6Z', ('stone', 'stone2', 'crust')[min(q, 2)], .7) for q in range(3)]
[a.fill(f'M{-76+q*15},{-14-q*17}H{76-q*15}V{-30-q*17}H{-76+q*15}Z', ('stone', 'stone2', 'tile2', 'far1', 'pig1')[q], .6) for q in range(5)]; torii(a); part('place_stair', a)
part('place_rope', rope(Art(), 0, 84), pivot=(0, 0), motion=[sway(1.2, 3.7)], gust=True)
a = Art().fill('M-70,-70H70V70H-70Z', 'wood'); [a.fill(f'M-70,{y}H70V{y+9}H-70Z', 'boot2', 0).line(f'M-70,{y+9}H70', .8) for y in (-36, 0, 36)]; a.fill('M-14,-70H14V70H-14Z', 'iron2', .8); [a.ell(0, y, 5, 5, 'iron1', .5) for y in (-52, -18, 18, 52)]; part('place_gate', a.line('M-70,-70H70V70H-70Z', 1), cell=True)
# ---- the stone lantern
def stone_light():
    a = Art().fill('M-50,6L-44,-12H44L50,6Z', 'stone2').fill('M-34,-12L-28,-24H28L34,-12Z', 'stone').fill('M-15,-24L-12,-56H12L15,-24Z', 'stone').fill('M4,-24L3,-56H12L15,-24Z', 'stone2', 0).fill('M-32,-56H32L26,-68H-26Z', 'stone2')
    a.fill('M-26,-68V-108H26V-68Z', 'stone').fill('M-15,-72V-104H15V-72Z', 'dark', .8).line('M0,-104V-72M-15,-88H15', .5)
    a.fill('M-54,-104C-40,-112 -22,-124 -10,-138H10C22,-124 40,-112 54,-104L48,-96H-48Z', 'stone').fill('M4,-138H10C22,-124 40,-112 54,-104L48,-96H18C22,-110 12,-124 4,-138Z', 'stone2', 0).ell(0, -146, 9, 11, 'stone2')
    for x, y, q in ((-36, -103, 13), (22, -114, 10), (-24, -14, 12), (30, 0, 11)): a.ell(x, y, q, q * .45, 'leaf2', .5)
    return a
part('stone_light', stone_light())
part('stone_light_flame', Art().fill('M-15,16V-17H15V16Z', 'glow_paper', 0).ell(0, 1, 11, 13, 'glow_core', 0).fill('M0,-13C8,-3 7,9 0,12C-7,9 -8,-3 0,-13Z', 'white', 0).line('M0,-17V16M-15,-1H15', .5))
a = Art().fill('M-38,4L-30,-44L36,-38L30,8Z', 'cream').fill('M-30,-44L2,-14L36,-38Z', 'cream2', .8).line('M-38,4L-6,-20M30,8L10,-20', .5).ell(2, -17, 9, 9, 'red', .7).fill('M-46,8Q0,-2 40,12Q0,20 -46,8Z', 'stone2', 0)
part('letter', a, pivot=(0, 4), motion=[sway(2.2, 3.1)])

# ---- the paintings
PAL.update(dict(fresco1='#e8dab4', fresco3='#ccb488', dusk1='#d9a878', dusk2='#c98a68', haze='#dcc9a0', leafgold='#d9a944', leafgold1='#eccb74', leafgold2='#b98534', mt1='#8a9c98', mt2='#6c8890', pig11='#234562', pig21='#8c3f32', pig31='#a67428', pig41='#456048', pig51='#5e384e', pig61='#694f38', robe='#efe0ba', rosy='#d08a68', glaze_='#28527a', glaze1_='#3d6c92', glaze2_='#1b3a5c'))
def edge(w, h, seed, rough=11, step=26):
    """The outline of a patch of plaster that has broken off along its edge. It hangs from 0 upwards."""
    r = random.Random(seed); P = []; n, m = int(2 * w / step), int(h / step)
    for x in np.linspace(-w, w, n)[1:-1]: P.append((x + r.uniform(-7, 7), -h + r.uniform(-rough, rough * .6)))
    for y in np.linspace(-h, 0, m)[1:-1]: P.append((w + r.uniform(-rough, rough * .8), y + r.uniform(-7, 7)))
    for x in np.linspace(w, -w, n)[1:-1]: P.append((x + r.uniform(-7, 7), r.uniform(-rough * .6, rough)))
    for y in np.linspace(0, -h, m)[1:-1]: P.append((-w + r.uniform(-rough * .8, rough), y + r.uniform(-7, 7)))
    return P
def plaster(w, h, seed, sky=('fresco1', 'fresco', 'fresco3'), half=False):
    """A patch of old plaster with paint on it: three tones from top to bottom.
    half: its left side is cut straight and has no outline, because the other half joins it there."""
    r = random.Random(seed); P = edge(w, h, seed); a = Art()
    if half: P = [q for q in P if q[0] > -w + 14]; k = next(i for i, q in enumerate(P) if q[1] > -40 and q[0] < -w + 60); P = P[:k + 1] + [(-w, 0), (-w, -h)]; P = P[-1:] + P[:-1]; a.poly(P, sky[1], 0).line('M' + 'L'.join(f'{x:.1f},{y:.1f}' for x, y in P), 1.1)
    else: a.poly(P, sky[1], 1.1)
    I = [(x if half and x <= -w else x * .985, y * .985 - 2) for x, y in P]; e = 26
    for c, y0, y1 in ((sky[0], -h * 1.1, -h * .60), (sky[2], -h * .20, 20)):                                     # brushed on in long strokes, so the tones meet in fingers
        T = [q for q in I if y0 <= q[1] <= y1]; lim = y1 if y0 < -h else y0; g = np.linspace(w * .97, -w * (1 if half else .97), 40) if y0 < -h else np.linspace(-w * (1 if half else .97), w * .97, 40)
        T = sorted((q for q in T), key=lambda q: math.atan2(q[1] - lim, q[0])); a.poly(T + [(x, lim + 7 * math.sin(x * .021 + seed) + 5 * math.sin(x * .063) * (1 + math.sin(x * .017))) for x in g], c, 0) if len(T) > 4 else None
    for k in range(int(w / 22)): x, y, q = r.uniform(-w * .85, w * .75), r.uniform(-h * .92, -h * .08), r.uniform(30, 90); q = min(q, w * .93 - x); a.fill(taper([(x + q * t, y + 2.5 * math.sin(3 * t + k)) for t in np.linspace(0, 1, 12)], 2.6 * np.sin(np.linspace(.1, 3.04, 12))), 'haze' if k % 2 else sky[2], 0)
    return a, r
def frame(a, r, w, h, c='pig2', half=False):
    """Two painted lines around the picture, worn away in places."""
    for e, q in ((15, 4.6), (25, 1.8)):
        for (x0, y0), (x1, y1) in (((-w + e, -h + e), (w - e, -h + e)), ((w - e, -h + e), (w - e, -e)), ((w - e, -e), (-w + e, -e)), ((-w + e, -e), (-w + e, -h + e))):
            t = 0
            if half and x0 == x1 < 0: continue
            if half: x0, x1 = (-w if v < 0 else v for v in (x0, x1))
            while t < 1: u = min(1, t + r.uniform(.18, .5)); a.fill(taper([(x0 + (x1 - x0) * v, y0 + (y1 - y0) * v) for v in np.linspace(t, u, 8)], [q * .7] + [q] * 6 + [q * .5]), c, 0); t = u + r.uniform(.0, .05)
    return a
def wear(a, r, w, h, n=7):
    """Where the paint has come off, and cracks that fork."""
    for _ in range(n): x, y, q = r.uniform(-w * .95, w * .95), r.uniform(-h * .95, -10), r.uniform(5, 13); v = blob(r.randrange(9999), q * 1.3, q * .8, .22, 22); a.poly(v + [x, y], 'worn', .35).poly(v * .72 + [x + 1.5, y + 1.5], 'fresco3', 0)
    for _ in range(3 + int(w / 200)):
        x, y = r.uniform(-w * .8, w * .8), -h + 4; c = [(x, y)]; [c.append((c[-1][0] + r.uniform(-13, 13), c[-1][1] + r.uniform(12, 24))) for _ in range(r.randint(3, 6))]; a.line('M' + 'L'.join(f'{p:.0f},{q:.0f}' for p, q in c), .5); k = c[len(c) // 2]; a.line(f'M{k[0]:.0f},{k[1]:.0f}l{r.choice((-1, 1)) * 15},9l5,13', .35)
    return a
def clouds(a, x, y, w, rows, c='leafgold', c1='leafgold1'):
    """Bands of gold cloud with round ends, as on painted screens."""
    for k, (dx, q) in enumerate(rows):
        u, v, h = x + dx * w, y + k * 17, 10; a.fill(f'M{u-q*w:.0f},{v-h}H{u+q*w:.0f}a{h},{h} 0 0,1 0,{2*h}H{u-q*w:.0f}a{h},{h} 0 0,1 0,{-2*h}Z', c, .5)
    for k, (dx, q) in enumerate(rows): u, v, h = x + dx * w, y + k * 17, 10; a.fill(f'M{u-q*w+1:.0f},{v-h+1}H{u+q*w-1:.0f}a{h-1},{h-1} 0 0,1 0,{2*h-2}H{u-q*w+1:.0f}a{h-1},{h-1} 0 0,1 0,{2-2*h}Z', c, 0).fill(f'M{u-q*w:.0f},{v-h+3.5}h{q*w*1.3:.0f}v3h{-q*w*1.3:.0f}Z', c1, 0)
    return a
def pine(a, x, y, s, flip=1):
    b = Art().fill(taper(curve((0, 4), (-10, -34), (22, -60), (4, -104)), np.linspace(13, 5, 24)), 'pig6', .6).fill(taper(curve((4, -48), (24, -54), (40, -58), (52, -70)), np.linspace(6, 3, 24)), 'pig6', .5)
    for u, v, q in ((52, -76, 30), (-24, -84, 28), (6, -116, 34)): b.fill(f'M{u-q},{v+6}C{u-q*1.1},{v-6} {u-q*.7},{v-12} {u-q*.4},{v-9}C{u-q*.2},{v-22} {u+q*.3},{v-22} {u+q*.45},{v-9}C{u+q*.8},{v-12} {u+q*1.1},{v-4} {u+q},{v+6}Z', 'pig4', .6).line(''.join(f'M{u+q*k:.0f},{v+3}v-6' for k in (-.6, -.3, 0, .3, .6)), .4)
    return a.add(b, x, y, s, flip < 0)
DEEP = dict(pig1='pig11', pig2='pig21', pig3='pig31', pig4='pig41', pig5='pig51', pig6='pig61')
def person(a, x, y, h, robe, arms='up', hat=None, face=1, hold=None):
    """Somebody as they were painted then: a long robe with wide sleeves, a round face with one eye closed in a smile."""
    import re
    u = h / 100; deep = DEEP[robe]; big = h > 90
    T = lambda d: re.sub(r'(-?[\d.]+),(-?[\d.]+)', lambda m: f'{x+float(m[1])*u*face:.1f},{y-float(m[2])*u:.1f}', d); F = lambda d, c, k=.7: a.fill(T(d), c, k); N = lambda d, k=.5: a.line(T(d), k)
    if hold == 'oar': a.fill(taper([(x + 27 * u * face, y + 2 * u), (x + 27 * u * face, y - 118 * u)], [3.6 * u] * 2), 'pig6', .6); F('M21,118C20,130 21,144 24,150H30C33,144 34,130 33,118Z', 'pig6')
    F('M-13,68C-20,60 -14,46 -14,38C-18,24 -20,10 -22,0C-8,-3 10,-3 23,0C20,12 16,26 13,38C15,48 18,60 12,68Z', robe, .8); F('M4,38C10,24 12,10 11,-2L23,0C20,12 16,26 13,38C15,48 18,60 12,68L6,68C10,56 8,46 4,38Z', deep, 0)
    F('M-21.4,7C-8,3 10,3 21.8,7L23,0C10,-3 -8,-3 -22,0Z', 'robe', .5)                                             # the hem of the robe below
    if big: [a.add(Art().fill('M0,-4L1.2,-1.2L4,0L1.2,1.2L0,4L-1.2,1.2L-4,0L-1.2,-1.2Z', 'robe', 0), x + p_ * u * face, y - q_ * u, u * .8) for p_, q_ in ((-12, 14), (-5, 24), (1, 12), (-9, 30), (12, 17))]; N('M2,38C6,24 6,12 4,2', .5)
    F('M-14.6,45C-4,42 6,42 14.4,45L13.6,34C4,31 -6,31 -14.4,34Z', 'pig3' if robe != 'pig3' else 'pig2', .6)
    F('M-8,69L3,50L8,69L3,69L1,60L-3,69Z', 'robe', .5)
    if hat != 'back': a.ell(x, y - 82 * u, 13.5 * u, 14.5 * u, 'flesh', .8)
    hair = {'knot': 'M-14,80C-16,100 -4,101 2,100C14,99 15,90 13,86C6,93 -4,92 -8,82C-9,78 -11,74 -13,75Z', None: 'M-14,78C-17,100 -4,101 2,100C14,99 15,90 13,86C4,93 -4,92 -8,84C-8,78 -10,72 -13,71Z'}.get(hat, 'M-14,80C-15,92 -10,97 0,97C10,97 14,92 13,87C4,91 -5,90 -8,83C-9,78 -11,74 -13,75Z'); F(hair, 'pink', .4)
    if big: N('M4,83q3.4,3.4 7,0'.replace('q3.4,3.4 7,0', 'C6,85 9,85 11,83'), .75); N('M5,75C7,73 9,73 10,75', .6); a.ell(x + 2 * u * face, y - 77.5 * u, 2.6 * u, 1.9 * u, 'rosy', 0)
    if arms == 'up': F('M8,66C16,68 20,76 21,88L30,87C33,74 36,64 34,52C26,48 18,48 12,52Z', robe, .8); F('M29,84C32,74 35,64 34,52C30,50 26,49 22,49C28,60 28,72 26,87Z', deep, 0); a.ell(x + 25.5 * u * face, y - 92 * u, 4.6 * u, 5.4 * u, 'flesh', .6)
    if arms == 'pole': F('M8,66C14,68 20,72 23,82L31,79C33,68 34,58 31,48C24,45 16,46 12,50Z', robe, .8); F('M30,77C33,68 34,58 31,48C28,47 24,46 21,47C27,58 27,68 26,80Z', deep, 0); a.ell(x + 27 * u * face, y - 84 * u, 4.6 * u, 4.6 * u, 'flesh', .6)
    if arms == 'carry':
        if hold == 'clay': a.fill(T('M28,57C27,72 52,72 53,57C52,52 29,52 28,57Z'), 'pig6', .7).fill(T('M31,60C32,69 44,70 47,66C40,66 35,64 31,60Z'), 'fresco3', 0)
        F('M6,66C16,66 26,62 36,58L35,50C31,40 27,34 20,32C14,36 8,44 7,52Z', robe, .8); F('M35,55L35,50C31,40 27,34 20,32L16,35C24,40 28,48 29,57Z', deep, 0); a.ell(x + 37 * u * face, y - 54 * u, 4.6 * u, 4.2 * u, 'flesh', .6)
    if hat == 'straw': F('M-25,87C-14,96 -6,104 0,109C6,104 15,96 25,87C10,84 -10,84 -25,87Z', 'pig3'); F('M6,104C12,98 18,92 25,87C18,85.6 12,85.2 6,85Z', 'pig31', 0); big and N('M0,108L-12,86M0,108L-2,85M0,108L8,85', .4)
    if hat == 'knot': a.ell(x - 5 * u * face, y - 102 * u, 5.4 * u, 5 * u, 'pink', .5); N('M-12,104L4,101', 1.1)
    if hat == 'cloth': F('M-15,86C-15,100 12,102 15,88C6,90 -6,90 -15,86Z', 'pig2'); F('M-14,90L-25,94L-23,86L-27,80L-14,86Z', 'pig2', .6); big and N('M-13,90C-4,94 6,94 14,91', .4)
    return a
def pot(a, x, y, s, c, rot=0): return a.add(Art().fill('M-14,0C-36,-14 -34,-42 -13,-49H13C34,-42 36,-14 14,0Z', c, .8).fill('M14,0C36,-14 34,-42 13,-49H5C20,-38 22,-14 4,0Z', DEEP[c], 0).fill('M-16,-48H16V-57H-16Z', c, .7).line('M-31,-30C-14,-22 14,-22 31,-30M-31,-22C-14,-14 14,-14 31,-22M-3,-49l5,12l-8,9l7,12l-4,14', .5), x, y, s, False, rot)
def shard(a, x, y, s, c, rot): return a.add(Art().poly([(-14, 6), (-10, -12), (4, -16), (14, -2), (6, 10)], c, .6).poly([(14, -2), (6, 10), (-14, 6), (0, 2)], DEEP[c], 0), x, y, s, False, rot)
def one():
    """The mountain breaks, and with it all the pots of the village."""
    a, r = plaster(238, 330, 4, ('dusk1', 'fresco', 'fresco3')); a.ell(-150, -262, 24, 24, 'pig2', .6); clouds(a, -150, -240, 56, ((0, .8), (.3, 1.)), 'fresco1', 'fresco'); clouds(a, 142, -268, 56, ((0, .9), (-.35, .8)), 'fresco1', 'fresco')
    a.fill('M-204,-74C-150,-110 -122,-190 -92,-226C-84,-234 -72,-222 -64,-230C-54,-240 -46,-246 -36,-238C-26,-230 -14,-240 -4,-232C34,-196 60,-104 150,-74Z', 'pig1', 1).fill('M-36,-238C-26,-230 -14,-240 -4,-232C34,-196 60,-104 150,-74H40C20,-130 0,-190 -36,-238Z', 'pig11', 0)
    a.fill('M-92,-226C-84,-234 -72,-222 -64,-230C-54,-240 -46,-246 -36,-238C-26,-230 -14,-240 -4,-232C6,-222 14,-208 22,-194L8,-184L0,-200L-12,-176L-26,-196L-42,-168L-56,-194L-72,-172L-86,-192L-108,-196C-102,-208 -98,-218 -92,-226Z', 'robe', .6)
    c = [(-40, -242), (-54, -204), (-26, -176), (-50, -138), (-18, -112), (-40, -72)]; a.fill(taper(c, [5, 11, 12, 15, 17, 22]), 'pink', .7).fill(taper([(u + 3, v) for u, v in c], [1.5, 3, 3.5, 4, 5, 6]), 'pig2', 0)
    for (x, y), g in (((-104, -150), -.8), ((22, -166), .6), ((66, -128), .9)): a.add(Art().poly([(-9, 5), (-6, -9), (6, -8), (10, 3), (1, 9)], 'pig1', .6), x, y, 1.1, False, g * 40)
    for x, t, c, q in ((190, 12, 'pig4', 1.), (128, -11, 'pig6', 1.15), (-168, 13, 'pig6', 1.1)):
        a.add(Art().fill('M-25,0V-34H25V0Z', 'robe', .7).fill('M-25,-14H25V-9H-25ZM-3,-34H3V0H-3Z', c, 0).fill('M-9,0V-22H9V0Z', 'pink', .4).fill('M-40,-30C-26,-38 -12,-52 -8,-64H8C12,-52 26,-38 40,-30Z', c, .8).fill('M8,-64C12,-52 26,-38 40,-30H18C16,-44 8,-54 0,-64Z', DEEP[c], 0).fill('M-11,-68H11V-62H-11Z', 'pink', .4).line('M-14,-32L-4,-60M-26,-32L-7,-58M12,-32L3,-60', .4), x, -60, q, False, t)
    a.fill('M-212,-62Q0,-76 212,-60L212,-56Q0,-70 -212,-57Z', 'pig6', 0); pot(a, -96, -24, .95, 'pig2', -24); pot(a, 34, -22, .85, 'pig3', 62); person(a, 84, -28, 74, 'pig5', 'carry', 'knot', -1)
    for i, (x, y) in enumerate(((-34, -36), (-12, -26), (-58, -30), (124, -34), (150, -26), (176, -38), (-150, -34), (-180, -30), (-126, -28))): shard(a, x, y, .82, ('pig2', 'pig3', 'pig1')[i % 3], i * 53)
    return wear(frame(a, r, 238, 330), r, 230, 320)
def two():
    """Everybody carries clay."""
    a, r = plaster(238, 330, 9); a.ell(140, -252, 31, 31, 'pig2', .7); clouds(a, 122, -240, 66, ((.3, .5), (-.1, .9)), 'leafgold'); clouds(a, -120, -272, 66, ((0, .8), (.35, .7)), 'leafgold')
    for x, q in ((-120, 1.), (30, 1.4), (112, .85)): a.fill(f'M{x-110*q:.0f},-150C{x-50*q:.0f},-164 {x-24*q:.0f},{-150-52*q:.0f} {x},{-152-56*q:.0f}C{x+26*q:.0f},{-150-52*q:.0f} {x+50*q:.0f},-164 {x+110*q:.0f},-150Z' if x != 30 else 'M-100,-150C-40,-170 0,-214 26,-226C56,-214 96,-168 150,-150Z', 'mt1', .45)
    a.fill('M-212,-36V-52C-120,-66 100,-66 212,-50V-36C100,-28 -100,-28 -212,-36Z', 'fresco3', .5); pine(a, -196, -44, .8)
    a.fill('M104,-34C106,-66 130,-92 160,-94C186,-92 206,-62 208,-34Z', 'pig6', .9).fill('M160,-94C186,-92 206,-62 208,-34H170C182,-56 178,-80 160,-94Z', 'pig61', 0).fill('M122,-62C130,-76 144,-84 156,-84C150,-74 138,-64 122,-62Z', 'fresco3', 0).line('M116,-46C140,-54 170,-54 196,-46', .5)
    person(a, 54, -36, 150, 'pig1', 'carry', 'cloth', 1, 'clay'); person(a, -24, -33, 158, 'pig4', 'carry', 'straw', 1, 'clay'); person(a, -92, -34, 138, 'pig2', 'pole', None, 1, 'oar'); person(a, -144, -33, 128, 'pig5', 'carry', 'knot', 1, 'clay'); person(a, -188, -31, 74, 'pig3', 'carry', None, 1, 'clay')
    return wear(frame(a, r, 238, 330), r, 230, 320)
def three():
    """They carry the great bowl down the stair."""
    a, r = plaster(238, 330, 5, ('mt1', 'fresco', 'fresco3')); step = lambda i: -104 + 13 * i; clouds(a, -150, -276, 60, ((0, .7), (.3, .8)), 'leafgold'); clouds(a, 158, -244, 50, ((0, .8), (-.3, .7)), 'leafgold')
    for i in range(6): a.fill(f'M{-210+i*70},{step(i)}H{-140+i*70}V-28H{-210+i*70}Z', 'stone2', .6).fill(f'M{-210+i*70},{step(i)}H{-140+i*70}V{step(i)+7}H{-210+i*70}Z', 'stone', 0).line(f'M{-186+i*70},{step(i)+18}h30M{-200+i*70},{step(i)+32}h24', .35)
    b = Art().fill('M-104,-86C-100,-20 -52,8 0,8C52,8 100,-20 104,-86Z', 'glaze_', 1).fill('M44,-78C64,-79 90,-81 104,-86C100,-20 52,8 0,8C30,-8 52,-36 44,-78Z', 'glaze2_', 0).fill('M-96,-74C-92,-40 -74,-18 -52,-6C-68,-30 -76,-50 -76,-75Z', 'glaze1_', 0).fill('M-104,-86C-60,-72 60,-72 104,-86C60,-98 -60,-98 -104,-86Z', 'robe', .9)
    b.fill('M-101,-66C-60,-52 60,-52 101,-66L100,-58C60,-44 -60,-44 -100,-58Z', 'robe', .4); mount = 'M-62,-14C-40,-20 -22,-42 -12,-47H8C20,-40 40,-20 60,-13C40,2 -40,2 -62,-14Z'; b.fill(mount, 'robe', .5).fill('M-12,-47H8L15,-39L8,-34L2,-39L-6,-33L-18,-40Z', 'white', .3)
    a.add(b, 0, -186, 1., False, 10.6); a.fill(taper([(-200, -207), (198, -133)], [9, 9]), 'pig6', .8); a.stroke('M-86,-184C-60,-160 -40,-160 -22,-172M54,-158C70,-138 84,-138 96,-152', 'fresco1', 4)
    for x, i, c, k in ((-190, 0, 'pig2', 'cloth'), (-122, 1, 'pig4', None), (92, 4, 'pig5', 'straw'), (160, 5, 'pig3', 'knot')): person(a, x, step(i) + 3, 112, c, 'up', k)
    person(a, -40, step(2) + 3, 62, 'pig2', 'up'); person(a, 32, step(3) + 3, 58, 'pig4', 'up', None, -1)
    return wear(frame(a, r, 238, 330), r, 230, 320)
for i, d in enumerate((one, two, three)): part(f'path_painting_{i+1}', d())
def bowl():
    """The great bowl of the last painting, 6 tiles across: a glaze like the evening, with the village and its mountain on it, joined with gold."""
    side = 'M-400,-470C-396,-190 -210,0 0,0C210,0 396,-190 400,-470C250,-420 -250,-420 -400,-470Z'; W = lambda y: 400 * max(0, 1 - ((y + 470) / 470) ** 2.25) ** .52
    arc = lambda y, k=1., n=40: [(W(y) * k * t, y + 40 * (1 - t * t) * (W(y) / 400)) for t in np.linspace(-1, 1, n)]
    a = Art().fill(side, 'glaze_', 1.1).fill('M190,-436C250,-442 330,-450 400,-470C396,-190 210,0 0,0C150,-60 236,-220 190,-436Z', 'glaze2_', 0).fill('M-388,-464C-380,-230 -260,-80 -130,-26C-250,-120 -306,-270 -316,-450Z', 'glaze1_', 0)
    a.poly(arc(-438, .992) + arc(-398, .985)[::-1], 'robe', .7)                                                   # a band of hemp leaves under the rim
    for i in range(24):
        t = -.955 + 1.91 * i / 23; x = W(-418) * t * .985; y = -418 + 40 * (1 - t * t); q = 13 * (1 - .55 * abs(t) ** 3); [a.line(f'M{x:.1f},{y:.1f}l{q*math.cos(g):.1f},{13*math.sin(g):.1f}', .6) for g in np.arange(6) * math.pi / 3 + math.pi / 6]
    [a.fill(taper(arc(y, .985), [5] * 40), 'leafgold', .3) for y in (-388, -96)]
    # The village in the evening, white and gold on the blue.
    a.ell(-196, -286, 30, 30, 'pig2', .6); clouds(a, -204, -270, 90, ((.3, .5), (-.05, .8)), 'leafgold'); clouds(a, 214, -304, 80, ((0, .8), (-.35, .7)), 'leafgold'); clouds(a, 60, -330, 60, ((0, .8),), 'leafgold')
    a.fill('M-214,-134C-130,-152 -66,-262 -34,-296C-22,-306 26,-306 38,-296C70,-262 140,-152 222,-134C120,-112 -120,-112 -214,-134Z', 'mt2', .8).fill('M38,-296C70,-262 140,-152 222,-134C160,-120 110,-117 70,-117C76,-180 60,-250 10,-303C24,-304 34,-300 38,-296Z', 'glaze2_', 0).fill('M-34,-296C-22,-306 26,-306 38,-296C52,-280 66,-260 80,-240L58,-226L44,-250L22,-216L2,-246L-18,-214L-40,-244L-56,-228L-78,-240C-62,-262 -46,-284 -34,-296Z', 'robe', .7)
    for x, q, c in ((-160, .74, 'pig6'), (-104, .92, 'pig2'), (-38, .8, 'pig1'), (112, .96, 'pig2'), (168, .74, 'pig4')): a.add(Art().fill('M-25,0V-34H25V0Z', 'robe', .7).fill('M-20,-28H-9V-14H-20ZM10,-28H21V-14H10Z', 'glow_glass', .4).fill('M-6,0V-26H7V0Z', 'pink', .3).fill('M-40,-30C-26,-38 -12,-52 -8,-64H8C12,-52 26,-38 40,-30Z', c, .8).fill('M8,-64C12,-52 26,-38 40,-30H18C16,-44 8,-54 0,-64Z', DEEP[c], 0), x, -128 + abs(x) * -.03, q)
    torii(a.add(Art(), 0, 0), 0, 0) if False else a.add(torii(Art()), 40, -124, .30); pine(a, -214, -140, .62); pine(a, 214, -142, .60, -1); pine(a, 72, -126, .44)
    a.poly(arc(-136, .95) + arc(-104, .95)[::-1], 'robe', .6); a.fill(taper(arc(-114, .93), [4] * 40), 'fresco3', 0)
    for y, n in ((-62, 7), (-34, 4)):                                                                             # petals around the foot
        for i in range(n): t = (i + .5) / n * 2 - 1; x = W(y) * t * .82; v = y + 34 * (1 - t * t) * W(y) / 400; a.fill(f'M{x:.0f},{v+13:.0f}C{x-17:.0f},{v+2:.0f} {x-12:.0f},{v-15:.0f} {x:.0f},{v-19:.0f}C{x+12:.0f},{v-15:.0f} {x+17:.0f},{v+2:.0f} {x:.0f},{v+13:.0f}Z', 'robe' if y < -50 else 'leafgold1', .6)
    a.fill('M-400,-470C-250,-420 250,-420 400,-470C250,-526 -250,-526 -400,-470Z', 'glaze2_', 1.1).fill('M-372,-472C-240,-434 240,-434 372,-472C330,-482 260,-492 180,-496C60,-476 -200,-474 -372,-472Z', 'glaze1_', 0).fill(taper([(400 * math.cos(t), -470 + 50 * math.sin(t) - 5) for t in np.linspace(math.pi, 0, 50)], [6] * 50), 'leafgold', .4)
    a.fill('M-360,-388C-344,-262 -290,-164 -226,-104C-268,-172 -304,-268 -316,-384Z', thin_('shine', 'e8f0d8', .30), 0)
    r = random.Random(6)
    def seam(q, w):
        """A crack filled with gold: it wavers, swells where cracks meet, and has a bright edge."""
        P = []
        for (u, v), (m, n) in zip(q, q[1:]): d = math.hypot(m - u, n - v); k = max(2, int(d / 17)); P += [(u + (m - u) * t / k + (r.uniform(-4, 4) if t else 0), v + (n - v) * t / k + (r.uniform(-4, 4) if t else 0)) for t in range(k)]
        P.append(q[-1]); e = np.linspace(1, .55, len(P)) * w * np.array([r.uniform(.8, 1.2) for _ in P]); a.fill(taper(P, e), 'glow_seam', .7).fill(taper([(u - 1.3, v - 1) for u, v in P], e * .34), 'glow_seam1', 0)
    for q, w in ((((-170, -440), (-150, -350), (-216, -280), (-160, -200), (-190, -112)), 11), (((60, -430), (24, -344), (80, -270), (40, -190), (70, -100), (34, -6)), 13), (((40, -190), (-60, -150), (-90, -60)), 9), (((300, -452), (256, -370), (290, -290), (236, -190)), 10), (((-150, -350), (-60, -324), (24, -344)), 8), (((80, -270), (170, -300), (256, -370)), 9)): seam(q, w)
    [a.ell(x, y, 8, 7, 'glow_seam', .6).ell(x - 2, y - 2, 3.2, 2.6, 'glow_seam1', 0) for x, y in ((-150, -350), (24, -344), (80, -270), (40, -190), (256, -370))]
    a.fill('M-86,0C-80,18 -70,30 -60,34H60C70,30 80,18 86,0C40,10 -40,10 -86,0Z', 'glaze_', 1).fill('M30,6C52,5 70,3 86,0C80,18 70,30 60,34H20C32,26 34,16 30,6Z', 'glaze2_', 0).fill('M-79,16Q0,28 79,16L76,22Q0,34 -76,22Z', 'leafgold', 0); return a
def thin_(name, hex_, alpha): PAL[name] = f'rgba({int(hex_[:2], 16)},{int(hex_[2:4], 16)},{int(hex_[4:], 16)},{alpha})'; return name
part('path_bowl', bowl(), motion=[])
def crowd():
    """Seven people with their hands up, 4.4 tiles across. Turned round, they stand on the other side."""
    a = Art(); a.fill('M-318,10Q0,-14 318,10Q0,26 -318,10Z', 'worn', 0)
    for i, (x, h, c, k) in enumerate(((-272, 196, 'pig1', 'straw'), (-184, 210, 'pig2', 'cloth'), (-104, 120, 'pig3', None), (-30, 204, 'pig4', 'knot'), (62, 190, 'pig5', None), (150, 214, 'pig6', 'straw'), (238, 128, 'pig2', None))): person(a, x, 4 - (i % 2) * 5, h, c, 'up', k)
    return a
part('path_crowd', crowd())
def gold(seed, w, h):
    """Gold that runs like roots, from 0 to the right, and never far down. Every branch tapers to a point and has a bright edge."""
    r = random.Random(seed); runs = []
    def run(x, y, t, size, long, left):
        c, bend = [(x, y)], 0
        for _ in range(26): bend = bend * .8 + r.uniform(-.07, .07); t = t * .96 + bend; x += long / 26 * math.cos(t); y += long / 26 * math.sin(t); c.append((x, y))
        runs.append((left, c, size * np.linspace(1, .12, len(c)) ** .8 * np.array([r.uniform(.86, 1.14) for _ in c])))
        if left: [run(*c[k], g * r.uniform(.5, .9), size * .62, long * r.uniform(.45, .62), left - 1) for k, g in ((7, -1), (13, 1), (19, -1))]
    run(0, 0, -.25, h / 14, w, 2); a = Art(); runs.sort(key=lambda q: q[0])
    [a.fill(taper(c, e), 'glow_seam', .9) for _, c, e in runs]; [a.fill(taper(c, e), 'glow_seam', 0) for _, c, e in runs]                    # the outline runs around all of them together
    [a.fill(taper([(x - e_ * .12, y - e_ * .2) for (x, y), e_ in zip(c, e)], e * .34), 'glow_seam1', 0) for _, c, e in runs if len(c) > 4]
    return a
part('path_gold_1', gold(3, 520, 260)); part('path_gold_2', gold(8, 420, 230))
def wall():
    """Half of the plaster behind the last painting, 6.6 tiles wide. It is used at twice its size, and turned round for the other half."""
    a, r = plaster(462, 532, 21, ('dusk1', 'fresco1', 'fresco3'), True)
    a.fill('M-462,-150C-380,-168 -330,-246 -290,-262C-250,-250 -220,-180 -150,-168C-90,-176 -40,-290 20,-318C70,-300 120,-200 190,-176C250,-184 290,-236 330,-250C376,-236 410,-176 452,-160V-60H-462Z', 'mt1', .4).fill('M20,-318C70,-300 120,-200 190,-176C140,-150 90,-150 70,-120C70,-200 60,-270 20,-318ZM330,-250C376,-236 410,-176 452,-160V-120C400,-130 370,-190 330,-250ZM-290,-262C-250,-250 -220,-180 -150,-168C-190,-150 -210,-140 -220,-120C-230,-180 -250,-230 -290,-262Z', 'mt2', 0)
    clouds(a, -270, -416, 130, ((0, .8), (.3, .9), (-.2, .6))); clouds(a, 250, -446, 130, ((0, .8), (-.35, .8))); clouds(a, -330, -204, 90, ((0, .8), (.4, .9))); clouds(a, 60, -196, 100, ((0, .9), (-.3, .8), (.3, .6))); clouds(a, 370, -210, 60, ((0, .8), (.2, .8)))
    a.fill('M-462,-104C-300,-126 -160,-92 0,-108C160,-124 300,-94 452,-110V-4H-462Z', 'fresco3', .4); pine(a, -402, -92, .9); pine(a, -210, -100, .62, -1); pine(a, 268, -98, .72); pine(a, 410, -92, .95, -1)
    for _ in range(46): x, y, q = r.uniform(-430, 430), r.uniform(-510, -330), r.uniform(2, 5.5); g = r.uniform(0, 1.5); a.poly([(x + q * math.cos(g + k * 1.571), y + q * math.sin(g + k * 1.571)) for k in range(4)], ('leafgold', 'leafgold1', 'leafgold2')[_ % 3], 0)                                   # flakes of gold leaf
    return wear(frame(a, r, 462, 532, half=True), r, 450, 520, 12)
part('garden_beam', Art().fill('M-34,0H34V140H-34Z', thin_('glow_day3', 'f6dc94', .22), 0).fill('M-24,0H24V140H-24Z', thin_('glow_day2', 'fae6a8', .36), 0).fill('M-13,0H13V140H-13Z', thin_('glow_day1', 'fdf4cc', .66), 0), motion=())
part('path_wall', wall()); part('path_sun', Art().ell(0, 0, 212, 212, 'pig2', 1.1).ell(0, 0, 196, 196, 'pig21', 0).ell(0, -3, 192, 190, 'pig2', 0)); S = 'places'
for i, n in enumerate(PARTS): place(S, n, 3 + 5 * (i % 4), 3 + 4 * (i // 4))
if __name__ == '__main__': export(f'{sys.argv[1]}/Places')
