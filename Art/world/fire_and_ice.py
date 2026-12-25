"""Layer 2, Fire and Ice: Iceland and Antarctica. Usage: fire_and_ice.py OUTDIR [PART ...]"""
from parts import *
from cedar_roots import blob, path, far, rill, bent_strip
from sea import claw
PARTS.clear(); PLACES.clear(); S = 'fire_and_ice'

# ---- ice
def icicles(seed, n, L):
    r = random.Random(seed); a = Art(); X = [(i - (n - 1) / 2) * 27 + r.uniform(-5, 5) for i in range(n)]
    for i in sorted(range(n), key=lambda i: r.random()):
        x, w, l = X[i], r.uniform(22, 36), L * r.uniform(.35, 1); b = r.uniform(-4, 4); a.fill(f'M{x-w/2},-10C{x-w*.34},{l*.35} {x-w*.12+b},{l*.7} {x+b},{l}C{x+w*.14+b},{l*.7} {x+w*.32},{l*.35} {x+w/2},-10Z', 'ice2')
        a.fill(f'M{x-w*.40},-8C{x-w*.26},{l*.35} {x-w*.08+b},{l*.66} {x+b*.9},{l*.92}C{x-w*.02+b},{l*.6} {x-w*.08},{l*.3} {x-w*.06},-8Z', 'ice1', 0).fill(f'M{x+w*.2},-8C{x+w*.14},{l*.34} {x+w*.06+b},{l*.66} {x+b},{l*.94}C{x+w*.12+b},{l*.7} {x+w*.30},{l*.35} {x+w*.46},-8Z', 'ice3', 0)
        for k in range(1, int(l / 34)): y = k * 32; q = w * .5 * (1 - y / l); a.line(f'M{x-q*.3},{y}q{q*.5},5 {q},0', .5)
    return a
for i, (n, L) in enumerate(((3, 100), (5, 150), (6, 215))): part(f'icicles_{i+1}', icicles(i + 3, n, L))
def shards(seed, n):
    """Clear ice growing from the floor, each blade with three faces and a flash of light."""
    r = random.Random(seed); a = Art()
    for i in sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2)):
        s = (i - (n - 1) / 2) / max((n - 1) / 2, 1); g = s * .75 + r.uniform(-.08, .08); L = 150 * (1 - .5 * abs(s)) * r.uniform(.85, 1.1); w = 19 * r.uniform(.8, 1.1); q = lambda x, y: (x * math.cos(g) + y * math.sin(g) + s * 34, x * math.sin(g) - y * math.cos(g) + 5)
        a.poly([q(-w, 0), q(-w * .9, L * .8), q(-w * .1, L), q(w * .9, L * .7), q(w, 0)], 'ice2').poly([q(-w, 0), q(-w * .9, L * .8), q(-w * .1, L), q(-w * .2, L * .7), q(-w * .15, 0)], 'ice1', 0).poly([q(w * .5, 0), q(w * .45, L * .6), q(-w * .1, L), q(w * .9, L * .7), q(w, 0)], 'ice3', 0)
        a.line('M%.1f,%.1fL%.1f,%.1fL%.1f,%.1f' % (*q(-w * .15, 0), *q(-w * .2, L * .7), *q(-w * .1, L)), .5).line('M%.1f,%.1fL%.1f,%.1f' % (*q(w * .1, L * .2), *q(w * .3, L * .42)), .5)
    return a
for i, n in enumerate((3, 5, 7)): part(f'ice_shards_{i+1}', shards(i + 2, n))
part('frozen_fall', bent_strip(8, 60, 260, ('ice1', 'ice2', 'ice3')))
def drift_(w, h): a = Art(); t = np.linspace(-1, 1, 40); y = -h * np.cos(t * 1.57) ** .8 * (1 + .12 * np.sin(6 * t)); return a.poly([*zip(t * w, y), (w, 8), (-w, 8)], 'foam').poly([*zip(t * w, y * .55 + 4), (w, 8), (-w, 8)], 'foam2', 0).line(path(list(zip(t[8:24] * w, y[8:24] * .72))), .6)
part('snow_bank_1', drift_(96, 34)); part('snow_bank_2', drift_(150, 26))
def flake(k):
    a = Art()
    for i in range(6):
        t = i * math.pi / 3; c, s = math.cos(t), math.sin(t); d = lambda x, y: f'{x*c-y*s:.1f},{x*s+y*c:.1f}'; a.stroke(f'M0,0L{d(22,0)}', 'foam', 4); [a.stroke(f'M{d(x-6,z*6)}L{d(x,0)}', 'foam', 3) for x in ((14, 20) if k == 0 else (12,) if k == 1 else (9, 15, 21)) for z in (-1, 1)]
    return a
