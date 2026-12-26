"""More things to find in the caves, so that long hours of digging stay fresh. Usage: variety.py OUTDIR [LAYER ...]

Writes OUTDIR/MoreCedarRoots, OUTDIR/MoreFireAndIce and so on. Each has a scene called more_LAYER with all of its parts in rows.
Names say where a part belongs: hang_ hangs from the ceiling, wall_ is fixed to the back wall and may stand anywhere on it,
pool_ lies in a hollow of the floor, and everything else stands on the floor. Riders are listed in RIDERS with their place on the part below them.
"""
from parts import *
from cedar_roots import blob, path, boulder
from village_repairs import House
PARTS.clear(); PLACES.clear()
SETS, RIDERS = {}, {}
def limb(p, w0, w1): return taper(curve(*p), np.linspace(w0, w1, 24))
def leaf(a, p, m, e, w, c, k=.7): return a.fill(taper(curve(p, m, m, e), np.sin(np.linspace(.15, 3.05, 24)) * w), c, k)
def rope(L, c='straw', w=4): return Art().stroke(f'M0,-8V{L}', c, w)
def box(a, x0, y0, x1, y1, c, d=None, k=1.):
    """A box with its right side in shade."""
    a.fill(f'M{x0},{y0}H{x1}V{y1}H{x0}Z', c, k); m = x0 + (x1 - x0) * .7; return a.fill(f'M{m},{y0}H{x1}V{y1}H{m}Z', d, 0) if d else a
def round_(a, x, y, rx, ry, c, d, hi=None):
    a.ell(x, y, rx, ry, c).fill(f'M{x+rx*.3},{y-ry*.95}C{x+rx*.8},{y-ry*.7} {x+rx},{y-ry*.2} {x+rx},{y}C{x+rx},{y+ry*.6} {x+rx*.5},{y+ry} {x},{y+ry}C{x+rx*.5},{y+ry*.5} {x+rx*.6},{y-ry*.3} {x+rx*.3},{y-ry*.95}Z', d, 0)
    return a.ell(x - rx * .4, y - ry * .45, rx * .22, ry * .16, hi, 0) if hi else a
def barrel(a, x, y, w, h, c='wood', d='cu3', band='steel'):
    a.fill(f'M{x-w*.42},{y}C{x-w*.56},{y-h*.3} {x-w*.56},{y-h*.7} {x-w*.42},{y-h}H{x+w*.42}C{x+w*.56},{y-h*.7} {x+w*.56},{y-h*.3} {x+w*.42},{y}Z', c).fill(f'M{x+w*.16},{y}C{x+w*.22},{y-h*.3} {x+w*.22},{y-h*.7} {x+w*.16},{y-h}H{x+w*.42}C{x+w*.56},{y-h*.7} {x+w*.56},{y-h*.3} {x+w*.42},{y}Z', d, 0)
    [a.line(f'M{x+k*w},{y-3}C{x+k*w*1.3},{y-h*.3} {x+k*w*1.3},{y-h*.7} {x+k*w},{y-h+3}', .45) for k in (-.24, -.06, .12, .28)]; [a.fill(f'M{x-w*q},{y-h*t}Q{x},{y-h*t+5} {x+w*q},{y-h*t}v-7Q{x},{y-h*t-2} {x-w*q},{y-h*t-7}Z', band, .6) for t, q in ((.14, .49), (.80, .49))]; return a
def ring(x, y, r1, r0):
    """A path with a hole in it: the inner circle runs the other way round."""
    return f'M{x-r1},{y}a{r1},{r1} 0 1,0 {2*r1},0a{r1},{r1} 0 1,0 {-2*r1},0ZM{x-r0},{y}a{r0},{r0} 0 1,1 {2*r0},0a{r0},{r0} 0 1,1 {-2*r0},0Z'
def smoke_(name, c='steam', L=150, **k): part(name, Art().fill(taper([(16 * math.sin(t * 5.2) * (.3 + t), -L * t) for t in np.linspace(0, 1, 40)], 3 + 13 * np.sin(np.linspace(.1, 3.0, 40))), c, .5), motion=[bend(.16, 4.3, 1.3, .8)], gust=True, fade=('y', .9, .05), **k)
def rider(host, name, x, y, **k): RIDERS.setdefault(host, []).append((name, x, y, k))
def flower(a, x, y, R, c, n=5, mid='gold1'): [a.ell(x + R * .62 * math.cos(6.283 * i / n - 1.57), y + R * .62 * math.sin(6.283 * i / n - 1.57), R * .5, R * .5, c, .45) for i in range(n)]; return a.ell(x, y, R * .32, R * .32, mid, .3)
def close(folder, layer):
    """Lays the set out in rows, with riders in place, as its scene."""
    s = f'more_{layer}'; ride = {n for h in RIDERS for n, *_ in RIDERS[h] if h in PARTS}; x, y, row = 1., 4., 0
    for n in PARTS:
        if n in ride: continue
        w = 3.; hang = n.startswith('hang_')
        if x + w > 26: x = 1.; y += 4.2
        px, py = x + w / 2, y - (3.4 if hang else 1.2 if n.startswith('wall_') else 0); R = RIDERS.get(n, [])
        put = lambda q: [place(s, m, px + dx / UNIT, py + dy / UNIT, parent=n, **k) for m, dx, dy, k in R if k.get('back', False) == q]
        for m, dx, dy, k in R:
            if k.get('back'): place(s, m, px + dx / UNIT, py + dy / UNIT, parent=n, **{a: b for a, b in k.items() if a != 'back'})
        place(s, n, px, py, **(dict(tag=n) if R else {}))
        for m, dx, dy, k in R:
            if not k.get('back'): place(s, m, px + dx / UNIT, py + dy / UNIT, parent=n, **k)
        x += w
    SETS[folder] = (layer, dict(PARTS), dict(PLACES)); PARTS.clear(); PLACES.clear()

# ---- layer 1: Cedar Roots
def bamboo(L, seed):
    r = random.Random(seed); a = Art()
    for x, h, c in L:
        q = r.uniform(-14, 14); n = int(h / 46); P = [(x + q * (i / n) ** 2, 5 - h * i / n) for i in range(n + 1)]; a.fill(taper(P, np.linspace(13, 8, n + 1)), c); a.fill(taper([(u - 2.6, v) for u, v in P], [3] * (n + 1)), 'leaf2', 0)
        for i, (u, v) in enumerate(P[1:-1]): a.stroke(f'M{u-7},{v}Q{u},{v+3} {u+7},{v}', 'pine', 3)
        for i in range(2, n + 1):
            for s in (-1, 1): u, v = P[i]; k = r.uniform(26, 44); leaf(a, (u, v), (u + s * k * .5, v - 8), (u + s * k, v + r.uniform(8, 26)), 9, ('leaf', 'leaf2')[i % 2])
    return a
part('bamboo_1', bamboo([(-34, 220, 'leaf'), (30, 290, 'pine2'), (0, 330, 'leaf')], 2), motion=[bend(.07, 5.2, 1.8)], gust=True); part('bamboo_2', bamboo([(-16, 170, 'pine2'), (16, 210, 'leaf')], 5), motion=[bend(.06, 4.6, 1.8)], gust=True)
a = Art()
for x, h, w in ((-36, 50, 30), (34, 62, 32), (0, 92, 38)):
    a.fill(f'M{x-w*.5},5C{x-w*.55},{-h*.5} {x-w*.2},{-h*.8} {x},{-h}C{x+w*.2},{-h*.8} {x+w*.55},{-h*.5} {x+w*.5},5Z', 'cu2').fill(f'M{x+w*.1},5C{x+w*.3},{-h*.4} {x+w*.1},{-h*.8} {x},{-h}C{x+w*.2},{-h*.8} {x+w*.55},{-h*.5} {x+w*.5},5Z', 'cu3', 0)
    a.line(f'M{x-w*.52},{-h*.2}Q{x},{-h*.5} {x+w*.3},{-h*.72}M{x+w*.5},{-h*.12}Q{x},{-h*.24} {x-w*.32},{-h*.62}', .8).fill(f'M{x-3},{-h+6}L{x-9},{-h-9}L{x},{-h}L{x+9},{-h-9}L{x+3},{-h+6}Z', 'leaf2', .6)
part('bamboo_shoots', a)
def jizo():
    a = Art().fill('M-40,5L-36,-12H36L40,5Z', 'stone2').fill('M-26,-10C-34,-50 -26,-78 0,-80C26,-78 34,-50 26,-10Z', 'stone').fill('M10,-79C28,-70 34,-46 26,-10H8C18,-40 18,-62 10,-79Z', 'stone2', 0).ell(0, -100, 27, 28, 'stone').fill('M8,-127C32,-118 32,-84 8,-73C22,-88 22,-110 8,-127Z', 'stone2', 0)
    a.fill('M-28,-76C-12,-66 12,-66 28,-76L32,-46C12,-34 -12,-34 -32,-46Z', 'red', .9).line('M-30,-50C-12,-40 12,-40 30,-50', .5).stroke('M-15,-98Q-10,-93 -5,-98M5,-98Q10,-93 15,-98M-5,-86Q0,-82 5,-86', 'dark', 2.4).ell(-14, -89, 5, 3, 'blush', 0).ell(14, -89, 5, 3, 'blush', 0)
    return a.fill('M-30,-108C-30,-140 30,-140 30,-108C12,-116 -12,-116 -30,-108Z', 'red', .8).ell(0, -134, 7, 7, 'cream', .6).ell(-46, 0, 10, 6, 'stone', .7).ell(-46, -9, 7, 4.6, 'stone2', .7).ell(-46, -16, 4.6, 3.4, 'stone', .6)
part('jizo', jizo())
a = Art()
for x, y in ((-52, 5), (52, 5), (0, 5), (-26, -72), (26, -72)): 
    a.fill(f'M{x-25},{y}C{x-32},{y-24} {x-32},{y-52} {x-25},{y-76}H{x+25}C{x+32},{y-52} {x+32},{y-24} {x+25},{y}Z', 'cream').fill(f'M{x+10},{y}C{x+16},{y-24} {x+16},{y-52} {x+10},{y-76}H{x+25}C{x+32},{y-52} {x+32},{y-24} {x+25},{y}Z', 'cream2', 0); [a.fill(f'M{x-29},{y-q}Q{x},{y-q+5} {x+29},{y-q}v-7Q{x},{y-q-2} {x-29},{y-q-7}Z', 'straw', .6) for q in (8, 62)]; a.ell(x, y - 38, 14, 14, ('red', 'noren', 'red', 'noren', 'red')[int(x / 26 + 2) % 5], .6).ell(x, y - 38, 6, 6, 'cream', 0)
part('sake_barrels', a)
part('stone_basin', Art().fill('M-52,5C-60,-16 -56,-38 -46,-44H46C56,-38 60,-16 52,5Z', 'stone').fill('M20,-44H46C56,-38 60,-16 52,5H26C38,-14 34,-32 20,-44Z', 'stone2', 0).ell(0, -44, 47, 9, 'stone2').ell(0, -43, 38, 6, 'sea2', .6).ell(-10, -44, 12, 2, 'sea3', 0).ell(-44, 0, 12, 7, 'leaf2', .6).ell(40, 2, 14, 6, 'leaf', .6))
part('deer_scarer_post', Art().fill('M-6,6V-96H6V6Z', 'wood').fill('M26,6V-150H36V6Z', 'pine2').fill('M28,-142L-66,-130V-120L28,-130Z', 'leaf').ell(-70, 2, 26, 10, 'stone').ell(60, 0, 22, 12, 'stone2'))
part('deer_scarer', Art().fill('M-70,-8L62,-10L78,4L62,10L-70,8Z', 'leaf').fill('M-70,2L62,3L74,5L62,10L-70,8Z', 'pine2', 0).line('M-24,-8V8M26,-9V9', .8).ell(-70, 0, 4, 8, 'pine'), motion=[sway(13, 4.6)]); rider('deer_scarer_post', 'deer_scarer', 0, -76)
def well():
    a = Art().fill('M-50,-52L-44,-176H-34L-38,-52ZM50,-52L44,-176H34L38,-52Z', 'wood').fill('M-46,-152H46V-142H-46Z', 'cu3', .8).fill('M-78,-164L0,-212L78,-164L70,-154L0,-196L-70,-154Z', 'straw').fill('M0,-212L78,-164L70,-154L0,-196Z', 'dry2', 0).fill('M-60,5V-56H60V5Z', 'stone')
    for j in range(3): [a.line(f'M{x},{5-j*20}v-20', .7) for x in range(-60 + (j % 2) * 15, 60, 30) if x > -59]; a.line(f'M-60,{-15-j*20}H60', .7)
    return a.fill('M22,5V-56H60V5Z', 'stone2', 0).fill('M-68,-56H68V-66H-68Z', 'stone')
