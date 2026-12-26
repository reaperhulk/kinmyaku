"""Opal and pearl, the icons for the screen's edges, the tools to find, and small things that grow on freshly dug ground in each layer.
Usage: extras.py OUTDIR [PART ...]

Growths are called grow_LAYER_floor_N, grow_LAYER_ceiling_N and grow_LAYER_wall_N, about half a tile across.
Floor ones stand on their pivot, ceiling ones hang from it, and wall ones reach to the right from it, so flip them for a wall on the right.
"""
from parts import *
from cedar_roots import blob, path, one
from red_earth import tuft
from sea import claw
PARTS.clear(); PLACES.clear()
def limb(p, w0, w1): return taper(curve(*p), np.linspace(w0, w1, 24))

# ---- opal: broken stones whose faces show bands of shifting colour
FIRE = ('glow_opal1', 'glow_opal3', 'glow_opal2', 'glow_sun')
def opal(seed, L=((-28, 14, 27), (30, 16, 25), (2, -20, 31), (-36, -22, 13), (40, -18, 12))):
    r = random.Random(seed); a = Art()
    for x, y, R in L:
        n = 7; o = r.random(); v = [(x + R * r.uniform(.88, 1.1) * math.cos(6.283 * (i + o) / n), y + R * r.uniform(.8, 1.) * math.sin(6.283 * (i + o) / n)) for i in range(n)]; a.poly(v, 'cu3'); q = [(x + (u - x) * .80 - 1, y + (w - y) * .80 - 1) for u, w in v]; a.poly(q, 'glow_opal1', .6); g = r.uniform(-.7, .7)
        m = [(x + (u - x) * r.uniform(.38, .55), y + (w - y) * r.uniform(.38, .55)) for u, w in q]; k0 = r.randrange(n)
        for k in range(n): a.poly([q[k], q[(k + 1) % n], m[(k + 1) % n], m[k]], FIRE[(k * 3 + seed + k0) % 4], .35)
        a.poly([m[(k0 + k) % n] for k in range(4)], FIRE[(seed + k0 + 1) % 4], .35).poly([m[(k0 + 3 + k) % n] for k in range(n - 2)], FIRE[(seed + k0 + 2) % 4], .35)
        a.poly([(x - R * .42, y - R * .10), (x - R * .16, y - R * .5), (x + R * .02, y - R * .46), (x - R * .28, y)], 'white', 0)
    return a
for i in range(3): part(f'ore_opal_{i+1}', opal(3 + 4 * i))
part('piece_opal', opal(5, ((0, 0, 27),)), motion=[bob(0, .035, 1.9)])
# ---- pearl: an open shell in the rock, with one to three pearls
def pearl(a, x, y, R): return a.ell(x, y, R, R, 'pearl2').fill(f'M{x-R*.9},{y+R*.2}A{R*.95},{R*.95} 0 0,0 {x+R*.9},{y+R*.2}A{R*1.3},{R*1.3} 0 0,1 {x-R*.9},{y+R*.2}Z', 'pearl3', 0).ell(x - R * .28, y - R * .32, R * .40, R * .32, 'pearl1', 0).ell(x - R * .34, y - R * .40, R * .15, R * .12, 'glow_gold1', 0)
def oyster(seed):
    r = random.Random(seed); a = Art()
    def valve(s, c1, c2):
        p = [(62 * math.cos(t) * (1 + .05 * math.sin(9 * t)), s * 46 * math.sin(t) * (1 + .07 * math.sin(7 * t + seed)) - s * 4) for t in np.linspace(0, math.pi, 26)]; a.poly(p + [(-50, -s * 8), (50, -s * 8)], c1); [a.line(path([(u * k, (w - s * 2) * k) for u, w in p][3:23]), .5) for k in (.84, .68)]
        a.poly([(u * .86, w * .74 - s * 2) for u, w in p] + [(-40, -s * 6), (40, -s * 6)], c2, .6)
    valve(-1, 'shell2', 'pearl2'); a.fill('M-44,-6C-30,-24 -14,-14 0,-18C14,-14 30,-24 44,-6C30,8 -30,8 -44,-6Z', 'pearl3', .5); valve(1, 'shell1', 'pearl1')
    for x, y, R in ([(0, -10, 19)], [(-16, -8, 15), (16, -10, 13)], [(-22, -8, 11), (2, -13, 14), (24, -7, 9)])[seed]: pearl(a, x, y, R)
    b = Art().add(a, 0, 0, .98, False, (-9, 7, -4)[seed]); [b.ell(x, y, q, q * .8, 'shell3', .7).ell(x, y, q * .4, q * .3, 'dark', 0) for x, y, q in ((-46, 34, 9), (44, 30, 8), (52, -20, 6))]; return b
for i in range(3): part(f'ore_pearl_{i+1}', oyster(i))
part('piece_pearl', pearl(Art(), 0, 0, 24), motion=[bob(0, .035, 1.9)])