for i in range(3): part(f'snowflake_{i+1}', flake(i), motion=[spin((14, -20, 26)[i])])
def aurora(seed, w, c):
    """A hanging curtain of light: folds of three tones that sway past each other."""
    a = Art(); x = np.linspace(-w / 2, w / 2, 90); r = random.Random(seed); y = 26 * np.sin(x / w * 11 + seed) + 14 * np.sin(x / w * 23); L = 190 * (.72 + .28 * np.sin(x / w * 17 + 2 * seed))
    a.poly([*zip(x, y - L), *zip(x[::-1], y[::-1])], c, .5)
    for i in range(0, 88):                                          # threads of light, brighter toward the lower hem
        k = (i * 5) % 7 / 7; q = .35 + .6 * k; i % 2 == 0 and a.poly([(x[i], y[i] - L[i] * q), (x[i + 1], y[i + 1] - L[i + 1] * q), (x[i + 1], y[i + 1]), (x[i], y[i])], 'aurora0', 0)
    return a.fill(taper(list(zip(x, y)), 9 * np.sin(np.linspace(.1, 3.04, 90)) + 1), 'foam', .5)
for i, (w, c) in enumerate(((620, 'aurora1'), (480, 'aurora2'), (520, 'aurora3'))): part(f'aurora_{i+1}', aurora(i + 1, w, c), (0, -210), motion=[bend(.16, 7.5 + 2 * i, 1.1, .3), bob(.35, .04, 9 + i, 13 + 3 * i)], weight=1.8)

# ---- fire
def columns(seed, n, h, up=True):
    r = random.Random(seed); a = Art(); w = 34
    for i in sorted(range(n), key=lambda i: r.random()):
        x = (i - n / 2) * w; k = h * (1 - .62 * abs((i + .5) / n * 2 - 1) ** 1.5) * r.uniform(.72, 1.05); s = -1 if up else 1; Y = lambda v: s * v
        a.fill(f'M{x},{Y(-8)}V{Y(k)}L{x+9},{Y(k+8)}H{x+w-9}L{x+w},{Y(k)}V{Y(-8)}Z', 'basalt2'); a.fill(f'M{x+1},{Y(-8)}V{Y(k-9)}L{x+9},{Y(k-15)}V{Y(-8)}Z', 'basalt1', 0).fill(f'M{x+w-10},{Y(-8)}V{Y(k-15)}L{x+w-1},{Y(k-9)}V{Y(-8)}Z', 'basalt3', 0)
        if up: a.fill(f'M{x},{-k}L{x+9},{-k-8}H{x+w-9}L{x+w},{-k}L{x+w-9},{-k+9}H{x+9}Z', 'basalt1', .8)
        a.line(f'M{x+9},{Y(k-9)}V{Y(-6)}M{x+w-9},{Y(k-9)}V{Y(-6)}', .5); [a.line(f'M{x+1},{Y(v)}l8,6h{w-18}l8,-6', .5) for v in range(46 + r.randrange(20), int(k) - 24, 62)]
    return a