part('old_well', well()); part('well_bucket', Art().stroke('M0,-6V34M-16,54Q0,22 16,54', 'straw', 4).fill('M-20,54H20L16,90H-16Z', 'wood').fill('M-19,62H19L18,69H-18Z', 'steel', .6), motion=[sway(4, 3.7)], gust=True); rider('old_well', 'well_bucket', 0, -144)
def ema():
    a = Art().fill('M-88,6V-118H-78V6ZM88,6V-118H78V6Z', 'wood').fill('M-100,-116L0,-146L100,-116L96,-106L0,-134L-96,-106Z', 'tile'); [a.fill(f'M-84,{y}H84v-7H-84Z', 'cu3', .7) for y in (-88, -46)]
    r = random.Random(4)
    for j, y in enumerate((-86, -44)):
        for i in range(5): x = -60 + i * 30 + r.uniform(-3, 3); a.line(f'M{x},{y-2}v8', .7).add(Art().fill('M-14,6L0,-3L14,6V26H-14Z', 'cream' if (i + j) % 2 else 'pine_w1', .8).add([Art().ell(0, 15, 5, 5, 'red', 0), Art().line('M-8,12h16M-8,18h12', .6), Art().fill('M0,20C-10,13 -5,7 0,12C5,7 10,13 0,20Z', 'red', 0)][(i + 2 * j) % 3]), x, y + 4, 1, False, r.uniform(-7, 7))
    return a
part('wish_plaques', ema())
part('red_umbrella', Art().fill(limb(((0, 6), (10, -30), (24, -60), (34, -84)), 6, 5), 'wood', .8).fill('M-66,-52C-60,-118 0,-160 62,-150C108,-138 126,-104 118,-66C96,-86 80,-84 66,-74C50,-86 30,-84 16,-68C-2,-78 -20,-76 -30,-60C-42,-66 -56,-62 -66,-52Z', 'red').fill('M62,-150C108,-138 126,-104 118,-66C96,-86 80,-84 66,-74C78,-104 74,-132 62,-150Z', 'red2', 0).line('M44,-154C10,-130 -18,-100 -30,-60M44,-154C34,-120 22,-96 16,-68M44,-154C60,-126 66,-100 66,-74', .7).fill(taper(curve((-50, -86), (-10, -118), (60, -122), (112, -96)), [7] * 24), 'cream', .4).ell(44, -156, 6, 6, 'wood', .7), motion=[sway(1.6, 4.4)], gust=True)
part('buried_gate', Art().add(Art().fill('M-74,60L-66,-120H-48L-54,60ZM74,60L66,-120H48L54,60Z', 'red').fill('M-80,-96H80V-80H-80Z', 'red', .9).fill('M-108,-140C-50,-126 50,-126 108,-140L102,-116C50,-108 -50,-108 -102,-116Z', 'dark').fill('M-10,-116H10V-92H-10Z', 'dark', .7).fill('M54,60L48,-120H57L64,60ZM-54,60L-48,-120H-55L-62,60Z', 'red2', 0), 0, 0, 1, False, 11).fill('M-120,8C-96,-22 -60,-16 -40,-2C-10,-16 20,-2 40,-14C70,-30 100,-12 122,8Z', 'boot').ell(-66, -8, 22, 7, 'leaf2', .6).ell(76, -12, 20, 7, 'leaf', .6))
part('mossy_stump', Art().fill('M-76,6C-60,-4 -50,-20 -48,-56L48,-60C50,-22 62,-4 80,6Z', 'bark').fill('M22,-60L48,-60C50,-22 62,-4 80,6H30C30,-20 26,-40 22,-60Z', 'bark2', 0).ell(0, -58, 48, 12, 'cu1').line('M-30,-58a30,7 0 1,0 60,0a30,7 0 1,0 -60,0M-15,-58a15,3.6 0 1,0 30,0a15,3.6 0 1,0 -30,0M-40,-40C-38,-20 -44,-8 -52,0M-14,-44C-12,-24 -16,-10 -20,2M8,-44C8,-20 12,-10 16,0', .6).ell(-36, -62, 20, 8, 'leaf2', .7).ell(-52, -50, 12, 9, 'leaf', .7).fill(limb(((20, -62), (22, -76), (18, -88), (28, -100)), 4, 2.4), 'leaf', .6).fill('M28,-100C40,-112 52,-104 52,-96C42,-92 34,-94 28,-100ZM26,-100C14,-114 4,-106 4,-98C12,-94 20,-94 26,-100Z', 'leaf2', .7))
part('tea_tray', Art().fill('M-66,-4H66L60,6H-60Z', 'red2').add(round_(Art().stroke('M-22,-48C-22,-76 22,-76 22,-48', 'dark', 5), 0, -26, 31, 24, 'cu3', 'boot2', 'cu1').fill('M-28,-34L-52,-48L-46,-52L-24,-42Z', 'cu3', .8).ell(0, -50, 13, 4, 'cu2', .8).ell(0, -55, 4, 4, 'cu3', .6), -20, 0).fill('M24,-24H52L48,-4H28Z', 'cream').ell(38, -24, 14, 4, 'leaf', .7).ell(8, -8, 7, 5, 'pinkf', .6))
part('straw_sandals', Art().fill('M-46,4C-50,-6 -40,-12 -8,-12C16,-12 24,-4 20,4Z', 'straw').stroke('M-30,-10Q-14,-30 6,-10', 'red', 5).fill('M4,2C0,-8 10,-14 42,-16C64,-16 74,-8 70,2Z', 'straw').stroke('M20,-14Q36,-34 56,-14', 'red', 5))
def web():
    a = Art(); n = 9; R = [(116 * math.cos(t) * k, 116 * math.sin(t) * k) for t, k in zip(np.linspace(-.05, 1.62, n), (1, .9, 1.05, .92, 1, .9, 1.04, .94, 1))]; [a.stroke(f'M0,0L{x:.1f},{y:.1f}', 'cloud2', 2) for x, y in R]
    for k in (.24, .42, .6, .78, .94): [a.stroke(f'M{R[i][0]*k:.1f},{R[i][1]*k:.1f}Q{(R[i][0]+R[i+1][0])*k*.44:.1f},{(R[i][1]+R[i+1][1])*k*.44:.1f} {R[i+1][0]*k:.1f},{R[i+1][1]*k:.1f}', 'cloud2', 1.6) for i in range(n - 1)]
    [a.ell(R[i][0] * k, R[i][1] * k, 3, 3.4, 'ice1', .4) for i, k in ((1, .6), (3, .78), (4, .42), (6, .6), (7, .94), (2, .94))]; return a.ell(0, 0, .5, .5, 'cloud2', 0)
part('hang_web', web(), motion=[sway(.8, 4.9)], gust=True)
def wisteria(seed, n, L):
    r = random.Random(seed); a = Art()
    for i in range(n):
        x = (i - (n - 1) / 2) * 24; l = L * r.uniform(.6, 1); a.stroke(f'M{x},-8V{l*.4}', 'leaf', 3)
        for k in range(9): t = k / 8; y = l * (.25 + .75 * t); w = 13 * (1 - t) ** .7 + 3; [a.ell(x + s * w * .6, y + 3 * s, w * .56 + 2, 6.5, ('streak2', 'am2', 'am1')[(k + s) % 3], .5) for s in (-1, 1)]
        leaf(a, (x, -4), (x + 16, 4), (x + 22, 24), 10, 'leaf2'); leaf(a, (x, -4), (x - 14, 8), (x - 20, 22), 10, 'leaf')
    return a
for i, (n, L) in enumerate(((3, 130), (5, 190))): part(f'hang_wisteria_{i+1}', wisteria(3 + i, n, L), motion=[bend(.09, 3.9 + .7 * i, 1.6, .15)], gust=True)
part('hang_bell', rope(26, 'red', 6).fill('M-8,20H8V32H-8Z', 'gold2', .8).fill('M-30,100C-26,84 -30,42 0,30C30,42 26,84 30,100Z', 'copper').fill('M8,33C30,44 26,84 30,100H12C14,80 16,52 8,33Z', 'copper2', 0).fill('M-34,98H34V108H-34Z', 'copper').line('M-24,74H24M-22,60H22', .7).ell(0, 112, 6, 6, 'gold2', .7).stroke('M0,116V160', 'red', 6), motion=[sway(3.4, 4.2)], gust=True)
part('hang_cranes', Art().stroke('M0,-8V196', 'cream2', 2).add(Art(), 0, 0) , motion=[sway(3.6, 3.8)], gust=True)
for i, c in enumerate(('red', 'cream', 'streak2', 'teal', 'gold')): PARTS['hang_cranes']['art'].add(Art().fill('M-24,-4L0,4L26,-16L16,4L4,14L-6,12Z', c, .8).fill('M0,4L-12,-24L10,2Z', c, .8).fill('M-24,-4L-36,-14L-14,-6Z', c, .7), 0, 24 + i * 40, .92, i % 2 > 0)
part('hang_radish', Art().stroke('M-70,0Q0,14 70,0', 'straw', 4)); [PARTS['hang_radish']['art'].stroke(f'M{x},{4+6*(1-(x/70)**2)}v16', 'straw', 3).fill(f'M{x-9},{26}C{x-11},60 {x-5},84 {x},{104+(i*37)%16}C{x+5},84 {x+11},60 {x+9},26Z', 'cream', .8).fill(f'M{x-6},28L{x-14},12L{x-2},22L{x+2},8L{x+5},22L{x+14},14L{x+7},28Z', 'leaf2', .6) for i, x in enumerate((-54, -27, 0, 27, 54))]; PARTS['hang_radish'].update(motion=[sway(1.8, 3.6)], gust=True)
part('wall_amber', Art().fill(path(blob(5, 44, 34, .12)) + 'Z', 'cu3').fill(path(blob(5, 35, 26, .12)) + 'Z', 'glow_paper', .6).fill(path(blob(9, 18, 11, .12) + [-10, -8]) + 'Z', 'glow_core', 0).stroke('M4,-4L18,10M4,10L18,-4M2,3H22', 'boot2', 2).ell(11, 3, 8, 4.4, 'boot2', 0))
part('wall_roots', Art().fill(limb(((-150, -30), (-60, -60), (30, 40), (150, 6)), 24, 14), 'bark').fill(limb(((-120, 40), (-40, 40), (10, -40), (130, -56)), 15, 8), 'root').fill(limb(((-20, 4), (0, 50), (40, 70), (60, 110)), 13, 3), 'bark', .8).line('M-130,-34C-60,-56 20,30 130,8M-100,38C-30,34 20,-34 110,-52', .5).ell(-60, -44, 14, 6, 'leaf2', .6).ell(70, 18, 16, 7, 'leaf', .6))
part('wall_scroll', Art().stroke('M-30,-70L0,-92L30,-70', 'straw', 3).fill('M-40,-72H40V-62H-40ZM-40,64H40V74H-40Z', 'wood').fill('M-32,-62H32V64H-32Z', 'cream').fill('M-32,-62H32V-46H-32ZM-32,48H32V64H-32Z', 'noren', .6).ell(8, -18, 13, 13, 'red', 0).fill('M-30,30L-8,-2L2,12L10,4L30,30Z', 'sea2', .5).fill('M-8,-2L-16,10L-9,7L-4,12L2,12Z', 'foam', 0), motion=[sway(.7, 5)], gust=True)
part('maple_drift', Art()); r = random.Random(3)
for i in range(22): x = r.gauss(0, 46); PARTS['maple_drift']['art'].add(Art().fill('M0,-16L5,-7L15,-10L10,0L16,7L5,6L0,16L-5,6L-16,7L-10,0L-15,-10L-5,-7Z', ('red', 'orange', 'cu2', 'red2')[i % 4], .6), x, -8 * r.random() * (1 - min(abs(x) / 110, 1)) - 2, .85, False, r.uniform(0, 90))
part('maple_leaf', Art().fill('M0,-16L5,-7L15,-10L10,0L16,7L5,6L0,16L-5,6L-16,7L-10,0L-15,-10L-5,-7Z', 'red', .7).stroke('M0,10V24', 'red2', 2.4), motion=[bob(.35, .10, 2.6, 5.1), sway(38, 3.3), squash(2.1, x=(.35, 1))])
close('MoreCedarRoots', 'cedar_roots')

# ---- layer 2: Fire and Ice
def igloo():
    a = Art().fill('M-120,6C-124,-70 -70,-122 0,-122C70,-122 124,-70 120,6Z', 'ice1').fill('M46,-112C100,-90 124,-50 120,6H70C82,-40 74,-86 46,-112Z', 'ice3', 0)
    [a.line(path([(R * math.cos(t) * 118, 4 - math.sin(t) * h) for t in np.linspace(0, math.pi, 30)]), .6) for R, h in ((.98, 92), (.92, 62), (.99, 30))]; [a.line(f'M{x},{y}l{d},-28', .6) for x, y, d in ((-90, -34, 4), (-50, -60, 6), (0, -96, 0), (52, -62, -6), (84, -34, -5), (-20, -92, 3), (30, -92, -4), (-104, -4, 0))]
    return a.fill('M-52,6V-34C-52,-74 28,-74 28,-34V6Z', 'ice2').fill('M-36,6V-32C-36,-58 12,-58 12,-32V6Z', 'dark', .8).fill('M-26,6V-26C-26,-46 2,-46 2,-26V6Z', 'glow_paper', 0).ell(-12, -8, 9, 14, 'glow_core', 0)
part('igloo', igloo())
def hot_pool():
    a = Art().ell(0, 2, 132, 17, 'stone2').ell(0, 0, 112, 12, 'sea3', .8).ell(-16, -1, 70, 6, 'ice1', 0); r = random.Random(2)
    for i in range(13): t = i / 13 * 6.283; x, y = 122 * math.cos(t), 4 + 13 * math.sin(t); (y > -1) and a.add(Art().ell(0, 0, 17, 11, ('stone', 'stone2')[i % 2]).ell(-4, -5, 8, 4, 'foam', 0), x, y - 3, r.uniform(.8, 1.1))
    return a