# ---- icons
HEART = 'M0,42C-14,28 -48,10 -48,-16C-48,-40 -18,-46 0,-22C18,-46 48,-40 48,-16C48,10 14,28 0,42Z'
part('icon_heart', Art().fill(HEART, 'red').fill('M20,-34C36,-36 48,-26 48,-16C48,10 14,28 0,42C10,20 36,4 20,-34Z', 'red2', 0).fill('M-38,-18C-38,-32 -24,-34 -16,-28C-26,-26 -32,-18 -32,-6C-36,-8 -38,-12 -38,-18Z', 'blush', 0))
part('icon_heart_empty', Art().fill(HEART, 'steam').fill('M0,28C-12,18 -36,4 -36,-14C-36,-30 -14,-32 0,-8C14,-32 36,-30 36,-14C36,4 12,18 0,28Z', 'ag3', 0))
part('icon_heart_gold', Art().fill(HEART, 'red').fill('M20,-34C36,-36 48,-26 48,-16C48,10 14,28 0,42C10,20 36,4 20,-34Z', 'red2', 0).fill(taper([(-26, -38), (-14, -18), (-20, -4), (-2, 8), (-6, 22), (2, 40)], [4, 7, 6, 8, 6, 3]), 'glow_gold', .5).fill(taper([(-2, 8), (14, 2), (30, 10)], [6, 5, 2]), 'glow_gold', .5))
part('icon_lamp', Art().stroke('M-22,-28C-22,-60 22,-60 22,-28', 'dark', 5).fill('M-24,-32H24V-22H-24ZM-28,34H28V46H-28Z', 'wood').fill('M-24,-22C-34,-2 -34,18 -26,34H26C34,18 34,-2 24,-22Z', 'glow_paper').fill('M0,28C-12,22 -8,6 0,-10C8,6 12,22 0,28Z', 'glow_core', .5).line('M-30,-2H30M-31,16H31', .6))
part('icon_pack', Art().fill('M-34,-26C-34,-46 34,-46 34,-26L40,40C20,48 -20,48 -40,40Z', 'straw').fill('M14,-40C26,-38 34,-34 34,-26L40,40C32,44 24,45 16,46C22,16 22,-14 14,-40Z', 'strawd' if 'strawd' in PAL else 'shade', 0).fill('M-38,-30C-38,-52 38,-52 38,-30C20,-18 -20,-18 -38,-30Z', 'cu3').line('M-37,-2C-18,6 18,6 37,-2M-39,18C-18,26 18,26 39,18M-14,-22L-16,44M14,-22L16,44', .6).stroke('M-12,-46C-12,-60 12,-60 12,-46', 'cu3', 6).ell(0, -24, 6, 6, 'gold', .7))
part('icon_coin', Art().ell(0, 0, 44, 44, 'gold').fill('M30,-32A44,44 0 0,1 -30,32A52,52 0 0,0 30,-32Z', 'gold2', 0).line('M-34,0a34,34 0 1,0 68,0a34,34 0 1,0 -68,0', .8).fill('M-12,-12H12V12H-12Z', 'dark', .9).stroke('M0,-29V-18M0,18V29M-29,0H-18M18,0H29', 'gold2', 5))
part('icon_gold', Art().poly([(-44, 10), (-34, -22), (-8, -38), (24, -32), (44, -6), (36, 26), (4, 38), (-30, 32)], 'gold').poly([(-34, -22), (-8, -38), (24, -32), (2, -10), (-20, -4)], 'gold1', 0).poly([(44, -6), (36, 26), (4, 38), (10, 14), (24, -4)], 'gold2', 0).line('M-34,-22L-20,-4L2,-10L24,-32M-20,-4L-14,18L-30,32M2,-10L24,-4L44,-6M24,-4L10,14L4,38M-14,18L10,14', .5).fill('M20,-50C21,-40 24,-37 34,-36C24,-35 21,-32 20,-22C19,-32 16,-35 6,-36C16,-37 19,-40 20,-50Z', 'glow_hot', .4))

# ---- the tools that wait to be found, each on a mossy stone
def tool(name, a, motion=()):
    b = Art().fill('M-46,6C-42,-14 -18,-20 0,-20C20,-20 42,-14 46,6Z', 'stone').fill('M6,6C16,-4 18,-14 10,-19C30,-18 42,-12 46,6Z', 'stone2', 0).fill('M-42,-6C-30,-20 -14,-22 2,-20C-4,-12 -14,-14 -20,-6C-28,-8 -34,-4 -42,-6Z', 'leaf2', .6)
    part('tool_' + name, b.add(a, 0, -18), motion=motion)
def boot(x, q=1.):
    a = Art().line('M-14,-2L16,-8L-14,-14L16,-20L-14,-26', 1.).stroke('M-14,-1L16,-7L-14,-13L16,-19L-14,-25', 'steel', 5).fill('M-20,-38C-20,-46 -18,-60 -18,-72H12C12,-60 14,-52 24,-48C36,-44 38,-34 36,-28H-20Z', 'boot').fill('M-20,-28H36V-22H-20Z', 'boot2').fill('M-21,-78H15V-66H-21Z', 'coat').line('M-6,-58L12,-54M-6,-50L14,-47', .6).ell(2, -72, 3, 3, 'gold1', .3)
    return Art().add(a, x, 0, q)
tool('boots', Art().add(boot(-14, .92)).add(boot(20)))
a = Art()
for k, (w, c) in enumerate(((36, 'straw'), (34, 'pine_w1'), (31, 'straw'))):                # three turns of rope, with the twist drawn in
    y = -10 - 9 * k; t = np.linspace(0, math.tau, 41); a.fill(taper([(w * math.cos(u), y - 6 + 8 * math.sin(u)) for u in t], [9.5] * 41), c, .9)
    a.line(''.join(f'M{w*math.cos(u)-2.5:.1f},{y-6+8*math.sin(u)+3:.1f}l4,-6' for u in np.linspace(.25, math.pi - .25, 9)), .4)
