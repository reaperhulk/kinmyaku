"""The hot spring and the climbing kiln below the village, and their doors in the street. Usage: side_stories.py PARTSDIR      writes PARTSDIR/SideStories

Hot spring
  monkey_1, monkey_2   snow monkeys in the water up to the chest, one with a folded towel on its head, one asleep. The water stands at the pivot.
  monkey_small         a young one that sits on the rim with its feet in
  bath_rocks_1..2, bath_screen, bath_sign, bath_buckets
  spring_mouth         the stone head of an old carp, facing left. spring_water is what runs from it, with its pivot in the mouth,
                       1.62 tiles left of the head's own and 0.62 above it, and falls 0.9 tiles
Climbing kiln
  kiln_chamber         one low dome of brick with an open fire mouth. kiln_glow and kiln_fire lie in the mouth, on the same pivot.
  kiln_stack, kiln_smoke       the chimney and what rises from it, 3 tiles above the chimney's foot
  kiln_shelf_raw, kiln_shelf_fired       the same pots, first pale clay and then glazed
  kiln_wood
Tovo's cave by the sea
  tide_shrine          a small shrine on a rock in the sea, with a stone lantern. tide_lamp is only the light in that lantern, on the same pivot.
  tide_boat            a small wooden boat left there as a wish. Its pivot is the waterline.
  tide_post            a painted post with marks for the height of the water, 6 tiles tall
  tide_net             a fishing net with glass floats. It hangs from its pivot.
In the street
  door_spring, door_kiln, door_tide
"""
from parts import *
from cedar_roots import blob, path
PARTS.clear(); PLACES.clear()
PAL.update(dict(fur='#b9aa8c', fur1='#dccfae', fur2='#8a7c70', face='#c8705c', face1='#e09a80', face2='#984c48', towel='#ecdfbc', towel2='#3a6488', tub='#c4935a', tub1='#dcb47c', tub2='#8e6242', bamboo='#b8a860', bamboo1='#d8c888', bamboo2='#86803f',
                clayp='#dccdb0', clayp2='#b4a48c', soot='#3c3444', brk='#b06a48', brk1='#cc8a60', brk2='#7c4640', brk3='#94563f', mortar='#6c4446', bark3='#6e5248', endw='#e0bc84', celadon='#8cb49c', celadon2='#5c8c80', tenmoku='#4c3034', tenmoku1='#8a5034', cobalt='#2c5488', oribe='#4c7c54', shino='#ecd4b4'))
def see(name, hex_, alpha): PAL[name] = f'rgba({int(hex_[:2], 16)},{int(hex_[2:4], 16)},{int(hex_[4:], 16)},{alpha})'; return name
def flame_sign(a, x, y, s, c, w=5):
    """The sign for a hot spring: a bath with three curls of steam."""
    b = Art().stroke('M-24,2C-30,22 -14,30 0,30C14,30 30,22 24,2', c, w * 1.1)
    for i, h in ((-12, 30), (0, 40), (12, 30)): b.stroke(f'M{i},14C{i-9},{14-h*.33} {i+9},{14-h*.66} {i},{14-h}', c, w)
    return a.add(b, x, y, s)

# ---- fur: an outline whose tufts all fall the same way
def shag(points, n, depth, seed, lean=.6):
    """A closed outline through `points`, resampled, with n tufts that hang downward."""
    r = random.Random(seed); p = np.array(points + points[:1], float); from scipy.interpolate import splprep, splev
    tck, _ = splprep(p.T, s=0, per=True); u = np.linspace(0, 1, n + 1)[:-1]; x, y = splev(u, tck); dx, dy = splev(u, tck, der=1); L = np.hypot(dx, dy); nx, ny = dy / L, -dx / L
    if np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y) < 0: nx, ny = -nx, -ny
    d = f'M{x[0]:.1f},{y[0]:.1f}'
    for i in range(n):
        j = (i + 1) % n; q = depth * r.uniform(.6, 1.25); mx, my = (x[i] + x[j]) / 2 + (nx[i] + nx[j]) / 2 * q, (y[i] + y[j]) / 2 + (ny[i] + ny[j]) / 2 * q + q * lean
        d += f'Q{(x[i]+mx)/2+nx[i]*q*.4:.1f},{(y[i]+my)/2+ny[i]*q*.4:.1f} {mx:.1f},{my:.1f}Q{(x[j]+mx)/2:.1f},{(y[j]+my)/2:.1f} {x[j]:.1f},{y[j]:.1f}'
    return d + 'Z'
def strokes(a, seed, x, y, w, h, n, w0=.5):
    r = random.Random(seed)
    for _ in range(n):
        t, q = r.uniform(0, 6.283), r.random() ** .5; u, v = x + w * q * math.cos(t), y + h * q * math.sin(t); k = r.uniform(7, 12); a.line(f'M{u:.0f},{v:.0f}q{(u-x)*.08:.1f},{k*.6:.0f} {(u-x)*.16:.1f},{k:.0f}', w0)
def head(asleep, seed=1):
    """A monkey's head, about 92 wide, its chin at 0."""
    a = Art().fill(shag([(-44, -34), (-36, -72), (0, -90), (36, -72), (44, -34), (28, -2), (0, 8), (-28, -2)], 24, 7, seed), 'fur')
    a.fill(shag([(-34, -50), (-24, -76), (4, -84), (14, -78), (-10, -66), (-22, -44)], 12, 3, seed + 1), 'fur1', 0).fill('M44,-36C42,-10 24,4 2,8C20,-6 32,-22 34,-52C40,-48 44,-42 44,-36Z', 'fur2', 0)
    strokes(a, seed, 0, -74, 26, 9, 7)
    [a.ell(s * 42, -36, 8, 10, 'face', .8).ell(s * 42, -36, 4, 6, 'face2', 0) for s in (-1, 1)]
    a.fill('M0,-54C-8,-64 -30,-62 -31,-44C-32,-32 -22,-26 -19,-16C-15,-2 -8,3 0,3C8,3 15,-2 19,-16C22,-26 32,-32 31,-44C30,-62 8,-64 0,-54Z', 'face').fill('M0,-54C-8,-64 -30,-62 -31,-44C-31,-38 -28,-34 -26,-30C-24,-44 -14,-52 0,-46Z', 'face1', 0).fill('M19,-16C22,-26 32,-32 31,-44C31,-50 29,-54 26,-57C26,-40 16,-30 13,-16C11,-8 6,-2 0,3C8,3 15,-2 19,-16Z', 'face2', 0)
    a.ell(0, -13, 14, 11, 'face1', .5)
    if asleep: a.line('M-22,-36q7,7 14,1M8,-35q7,6 14,-1', 1.2).line('M-23,-42q7,-5 14,-1M9,-43q7,-4 14,1', .6).line('M-6,-7q6,3 12,0', .9)
    else: a.line('M-22,-34q7,-8 14,0M8,-34q7,-8 14,0', 1.25).line('M-22,-43q7,-5 14,-1M8,-44q7,-4 14,1', .6).line('M-8,-9q8,7 16,0', .9)
    return a.line('M-3,-19l-2,3M3,-19l2,3', 1).fill('M-29,-31q6,-3 11,0q-5,4 -11,0ZM18,-31q6,-3 11,0q-5,4 -11,0Z', 'face1', 0)