part('pool_hot_spring', hot_pool()); smoke_('spring_steam'); [rider('pool_hot_spring', 'spring_steam', x, -4, scale=k, flip=x > 0) for x, k in ((-56, .8), (8, 1), (62, .7))]
def runestone():
    a = Art().fill('M-44,8C-50,-50 -44,-120 -14,-150C14,-160 42,-130 46,-70C50,-40 48,-10 46,8Z', 'stone').fill('M14,-150C40,-134 50,-70 46,8H22C30,-50 30,-110 14,-150Z', 'stone2', 0).stroke('M-24,-16C-34,-80 -20,-120 -4,-128C14,-126 24,-90 18,-60C10,-30 -10,-50 -4,-72C2,-88 12,-70 4,-58', 'red', 5)
    [a.stroke(d, 'dark', 3) for d in ('M-30,-30V-46M-30,-46L-24,-41M-31,-56V-74M-31,-68L-25,-62', 'M-20,-6V-22M-20,-16L-12,-22M-6,-6V-22M-10,-14H-2M8,-6V-22M8,-22L15,-16L8,-13')]; return a.fill('M-56,8C-44,-6 -20,-4 0,0C24,-8 44,-4 58,8Z', 'foam', .8)
part('rune_stone', runestone())
part('crossed_skis', Art().fill(taper([(-50, 6), (-6, -90), (38, -176), (52, -190)], [8, 10, 10, 4]), 'red').fill(taper([(50, 6), (6, -90), (-38, -176), (-52, -190)], [8, 10, 10, 4]), 'noren').fill('M-12,-78H12V-70H-12Z', 'gold', .6).fill('M-70,8C-50,-14 -20,-10 0,-6C24,-16 50,-12 72,8Z', 'foam', .8))
part('fish_rack', Art().fill('M-84,6L-62,-130H-52L-72,6ZM-40,6L-62,-130H-54L-28,6ZM84,6L62,-130H52L72,6ZM40,6L62,-130H54L28,6Z', 'wood', .8).fill('M-96,-126H96V-116H-96Z', 'wood')); [rider('fish_rack', 'dried_fish', x, -118, scale=k, phase=x % 1) for x, k in ((-40.1, 1), (-14.4, .9), (13.7, 1.05), (39.2, .92))]
part('dried_fish', Art().stroke('M0,-4V10', 'straw', 3).fill('M0,8C14,18 14,44 3,62L12,78H-12L-3,62C-14,44 -14,18 0,8Z', 'ag2', .8).fill('M3,12C14,22 14,44 3,62C8,44 8,26 3,12Z', 'ag3', 0).ell(-3, 20, 2.4, 2.4, 'dark', 0).line('M-6,34q6,5 12,0M-6,44q6,5 12,0', .5), motion=[sway(6, 2.8)], gust=True)
def anemo(): return Art().fill('M-4,6L-3,-190H3L4,6Z', 'steel').fill('M-40,6L-2,-90L40,6H34L-2,-76L-34,6Z', 'steel', .7).fill('M-34,-60H34V-20H-34Z', 'cream').fill('M-34,-60H34V-52H-34Z', 'red', .5).line('M-24,-44h20M-24,-36h28M-24,-28h16', .6).ell(20, -36, 8, 8, 'ice1', .7).stroke('M20,-36L24,-41', 'dark', 2)
part('weather_mast', anemo()); part('weather_cups', Art().stroke('M-32,0H32', 'dark', 4).ell(0, 0, 6, 6, 'steel', .7).fill('M-44,-8a12,10 0 0,1 0,16ZM44,-8a12,10 0 0,0 0,16Z', 'red', .8), motion=[squash(.8, x=(-1, 1))], gust=True); part('weather_vane', Art().fill('M-38,-3H30V3H-38ZM30,-10L50,0L30,10ZM-38,-12L-54,-14V14L-38,12Z', 'gold', .8), motion=[squash(11, x=(-1, 1))]); rider('weather_mast', 'weather_vane', 0, -160); rider('weather_mast', 'weather_cups', 0, -194)
def ice_arch():
    a = Art().fill('M-150,8C-160,-70 -120,-170 -20,-190C80,-196 150,-120 150,8H88C92,-70 60,-122 0,-122C-60,-122 -92,-70 -84,8Z', 'ice2').fill('M-150,8C-160,-70 -120,-170 -20,-190C10,-192 20,-190 34,-186C-50,-172 -120,-110 -118,8Z', 'ice1', 0).fill('M118,8C124,-70 90,-150 40,-170C100,-150 150,-90 150,8Z', 'ice3', 0)
    return a.line('M-126,-60L-104,-76L-108,-104M60,-140L78,-124L74,-104M112,-70L128,-56M-40,-172L-30,-150', .7).fill('M-46,-184C-30,-204 40,-206 70,-176C50,-184 40,-172 24,-180C8,-172 -8,-186 -24,-178C-34,-174 -40,-178 -46,-184Z', 'foam', .8)
part('ice_arch', ice_arch())
part('ice_flowers', Art()); [PARTS['ice_flowers']['art'].stroke(f'M{x},6Q{x*.8},{-h*.5} {x+b},{-h}', 'ice3', 4) for x, h, b in ((-34, 40, -6), (34, 48, 6), (-12, 66, -3), (14, 84, 4))]
for x, h, b in ((-34, 40, -6), (34, 48, 6), (-12, 66, -3), (14, 84, 4)): [PARTS['ice_flowers']['art'].add(Art().fill('M0,0C-8,-10 -6,-24 0,-30C6,-24 8,-10 0,0Z', 'glow_teal' if h > 60 else 'ice1', .6), x + b, -h, .72, False, g) for g in (-100, 100, -64, 64, -30, 30, 0)]
PARTS['ice_flowers'].update(motion=[bend(.03, 3.9, 1.6)], gust=True)
a = Art(); [a.poly([(x - w, 6), (x - w * .9 + g, -h * .72), (x + g * 1.5, -h), (x + w * .9 + g, -h * .66), (x + w, 6)], c1).poly([(x - w, 6), (x - w * .9 + g, -h * .72), (x + g * 1.5, -h), (x + g * .4 - 2, 6)], c2, 0).line(f'M{x+g*1.5},{-h}L{x+g*.4-2},5', .5) for x, w, h, g, c1, c2 in ((-50, 16, 60, -16, 'basalt3', 'basalt1'), (50, 15, 70, 18, 'basalt3', 'basalt2'), (-22, 18, 104, -8, 'dark', 'basalt2'), (26, 18, 92, 8, 'basalt3', 'basalt1'), (2, 20, 132, 1, 'dark', 'basalt2'))]; part('obsidian', a)
part('sulphur_mound', Art().fill('M-86,8C-70,-10 -56,-14 -44,-34C-34,-54 -20,-60 -12,-60H14C22,-60 34,-50 46,-30C56,-14 72,-10 88,8Z', 'basalt1').fill('M-44,-34C-34,-54 -20,-60 -12,-60H14C22,-60 34,-50 46,-30C36,-34 30,-22 20,-30C12,-16 -2,-20 -10,-30C-20,-18 -32,-22 -44,-34Z', 'gold1', .8).ell(1, -58, 14, 5, 'dark', .7).ell(-52, -4, 9, 5, 'gold', .5).ell(56, -4, 11, 5, 'gold1', .5)); smoke_('sulphur_smoke', 'gold1', 130); rider('sulphur_mound', 'sulphur_smoke', 1, -58)
a = barrel(barrel(barrel(Art(), -36, 6, 66, 82), 36, 6, 66, 82), 0, -76, 66, 82); [a.fill(f'M{x-36},{y}C{x-34},{y-20} {x+34},{y-22} {x+36},{y}C{x+26},{y+8} {x+18},{y-2} {x+6},{y+4}C{x-6},{y+10} {x-20},{y-2} {x-36},{y}Z', 'foam', .8) for x, y in ((0, -156),)]; part('snowy_barrels', a.fill('M-84,8C-60,-6 -30,2 0,-2C30,4 60,-8 84,8Z', 'foam', .8))
part('snow_lantern', Art().ell(-34, -10, 18, 17, 'foam').ell(0, -8, 19, 17, 'foam').ell(34, -10, 18, 17, 'foam').fill('M-20,-24C-16,-46 16,-46 20,-24Z', 'glow_paper', .7).ell(0, -28, 10, 9, 'glow_core', 0).ell(-19, -36, 16, 15, 'foam').ell(19, -36, 16, 15, 'foam').ell(0, -60, 17, 15, 'foam').fill('M4,-73C22,-70 20,-48 4,-46C12,-54 12,-66 4,-73Z', 'foam2', 0).ell(-36, 2, 12, 4, 'foam2', 0))
part('ice_window', Art().ell(0, 0, 74, 62, 'ice1').ell(0, 0, 62, 51, 'ice4', .8).fill('M-46,-10C-20,-34 10,-34 34,-8C44,-14 50,-18 56,-18C52,-6 52,4 56,18C48,16 42,12 34,8C10,26 -24,22 -46,-10Z', 'ice3', .6).ell(-26, -10, 4, 4, 'cream', .4).ell(-26, -10, 1.8, 1.8, 'dark', 0).line('M-4,-24C0,-12 0,0 -4,14M8,-20C12,-10 12,0 8,12M-52,20L-20,40M20,-46L50,-26M40,34L20,20', .7).fill('M-50,-26C-40,-44 -20,-50 -8,-49L-34,-18Z', 'ice2', 0)); PARTS['wall_ice_fish'] = PARTS.pop('ice_window')
part('wall_ice_map', Art().poly([(-70, -46), (66, -54), (74, 44), (-62, 52)], 'trim').line('M-50,-24C-30,-38 -10,-14 6,-24C22,-34 40,-20 54,-28M-44,34C-20,20 0,40 30,26', .6).fill('M-20,-8C-6,-20 18,-14 22,0C20,16 -6,20 -18,10Z', 'ice2', .6).stroke('M-46,8L-34,2L-28,12L-10,4', 'red', 3).stroke('M36,6l12,12M48,6l-12,12', 'red', 4).ell(-64, -40, 4, 4, 'red', .5).ell(62, -48, 4, 4, 'red', .5), motion=[sway(.5, 4)])
for i, L in enumerate((90, 150)):
    a = Art()
    for k, (x, l) in enumerate(((-34, L * .7), (-17, L), (0, L * .8), (17, L * .94), (34, L * .62))): a.stroke(f'M{x},-6V{l*.4}', 'ice3', 2).fill(f'M{x-6},{l*.4}H{x+6}L{x+4},{l}L{x},{l+10}L{x-4},{l}Z', ('ice1', 'ice2')[k % 2], .8)
    part(f'hang_ice_chimes_{i+1}', a, motion=[sway(3.2, 2.6 + i)], gust=True)
part('hang_ice_curtain', Art()); r = random.Random(8); [PARTS['hang_ice_curtain']['art'].fill(f'M{x-15},-10C{x-17},{L*.5} {x-7},{L*.8} {x},{L}C{x+7},{L*.8} {x+17},{L*.5} {x+15},-10Z', 'ice2', .8).fill(f'M{x-11},-8C{x-13},{L*.5} {x-6},{L*.7} {x-1},{L*.9}C{x-3},{L*.5} {x-3},{L*.2} {x-3},-8Z', 'ice1', 0) for x, L in ((x, r.uniform(70, 230)) for x in range(-110, 111, 22))]
part('hang_snowboard_flag', Art().stroke('M-120,0Q0,26 120,0', 'dark', 3)); [PARTS['hang_snowboard_flag']['art'].fill(f'M{x-15},{y}H{x+15}L{x},{y+34}Z', c, .8) for x, y, c in ((-90, 5, 'red'), (-54, 9, 'cream'), (-18, 12, 'gold'), (18, 12, 'teal'), (54, 9, 'red'), (90, 5, 'cream'))]; PARTS['hang_pennants'] = PARTS.pop('hang_snowboard_flag'); PARTS['hang_pennants'].update(motion=[bend(.05, 2.4, 1.2, .3)], gust=True)
part('ember_plant', Art().fill('M-26,6C-30,-8 -14,-18 0,-18C16,-18 30,-8 26,6Z', 'crust2')); [PARTS['ember_plant']['art'].fill(limb(((x * .3, -8), (x * .4, -h * .5), (x, -h * .6), (x, -h)), 5, 2.6), 'crust', .7).ell(x, -h - 5, 7, 9, 'glow_lava', .6).ell(x, -h - 3, 3.4, 5, 'glow_hot', 0) for x, h in ((-40, 44), (-16, 74), (12, 92), (36, 56))]; PARTS['ember_plant'].update(motion=[bend(.04, 3.4, 1.6)], gust=True)
part('spark', Art().ell(0, 0, 4, 4, 'glow_lava', 0).ell(0, 0, 2, 2, 'glow_hot', 0), motion=[bob(.4, .5, 4.1, 5.7), bob(.1, .1, 1.1, .9)])
close('MoreFireAndIce', 'fire_and_ice')