hook = lambda s: curve((0, -38), (s * 20, -40), (s * 32, -54), (s * 28, -72))
[a.fill(taper(hook(s), np.linspace(8, 6, 24)), 'iron2', .9) for s in (-1, 1)]; a.fill('M-4,-28L-3.4,-68H3.4L4,-28Z', 'iron2', .9).fill('M-28,-86L-37,-66L-19,-68Z', 'iron1').fill('M28,-86L37,-66L19,-68Z', 'iron1').fill('M0,-90L-9,-66H9Z', 'iron1').ell(0, -32, 8, 8, 'gold')
tool('line', a)
a = Art().fill('M-22,0C-20,-8 -8,-10 -6,-22H6C8,-10 20,-8 22,0Z', 'cu2').ell(0, -54, 37, 37, 'au3').ell(0, -54, 30, 30, 'glow_paper', .7).fill('M-30,-54A30,30 0 0,1 0,-84C-6,-68 -14,-58 -30,-54Z', 'glow_core', 0).fill('M8,-26C20,-32 28,-42 29,-52C20,-46 12,-38 8,-26Z', 'glow_lava', 0)
[a.ell(33.5 * math.cos(k * .785), -54 + 33.5 * math.sin(k * .785), 3, 3, 'au1', .3) for k in range(8)]; tool('mirror', a)
a = Art().fill('M-34,0C-36,-34 -30,-70 0,-72C30,-70 36,-34 34,0Z', 'au2').fill('M12,-70C28,-64 35,-34 34,0H16C24,-24 24,-50 12,-70Z', 'au3', 0).fill('M-38,-6H38V4H-38Z', 'cu2').ell(-4, -36, 17, 17, 'cu3').ell(-4, -36, 12, 12, 'glow_teal', .6).fill('M-14,-38A12,12 0 0,1 -3,-48C-4,-42 -8,-39 -14,-38Z', 'white', 0).stroke('M0,-72V-84M-8,-88a8,8 0 1,0 16,0a8,8 0 1,0 -16,0', 'iron2', 5)
[a.ell(x, -1, 2.6, 2.6, 'au1', .3) for x in (-28, -14, 0, 14, 28)]; tool('bell', a)

# The umbrella leans open on its stone. Its ribs meet at the top, and an old tear is mended with gold.
def umbrella(a, x, y, q=1.):
    """Open, seen a little from below, with the top of its stick at x, y."""
    b = Art().stroke('M0,-4V74C0,84 -12,84 -12,75', 'dark', 6.5).stroke('M0,0V72', 'pine_w', 3)
    b.fill('M-62,14C-56,-16 -28,-34 0,-36C28,-34 56,-16 62,14C52,6 42,6 33,14C24,5 10,5 0,14C-10,5 -24,5 -33,14C-42,6 -52,6 -62,14Z', 'red')
    b.fill('M-62,14C-56,-16 -28,-34 0,-36C-16,-26 -28,-8 -33,14C-42,6 -52,6 -62,14Z', 'red2', 0).fill('M33,14C28,-8 16,-26 0,-36C28,-34 56,-16 62,14C52,6 42,6 33,14Z', 'orange', 0)
    b.fill('M-47,-9C-38,-19 -26,-27 -14,-31C-24,-22 -32,-12 -36,-3C-40,-6 -43,-8 -47,-9ZM47,-9C38,-19 26,-27 14,-31C24,-22 32,-12 36,-3C40,-6 43,-8 47,-9ZM-22,-4C-18,-16 -10,-26 0,-32C10,-26 18,-16 22,-4C12,-9 -12,-9 -22,-4Z', 'cream', 0)
    b.line('M0,-36C-16,-26 -28,-8 -33,14M0,-36C16,-26 28,-8 33,14M0,-36V8', .7).fill(taper([(20, -26), (30, -14), (34, -4), (45, 5)], [2, 4, 3, 2]), 'glow_gold', .5).ell(0, -38, 5, 5, 'gold', .8)
    return a.add(b, x, y, q)
tool('umbrella', umbrella(Art(), 0, -78, .92), [sway(1.6, 3.7)])

# ---- the treasures. Each is old and broken, and joined again with gold.
def seam(a, *lines): [a.fill(taper(p, w), 'glow_gold', .55) for p, w in lines]; return a
BARE = {}  # without their stands, for the screens
def treasure(name, a, motion=(), stands=True):
    b = Art(); BARE[name] = a if stands else cup(Art())
    if stands: b.fill('M-44,6C-42,-6 -34,-12 -26,-12H26C34,-12 42,-6 44,6Z', 'pine_w').fill('M-30,-12C-30,-20 30,-20 30,-12C20,-7 -20,-7 -30,-12Z', 'red', .7).line('M-36,-2H36', .5)
    part('treasure_' + name, b.add(a, 0, -14 if stands else 0), motion=list(motion))
