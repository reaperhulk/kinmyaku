"""Layer 4, Red Earth: Australia, Madagascar, Botswana and Tanzania. Usage: red_earth.py OUTDIR [PART ...]"""
from parts import *
from cedar_roots import blob, path, far, old_root, arc
PARTS.clear(); PLACES.clear(); S = 'red_earth'
def limb(p, w0, w1): return taper(curve(*p), np.linspace(w0, w1, 24))

# ---- Australia
def kangaroo():
    """Standing upright, with a joey's pouch. The head, tail and joey are separate parts."""
    a = Art(); a.fill('M-20,-24C-34,-10 -36,2 -30,6H42C50,4 48,-6 38,-8L8,-14Z', 'roo2')
    a.fill('M-6,-176C20,-178 34,-160 34,-136C36,-110 30,-86 26,-66C40,-50 38,-26 20,-12C-6,-2 -46,-8 -58,-34C-66,-60 -50,-92 -36,-116C-28,-136 -26,-170 -6,-176Z', 'roo').fill('M20,-168C34,-160 36,-130 32,-106C28,-84 28,-72 24,-60C10,-70 8,-96 12,-120C14,-140 12,-156 20,-168Z', 'roo1', 0)
    a.fill('M-34,-64C-56,-50 -58,-20 -38,-10C-14,-4 10,-14 14,-34C14,-56 -10,-74 -34,-64Z', 'roo').fill('M-30,-14C-40,-8 -44,2 -38,6H36C44,4 42,-6 32,-8L-2,-14Z', 'roo2', .9).line('M-28,-52C-12,-56 2,-48 6,-34M-40,-30q10,16 30,14', .6)
    a.fill('M2,-66C6,-54 26,-54 30,-66C34,-44 26,-34 14,-34C4,-36 0,-50 2,-66Z', 'roo1', .8)
    return a.fill(limb(((14, -136), (34, -124), (44, -112), (52, -92)), 17, 8), 'roo', .9).fill('M46,-96L62,-88L58,-78L48,-84Z', 'roo2', .7)
part('kangaroo', kangaroo(), motion=[squash(2.9, y=(.99, 1.012))])
part('kangaroo_tail', Art().fill(limb(((0, 0), (-44, 26), (-86, 34), (-146, 24)), 34, 9), 'roo').fill(limb(((0, -6), (-44, 18), (-86, 27), (-140, 21)), 9, 3), 'roo1', 0), motion=[bend(.035, 3.7, 1.8, axis='x')], gust=True)
part('kangaroo_head', Art().fill('M-10,-34C-26,-54 -26,-84 -14,-96C0,-84 6,-58 2,-34ZM6,-36C2,-58 12,-84 26,-90C32,-72 26,-48 16,-32Z', 'roo').fill('M-10,-42C-18,-58 -18,-76 -13,-84C-4,-72 -2,-56 -4,-42Z', 'blush', 0).fill('M-18,22C-20,-8 -18,-32 2,-38C24,-40 34,-24 52,-12C62,-4 58,8 46,8C32,10 22,10 18,22L24,56H-30Z', 'roo').fill('M58,-2C58,8 50,9 46,8C32,10 20,8 14,14C18,0 36,2 58,-2Z', 'roo1', 0).ell(16, -20, 4, 5, 'dark', 0).ell(55, -9, 5, 4.4, 'dark', 0), (-4, 22), motion=[sway(4.5, 3.3)])
part('joey', Art().fill('M-14,20C-16,0 -8,-10 2,-10C14,-10 18,4 16,20Z', 'roo').fill('M-10,-8C-20,-20 -20,-34 -14,-40C-6,-34 -4,-20 -4,-10ZM2,-10C2,-24 8,-34 14,-36C18,-26 14,-14 8,-8Z', 'roo', .8).fill('M-12,2C-14,-12 10,-16 16,-6C24,0 28,6 22,10C10,14 -10,14 -12,2Z', 'roo', .8).ell(8, -2, 3, 3.6, 'dark', 0).ell(23, 5, 2.8, 2.6, 'dark', 0), (0, 20), motion=[bob(0, .05, 5.2), sway(5, 2.3)])
def kookaburra():
    a = Art(); a.fill('M-32,-6L-74,16L-66,26L-22,10Z', 'seal').line('M-62,12l8,10M-50,6l8,10', .8); a.fill('M-34,2C-40,-24 -22,-50 6,-52C30,-50 34,-24 22,-4C10,14 -22,16 -34,2Z', 'cream').fill('M-38,4C-40,-22 -26,-44 -4,-44C-2,-24 -8,-6 -30,14Z', 'seal', .8).stroke('M-30,-14l12,-6M-30,-4l16,-8', 'teal', 5); a.fill('M-12,-52C-18,-86 12,-98 32,-84C44,-74 42,-52 24,-46C10,-42 -8,-42 -12,-52Z', 'cream').fill('M-12,-60C-14,-88 14,-98 32,-84C20,-84 6,-80 -4,-62ZM10,-68C20,-74 32,-74 40,-66C30,-62 18,-60 8,-62Z', 'seal', 0).fill('M38,-74L84,-62L38,-52Z', 'dark', .9).fill('M40,-61L82,-61L38,-52Z', 'cream2', 0).ell(26, -72, 3.6, 3.6, 'dark', 0)
    return a.stroke('M-6,10V20M8,8V20', 'dry2', 5)
part('kookaburra', kookaburra(), (0, 20), motion=[sway(3.4, 2.7), squash(1.35, y=(.985, 1.02))])
def echidna():
    a = Art(); a.fill('M52,-22C72,-22 84,-12 98,-8L98,-3C82,-2 62,0 48,2Z', 'seal'); r = random.Random(4)
    for ring, L in ((1.0, 24), (.78, 24), (.55, 22), (.32, 20)):
        for t in np.linspace(3.25, 6.15, int(20 * ring + 6)): x, y = 58 * ring * math.cos(t), 54 * ring * math.sin(t); q = t - .28; a.fill(taper([(x, y), (x + L * math.cos(q), y + L * math.sin(q))], [8, 1.5]), 'dry1' if r.random() > .45 else 'dry2', .6)
        a.fill('M' + 'L'.join(f'{58*ring*math.cos(t):.1f},{54*ring*math.sin(t):.1f}' for t in np.linspace(3.14, 6.28, 24)) + 'Z', 'seal', 0)
    return a.fill('M-46,-2L-50,8H-26L-22,0ZM24,0L20,8H46L44,-2Z', 'bark2', .8).ell(62, -13, 3, 3, 'dark', 0).ell(63, -14, 1, 1, 'white', 0)
part('echidna', echidna(), (0, 8), motion=[bob(.35, .01, .55, 9.5), sway(1.5, .55)])
def gum(seed, L, n):
    """A eucalyptus branch that hangs down, with sickle leaves and pale gum flowers."""
    r = random.Random(seed); a = Art(); c = curve((0, -10), (12, L * .3), (-20, L * .6), (8, L), n=40); a.fill(taper(c, np.linspace(9, 2, 40)), 'roo1', .7)
    for i in range(n):
        k = 4 + int(35 * (i + .5) / n); s = 1 if i % 2 else -1; x, y = c[k]; q = r.uniform(46, 74); g = s * r.uniform(.35, .85); e = (x + q * math.sin(g), y + q * math.cos(g)); m = (x + q * .7 * math.sin(g) + s * 10, y + q * .35); a.fill(lock((x, y), m, m, e, 15), ('leaf2', 'pine2', 'leaf')[i % 3], .8).line(path(curve((x, y), m, m, e)[2:20:3]), .35)
        if i % 4 == 1: a.ell(x + s * 8, y + 4, 8, 8, 'red_e1', .6).ell(x + s * 8, y + 4, 3, 3, 'gold1', 0)
    return a