# ---- layer 3: Rose City
def fountain():
    a = Art().fill('M-104,6V-34H104V6Z', 'cream').fill('M50,6V-34H104V6Z', 'cream2', 0); [a.add(Art().poly([(0, -13), (4, -4), (13, 0), (4, 4), (0, 13), (-4, 4), (-13, 0), (-4, -4)], ('teal', 'teal2')[i % 2], .6), -88 + i * 25, -14) for i in range(8)]
    return a.fill('M-114,-34H114V-44H-114Z', 'sand1').fill('M-10,-44L-6,-96H6L10,-44Z', 'cream').fill('M-54,-100C-48,-80 -20,-76 0,-76C20,-76 48,-80 54,-100Z', 'sand1').ell(0, -100, 54, 7, 'teal', .8).fill('M-6,-100C-8,-116 -10,-122 0,-134C10,-122 8,-116 6,-100Z', 'cream')
part('tile_fountain', fountain()); part('fountain_water', Art().stroke('M-2,-4C-16,-30 -44,-26 -52,34M2,-4C16,-30 44,-26 52,34M-1,-6C-8,-24 -22,-20 -26,28M1,-6C8,-24 22,-20 26,28', 'sea3', 5).stroke('M-2,-6C-14,-26 -40,-20 -48,34M2,-6C14,-26 40,-20 48,34', 'foam', 2).ell(0, -10, 7, 9, 'foam', .5), motion=[squash(.7, x=(.97, 1.03), y=(.94, 1.05))]); rider('tile_fountain', 'fountain_water', 0, -128)
def sacks():
    """Three market sacks with their tops rolled down, and spice heaped above the rim."""
    r = random.Random(3); a = Art()
    for x, c, d, e in ((-58, 'dry1', 'gold', 'gold1'), (58, 'dry1', 'cu2', 'cu1'), (0, 'dry', 'red', 'orange')):
        a.fill(f'M{x-27},-56C{x-18},-72 {x-8},-88 {x+1},-93C{x+10},-86 {x+19},-72 {x+27},-56Z', d).fill(f'M{x-20},-58C{x-12},-72 {x-6},-84 {x},-89C{x+2},-78 {x-2},-68 {x-6},-58Z', e, 0); [a.ell(x + r.uniform(-14, 16), r.uniform(-74, -60), 1.5, 1.5, e, 0) for _ in range(9)]
        a.fill(f'M{x-29},6C{x-39},-12 {x-36},-40 {x-27},-52H{x+27}C{x+36},-40 {x+39},-12 {x+29},6C{x+10},9 {x-10},9 {x-29},6Z', c).fill(f'M{x+12},7C{x+22},-14 {x+20},-36 {x+13},-52H{x+27}C{x+36},-40 {x+39},-12 {x+29},6Z', 'dry2', 0)
        a.line(f'M{x-22},-44C{x-28},-28 {x-26},-14 {x-22},-4M{x-9},-45C{x-13},-34 {x-10},-24 {x-14},-12M{x+6},-45C{x+3},-30 {x+8},-18 {x+4},-2M{x-30},-10q8,8 16,8M{x+30},-14q-7,10 -14,10', .5); [a.line(f'M{x-19+k*7},-22l4,4M{x-15+k*7},-22l-4,4', .4) for k in range(3)]
        a.fill(f'M{x-31},-54C{x-36},-63 {x-26},-65 {x-20},-62C{x-8},-58 {x+8},-58 {x+20},-62C{x+26},-65 {x+36},-63 {x+31},-54C{x+16},-46 {x-16},-46 {x-31},-54Z', c, .9).line(f'M{x-16},-57l-2,7M{x-3},-55v6M{x+12},-56l2,6', .45)
    return a.fill(taper([(12, -80), (32, -108)], [5, 6]), 'wood', .7).fill('M-4,-74C-2,-86 10,-90 17,-84C14,-74 6,-68 -4,-74Z', 'cu3', .7)
part('spice_sacks', sacks())
part('rolled_rugs', Art()); [PARTS['rolled_rugs']['art'].fill(f'M{x-14},6V{-h}H{x+14}V6Z', c).ell(x, -h, 14, 5, 'cream', .8).ell(x, -h, 7, 2.4, c, .5).fill(f'M{x-14},{-h*.3}H{x+14}v-9H{x-14}ZM{x-14},{-h*.7}H{x+14}v-9H{x-14}Z', d, .5) for x, h, c, d in ((-46, 120, 'red', 'gold'), (-16, 150, 'teal2', 'cream'), (14, 104, 'orange', 'teal'), (43, 134, 'sash', 'gold1'))]
part('incense_burner', Art().fill('M-30,6L-20,-14H20L30,6Z', 'brass').fill('M-30,-22C-34,-50 34,-50 30,-22C20,-8 -20,-8 -30,-22Z', 'brass').fill('M8,-43C36,-40 34,-10 4,-12C18,-20 18,-36 8,-43Z', 'brass2', 0).fill('M-26,-42C-20,-72 20,-72 26,-42Z', 'brass1').line('M-14,-48l6,-12M0,-46v-16M14,-48l-6,-12', .8).ell(0, -68, 5, 6, 'brass', .7).ell(0, -44, 26, 4, 'glow_lava', .5)); smoke_('incense_smoke', 'cream', 160); rider('incense_burner', 'incense_smoke', 0, -70)
def cactus():
    a = Art()
    for p, w in ((((-6, 6), (-10, -50), (-6, -100), (-8, -148)), 40), (((-12, -56), (-60, -56), (-62, -70), (-60, -112)), 24), (((4, -78), (46, -76), (48, -90), (46, -126)), 22)): c = curve(*p); a.fill(taper(c, w * np.sin(np.linspace(.5, 2.8, 24)) ** .35), 'palm'); [a.line(path(c + [k * w, 0]), .5) for k in (-.2, .05, .28)]
    [flower(a, x, y, 12, 'pinkf2', 6) for x, y in ((-8, -154), (-60, -118), (46, -132))]; return a
part('cactus', cactus())
part('prickly_pear', Art()); [PARTS['prickly_pear']['art'].add(Art().ell(0, -28, 22, 30, 'palm2' if i % 2 else 'palm').line('M-8,-40v5M6,-44v5M-2,-26v5M9,-22v5M-10,-14v5', .8), x, y, k, False, g) for i, (x, y, k, g) in enumerate(((0, 6, 1.1, 0), (-14, -46, .9, -34), (16, -48, .95, 30), (-6, -52, .8, -4), (-46, -78, .6, -50)))]; [PARTS['prickly_pear']['art'].ell(x, y, 7, 9, 'red', .7) for x, y in ((-34, -92), (42, -92), (34, -100), (-6, -100), (-72, -100))]
def olive():
    a = Art().fill(limb(((-10, 8), (-30, -40), (20, -60), (-14, -120)), 38, 16), 'bark').fill(limb(((8, 8), (30, -30), (-6, -70), (34, -124)), 26, 10), 'bark', .9).line('M-14,0C-26,-40 10,-60 -10,-104M12,0C22,-30 0,-66 24,-108', .6); return a
part('olive_trunk', olive())
def olive_crown(seed, w):
    """Heaps of narrow leaves on short twigs, dark behind and silver where the wind turns them over."""
    r = random.Random(seed); a = Art(); heaps = [(x * w, y, q) for x, y, q in ((-.62, 0, 30), (.60, -4, 31), (-.30, -24, 33), (.26, -30, 34), (0, 0, 40))]
    for o in (1, 0): [a.poly(blob(seed * 9 + i, q * 1.12, q * .78, .12) + [x, y], 'palm3', o) for i, (x, y, q) in enumerate(heaps)]
    for x, y, q in heaps:
        for g in (.5, 2.64, 1.1, 2.04, -.4, -2.7, -.86, -2.24, -1.32, -1.78):
            u, v = math.cos(g), math.sin(g); tip = np.array([x + u * q * 1.14, y + v * q * (.84 if v < 0 else .56)]); foot = np.array([x + u * q * .2, y + q * (.34 if v < 0 else .1)])
            for k in range(5):
                p = foot + (tip - foot) * (.25 + .18 * k); d = g + (.75 if k % 2 else -.75) * (1 - k * .13); e = p + np.array([math.cos(d), math.sin(d)]) * r.uniform(13, 18); leaf(a, p, (p + e) / 2 + [0, -2], e, 6.5, ('palm', 'palm2', 'palm', 'weed3', 'cloud2')[r.randrange(5)] if k else 'palm', .4)
    for _ in range(8): x, y, q = r.choice(heaps); x += r.uniform(-q, q) * .7; y += r.uniform(-.1, .5) * q; a.ell(x, y, 4.4, 5.8, 'am3', .5).ell(x - 1.4, y - 2, 1.2, 1.6, 'cloud2', 0)
    return a
for i, w in enumerate((70, 62)): part(f'olive_crown_{i+1}', olive_crown(i + 2, w), motion=[sway(2.2, 4.1 + i), bob(.03, .015, 3.3 + i)], gust=True)
[rider('olive_trunk', n, x, y, scale=k) for n, x, y, k in (('olive_crown_1', -22, -128, 1), ('olive_crown_2', 42, -132, .95), ('olive_crown_2', 6, -160, 1.05))]
part('mint_tea_table', Art().fill('M-40,6L-30,-38H-22L-28,6ZM40,6L30,-38H22L28,6Z', 'wood', .8).fill('M-64,-46H64L56,-36H-56Z', 'brass').ell(0, -46, 64, 7, 'brass1').add(Art().fill('M-22,0C-34,-20 -22,-40 -8,-46H8C22,-40 34,-20 22,0Z', 'steel').fill('M4,-46H8C22,-40 34,-20 22,0H8C20,-16 14,-36 4,-46Z', 'ag3', 0).fill('M-10,-46C-6,-60 6,-60 10,-46Z', 'steel', .8).ell(0, -60, 4, 5, 'gold', .6).fill('M24,-16C40,-20 40,-40 52,-46L56,-40C46,-34 46,-12 26,-6Z', 'steel', .8).stroke('M-24,-34C-46,-40 -44,-6 -24,-8', 'ag3', 5), -14, -44, .92)); [PARTS['mint_tea_table']['art'].fill(f'M{x-8},-66H{x+8}L{x+6},-44H{x-6}Z', 'glass1' if x < 45 else 'glass3', .8).fill(f'M{x-6},-64H{x+6}l-1,6h-10Z', 'leaf2', 0) for x in (34, 51)]
part('wise_bust', Art().fill('M-30,6V-12H30V6Z', 'marb3').fill('M-18,-12V-26H18V-12Z', 'marb2').fill('M-44,-26C-46,-52 -24,-60 -14,-64V-78H14V-64C24,-60 46,-52 44,-26Z', 'marb1').fill('M10,-64C24,-60 46,-52 44,-26H20C26,-44 20,-56 10,-64Z', 'marb2', 0).fill('M-26,-104C-28,-136 28,-140 28,-106C28,-94 22,-74 2,-68C-16,-72 -24,-86 -26,-104Z', 'marb1').fill('M-26,-88C-18,-80 -8,-86 0,-84C8,-86 18,-82 25,-92C26,-70 14,-54 0,-50C-16,-54 -26,-70 -26,-88Z', 'marb2', .8).line('M-14,-78v14M-4,-76v20M6,-76v18M15,-80v14', .6).fill('M-29,-108C-34,-140 -10,-146 0,-146C18,-146 34,-136 29,-108C22,-122 10,-126 0,-124C-12,-126 -22,-122 -29,-108Z', 'marb2', .8).line('M-18,-132q4,8 -2,14M-4,-136v11M10,-136q-2,8 4,14', .6).stroke('M-15,-106Q-9,-110 -4,-106M6,-106Q12,-110 17,-106', 'dark', 2.6).fill('M0,-106L-5,-92H5Z', 'marb2', .6))
def stele(): 
    a = Art().fill('M-54,8V-120C-54,-172 54,-172 54,-120V8Z', 'sand2').fill('M-44,2V-118C-44,-158 44,-158 44,-118V2Z', 'sand1', .8).fill('M-30,-124C-16,-140 16,-140 30,-124C16,-110 -16,-110 -30,-124Z', 'cream', .7).ell(0, -125, 9, 9, 'teal', .5).stroke('M-6,-112C-10,-98 -20,-98 -22,-106M10,-114L14,-94', 'teal2', 4)
    G = ('M-6,6V-6M-6,-6q6,-8 12,0M6,-6V6', 'M-8,4H8M-5,4V-6H5V4', 'M-8,0q4,-7 8,0t8,0', 'M0,8V-2M-6,-2H6M0,-2a4,5 0 1,1 .1,0', 'M-8,5L0,-7L8,5Z', 'M-7,-5H7M-7,0H7M-7,5H7', 'M-6,6C-8,-4 2,-8 6,-2L2,0V6'); 
    for j in range(4): [a.items.append(('stroke', G[(i * 3 + j * 2) % 7], 'red2' if (i + j) % 3 else 'teal2', 2.8, f'translate({-30+i*20} {-80+j*22})')) for i in range(4)]
    return a.line('M-40,-94H40M-40,-68H40M-40,-46H40M-40,-24H40', .5)