def ripples(a, w):
    for k, (q, y) in enumerate(((1, 1), (1.22, 9))): a.fill(taper([(w * q * t, y + 5 * math.sqrt(max(0, 1 - t * t))) for t in np.linspace(-1, 1, 40)], (4.6 - k * 1.5) * (.35 + .65 * np.abs(np.sin(np.linspace(0, 9 + k, 40)))) ), see(f'ripple{k}', 'e8f0d8', .9 - .3 * k), 0)
    return a
def bather(k):
    a = Art().fill(shag([(-62, 6), (-58, -26), (-36, -46), (0, -52), (36, -46), (58, -26), (62, 6), (0, 10)], 26, 8, 5 + k), 'fur').fill(shag([(-54, 0), (-50, -24), (-32, -40), (-16, -38), (-34, -20), (-38, 2)], 12, 4, 7 + k), 'fur1', 0).fill('M60,4C58,-20 46,-40 30,-46C40,-26 40,-8 34,6Z', 'fur2', 0)
    strokes(a, 3 + k, 0, -18, 46, 14, 14); a.fill('M-24,4C-22,-14 -10,-22 0,-22C10,-22 22,-14 24,4Z', 'fur1', 0)
    if k: a.add(head(True, 4), 9, -34, 1.02, False, 13); a.fill(taper([(40, 4), (46, -14), (38, -30), (24, -34)], [20, 17, 14, 11]), 'fur', .8).ell(24, -34, 9, 6, 'face', .7)
    else:
        a.add(head(False, 1), -2, -34, 1.02, False, -3)
        a.fill('M-36,-128C-20,-137 22,-138 34,-130L38,-114C20,-106 -22,-106 -38,-112Z', 'towel').fill('M38,-114C20,-106 -22,-106 -38,-112L-37,-119C-20,-113 20,-113 37,-121Z', 'cream2', 0).fill('M12,-136L20,-135L24,-108L15,-107Z', 'towel2', 0).line('M-37,-120C-20,-114 20,-114 36,-122', .6)
        a.fill(taper([(-46, 6), (-34, -8), (-14, -9)], [16, 14, 10]), 'fur', .8).fill(taper([(46, 6), (34, -8), (14, -9)], [16, 14, 10]), 'fur', .8).ell(-10, -9, 8, 6, 'face', .7).ell(10, -9, 8, 6, 'face', .7)
    return ripples(a, 66)
# The water hides what is below the clip.
for k in range(2): part(f'monkey_{k+1}', bather(k), clip='M-120,-200H120V-3C80,12 40,15 0,15C-40,15 -80,12 -120,-3Z', motion=[bob(0, .014, 3.4 + k), squash(4.2 + k, y=(.985, 1.015))])
def limb(p, w0, w1): return taper(curve(*p), np.linspace(w0, w1, 24))
a = Art().fill(limb(((14, -8), (34, -2), (44, -8), (42, -26)), 13, 8), 'fur', .8)
a.fill(shag([(-26, 0), (-30, -30), (-14, -50), (14, -50), (28, -28), (28, 0), (0, 6)], 18, 6, 21), 'fur').fill(shag([(-22, -6), (-24, -30), (-10, -44), (-4, -30), (-10, -6)], 9, 3, 22), 'fur1', 0)
a.fill(limb(((-6, -8), (-34, -26), (-40, 2), (-36, 26)), 20, 11), 'fur', .8).fill('M-42,22C-46,34 -30,34 -30,24Z', 'face', .7).fill(limb(((12, -6), (-16, -24), (-24, 4), (-20, 28)), 20, 11), 'fur', .8).fill('M-26,24C-30,36 -13,36 -14,25Z', 'face', .7)
a.fill(limb(((18, -40), (18, -20), (4, -14), (-9, -18)), 14, 9), 'fur1', .7).ell(-9, -18, 6, 5, 'face', .6); a.add(head(False, 9), -4, -40, .72, False, -6)
part('monkey_small', Art().add(a, 0, 0, .84), motion=[sway(1.3, 2.9), squash(3.1, y=(.98, 1.02))])

# ---- the bath
def rock(x, y, w, h, seed, moss=True, snow=False):
    a = Art(); q = blob(seed, w, h, .09, 60); q[:, 1] = np.minimum(q[:, 1], h * .55); a.poly(q + [x, y], 'stone2')
    a.poly([(x + u * .92 - w * .05, y + v * .86 - h * .08) for u, v in q if v < h * .3 or u < 0], 'stone', 0); a.poly([(x + u * .60 - w * .22, y + v * .40 - h * .42) for u, v in q], 'ag2', 0)
    a.poly([(x + u * .5 + w * .42, y + v * .8 + h * .02) for u, v in q if u > -w * .2], 'basalt2', 0)
    a.line(f'M{x-w*.5:.0f},{y+h*.1:.0f}q{w*.2:.0f},{h*.16:.0f} {w*.42:.0f},{h*.04:.0f}M{x+w*.1:.0f},{y-h*.2:.0f}q{w*.12:.0f},{h*.3:.0f} {w*.02:.0f},{h*.5:.0f}', .5)
    if snow: a.fill(path([(x + w * t, y - h * (.93 * math.sqrt(max(0, 1 - (t * .98) ** 2))) - 4) for t in np.linspace(-.78, .72, 18)] + [(x + w * t, y - h * (.52 * math.sqrt(max(0, 1 - t * t))) + 5 * math.sin(t * 15)) for t in np.linspace(.70, -.74, 26)]) + 'Z', 'snow', .7)
    elif moss: a.fill(path([(x + w * t, y - h * (.90 * math.sqrt(max(0, 1 - (t * .98) ** 2))) - 2) for t in np.linspace(-.7, .3, 14)] + [(x + w * t, y - h * (.62 * math.sqrt(max(0, 1 - t * t))) + 3 * math.sin(t * 19)) for t in np.linspace(.28, -.66, 20)]) + 'Z', 'leaf2', .5)
    return a
def rocks(L): a = Art(); [a.add(rock(*q)) for q in L]; return a
part('bath_rocks_1', rocks(((-52, -40, 56, 48, 3, False, True), (64, -34, 50, 42, 5, True), (4, -22, 46, 34, 8, False), (-98, -10, 26, 20, 11, True))))
part('bath_rocks_2', rocks(((40, -42, 62, 52, 14, True), (-58, -30, 52, 40, 17, False, True), (104, -12, 24, 20, 19, False), (-8, -12, 32, 22, 23, True))))
a = Art(); r = random.Random(6)
for i in range(17):
    x = -170 + i * 21.2; h = 262 + r.uniform(-9, 9); a.fill(f'M{x-10},0V{-h}Q{x},{-h-7} {x+10},{-h}V0Z', ('bamboo', 'bamboo1', 'bamboo')[i % 3], .8).fill(f'M{x+3},0V{-h}Q{x+7},{-h-2} {x+10},{-h}V0Z', 'bamboo2', 0)
    y = r.uniform(-60, -10)
    while y > -h + 14: a.line(f'M{x-10},{y:.0f}h20', .8).line(f'M{x-10},{y-4:.0f}h20', .3); y -= r.uniform(58, 84)