a = Art().fill('M0,-74C34,-74 46,-46 44,-26C42,-4 26,4 0,4C-26,4 -42,-4 -44,-26C-46,-46 -34,-74 0,-74Z', 'red').fill('M8,-73C36,-70 46,-46 44,-26C42,-6 28,3 8,4C26,-10 32,-50 8,-73Z', 'red2', 0).ell(0, -42, 27, 19, 'cream').ell(-10, -43, 7, 7, 'white', .8).ell(10, -43, 7, 7, 'white', .8).ell(-10, -43, 3.2, 3.2, 'dark', 0)
a.stroke('M-22,-56Q-12,-62 -4,-54M22,-56Q12,-62 4,-54', 'dark', 4).stroke('M-6,-30Q0,-27 6,-30', 'dark', 2.4)
treasure('daruma', seam(a, ([(-36, -58), (-28, -50), (-31, -38), (-24, -26), (-28, -14), (-18, 2)], [2, 5, 4, 5, 4, 2]), ([(-24, -26), (-6, -18), (8, -20), (26, -10)], [4, 4, 5, 2])), [sway(2.4, 3.3)])
a = Art().fill('M-34,-78L-24,-54L24,-54L34,-78C42,-60 42,-44 36,-34C32,-16 16,2 0,6C-16,2 -32,-16 -36,-34C-42,-44 -42,-60 -34,-78Z', 'white').fill('M-31,-68L-22,-52L-32,-46C-36,-52 -35,-60 -31,-68ZM31,-68L22,-52L32,-46C36,-52 35,-60 31,-68Z', 'red', 0)
a.fill('M-28,-32C-20,-40 -10,-38 -6,-30C-14,-30 -20,-30 -28,-32ZM28,-32C20,-40 10,-38 6,-30C14,-30 20,-30 28,-32Z', 'dark', 0).stroke('M-30,-26C-22,-24 -12,-24 -5,-27M30,-26C22,-24 12,-24 5,-27', 'red', 2.4).fill('M-5,-4H5L0,3Z', 'dark', 0).stroke('M-26,-14L-10,-9M-24,-7L-10,-5M26,-14L10,-9M24,-7L10,-5', 'red', 2.2).fill('M0,-52C4,-48 4,-43 0,-39C-4,-43 -4,-48 0,-52Z', 'red', 0)
treasure('foxMask', seam(a, ([(20, -55), (14, -44), (18, -34), (12, -20), (16, -4)], [2, 4, 4, 4, 2]), ([(18, -34), (30, -30), (37, -32)], [4, 3, 2])))
a = Art().ell(0, -36, 40, 40, 'au3').ell(0, -36, 33, 33, 'dark', .6).poly([(-26, -34), (-10, -58), (14, -58), (27, -38), (14, -14), (-12, -14)], 'glow_opal3').poly([(-26, -34), (-10, -58), (0, -38)], 'ice1', 0).poly([(-10, -58), (14, -58), (0, -38)], 'glow_glass', .3).poly([(14, -14), (27, -38), (0, -38)], 'glow_opal1', .3)
[a.ell(36.5 * math.cos(k * .785), -36 + 36.5 * math.sin(k * .785), 2.6, 2.6, 'au1', .3) for k in range(8)]
treasure('sunstone', seam(a, ([(-20, -52), (-6, -42), (-8, -30), (6, -24), (12, -12)], [2, 4, 4, 5, 2])))
a = Art().fill('M-44,-14C-46,-36 -28,-56 -2,-58C28,-58 46,-38 44,-16C42,0 24,4 0,4C-24,4 -42,2 -44,-14Z', 'basalt2').fill('M10,-57C32,-54 46,-36 44,-16C42,0 26,4 8,4C28,-8 30,-40 10,-57Z', 'basalt3', 0).fill('M-32,-34C-26,-46 -14,-51 -4,-51C-14,-44 -20,-38 -24,-30Z', 'basalt1', 0)
a.stroke('M-12,-68C-20,-78 -4,-84 -12,-96M12,-66C4,-78 20,-86 12,-100', 'steam', 5)
treasure('hotSpringStone', a.fill(taper([(-38, -22), (-24, -26), (-14, -18), (2, -28), (14, -20), (36, -26)], [3, 7, 6, 8, 6, 3]), 'glow_lava', .5).fill(taper([(2, -28), (-4, -42), (6, -52)], [6, 5, 2]), 'glow_hot', .4).fill(taper([(-14, -18), (-18, -6), (-10, 2)], [5, 4, 2]), 'glow_gold', .4))
a = Art(); knot = 'M-32,-10C-12,-30 38,-38 34,-64C30,-88 0,-84 0,-58C0,-84 -30,-88 -34,-64C-38,-38 12,-30 32,-10'
a.stroke(knot, 'dark', 17).stroke(knot, 'red', 13).stroke(knot, 'brass1', 3).stroke('M2,-33C14,-38 26,-44 31,-54', 'dark', 17).stroke('M-2,-31C14,-37 26,-44 32,-56', 'red', 13).stroke('M-2,-31C14,-37 26,-44 32,-56', 'brass1', 3)
for x in (-34, 34): a.fill(f'M{x-8},-14H{x+8}L{x+11},6H{x-11}Z', 'teal', .9).line(f'M{x-4},-6L{x-5},5M{x+4},-6L{x+5},5', .5).fill(f'M{x-9},-16H{x+9}V-9H{x-9}Z', 'brass', .8)
treasure('caravanKnot', seam(a, ([(-41, -62), (-32, -58), (-26, -62)], [3, 5, 3]), ([(12, -78), (18, -72), (14, -66)], [3, 5, 3])))
a = Art().fill('M-5,-52H7L10,4H-8Z', 'pine_w').fill('M2,-52H7L10,4H3Z', 'pine_w2', 0).fill('M-40,-80H34L42,-70V-54L34,-46H-40Z', 'rose2').fill('M-40,-80H34L42,-70H-34Z', 'rose1', 0).fill('M-40,-56H42V-54L34,-46H-40Z', 'rose3', 0).line('M-30,-70V-50M-22,-70V-50', .5)
treasure('masonsHammer', seam(a, ([(-12, -80), (-6, -70), (-12, -60), (-4, -46)], [2, 5, 4, 2]), ([(-7, -20), (2, -24), (9, -18)], [3, 4, 3])))
a = Art().stroke('M-14,-70C-30,-88 26,-92 16,-70', 'rust', 4).fill('M-10,-66H12C12,-54 36,-46 36,-22C36,-2 20,4 1,4C-18,4 -34,-2 -34,-22C-34,-46 -10,-54 -10,-66Z', 'dry').fill('M12,-66C12,-54 36,-46 36,-22C36,-2 20,4 4,4C22,-8 22,-40 4,-54V-66Z', 'dry2', 0).fill('M-13,-74H15V-64H-13Z', 'rust')
a.stroke('M-28,-34C-12,-28 14,-28 31,-34M-33,-20C-14,-13 16,-13 35,-20', 'red2', 3).stroke('M-24,-24L-18,-30L-12,-22L-6,-28L0,-21L6,-28L12,-22L18,-29L25,-24', 'dark', 2)
treasure('baobabGourd', seam(a, ([(-24, -40), (-18, -30), (-24, -18), (-14, -8), (-16, 2)], [2, 4, 4, 5, 2])))
a = Art().fill('M-40,-14C-34,-30 24,-32 44,-22C50,-20 48,-12 40,-12C30,2 -26,6 -40,-14Z', 'cu2').fill('M-36,-10C-20,-4 24,-4 41,-12C30,2 -26,6 -36,-10Z', 'cu3', 0).ell(-4, -25, 20, 6, 'dark', .7).stroke('M-38,-16C-58,-22 -56,-2 -36,-4', 'cu2', 5)
a.fill('M38,-24C24,-36 30,-54 40,-70C46,-56 56,-40 40,-24Z', 'glow_lava', .5).fill('M39,-27C32,-36 36,-46 40,-54C44,-44 48,-36 39,-27Z', 'glow_core', 0)
treasure('everlastingWick', seam(a, ([(-20, -22), (-14, -14), (-20, -6), (-12, 1)], [2, 5, 4, 2]), ([(-14, -14), (4, -12), (16, -6)], [4, 4, 2])))
a = Art().stroke('M-34,-46C-52,-76 10,-92 20,-60', 'red2', 3.4).fill('M-10,-58H46V-42H-6Z', 'brass').fill('M-10,-58H46V-54H-10Z', 'brass1', 0).fill('M36,-60H48V-40H36Z', 'brass2', .8).ell(-16, -32, 26, 26, 'brass').fill('M-6,-56A26,26 0 0,1 -14,-6A34,34 0 0,0 -6,-56Z', 'brass2', 0).ell(-22, -40, 8, 7, 'brass1', 0).ell(-16, -32, 10, 10, 'dark', .8).ell(-34, -48, 5, 5, 'iron2', .8)
treasure('stationWhistle', seam(a, ([(-38, -22), (-28, -20), (-24, -12), (-12, -8)], [2, 4, 4, 2]), ([(8, -58), (12, -50), (8, -42)], [3, 4, 3])))
# The cup waits on a little cloud, high over the village.
def cup(a): return seam(a.fill('M-34,-54H34C34,-24 22,-4 12,0H-12C-22,-4 -34,-24 -34,-54Z', 'glaze').fill('M14,-54H34C34,-24 22,-4 12,0H2C14,-14 18,-34 14,-54Z', 'glaze2', 0).fill('M-13,0H13L16,8H-16Z', 'glaze2').ell(0, -54, 34, 8, 'glaze1').ell(0, -53, 27, 5, 'glow_paper', .5).fill('M-28,-42C-26,-26 -20,-14 -14,-8C-18,-20 -20,-32 -20,-43Z', 'glaze1', 0),
    ([(-8, -46), (-2, -36), (-10, -26), (0, -16), (-4, 0)], [3, 6, 5, 6, 3]), ([(-10, -26), (-22, -20), (-26, -24)], [5, 4, 2]), ([(-2, -36), (12, -32), (22, -38), (32, -36)], [5, 5, 4, 2]))
