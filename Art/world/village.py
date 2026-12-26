"""The village above the mine, split into parts that move. Usage: village.py OUTDIR [PART ...]"""
from parts import *
from sea import claw, water
S = 'village'

# ---- far away
part('moon', Art().ell(0, 0, 66, 66, 'moon', .6), motion=[]); place(S, 'moon', 12.75, -4.25, 0)
def cloud(seed, w, rows):
    """A flat bank with round lobes on top and long points at its ends."""
    r = random.Random(seed); a = Art()
    for j in range(rows):
        y = -j * 24; q = w * (1 - .27 * j) * r.uniform(.9, 1.05); o = r.uniform(-.15, .15) * w; n = max(3, int(q / 46))
        for i in range(n): t = (i + .5) / n * 2 - 1; R = 27 * (1 - .55 * t * t) * r.uniform(.8, 1.15); a.ell(o + t * q * .40, y - R * .45, R * 1.25, R, 'cloud', .8)
        a.fill(taper([(o + q * (.62 * t), y + 5 * math.sin(3 * t)) for t in np.linspace(-1, 1, 40)], 30 * (1 - np.linspace(-1, 1, 40) ** 2) ** .6 + 2), 'cloud', .8)
        a.fill(taper([(o + q * .4 * t, y - 5) for t in np.linspace(-1, 1, 20)], 26 * (1 - np.linspace(-1, 1, 20) ** 2) ** .5 + 1), 'cloud', 0); a.fill(taper([(o + q * (.45 * t + .06), y + 7) for t in np.linspace(-1, 1, 30)], 8 * (1 - np.linspace(-1, 1, 30) ** 2) ** .6), 'cloud2', 0)
    return a
for i, (w, n) in enumerate(((330, 2), (240, 1), (430, 3))): part(f'cloud_{i+1}', cloud(20 + i, w, n), motion=[drift((.05, .08, .035)[i], 34), bob(0, .03, 9 + 2 * i)])
for n, x, y, d in (('cloud_2', 3, -6.5, .12), ('cloud_1', 13.8, -5.35, .15), ('cloud_3', 21, -6.0, .10), ('cloud_2', 27, -5.1, .16), ('cloud_1', 8.6, -7.2, .1)): place(S, n, x, y, d)

# ---- across the bay: Fuji, low hills and mist. The sea meets the sky at SHORE, a little above the terrace wall.
SHORE = -2.05
def fuji(w=640, h=292):
    """The mountain at half its size, w to each side and h high. Its foot is hidden by mist."""
    r = random.Random(3); a = Art(); FLAT = .052; rough = {k: r.uniform(0, 6.28) for k in (31, 53, 97)}
    def up(u):
        u = np.asarray(u, float); v = np.maximum(np.abs(u) - FLAT, 0); y = h * (.80 * np.exp(-3.5 * v) + .20 * np.exp(-9 * v) - .029) / .971
        return y + (np.abs(u) < FLAT) * h * .016 * (np.sin(u * 75 + .6) + .6 * np.sin(u * 140)) + 1.1 * sum(np.sin(u * k + o) for k, o in rough.items()) * (np.abs(u) > FLAT)
    t = np.linspace(-1, 1, 201); a.poly([*zip(w * t, -up(t)), (w, 30), (-w, 30)], 'fuji')
    # the side away from the light, cut as one flat shape along the gullies
    e = np.linspace(.02, 1, 60); cut = [(w * (.015 + .36 * k) + 11 * (-1) ** i * (.3 + k), -h * (1 - k) ** 1.6 * .97) for i, k in enumerate(np.linspace(.97, .02, 17))]; a.poly([*zip(w * e, -up(e)), (w, 30), (w * .40, 30), *cut], 'far1', 0)
    # snow lies on the top and runs down the gullies in points, some long, some short and some split
    edge = .27; low = []; u = -edge; i = 0
    while u < edge:
        step = edge * r.uniform(.055, .115); m = max(0, 1 - abs(u + step / 2) / edge) ** .7; deep = (.30 if i % 3 == 1 else .15) * r.uniform(.75, 1.3) * m + .012; q = u + step * r.uniform(.4, .7)
        low += [(w * u * 1.02, -up(u) + h * (.012 + .085 * m * r.uniform(.6, 1.3))), (w * (q * (1 + .55 * deep)), -up(q) + h * deep)]; u += step; i += 1
    c = np.linspace(-edge, edge, 90); a.poly([*zip(w * c, -up(c)), *low[::-1]], 'snow', .55)
    shade = [q for q in low if q[0] > w * .03]; a.poly([*[(x, y) for x, y in shade], *[(x - 9, y - 4 - 12 * (j % 2)) for j, (x, y) in enumerate(shade)][::-1]], 'cloud2', 0)
    for i in range(34):
        u = r.uniform(.06, .62) * (-1) ** i; k0 = r.uniform(.0, .5); y0 = up(u) * (.86 - .5 * k0)
        if y0 > h * .62: continue
        n = 10; f = np.linspace(0, 1, n); L = r.uniform(.10, .26) * h; a.fill(taper([(w * u * (1 + .16 * q) + 2 * math.sin(q * 5 + i), -y0 + L * q) for q in f], 3.2 * np.sin(np.linspace(.15, 3, n)) + .3), 'far1' if u < 0 else 'far3', 0)
    return a