part('basalt_1', columns(1, 5, 120)); part('basalt_2', columns(5, 8, 210)); part('basalt_hung', columns(9, 7, 130, False))
part('lava_fall', Art().fill('M-30,-10C-22,60 -44,130 -34,230C-26,320 -52,420 -48,564H50C54,430 30,340 36,240C46,140 24,70 32,-10Z', 'glow_lava'), motion=[dict(type='flow', bands=5.5, speed=0, wobble=.5, waves=1.7, run=.2, rough=.62, colors=['b8402e', 'ec8238', 'f6bc58'])], extra=rill)
part('lava_splash', Art().add(claw(42, 5, 4, 1), -30, -6, 1, False, 150).add(claw(42, 6, 4, -1), 30, -6, 1, False, -150).add(claw(38, 7, 4, 1), 0, -8, 1, False, 180).ell(0, 2, 56, 10, 'glow_lava', 0), motion=[squash(1.9, x=(.95, 1.05), y=(.86, 1.12))])
for k in ('lava_splash',): PARTS[k]['art'].items = [(a, b, 'glow_hot' if c == 'foam' else c, d, e) for a, b, c, d, e in PARTS[k]['art'].items]
def lava():
    a = Art(); L = 6 * UNIT; xs = np.linspace(-20, L + 20, 200); u = xs / L * 6.2832; a.poly([*zip(xs, 5 * np.sin(u * 3)), (xs[-1], 96), (xs[0], 96)], 'glow_lava')
    for j in range(3): a.fill(taper([(x, 16 + 24 * j + 6 * math.sin(3 * x / L * 6.2832 + j * 1.7)) for x in xs], 6 + 5 * np.sin(u * 2 + j * 2.1)), 'glow_hot', 0)
    r = random.Random(4)
    for i in range(9): x = (i + .5) * L / 9 + r.uniform(-20, 20); w = r.uniform(24, 46); y = r.choice([6, 28, 50]); [a.fill(f'M{x+o-w},{y}L{x+o-w*.5},{y-9}L{x+o+w*.4},{y-7}L{x+o+w},{y+2}L{x+o+w*.3},{y+10}L{x+o-w*.6},{y+9}Z', 'crust', .9) for o in (-L, 0, L)]
    return a
part('lava_pool', lava(), period=6 * UNIT, motion=[drift(.05, 6), bob(0, .02, 4.6)])
part('lava_bubble', Art().fill('M-26,6C-26,-30 26,-30 26,6Z', 'glow_lava').fill('M-14,-4C-12,-16 -4,-19 2,-19C-6,-13 -9,-8 -9,-1Z', 'glow_hot', 0), (0, 6), motion=[squash(2.7, x=(.3, 1.1), y=(0, 1.2))])
part('steam_vent', Art().fill('M-84,8C-64,-10 -44,-50 -32,-86C-24,-94 24,-94 32,-86C44,-50 66,-10 88,8Z', 'basalt2').fill('M10,-90C24,-90 30,-88 32,-86C44,-50 66,-10 88,8H46C34,-20 20,-60 10,-90Z', 'basalt3', 0).ell(0, -87, 32, 9, 'glow_lava').ell(0, -85, 20, 5, 'glow_hot', 0).line('M-52,-24q10,10 26,4M-38,-60q8,8 18,3M-20,-20q14,8 30,2', .6))
part('geyser', Art().fill('M-20,0C-24,-120 -40,-230 -58,-290H58C40,-230 24,-120 20,0Z', 'sea3'), motion=[dict(type='flow', bands=6, speed=0, wobble=.5, waves=1.4, run=-1.1, rough=.5, colors=['44708f', '93b0b0', 'efe2bf'])], extra=rill)
g = Art()
for i in range(9): t = math.pi * (i / 8 - 1); g.add(claw(62 - 4 * abs(i - 4), 20 + i, 4, 1 if i > 4 else -1), 44 * math.cos(t), 26 * math.sin(t), 1, False, math.degrees(t) - 90)
part('geyser_top', g.ell(0, 0, 66, 40, 'foam', 0).stroke('M-34,4q14,14 28,2M6,-10q14,12 30,2', 'foam2', 4), motion=[squash(1.3, x=(.93, 1.07), y=(.9, 1.1)), bob(0, .1, 1.7)])

# ---- creatures. Bodies and flippers are separate so they can waddle, flap and blink.
def penguin():
    a = Art(); a.fill('M-26,-2C-36,-6 -40,2 -34,6H-8C-6,0 -14,-4 -26,-2ZM26,-2C36,-6 40,2 34,6H8C6,0 14,-4 26,-2Z', 'orange'); a.fill('M0,-176C30,-176 38,-150 36,-130C54,-104 58,-50 46,-14C36,2 -36,2 -46,-14C-58,-50 -54,-104 -36,-130C-38,-150 -30,-176 0,-176Z', 'hair')
    a.fill('M-4,-122C-28,-114 -40,-70 -34,-22C-22,-4 22,-4 34,-22C40,-70 28,-114 4,-122Z', 'cream', 0).fill('M22,-100C36,-70 38,-40 34,-22C26,-10 8,-6 0,-8C22,-20 28,-60 22,-100Z', 'cream2', 0); a.fill('M-34,-134C-34,-112 -22,-108 -12,-120C-20,-126 -26,-140 -26,-152C-32,-148 -34,-142 -34,-134ZM34,-134C34,-112 22,-108 12,-120C20,-126 26,-140 26,-152C32,-148 34,-142 34,-134Z', 'gold', 0)
    return a.fill('M-7,-150L7,-150L0,-130Z', 'orange', .7).ell(-13, -157, 3.4, 4, 'white', 0).ell(13, -157, 3.4, 4, 'white', 0).ell(-13, -156.5, 1.8, 2.4, 'dark', 0).ell(13, -156.5, 1.8, 2.4, 'dark', 0)