a = Art().fill('M-66,2C-74,-12 -58,-24 -44,-18C-38,-34 -12,-36 -4,-22C8,-36 34,-32 38,-16C54,-24 72,-10 64,2C52,12 -52,12 -66,2Z', 'cloud').fill('M-60,4C-40,-4 40,-4 62,3C50,12 -50,12 -60,4Z', 'cloud2', 0).line('M-40,-8C-34,-14 -24,-14 -20,-6M14,-8C20,-16 32,-14 34,-6', .6)
treasure('mendedCup', a.add(cup(Art()), 0, -20), [bob(0, .05, 4.2)], stands=False)
# A cracker that has been lit: three red tubes in a straw band.
a = Art(); [a.fill(f'M{x-9},-40H{x+9}V2H{x-9}Z', 'red').fill(f'M{x+2},-40H{x+9}V2H{x+2}Z', 'red2', 0).ell(x, -40, 9, 3.4, 'cream', .7) for x in (-17, 17, 0)]
BARE['cracker'] = a
part('cracker', a.fill('M-28,-26H28V-14H-28Z', 'straw', .8).stroke('M0,-42C-2,-54 12,-52 10,-64', 'dark', 3.4).fill('M10,-76L13,-67L22,-68L15,-62L19,-53L10,-59L1,-53L5,-62L-2,-68L7,-67Z', 'glow_hot', .4))