part('fuji', fuji(), weight=1.5); place(S, 'fuji', 8.1, SHORE + .1, .1, scale=1.72)
def hills(seed, high, col, line, n):
    """Low hills that repeat, with rows of cedars drawn as small strokes along their backs."""
    r = random.Random(seed); L = 8 * UNIT; x = np.linspace(-40, L + 40, 220); u = x / L * math.tau; y = -high * (.52 + .24 * np.sin(u * 2 + seed) + .14 * np.sin(u * 3 + 2.1 * seed) + .06 * np.sin(u * 7 + seed)); a = Art().poly([*zip(x, y), (L + 40, 20), (-40, 20)], col)
    for i in range(n):
        q = (i + r.uniform(.2, .8)) * L / n; k = r.uniform(13, 24); b = np.interp(q, x, y) + 3
        for o in (-L, 0, L): a.fill(f'M{q+o-k*.26:.1f},{b:.1f}L{q+o:.1f},{b-k:.1f}L{q+o+k*.26:.1f},{b:.1f}Z', col, .5)
    for i in range(n // 2):
        q = (i + r.uniform(.1, .9)) * L / (n // 2); b = np.interp(q, x, y); w = r.uniform(24, 60)
        for o in (-L, 0, L): a.fill(taper([(q + o + w * t, b * .62 + 10 * t * t) for t in np.linspace(-1, 1, 14)], 3.4 * (1 - np.linspace(-1, 1, 14) ** 2) + .3), line, 0)
    return a
part('hills', hills(2, 92, 'far4', 'far3', 46), period=8 * UNIT, weight=2.); place(S, 'hills', 0, SHORE + .08, .14, repeat=True)
def bank(seed, w):
    """Mist as the old prints draw it: long flat bars with round ends, one lying over the next."""
    r = random.Random(seed); a = Art()
    for j, (o, k) in enumerate(((.10, .62), (-.06, 1.), (.16, .74))): x, y, h = o * w, 25 * (j - 1), 15; a.fill(f'M{x-w*k/2+h:.0f},{y-h}H{x+w*k/2-h:.0f}a{h},{h} 0 0,1 0,{2*h}H{x-w*k/2+h:.0f}a{h},{h} 0 0,1 0,{-2*h}Z', 'mist', .35)
    for j, (o, k) in enumerate(((.10, .62), (-.06, 1.), (.16, .74))): x, y = o * w, 25 * (j - 1); a.fill(f'M{x-w*k/2+12:.0f},{y-13}H{x+w*k/2-12:.0f}a13,13 0 0,1 0,26H{x-w*k/2+12:.0f}a13,13 0 0,1 0,-26Z', 'mist', 0)
    return a
for i, w in enumerate((620, 430)): part(f'mist_{i+1}', bank(60 + i, w), motion=[drift((.045, .07)[i], 34), bob(0, .04, 9 + 2 * i)])
for n, x, y, d in (('mist_1', 6.2, -2.58, .12), ('mist_2', 12.4, -2.72, .13), ('mist_1', 20.5, -2.62, .12), ('mist_2', 27.5, -2.55, .13)): place(S, n, x, y, d)

def headland(seed, w, h, n):
    """A near shore with leaning pines on it."""
    r = random.Random(seed); a = Art(); t = np.linspace(-1, 1, 60); y = -h * (1 - np.abs(t) ** 2.2) * (1 + .16 * np.sin(5 * t + seed)); a.poly([(w * u, v) for u, v in zip(t, y)] + [(w, 12), (-w, 12)], 'far2', .9)
    for i in range(5): u = -.7 + .33 * i; q = np.linspace(.15, 1, 14); a.line('M' + 'L'.join(f'{w*(u+.10*k*np.sign(u)):.1f},{np.interp(u,t,y)*(1-k*.85):.1f}' for k in q), .45)
    for i in range(n):
        u = r.uniform(-.75, .75); x, b = w * u, np.interp(u, t, y); k = r.uniform(26, 44); a.fill(f'M{x-2},{b+3}L{x-1},{b-k}h2L{x+2},{b+3}Z', 'sea1', 0); [a.ell(x + r.uniform(-8, 8), b - k * q, k * .36 * (1.2 - q * .6), k * .11, 'pine', .5) for q in (.5, .78, 1.02)]
    return a
part('headland_1', headland(1, 330, 104, 7)); part('headland_2', headland(4, 230, 84, 5)); place(S, 'headland_1', 1.2, SHORE + .06, .22); place(S, 'headland_2', 17.6, SHORE + .06, .24)

# ---- plovers: a body that glides and two wings that beat
part('plover', Art().fill('M-24,2C-14,-7 6,-9 17,-4L27,-1L17,3C8,9 -8,9 -24,2Z', 'white').fill('M-24,2C-14,-7 6,-9 17,-4C6,-3 -8,-1 -24,2Z', 'sea2', 0).ell(13, -1.5, 1.6, 1.6, 'dark', 0), motion=[bob(.25, .10, 2.7, 6.1), drift(.55, 34)])
part('plover_wing', Art().fill('M-7,0C-12,-14 -22,-27 -34,-34C-15,-33 3,-20 8,0Z', 'sea3').line('M-22,-24C-10,-18 -3,-10 1,-2', .6), motion=[squash(.42, y=(1, -.55))])
for i in range(5): t = f'bird{i}'; x, y = 8 + .62 * i + .2 * (i % 2), -4.15 + .30 * abs(i - 2) * (1 if i % 2 else -.6); s = .85 + .1 * (i % 3); place(S, 'plover', x, y, .35, scale=s, tag=t, phase=.13 * i); place(S, 'plover_wing', x, y - .02, .35, scale=s, parent=t, phase=(.37 * i) % 1)

# ---- the sea: a calm bay, in flat bands with cut lines that slide over each other, and sails going by
part('sea_far', water(5 * UNIT, 70, 2, 'sea3', 'foam2', 7).fill(f'M-40,60H{5*UNIT+40}V126H-40Z', 'sea2', 0), period=5 * UNIT, motion=[drift(.05, 5)]); place(S, 'sea_far', -2.5, SHORE, .3, repeat=True)
part('sea_lines', water(4 * UNIT, 86, 9, None, 'foam', 6), period=4 * UNIT, motion=[drift(-.07, 4), bob(0, .025, 4.7)]); place(S, 'sea_lines', -2.5, SHORE + .06, .3, repeat=True)
def sail_boat():
    """A small cargo boat with one square sail of sewn strips."""
    a = Art(); a.stroke('M2,-20V-172', 'wood2', 5); a.fill('M-52,-160C-20,-166 30,-166 56,-160C66,-122 66,-82 54,-44C24,-38 -20,-38 -50,-44C-40,-82 -40,-122 -52,-160Z', 'white', 1.)
    [a.line(f'M{-52+27*i:.0f},-162C{-40+26*i:.0f},-122 {-40+26*i:.0f},-82 {-50+26*i:.0f},-42', .6) for i in range(1, 4)]; a.fill('M44,-161L56,-160C66,-122 66,-82 54,-44L42,-42C54,-82 54,-122 44,-161Z', 'cream2', 0); a.stroke('M-60,-162H64', 'wood', 6)
    return a.fill('M-86,-30C-50,-14 40,-14 96,-40C90,-16 78,2 62,8H-58C-72,2 -82,-12 -86,-30Z', 'wood').fill('M-80,-16C-50,-4 40,-4 88,-22C82,-8 74,4 62,8H-58C-68,4 -76,-4 -80,-16Z', 'wood2', 0)
part('boat', sail_boat(), motion=[drift(.09, 34), sway(2.4, 5.2), bob(0, .025, 4.1)])
for x, y, d, k in ((13.2, .14, .32, .46), (3.6, .2, .34, .6), (22.4, .17, .33, .52)): place(S, 'boat', x, SHORE + y, d, scale=k)
part('swell_near', water(3.1 * UNIT, 196, 5, 'sea1', 'sea2', 8, 7), period=3.1 * UNIT, motion=[drift(.10, 3.1), bob(0, .04, 4.4)]); place(S, 'swell_near', -3.1, -1.32, .6, repeat=True)
for i in range(3): part(f'spray_{i+1}', Art().ell(0, 0, *[(3.2, 3.2), (4.8, 4.8), (6.6, 6.2)][i], 'foam', .55))

# ---- buildings
part('inn', house(loose=False), weight=2.7)
for i in range(3): part(f'curtain_{i+1}', noren(i), motion=[bend(.045, 3.4 + .3 * i, 1.4, .35)], gust=True)
def lamp(s): return Art().add(lantern(), 0, 100 * s, s)
part('lantern_small', lamp(.34), motion=[sway(4, 2.9)], gust=True); part('lantern_big', lamp(.52), motion=[sway(3, 3.8)], gust=True)
def chime(): return Art().stroke('M0,0L0,10', 'dark', 2).fill('M-13,24C-13,6 13,6 13,24C13,31 9,34 8,34L-8,34C-9,34 -13,31 -13,24Z', 'ice2').ell(-4, 20, 4, 3, 'red', 0).stroke('M0,34L0,50', 'dark', 2).fill('M-6,50h12v34h-12Z', 'trim', .7).stroke('M0,55L0,76', 'red', 2.4)
part('wind_chime', chime(), motion=[sway(9, 1.7)], gust=True)
def shadow(h, mother):
    """Someone passing behind the paper screens. The mother wears a long kimono and pins up her hair."""
    a = Art(); a.ell(0, -h * .86, h * .085, h * .10, 'shade', 0); a.fill(f'M{-h*.03},{-h*.80}h{h*.06}v{h*.1}h{-h*.06}Z', 'shade', 0)
    if not mother: a.ell(0, -h * .82, h * .15, h * .16, 'shade', 0); return a.fill(f'M{-h*.10},{-h*.70}C{-h*.22},{-h*.6} {-h*.2},{-h*.3} {-h*.17},{-h*.22}L{-h*.15},0H{-h*.03}V{-h*.18}H{h*.03}V0H{h*.15}L{h*.17},{-h*.22}C{h*.2},{-h*.3} {h*.22},{-h*.6} {h*.1},{-h*.7}Z', 'shade', 0)
    a.ell(h * -.05, -h * .96, h * .065, h * .055, 'shade', 0); a.stroke(f'M{-h*.13},{-h*.99}L{h*.04},{-h*.93}', 'shade', 1.6)
    return a.fill(f'M{-h*.05},{-h*.75}C{-h*.17},{-h*.72} {-h*.21},{-h*.46} {-h*.22},{-h*.34}L{-h*.12},{-h*.33}L{-h*.10},{-h*.5}L{-h*.11},{-h*.3}L{-h*.15},0H{h*.15}L{h*.11},{-h*.3}L{h*.10},{-h*.5}L{h*.12},{-h*.33}L{h*.22},{-h*.34}C{h*.21},{-h*.46} {h*.17},{-h*.72} {h*.05},{-h*.75}Z', 'shade', 0)
part('shadow_mother', shadow(84, True), motion=[bob(.22, .012, .9, 11)]); part('shadow_child', shadow(44, False), motion=[bob(.26, .02, .55, 11)])
def smithy():
    """Workshop: open front with a glowing forge, a stone chimney and an anvil on the sign."""
    a = Art(); a.fill('M150,-330L196,-330L204,-120L142,-120Z', 'stone'); [a.line(f'M{146},{y}h54', .5) for y in range(-310, -200, 24)]; a.fill('M140,-344h66v18h-66Z', 'stone2')
    a.fill('M-216,-178H216V0H-216Z', 'wall'); a.fill('M-216,-70H216V0H-216Z', 'wood'); [a.line(f'M{x},-68v66', .4) for x in range(-200, 216, 24)]
    a.fill('M-150,-150H70V0H-150Z', 'crust2'); a.fill('M-40,0V-62C-40,-108 50,-108 50,-62V0Z', 'stone'); a.fill('M-20,0V-52C-20,-84 30,-84 30,-52V0Z', 'glow_lava'); a.fill('M-10,0C-12,-30 0,-36 4,-58C14,-40 24,-28 20,0Z', 'glow_hot', 0)
    a.fill('M-132,0V-14H-116L-110,-34H-138C-140,-48 -130,-52 -118,-52H-66V-40C-76,-38 -82,-34 -82,-26L-78,-14H-62V0Z', 'steel'); a.stroke('M-146,-150V-100M-128,-150V-84M-110,-150V-108', 'steel', 6); shoji(a, 100, -152, 92, 78, 4, 3)
    for x in (-216, -154, 76, 216): a.fill(f'M{x-6},-182h12v182h-12Z', 'wood2', .7)
    roof(a, 0, -300, -172, 150, 280, cols=20); a.fill('M-24,-252h48v44h-48Z', 'wood', .9); return a.fill('M-16,-216v-6h8l2,-8h-10c0,-8 4,-10 10,-10h22v6c-6,0 -8,4 -7,8l2,4h7v6Z', 'trim', 0)
part('workshop', smithy(), weight=2.7)
def torii():
    a = Art()
    for s in (-1, 1): a.fill(f'M{s*104-11},-286L{s*104+11},-286L{s*118+13},0L{s*118-13},0Z', 'red'); a.fill(f'M{s*118-18},-22h36v26h-36Z', 'dark')
    a.fill('M-150,-226H150V-204H-150Z', 'red'); a.fill('M-14,-290h28v66h-28Z', 'red2'); a.fill('M-190,-322C-120,-298 120,-298 190,-322L182,-286C110,-272 -110,-272 -182,-286Z', 'red'); return a.fill('M-200,-342C-120,-312 120,-312 200,-342L190,-318C120,-294 -120,-294 -190,-318Z', 'dark')
part('torii', torii())
def rope():
    a = Art(); a.fill(taper([(x, 26 * (1 - (x / 100) ** 2)) for x in np.linspace(-104, 104, 40)], 13 + 9 * (1 - np.linspace(-1, 1, 40) ** 2)), 'straw'); [a.line(f'M{x-6},{20*(1-(x/100)**2)}L{x+7},{32*(1-(x/100)**2)}', .7) for x in range(-90, 96, 15)]; return a
part('shrine_rope', rope(), motion=[sway(.8, 4.1)], gust=True); part('paper_streamer', Art().fill('M-9,0H9V16H18V32H8V48H18V66H0V48H-8V32H0V16H-9Z', 'white', .8), motion=[bend(.05, 2.3, 1.2), sway(4, 2.3)], gust=True)
def shrine():
    a = Art(); a.fill('M-150,-26H150V4H-150Z', 'stone'); a.fill('M-126,-46H126V-24H-126Z', 'stone2'); a.fill('M-108,-170H108V-46H-108Z', 'wall'); a.fill('M-40,-160H40V-46H-40Z', 'crust2'); a.fill('M-26,-140H26V-60H-26Z', 'glow_paper', .7); a.ell(0, -104, 15, 15, 'glow_core', .7)
    for x in (-108, -46, 46, 108): a.fill(f'M{x-7},-176h14v130h-14Z', 'red', .8)
    a.fill('M-118,-82H-44V-72H-118ZM118,-82H44V-72H118Z', 'red', .7); roof(a, 0, -300, -168, 60, 200, 'pine', 'pine2', cols=16); return a.stroke('M-46,-318L-86,-362M46,-318L86,-362', 'gold', 9)
part('shrine', shrine(), weight=2.7)
def lift():
    a = Art()
    for s in (-1, 1): a.fill(f'M{s*30-8},-330L{s*30+8},-330L{s*104+10},0L{s*104-12},0Z', 'wood')
    for y, h in ((-90, 96), (-190, 70), (-270, 50)): a.fill(f'M{-h},{y}H{h}V{y+13}H{-h}Z', 'wood2', .8)
    a.line('M-90,-20L64,-180M90,-20L-64,-180', 1); a.fill('M-62,-352H62V-326H-62Z', 'wood2'); roof(a, 0, -430, -372, 40, 104, cols=10); return a.fill('M-40,-374h80v24h-80Z', 'wood', .8)
part('lift_frame', lift()); W0 = Art().ell(0, 0, 46, 46, 'wood2').ell(0, 0, 36, 36, 'cloud2', .8)
for i in range(6): W0.stroke(f'M0,0L{40*math.cos(i*math.pi/3):.1f},{40*math.sin(i*math.pi/3):.1f}', 'wood2', 7)
part('lift_wheel', W0.ell(0, 0, 10, 10, 'steel'), motion=[spin(28)])
part('lift_cage', Art().stroke('M0,-120V0', 'dark', 4).fill('M-44,0H44V12H-44ZM-44,108H44V122H-44Z', 'wood').stroke('M-38,10V110M38,10V110M-14,10V110M14,10V110', 'wood2', 5), pivot=(0, -120), motion=[sway(1.2, 4.6)], gust=True)

# ---- plants and streamers
def pine(seed=4):
    """A leaning pine with flat pads of needles, one part for the trunk and one for each pad."""
    t = Art(); c = np.concatenate([curve((0, 6), (-10, -80), (50, -130), (30, -210)), curve((30, -210), (14, -270), (70, -300), (86, -350))[1:]]); t.fill(taper(c, np.linspace(34, 9, len(c))), 'bark')
    for q in ((8, -100, -92, -150), (34, -190, 128, -220), (26, -240, -60, -290)): t.fill(taper(curve(q[:2], (q[0] * .6 + q[2] * .4, q[1] - 6), (q[0] * .3 + q[2] * .7, q[3] + 26), q[2:]), np.linspace(15, 5, 24)), 'bark', .9)
    for i in range(3, len(c) - 5, 5): x, y = c[i]; t.line(f'M{x-8:.0f},{y:.0f}q6,-9 12,-2', .55)
    return t
def pad(seed, w):
    r = random.Random(seed); a = Art(); n = int(w / 17)
    for row, col in ((0, 'pine'), (1, 'pine2')):
        for i in range(n): t = (i + .5) / n * 2 - 1; x = t * w * (.5 - .05 * row); h = (34 - 8 * row) * (1 - .6 * t * t) * r.uniform(.9, 1.15); a.fill(f'M{x-19:.0f},{4-9*row}C{x-21:.0f},{-h:.0f} {x+21:.0f},{-h:.0f} {x+19:.0f},{4-9*row}Z', col, .7); [a.line(f'M{x:.0f},{-2-9*row}L{x+d:.0f},{-h*.72:.0f}', .4) for d in (-9, 0, 9)]
    return a
part('pine_trunk', pine(), motion=[bend(.03, 6.5, 2)])
for i, w in enumerate((150, 190, 130)): part(f'pine_pad_{i+1}', pad(30 + i, w), motion=[sway(1.6, 4.3 + i), bob(.015, .02, 4.3 + i)], gust=True)
def put_pine(x, s=1., flip=False, tag='pine'):
    f = -1 if flip else 1; place(S, 'pine_trunk', x, .02, scale=s, flip=flip, tag=tag)
    for n, dx, dy in ((1, -92, -150), (2, 132, -222), (3, -62, -290), (1, 88, -352)): place(S, f'pine_pad_{n}', x + f * dx * s / UNIT, dy * s / UNIT, scale=s, flip=flip, parent=tag)
def carp(L, a1, a2):
    """A carp streamer attached at its mouth, facing left; the tail streams to the right."""
    h = L * .15; a = Art(); a.fill(f'M0,{-h*.8}C{L*.2},{-h*1.15} {L*.6},{-h} {L*.82},{-h*.45}L{L},{-h*1.1}L{L*.95},0L{L},{h*1.1}L{L*.82},{h*.45}C{L*.6},{h} {L*.2},{h*1.15} 0,{h*.8}Z', a1)
    a.fill(f'M0,{-h*.8}C{L*.08},{-h*.95} {L*.16},{-h} {L*.23},{-h}Q{L*.29},0 {L*.23},{h}C{L*.16},{h} {L*.08},{h*.95} 0,{h*.8}Z', 'white', .7); a.ell(L * .12, -h * .15, h * .40, h * .40, 'white', .8); a.ell(L * .12, -h * .15, h * .2, h * .2, 'dark', 0)
    for i in range(4):
        x = L * (.36 + .115 * i); [a.fill(f'M{x-h*.30:.1f},{y-h*.27:.1f}A{h*.30:.1f},{h*.27:.1f} 0 0,1 {x-h*.30:.1f},{y+h*.27:.1f}Q{x-h*.1:.1f},{y:.1f} {x-h*.30:.1f},{y-h*.27:.1f}Z', a2, .5) for y in ((-h * .5, 0, h * .5) if i % 2 == 0 else (-h * .27, h * .27))]
    return a.stroke(f'M2,{-h*.8}V{h*.8}', 'dark', 4)
part('streamer_pole', Art().fill('M-5,0L-3,-560H3L5,0Z', 'wood').ell(0, -566, 9, 9, 'gold'))
for n, L, c in (('carp_father', 210, ('sea1', 'sea2')), ('carp_mother', 176, ('red', 'red2')), ('carp_finn', 118, ('teal', 'sea3'))): part(n, carp(L, *c), motion=[bend(.24 * L / 200, 2.6 - (210 - L) / 150, 1.1, .8, 'x'), sway(7, 5.1)], gust=True)
for i, (w, h) in enumerate(((150, 74), (110, 60))): part(f'bush_{i+1}', shrub(i + 3, w * .5, h, ('palm2', 'leaf2', 'leaf', 'pine')), motion=[bend(.03, 3.9 + i, 1.5)], gust=True)
def tuft(seed, n=9):
    r = random.Random(seed); a = Art()
    for i in range(n): x = (i - n / 2) * 7 + r.uniform(-3, 3); h = r.uniform(14, 40) * (1 - .5 * abs(i / n - .5)); b = r.uniform(-16, 16); a.fill(f'M{x-3.4:.1f},4Q{x+b*.2:.1f},{-h*.6:.1f} {x+b:.1f},{-h:.1f}Q{x+b*.2+5:.1f},{-h*.5:.1f} {x+4.4:.1f},4Z', r.choice(['leaf', 'leaf2', 'pine2']), .6)
    return a
for i in range(4): part(f'grass_{i+1}', tuft(40 + i, 7 + 2 * i), motion=[bend(.055, 2.2 + .35 * i, 1.7)], gust=True)
def reed(seed):
    """Autumn plume grass: thin stems, each with a soft one-sided plume."""
    r = random.Random(seed); a = Art()
    for i in range(5):
        x = (i - 2) * 8; h = r.uniform(84, 140); b = r.uniform(10, 34); a.fill(taper(curve((x, 4), (x, -h * .5), (x + b * .4, -h * .8), (x + b, -h)), np.linspace(3.6, 2, 24)), 'straw', .5)
        w = curve((x + b * .55, -h * .84), (x + b * .9, -h * 1.0), (x + b * 1.3, -h * 1.12), (x + b * 1.3 + 13, -h * 1.1), n=22)     # the plume follows the stem up and nods a little
        a.fill(taper(w, 11 * np.sin(np.linspace(.12, 3.05, 22)) ** .8 + .5), 'cream', .45)
        for j in range(4, 19, 3): p, d = w[j], w[j + 1] - w[j - 1]; d = d / np.hypot(*d); [a.stroke(f'M{p[0]:.1f},{p[1]:.1f}l{9*d[0]-3.4*k*d[1]:.1f},{9*d[1]+3.4*k*d[0]:.1f}', 'straw', 1.1) for k in (-1, 1)]
    return a
part('plume_grass', reed(3), motion=[bend(.16, 3.6, 1.8)], gust=True)
for i in range(4): part(f'chip_{i+1}', Art().add(claw(26 + 5 * i, 80 + i, 3 + i % 2, (-1) ** i), 0, 0))
def curl(seed, n):
    """A curl of steam or dust, cut like foam: a scalloped cloud with a hooked end."""
    r = random.Random(seed); a = Art()
    for i in range(n): t = i / n; q = 5.2 * t; R = 30 * (1 - .55 * t); a.ell(36 * (1 - .5 * t) * math.cos(q), 36 * (1 - .5 * t) * math.sin(q), R * .8, R * .72, 'steam', .8)
    a.ell(4, 2, 32, 26, 'steam', 0); return a.stroke('M18,-4C14,-20 -12,-18 -12,-2C-12,8 2,10 4,2', 'foam2', 3.2)
for i in range(3): part(f'puff_{i+1}', curl(i, 7 + i))

# ---- where things go, across the whole 24-tile village
place(S, 'shrine', 1.75, 0); place(S, 'torii', 3.35, 0, tag='torii', scale=.8); place(S, 'shrine_rope', 3.35, -1.24, parent='torii', scale=.8); [place(S, 'paper_streamer', 3.35 + d, -1.10 + .05 * abs(d), parent='torii', scale=.6) for d in (-.36, 0, .36)]
put_pine(.35, .8, True, 'pine1')
def put_inn(x, s, tag):
    place(S, 'inn', x, 0, scale=s, tag=tag); u = s / UNIT; [place(S, n, x + d * u, -44 * u, scale=s, phase=.2) for n, d in (('shadow_mother', -236), ('shadow_child', -196))]
    for i, (a, b) in enumerate(HOUSE_NOREN): place(S, f'curtain_{i+1}', x + a * u, b * u, scale=s, phase=.15 * i)
    for a, b in HOUSE_LANTERNS: place(S, 'lantern_small', x + a * u, (b - 34) * u, scale=s)
    [place(S, 'wind_chime', x + d * u, -196 * u, scale=s) for d in (-338, 338)]
put_inn(6.72, .92, 'inn'); put_inn(14.35, .74, 'inn2')
place(S, 'lift_frame', 11.55, 0, scale=.62, tag='lift'); place(S, 'lift_wheel', 11.55, -1.62, scale=.62, parent='lift'); place(S, 'lift_cage', 11.55, -1.42, scale=.62)
place(S, 'workshop', 18.35, 0, scale=.95); place(S, 'streamer_pole', 20.75, 0, tag='pole'); [place(S, n, 20.79, y) for n, y in (('carp_father', -3.75), ('carp_mother', -3.10), ('carp_finn', -2.55))]
put_pine(23.2, .95, False, 'pine2'); r = random.Random(5); [place(S, b, x, .02) for b, x in (('bush_1', 9.0), ('bush_2', 12.4), ('bush_1', 16.45), ('bush_2', 4.55), ('bush_1', 21.7))]; [place(S, 'plume_grass', x, .02, flip=x > 12) for x in (4.3, 12.8, 16.2, 20.3, 22.2)]
for i in range(34): x = i * .72 + r.uniform(-.3, .3); (9.0 < x < 10.95) or place(S, f'grass_{r.randrange(4)+1}', x, .02, flip=r.random() < .5)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