for y in (-46, -214): a.fill(f'M-188,{y-7}H188V{y+7}H-188Z', 'bark3').fill(f'M-188,{y-7}H188V{y-3}H-188Z', 'bark', 0); [a.line(f'M{-170+i*42.4-7:.0f},{y-9}l14,18m0,-18l-14,18', 1.1) for i in range(9)]
for x in (-182, 182): a.fill(f'M{x-9},6V-276H{x+9}V6Z', 'wood').fill(f'M{x+3},6V-276H{x+9}V6Z', 'boot2', 0)
part('bath_screen', Art().add(a, 0, 0, .88))
a = Art().fill('M-10,6L-9,-214H9L10,6Z', 'wood').fill('M3,6V-214H9L10,6Z', 'boot2', 0).line('M-4,-10V-60M-2,-20V-50', .4).fill('M-64,-222L0,-236L64,-222V-210L0,-224L-64,-210Z', 'wood2', .8)
a.fill('M-56,-208L56,-208L54,-122L-54,-122Z', 'pine_w1').fill('M-56,-208L56,-208L56,-201L-56,-201Z', 'pine_w2', 0).fill('M-55,-134H55L54,-122H-54Z', 'pine_w', 0).line('M-50,-190H-30M34,-140H50M-50,-148H-40', .4); flame_sign(a, 0, -166, .98, 'red', 6)
a.add(rock(-16, -4, 26, 18, 31, True)).add(rock(20, 0, 18, 12, 33, False)); part('bath_sign', Art().add(a, 0, 0, .82))
def tub(a, x, y, w, h, water=False):
    a.fill(f'M{x-w},{y-h}L{x-w*.88},{y}Q{x},{y+7} {x+w*.88},{y}L{x+w},{y-h}Z', 'tub').fill(f'M{x-w},{y-h}L{x-w*.88},{y}Q{x-w*.7},{y+4} {x-w*.52},{y+4}L{x-w*.58},{y-h}Z', 'tub1', 0).fill(f'M{x+w*.44},{y-h}L{x+w*.40},{y+4}Q{x+w*.7},{y+3} {x+w*.88},{y}L{x+w},{y-h}Z', 'tub2', 0)
    [a.line(f'M{x+w*k:.0f},{y-h+3}L{x+w*k*.9:.0f},{y+3}', .4) for k in (-.6, -.25, .1, .45, .75)]
    [a.fill(f'M{x-w*q},{y-h*k-3}Q{x},{y-h*k+5} {x+w*q},{y-h*k-3}V{y-h*k+4}Q{x},{y-h*k+12} {x-w*q},{y-h*k+4}Z', 'brass', .6) for k, q in ((.76, .97), (.24, .91))]; return a.ell(x, y - h, w, 8, 'tub2', .9).ell(x, y - h + 1, w * .86, 5.4, 'teal' if water else 'boot2', .5)
a = Art().fill('M34,2V-26H44V2ZM68,2V-26H78V2Z', 'tub2').fill('M28,-38H84V-24H28Z', 'tub1').fill('M28,-29H84V-24H28Z', 'tub', 0)
tub(a, -46, 0, 34, 42); tub(a, 12, 0, 26, 34, True); tub(a, -44, -48, 29, 36); a.fill('M-72,-84C-60,-92 -30,-92 -18,-85L-22,-62C-26,-56 -32,-60 -32,-70L-34,-80L-70,-78Z', 'towel', .8).fill('M-29,-84L-24,-83L-27,-60L-31,-64Z', 'towel2', 0)
a.fill('M44,-40C44,-54 70,-54 70,-40Z', 'brass', .8).fill(taper([(66, -44), (84, -52), (96, -54)], [5, 4.5, 5]), 'wood', .6); part('bath_buckets', a)

# ---- the carp
def scales(a, clip_in, x0, y0, w, h, q=15, c='stone2'):
    for j in range(int(h / (q * .7))):
        for i in range(int(w / q) + 1):
            x, y = x0 + i * q + (j % 2) * q / 2, y0 + j * q * .7
            if clip_in(x, y): a.line(f'M{x-q/2:.1f},{y:.1f}a{q/2:.1f},{q/2:.1f} 0 0,0 {q:.1f},0', .5)
a = Art()
a.fill('M8,-214C-30,-222 -40,-196 -46,-184L34,-150Z', 'stone2').line('M-34,-190L6,-160M-18,-206L14,-166M-2,-212L24,-168', .6)                       # the fin on its back
a.fill('M20,6C10,-10 -40,-22 -92,-30C-150,-38 -206,-58 -232,-74C-242,-80 -236,-90 -224,-90L-196,-92L-222,-104C-238,-110 -238,-122 -222,-128C-190,-144 -150,-180 -96,-196C-46,-210 6,-200 26,-176Z', 'stone')
a.fill('M20,6C10,-10 -40,-22 -92,-30C-150,-38 -206,-58 -232,-74C-200,-70 -150,-62 -100,-62C-40,-62 0,-60 24,-70Z', 'stone2', 0).fill('M-222,-122C-190,-138 -150,-174 -96,-190C-60,-200 -20,-198 0,-190C-60,-184 -110,-164 -146,-136C-172,-118 -200,-112 -222,-110Z', 'ag2', 0)
a.fill('M-228,-104L-190,-108C-172,-104 -168,-90 -184,-84L-230,-84C-214,-88 -204,-92 -206,-96Z', 'dark', .8)
a.fill('M-244,-114C-236,-122 -214,-120 -206,-110C-212,-102 -236,-102 -244,-108Z', 'stone', .8).fill('M-246,-82C-238,-90 -214,-90 -208,-82C-212,-72 -238,-70 -246,-76Z', 'stone', .8)                    # lips
a.fill('M-112,-34C-70,-60 -66,-128 -104,-172C-82,-164 -48,-140 -46,-100C-46,-66 -68,-38 -92,-30Z', 'ag2', .9).line('M-100,-40C-64,-66 -60,-120 -90,-160', .5)                                   # gill cover
scales(a, lambda x, y: x > -40 - (y + 100) ** 2 / 900 and x < 16 and -182 < y < -20 + x * .3, -44, -182, 66, 170, 21)
a.ell(-150, -122, 17, 17, 'ag1', 1).ell(-152, -121, 11, 11, 'gold', .6).ell(-154, -121, 6, 6, 'dark', 0).fill('M-172,-132C-160,-148 -138,-146 -130,-130C-144,-138 -158,-138 -172,-132Z', 'stone2', .8)
a.stroke('M-212,-76C-210,-56 -222,-46 -234,-42', 'stone2', 5).line('M-209,-76C-207,-55 -220,-44 -234,-39M-215,-76C-213,-58 -223,-49 -234,-45', .5).ell(-206, -124, 3.4, 2.6, 'dark', 0)
[a.poly(blob(40 + i, q, q * .55, .15) + [x, y], c, .4) for i, (x, y, q, c) in enumerate(((-88, -194, 19, 'leaf2'), (-4, -192, 22, 'leaf'), (-60, -30, 17, 'leaf2'), (-126, -44, 11, 'leaf'), (-132, -172, 10, 'leaf2')))]
a.fill('M-2,8L6,-216C12,-226 40,-222 44,-210V8Z', 'basalt2').fill('M-2,8L6,-216C10,-222 18,-222 22,-218L16,8Z', 'stone', 0).line('M4,-150H40M2,-84H44M20,-150V-84M30,-84V-20M0,-20H44', .5)
part('spring_mouth', a, pivot=(0, 0))
def fall(name, out, W, Hh, ox, oy):
    """How far along the water each place lies, and where across it."""
    import cv2; y, x = np.mgrid[0:Hh, 0:W]; c = curve((8, -2), (-22, -6), (-34, 20), (-36, 128), n=60); X, Y = (x - ox) / D, (y - oy) / D; d = np.hypot(X[..., None] - c[:, 0], Y[..., None] - c[:, 1]); k = d.argmin(-1); t = np.gradient(c, axis=0); t /= np.hypot(*t.T)[:, None]
    across = (X - c[k, 0]) * -t[k, 1] + (Y - c[k, 1]) * t[k, 0]; g = np.dstack([np.zeros((Hh, W)), k / 59, (across / 16 + 1) / 2]); cv2.imwrite(f'{out}/{name}_flow.png', (g.clip(0, 1) * 65535).astype('u2')); return dict(flow=f'{name}_flow.png')