part('penguin', penguin(), (0, 4), motion=[sway(3.4, 1.9), bob(0, .012, .95)])
part('penguin_flipper', Art().fill('M-5,-8C-18,6 -26,44 -20,72C-14,76 -4,56 4,24C8,8 6,-6 -5,-8Z', 'hair').fill('M-10,8C-18,24 -20,46 -18,62C-10,50 -4,30 -1,10Z', 'steel', 0), motion=[sway(9, 1.9)], gust=True)
part('penguin_chick', Art().fill('M-20,-2h16v8h-22ZM20,-2h-16v8h22Z', 'crust', .8).fill('M0,-94C24,-94 32,-74 30,-60C42,-40 42,-14 32,-2C20,6 -20,6 -32,-2C-42,-14 -42,-40 -30,-60C-32,-74 -24,-94 0,-94Z', 'ag2').fill('M0,-94C24,-94 31,-76 30,-66C20,-72 12,-84 0,-84C-12,-84 -20,-72 -30,-66C-31,-76 -24,-94 0,-94Z', 'hair', 0).ell(-11, -70, 10, 11, 'white', 0).ell(11, -70, 10, 11, 'white', 0).ell(-9, -69, 3.6, 4.6, 'dark', 0).ell(9, -69, 3.6, 4.6, 'dark', 0).fill('M-5,-64H5L0,-55Z', 'dark', 0).fill('M-32,-50C-46,-40 -48,-22 -42,-14C-34,-18 -30,-30 -28,-44ZM32,-50C46,-40 48,-22 42,-14C34,-18 30,-30 28,-44Z', 'ag3', .8).stroke('M-12,-24q6,6 12,0M4,-34q6,6 12,0', 'ag3', 2.4), (0, 5), motion=[sway(4.5, 1.2), bob(0, .02, .6)])
part('puffin', Art().fill('M-14,-4L-20,6H-2L-6,-4ZM10,-4L6,6H24L18,-4Z', 'orange', .8).fill('M-50,-30C-60,-24 -66,-20 -72,-12C-54,-8 -40,-4 -24,-2C4,2 30,-8 34,-34C40,-50 40,-64 36,-78C30,-100 0,-102 -8,-80C-12,-62 -28,-46 -50,-30Z', 'hair').fill('M28,-58C38,-40 28,-8 0,-3C-10,-8 -4,-30 4,-52Z', 'cream', 0).fill('M4,-84C14,-94 34,-90 34,-74C34,-62 22,-56 10,-60C2,-64 -2,-76 4,-84Z', 'white', .6).fill('M32,-88C48,-90 60,-80 62,-68C52,-62 42,-58 32,-60C36,-68 36,-80 32,-88Z', 'orange').fill('M32,-88C38,-88 42,-87 45,-84C46,-76 44,-66 41,-59L32,-60C36,-68 36,-80 32,-88Z', 'ag3', .7).stroke('M50,-82C52,-76 50,-68 47,-62', 'gold', 3).ell(18, -76, 3.8, 3.8, 'dark', 0).stroke('M12,-83L24,-82', 'lip', 2), (0, 4), motion=[sway(2.6, 2.3), bob(0, .012, 1.15)])
part('puffin_wing', Art().fill('M10,-6C4,-20 -14,-16 -26,-4C-44,14 -58,24 -70,28C-44,34 -10,30 6,14Z', 'crust2').line('M-4,2C-18,14 -34,22 -50,26', .5), motion=[sway(5, 2.3)], gust=True)
def whale():
    """The bones of a whale held in the ice: spine, ribs and long jaw."""
    a = Art(); c = curve((-250, -20), (-120, -120), (90, -120), (300, -30), n=26)
    for i in range(7): x, y = c[7 + i * 2]; L = 150 * (1 - .09 * abs(i - 2)); a.fill(taper(curve((x, y), (x + 40, y + L * .3), (x + 34, y + L * .8), (x - 16, y + L)), np.linspace(13, 4, 24)), 'bone', .9)
    for i, (x, y) in enumerate(c): s = 13 * math.sin(math.pi * (i + 2) / 29) + 4; a.fill(f'M{x-s*.6},{y-s}h{s*1.2}l{s*.2},{s}l{-s*.2},{s}h{-s*1.2}l{-s*.2},{-s}Z', 'bone', .8); i % 2 == 0 and a.fill(taper([(x, y - s * .8), (x + s * .5, y - s * 2.1)], [s * .7, 2]), 'bone', .7)
    a.fill('M-236,-34C-300,-60 -390,-30 -440,24C-380,14 -330,16 -290,20C-262,22 -240,8 -230,-8Z', 'bone').fill('M-430,34C-380,26 -320,30 -262,44C-246,48 -240,34 -250,28C-300,16 -380,14 -440,26Z', 'bone2').ell(-272, -10, 13, 10, 'dark', .7).line('M-420,18C-370,2 -320,0 -290,4', .6); return a