part('stele', stele())
part('falcon_statue', Art().fill('M-40,6V-14H40V6Z', 'sand2').fill('M-22,-14L-16,-46H-4V-14ZM4,-14V-46H16L22,-14Z', 'basalt2', .8).fill('M-24,-40C-34,-80 -26,-112 -8,-128C-10,-150 26,-154 32,-136L44,-126L32,-120C34,-90 30,-60 16,-36Z', 'basalt2').fill('M-24,-40C-34,-80 -26,-112 -8,-128C-4,-100 -6,-60 -14,-20L-30,-14Z', 'basalt3', .7).line('M-22,-90L-10,-84M-24,-74L-10,-68M-24,-58L-12,-52', .7).ell(20, -136, 5, 4, 'gold', .6).ell(20, -136, 2, 2, 'dark', 0).stroke('M20,-131Q22,-122 14,-118', 'gold', 3).fill('M4,-148L6,-178H30L26,-150C18,-156 12,-156 4,-148Z', 'red', .8).fill('M0,-148L2,-160H28L26,-148C18,-154 8,-154 0,-148Z', 'gold', .7))
a = Art(); [a.fill(taper([(0, -62), (58 * math.cos(t), -62 + 58 * math.sin(t))], [11, 8]), 'wood', .8) for t in np.linspace(0, 6.283, 9)[:-1] + .3]
part('chariot_wheel', a.fill(ring(0, -62, 66, 52), 'wood').ell(0, -62, 13, 13, 'gold').ell(0, -62, 5, 5, 'dark', 0).fill('M-70,8C-50,-10 -20,-8 0,-4C26,-14 54,-10 74,8Z', 'sand1', .8))
part('oil_lamp', Art().fill('M-30,6L-18,-6H14L26,6Z', 'brass2').fill('M-52,-30C-40,-6 20,0 46,-26C60,-38 70,-40 84,-38C70,-24 50,2 0,-4C-30,-6 -46,-16 -52,-30Z', 'brass').fill('M-40,-30C-20,-46 20,-46 36,-26C10,-20 -20,-20 -40,-30Z', 'brass1', .8).ell(-4, -44, 6, 6, 'brass', .7).stroke('M-48,-26C-84,-40 -78,2 -44,-10', 'brass', 6)); part('oil_flame', Art().fill('M0,0C-12,-8 -8,-22 2,-36C8,-24 14,-10 0,0Z', 'glow_lava', .5).fill('M0,-2C-6,-8 -3,-16 2,-24C5,-15 7,-8 0,-2Z', 'glow_hot', 0), motion=[squash(.9, x=(.9, 1.1), y=(.88, 1.1)), sway(5, 1.7)]); rider('oil_lamp', 'oil_flame', 82, -38)
part('date_basket', Art().fill('M-50,-46H50L38,6H-38Z', 'dry').fill('M16,-46H50L38,6H12Z', 'dry2', 0).line('M-48,-34H48M-45,-20H45M-41,-7H41', .7).fill('M-48,-46C-36,-74 36,-74 48,-46Z', 'cu3', .8)); [PARTS['date_basket']['art'].ell(x, y, 8, 11, ('cu2', 'cu3', 'boot')[i % 3], .6) for i, (x, y) in enumerate(((-32, -52), (-16, -58), (0, -62), (16, -58), (32, -52), (-24, -46), (-8, -50), (8, -50), (24, -46)))]; PARTS['date_basket']['art'].fill('M-54,-48H54V-40H-54Z', 'dry1', .8)
part('hang_star_string', Art().stroke('M-150,0Q0,60 150,0', 'dark', 3)); [PARTS['hang_star_string']['art'].stroke(f'M{x},{30*(1-(x/150)**2)}v14', 'dark', 2).add(Art().poly([(R * math.cos(t), R * math.sin(t)) for t, R in zip(np.linspace(-1.57, 4.71, 17)[:-1], (20, 10) * 8)], c, .8).ell(0, 0, 6, 6, 'glow_core', 0), x, 62 + 0 - 30 * (x / 150) ** 2 , 1) for x, c in ((-104, 'glow_glass'), (-52, 'glow_teal'), (0, 'glow_rose'), (52, 'glow_glass'), (104, 'glow_blue'))]; PARTS['hang_star_string'].update(motion=[sway(1.2, 4.3)], gust=True)
part('hang_dyed_wool', Art().fill('M-110,-4H110V4H-110Z', 'wood')); [PARTS['hang_dyed_wool']['art'].fill(f'M{x-13},0C{x-17},40 {x-15},{L-14} {x},{L}C{x+15},{L-14} {x+17},40 {x+13},0Z', c, .8).line(f'M{x-5},8C{x-8},40 {x-6},{L-30} {x-2},{L-12}M{x+5},8C{x+8},40 {x+6},{L-30} {x+3},{L-12}', .5) for x, L, c in ((-88, 110, 'red'), (-53, 132, 'gold'), (-18, 104, 'teal'), (17, 140, 'streak'), (52, 116, 'orange'), (87, 128, 'sash'))]; PARTS['hang_dyed_wool'].update(motion=[bend(.05, 3.3, 1.5, .1)], gust=True)
part('hang_mint', Art()); [leaf(PARTS['hang_mint']['art'].stroke(f'M0,-8V20', 'straw', 4), (x * .3, 14 + 0), (x, 60), (x * 1.5, 104 - abs(x)), 13, c) for x, c in ((-26, 'palm3'), (26, 'palm3'), (-14, 'palm'), (14, 'palm2'), (0, 'palm'))]; PARTS['hang_mint']['art'].fill('M-9,14H9V26H-9Z', 'red', .7); PARTS['hang_mint'].update(motion=[sway(4, 3.1)], gust=True)
part('wall_niche', Art().fill('M-46,56V-20C-46,-60 -20,-62 0,-84C20,-62 46,-60 46,-20V56Z', 'sand1').fill('M-34,46V-18C-34,-48 -14,-50 0,-66C14,-50 34,-48 34,-18V46Z', 'dark', .8).fill('M-34,46V20H34V46Z', 'teal2', .6).fill('M-10,24C-16,10 -12,0 -6,-6H6C12,0 16,10 10,24Z', 'cream', .8).stroke('M-6,8q6,6 12,0', 'teal', 3).ell(0, -6, 6, 2.4, 'dark', .5).ell(-22, 18, 5, 7, 'glow_glass', .5).ell(22, 18, 5, 7, 'glow_glass', .5))
part('wall_mask', Art().fill('M-40,-34C-70,-60 -64,-100 -46,-112C-44,-80 -30,-64 -18,-52ZM40,-34C70,-60 64,-100 46,-112C44,-80 30,-64 18,-52Z', 'teal', .8).fill('M-24,-48C-36,-90 -18,-118 0,-126C18,-118 36,-90 24,-48Z', 'streak', .8).line('M0,-120V-54M-50,-104L-26,-50M50,-104L26,-50', .6).fill('M-40,-40C-30,-60 30,-60 40,-40C46,0 24,50 0,58C-24,50 -46,0 -40,-40Z', 'marb1').fill('M10,-54C36,-54 44,-30 38,0C32,30 14,52 0,58C16,30 24,-20 10,-54Z', 'marb2', 0).fill('M-28,-20C-18,-32 -8,-24 -6,-14C-14,-8 -24,-10 -28,-20ZM28,-20C18,-32 8,-24 6,-14C14,-8 24,-10 28,-20Z', 'dark', .7).fill('M-20,16C-8,24 8,24 20,16C14,40 -14,40 -20,16Z', 'dark', .7).stroke('M-34,-36Q-20,-46 -6,-34M34,-36Q20,-46 6,-34', 'cu3', 4).fill('M0,-16L-7,6H7Z', 'marb2', .6))
close('MoreRoseCity', 'rose_city')
# ---- layer 4: Red Earth
def truck():
    a = Art().fill('M-150,-34L-146,-78H-30L-20,-124C-18,-130 40,-130 46,-122L74,-80C110,-78 136,-70 140,-34Z', 'rust').fill('M46,-122L74,-80C110,-78 136,-70 140,-34H96C100,-60 80,-70 60,-76L30,-126C38,-126 44,-124 46,-122Z', 'cu3', 0).fill('M-6,-114H34L56,-80H-14Z', 'ice2', .8).fill('M-150,-84H-30V-72H-150Z', 'rust', .8).fill('M-152,-36H146V-24H-152Z', 'iron2', .8).ell(132, -58, 7, 8, 'glow_core', .7)
    a.line('M-24,-80V-38M66,-76L70,-38M-120,-68V-40M-90,-68V-40M-60,-68V-40M54,-62h9', .6).fill('M-140,-84C-128,-104 -100,-108 -86,-94C-74,-110 -50,-106 -40,-84Z', 'red_e1', .8)
    [a.ell(x, -18, 27, 27, 'dark').ell(x, -18, 15, 15, 'iron1', .7).ell(x, -18, 5, 5, 'iron2', .5) for x in (-96, 92)]; return a.fill('M-160,8C-130,-10 -100,2 -70,-4C-30,-10 30,2 70,-6C110,-12 140,-2 164,8Z', 'red_e', .8)
part('old_truck', truck())
def tank(): 
    a = Art().fill('M-66,-46L-60,6H-50L-54,-46ZM66,-46L60,6H50L54,-46ZM-6,-46H6V6H-6Z', 'wood', .8).fill('M-78,-54H78V-44H-78Z', 'wood').fill('M-66,-54V-150H66V-54Z', 'iron1').fill('M30,-54V-150H66V-54Z', 'iron2', 0).fill('M-74,-150L0,-176L74,-150Z', 'iron2'); [a.line(f'M-66,{y}H66', .5) for y in range(-138, -56, 14)]; a.fill('M-40,-54C-44,-80 -36,-110 -40,-120H-28C-26,-100 -34,-80 -28,-54Z', 'rust', 0); return a.stroke('M50,-64H72V-34', 'iron2', 6)
part('water_tank', tank()); part('tank_drip', Art().fill('M0,-8C6,0 7,8 0,10C-7,8 -6,0 0,-8Z', 'sea3', .6), (0, -10), motion=[squash(1.9, x=(.2, 1), y=(.1, 1.2))]); rider('water_tank', 'tank_drip', 72, -30)
def billabong():
    a = Art().ell(0, 2, 150, 17, 'red_e1').ell(0, 1, 136, 13, 'teal2', .8).ell(-24, -1, 80, 6, 'teal', 0); [a.ell(x, y, 24 * k, 6 * k, 'leaf2', .7).fill(f'M{x},{y}L{x+24*k},{y-3}L{x+22*k},{y+3}Z', 'teal2', 0) for x, y, k in ((-80, 2, 1), (-30, 6, .8), (50, 0, 1.1), (96, 5, .8))]
    for x, y in ((-74, -2), (56, -5)): [a.add(Art().fill('M0,0C-9,-8 -7,-22 0,-30C7,-22 9,-8 0,0Z', 'pinkf' if g % 60 else 'white', .6), x, y, .9, False, g) for g in (-80, 80, -45, 45, -15, 15)]; a.ell(x, y - 6, 5, 4, 'gold1', .4)
    return a
part('pool_lilies', billabong())
def spinifex(): r = random.Random(4); a = Art(); [a.fill(taper(curve((x * .2, 4), (x * .5, -h * .6), (x * .9, -h * .9), (x * 1.25, -h * .8)), np.linspace(6, 1, 24)), c, .6) for x, h, c in sorted(((r.uniform(-60, 60), r.uniform(40, 76), r.choice(('dry', 'dry1', 'weed3'))) for _ in range(26)), key=lambda q: -q[1])]; return a
part('spinifex', spinifex(), motion=[bend(.03, 2.6, 1.6)], gust=True)
def rocks(seed):
    """Limestone that rain has cut into blades: fluted from top to bottom, with smaller blades up their sides."""
    r = random.Random(seed); a = Art(); n = 40; t = np.linspace(0, 1, n)
    for x, h, w in ((-62, 176, 24), (0, 214, 28), (60, 188, 25), (-92, 104, 19), (-30, 134, 23), (31, 126, 22), (92, 112, 20), (-60, 72, 20), (4, 82, 24), (66, 66, 22)):
        lean = r.uniform(-9, 9); mid = x + lean * t ** 1.5; y = 8 - (h + 8) * t; q = [w * (1 - t) ** .72 for _ in range(2)]
        for e in q:
            for k in (r.uniform(.22, .40), r.uniform(.48, .68)): e += w * .34 * np.where((t < k) & (t > k - .16), (t - k + .16) / .16, 0) * (1 - k * .5)
        L = np.stack([mid - q[0], y], 1); R = np.stack([mid + q[1], y], 1); at = lambda k: np.stack([mid + np.where(np.full(n, k) < 0, q[0], q[1]) * k, y], 1)
        a.poly(np.concatenate([L, R[::-1]]), 'ele').poly(np.concatenate([at(-.90)[1:-3], at(-.52 + .1 * r.random())[1:-3][::-1]]), 'ele1', 0).poly(np.concatenate([at(-.18)[2:-6], at(.10)[2:-6][::-1]]), 'ele1', 0).poly(np.concatenate([at(.46)[1:-3], at(.94)[1:-3][::-1]]), 'ele2', 0)
        for k in (-.36, .14, .5): i, j = r.randrange(1, 9), r.randrange(20, 32); a.line(path(at(k)[i:j:3]), .5)
    return a