part('spring_water', Art().fill(taper(curve((8, -2), (-22, -6), (-34, 20), (-36, 128), n=40), np.linspace(17, 27, 40)), 'sea3'), motion=[dict(type='flow', bands=3, speed=0, wobble=.4, waves=1.4, run=1., rough=.4)], extra=fall)

# ---- the kiln
def arch_bricks(a, cx, cy, R, w, a0, a1, n, cols, k=.6):
    for i in range(n):
        g0, g1 = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n; a.poly([(cx + q * math.cos(g), cy + q * math.sin(g)) for q, g in ((R, g0), (R + w, g0), (R + w, g1), (R, g1))], cols[i % len(cols)], k)
    return a
def dome(x, W=262, H=338): return -H * max(0, 1 - abs(x / W) ** 2.5) ** .5
a = Art(); r = random.Random(12); xs = np.linspace(-262, 262, 80); a.poly([(x, dome(x)) for x in xs] + [(262, 8), (-262, 8)], 'mortar')
for j in range(13):
    y = -j * 26.5
    for i in range(-6, 7):
        x0, x1 = i * 46 + (j % 2) * 23 - 21, i * 46 + (j % 2) * 23 + 21; top = y - 22
        pts = [(x, max(v, dome(x) + 7)) for x, v in [(x0, y), (x0, top), ((x0 + x1) / 2, top), (x1, top), (x1, y)]]
        pts = [(min(max(x, -250), 250), v) for x, v in pts]
        if min(v for _, v in pts) > y - 6 or x1 < -250 or x0 > 250 or min(dome(x0) if abs(x0) < 262 else 0, dome(x1) if abs(x1) < 262 else 0) > y - 8: continue
        d = (x0 / 262) * .6 + r.uniform(-.55, .55) + (y / 340) * .7; a.poly(pts, 'brk1' if d < -.55 else 'brk' if d < .15 else 'brk3' if d < .5 else 'brk2', .45)
a.fill(taper([(x, dome(x) + 2) for x in np.linspace(-259, 259, 90)], 15 + 5 * np.sin(np.linspace(0, 23, 90))), 'clay', .8).fill(taper([(x, dome(x) - 1) for x in np.linspace(-240, 60, 60)], [6] * 60), 'clay1', 0)
a.fill('M-86,8V-96C-86,-196 86,-196 86,-96V8Z', 'soot').fill('M-68,8V-92C-68,-170 68,-170 68,-92V8Z', 'dark', .8); arch_bricks(a, 0, -92, 72, 30, math.pi, math.tau, 11, ('brk1', 'clay', 'brk'))
[a.fill(f'M{s*72},{-y}H{s*102}V{-y-28}H{s*72}Z', ('brk1', 'brk', 'clay')[k], .6) for s in (-1, 1) for k, y in enumerate((60, 30, 0))]
for i, (u, v, q) in enumerate(((0, -214, 30), (-30, -238, 17), (34, -248, 20), (6, -270, 24))): a.poly(blob(70 + i, q, q * .8, .13) + [u, v], see(f'sooty{i}', '2c2438', .42 - i * .06), 0)       # years of smoke
[a.ell(x, y, 15, 15, 'soot', .8).ell(x, y, 9, 9, 'dark', 0) for x, y in ((-168, -152), (168, -152))]
a.fill('M-276,10V-14H276V10Z', 'stone2').line('M-200,-14V10M-120,-14V10M118,-14V10M204,-14V10', .6).fill('M-276,-8V-14H276V-8Z', 'stone', 0); part('kiln_chamber', a)
a = Art().fill('M-66,-10V-92C-66,-168 66,-168 66,-92V-10Z', see('embers', 'c8482c', .95), 0).fill('M-54,-10V-84C-54,-144 54,-144 54,-84V-10Z', 'glow_lava', 0).fill('M-38,-10V-68C-38,-112 38,-112 38,-68V-10Z', 'glow_core', 0); part('kiln_glow', a, motion=[squash(1.7, y=(.985, 1.015))])
def tongue(x, h, w, lean): return f'M{x-w},-10C{x-w*1.2},{-h*.4} {x-w*.1+lean*.2},{-h*.5} {x+lean},{-h}C{x+w*.35+lean*.6},{-h*.62} {x+w*1.3},{-h*.42} {x+w},-10Z'
a = Art(); [a.fill(tongue(*q), 'glow_lava', .6) for q in ((-38, 78, 17, 6), (36, 84, 18, -5), (0, 126, 25, 5))]; [a.fill(tongue(*q), 'glow_hot', 0) for q in ((-38, 48, 10, 3), (36, 52, 10, -3), (0, 84, 15, 2))]
[a.fill(taper([(-56 * s, -12), (50 * s, -22)], [15, 12]), 'bark3', .7) for s in (-1, 1)]; part('kiln_fire', a, motion=[squash(.62, x=(.96, 1.05), y=(.90, 1.08)), bend(.03, .9, 1.7)])
def smoke():
    a = Art(); L = ((0, 0, 24), (-16, -34, 32), (16, -62, 34), (-14, -100, 44), (28, -136, 46), (-8, -176, 40))
    for i, (x, y, q) in enumerate(L): a.poly(blob(50 + i, q, q * .82, .10) + [x, y], see('puffy', 'b4b0a4', .62), 0)
    for i, (x, y, q) in enumerate(L): a.poly(blob(60 + i, q * .66, q * .5, .10) + [x - q * .2, y - q * .2], see('puffy1', 'e8dfc4', .55), 0)
    return a
part('kiln_smoke', smoke(), motion=[bend(.16, 5.2, 1.5, .4), squash(3.7, x=(.95, 1.05), y=(.97, 1.04))], fade=('y', .95, .12))
a = Art(); r = random.Random(3); a.fill('M-92,8L-66,-392H66L92,8Z', 'mortar')
for j in range(15):
    y = -j * 26 + 4; w0, w1 = 90 - 26 * (-y / 392), 90 - 26 * ((-y + 22) / 392); e = [-1, -.36, .30, 1] if j % 2 else [-1, -.62, .02, .64, 1]
    for u, v in zip(e, e[1:]): d = (u + v) / 2 + r.uniform(-.5, .5); a.poly([(u * w0 + 2, y), (u * w1 + 2, y - 22), (v * w1 - 2, y - 22), (v * w0 - 2, y)], 'brk1' if d < -.45 else 'brk' if d < .2 else 'brk3' if d < .6 else 'brk2', .45)