for i, (L, n) in enumerate(((120, 9), (190, 14))): part(f'gum_branch_{i+1}', gum(i + 3, L, n), motion=[bend(.07, 3.9 + .7 * i, 1.5, .15)], gust=True)
def windpump():
    a = Art(); a.stroke('M-60,4L-9,-330M60,4L9,-330M0,4V-330', 'iron2', 6); [a.stroke(f'M{-60+51*k},{4-334*k}L{60-51*q},{4-334*q}M{60-51*k},{4-334*k}L{-60+51*q},{4-334*q}M{-60+51*q},{4-334*q}H{60-51*q}', 'iron2', 3) for k, q in ((0, .28), (.28, .54), (.54, .78))]; a.fill('M-15,-344H15V-326H-15Z', 'iron1')
    return a.fill('M8,-342L60,-352L124,-376V-294L60,-318L8,-330Z', 'red')
part('windpump', windpump()); w = Art(); [w.fill('M-3,-14L-13,-76H11L5,-14Z', ('iron1', 'cream')[i % 2], .8) and None for i in range(0)]
for i in range(14): w.add(Art().fill('M-3,-14L-15,-78L9,-74L5,-14Z', ('iron1', 'cream')[i % 2], .8), 0, 0, 1, False, i * 360 / 14)
part('windpump_wheel', w.ell(0, 0, 13, 13, 'iron2').ell(0, 0, 5, 5, 'red', .6), motion=[spin(38)], gust=True)
def dugout():
    """An opal miner's front door cut into the hill, with a tin porch. The name over the door is FINN'S CLAIM."""
    a = Art(); a.fill('M-160,6V-150C-150,-200 -80,-226 0,-226C80,-226 150,-200 160,-150V6Z', 'red_e1').fill('M100,6C112,-60 108,-130 84,-206C124,-196 154,-176 160,-150V6Z', 'red_e', 0).line('M-140,-140q30,-14 56,-4M-130,-60q18,-8 36,0M112,-90q20,-8 34,2M-60,-206q30,-10 62,-6', .6)
    a.fill('M-40,4V-118H34V4Z', 'glow_paper').fill('M-28,4V-104H4V4Z', 'glow_core', 0).fill('M34,4V-118H48V4ZM-54,4V-118H-40V4Z', 'wood', .9); [a.stroke(f'M{x},-116V4', 'red', 5) for x in range(-34, 34, 13)]
    a.fill('M62,-96H116V-52H62Z', 'glow_paper').stroke('M89,-96V-52M62,-74H116', 'wood', 4).fill('M56,-50H122V-42H56Z', 'wood', .8)
    a.fill('M-116,-128L-98,-164H98L118,-128Z', 'iron1'); [a.line(f'M{-108+x*1.86},-130L{-92+x*1.64},-162', .5) for x in range(6, 116, 9)]; a.fill('M-108,4V-128H-98V4ZM98,-128H108V4H98Z', 'wood', .9)
    a.fill('M-74,-206H74V-172H-74Z', 'cream', .9); x = -62
    for ch in "FINN'S CLAIM":
        G_ = dict(F='M0,14V0H8M0,7H6', I='M2,0V14', N='M0,14V0L8,14V0', S='M8,1Q0,-2 0,4Q1,7 4,7Q8,8 8,11Q7,15 0,13', C='M8,1Q0,-2 0,7Q0,16 8,13', L='M0,0V14H7', A='M0,14L4,0L8,14M2,9H6', M='M0,14V0L5,9L10,0V14'); G_["'"] = 'M1,0V4'
        if ch in G_: a.items.append(('stroke', G_[ch], 'dark', 2.6, f'translate({x} -196)'))
        x += {'I': 7, "'": 5, 'M': 14, ' ': 7}.get(ch, 12)
    return a
part('dugout', dugout()); part('miner_lamp', Art().stroke('M0,-10V22', 'dark', 3).stroke('M-19,62C-28,30 28,30 19,62', 'iron2', 4).fill('M-14,34H14L18,44H-18Z', 'iron2').fill('M-17,46C-25,60 -25,74 -17,86H17C25,74 25,60 17,46Z', 'glow_paper').fill('M0,82C-9,78 -7,66 0,54C7,66 9,78 0,82Z', 'glow_core', 0).stroke('M-22,66H22', 'iron2', 2.6).fill('M-23,86H23V104H-23Z', 'red').fill('M-23,97H23V104H-23Z', 'red2', 0), motion=[sway(3.2, 4.0)], gust=True)
def windlass():
    a = Art(); a.fill('M-78,4L-62,-104H-50L-40,4H-50L-57,-70L-66,4ZM78,4L62,-104H50L40,4H50L57,-70L66,4Z', 'wood').fill('M-68,-94H72V-78H-68Z', 'cu2').fill('M72,-91H92V-62H102V-54H84V-82H72Z', 'iron2', .9); [a.line(f'M{x},-95V-77', .8) for x in range(-24, 28, 7)]; return a.fill('M-84,4V-8H84V4Z', 'cu3', .9)
part('windlass', windlass()); part('windlass_bucket', Art().stroke('M0,-10V64', 'dry1', 4).stroke('M-20,88C-20,56 20,56 20,88', 'iron2', 4).fill('M-24,86H24L18,128H-18Z', 'iron1').fill('M6,86H24L18,128H4Z', 'iron2', 0).ell(-10, 84, 9, 7, 'glow_opal1', .7).ell(8, 83, 9, 7, 'glow_opal2', .7), motion=[sway(2.8, 3.4)], gust=True)
part('road_sign', Art().fill('M-5,4L-4,-124H5L6,4Z', 'iron2').poly([(0, -212), (56, -156), (0, -100), (-56, -156)], 'gold').line('M0,-203L47,-156L0,-109L-47,-156Z', .9).fill('M-34,-138C-24,-134 -16,-138 -10,-148C-6,-164 8,-168 14,-176L12,-188L18,-180L22,-190L23,-178L32,-172L30,-168L20,-168C18,-158 16,-152 10,-148L18,-146L16,-142L6,-143C2,-138 4,-134 12,-133L10,-129L-6,-131C-10,-136 -14,-136 -20,-132C-26,-128 -34,-132 -34,-138Z', 'dark', 0))
def termites(seed, w, h):
    r = random.Random(seed); a = Art(); P = [(0, 1.), (-.42, .66), (.40, .74), (-.72, .34), (.70, .40)]
    for x, k in sorted(P, key=lambda p: -p[1]): b = w * .34; t = h * k; X = x * w * .62; a.fill(f'M{X-b},6C{X-b*.9},{-t*.4} {X-b*.5},{-t*.8} {X-b*.12},{-t}C{X+b*.2},{-t*1.02} {X+b*.6},{-t*.6} {X+b},6Z', 'red_e').fill(f'M{X-b*.8},4C{X-b*.7},{-t*.4} {X-b*.36},{-t*.78} {X-b*.1},{-t*.94}C{X-b*.1},{-t*.6} {X-b*.3},{-t*.3} {X-b*.3},4Z', 'red_e1', 0).line(f'M{X+b*.1},{-t*.8}q{b*.3},{t*.2} {b*.2},{t*.4}M{X-b*.1},{-t*.5}q{b*.2},{t*.1} {b*.1},{t*.3}', .6)
    return a