# ---- growths
def G(name, art, motion=(), gust=True): return part('grow_' + name, art, motion=motion, gust=gust and bool(motion))
def flower(a, x, y, q, c, n=5, mid='gold1'): [a.ell(x + q * math.cos(k * 6.283 / n), y + q * math.sin(k * 6.283 / n), q * .72, q * .72, c, .45) for k in range(n)]; return a.ell(x, y, q * .55, q * .55, mid, .3)
def leaf(a, p, m, e, w, c): return a.fill(lock(p, m, m, e, w), c, .7).line('M%.0f,%.0fL%.0f,%.0f' % (*[(p[i] * .7 + e[i] * .3) for i in (0, 1)], *[(p[i] * .25 + e[i] * .75) for i in (0, 1)]), .35)
# Cedar Roots
a = Art().fill(limb(((0, 5), (-2, -14), (4, -28), (2, -40)), 5, 3), 'leaf', .7); leaf(a, (2, -38), (16, -60), (32, -52), 14, 'leaf2'); leaf(a, (2, -38), (-14, -58), (-28, -46), 14, 'leaf'); G('cedar_floor_1', leaf(a, (0, -18), (14, -28), (24, -22), 9, 'leaf'), [bend(.03, 2.7, 1.6)])
a = Art()
for x, h, w in ((-18, 26, 24), (16, 20, 20), (0, 40, 30)): a.fill(limb(((x, 5), (x, -h * .4), (x, -h * .7), (x, -h)), 8, 5), 'cream', .7).fill(f'M{x-w*.6},{-h+3}C{x-w*.6},{-h-w*.7} {x+w*.6},{-h-w*.7} {x+w*.6},{-h+3}Q{x},{-h+8} {x-w*.6},{-h+3}Z', 'teal' if x else 'cu2', .9).ell(x - w * .15, -h - w * .2, 3, 2.4, 'cream', 0)
G('cedar_floor_2', a, [sway(1.5, 4.1)])
a = Art(); [a.fill(limb(((x, 5), (x, -h * .5), (x + b, -h * .8), (x + b, -h)), 3.4, 2), 'leaf2', .5) for x, h, b in ((-16, 30, -6), (0, 44, 3), (16, 34, 8))]; [flower(a, x + b, -h, 7, 'white') for x, h, b in ((-16, 30, -6), (0, 44, 3), (16, 34, 8))]; [a.ell(x, -2, 12, 8, c, .6) for x, c in ((-20, 'leaf'), (-4, 'leaf2'), (12, 'leaf'), (24, 'pine2'))]; G('cedar_floor_3', a, [bend(.03, 3.1, 1.6)])
a = Art(); [a.fill(limb(((x, -6), (x + b, L * .3), (x - b, L * .7), (x + b * .4, L)), 6, 1.6), 'root', .6) for x, b, L in ((-18, 8, 46), (-4, -10, 72), (10, 9, 58), (22, -7, 38))]; G('cedar_ceiling_1', a, [bend(.05, 3.0, 1.5, .2)])
a = Art(); [a.fill(taper(curve((x, -8), (x + 3, L * .3), (x - 3, L * .7), (x, L)), np.interp(np.linspace(0, 1, 24), [0, .3, 1], [16, 12, 2])), c, .7) for x, L, c in ((-22, 34, 'leaf'), (-8, 58, 'pine2'), (8, 44, 'leaf2'), (22, 28, 'leaf'))]; G('cedar_ceiling_2', a, [bend(.05, 3.5, 1.5, .15)])
a = Art(); [a.fill(f'M-4,{y}C{w*.4},{y-h} {w},{y-h*.9} {w},{y}C{w*.7},{y+h*.35} {w*.3},{y+h*.3} -4,{y+h*.2}Z', c) for y, w, h, c in ((20, 26, 15, 'cu2'), (-2, 42, 20, 'cu1'), (-24, 28, 15, 'cu2'))]; G('cedar_wall_1', a)
a = Art().fill(limb(((-4, -34), (16, -20), (2, 8), (16, 36)), 5, 2), 'root', .6); [leaf(a, p, m, e, 12, c) for p, m, e, c in (((6, -22), (20, -40), (36, -30), 'leaf'), ((10, -6), (26, -16), (40, -4), 'leaf2'), ((6, 10), (22, 8), (34, 20), 'pine2'), ((12, 28), (24, 30), (30, 44), 'leaf'))]; G('cedar_wall_2', a, [bend(.03, 3.6, 1.4, 0, 'x')])
# Fire and Ice
def star(a, x, y, R, c='frost'): [a.fill(taper([(x, y), (x + R * math.cos(k * 1.047 + .5), y + R * math.sin(k * 1.047 + .5))], [6, 2.4]), c, .5) for k in range(6)]; return a.ell(x, y, 4, 4, 'white', 0)
a = Art(); [a.stroke(f'M{x},4V{-h}', 'ice3', 3) for x, h in ((-18, 20), (4, 40), (24, 26))]; [star(a, x, -h, R) for x, h, R in ((-18, 22, 14), (4, 42, 18), (24, 28, 13))]; G('ice_floor_1', a, [sway(2, 3.7)])
a = Art(); [a.poly([(x - w, 5), (x - w * .8 + g, -h * .7), (x + g * 1.5, -h), (x + w * .8 + g, -h * .6), (x + w, 5)], 'ice2').poly([(x - w, 5), (x - w * .8 + g, -h * .7), (x + g * 1.5, -h), (x + g * .4, 5)], 'ice1', 0) for x, w, h, g in ((-20, 9, 30, -8), (20, 9, 34, 9), (0, 11, 54, 1))]; G('ice_floor_2', a)
a = Art().fill('M-40,6C-34,-14 -14,-22 2,-20C20,-20 34,-10 40,6Z', 'foam').fill('M-6,6C4,-8 24,-10 34,-6C38,-2 40,2 40,6Z', 'foam2', 0); star(a, -8, -32, 13); G('ice_floor_3', a.stroke('M-8,-20V-32', 'ice3', 3))
a = Art(); [a.fill(f'M{x-w},-8C{x-w*.5},{L*.4} {x-2},{L*.7} {x},{L}C{x+2},{L*.7} {x+w*.5},{L*.4} {x+w},-8Z', 'ice2').fill(f'M{x-w*.8},-6C{x-w*.4},{L*.4} {x-2},{L*.6} {x-1},{L*.9}C{x-1},{L*.5} {x-1},{L*.3} {x},-6Z', 'ice1', 0) for x, w, L in ((-20, 9, 38), (18, 10, 46), (0, 11, 68))]; G('ice_ceiling_1', a)
a = Art(); [a.stroke(f'M{x},-6V{L}', 'ice3', 2.6) for x, L in ((-18, 22), (2, 46), (20, 30))]; [star(a, x, L + 8, 12) for x, L in ((-18, 22), (2, 46), (20, 30))]; G('ice_ceiling_2', a, [sway(4, 2.9)])
a = Art()
for y0, L, g in ((0, 48, 0), (-16, 32, -.5), (16, 34, .5)):
    c = [(L * t * math.cos(g) - 4, y0 + L * t * math.sin(g)) for t in np.linspace(0, 1, 7)]; a.fill(taper(c, np.linspace(5, 2, 7)), 'frost', .5); [a.fill(taper([c[k], (c[k][0] + 11, c[k][1] + s * 11)], [3.4, 1.4]), 'frost', .4) for k in (2, 3, 4, 5) for s in (-1, 1)]