a.fill('M-80,-388H80V-412H-80Z', 'clay').fill('M20,-388H80V-412H20Z', 'clay2', 0).fill('M-68,-412H68V-424H-68Z', 'soot', .8); [a.fill(f'M{-88+y*.066:.0f},{-y}H{88-y*.066:.0f}V{-y-11}H{-88+y*.066:.0f}Z', 'iron2', .7) for y in (96, 262)]
a.fill('M-102,10V-12H102V10Z', 'stone2').fill('M-102,-7V-12H102V-7Z', 'stone', 0); part('kiln_stack', Art().add(a, 0, 0, .88))
def pot(kind, x, y, s, c, c2, drip=None):
    """A pot that stands at x, y."""
    S = dict(vase='M-10,-64C-8,-54 -24,-46 -25,-28C-25,-12 -14,0 -12,0H12C14,0 25,-12 25,-28C24,-46 8,-54 10,-64Z', bowl='M-32,-28C-30,-8 -14,-4 -11,0H11C14,-4 30,-8 32,-28Z', jar='M-17,-46C-32,-38 -30,-8 -17,0H17C30,-8 32,-38 17,-46Z', cup='M-14,-30C-15,-12 -12,-2 -10,0H10C12,-2 15,-12 14,-30Z', flask='M-6,-58C-4,-40 -20,-34 -20,-16C-20,-6 -14,0 -11,0H11C14,0 20,-6 20,-16C20,-34 4,-40 6,-58Z', plate='M-36,-36A36,36 0 0,1 36,-36A36,36 0 0,1 -36,-36Z')[kind]
    b = Art().fill(S, c)
    shade_ = dict(vase='M10,-64C8,-54 24,-46 25,-28C25,-12 14,0 12,0H2C10,-12 14,-26 10,-40C8,-50 2,-54 4,-64Z', bowl='M32,-28C30,-8 14,-4 11,0H2C14,-8 18,-16 18,-28Z', jar='M17,-46C32,-38 30,-8 17,0H4C16,-10 18,-34 6,-46Z', cup='M14,-30C15,-12 12,-2 10,0H3C6,-8 7,-18 6,-30Z', flask='M6,-58C4,-40 20,-34 20,-16C20,-6 14,0 11,0H3C10,-8 10,-22 4,-34C1,-42 2,-50 2,-58Z', plate='M36,-36A36,36 0 0,1 0,0A44,44 0 0,0 26,-60A36,36 0 0,1 36,-36Z')[kind]
    b.fill(shade_, c2, 0)
    if kind == 'plate': b.ell(0, -36, 24, 24, c2, .5).ell(0, -36, 21, 21, c, 0)
    if kind == 'jar': b.fill('M-18,-46H18V-53H-18Z', c2, .6).ell(0, -56, 5, 5, c, .6)
    if drip: w = dict(vase=18, bowl=29, jar=24, cup=13, flask=11, plate=0)[kind]; y0 = dict(vase=-44, bowl=-27, jar=-45, cup=-29, flask=-38, plate=0)[kind]; w and b.fill(f'M{-w},{y0}H{w}L{w*1.04},{y0+10}Q{w*.8},{y0+20} {w*.55},{y0+9}Q{w*.25},{y0+28} {-w*.05},{y0+9}Q{-w*.35},{y0+18} {-w*.6},{y0+8}Q{-w*.9},{y0+16} {-w*1.04},{y0+8}Z', drip, .5)
    return Art().add(b, x, y, s)
def shelf(fired):
    a = Art().fill('M-150,-232H150V0H-150Z', 'boot2', .9).fill('M-150,-232H150V-214H-150Z', 'dark', 0)
    pots = (('vase', -112, -156, .98), ('bowl', -52, -156, 1.), ('jar', 12, -156, .98), ('cup', 58, -156, 1.), ('flask', 104, -156, 1.05), ('plate', -106, -76, .92), ('cup', -56, -76, 1.05), ('vase', -14, -76, 1.02), ('bowl', 44, -76, 1.), ('plate', 106, -76, .92), ('jar', -108, 0, 1.15), ('bowl', -42, 0, 1.1), ('bowl', -42, -28, 1.), ('flask', 14, 0, 1.1), ('jar', 66, 0, 1.1), ('cup', 114, 0, 1.15))
    glaze_ = (('celadon', 'celadon2', None), ('tenmoku', 'dark', 'tenmoku1'), ('shino', 'clay', 'red'), ('cobalt', 'glaze2', None), ('oribe', 'pine', 'shino'), ('shino', 'cream2', None), ('celadon', 'celadon2', None), ('tenmoku1', 'tenmoku', 'gold'), ('cobalt', 'glaze2', 'white'), ('celadon', 'celadon2', None), ('shino', 'clay', 'cobalt'), ('oribe', 'pine', None), ('shino', 'clay', 'tenmoku1'), ('red', 'red2', 'dark'), ('celadon', 'celadon2', 'white'), ('tenmoku', 'dark', 'gold'))
    for (k, x, y, s), (c, c2, d) in zip(pots, glaze_): a.add(pot(k, x, y, s, *(((c, c2, d)) if fired else ('clayp', 'clayp2'))))
    if fired: a.line('M-120,-116q10,-8 22,0M-122,-104q14,8 30,0', .5).stroke('M88,-114C98,-126 112,-98 124,-112', 'cobalt', 4); [a.fill(f'M{x},{y}l2,-6l2,6l6,2l-6,2l-2,6l-2,-6l-6,-2Z', 'white', 0) for x, y in ((-122, -196), (0, -186), (-24, -112), (-122, -38), (54, -36), (96, -194))]
    for y in (-156, -76, 0): a.fill(f'M-164,{y}H164V{y+11}H-164Z', 'pine_w', .8).fill(f'M-164,{y+7}H164V{y+11}H-164Z', 'pine_w2', 0)
    for x in (-154, 154): a.fill(f'M{x-8},14V-246H{x+8}V14Z', 'wood').fill(f'M{x+2},14V-246H{x+8}V14Z', 'boot2', 0)
    return a.fill('M-172,-244H172V-232H-172Z', 'pine_w', .8)
part('kiln_shelf_raw', shelf(False)); part('kiln_shelf_fired', shelf(True))
a = Art().fill('M-108,2L-26,-142H26L108,2Z', 'soot', .8); r = random.Random(8)
for j in range(5):
    n = 6 - j
    for i in range(n):
        x, y = (i - (n - 1) / 2) * 38 + r.uniform(-3, 3), -16 - j * 29; k = r.randrange(3)
        if k == 0: a.ell(x, y, 20.5, 18.5, 'bark3').ell(x - 1, y, 15.5, 14, 'endw', .5).line(f'M{x-8},{y}a7,6 0 1,0 14,0a7,6 0 1,0 -14,0M{x-3},{y}h5', .4)
        else: g = r.uniform(-.3, .3) + (math.pi if k == 2 else 0); q = [(21 * math.cos(t), 24 * math.sin(t)) for t in np.linspace(math.pi, math.tau, 12)]; T = lambda u, v: (x + u * math.cos(g) - (v + 8) * math.sin(g), y + u * math.sin(g) + (v + 8) * math.cos(g)); a.poly([T(u, v) for u, v in q], 'bark3').poly([T(u * .84, v * .8) for u, v in q], 'endw', .5).line('M%.0f,%.0fL%.0f,%.0f' % (*T(0, -11), *T(0, -2)), .4)