part('termite_mound_1', termites(1, 90, 150)); part('termite_mound_2', termites(5, 130, 250))

# ---- opal
def opal(seed, n, R):
    """Nodules of ironstone split open to show opal. The bright patches are separate colours that glow."""
    r = random.Random(seed); a = Art()
    for i in range(n):
        x = (i - (n - 1) / 2) * R * 1.25; q = R * r.uniform(.75, 1.05); y = -q * .72; b = blob(seed * 7 + i, q, q * .82, .12); a.poly(b + [x, y], 'cu3').poly(b * [.8, .76] + [x - q * .04, y - q * .04], 'glow_opal1', .9)
        for k in range(18):
            g = k * 2.4 + r.uniform(-.3, .3); d = q * .62 * math.sqrt((k + .5) / 18); u, v = x - q * .04 + d * math.cos(g), y - q * .04 + d * .92 * math.sin(g); h = q * r.uniform(.10, .19); t = r.uniform(0, 6.28); a.poly([(u + h * w * math.cos(t + e), v + h * w * math.sin(t + e)) for e, w in zip(np.linspace(0, 5.2, 6), (1, .7, 1.15, .8, 1.05, .65))], ('glow_opal2', 'glow_opal3', 'white', 'glow_sun', 'glow_opal3', 'glow_opal2')[k % 6], .25)
        a.stroke(f'M{x-q*.56},{y-q*.18}C{x-q*.46},{y-q*.46} {x-q*.2},{y-q*.58} {x+q*.06},{y-q*.60}', 'white', q * .05)
    return a
for i, (n, R) in enumerate(((1, 44), (3, 34))): part(f'opal_{i+1}', opal(i + 2, n, R))
part('opal_big', opal(9, 1, 92))

# ---- Madagascar
def baobab():
    """The great bottle tree. Its branches are separate so that they can stir."""
    a = Art(); a.fill('M-150,8C-104,-4 -96,-60 -98,-150C-100,-260 -84,-330 -62,-392H66C88,-326 100,-250 98,-150C96,-60 108,-6 156,8Z', 'roo1').fill('M34,-392H66C88,-326 100,-250 98,-150C96,-60 108,-6 156,8H84C54,-20 48,-90 56,-180C62,-270 54,-330 34,-392Z', 'roo', 0)
    for k in (-.72, -.42, -.10, .22, .5, .78): a.line(f'M{k*150},4C{k*92},-40 {k*98},-150 {k*96},-220C{k*92},-300 {k*66},-350 {k*62},-386', .55)
    for y in (-330, -262, -196, -128, -70): a.line(f'M{-88+abs(y+190)*.05},{y}q20,7 44,3M{20},{y-24}q26,8 54,0', .5)
    a.fill('M-16,8V-40C-16,-62 20,-62 20,-40V8Z', 'crust2', .9); return a
part('baobab', baobab())
def crown(seed, flip):
    r = random.Random(seed); a = Art()
    for g, L in ((-1.2, 150), (-.75, 190), (-.3, 170), (.05, 130)):
        x, y = L * math.sin(-g), -L * math.cos(g) * .62; a.fill(limb(((0, 10), (x * .3, -20), (x * .8, y * .6), (x, y)), 26, 5), 'roo', .9)
        for j in range(3): t = (j - 1) * .7; u, v = x + 40 * math.sin(-g + t), y - 28 * math.cos(g + t); a.fill(limb(((x * .8, y * .8), (x, y), (x, y), (u, v)), 7, 2), 'roo', .7); a.poly(blob(seed + j + int(L), 38, 17, .14) + [u, v - 7], ('leaf', 'pine2', 'leaf2')[j], .8); a.line(f'M{u-20:.0f},{v-9:.0f}q8,-8 16,0q8,-8 16,0', .45)
    return a
part('baobab_crown_1', crown(2, 1), motion=[sway(1.3, 6.1)], gust=True); part('baobab_crown_2', crown(5, 1), motion=[sway(1.6, 5.3)], gust=True)
def put_baobab(x, y, s, tag):
    u = s / UNIT; [place(S, f'baobab_crown_{1+(i%2)}', x + dx * u, y - 384 * u, scale=s * q, flip=fl, parent=tag) for i, (dx, fl, q) in enumerate(((34, False, 1), (-30, True, 1), (0, True, .8)))]; place(S, 'baobab', x, y, scale=s, tag=tag)
def broot(pts, w0, w1, seed):
    a = old_root(pts, w0, w1, seed, 2); a.items = [(k, d, dict(bark='roo', root='roo1', bark2='roo2').get(c, c), w, t) for k, d, c, w, t in a.items]; return a
part('baobab_root_1', broot([(0, -14), (16, 60), (-50, 120), (-20, 200), (0, 250), (-40, 300), (-20, 360)], 64, 7, 3), motion=[bend(.025, 6.6, 2)], gust=True)
part('baobab_root_2', broot([(0, -14), (-20, 50), (40, 90), (26, 160), (18, 200), (50, 226), (44, 280)], 44, 5, 6), motion=[bend(.03, 5.7, 2)], gust=True)
part('baobab_root_arch', broot([(-170, 12), (-190, -120), (-70, -170), (10, -130), (90, -96), (150, -90), (180, 14)], 56, 34, 8))
def lemur():
    a = Art(); a.fill('M-24,4C-36,-30 -30,-66 -4,-78C22,-72 32,-38 26,4Z', 'lem').fill('M-4,-74C12,-66 16,-30 8,2H-10C-14,-30 -12,-60 -4,-74Z', 'cream', 0); a.fill(limb(((-14, -56), (-40, -40), (-46, -22), (-30, -12)), 15, 10), 'lem', .8).fill(limb(((16, -56), (40, -44), (44, -24), (28, -12)), 15, 10), 'lem2', .8)
    return a.fill('M-34,4C-46,-20 -26,-34 -12,-18L-8,4ZM34,4C46,-20 26,-34 12,-18L8,4Z', 'lem', .8).fill('M-40,8C-40,-2 -14,-2 -12,8ZM40,8C40,-2 14,-2 12,8Z', 'lem2', .7)