G('ice_wall_1', a)
a = Art(); [a.poly(blob(i + 4, q, q * .8, .2) + [x, y], c, .7) for i, (x, y, q, c) in enumerate(((4, -18, 13, 'lich'), (14, 4, 16, 'orange'), (4, 24, 11, 'lich'), (28, -10, 8, 'leaf2'), (26, 20, 7, 'lich')))]; [a.ell(x, y, 2.6, 2.2, 'gold1', .3) for x, y in ((3, -20), (12, 1), (18, 8), (4, 24))]; G('ice_wall_2', a)
# Rose City
a = Art().fill('M-34,6C-30,-14 -12,-18 -4,-12C6,-22 28,-14 34,6Z', 'leaf2').line('M-20,-2q6,-6 12,0M8,-4q6,-6 12,0', .5); [a.fill(limb(((x, -6), (x, -18), (x + b, -26), (x + b, -h)), 4, 3), 'leaf', .5) for x, b, h in ((-12, -8, 30), (4, 2, 44), (16, 10, 32))]; [flower(a, x + b, -h, 8, 'pinkf', 5) for x, b, h in ((-12, -8, 30), (4, 2, 44), (16, 10, 32))]; G('rose_floor_1', a, [bend(.03, 3.0, 1.6)])
a = Art(); [leaf(a, (x * .2, 4), (x * .8, -h * .7), (x, -h), 11, c) for x, h, c in ((-34, 26, 'palm3'), (34, 28, 'palm3'), (-20, 46, 'palm'), (22, 44, 'palm'), (0, 56, 'palm2'))]; G('rose_floor_2', a, [bend(.035, 3.4, 1.5)])
G('rose_floor_3', Art().fill('M-42,6C-26,-8 -12,-22 4,-22C18,-22 30,-6 42,6Z', 'sand1').fill('M4,-22C18,-22 30,-6 42,6H18C22,-4 16,-16 4,-22Z', 'sand2', 0).line('M-22,-1q12,-8 22,0', .5).fill(limb(((-8, -16), (-10, -26), (-16, -32), (-14, -44)), 3.4, 2), 'dry2', .5).fill(limb(((-12, -30), (-18, -36), (-24, -36), (-26, -42)), 2.6, 1.5), 'dry2', .4).ell(-14, -46, 4, 4, 'gold1', .4).ell(-27, -44, 3, 3, 'gold1', .4), [bend(.02, 2.4, 1.7)])
a = Art()
for x, L, b in ((-18, 50, 8), (2, 74, -9), (20, 42, 7)): c = curve((x, -8), (x + b, L * .3), (x - b, L * .7), (x + b * .5, L), n=20); a.fill(taper(c, np.linspace(4, 1.6, 20)), 'palm3', .5); [a.ell(*(c[k] + [s * 6, 0]), 5.6, 4.4, ('palm', 'palm2')[k % 2], .5) for k, s in zip(range(4, 20, 3), (1, -1) * 4)]
G('rose_ceiling_1', a, [bend(.06, 3.3, 1.5, .2)])
a = Art(); [a.fill(limb(((x, -6), (x + b, L * .3), (x - b, L * .7), (x, L)), 5, 1.6), 'sand3', .6) for x, b, L in ((-16, 6, 40), (0, -8, 62), (15, 7, 36))]; G('rose_ceiling_2', a, [bend(.05, 2.9, 1.5, .2)])
a = Art().fill(limb(((-4, -10), (14, -14), (24, 0), (34, 14)), 5, 2), 'dry2', .6); [a.ell(x, y, 8, 7, c, .6) for x, y, c in ((8, -20, 'palm'), (20, -14, 'palm2'), (14, 2, 'palm'), (30, 0, 'palm3'), (34, 18, 'palm2'), (24, 18, 'palm'))]; flower(a, 24, -24, 7, 'white', 5, 'streak2'); flower(a, 40, 6, 6, 'white', 5, 'streak2'); G('rose_wall_1', a, [bend(.025, 3.6, 1.4, 0, 'x')])
a = Art(); [a.add(Art().fill('M-3,0C-3,-14 14,-22 32,-16C36,-4 20,8 -3,0Z', ('rose1', 'rose2', 'sand1')[k % 3]).line('M2,-2C10,-10 20,-13 28,-12', .5), 2, y, q, False, g) for k, (y, q, g) in enumerate(((-16, .8, -40), (18, .8, 48), (-8, 1.05, -12), (10, 1.05, 26), (2, .8, 6)))]; G('rose_wall_2', a)
# Red Earth
G('red_floor_1', tuft(8, 9, 48), [bend(.04, 2.7, 1.5)])
a = Art(); [a.fill(limb(((x, 5), (x, -h * .5), (x + b, -h * .8), (x + b, -h)), 3.4, 2.2), 'leaf2', .5) for x, h, b in ((-18, 30, -6), (0, 48, 3), (16, 36, 9))]; [flower(a, x + b, -h, 7.5, 'glow_sun' if x else 'dry1', 8, 'cu3') for x, h, b in ((-18, 30, -6), (0, 48, 3), (16, 36, 9))]; [leaf(a, (0, 4), (x * .6, -12), (x, -16), 7, 'ele1') for x in (-28, 26)]; G('red_floor_2', a, [bend(.03, 3.2, 1.6)])
a = Art(); [a.fill(f'M{x-w},6C{x-w*.8},{-h*.5} {x-w*.3},{-h} {x},{-h}C{x+w*.4},{-h} {x+w*.8},{-h*.5} {x+w},6Z', 'red_e').fill(f'M{x-w*.8},5C{x-w*.6},{-h*.5} {x-w*.3},{-h*.9} {x-w*.05},{-h*.92}C{x-w*.2},{-h*.5} {x-w*.2},{-h*.2} {x-w*.2},5Z', 'red_e1', 0) for x, w, h in ((0, 14, 56), (-18, 12, 32), (18, 13, 36))]; G('red_floor_3', a)
a = Art(); [a.fill(limb(((x, -6), (x + b, L * .3), (x - b, L * .7), (x + b * .4, L)), 7, 1.8), 'roo', .6) for x, b, L in ((-16, 8, 50), (0, -10, 74), (16, 8, 44))]; G('red_ceiling_1', a, [bend(.05, 3.2, 1.5, .2)])
a = Art(); [a.fill(f'M{x-w},-8C{x-w*.6},{L*.3} {x-w*.2},{L*.6} {x-1},{L}H{x+1}C{x+w*.2},{L*.6} {x+w*.6},{L*.3} {x+w},-8Z', 'red_e').fill(f'M{x-w*.8},-6C{x-w*.4},{L*.3} {x-w*.1},{L*.6} {x-1},{L*.9}C{x-1},{L*.5} {x-w*.1},{L*.3} {x},-6Z', 'red_e1', 0) for x, w, L in ((-18, 10, 32), (18, 10, 40), (0, 12, 58))]; G('red_ceiling_2', a)
G('red_wall_1', Art().add(opal(6, ((14, -14, 15), (12, 14, 13), (32, 2, 10)))))
a = Art().fill(limb(((-4, 20), (10, 10), (20, -6), (34, -26)), 5, 2), 'roo2', .6); [leaf(a, p, m, e, 9, c) for p, m, e, c in (((8, 12), (22, 18), (32, 30), 'leaf2'), ((16, 0), (30, 4), (44, 12), 'pine2'), ((22, -10), (12, -22), (10, -36), 'leaf2'), ((28, -18), (40, -20), (52, -14), 'leaf'))]; a.ell(35, -29, 7, 7, 'red_e1', .5).ell(35, -29, 2.6, 2.6, 'gold1', 0); G('red_wall_2', a, [bend(.03, 3.4, 1.4, 0, 'x')])
# Edge of the Sea
a = Art().fill('M-32,6C-34,-14 -18,-20 0,-20C18,-20 34,-14 32,6Z', 'leaf').line('M-20,-4l4,-10M-6,-4l2,-12M8,-4l0,-12M20,-3l-3,-10', .5)
for x, h, b in ((-20, 34, -5), (-6, 50, -2), (10, 44, 4), (22, 32, 8)): a.fill(limb(((x, -10), (x, -h * .6), (x + b, -h * .8), (x + b, -h)), 3, 2), 'weed', .5); [a.ell(x + b + dx, -h + dy, 5, 4.6, c, .4) for dx, dy, c in ((-5, 1, 'pinkf2'), (5, 1, 'pinkf2'), (0, -4, 'pinkf'), (0, 2, 'pinkf'))]
G('sea_floor_1', a, [bend(.035, 2.6, 1.6)])
a = Art(); [a.fill(limb(((x * .3, -4), (x * .6, -h * .6), (x, -h * .8), (x * 1.1, -h)), 6, 3), c, .6) for x, h, c in ((-30, 38, 'anem'), (30, 38, 'anem'), (-18, 48, 'anem2'), (18, 48, 'anem2'), (0, 54, 'anem'), (-9, 40, 'anem'), (9, 40, 'anem2'))]; G('sea_floor_2', a.fill('M-20,6C-24,-8 -18,-18 0,-18C18,-18 24,-8 20,6Z', 'anem').line('M-10,4V-10M0,4V-12M10,4V-10', .5), [bend(.05, 2.2, 1.4, .2), squash(3.3, x=(.95, 1.05))])
a = Art(); s_ = [((24 if i % 2 == 0 else 10) * math.cos(i * math.pi / 5 - 1.4) - 14, (24 if i % 2 == 0 else 10) * math.sin(i * math.pi / 5 - 1.4) - 12) for i in range(10)]; a.poly(s_, 'orange'); [a.ell(-14 + 11 * math.cos(k * 1.257 - 1.4), -12 + 11 * math.sin(k * 1.257 - 1.4), 2, 2, 'gold1', 0) for k in range(5)]; G('sea_floor_3', a.fill('M8,4C4,-14 16,-28 26,-28C38,-26 44,-10 38,4Z', 'pearl1').line('M24,4V-26M16,4L20,-24M32,4L30,-25', .5))
a = Art(); [a.fill(taper([(x + 5 * math.sin(t * 7 + x), -8 + (L + 8) * t) for t in np.linspace(0, 1, 26)], 9 * np.interp(np.linspace(0, 1, 26), [0, .3, 1], [1, .9, .2])), c, .6) for x, L, c in ((-20, 46, 'weed'), (-6, 76, 'weed2'), (8, 58, 'weed3'), (21, 40, 'weed'))]; G('sea_ceiling_1', a, [bend(.07, 3.1, 1.4, .3)])
a = Art(); [a.fill(limb(((0, -6), (x * .4, L * .2), (x, L * .5), (x * 1.2, L)), 4, 1.6), 'pine2', .5) for x, L in ((-24, 44), (0, 60), (24, 46))]; [a.ell(x * (.35 + .85 * t) + s * 6, L * t, 6, 4, ('leaf', 'leaf2')[k % 2], .45) for x, L in ((-24, 44), (0, 60), (24, 46)) for k, t in enumerate((.35, .55, .75, .95)) for s in (-1, 1)]; G('sea_ceiling_2', a, [bend(.05, 2.9, 1.5)])
a = Art(); [a.fill(f'M{x-3},{y-q}L{x+q},{y-q*.45}V{y+q*.45}L{x-3},{y+q}Z', 'cloud2', .8).fill(f'M{x+q*.6},{y-q*.4}L{x+q},{y-q*.45}V{y+q*.45}L{x+q*.6},{y+q*.4}Z', 'dark', .4).line(f'M{x-2},{y}H{x+q*.6}', .4) for x, y, q in ((0, -26, 11), (0, -4, 14), (0, 21, 12), (12, 10, 9), (12, -17, 8))]; G('sea_wall_1', a)
a = Art()
for g, L in ((-.7, 40), (-.1, 52), (.6, 42)): c = [(-4 + L * t * math.cos(g), L * t * math.sin(g) + 10 * t * t) for t in np.linspace(0, 1, 9)]; a.fill(taper(c, np.linspace(4, 1.6, 9)), 'pine2', .5); [a.ell(c[k][0], c[k][1] + s * (7 - k * .5), 5, 6 - k * .4, ('leaf', 'leaf2')[k % 2], .45) for k in range(2, 9) for s in (-1, 1)]
G('sea_wall_2', a, [bend(.03, 3.0, 1.4, 0, 'x')])
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