part('kiln_wood', a)

# ---- the doors in the street
def steps(a, w, cols, n=4):
    for q in range(n): a.fill(f'M{-w+q*11},{6 if q == 0 else -10-q*15}H{w-q*11}V{-25-q*15}H{-w+q*11}Z', cols[q], .6)
    return a
a = Art().fill('M-92,6V-232H92V6Z', 'dark', .6).fill('M-86,0V-196H86V0Z', see('steamy', '3c7488', 1), 0); steps(a, 88, ('stone', 'stone2', 'teal2', 'far1'))
[a.poly(blob(80 + i, q, q * .7, .12) + [x, y], see(f'steam{i % 2}', ('dfe6d0', 'b8d0c8')[i % 2], .62), 0) for i, (x, y, q) in enumerate(((-46, -66, 34), (38, -84, 40), (-10, -116, 44), (52, -138, 28), (-54, -140, 30)))]
for s in (-1, 1): a.fill(f'M{s*92-10},6V-252H{s*92+10}V6Z', 'pine_w').fill(f'M{s*92+2},6V-252H{s*92+10}V6Z', 'pine_w2', 0).fill(f'M{s*92-15},8V-16H{s*92+15}V8Z', 'stone2', .8)
a.fill('M-86,-206H86V-138L80,-130L62,-134L45,-128L30,-134V-196H28V-134L10,-129L-10,-133L-28,-128V-196H-30V-133L-48,-128L-66,-134L-80,-129L-86,-136Z', 'noren').fill('M-86,-206H86V-196H-86Z', 'glaze2', 0).line('M-29,-196V-132M29,-196V-132M-60,-196V-150M58,-196V-150', .5); flame_sign(a, 0, -160, .74, 'cream', 6.6)
a.fill('M-100,-206H100V-213H-100Z', 'bamboo', .8).fill('M-116,-226C-60,-250 60,-250 116,-226L108,-210C60,-226 -60,-226 -108,-210Z', 'tile', .9)
[a.line(f'M{x},{-243+abs(x)*.10+3:.0f}L{x*.98:.0f},{-223+abs(x)*.07:.0f}', .6) for x in range(-90, 91, 18)]; a.fill('M-34,-240H34V-252H-34Z', 'tile2', .8); part('door_spring', a, motion=())
a = Art().fill('M-124,8V-150C-124,-300 124,-300 124,-150V8Z', 'mortar'); arch_bricks(a, 0, -146, 82, 20, math.pi, math.tau, 12, ('brk', 'brk1', 'brk3'), .5); arch_bricks(a, 0, -146, 104, 18, math.pi, math.tau, 15, ('brk1', 'brk3', 'clay', 'brk'), .5)
for s in (-1, 1):
    for k in range(6): y = -2 - k * 24.4; a.poly([(s * 82, y), (s * (100 if k % 2 else 110), y), (s * (100 if k % 2 else 110), y - 22), (s * 82, y - 22)], ('brk1', 'brk', 'clay', 'brk3')[(k + (s > 0) * 2) % 4], .5).poly([(s * (103 if k % 2 else 113), y), (s * 122, y), (s * 122, y - 22), (s * (103 if k % 2 else 113), y - 22)], ('brk3', 'brk1', 'brk2')[k % 3], .5)
a.fill('M-79,6V-146C-79,-252 79,-252 79,-146V6Z', 'soot').fill('M-79,6V-146C-79,-180 -64,-204 -44,-214V6Z', 'dark', 0).fill('M-60,0V-116C-60,-186 60,-186 60,-116V0Z', 'glow_lava', 0).fill('M-42,0V-96C-42,-146 42,-146 42,-96V0Z', 'glow_core', 0); steps(a, 78, ('brk1', 'brk', 'brk2', 'red2'))
a.poly([(-22, -264), (22, -264), (16, -228), (-16, -228)], 'stone', .9)
a.add(pot('jar', 0, 0, .52, 'tenmoku1', 'tenmoku', 'gold'), 0, -232); a.fill('M-132,10V-8H-76V10ZM76,10V-8H132V10Z', 'stone2', .8); part('door_kiln', a)

# ---- the cave by the sea
PAL.update(dict(shl='#d6cba8', shl1='#ece2c0', shl2='#a39c86', shl3='#7f8480', wet='#4f6a70', buoy='#7cb8a8', buoy1='#c8e4cc', buoy2='#3f7c7c', buoya='#d8a04c', buoya1='#f0d08c', buoya2='#a06a34', buoyb='#5f90b4', buoyb1='#b4d4dc', buoyb2='#34587c', twine='#b89a68', twine2='#7a6248', ver='#c0503a', ver2='#8c3838', kelp='#5c7a4c', kelp2='#3c5c48'))
def float_(a, x, y, R, c='buoy'):
    """A glass float in its net of twine."""
    b = Art().ell(0, 0, R, R, c).fill(f'M{R*.5:.1f},{-R*.86:.1f}C{R*1.02:.1f},{-R*.5:.1f} {R*1.05:.1f},{R*.5:.1f} {R*.3:.1f},{R*.95:.1f}C{-R*.2:.1f},{R*1.02:.1f} {-R*.6:.1f},{R*.8:.1f} {-R*.76:.1f},{R*.62:.1f}C{R*.1:.1f},{R*.7:.1f} {R*.7:.1f},{R*.1:.1f} {R*.5:.1f},{-R*.86:.1f}Z', c + '2', 0).ell(-R * .38, -R * .42, R * .24, R * .17, c + '1', 0)
    return a.add(b.line(f'M0,{-R}C{-R*.7:.1f},{-R*.4:.1f} {-R*.7:.1f},{R*.4:.1f} 0,{R}M0,{-R}C{R*.7:.1f},{-R*.4:.1f} {R*.7:.1f},{R*.4:.1f} 0,{R}M{-R*.96:.1f},{R*.1:.1f}Q0,{R*.5:.1f} {R*.96:.1f},{R*.1:.1f}', .6).fill(f'M{-R*.24:.1f},{-R*.9:.1f}L{-R*.18:.1f},{-R*1.24:.1f}H{R*.18:.1f}L{R*.24:.1f},{-R*.9:.1f}Z', 'twine', .6), x, y)
def barnacles(a, seed, x, y, w, h, n):
    r = random.Random(seed)
    for _ in range(n): u, v, q = x + r.uniform(-w, w), y + r.uniform(-h, h), r.uniform(3.6, 6.4); a.fill(f'M{u-q:.1f},{v+q*.6:.1f}L{u-q*.45:.1f},{v-q*.6:.1f}H{u+q*.45:.1f}L{u+q:.1f},{v+q*.6:.1f}Z', 'shl1', .5).ell(u, v - q * .55, q * .4, q * .22, 'dark', 0)
    return a
def weed(a, x, y, L, seed, up=False):
    r = random.Random(seed); g = -1 if up else 1
    for k in range(4): u = x + (k - 1.5) * 8; l = L * r.uniform(.6, 1.1); a.fill(taper(curve((u, y), (u + r.uniform(-8, 8), y + g * l * .35), (u + r.uniform(-14, 14), y + g * l * .7), (u + r.uniform(-9, 9), y + g * l)), 8 * np.sin(np.linspace(.5, 3.0, 24))), ('kelp', 'kelp2')[k % 2], .6)
    return a