part('whale_bones', whale())
def shell(k=26):
    a = Art(); t = np.linspace(0, 5 * math.pi, 90); r = 5 * np.exp(t * .155); p = np.stack([r * np.cos(t), r * np.sin(t)], 1); a.poly(p[-37:], 'bone'); a.fill(taper(p, r * .50), 'bone2', .7); [a.line(f'M{p[i][0]*.66:.1f},{p[i][1]*.66:.1f}L{p[i][0]*1.05:.1f},{p[i][1]*1.05:.1f}', .6) for i in range(36, 90, 4)]; return a
part('ammonite', shell())

# ---- people's things
def turf():
    a = Art(); a.fill('M-190,6C-186,-50 -160,-96 -120,-112H120C160,-96 186,-50 190,6Z', 'leaf').fill('M120,-112C160,-96 186,-50 190,6H140C146,-50 140,-90 110,-112Z', 'pine2', 0)
    for i, x in enumerate((-86, 10, 100)): w = (48, 48, 40)[i]; a.fill(f'M{x-w},6V-86L{x},{-86-w*1.15}L{x+w},-86V6Z', 'wood'); [a.line(f'M{x+k*w/3},4V{-88-w*1.05*(1-abs(k)/3)}', .4) for k in (-2, -1, 0, 1, 2)]; a.fill(f'M{x-w-13},-78L{x},{-92-w*1.32}L{x+w+13},-78L{x+w+3},-70L{x},{-74-w*1.2}L{x-w-3},-70Z', 'leaf2'); [a.line(f'M{x+u},{-86-w*1.0+abs(u)*1.02}l3,-9', .5) for u in range(-int(w) + 6, int(w), 11)]
    a.fill('M-108,6V-60H-64V6Z', 'red', .9).ell(-72, -26, 3, 3, 'gold', .5); [shoji(a, x, -66, 38, 34, 2, 2) for x in (-9, 82)]; return a.fill('M44,-150h22v40h-22Z', 'stone', .9)