part('stone_forest', rocks(6))
def jeep():
    a = Art().fill('M-130,-30L-128,-72H-46L-30,-74H60L68,-68H126L134,-30Z', 'weed').fill('M60,-74L68,-68H126L134,-30H80C84,-50 76,-62 60,-74Z', 'weed2', 0).stroke('M-122,-72V-134H20L52,-74M-46,-72V-134M20,-134L6,-74', 'dark', 6).fill('M-136,-142C-80,-150 -20,-150 32,-142V-132H-136Z', 'dry').fill('M20,-130L48,-76H8Z', 'ice2', .6).fill('M-134,-36H140V-24H-134Z', 'dark', .8).ell(124, -54, 7, 8, 'glow_core', .7).line('M-46,-70V-38M6,-70V-38M88,-62h26M88,-54h26M88,-46h26', .6)
    a.ell(-132, -58, 9, 24, 'dark', .8); [a.ell(x, -20, 28, 28, 'dark').ell(x, -20, 14, 14, 'dry', .7).ell(x, -20, 5, 5, 'dry2', .5) for x in (-84, 88)]; return a
part('safari_car', jeep())
part('safari_tent', Art().fill('M-140,6L-120,-96H120L140,6Z', 'dry1').fill('M60,-96H120L140,6H80Z', 'dry', 0).fill('M-136,-88L-84,-150H84L136,-88L120,-94H-120Z', 'dry').fill('M84,-150L136,-88L120,-94H70Z', 'dry2', 0).fill('M-40,6L-34,-94H34L40,6Z', 'dark', .8).fill('M-28,6V-70H28V6Z', 'glow_paper', 0).ell(0, -48, 11, 13, 'glow_core', 0).fill('M-40,6L-34,-94H0C-6,-50 -22,-20 -40,6ZM40,6L34,-94H0C6,-50 22,-20 40,6Z', 'cream', .8).line('M-120,-90L-164,8M120,-90L164,8', .8))
a = Art()
for x, y, k, c in ((-40, 6, 1, 'red'), (42, 6, .86, 'teal2'), (0, -62, .7, 'orange')): b = round_(Art(), 0, -38, 42, 38, 'dry', 'dry2').fill('M-22,-70H22L18,-60H-18Z', 'dry2', .7); [b.poly([(q, -44), (q + 8, -32), (q, -20), (q - 8, -32)], c, .5) for q in (-28, -10, 8, 26)]; b.fill(taper([(t * 38, -52 + 3 * (1 - t * t)) for t in np.linspace(-1, 1, 20)], [5] * 20), c, 0); a.add(b, x, y, k)
part('woven_baskets', a)
part('ostrich_nest', Art().fill('M-84,8C-80,-14 -40,-20 0,-20C40,-20 80,-14 84,8Z', 'dry2').ell(-34, -28, 22, 27, 'cream').ell(32, -28, 22, 27, 'cream').ell(-2, -34, 24, 30, 'cream').fill('M8,-62C26,-54 28,-16 4,-5C14,-20 16,-46 8,-62Z', 'cream2', 0).line('M-14,-46l3,3M-6,-30l3,2M-40,-36l3,2M26,-40l3,3', 1).fill('M-84,8C-70,-10 -40,-4 -20,-8C10,-2 50,-12 84,8Z', 'dry', .8))
part('camp_fire', Art().fill('M-52,4L30,-22L36,-12L-44,14ZM52,4L-30,-22L-36,-12L44,14Z', 'bark', .9).ell(-60, 4, 14, 9, 'stone').ell(60, 4, 14, 9, 'stone2').ell(-34, 10, 13, 7, 'stone2').ell(34, 10, 13, 7, 'stone').ell(0, 12, 14, 7, 'stone'), (0, 8))
part('camp_flame', Art().fill('M-28,0C-44,-30 -22,-44 -20,-70C-8,-60 -4,-50 0,-94C20,-72 16,-56 24,-50C28,-56 28,-62 26,-68C42,-44 40,-16 26,0Z', 'glow_lava', .8).fill('M-16,0C-24,-20 -10,-32 -4,-52C6,-40 18,-22 14,0Z', 'glow_hot', 0), motion=[squash(.8, x=(.94, 1.06), y=(.9, 1.08)), sway(3.5, 1.5)]); smoke_('camp_smoke', 'steam', 200); rider('camp_fire', 'camp_smoke', 0, -70, back=True); rider('camp_fire', 'camp_flame', 0, -8)
part('billy_can', Art().stroke('M-54,6L-40,-120M54,6L40,-120M-44,-114H44', 'wood', 7).stroke('M0,-114V-84M-20,-58Q0,-96 20,-58', 'dark', 3).fill('M-24,-58H24L20,-18H-20Z', 'iron2').fill('M8,-58H24L20,-18H6Z', 'ele2', 0).ell(0, -58, 24, 5, 'iron1'))
part('termite_tower', Art().fill('M-52,8C-46,-40 -44,-90 -34,-120C-30,-150 -20,-150 -18,-130C-14,-170 -4,-210 4,-210C14,-206 12,-160 18,-140C24,-160 32,-150 34,-126C44,-90 46,-40 54,8Z', 'red_e').fill('M4,-210C14,-206 12,-160 18,-140C24,-160 32,-150 34,-126C44,-90 46,-40 54,8H22C24,-60 14,-150 4,-210Z', 'red_e2', 0).fill('M-44,2C-38,-40 -36,-90 -28,-122C-26,-90 -28,-40 -30,2Z', 'red_e1', 0).line('M-10,-150C-6,-100 -14,-50 -8,0M12,-120C10,-80 16,-30 12,0', .6)); [PARTS['termite_tower']['art'].ell(x, y, 5, 6, 'glow_opal1' if i % 2 else 'glow_opal3', .5) for i, (x, y) in enumerate(((-20, -92), (4, -128), (18, -84), (-6, -56), (28, -40), (-32, -34)))]
def ladderfern(seed):
    a = Art(); [a.fill(taper(curve((0, 6), (0, -60), (4, -110), (0, -150)), np.linspace(16, 11, 24)), 'bark')]; [a.line(f'M{-7+i%2},{-i*13-6}q7,5 14,0', .6) for i in range(11)]
    for g in (-1.5, -1.0, -.45, .45, 1.0, 1.5):
        c = curve((0, -150), (30 * g, -200 + 18 * abs(g)), (66 * g, -190 + 16 * abs(g)), (84 * g, -130 + 10 * abs(g))); n = np.gradient(c, axis=0); n = np.stack([-n[:, 1], n[:, 0]], 1) / np.hypot(*n.T)[:, None]; w = 17 * np.sin(np.linspace(.3, 3.05, 24)); z = [1 if i % 2 else .45 for i in range(24)]; a.fill(path(np.concatenate([c + n * (w * z)[:, None], (c - n * (w * z)[:, None])[::-1]])) + 'Z', 'leaf2' if abs(g) < 1.2 else 'leaf', .6)
    return a
part('tree_fern', ladderfern(1), motion=[bend(.05, 4.4, 1.9)], gust=True)
part('hang_tyre', rope(96, 'dry1', 5).fill(ring(0, 134, 42, 22), 'dark').line('M0,0', .8), motion=[sway(6, 3.4)], gust=True)
def orchid(seed):
    a = Art()
    for i, (x, L) in enumerate(((-14, 90), (12, 130))): c = curve((0, -6), (x, 20), (x * 2.4, L * .5), (x * 1.6, L)); a.fill(taper(c, np.linspace(5, 2, 24)), 'leaf2', .5); [a.add(Art().ell(-9, -4, 9, 6, 'pearl1', .5).ell(9, -4, 9, 6, 'pearl1', .5).ell(0, -10, 6, 8, 'pearl1', .5).ell(-6, 7, 5, 8, 'pearl1', .5).ell(6, 7, 5, 8, 'pearl1', .5).ell(0, 1, 5, 5, 'pinkf2', .5).ell(0, 2, 2, 2, 'gold1', 0), *c[k], .9 - .1 * j) for j, k in enumerate((10, 16, 22))]
    [leaf(a, (0, -6), (s * 26, -14 + 0), (s * 48, 20), 14, 'leaf') for s in (-1, 1)]; return a
part('hang_orchid', orchid(1), motion=[bend(.06, 3.5, 1.5, .1)], gust=True)
part('hang_gourds', Art().fill('M-90,-6H90V4H-90Z', 'wood')); [PARTS['hang_gourds']['art'].stroke(f'M{x},2V{y}', 'dry1', 3).add(Art().fill('M-8,0C-10,18 -26,26 -26,46C-26,70 26,70 26,46C26,26 10,18 8,0Z', c).fill('M4,0H8C10,18 26,26 26,46C26,60 14,66 2,64C18,52 14,26 4,0Z', d, 0).stroke('M-22,38q6,-8 11,0t11,0t11,0t10,0', 'cream', 2.4), x, y, k) for x, y, k, c, d in ((-62, 20, .9, 'orange', 'cu3'), (0, 34, 1.05, 'dry', 'dry2'), (60, 16, .85, 'cu2', 'cu3'))]; PARTS['hang_gourds'].update(motion=[sway(1.8, 3.9)], gust=True)
part('hang_vanilla', Art()); r = random.Random(5); PARTS['hang_vanilla']['art'].fill(limb(((-10, -8), (24, 60), (-26, 120), (6, 190)), 8, 3), 'leaf2'); [leaf(PARTS['hang_vanilla']['art'], (x, y), (x + s * 20, y - 6), (x + s * 40, y + 12), 13, c) for x, y, s, c in ((2, 24, 1, 'leaf'), (4, 58, -1, 'pine2'), (-4, 94, 1, 'leaf'), (-8, 126, -1, 'pine2'), (0, 164, 1, 'leaf'))]; [PARTS['hang_vanilla']['art'].fill(limb(((x, y), (x + 3, y + 20), (x - 3, y + 40), (x, y + 58)), 5, 3), 'boot2', .6) for x, y in ((10, 40), (17, 42), (-14, 108), (-8, 110), (-20, 106))]; PARTS['hang_vanilla'].update(motion=[bend(.05, 4.2, 1.6, .1)], gust=True)
def cave_art():
    """Our own small painting: hands of three sizes round a sun, with a line of walking birds. It copies no real place."""
    a = Art().fill(path(blob(8, 128, 70, .1)) + 'Z', 'red_e1', .6)
    for x, y, k, c in ((-76, -6, 1, 'cream'), (-34, 18, .82, 'cream'), (-56, 34, .42, 'glow_sun')): b = Art().ell(0, 0, 15, 17, c, 0); [b.fill(taper([(12 * math.cos(g), 12 * math.sin(g)), (L * math.cos(g), L * math.sin(g))], [9, 7]), c, 0).ell(L * math.cos(g), L * math.sin(g), 3.6, 3.6, c, 0) for g, L in ((-2.9, 26), (-2.15, 36), (-1.7, 40), (-1.25, 37), (-.8, 31))]; a.add(b, x, y, k)
    a.ell(48, -18, 16, 16, 'cream', 0); [a.fill(taper([(48 + 23 * math.cos(t), -18 + 23 * math.sin(t)), (48 + 34 * math.cos(t), -18 + 34 * math.sin(t))], [5, 2]), 'cream', 0) for t in np.linspace(0, 6.283, 11)[:-1]]; [a.stroke(f'M{x},{34}q8,-10 18,-4l6,-14l6,2M{x+7},{32}l-3,14M{x+13},{31}l3,14', 'red_e2', 4) for x in (6, 42, 78)]; return a
part('wall_hands', cave_art())
part('wall_shells', Art()); [PARTS['wall_shells']['art'].add(Art().fill('M0,26C-34,20 -34,-22 0,-28C34,-22 34,20 0,26Z', 'bone').line('M0,24L-24,-8M0,24L-13,-22M0,24V-26M0,24L13,-22M0,24L24,-8', .7), x, y, k, False, g) for x, y, k, g in ((-50, 10, .9, -30), (4, -20, 1.1, 12), (52, 18, .8, 60), (-8, 38, .6, 170))]
part('floating_seed', Art().stroke('M0,0V18', 'dry2', 1.8).ell(0, 20, 3, 5, 'dry2', .4).stroke('M0,0L-12,-9M0,0L-5,-14M0,0L5,-14M0,0L12,-9M0,0L-14,-1M0,0L14,-1', 'cream', 1.6), motion=[drift(.16, 30), bob(.12, .34, 5.7, 3.9), sway(18, 4.1)])
close('MoreRedEarth', 'red_earth')

# ---- layer 5: Edge of the Sea
def chest():
    a = Art().fill('M-62,6V-46H62V6Z', 'wood').fill('M30,6V-46H62V6Z', 'cu3', 0).fill('M-56,-50C-60,-96 60,-96 56,-50L62,-46H-62Z', 'dark').fill('M-64,-86C-60,-122 60,-122 64,-86L56,-78C46,-100 -46,-100 -56,-78Z', 'wood')
    r = random.Random(4); [a.ell(r.uniform(-46, 46), -50 - 12 * r.random(), 9, 9, ('gold', 'gold1', 'pearl1', 'pearl2')[i % 4], .7) for i in range(18)]; a.fill('M-62,-46H62V-36H-62Z', 'gold2', .8).fill('M-44,-46h10V6h-10ZM34,-46h10V6h-10Z', 'gold2', .7).fill('M-10,-44H10V-22H-10Z', 'gold', .8).ell(0, -34, 3, 4, 'dark', 0); return a.stroke('M20,-44C26,-30 44,-26 52,-40', 'pearl1', 5).fill('M-84,8C-60,-8 -20,2 10,-2C40,-10 70,0 90,8Z', 'sand1', .8)