def swag(a, x0, y0, x1, y1, drop, w=5):
    """A thick rope that hangs between two points, with the marks of its twist."""
    c = [(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + drop * 4 * t * (1 - t)) for t in np.linspace(0, 1, 40)]; a.fill(taper(c, [w] * 40), 'twine', .7); [a.line(f'M{x-w*.4:.1f},{y+w*.45:.1f}l{w*.8:.1f},{-w*.9:.1f}', .45) for x, y in c[2:-2:3]]; return c
def tide_shrine():
    a = rocks(((-150, -34, 66, 48, 31, True), (150, -40, 64, 54, 34, False), (-62, -58, 96, 78, 37, False), (70, -62, 92, 80, 41, True), (4, -26, 84, 44, 45, False))); barnacles(a, 3, -40, -24, 150, 14, 13); weed(a, -176, -30, 30, 5); weed(a, 176, -34, 32, 8); weed(a, 18, -40, 30, 11)
    a.fill('M-152,-128H88L96,-108H-160Z', 'stone').fill('M-160,-108H96V-96H-160Z', 'stone2').line('M-100,-128v20M-40,-128v20M30,-128v20', .5)
    y = -128; a.fill(f'M-110,{y}V-262H46V{y}Z', 'plaster').fill(f'M18,{y}V-262H46V{y}Z', 'shl2', 0).fill(f'M-72,{y}V-236H8V{y}Z', 'dark', .8).fill(f'M-66,{y}V-230H-34V{y}ZM-30,{y}V-230H2V{y}Z', 'wood', .7); [a.line(f'M{x},{y}V-230', .6) for x in (-58, -50, -42, -22, -14, -6)]; a.line(f'M-66,-180H-34M-30,-180H2', .8).ell(-36, -172, 3, 3, 'gold', .5).ell(-28, -172, 3, 3, 'gold', .5)
    for x in (-112, 48): a.fill(f'M{x-8},{y+2}V-268H{x+8}V{y+2}Z', 'ver').fill(f'M{x+2},{y+2}V-268H{x+8}V{y+2}Z', 'ver2', 0)
    a.fill('M-128,-256H64V-268H-128Z', 'ver').fill('M-128,-259H64V-256H-128Z', 'ver2', 0)
    a.fill('M-188,-262C-140,-272 -104,-306 -76,-352H12C40,-306 76,-272 124,-262L116,-248C60,-266 -124,-266 -180,-248Z', 'tile').fill('M12,-352C40,-306 76,-272 124,-262L116,-248C96,-254 72,-258 46,-261C40,-290 28,-322 4,-352Z', 'tile2', 0).fill('M-180,-248C-124,-266 60,-266 116,-248L112,-242C60,-259 -124,-259 -176,-242Z', 'plaster', .5)
    [a.line(f'M{-32+t*40:.0f},-350C{-32+t*70:.0f},-312 {-32+t*104:.0f},-284 {-32+t*138:.0f},{-263+4*abs(t)**3:.0f}', .5) for t in np.linspace(-.92, .92, 11)]; a.fill('M-88,-350H24V-364H-88Z', 'tile2').line('M-60,-364v14M-32,-364v14M-4,-364v14', .5)
    for g in (-1, 1): a.fill(taper([(-32 + g * 46, -360), (-32 + g * 60, -386), (-32 + g * 76, -402)], [9, 7, 3]), 'ver', .8)
    c = swag(a, -104, -246, 40, -246, 20, 10)
    for k in (8, 20, 31): x, v = c[k]; a.fill(f'M{x-6:.0f},{v+2:.0f}h11l3,11h-8l5,12h-9l4,13l-13,-17h7l-5,-9h7Z', 'white', .5)
    a.fill('M88,-116H152L144,-130H96Z', 'stone2').fill('M108,-130H132L130,-182H110Z', 'stone').fill('M122,-130H132L130,-182H122Z', 'stone2', 0).fill('M92,-182H148L142,-196H98Z', 'stone').fill('M98,-196V-236H142V-196Z', 'stone2').fill('M106,-200V-232H134V-200Z', 'dark', .7).fill('M80,-234C100,-240 110,-250 114,-264H126C130,-250 140,-240 160,-234L154,-226H86Z', 'stone').fill('M126,-264C130,-250 140,-240 160,-234L154,-226H134C132,-240 128,-254 120,-264Z', 'stone2', 0).ell(120, -270, 8, 9, 'stone', .8).ell(92, -233, 9, 4, 'leaf2', .5)
    a.add(Art().fill('M-9,0C-14,-10 -10,-18 -6,-20V-26H6V-20C10,-18 14,-10 9,0Z', 'cobalt', .7).line('M-9,-10q9,5 18,0', .5), -130, -128); a.fill('M66,-128C58,-138 62,-150 74,-150C84,-150 88,-138 80,-128Z', 'shl1', .7).line('M73,-129L67,-146M73,-129L74,-149M73,-129L81,-145', .5)
    return a
part('tide_shrine', tide_shrine())
part('tide_lamp', Art().ell(120, -216, 58, 52, see('halo', 'f6d68c', .22), 0).ell(120, -216, 36, 33, see('halo1', 'f8dc98', .34), 0).fill('M106,-200V-232H134V-200Z', 'glow_paper', .7).fill('M120,-229C126,-220 130,-214 126,-206C123,-202 117,-202 114,-206C110,-213 116,-220 120,-229Z', 'glow_core', 0).line('M120,-232V-200M106,-216H134', .5), motion=[squash(2.3, x=(.985, 1.012), y=(.985, 1.015))])
def tide_boat():
    a = Art().fill('M-4,-26V-138H4V-26Z', 'wood', .8).fill('M-46,-128H46V-134H-46Z', 'bark3', .7).fill('M-42,-126C-30,-104 -32,-74 -44,-44H36C46,-74 46,-104 42,-126Z', 'cream').fill('M22,-126H42C46,-104 46,-74 36,-44H18C28,-74 28,-100 22,-126Z', 'shl2', 0).ell(-2, -86, 16, 16, 'ver', .6).line('M-39,-106H45M-36,-66H42', .45).line('M-44,-44L-84,-26M36,-44L78,-28', .6)
    a.fill('M-114,-44C-96,-32 -70,-26 -40,-25H52C78,-27 96,-34 110,-50C112,-24 92,10 62,16H-58C-88,10 -108,-14 -114,-44Z', 'wood').fill('M-106,-20C-60,-6 60,-6 104,-22C96,-4 82,12 62,16H-58C-82,11 -98,-2 -106,-20Z', 'bark3', 0).fill('M-114,-44C-96,-32 -70,-26 -40,-25H52C78,-27 96,-34 110,-50L109,-39C94,-25 76,-18 52,-16H-40C-72,-17 -96,-22 -112,-34Z', 'ver', .7)
    a.line('M-104,-14C-60,0 60,0 100,-16', .5).fill('M70,-31C72,-42 88,-44 92,-36L90,-28C82,-26 76,-25 70,-27Z', 'gold', .6).ell(-84, -14, 5, 5, 'white', .6).ell(-83, -14, 2.2, 2.6, 'dark', 0)
    a.fill('M-78,-27L-72,-48H-52L-46,-26Z', 'glow_paper', .7).line('M-74,-41H-50M-76,-34H-48', .4).fill('M-74,-48H-50V-52H-74Z', 'dark', .4)
    return a.fill(taper([(x, 1.5 * math.sin(x / 15)) for x in np.linspace(-124, 122, 60)], 4 * (.4 + .6 * np.abs(np.sin(np.linspace(0, 9, 60))))), see('line_', 'e8f0d8', .9), 0)
