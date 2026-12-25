"""The village above the mine, split into parts that move. Usage: village.py OUTDIR [PART ...]"""
from parts import *
import sea
from sea import claw, great_wave_parts, _wave_curves, swells, X, Y, GROUND
from scene import fuji, X0, W as SW
S = 'village'
def at(x, y): return x / UNIT + X0, (y - GROUND) / UNIT            # drawing position to tiles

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
for n, x, y, d in (('cloud_2', 3, -4.7, .12), ('cloud_1', 13.8, -3.35, .15), ('cloud_3', 21, -4.1, .10), ('cloud_2', 27, -3.0, .16), ('cloud_1', 8.6, -4.9, .1)): place(S, n, x, y, d)
part('fuji', Art().add(fuji(), -.60 * (10.9 - X0) * UNIT, -.60 * GROUND + 0, .60)); place(S, 'fuji', 11.75, 0, .2)

def headland(seed, w, h, n):
    """A far shore with a few pines on it."""
    r = random.Random(seed); a = Art(); t = np.linspace(-1, 1, 60); y = -h * (1 - np.abs(t) ** 2.2) * (1 + .16 * np.sin(5 * t + seed)); a.poly([(w * u, v) for u, v in zip(t, y)] + [(w, 12), (-w, 12)], 'fuji', .9)
    for i in range(5): u = -.7 + .33 * i; q = np.linspace(.15, 1, 14); a.line('M' + 'L'.join(f'{w*(u+.10*k*np.sign(u)):.1f},{np.interp(u,t,y)*(1-k*.85):.1f}' for k in q), .45)
    for i in range(n):
        u = r.uniform(-.75, .75); x, b = w * u, np.interp(u, t, y); k = r.uniform(26, 44); a.fill(f'M{x-2},{b+3}L{x-1},{b-k}h2L{x+2},{b+3}Z', 'sea1', 0); [a.ell(x + r.uniform(-8, 8), b - k * q, k * .36 * (1.2 - q * .6), k * .11, 'pine', .5) for q in (.5, .78, 1.02)]
    return a
part('headland_1', headland(1, 330, 120, 7)); part('headland_2', headland(4, 230, 84, 5)); place(S, 'headland_1', 5.0, -.6, .22); place(S, 'headland_2', 15.4, -.6, .24)

# ---- plovers: a body that glides and two wings that beat
part('plover', Art().fill('M-24,2C-14,-7 6,-9 17,-4L27,-1L17,3C8,9 -8,9 -24,2Z', 'white').fill('M-24,2C-14,-7 6,-9 17,-4C6,-3 -8,-1 -24,2Z', 'sea2', 0).ell(13, -1.5, 1.6, 1.6, 'dark', 0), motion=[bob(.25, .10, 2.7, 6.1), drift(.55, 34)])
part('plover_wing', Art().fill('M-7,0C-12,-14 -22,-27 -34,-34C-15,-33 3,-20 8,0Z', 'sea3').line('M-22,-24C-10,-18 -3,-10 1,-2', .6), motion=[squash(.42, y=(1, -.55))])
for i in range(5): t = f'bird{i}'; x, y = 8 + .62 * i + .2 * (i % 2), -4.15 + .30 * abs(i - 2) * (1 if i % 2 else -.6); s = .85 + .1 * (i % 3); place(S, 'plover', x, y, .35, scale=s, tag=t, phase=.13 * i); place(S, 'plover_wing', x, y - .02, .35, scale=s, parent=t, phase=(.37 * i) % 1)

# ---- the sea
def flow(name, out, W, H, ox, oy):
    """Where each point of the wave lies: red runs from its back to its hollow, green from its foot to its tip."""
    from scipy.interpolate import LinearNDInterpolator
    from scipy.ndimage import zoom
    b, c = _wave_curves(); s = np.linspace(0, 1, 40)[:, None, None]; p = (b[None] * (1 - s) + c[None] * s)[:, ::2]; v = np.stack(np.broadcast_arrays(s[..., 0], np.linspace(0, 1, len(b))[None, ::2]), -1)
    q = 6; y, x = np.mgrid[0:H:q, 0:W:q]; f = LinearNDInterpolator(p.reshape(-1, 2) * D + [ox, oy], v.reshape(-1, 2), fill_value=np.nan)(x, y); ok = ~np.isnan(f[..., 0])
    from scipy.ndimage import distance_transform_edt; i = distance_transform_edt(~ok, return_distances=False, return_indices=True); f = f[tuple(i)]
    import cv2; f = cv2.resize(f.astype('f4'), (W, H), interpolation=cv2.INTER_LINEAR); g = np.dstack([np.zeros((H, W)), f[..., 1], f[..., 0]]); cv2.imwrite(f'{out}/{name}_flow.png', (g.clip(0, 1) * 65535).astype('u2')); return dict(flow=f'{name}_flow.png')