part('lemur', lemur(), motion=[squash(2.6, y=(.985, 1.018))])
part('lemur_head', Art().fill('M-22,-24C-34,-40 -30,-54 -20,-54C-12,-50 -8,-40 -8,-30ZM22,-24C34,-40 30,-54 20,-54C12,-50 8,-40 8,-30Z', 'cream').fill('M-26,-12C-26,-40 26,-40 26,-12C24,4 10,16 0,18C-10,16 -24,4 -26,-12Z', 'lem').fill('M-22,-10C-20,-28 -6,-26 0,-16C6,-26 20,-28 22,-10C18,4 8,14 0,16C-8,14 -18,4 -22,-10Z', 'cream', 0).fill('M-20,-12C-18,-24 -4,-22 -4,-10C-6,0 -18,0 -20,-12ZM20,-12C18,-24 4,-22 4,-10C6,0 18,0 20,-12Z', 'dark', 0).ell(-11, -11, 5.4, 5.8, 'glow_sun', 0).ell(11, -11, 5.4, 5.8, 'glow_sun', 0).ell(-11, -11, 2.4, 2.8, 'dark', 0).ell(11, -11, 2.4, 2.8, 'dark', 0).fill('M-7,6C-6,0 6,0 7,6C4,14 -4,14 -7,6Z', 'dark', 0), (0, 14), motion=[sway(6, 3.7)])
def ringtail():
    a = Art(); c = curve((0, 0), (52, 10), (70, -90), (30, -150), n=46); w = np.interp(np.linspace(0, 1, 46), [0, .5, .9, 1], [14, 24, 22, 6]); a.fill(taper(c, w), 'cream')
    for i in range(3, 44, 6): a.fill(taper(c[i:i + 4], w[i:i + 4]), 'hair', .4)
    return a
part('lemur_tail', ringtail(), motion=[bend(.10, 2.9, 1.4, .2), sway(3, 4.3)], gust=True)
def chameleon():
    a = Art(); c = arc(-78, 6, 1, 1, 0, 1); t = np.linspace(0, 3.6 * math.pi, 70); r = 30 * (1 - t / (3.9 * math.pi)); sp = np.stack([-80 - r * np.sin(t), 4 + 30 - 30 - r * np.cos(t) + 0], 1); a.fill(taper(sp[::-1], np.linspace(5, 13, 70)), 'cham', .9)
    a.fill('M-84,-34C-60,-56 -20,-74 20,-62C34,-56 40,-46 38,-30C20,-8 -30,-2 -60,-14C-74,-20 -84,-28 -84,-34Z', 'cham').fill('M-70,-22C-40,-10 10,-10 36,-30C24,-6 -30,2 -60,-14Z', 'cham1', 0); [a.fill(f'M{x-6},{y}C{x-4},{y+14} {x+2},{y+24} {x+4},{y+30}C{x+10},{y+20} {x+8},{y+8} {x+6},{y-2}Z', 'cham1', 0) for x, y in ((-50, -48), (-24, -56), (4, -58))]; a.line('M-66,-46l4,-6l5,2l4,-7l6,2l4,-7l7,2l5,-6l7,2l6,-5l7,3l7,-3l6,4', .6)
    for x in (-44, 14): a.fill(limb(((x, -20), (x - 14, -6), (x + 12, 0), (x + 4, 18)), 11, 8), 'cham2', .8)
    return a.fill('M22,-54C28,-84 52,-88 58,-72C74,-60 92,-48 88,-38C78,-28 44,-24 30,-32Z', 'cham').fill('M88,-40C78,-28 44,-24 30,-32C48,-36 70,-38 88,-40Z', 'cham1', 0).line('M88,-42Q66,-40 48,-46', .7)
part('chameleon', chameleon(), (0, 16), motion=[sway(2.6, 2.2), bob(.03, 0, 2.2)]); part('chameleon_eye', Art().ell(0, 0, 13, 12, 'cham1').ell(4, 1, 4.4, 4.4, 'dark', 0).ell(5, 0, 1.4, 1.4, 'white', 0), motion=[bob(.012, .02, 2.3, 3.7)])

# ---- Botswana
def meerkat(look):
    a = Art(); a.fill(limb(((-10, -4), (-36, 4), (-52, 0), (-70, 6)), 9, 4), 'roo2', .8).fill('M-20,6C-28,-20 -20,-70 -10,-104H12C24,-70 26,-20 20,6Z', 'dry1').fill('M-6,-96C-10,-60 -10,-20 -6,2H10C14,-24 14,-64 8,-96Z', 'cream', 0).fill('M-24,8C-22,-2 -2,-2 0,8ZM4,8C6,-2 24,-2 26,8Z', 'dry2', .8).fill(limb(((-12, -86), (-20, -66), (-14, -52), (-2, -50)), 9, 6), 'dry', .7).fill(limb(((14, -86), (22, -66), (16, -50), (4, -48)), 9, 6), 'dry', .7)
    return a.line('M-18,-40q6,4 10,2M-20,-24q6,4 12,2', .5)
part('meerkat', meerkat(1), motion=[squash(1.7, y=(.985, 1.015))])
part('meerkat_head', Art().ell(-15, -20, 7, 7, 'roo2', .8).fill('M-18,2C-22,-22 -8,-34 4,-32C18,-30 22,-20 38,-12C42,-6 36,-2 28,0C16,6 -8,14 -18,2Z', 'dry1').fill('M4,-22C10,-28 20,-24 20,-16C14,-10 4,-12 4,-22Z', 'seal', 0).ell(13, -18, 3, 3.4, 'dark', 0).ell(14, -19, 1, 1, 'white', 0).ell(38, -10, 4, 3.6, 'dark', 0), (0, 4), motion=[sway(9, 4.1), bob(0, .012, 1.7)])
def elephant():
    a = Art(); [a.fill(f'M{x-24},-110C{x-24},-60 {x-22},-30 {x-22},4H{x+20}C{x+20},-30 {x+24},-60 {x+26},-110Z', 'ele2') for x in (-62, 52)]
    a.fill('M-128,-120C-134,-190 -80,-222 -10,-218C60,-224 108,-190 110,-130C112,-90 104,-50 106,6H60C60,-24 58,-50 50,-66C10,-56 -40,-56 -66,-68C-72,-44 -70,-20 -70,6H-116C-116,-30 -128,-80 -128,-120Z', 'ele')
    a.fill('M50,-66C10,-56 -40,-56 -66,-68C-72,-44 -70,-20 -70,6H-86C-86,-30 -92,-66 -80,-84C-40,-72 30,-74 62,-92C86,-100 78,-40 80,6H60C60,-24 58,-50 50,-66Z', 'ele2', 0).fill('M-116,-150C-104,-196 -60,-210 -10,-208C30,-210 60,-202 78,-186C40,-198 -10,-198 -50,-188C-84,-180 -100,-166 -116,-150Z', 'ele1', 0)
    [a.line(f'M{x-22},2q7,-9 14,0q7,-9 14,0q7,-9 14,0', .6) for x in (-92, 84)]; a.fill(limb(((-124, -150), (-144, -130), (-142, -100), (-140, -70)), 7, 4), 'ele2', .8).fill('M-144,-72L-136,-72L-134,-50L-146,-50Z', 'dark', .5); return a.line('M-108,-124q8,16 26,20M-102,-54q10,5 22,1M66,-48q10,5 22,1M-104,-40q8,4 16,1M70,-34q8,4 16,1', .55)