part('pearl_chest', chest())
part('sunken_boat', Art().add(Art().fill('M-150,-40C-90,-24 80,-24 150,-64C138,-20 110,6 70,14H-100C-126,6 -142,-14 -150,-40Z', 'wood').fill('M-142,-16C-60,0 80,-4 142,-34C130,-8 108,8 70,14H-100C-120,8 -134,-4 -142,-16Z', 'cu3', .6).fill('M-154,-46C-90,-30 80,-30 154,-72L152,-60C80,-20 -90,-18 -150,-36Z', 'teal', .8).fill('M-40,-14C-20,-24 10,-18 14,-6C0,4 -30,6 -40,-14Z', 'dark', .8), 0, -4, 1, False, -5).ell(-90, 4, 26, 10, 'leaf').ell(84, 4, 30, 12, 'weed2').ell(40, 8, 16, 7, 'coral').fill('M-160,10C-120,-4 -60,8 0,4C70,8 120,-4 164,10Z', 'sand2', .8))
part('clam_lower', Art().fill('M-70,-26C-50,-36 50,-36 70,-26C60,4 30,10 0,10C-30,10 -60,4 -70,-26Z', 'shell1').line('M-46,-30C-40,-10 -30,2 -20,8M-16,-32V8M16,-32V8M46,-30C40,-10 30,2 20,8', .8).fill('M-66,-28C-44,-40 -30,-22 -14,-34C0,-24 16,-40 30,-28C44,-38 56,-28 66,-28C40,-14 -40,-14 -66,-28Z', 'am2', .8).ell(4, -34, 13, 13, 'pearl1', .8).ell(0, -38, 5, 4, 'glow_gold1', 0))
part('clam_upper', Art().fill('M-70,0C-60,-44 -30,-58 0,-58C30,-58 60,-44 70,0C54,8 42,-4 28,6C14,-6 -8,8 -22,-4C-38,8 -54,0 -70,0Z', 'shell1').line('M-46,0C-44,-24 -34,-44 -20,-54M-16,0C-16,-30 -10,-50 -6,-56M16,0C16,-30 10,-50 6,-56M46,0C44,-24 34,-44 20,-54', .8), (-60, -4), motion=[sway(9, 6.8)]); rider('clam_lower', 'clam_upper', -60, -36)
part('ship_wheel', Art()); a = PARTS['ship_wheel']['art']; [a.fill(taper([(12 * math.cos(t), 12 * math.sin(t) - 62), (52 * math.cos(t), 52 * math.sin(t) - 62), (76 * math.cos(t), 76 * math.sin(t) - 62)], [6, 7, 10]), 'wood', .8) for t in np.linspace(0, 6.283, 9)[:-1] + .2]; a.fill(ring(0, -62, 53, 40), 'cu3', .9).ell(0, -62, 14, 14, 'gold').fill('M-78,14C-50,-6 -10,2 10,-2C40,-8 60,2 80,14Z', 'sand1', .8)
part('lobster_pot', Art().fill('M-56,6C-60,-60 60,-60 56,6Z', 'weed2')); [PARTS['lobster_pot']['art'].stroke(d, 'dry1', 4) for d in ('M-56,2C-58,-56 58,-56 56,2', 'M-30,4C-32,-50 -20,-46 -18,-46M30,4C32,-50 20,-46 18,-46M0,4V-46', 'M-54,-14H54M-46,-32H46')]; PARTS['lobster_pot']['art'].ell(0, -14, 15, 14, 'dark', .8).fill('M-60,0H60V8H-60Z', 'wood', .8).ell(70, 0, 15, 13, 'red', .8).ell(70, 0, 15, 4, 'cream', .5)
part('glass_floats', Art()); [round_(PARTS['glass_floats']['art'], x, y, R, R, c, d, 'white').line(f'M{x-R},{y}Q{x},{y+R*.5} {x+R},{y}M{x},{y-R}Q{x-R*.5},{y} {x},{y+R}M{x},{y-R}Q{x+R*.6},{y} {x},{y+R}', .6) for x, y, R, c, d in ((-34, -22, 27, 'glass1', 'teal'), (30, -20, 25, 'leaf2', 'leaf'), (0, -58, 24, 'glass4', 'sea2'))]
def rockpool(): 
    a = Art().ell(0, 2, 120, 16, 'stone2').ell(0, 1, 104, 12, 'seap1', .8).ell(-16, -1, 60, 5, 'glass1', 0); [a.fill(path(blob(i, w, w * .6, .1) + [x, 4]) + 'Z', c) for i, (x, w, c) in enumerate(((-116, 24, 'stone'), (112, 28, 'stone2'), (-78, 14, 'stone2'), (74, 13, 'stone')))]; [a.poly([(R * math.cos(t) + x, R * .6 * math.sin(t) + 4) for t, R in zip(np.linspace(0, 6.283, 11)[:-1], (17, 7) * 5)], c, .7) for x, c in ((-30, 'orange'), (36, 'coral'))]; return a
part('pool_rocks', rockpool())
part('stone_cross', Art().fill('M-40,8L-30,-14H30L40,8Z', 'stone2').fill('M-15,-14L-12,-150C-14,-162 14,-162 12,-150L15,-14Z', 'stone').fill('M-44,-128C-54,-126 -54,-102 -44,-100H44C54,-102 54,-126 44,-128Z', 'stone').fill(ring(0, -114, 36, 26), 'stone', .8).fill('M-12,-120H12V-14H-13Z', 'stone', 0).fill('M4,-156L12,-150L15,-14H5Z', 'stone2', 0).ell(0, -114, 8, 8, 'stone2', .8).line('M-34,-114h18M16,-114h18M0,-148v18M-6,-90q6,8 12,0t-12,16q6,8 12,0t-12,16q6,8 12,0t-12,16', .8).ell(-26, -8, 14, 5, 'leaf2', .6))
part('bagpipes', Art().fill('M30,-46L70,-128L78,-124L42,-40ZM18,-52L40,-140L49,-138L30,-46ZM4,-54L8,-142H18L18,-50Z', 'dark', .8).fill('M-50,-14C-56,-46 -10,-66 40,-56C64,-46 60,-10 30,4C0,12 -40,8 -50,-14Z', 'red').line('M-44,-34C-10,-24 30,-30 56,-38M-50,-14C-10,-6 30,-10 56,-22M-20,-54C-26,-30 -20,-6 -14,6M10,-58C6,-30 12,-8 18,6M36,-56C34,-34 38,-10 34,2', .7).fill('M-44,-24L-92,-50L-88,-58L-40,-36ZM-30,2L-56,8L-60,0L-36,-8Z', 'dark', .8).fill('M34,-120l14,3l-2,8l-14,-3ZM60,-112l13,6l-4,7l-13,-6ZM7,-122h12v8h-12Z', 'cream', .6))
part('geranium_steps', Art().fill('M-90,6V-22H90V6ZM-60,-22V-50H90V-22ZM-30,-50V-78H90V-50Z', 'marb1').fill('M60,6V-78H90V6Z', 'marb2', 0)); [PARTS['geranium_steps']['art'].add(Art().fill('M-18,-26H18L13,0H-13Z', 'cu2').fill('M-21,-32H21V-24H-21Z', 'cu1', .8).ell(-10, -40, 14, 10, 'leaf').ell(12, -42, 14, 10, 'leaf2').ell(-8, -54, 8, 7, c, .6).ell(6, -58, 8, 7, c, .6).ell(16, -50, 7, 6, c, .6).ell(-18, -46, 6, 5, c, .6), x, y, .95) for x, y, c in ((-74, -22, 'red'), (-44, -50, 'pinkf'), (6, -78, 'red'), (58, -78, 'white'))]
part('barnacle_barrel', barrel(Art(), 0, 4, 84, 100, 'weed2', 'pine', 'rust').fill('M-60,8C-40,-6 20,2 60,8Z', 'sand1', .8)); [PARTS['barnacle_barrel']['art'].fill(f'M{x-7},{y+6}L{x-3},{y-5}H{x+3}L{x+7},{y+6}Z', 'cloud2', .7).ell(x, y - 5, 3, 1.6, 'dark', .3) for x, y in ((-28, -30), (-16, -40), (-30, -48), (14, -66), (24, -58), (4, -20))]
part('sponge', Art()); [PARTS['sponge']['art'].fill(f'M{x-w},6C{x-w*1.3},{-h*.4} {x-w*1.2},{-h*.8} {x-w},{-h}H{x+w}C{x+w*1.2},{-h*.8} {x+w*1.3},{-h*.4} {x+w},6Z', c).fill(f'M{x+w*.3},6C{x+w*.6},{-h*.4} {x+w*.5},{-h*.8} {x+w*.3},{-h}H{x+w}C{x+w*1.2},{-h*.8} {x+w*1.3},{-h*.4} {x+w},6Z', d, 0).ell(x, -h, w, w * .34, d, .8).ell(x, -h, w * .6, w * .2, 'dark', 0) for x, w, h, c, d in ((-38, 15, 70, 'glass3', 'gold2'), (38, 14, 56, 'orange', 'cu3'), (0, 17, 104, 'glass3', 'gold2'), (18, 11, 38, 'orange', 'cu3'))]; PARTS['sponge'].update(motion=[squash(5.1, x=(1.03, .98), y=(.98, 1.02))])
part('hang_buoy_bell', rope(20, 'dry1').fill('M-26,96C-30,60 -20,28 0,22C20,28 30,60 26,96Z', 'red').fill('M-28,72C-26,60 26,60 28,72L27,86H-27Z', 'cream', .6).fill('M8,26C22,40 28,66 26,96H12C16,70 16,44 8,26Z', 'red2', 0).ell(0, 98, 26, 7, 'red2').ell(0, 20, 6, 6, 'steel', .7).stroke('M0,104V122', 'dark', 3).ell(0, 126, 7, 7, 'gold', .7), motion=[sway(5, 3.3)], gust=True)
part('hang_bunting_shells', Art().stroke('M-120,0Q0,44 120,0', 'dry1', 3)); [PARTS['hang_bunting_shells']['art'].add(Art().fill('M0,-4C-20,0 -20,30 0,34C20,30 20,0 0,-4Z', c, .8).line('M0,-2V32M0,-2L-9,28M0,-2L9,28', .5), x, 22 * (1 - (x / 120) ** 2) + 2, .9, False, x * .1) for x, c in ((-92, 'pinkf'), (-56, 'pearl1'), (-19, 'shell1'), (19, 'pinkf'), (56, 'pearl1'), (92, 'shell1'))]; PARTS['hang_bunting_shells'].update(motion=[sway(1.6, 3.8)], gust=True)
def starfish(a, x, y, R, g, c, dot):
    t = np.linspace(0, 2 * np.pi, 80, endpoint=False); q = R * (.40 + .60 * ((1 + np.cos(5 * t)) / 2) ** 1.7); p = np.stack([q * np.cos(t + g), q * np.sin(t + g)], 1); a.poly(p + [x, y], c)
    for k in range(5): u = np.array([math.cos(g + k * 1.2566), math.sin(g + k * 1.2566)]); [a.ell(*(u * R * d + [x, y]), R * s, R * s, dot, 0) for d, s in ((.26, .07), (.44, .06), (.60, .05), (.75, .036))]
    return a.ell(x, y, R * .09, R * .09, dot, 0)
part('wall_starfish', starfish(starfish(starfish(Art(), -34, 6, 38, .2, 'orange', 'cream'), 30, -20, 31, .7, 'coral', 'sand1'), 26, 32, 23, .1, 'am2', 'cloud2'))
part('wall_mussels', Art()); r = random.Random(2); [PARTS['wall_mussels']['art'].add(Art().fill('M0,-20C14,-16 16,10 0,22C-14,12 -14,-14 0,-20Z', 'deep' if i % 3 else 'am3', .8).stroke('M-4,-10C-8,0 -6,8 -3,12', 'glass4', 2), r.uniform(-66, 66), r.uniform(-34, 34), r.uniform(.7, 1.05), False, r.uniform(-60, 60)) for i in range(20)]
part('wall_porthole', Art().ell(0, 0, 52, 52, 'brass').ell(0, 0, 38, 38, 'deep2', .9).fill('M-37,8C-20,0 -6,14 8,6C20,0 30,6 37,4C34,26 16,38 0,38C-20,38 -34,24 -37,8Z', 'deep', .6).fill('M-22,-26C-10,-36 6,-34 12,-32L-30,2C-32,-10 -30,-18 -22,-26Z', 'seap1', 0)); [PARTS['wall_porthole']['art'].ell(45 * math.cos(t), 45 * math.sin(t), 4, 4, 'brass2', .5) for t in np.linspace(0, 6.283, 9)[:-1]]
part('driftwood', Art().fill(limb(((-110, 0), (-50, -14), (30, -4), (112, -36)), 30, 12), 'cloud2').fill(limb(((10, -10), (20, -40), (30, -60), (56, -72)), 14, 5), 'cloud2').line('M-100,-4C-40,-18 30,-10 90,-30M-90,4C-40,-8 20,0 60,-14', .7).ell(-60, -8, 7, 5, 'stone2', .6).ell(-111, 0, 7, 14, 'cream2', .7))
part('sand_castle', Art().fill('M-80,8V-30H80V8Z', 'sand2').fill('M-70,-30V-80H-30V-30ZM30,-30V-80H70V-30ZM-24,-30V-104H24V-30Z', 'sand1').fill('M56,-30V-80H70V-30ZM8,-30V-104H24V-30ZM50,8V-30H80V8Z', 'sand3', 0).fill('M-74,-80L-50,-112L-26,-80ZM26,-80L50,-112L74,-80Z', 'sand2', .9).fill('M-24,-104h10v-9h10v9h8v-9h10v9h10v10h-48Z', 'sand1', .8).fill('M-12,8V-16C-12,-32 12,-32 12,-16V8Z', 'dark', .8).stroke('M0,-112V-144', 'wood', 3).fill('M0,-144L28,-136L0,-126Z', 'red', .7).ell(-50, -56, 6, 6, 'pearl1', .6).ell(50, -56, 6, 6, 'pinkf', .6))
close('MoreEdgeOfTheSea', 'edge_of_the_sea')