part('turf_house', turf())
def cairn(): r = random.Random(3); a = Art(); y = 6; [(a.add(Art().fill(path(blob(i, w, h, .08)) + 'Z', ('stone', 'stone2')[i % 2]).line(f'M{-w*.5},{-h*.3}q{w*.4},-6 {w*.8},0', .5), r.uniform(-5, 5), y - h), y := y - h * 1.75) for i, (w, h) in enumerate(((60, 20), (50, 18), (42, 17), (32, 14), (24, 12), (14, 9)))]; return a
part('cairn', cairn())
part('tent', Art().fill('M-120,6L-14,-126L10,-126L128,6Z', 'red').fill('M10,-126L128,6H60Z', 'red2', 0).fill('M-60,6L-4,-116L44,6Z', 'glow_paper', .9).fill('M-20,6L-3,-90L16,6Z', 'glow_core', 0).line('M-4,-126V-140M-104,-14L-150,8M112,-14L156,8', .8).line('M-2,-116V6', .7))
part('flag_pole', Art().fill('M-4,6L-3,-196H3L4,6Z', 'wood').ell(0, -200, 6, 6, 'gold')); part('camp_flag', Art().fill('M0,-26H92L74,0L92,26H0Z', 'cream').ell(38, 0, 15, 15, 'red', 0), motion=[bend(.12, 1.7, 1.1, .9, 'x')], gust=True)
def sled():
    a = Art(); [a.fill(f'M{x},-30h9v32h-9Z', 'wood', .8) for x in (-66, 0, 62)]; a.fill('M-104,-42H104V-28H-104Z', 'red'); a.fill(taper(np.concatenate([[(-96, 4), (90, 4)], curve((90, 4), (130, 4), (136, -30), (108, -40))[1:]]), [9] * 25), 'wood', .9)
    for i, d in enumerate(('M0,0V-14M0,-14H8M0,-8H6', 'M0,0V-14', 'M0,0V-14L9,0V-14', 'M0,0V-14L9,0V-14')): a.items.append(('stroke', d, 'trim', 3.2, f'translate({(-34, -17, -7, 9)[i]} -30.5) scale(.72)'))   # FINN
    return a
part('sled', sled())
part('snowman', Art().ell(0, -30, 44, 36, 'foam').ell(0, -84, 32, 28, 'foam').ell(0, -128, 24, 22, 'foam').fill('M-32,-20C-30,0 30,0 38,-24C34,4 -20,10 -32,-20Z', 'foam2', 0).fill('M-28,-108C-10,-98 12,-98 28,-108L26,-96C10,-88 -10,-88 -26,-96ZM12,-98L30,-66L18,-62L4,-94Z', 'red', .8).fill('M2,-130L30,-124L2,-122Z', 'orange', .7).ell(-8, -134, 3, 3.4, 'dark', 0).ell(8, -134, 3, 3.4, 'dark', 0).ell(0, -84, 3, 3, 'dark', 0).ell(0, -70, 3, 3, 'dark', 0).fill('M-24,-146H24V-152H16V-176H-16V-152H-24Z', 'sea1', .9).stroke('M-30,-88L-66,-112M-54,-104L-58,-118M30,-88L64,-106', 'bark', 5))
part('ice_lantern', Art().fill('M-30,6C-38,-20 -34,-60 -22,-72H22C34,-60 38,-20 30,6Z', 'ice2').fill('M-22,0C-28,-20 -26,-52 -16,-64H-4C-14,-46 -14,-18 -10,0Z', 'ice1', 0).fill('M0,-12C-12,-20 -8,-34 0,-48C8,-34 12,-20 0,-12Z', 'glow_lava', .6).fill('M0,-14C-5,-20 -3,-27 0,-34C3,-27 5,-20 0,-14Z', 'glow_hot', 0).stroke('M-18,-72C-14,-96 14,-96 18,-72', 'dark', 3))
def prow():
    """The dragon head of a longship, frozen where it stopped."""
    a = Art(); c = np.concatenate([curve((-220, 10), (-90, 10), (-10, -40), (0, -120)), curve((0, -120), (8, -190), (60, -210), (70, -176))[1:]]); a.poly([(-230, -56), (-120, -58), (-40, -84), (-16, -112), *c[23:3:-1], (-230, 14)], 'wood'); [a.line(path(curve((-226, y), (-120, y), (-44, y - 14), (-14 + k * 4, y - 46))), .7) for k, y in enumerate((-38, -20, -2))]; a.fill(taper(c[14:], np.linspace(24, 14, len(c) - 14)), 'cu3'); a.fill('M52,-196C62,-216 92,-212 104,-192L128,-186L104,-178L122,-166L92,-168C76,-164 58,-172 52,-196Z', 'cu3').ell(80, -193, 5, 5, 'gold', .6).fill('M56,-204C50,-222 58,-232 70,-236C66,-224 70,-214 76,-208Z', 'cu3', .8)
    for i in range(5): a.ell(-196 + i * 38, -50 - i * i * 1.2, 23, 23, ('red', 'gold', 'teal')[i % 3]).ell(-196 + i * 38, -50 - i * i * 1.2, 7, 7, 'steel', .7)
    return a