part('elephant', elephant(), motion=[squash(4.2, y=(.994, 1.008))])
def ehead(): a = Art(); a.fill('M-30,-40C-20,-74 40,-82 62,-46C72,-20 70,6 56,24L10,40C-20,30 -36,-10 -30,-40Z', 'ele').fill('M34,26C44,34 62,46 88,40C86,50 60,56 30,40Z', 'cream', .8).ell(38, -22, 4, 5, 'dark', 0); return a.line('M28,-34q10,-6 20,-1M52,-2q8,2 14,-2', .6)
part('elephant_head', ehead(), (-20, 0), motion=[sway(2.2, 4.2)])
c = curve((0, -10), (22, 40), (20, 84), (34, 122), n=30); q = Art().fill(taper(c, np.linspace(40, 15, 30)), 'ele'); [q.line(f'M{c[i][0]-14+i*.3:.0f},{c[i][1]:.0f}q12,6 {27-i*.6:.0f},0', .5) for i in range(3, 28, 3)]; part('elephant_trunk', q, motion=[bend(.14, 3.4, 1.5, .15)], gust=True)
part('elephant_ear', Art().fill('M6,-52C-30,-74 -78,-60 -80,-20C-82,20 -62,56 -40,64C-24,50 0,30 8,4Z', 'ele1').fill('M-2,-40C-30,-52 -62,-44 -64,-16C-66,10 -52,38 -40,46C-26,34 -6,18 0,-4Z', 'blush', 0).line('M-12,-30C-34,-30 -48,-16 -50,8M-14,-14C-30,-10 -36,4 -38,20', .5), motion=[sway(6, 3.0), squash(3.0, x=(.90, 1.04))], gust=True)
def put_elephant(x, y, s, tag, flip=False):
    u = s / UNIT; f_ = -1 if flip else 1; place(S, 'elephant', x, y, scale=s, tag=tag, flip=flip); place(S, 'elephant_trunk', x + f_ * 152 * u, y - 140 * u, scale=s, parent=tag, flip=flip); place(S, 'elephant_head', x + f_ * 86 * u, y - 164 * u, scale=s, parent=tag, flip=flip); place(S, 'elephant_ear', x + f_ * 106 * u, y - 168 * u, scale=s, parent=tag, flip=flip)
def papyrus(seed, n):
    r = random.Random(seed); a = Art()
    for i in range(n):
        x = (i - (n - 1) / 2) * 24; h = r.uniform(120, 230); b = r.uniform(-20, 20); a.fill(limb(((x, 6), (x, -h * .4), (x + b, -h * .7), (x + b, -h)), 6, 3.5), 'pine2', .7)
        for k in range(13): g = -1.5 + 3. * k / 12; L = 34 * r.uniform(.85, 1.1); a.fill(taper([(x + b, -h), (x + b + L * .7 * math.sin(g), -h - L * .75 * math.cos(g)), (x + b + L * math.sin(g) * 1.1, -h - L * .8 * math.cos(g) + 7)], [4, 3, 1.5]), ('leaf2', 'leaf')[k % 2], .5)
        a.ell(x + b, -h, 4.5, 5.5, 'dry2', .6)
    return a
for i, n in enumerate((3, 5)): part(f'papyrus_{i+1}', papyrus(i + 3, n), motion=[bend(.07, 3.6 + .8 * i, 1.5)], gust=True)
part('dugout_canoe', Art().fill('M-190,-36C-140,-22 140,-22 190,-36C176,-6 140,4 100,6H-100C-140,4 -176,-6 -190,-36Z', 'cu3').fill('M-190,-36C-140,-22 140,-22 190,-36C184,-24 170,-20 150,-18C60,-10 -60,-10 -150,-18C-170,-20 -184,-24 -190,-36Z', 'cu2', .7).stroke('M-150,-4L60,-92', 'dry1', 6).line('M-120,-4q60,6 120,2M20,2q50,2 90,-6', .5))

# ---- Tanzania
def acacia():
    a = Art(); a.fill(limb(((0, 8), (-6, -80), (14, -130), (0, -190)), 34, 18), 'roo2'); [a.fill(limb(((2, -150), (x * .2, -190), (x * .7, -220), (x, -262)), 17, 6), 'roo2') for x in (-120, -50, 40, 126)]; return a.line('M-6,-10C-10,-60 4,-110 0,-150M8,-10C4,-60 14,-100 12,-140', .5)
part('acacia', acacia())
def canopy(seed, w):
    r = random.Random(seed); a = Art(); n = int(w / 26)
    for row, (y, c) in enumerate(((8, 'pine'), (-6, 'pine2'), (-22, 'leaf'))):
        for i in range(n): t = (i + .5 + .3 * (row % 2)) / n * 2 - 1; x = t * w * (.98 - .10 * row); a.poly(blob(seed + i + 40 * row, 32, 16, .12) + [x, y + 12 * t * t], c, .8)
    for i in range(n * 2): x = r.uniform(-.85, .85) * w; a.line(f'M{x:.0f},{r.uniform(-28, 4):.0f}q5,-6 10,0q5,-6 10,0', .45)
    return a
part('acacia_canopy_1', canopy(3, 130), motion=[bob(.02, .012, 4.7, 6.3), sway(.8, 5.1)], gust=True); part('acacia_canopy_2', canopy(8, 96), motion=[bob(.025, .012, 4.1, 5.7), sway(1, 4.6)], gust=True)
def put_acacia(x, y, s, tag, **k): u = s / UNIT; place(S, 'acacia', x, y, scale=s, tag=tag, **k); [place(S, f'acacia_canopy_{n}', x + dx * u, y + dy * u, scale=s, parent=tag, **k) for n, dx, dy in ((2, -84, -272), (2, 96, -276), (1, 4, -300))]
def spots(a, pts, s, seed): r = random.Random(seed); [a.poly(blob(seed + i, s * r.uniform(.8, 1.15), s * r.uniform(.75, 1), .2, 7) + [x, y], 'rust', 0) for i, (x, y) in enumerate(pts)]; return a
def giraffe():
    a = Art(); [a.fill(f'M{x-11},-150L{x-6},-70L{x-9},4H{x+9}L{x+6},-70L{x+12},-150Z', 'dry2') for x in (-50, 44)]; a.fill('M-80,-176C-76,-206 -20,-222 30,-236C60,-240 74,-214 70,-180C66,-150 30,-136 -10,-134C-50,-134 -82,-146 -80,-176Z', 'dry1'); [a.fill(f'M{x-13},-166L{x-7},-74L{x-10},6H{x+10}L{x+7},-74L{x+14},-166Z', 'dry1') for x in (-64, 56)]; a.fill('M-77,-176C-74,-203 -20,-219 30,-233C56,-237 71,-213 67,-180C66,-164 60,-152 40,-143C20,-138 -30,-137 -50,-142C-68,-148 -79,-160 -77,-176Z', 'dry1', 0)
    [a.fill(f'M{x-10},6H{x+10}V-6H{x-10}Z', 'seal', .7) for x in (-64, 56)]; spots(a, [(-58, -178), (-34, -192), (-10, -204), (16, -214), (42, -214), (-42, -158), (-16, -174), (10, -186), (36, -188), (56, -192), (-14, -148), (14, -158), (42, -160)], 12, 3); spots(a, [(-65, -128), (57, -130), (-65, -104), (57, -106)], 6, 5); return a.stroke('M-79,-182C-96,-160 -90,-130 -94,-110', 'dry2', 5).fill('M-99,-112H-89L-88,-88H-101Z', 'seal', .5)