swell_unit = lambda *k: Art().add(swells(*k[:2], k[2], 0, *k[3:], repeat=True), -X(np.ceil(X0 / k[2]) * k[2] + .0) - .5 * k[2] * UNIT, -GROUND)
part('swell_far', swell_unit(-1.02, .42, 2.5, 2, 26, 'sea3', 'sea2'), period=2.5 * UNIT, motion=[drift(.10, 2.5), bob(0, .05, 5.2)]); place(S, 'swell_far', -2.5, 0, .3, repeat=True)
def boat():
    """A long rowing boat with bent-backed oarsmen, as in the print."""
    a = Art()
    for i in range(6): x = -92 + i * 30; a.fill(f'M{x-13},-12C{x-15},-30 {x-4},-36 {x+6},-32C{x+14},-28 {x+13},-16 {x+12},-10Z', 'sea1', .8); a.ell(x + 11, -33, 7, 7, 'skin', .7); a.line(f'M{x+9},-22L{x+20},10', .8)
    return a.fill('M-178,-46C-140,-22 -60,-14 20,-14C90,-14 142,-26 186,-60C170,-14 140,14 92,18L-100,18C-140,12 -166,-14 -178,-46Z', 'straw').fill('M-160,-26C-100,-6 100,-4 168,-34C160,-18 150,-6 138,2C60,12 -80,10 -140,0C-150,-8 -156,-16 -160,-26Z', 'wood', 0).line('M-166,-30C-100,-6 100,-4 174,-40', .7)
part('boat', boat(), motion=[sway(5, 5.2), bob(.12, .09, 5.2, 9.7)]); place(S, 'boat', 12.55, -.92, .38, scale=.62)
WP = great_wave_parts(); back, _ = _wave_curves(); foot = tuple(back[0] * .4 + np.array([X(9.6), GROUND]) * .6)
for i, (n, a, p) in enumerate(WP):
    m = [sway(1.1, 7.5)] if i == 0 else [sway(-7 if n == 'wave_claws_back' else 6 + 2 * (i % 3), 3.1 + .37 * i)] if n != 'wave_cap' else [squash(5.3, x=(.99, 1.015), y=(.985, 1.02))]
    if i == 0: m = [dict(type='flow', bands=11, speed=.16)] + m; p = foot
    part(n, a, p, m, extra=flow if i == 0 else None); place(S, n, *at(*p), .45, tag='wave' if i == 0 else None, parent=None if i == 0 else 'wave')
for i in range(3): part(f'spray_{i+1}', Art().ell(0, 0, *[(3.2, 3.2), (4.8, 4.8), (6.6, 6.2)][i], 'foam', .55))
part('swell_near', swell_unit(-.44, .62, 3.1, 5, 38, 'sea1', 'sea2'), period=3.1 * UNIT, motion=[drift(.17, 3.1), bob(0, .06, 4.4)]); place(S, 'swell_near', -3.1, 0, .6, repeat=True)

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
for i, (w, h) in enumerate(((150, 74), (110, 60))): part(f'bush_{i+1}', bush(i + 1, w, h), motion=[bend(.03, 3.9 + i, 1.5)], gust=True)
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
        for j in range(6): u = j / 5; q = 1 - .45 * u; X1, Y1 = x + b * (1.02 - .30 * (1 - u)), -h * (.80 + .24 * u); a.fill(taper(curve((X1, Y1), (X1 + 8 * q, Y1 - 12 * q), (X1 + 22 * q, Y1 - 10 * q), (X1 + 30 * q, Y1 + 5 * q), n=12), 6.5 * np.sin(np.linspace(.4, 3.05, 12)) + .4), 'cream', .45)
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