part('tide_boat', tide_boat(), (0, 0), motion=[bob(.04, .05, 3.7, 7.9), sway(2.4, 4.3)])
def tide_post():
    a = Art().fill('M-40,6C-34,-22 34,-22 40,6Z', 'stone2').fill('M-17,0V-812H17V0Z', 'shl1').fill('M7,0V-812H17V0Z', 'shl2', 0)
    for k in range(6):                                                                                                 # one red field for each tile, and as many dots as it is high
        y = -70 - k * 134; a.fill(f'M-17,{y}V{y-62}H17V{y}Z', 'ver', .6).fill(f'M7,{y}V{y-62}H17V{y}Z', 'ver2', 0)
        for i in range(k + 1): a.ell(-6 + 12 * (i % 2) - (0 if k else -6), y - 11 - 19 * (i // 2), 4, 4, 'cream', 0)
        if k < 5: a.line(f'M-17,{y-82}h12M-17,{y-98}h18M-17,{y-114}h12', .8)
    a.fill('M-24,-800H24V-812H-24Z', 'bark3', .8).fill('M-30,-812C-18,-820 -8,-832 0,-846C8,-832 18,-820 30,-812Z', 'tile', .9).fill('M0,-846C8,-832 18,-820 30,-812H10C10,-824 6,-836 0,-846Z', 'tile2', 0)
    r = random.Random(4); a.fill(taper([(-18, -262), (0, -256), (18, -262)], [9, 10, 9]), 'twine', .7).fill(taper([(-18, -251), (0, -245), (18, -251)], [9, 10, 9]), 'twine', .7).line('M-10,-265l6,10M0,-262l6,10M10,-265l5,9M-10,-254l6,10M0,-251l6,10', .4); a.stroke('M17,-250C28,-240 28,-226 25,-214', 'twine2', 3.4); float_(a, 25, -194, 16); barnacles(a, 9, 0, -50, 13, 40, 9); barnacles(a, 12, 0, -150, 12, 30, 4); weed(a, -8, -64, 44, 3); weed(a, 10, -30, 28, 6)
    return a
part('tide_post', tide_post())
def tide_net():
    a = Art(); W, H = 158, 168; low = lambda t: H * (1 - abs(t) ** 2.2) + 26; P = lambda t, v: (W * t * (1 - .22 * v * (1 - abs(t))), v * low(t))
    for k in range(-13, 14):                                                                                           # two sets of slanting threads make the diamonds
        for g in (-1, 1): c = [P(k / 9 + g * v * .62, v) for v in np.linspace(0, 1, 26) if abs(k / 9 + g * v * .62) <= 1]; len(c) > 2 and a.stroke(path(np.array(c)), 'twine2', 2.4)
    c = [P(t, 1) for t in np.linspace(-1, 1, 50)]; a.fill(taper(c, [6] * 50), 'twine', .7); swag(a, -W, 0, W, 0, 5, 9)
    for t in (-1, -.34, .34, 1): a.stroke(f'M{W*t:.0f},2V-14', 'twine', 4)
    for t, v, R, q in ((-.62, .93, 20, 'buoy'), (-.16, .95, 26, 'buoyb'), (.33, .94, 21, 'buoya'), (.74, .90, 16, 'buoy'), (.10, .58, 13, 'buoya')): x, y = P(t, v); float_(a, x, y, R, q)
    star = [(-60 + (15 if i % 2 == 0 else 6.5) * math.cos(i * math.pi / 5 + .3), 70 + (15 if i % 2 == 0 else 6.5) * math.sin(i * math.pi / 5 + .3)) for i in range(10)]; return a.poly(star, 'orange', .8)
part('tide_net', tide_net(), (0, 0), motion=[bend(.03, 5.3, 1.6), sway(1.1, 6.1)], gust=True)
def door_tide():
    """An arch of stones worn round by the sea, with steps that go down to the water."""
    a = Art().fill('M-92,8V-130C-92,-236 92,-236 92,-130V8Z', 'dark', .6).fill('M-84,0V-126C-84,-216 84,-216 84,-126V0Z', 'far1', 0).fill('M-84,0V-92C-40,-100 40,-84 84,-94V0Z', see('seafar', '4c8c98', 1), 0); a.ell(18, -132, 21, 21, 'cream', 0)
    for y, x, L in ((-80, -50, 52), (-74, 22, 44), (-66, -20, 66), (-58, 40, 34), (-88, 2, 32)): a.fill(taper([(x, y), (x + L * .5, y + 2), (x + L, y)], [1, 3.6, 1]), 'cream', 0)
    steps(a, 84, ('shl', 'shl2', 'shl3', 'wet')); r = random.Random(12)
    S = [(g * 104, -20 - 41 * k, 25 + r.uniform(-2, 4), 22) for g in (-1, 1) for k in range(3)]
    S += [(104 * math.cos(t), -136 - 92 * math.sin(t), 24 + r.uniform(-2, 3), 21) for t in np.linspace(.12, math.pi - .12, 8)]
    for i, (x, y, w, h) in enumerate(S):
        t = 0 if y > -136 else math.atan2(-(y + 136) / 92, x / 104) - (0 if x > 0 else math.pi); q = blob(300 + i, w, h, .07, 30); ca, sa = math.cos(-t), math.sin(-t); q = np.stack([q[:, 0] * ca - q[:, 1] * sa, q[:, 0] * sa + q[:, 1] * ca], 1); c = ('shl', 'shl2', 'shl', 'shl3')[(i * 3) % 4]
        a.poly(q + [x, y], c, .9).poly(q * .66 + [x - w * .16, y - h * .22], 'shl1' if c == 'shl' else 'shl', 0).line(f'M{x-w*.4:.0f},{y+h*.35:.0f}q{w*.3:.0f},{h*.25:.0f} {w*.7:.0f},{h*.05:.0f}', .4)
    barnacles(a, 21, -104, -26, 16, 18, 5); barnacles(a, 22, 106, -40, 14, 26, 6); weed(a, 104, -88, 40, 2); weed(a, -108, -60, 34, 7)
    c = swag(a, -98, -176, 98, -176, 34, 8)
    for k, R, q in ((7, 12, 'buoya'), (15, 15, 'buoy'), (24, 16, 'buoyb'), (32, 12, 'buoy')): x, y = c[k]; float_(a, x, y + R + 3, R, q)
    star = [(-6 + (14 if i % 2 == 0 else 6) * math.cos(i * math.pi / 5 - 1.57), -232 + (14 if i % 2 == 0 else 6) * math.sin(i * math.pi / 5 - 1.57)) for i in range(10)]; return a.poly(star, 'orange', .8)
part('door_tide', door_tide(), motion=())
if __name__ == '__main__': export(sys.argv[1] + '/SideStories', sys.argv[2:])