part('longship', prow())
part('spring_boots', Art().fill('M-40,-66H-6V-34C10,-32 22,-26 24,-12H-40Z', 'red').fill('M-44,-76H-2V-62H-44Z', 'cream', .8).stroke('M-30,-10L-8,-4L-30,2L-8,8L-30,14M0,-10L20,-4L0,2L20,8L0,14', 'steel', 5).fill('M-38,14H28V22H-38Z', 'dark', .7), motion=[squash(1.6, x=(1.02, .98), y=(.94, 1.05))])

# ---- behind the walls
part('far_ice_1', far(13, 'farice1', 'farice2', 4), period=12 * UNIT, weight=2.); part('far_ice_2', far(17, 'farice3', 'farice4', 5), period=12 * UNIT, weight=1.6)
def berg(): a = Art(); a.poly([(-300, 30), (-250, -60), (-190, -90), (-150, -170), (-90, -210), (-40, -180), (-10, -100), (60, -120), (110, -60), (190, -50), (230, 30)], 'ice2'); a.poly([(-90, -210), (-40, -180), (-10, -100), (60, -120), (110, -60), (190, -50), (230, 30), (20, 30), (-30, -60)], 'ice3', 0); a.poly([(-250, -60), (-190, -90), (-150, -170), (-90, -210), (-110, -90), (-190, 30), (-300, 30)], 'ice1', 0); return a.line('M-90,-210L-30,-60L20,30M-150,-170L-110,-90L-190,30M60,-120L40,-40', .7)
part('iceberg', berg(), motion=[bob(.1, .05, 6.8, 11), sway(.8, 8.3)])

# ---- an example room on the test map
def P(n, x, y, **k): place(S, n, x, y, **k)
for n, x, y, k in (('aurora_3', 9, 4.6, .3), ('aurora_1', 12.2, 4.2, .34), ('aurora_2', 17.5, 9.0, .36), ('iceberg', 11.5, 6.2, .45)): P(n, x, y, depth=k)
for n, x, y, k in (('far_ice_2', 0, 1.3, .55), ('far_ice_1', 0, 1.5, .72), ('far_ice_2', 0, 7.7, .55), ('far_ice_1', 0, 7.9, .72)): P(n, x, y, depth=k, repeat=True)
for n, x, y in (('icicles_2', 6.7, 4.0), ('icicles_3', 8.1, 4.0), ('icicles_1', 11.6, 4.0), ('icicles_3', 12.7, 4.0), ('icicles_1', 5.4, 5.0), ('basalt_hung', 18.4, 6.97), ('basalt_hung', 21.2, 6.97), ('lantern', 0, 0)): n in PARTS and P(n, x, y)
P('turf_house', 6.6, 7.0, scale=.8); P('ice_lantern', 8.15, 7.0, scale=.8); P('cairn', 5.15, 7.02, scale=.7); P('snow_bank_2', 5.5, 7.03); P('ice_shards_2', 13.9, 7.0, scale=.9); P('snow_bank_1', 12.9, 7.03)
for i, (x, q) in enumerate(((11.75, .62), (12.55, .58))): t = f'pen{i}'; P('penguin', x, 7.0, scale=q, tag=t); [P('penguin_flipper', x + s * .27 * q, 7.0 - .88 * q, scale=q, parent=t, flip=s > 0, phase=.2 + .1 * i) for s in (-1, 1)]
P('penguin_chick', 12.13, 7.0, scale=.55); P('lava_fall', 19.2, 6.97, scale=1.); P('lava_splash', 19.2, 10.98)
P('basalt_2', 21.2, 11.05, scale=.8); P('steam_vent', 17.0, 11.0, scale=.9); P('puffin', 20.0, 11., scale=.7, tag='puf'); P('puffin_wing', 20.02, 10.72, scale=.7, parent='puf'); P('sled', 18.4, 11., scale=.8); P('basalt_1', 15.6, 11.05); P('ammonite', 16.4, 6.0); P('whale_bones', 9.5, 9.4, scale=.7); P('ice_shards_3', 14.6, 11.0)
for i in range(12): P(f'snowflake_{i%3+1}', 5 + i * 1.45, 4.6 + (i * 37 % 10) / 4, scale=.4)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
