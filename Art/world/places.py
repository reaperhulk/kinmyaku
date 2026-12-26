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
"""
from parts import *
from variety import leaf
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
def plaster(w, h, seed):
    """A patch of old plaster with an uneven edge. It hangs from 0 upwards."""
    r = random.Random(seed); P = []
    for x in np.linspace(-w, w, 13): P.append((x, -h + r.uniform(-12, 10)))
    for y in np.linspace(-h + 20, -20, 6): P.append((w + r.uniform(-16, 12), y))
    for x in np.linspace(w, -w, 13): P.append((x, r.uniform(-12, 10)))
    for y in np.linspace(-20, -h + 20, 6): P.append((-w + r.uniform(-12, 16), y))
    a = Art().poly(P, 'fresco', 1.1)
    for _ in range(16): x, y, q = r.uniform(-w * .9, w * .9), r.uniform(-h * .95, -12), r.uniform(8, 30); a.poly([(x + q * math.cos(t) * r.uniform(.7, 1.3), y + q * .5 * math.sin(t) * r.uniform(.7, 1.3)) for t in np.linspace(0, 6.283, 9)[:-1]], 'fresco2', 0)
    return a, r
def wear(a, r, w, h, n=7):
    """Where the paint has come off."""
    for _ in range(n): x, y, q = r.uniform(-w * .95, w * .95), r.uniform(-h * .95, -10), r.uniform(5, 15); a.poly([(x + q * math.cos(t) * r.uniform(.6, 1.4), y + q * .7 * math.sin(t) * r.uniform(.6, 1.4)) for t in np.linspace(0, 6.283, 8)[:-1]], 'worn', .3)
    for _ in range(3): x, y = r.uniform(-w * .8, w * .8), -h + 4; c = [(x, y)]; [c.append((c[-1][0] + r.uniform(-14, 14), c[-1][1] + r.uniform(14, 28))) for _ in range(r.randint(2, 5))]; a.line('M' + 'L'.join(f'{p:.0f},{q:.0f}' for p, q in c), .5)
    return a
def person(a, x, y, h, robe, arms='up', hat=None, face=1, hold=None):
    """Somebody as they were painted then: a robe like a bell, a round head, two brush strokes for arms."""
    u = h / 100; X = lambda v: x + v * u * face; Y = lambda v: y - v * u
    F = lambda pts, c, k=.7: a.poly([(X(p), Y(q)) for p, q in pts], c, k); S = lambda pts, c, w: a.fill(taper(curve(*[(X(p), Y(q)) for p, q in pts], n=12), np.linspace(w, w * .8, 12) * u), c, .5)
    F([(-20, 0), (-15, 34), (-10, 66), (10, 66), (15, 34), (22, 0)], robe); F([(4, 0), (6, 34), (6, 66), (10, 66), (15, 34), (22, 0)], 'pink', 0) if h > 60 and robe != 'pig1' else None; F([(-16, 32), (16, 32), (17, 25), (-17, 25)], 'fresco', .5)
    hands = dict(up=((-8, 58), (22, 62), (26, 84), (25, 98)), carry=((-6, 56), (14, 50), (24, 52), (32, 58)), pole=((-6, 58), (6, 70), (10, 84), (8, 96)))[arms]
    S(hands, robe, 11); a.ell(X(hands[3][0]), Y(hands[3][1]), 4.5 * u, 4.5 * u, 'flesh', .5)
    a.ell(X(0), Y(80), 13 * u, 14 * u, 'flesh', .8); a.fill(f'M{X(-13):.1f},{Y(82):.1f}C{X(-14):.1f},{Y(100):.1f} {X(14):.1f},{Y(100):.1f} {X(13):.1f},{Y(84):.1f}C{X(6):.1f},{Y(92):.1f} {X(-6):.1f},{Y(92):.1f} {X(-13):.1f},{Y(82):.1f}Z', 'pink', .4); a.line(f'M{X(4):.1f},{Y(80):.1f}h{3*u*face:.1f}', .6)
    if hat == 'straw': F([(-24, 86), (0, 108), (24, 86)], 'pig3')
    if hat == 'knot': a.ell(X(-4), Y(99), 5 * u, 5 * u, 'pink', .4)
    if hat == 'cloth': F([(-14, 84), (-12, 96), (12, 96), (14, 86), (-22, 80)], 'pig2')
    if hold == 'clay': a.ell(X(37), Y(62), 11 * u, 8 * u, 'pig6', .7)
    if hold == 'oar': a.fill(taper([(X(8), Y(-2)), (X(8), Y(120))], [4 * u, 4 * u]), 'pig6', .6); F([(2, 120), (14, 120), (12, 150), (4, 150)], 'pig6')
    return a
def pot(a, x, y, s, c, rot=0): return a.add(Art().fill('M-16,0C-34,-14 -32,-40 -12,-48H12C32,-40 34,-14 16,0Z', c, .7).fill('M-14,-48H14V-56H-14Z', c, .7).line('M-28,-26q14,8 28,0t28,0', .5), x, y, s, False, rot)
def shard(a, x, y, s, c, rot): return a.add(Art().poly([(-14, 6), (-10, -12), (4, -16), (14, -2), (6, 10)], c, .6), x, y, s, False, rot)
def one():
    a, r = plaster(238, 330, 4); a.fill('M-190,-70L-96,-206L-74,-196L-52,-226L-30,-198L10,-216L122,-70Z', 'pig1', .9).fill('M-96,-206L-74,-196L-52,-226L-30,-198L10,-216L28,-190L6,-178L-16,-190L-40,-170L-66,-186L-90,-170L-112,-182Z', 'fresco', .6)
    a.fill(taper([(-46, -222), (-58, -186), (-32, -160), (-54, -126), (-26, -100), (-44, -70)], [4, 9, 10, 12, 13, 15]), 'pink', .5); [a.stroke(f'M{x},{y}q14,-14 28,0t28,0', 'pig2', 5) for x, y in ((-206, -224), (-188, -250), (110, -230), (130, -256))]
    for x, t, c in ((130, 13, 'pig6'), (-150, -14, 'pig6'), (190, -9, 'pig4')): a.add(Art().fill('M-24,0V-34H24V0Z', c, .7).fill('M-36,-32L0,-62L36,-32Z', 'pig2', .7).fill('M-7,0V-20H7V0Z', 'pink', .3), x, -62, 1.05, False, t)
    pot(a, -92, -22, .95, 'pig2', -24); pot(a, 40, -18, .8, 'pig3', 62)
    for i, (x, y) in enumerate(((-34, -30), (-8, -18), (-52, -14), (96, -26), (124, -16), (150, -34), (-150, -20), (-184, -30), (184, -20))): shard(a, x, y, .9, ('pig2', 'pig3', 'pig1')[i % 3], i * 53)
    return wear(a, r, 230, 320)
def two():
    a, r = plaster(238, 330, 9); a.line('M-216,-40Q0,-26 216,-44', .9); a.ell(158, -52, 52, 26, 'pig6', .9).ell(150, -74, 34, 18, 'pig6', .7).ell(166, -90, 18, 11, 'pig6', .6); a.ell(-160, -270, 27, 27, 'pig2', .7)
    person(a, 84, -40, 150, 'pig1', 'carry', 'cloth', 1, 'clay'); person(a, -8, -36, 156, 'pig4', 'carry', 'straw', 1, 'clay'); person(a, -78, -36, 138, 'pig2', 'pole', None, 1, 'oar'); person(a, -132, -38, 124, 'pig5', 'carry', 'knot', 1, 'clay'); person(a, -188, -38, 74, 'pig3', 'carry', None, 1, 'clay')
    return wear(a, r, 230, 320)
def three():
    a, r = plaster(238, 330, 5); step = lambda i: -106 + 16 * i
    for i in range(6): a.fill(f'M{-222+i*74},{step(i)}H{-148+i*74}V{step(i)+20}H{-222+i*74}Z', 'pig6', .6)
    b = Art().fill('M-104,-86C-100,-20 -52,8 0,8C52,8 100,-20 104,-86Z', 'pig1').fill('M-104,-86C-60,-72 60,-72 104,-86C60,-98 -60,-98 -104,-86Z', 'fresco', .8).line('M-96,-58q16,12 32,0t32,0t32,0t32,0t32,0t32,0', .8).stroke('M-84,-34q14,10 28,0t28,0t28,0t28,0t28,0t28,0', 'fresco', 4); a.add(b, 0, -188, 1.05, False, 12)
    a.fill(taper([(-200, -216), (196, -132)], [11, 11]), 'pig6', .8)
    for x, i, c, k in ((-188, 0, 'pig2', 'cloth'), (-116, 1, 'pig4', None), (108, 4, 'pig5', 'straw'), (180, 5, 'pig3', 'knot')): person(a, x, step(i) + 3, 116, c, 'pole', k)
    person(a, -36, step(2) + 3, 62, 'pig2', 'up'); person(a, 34, step(3) + 3, 58, 'pig4', 'up', None, -1)
    return wear(a, r, 230, 320)
for i, d in enumerate((one, two, three)): part(f'path_painting_{i+1}', d())
def bowl():
    """The great bowl of the last painting, 6 tiles across."""
    a = Art().fill('M-400,-470C-396,-190 -210,0 0,0C210,0 396,-190 400,-470C250,-420 -250,-420 -400,-470Z', 'pig1').fill('M170,-436C250,-442 330,-450 400,-470C396,-190 210,0 0,0C130,-60 210,-220 170,-436Z', 'pink', 0).fill('M-400,-470C-250,-420 250,-420 400,-470C250,-526 -250,-526 -400,-470Z', 'fresco', 1.1)
    for k, (y, w) in enumerate(((-372, 372), (-300, 336), (-120, 200))): a.stroke(f'M{-w},{y}' + 'q22,18 44,0' * int(2 * w / 44), 'fresco', 7)
    for i in range(6): x = -250 + 100 * i; person(a, x, -186 - 6 * abs(i - 2.5), 84, ('pig2', 'pig3', 'pig4')[i % 3], 'up', None, 1 if i < 3 else -1)
    r = random.Random(6)
    for q in (((-170, -444), (-150, -350), (-216, -280), (-160, -200), (-190, -130)), ((60, -432), (20, -340), (80, -270), (40, -190), (70, -100), (30, -4)), ((40, -190), (-60, -150), (-90, -60)), ((300, -450), (256, -370), (290, -290), (236, -200)), ((-150, -350), (-60, -330), (20, -340)), ((80, -270), (170, -300), (256, -370))): a.fill(taper(q, [10 + r.uniform(-3, 4) for _ in q]), 'glow_seam', .5)
    a.fill('M-86,0C-80,18 -70,30 -60,34H60C70,30 80,18 86,0C40,10 -40,10 -86,0Z', 'pig1'); return a
part('path_bowl', bowl(), motion=[])
def crowd():
    """Seven people with their hands up, 4.4 tiles across. Turned round, they stand on the other side."""
    a = Art(); a.fill('M-318,10Q0,-14 318,10Q0,26 -318,10Z', 'worn', 0)
    for i, (x, h, c, k) in enumerate(((-272, 196, 'pig1', 'straw'), (-176, 210, 'pig2', 'cloth'), (-92, 120, 'pig3', None), (-14, 204, 'pig4', 'knot'), (76, 190, 'pig5', None), (156, 214, 'pig6', 'straw'), (244, 128, 'pig2', None))): person(a, x, 4 - (i % 2) * 5, h, c, 'up', k)
    return a
part('path_crowd', crowd())
def gold(seed, w, h):
    """Gold that runs like roots, from 0 to the right, and never far down."""
    r = random.Random(seed); a = Art()
    def run(x, y, t, size, long, left):
        c = [(x, y)]
        bend = 0
        for _ in range(26): bend = bend * .8 + r.uniform(-.07, .07); t = t * .96 + bend; x += long / 26 * math.cos(t); y += long / 26 * math.sin(t); c.append((x, y))
        a.fill(taper(c, np.linspace(size, max(size * .4, 3), len(c))), 'glow_seam', .5)
        if left: [run(*c[k], g * r.uniform(.5, .9), size * .62, long * r.uniform(.45, .62), left - 1) for k, g in ((7, -1), (13, 1), (19, -1))]
    run(0, 0, -.25, h / 16, w, 2); return a
part('path_gold_1', gold(3, 520, 260)); part('path_gold_2', gold(8, 420, 230))
def wall():
    """Half of the plaster behind the last painting, 6.6 tiles wide. It is used at twice its size, and turned round for the other half."""
    a, r = plaster(462, 532, 21); [a.stroke(f'M{x},{y}' + 'q16,-13 32,0' * 3, 'fresco2', 5) for x, y in ((-380, -440), (-250, -478), (160, -452), (300, -404))]
    return wear(a, r, 450, 520, 16)
part('path_wall', wall()); part('path_sun', Art().ell(0, 0, 212, 212, 'pig2', 1.1)); S = 'places'
for i, n in enumerate(PARTS): place(S, n, 3 + 5 * (i % 4), 3 + 4 * (i // 4))
if __name__ == '__main__': export(f'{sys.argv[1]}/Places')