part('giraffe', giraffe(), motion=[squash(4.6, y=(.995, 1.007))])
def gneck():
    a = Art(); c = curve((-10, 20), (20, -60), (44, -140), (60, -236), n=30); a.fill(taper(c + [-14, 0], np.linspace(30, 12, 30)), 'rust', .8).fill(taper(c, np.linspace(58, 26, 30)), 'dry1'); spots(a, [tuple(c[i] + [(-9, 8)[i // 4 % 2] * (1 - i / 60), 0]) for i in range(3, 28, 4)], 10, 9)
    a.fill('M46,-262L42,-284M66,-264V-286', 'dark', 0).stroke('M50,-262L46,-282M64,-264L66,-284', 'dry2', 5).ell(46, -284, 5, 5, 'seal', .6).ell(66, -286, 5, 5, 'seal', .6).fill('M44,-250L18,-262L42,-240Z', 'dry1', .8).fill('M42,-232C38,-256 52,-268 68,-264C88,-256 110,-242 124,-228C130,-216 118,-210 106,-214C90,-216 76,-214 66,-218Z', 'dry1').fill('M124,-228C130,-216 118,-210 106,-214C98,-215 92,-215 88,-215C96,-226 110,-232 124,-228Z', 'cream', 0).ell(74, -248, 4.4, 5, 'dark', 0).stroke('M68,-255L82,-254', 'dark', 2.4).line('M124,-219q-14,2 -24,-1', .7); return a
part('giraffe_neck', gneck(), (-10, 16), motion=[sway(3, 5.4)])
def nest(): a = Art().stroke('M0,-10V20', 'dry2', 4).fill('M-6,14C-34,24 -36,62 -22,76L-18,104H6L8,78C32,66 28,26 6,14Z', 'dry').ell(-7, 104, 11, 5, 'dark', .8); [a.line(f'M{-24+i*2},{34+i*13}q24,{8 if i%2 else -8} {46-i*4},2', .5) for i in range(4)]; return a.line('M-16,28q12,22 4,48M10,26q-8,24 0,44', .4)
part('weaver_nest', nest(), motion=[sway(4, 2.9)], gust=True); part('weaver_bird', Art().fill('M-20,2L-44,8L-24,-8Z', 'dry2', .8).fill('M-24,-2C-22,-22 0,-28 14,-24C24,-24 28,-14 24,-6C16,10 -14,12 -24,-2Z', 'glow_sun').fill('M10,-24C24,-28 32,-16 26,-8C18,-6 10,-12 10,-24Z', 'dark', 0).fill('M27,-16L40,-12L27,-8Z', 'dark', .7).ell(19, -17, 2.2, 2.2, 'red', 0), motion=[bob(.3, .06, 1.9, 4.6), sway(7, 1.9)])
def drum(): a = Art().fill('M-42,-92C-40,-50 -30,-30 -20,-24L-26,6H26L20,-24C30,-30 40,-50 42,-92Z', 'cu2').fill('M14,-92H42C40,-50 30,-30 20,-24L26,6H8L6,-24C14,-40 16,-70 14,-92Z', 'cu3', 0).ell(0, -92, 43, 12, 'cream'); a.stroke('M-41,-82L-30,-44L-18,-80L-6,-40L6,-80L18,-42L30,-80L34,-50', 'dry1', 3); return a.fill('M-26,-30C-10,-24 10,-24 26,-30L22,-20C8,-16 -8,-16 -22,-20Z', 'red', .7)
part('drum', drum())
for i, (c1, c2) in enumerate((('glow_opal3', 'hair'), ('orange', 'seal'))): part(f'butterfly_{i+1}', Art().fill('M0,-2C-12,-30 -38,-30 -34,-10C-30,2 -14,4 0,2C-14,6 -28,14 -20,24C-10,30 -2,14 0,4C2,14 10,30 20,24C28,14 14,6 0,2C14,4 30,2 34,-10C38,-30 12,-30 0,-2Z', c1).fill('M-34,-10C-36,-22 -28,-27 -20,-25C-28,-20 -28,-12 -24,-2ZM34,-10C36,-22 28,-27 20,-25C28,-20 28,-12 24,-2Z', c2, 0).fill('M-2.5,-10H2.5L2,16H-2Z', 'dark', .6), motion=[squash(.42, x=(.25, 1.05)), bob(.6, .28, 2.9, 7.7)])

# ---- bones in the rock
def sauropod():
    """A long-necked dinosaur lying in the rock as it fell."""
    a = Art(); c = np.concatenate([curve((-430, -20), (-330, -10), (-250, -110), (-130, -130), n=26), curve((-130, -130), (-20, -146), (70, -110), (150, -170), n=20)[1:], curve((150, -170), (220, -220), (270, -300), (360, -296), n=22)[1:]]); n = len(c)
    for i in range(8): x, y = c[27 + i * 2]; L = 104 * (1 - .10 * abs(i - 3)); a.fill(taper(curve((x, y), (x + 34, y + L * .3), (x + 30, y + L * .8), (x - 12, y + L)), np.linspace(11, 4, 24)), 'bone', .8)
    for hx, d in ((c[26], -26), (c[42], 24)): x, y = hx; a.fill(limb(((x, y), (x + d, y + 34), (x - d * .2, y + 60), (x + d * .3, y + 86)), 25, 18), 'bone').fill(limb(((x + d * .3, y + 84), (x + d * .7, y + 110), (x, y + 126), (x + d * .1, 24)), 17, 13), 'bone').fill(f'M{x+d*.1-14},22h28l12,14h-46Z', 'bone2', .8)
    for i, (x, y) in enumerate(c[:-1]): s = np.interp(i / n, [0, .35, .6, .97], [4, 12, 13, 6]); g = math.degrees(math.atan2(*(c[i + 1] - c[i])[::-1])); a.add(Art().fill(f'M{-s*.6},{-s*.8}H{s*.6}L{s*.75},0L{s*.6},{s*.8}H{-s*.6}L{-s*.75},0Z', 'bone', .7).fill(f'M{-s*.3},{-s*.7}L{-s*.5},{-s*1.7}L{s*.35},{-s*.7}Z', 'bone', .6), x, y, 1, False, g)
    return a.fill('M352,-310C368,-330 396,-326 408,-308C426,-302 444,-296 442,-286C424,-278 380,-276 360,-284C350,-292 348,-302 352,-310Z', 'bone').ell(382, -308, 9, 8, 'dark', .7).ell(420, -297, 4, 3, 'dark', 0).line('M372,-284L436,-286M384,-284v5M396,-284v5M408,-284v5M420,-284v5', .6)
part('dinosaur', sauropod()); part('egg_nest', Art().fill('M-76,8C-84,-16 -60,-26 -40,-22H44C62,-26 82,-14 76,8Z', 'dry2').add(Art().ell(-36, -26, 19, 26, 'cream').ell(38, -26, 19, 26, 'cream2').ell(0, -32, 21, 29, 'cream').stroke('M-12,-40l6,7l6,-8l6,9l5,-6', 'dark', 2.4).ell(-40, -34, 3, 3, 'ele2', 0).ell(-32, -20, 3, 3, 'ele2', 0).ell(42, -32, 3, 3, 'ele2', 0).ell(6, -50, 3, 3, 'ele2', 0)).fill('M-80,10C-70,-8 -30,-2 0,-4C30,-2 70,-8 80,10Z', 'dry', .9).line('M-60,2q20,-8 40,0M0,2q20,-6 44,2', .5))
part('paw_prints', Art().add(Art().ell(0, 0, 8, 7, 'red_e2', 0).ell(-8, -10, 3, 4, 'red_e2', 0).ell(-3, -14, 3, 4, 'red_e2', 0).ell(4, -14, 3, 4, 'red_e2', 0).ell(9, -9, 3, 4, 'red_e2', 0), -46, 8).add(Art().ell(0, 0, 8, 7, 'red_e2', 0).ell(-8, -10, 3, 4, 'red_e2', 0).ell(-3, -14, 3, 4, 'red_e2', 0).ell(4, -14, 3, 4, 'red_e2', 0).ell(9, -9, 3, 4, 'red_e2', 0), 0, -12, 1, False, 10).add(Art().ell(0, 0, 8, 7, 'red_e2', 0).ell(-8, -10, 3, 4, 'red_e2', 0).ell(-3, -14, 3, 4, 'red_e2', 0).ell(4, -14, 3, 4, 'red_e2', 0).ell(9, -9, 3, 4, 'red_e2', 0), 48, 6))

# ---- the mirror lamp and its light puzzles
part('mirror_lamp', Art().fill('M-34,6H34L24,-10H-24Z', 'brass2').fill('M-6,-10V-34H6V-10Z', 'brass').fill('M-26,-34H26L20,-26H-20Z', 'brass1', .8).fill('M-20,-36C-28,-52 -24,-70 0,-86C24,-70 28,-52 20,-36Z', 'glow_paper').fill('M0,-38C-10,-42 -8,-56 0,-70C8,-56 10,-42 0,-38Z', 'glow_core', 0).fill('M-34,-104C-52,-80 -52,-48 -34,-26C-40,-50 -40,-80 -34,-104Z', 'steel').stroke('M-14,-88C-10,-108 10,-108 14,-88', 'brass2', 4))
part('mirror_stand', Art().fill('M-40,6C-34,-8 -14,-12 -8,-20V-58H8V-20C14,-12 34,-8 40,6Z', 'brass2').stroke('M-46,-104C-46,-44 46,-44 46,-104', 'brass', 7).ell(-46, -106, 7, 7, 'gold', .8).ell(46, -106, 7, 7, 'gold', .8))
part('mirror', Art().ell(0, 0, 42, 42, 'gold').ell(0, 0, 34, 34, 'ag2').fill('M-24,-24A34,34 0 0,1 10,-32L-32,10A34,34 0 0,1 -24,-24Z', 'white', 0).fill('M22,-26L30,-16L-16,30L-26,22Z', 'ag1', 0))
def sun_disc(lit):
    a = Art(); [a.add(Art().fill('M-8,-46L0,-74L8,-46Z', 'glow_sun' if lit else 'dry2', .8), 0, -84, 1, False, i * 30) for i in range(12)]; a.fill('M-30,6L-20,-30H20L30,6Z', 'red_e2'); a.ell(0, -84, 48, 48, 'glow_sun' if lit else 'dry2').ell(0, -84, 36, 36, 'glow_core' if lit else 'dry', .8); return a.stroke('M-16,-90q5,-6 10,0M6,-90q5,-6 10,0M-12,-74q12,10 24,0' if lit else 'M-16,-90h10M6,-90h10M-8,-70h16', 'cu3', 3.4)
part('sun_disc_dim', sun_disc(False)); part('sun_disc_lit', sun_disc(True), motion=[squash(3.2, x=(.99, 1.012), y=(.99, 1.012))])
part('sun_door', Art().fill('M-70,6V-272H70V6Z', 'red_e').fill('M34,6V-272H70V6Z', 'red_e2', 0).fill('M-70,-272H70V-250H-70ZM-70,-12H70V6H-70Z', 'red_e1', .8).ell(0, -134, 44, 44, 'dry2').ell(0, -134, 32, 32, 'red_e1', .8).stroke('M0,-250V-184M0,-84V-12M-60,-134H-48M48,-134H60', 'dry1', 5).line('M-54,-230q20,-8 34,0M20,-40q16,-8 34,0', .6))

# ---- grass, stone and dust
def tuft(seed, n, h):
    r = random.Random(seed); a = Art()
    for i in sorted(range(n), key=lambda i: r.random()): t = (i / (n - 1)) * 2 - 1; L = h * (1 - .45 * abs(t)) * r.uniform(.75, 1.1); a.fill(limb(((t * 16, 6), (t * 22, -L * .4), (t * L * .5, -L * .8), (t * L * .85, -L * (.98 - .3 * abs(t)))), 7, 1.2), ('dry', 'dry1', 'dry2')[i % 3], .6)
    return a
for i, (n, h) in enumerate(((11, 60), (17, 92), (13, 130))): part(f'dry_grass_{i+1}', tuft(i + 2, n, h), motion=[bend(.05 + .02 * i, 2.9 + .5 * i, 1.5)], gust=True)
def fang(seed, n, up=False):
    r = random.Random(seed); a = Art(); s = -1 if up else 1
    for i in sorted(range(n), key=lambda i: r.random()): x = (i - (n - 1) / 2) * 34; L = r.uniform(70, 170); w = r.uniform(30, 44); a.fill(f'M{x-w*.55},{-10*s}C{x-w*.34},{s*L*.25} {x-w*.12},{s*L*.45} {x-2},{s*L}H{x+2}C{x+w*.2},{s*L*.5} {x+w*.4},{s*L*.3} {x+w*.55},{-10*s}Z', 'red_e').fill(f'M{x-w*.4},{-8*s}C{x-w*.3},{s*L*.3} {x-w*.12},{s*L*.5} {x-2},{s*L*.9}C{x-w*.02},{s*L*.5} {x-w*.08},{s*L*.3} {x-w*.08},{-8*s}Z', 'red_e1', 0); [a.line(f'M{x-w*.34*(1-k)},{s*L*k}q{w*.3},{6*s} {w*.62*(1-k)},0', .5) for k in (.18, .36, .55)]
    return a
part('red_stalactite_1', fang(3, 3)); part('red_stalactite_2', fang(8, 5)); part('red_stalagmite', fang(12, 3, True))
part('red_boulder', Art().poly(blob(6, 74, 58, .10) + [0, -48], 'red_e1').fill('M22,-100C64,-92 80,-60 70,-26C54,6 10,12 -30,2C10,-10 40,-40 22,-100Z', 'red_e', 0).line('M-46,-66q20,-20 44,-16M-30,-30q24,8 40,-6M20,-90l-8,24l16,20', .7))
def devil():
    a = Art(); r = random.Random(3)
    for i in range(7): k = i / 6; w = 16 + 58 * k ** 1.3; y = -10 - 170 * k; a.fill(taper(arc(6 * math.sin(i * 1.7), y, w, 9 + 9 * k, 200 + 30 * (i % 2), 520), 9 * np.sin(np.linspace(.15, 3, 24))), ('dry1', 'dry')[i % 2], .6)
    return a
part('dust_devil', devil(), motion=[squash(.8, x=(.86, 1.12)), sway(5, 2.1), drift(.35, 12)])

# ---- behind the walls
def savanna():
    """The plain under Kilimanjaro, with flat-topped trees, a line of elephants and a giraffe."""
    a = Art(); L = 12 * UNIT; xs = np.linspace(-60, L + 60, 240); u = xs / L * 6.2832; a.poly([(260, 0), (520, -170), (690, -300), (740, -322), (860, -318), (920, -286), (1080, -160), (1400, 0)], 'farred1', .8).fill('M640,-262L690,-300L740,-322L860,-318L920,-286L962,-254L920,-262L890,-234L856,-266L822,-226L786,-262L744,-228L716,-262L678,-244Z', 'cream', .6)
    a.poly([*zip(xs, -40 - 22 * np.sin(u * 2 + 1) - 10 * np.sin(u * 5)), (xs[-1], 80), (xs[0], 80)], 'farred3')
    for x, s in ((140, 1.1), (470, .7), (1190, 1.25), (1480, .8)): a.fill(f'M{x-5*s},-20L{x-2*s},{-110*s}H{x+3*s}L{x+6*s},-20Z', 'farred1', 0).fill(f'M{x-86*s},{-108*s}C{x-70*s},{-140*s} {x+66*s},{-144*s} {x+90*s},{-110*s}C{x+40*s},{-100*s} {x-40*s},{-98*s} {x-86*s},{-108*s}Z', 'farred1', 0)
    for x, s in ((760, 1.), (850, .85), (925, .55)): a.fill(f'M{x-34*s},-22V{-22-34*s}C{x-34*s},{-22-62*s} {x+22*s},{-22-64*s} {x+30*s},{-22-50*s}C{x+46*s},{-22-50*s} {x+48*s},{-22-26*s} {x+46*s},-24H{x+40*s}C{x+40*s},{-22-20*s} {x+36*s},{-22-26*s} {x+28*s},{-22-26*s}V-22H{x+16*s}V{-22-18*s}H{x-20*s}V-22Z', 'farred1', 0)
    x = 330; a.fill(f'M{x-26},-20L{x-22},-76C{x-10},-92 {x+16},-94 {x+24},-104L{x+40},-164L{x+62},-160L{x+60},-152L{x+48},-152L{x+34},-88L{x+32},-20H{x+26}L{x+22},-66H{x-14}L{x-20},-20Z', 'farred1', 0)
    return a.poly([*zip(xs, -4 - 16 * np.sin(u * 3 + 2) - 7 * np.sin(u * 7)), (xs[-1], 80), (xs[0], 80)], 'farred4')
part('far_savanna', savanna(), period=12 * UNIT, weight=1.8); part('far_red_1', far(33, 'farred1', 'farred2', 4), period=12 * UNIT, weight=2.); part('far_red_2', far(37, 'farred3', 'farred4', 5), period=12 * UNIT, weight=1.6)

# ---- an example room on the test map
def P(n, x, y, **k): place(S, n, x, y, **k)
def put_roo(x, y, s, tag, flip=False): u = s / UNIT; f_ = -1 if flip else 1; P('kangaroo_tail', x - f_ * 44 * u, y - 34 * u, scale=s, flip=flip, parent=tag); P('kangaroo_head', x + f_ * 6 * u, y - 176 * u, scale=s, flip=flip, parent=tag); P('kangaroo', x, y, scale=s, tag=tag, flip=flip); P('joey', x + f_ * 18 * u, y - 52 * u, scale=s * .72, flip=flip, parent=tag)
P('far_savanna', 0, 6.4, depth=.35, repeat=True); P('far_savanna', 0, 10.6, depth=.35, repeat=True)
for n, x, y, k in (('far_red_2', 0, 1.3, .55), ('far_red_1', 0, 1.5, .72), ('far_red_2', 0, 7.7, .55), ('far_red_1', 0, 7.9, .72)): P(n, x, y, depth=k, repeat=True)
P('dugout', 6.65, 7.02, scale=.85); P('gum_branch_2', 6.0, 4.98); P('miner_lamp', 8.6, 4.0); P('gum_branch_1', 7.6, 3.98); P('red_stalactite_1', 11.5, 4.0); P('miner_lamp', 12.6, 3.98, scale=.9); P('kookaburra', 13.75, 6.78, scale=.7); P('red_boulder', 13.75, 7.02, scale=.35); put_roo(12.3, 7.0, .8, 'roo'); P('dry_grass_2', 11.6, 7.03); P('dry_grass_1', 5.05, 7.03); P('road_sign', 8.2, 7.02, scale=.62); P('dry_grass_1', 8.45, 7.03)
P('baobab_root_1', 18.2, 6.95); P('baobab_root_2', 21.4, 6.95); P('miner_lamp', 19.4, 6.98); P('miner_lamp', 16.6, 6.98, scale=.9); P('weaver_nest', 20.4, 6.98, scale=.9); P('weaver_nest', 20.85, 6.98, scale=.75); P('weaver_bird', 20.5, 8.6, scale=.7); P('opal_big', 21.7, 11.04, scale=.7); put_elephant(18.9, 11.02, .82, 'ele'); put_elephant(16.9, 11.02, .44, 'calf')
for i, x in enumerate((14.75, 15.2, 15.6)): P('meerkat', x, 11., scale=(.8, .66, .5)[i], tag=f'mk{i}'); P('meerkat_head', x + .015, 11 - .73 * (.8, .66, .5)[i], scale=(.8, .66, .5)[i], parent=f'mk{i}', flip=i == 1)
P('lemur_tail', 20.95, 10.9, scale=.8, flip=False); P('lemur', 20.8, 11., scale=.85, tag='lem'); P('lemur_head', 20.8 - .02, 11 - .52, scale=.85, parent='lem'); P('papyrus_1', 22.4, 11.03, scale=.8); P('dry_grass_3', 15.95, 11.03, scale=.7); P('butterfly_1', 17.8, 8.9, scale=.55)

# ---- things made of several parts that the room has no space for, ready to copy into landmark rooms
MORE = 'red_earth_more'
def Q(n, x, y, **k): place(MORE, n, x, y, **k)
def put(maker, *a):
    global S
    S, was = MORE, S
    try: maker(*a)
    finally: S = was
put(put_baobab, 3, 7, .95, 'baobab'); put(put_acacia, 7.5, 7, 1., 'acacia'); Q('weaver_nest', 6.9, 5.35, scale=.5, parent='acacia'); Q('weaver_nest', 8.1, 5.3, scale=.42, parent='acacia')
Q('giraffe_neck', 10.7 + .27, 7 - 1.44, parent='giraffe'); Q('giraffe', 10.7, 7, tag='giraffe'); Q('windpump', 13.5, 7, tag='windpump'); Q('windpump_wheel', 13.5, 7 - 335 / UNIT, scale=.9, parent='windpump')
Q('windlass_bucket', 15.6, 7 - 78 / UNIT, scale=.62, parent='windlass'); Q('windlass', 15.6, 7, tag='windlass'); Q('chameleon', 17.6, 7, tag='chameleon'); Q('chameleon_eye', 17.6 + 52 / UNIT, 7 - 76 / UNIT, parent='chameleon'); Q('mirror_stand', 19.2, 7, tag='mirror'); Q('mirror', 19.2, 7 - 104 / UNIT, parent='mirror'); Q('dugout_canoe', 21, 7); Q('dinosaur', 6, 9.6); Q('drum', 10.5, 9.6); Q('egg_nest', 12, 9.6); Q('sun_disc_dim', 13.5, 9.6); Q('sun_disc_lit', 14.8, 9.6); Q('sun_door', 16.4, 9.6)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