# ---- the Seam
def seams(a, runs, w=6): [a.fill(taper(p, w * np.linspace(.7, 1.1, len(p))), 'glow_seam', .5) for p in runs]; return a
def urn(s, c, d, w, h, art=None):
    a = Art().fill(s, c); a.fill(f'M{w*.4},{-h}C{w*1.2},{-h*.6} {w*1.1},{-h*.3} {w*.3},4H{w*.62}C{w*1.4},{-h*.3} {w*1.3},{-h*.7} {w*.5},{-h}Z', d, 0); art and a.add(art); return a
part('mended_vase', seams(urn('M-26,-170C-22,-150 -60,-120 -62,-80C-62,-30 -34,0 -30,6H30C34,0 62,-30 62,-80C60,-120 22,-150 26,-170Z', 'pearl1', 'pearl2', 34, 160, Art().stroke('M-40,-60q12,-16 26,0t26,0t26,0M-44,-44q12,-16 26,0t26,0t26,0', 'glaze1', 4).ell(14, -98, 14, 14, 'red', 0)).ell(0, -170, 30, 7, 'pearl2').ell(0, -170, 21, 4, 'dark', 0), ([(-24, -150), (-10, -120), (-26, -94), (-6, -70), (-16, -34), (0, 4)], [(-6, -70), (24, -78), (40, -60), (60, -66)], [(-26, -94), (-46, -88), (-60, -92)])))
part('broken_vase', urn('M-62,-80C-62,-30 -34,0 -30,6H30C34,0 62,-30 62,-80L44,-62L30,-90L8,-64L-10,-98L-32,-72L-48,-104Z', 'pearl1', 'pearl1', 1, 1, Art().fill('M-62,-80L-48,-104L-32,-72L-10,-98L8,-64L30,-90L44,-62L62,-80L58,-58L42,-48L28,-74L8,-50L-10,-82L-32,-58L-48,-86Z', 'pearl3', .6).stroke('M-40,-40q12,-16 26,0t26,0t26,0', 'glaze1', 4)).poly([(74, 6), (84, -22), (112, -10), (104, 6)], 'pearl1').poly([(-104, 6), (-96, -16), (-76, -4), (-80, 6)], 'pearl2'))
def lacquer():
    a = Art()
    for y, w in ((6, 62), (-38, 56), (-82, 50)): a.fill(f'M{-w},{y}V{y-44}H{w}V{y}Z', 'dark').fill(f'M{-w},{y-6}H{w}V{y}H{-w}Z', 'red', .7).fill(f'M{w*.5},{y}V{y-44}H{w}V{y}Z', 'hair', 0); a.ell(-w * .4, y - 25, 9, 9, 'glow_seam', 0).ell(-w * .4 + 5, y - 27, 8, 8, 'dark', 0).stroke(f'M{-w*.1},{y-12}q10,-18 26,-20M{w*.1},{y-14}q8,-8 18,-4', 'glow_seam', 2.6)
    return a.fill('M-54,-126C-40,-142 40,-142 54,-126Z', 'red').ell(0, -140, 7, 5, 'gold', .7)
part('lacquer_boxes', lacquer())
part('mender_table', Art().fill('M-86,-40H86V-28H-86Z', 'red').fill('M-74,-28L-80,6H-68L-62,-28ZM74,-28L80,6H68L62,-28Z', 'red2', .8).add(Art().fill('M-24,-22H24L16,0H-16Z', 'pearl1').ell(0, -22, 24, 6, 'glow_seam', .8).ell(-4, -23, 11, 2.6, 'glow_seam1', 0), -46, -40).add(Art().fill('M-34,-26C-30,-4 -12,0 0,0C12,0 30,-4 34,-26L20,-22L8,-28L-8,-20L-20,-28Z', 'glaze1').stroke('M-8,-20L-2,-8L-8,0', 'glow_seam', 4), 14, -40).fill(taper([(52, -44), (78, -74)], [4, 6]), 'wood', .7).fill(taper([(44, -40), (52, -46)], [2, 7]), 'dark', .5).fill('M56,-40H82L80,-52H60Z', 'cream', .7))
def screen_(): 
    a = Art()
    for i in range(4): x0, x1 = -132 + i * 66, -66 + i * 66; d = 10 if i % 2 else 0; e = 10 - d; a.poly([(x0, 6 - d), (x1, 6 - e), (x1, -164 - e), (x0, -164 - d)], 'dark').poly([(x0 + 5, 0 - d), (x1 - 5, -e), (x1 - 5, -158 - e), (x0 + 5, -158 - d)], 'gold' if i % 2 else 'gold1', .7)
    a.fill('M-126,-10C-90,-40 -70,-20 -40,-34C0,-54 40,-18 70,-36C96,-46 116,-30 126,-24V-6L66,0L0,-8L-66,0L-126,-6Z', 'glaze1', .8).fill(limb(((124, -80), (80, -90), (50, -70), (6, -106)), 14, 4), 'bark', .8); [a.ell(x, y, 26, 11, c, .7) for x, y, c in ((90, -100, 'pine'), (50, -84, 'pine2'), (20, -110, 'pine'), (104, -76, 'pine2'))]; a.ell(-80, -116, 18, 18, 'red', .6)
    return seams(a, ([(-20, -170), (-34, -130), (-10, -100), (-30, -60), (-16, -4)], [(-34, -130), (-60, -120), (-90, -140), (-130, -128)]), 5)
part('gold_screen', screen_())
def lotus(k): a = Art(); [a.add(Art().fill('M0,0C-16,-16 -14,-44 0,-60C14,-44 16,-16 0,0Z', c, .8), 0, 0, q, False, g) for g, q, c in ((-78, .9, 'glow_seam'), (78, .9, 'glow_seam'), (-50, 1, 'glow_seam'), (50, 1, 'glow_seam'), (-24, 1.05, 'glow_seam1'), (24, 1.05, 'glow_seam1'), (0, 1.1, 'glow_seam'))]; return a
part('gold_lotus', Art().stroke('M0,8V-60', 'gold2', 6).ell(-34, 2, 32, 9, 'vault1').ell(34, 4, 30, 8, 'vault').add(lotus(1), 0, -56), motion=[bend(.03, 4.8, 1.7), squash(7.3, x=(.94, 1.05))])
def goldbamboo():
    b = bamboo([(-22, 200, 'gold'), (22, 260, 'gold2')], 12); m = {'leaf': 'glow_seam', 'leaf2': 'glow_seam1', 'pine': 'gold2', 'pine2': 'gold2'}; b.items = [(k, d, m.get(c, c), w, t) for k, d, c, w, t in b.items]; return b
part('gold_bamboo', goldbamboo(), motion=[bend(.05, 5.6, 1.8)])
part('stone_mirror', seams(Art().fill('M-46,6L-30,-26H30L46,6Z', 'vault1').ell(0, -88, 66, 66, 'gold2').ell(0, -88, 54, 54, 'vault', .8).fill('M-38,-110C-20,-140 14,-140 24,-136L-44,-70C-50,-86 -46,-100 -38,-110Z', 'vault1', 0), ([(-50, -66), (-14, -78), (4, -112), (30, -126)], [(-14, -78), (10, -56), (8, -36)]), 5))
part('candle_rack', Art().fill('M-70,6L-60,-6H60L70,6Z', 'dark').fill('M-5,-6V-70H5V-6ZM-62,-46H62V-38H-62ZM-40,-70H40V-62H-40Z', 'gold2', .8)); [PARTS['candle_rack']['art'].fill(f'M{x-6},{y}V{y-26}H{x+6}V{y}Z', 'cream', .7) for x, y in ((-54, -46), (-24, -46), (24, -46), (54, -46), (-30, -70), (0, -70), (30, -70))]; part('candle_flame', Art().fill('M0,0C-9,-7 -6,-18 0,-30C6,-18 9,-7 0,0Z', 'glow_lava', .5).fill('M0,-2C-4,-7 -3,-13 0,-20C3,-13 4,-7 0,-2Z', 'glow_hot', 0), motion=[squash(1.1, x=(.9, 1.1), y=(.88, 1.1)), sway(5, 1.9)]); [rider('candle_rack', 'candle_flame', x, y - 26, phase=(x * .37) % 1) for x, y in ((-54, -46), (-24, -46), (24, -46), (54, -46), (-30, -70), (0, -70), (30, -70))]
part('brush_jar', Art().fill(taper([(-8, -50), (-26, -128)], [5, 6]), 'wood', .7).fill(taper([(4, -50), (8, -140)], [5, 6]), 'red', .7).fill(taper([(12, -50), (36, -120)], [5, 6]), 'dark', .7).fill('M-30,-124L-28,-152L-20,-130Z', 'glow_seam', .6).fill('M2,-138L10,-168L15,-138Z', 'dark', .6).fill('M31,-118L46,-144L42,-114Z', 'glow_seam', .6).fill('M-30,6V-58H30V6Z', 'glaze1').fill('M10,6V-58H30V6Z', 'glaze', 0).stroke('M-28,-30q9,-12 18,0t18,0t18,0', 'pearl1', 3.4).ell(0, -58, 30, 6, 'glaze', .8))
part('hang_shards', Art().stroke('M-70,0H70M0,-8V0M-70,0V40M-36,0V90M0,0V56M36,0V110M70,0V48', 'glow_seam', 2)); [PARTS['hang_shards']['art'].add(Art().poly([(-20, -4), (-4, -20), (18, -12), (22, 8), (2, 20), (-16, 14)], c).poly([(8, -15), (18, -12), (22, 8), (2, 20), (10, 0)], d, 0), x, y, 1, False, g) for x, y, g, c, d in ((-70, 56, 10, 'pearl1', 'pearl2'), (-36, 106, 60, 'glaze1', 'glaze'), (0, 72, -20, 'red', 'red2'), (36, 126, 100, 'teal', 'teal2'), (70, 64, -50, 'pearl1', 'pearl2'))]; PARTS['hang_shards'].update(motion=[sway(2.2, 4.7)], gust=True)
part('hang_gold_leaves', Art()); [PARTS['hang_gold_leaves']['art'].stroke(f'M{x},-8V{L}', 'glow_seam', 1.8) for x, L in ((-40, 120), (0, 190), (40, 90))]; [PARTS['hang_gold_leaves']['art'].add(Art().fill('M0,-13C12,-10 14,4 0,15C-14,4 -12,-10 0,-13Z', c, .5), x, y, .9, False, (i * 47) % 60 - 30) for i, (x, y, c) in enumerate([(x, y, ('glow_seam', 'glow_seam1')[(k + j) % 2]) for j, (x, L) in enumerate(((-40, 120), (0, 190), (40, 90))) for k, y in enumerate(range(20, L + 10, 34))])]; PARTS['hang_gold_leaves'].update(motion=[bend(.06, 4.4, 1.5, .2)], gust=True)
part('wall_gold_crack', Art().fill(taper([(-150, 20), (-110, -10), (-70, 8), (-30, -26), (20, 6), (70, -18), (110, 14), (150, -6)], [2, 7, 9, 12, 11, 9, 6, 2]), 'glow_seam', .6).fill(taper([(-30, -26), (-16, -70), (-40, -104)], [8, 6, 1]), 'glow_seam', .5).fill(taper([(20, 6), (10, 50), (36, 90)], [8, 6, 1]), 'glow_seam', .5).fill(taper([(70, -18), (96, -56)], [7, 1]), 'glow_seam', .5).fill(taper([(-70, 8), (-84, 48)], [7, 1]), 'glow_seam', .5).fill(taper([(-110, -10), (-70, 8), (-30, -26), (20, 6), (70, -18)], [1, 3, 4, 4, 1]), 'glow_seam1', 0))
part('wall_plates', Art()); [seams(round_(PARTS['wall_plates']['art'], x, y, R, R, c, d).ell(x, y, R * .66, R * .66, e, .6), ([(x - R * .8, y - R * .3), (x - R * .1, y), (x + R * .3, y - R * .8)], [(x - R * .1, y), (x + R * .2, y + R * .9)]), 4) for x, y, R, c, d, e in ((-58, 0, 42, 'pearl1', 'pearl2', 'glaze1'), (36, -34, 34, 'teal', 'teal2', 'pearl1'), (34, 42, 32, 'red', 'red2', 'gold1'))]
part('gold_mote', Art().ell(0, 0, 3.6, 3.6, 'glow_seam1', 0), motion=[bob(.3, .5, 7.1, 9.3), bob(.1, .08, 2.3, 1.9)])
close('MoreTheSeam', 'the_seam')

if __name__ == '__main__':
    for folder, (layer, parts, places) in SETS.items():
        if sys.argv[2:] and layer not in sys.argv[2:]: continue
        PARTS.clear(); PARTS.update(parts); PLACES.clear(); PLACES.update(places); export(f'{sys.argv[1]}/{folder}')
