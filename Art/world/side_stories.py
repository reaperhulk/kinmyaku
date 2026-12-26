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
The herb gardener's walled garden
  garden_mirror        a round bronze mirror that leans like a "\\", its bright face up and to the right. Its pivot is its middle.
  garden_stand         the yoke that carries it. The mirror's middle belongs half a tile above the pivot.
  garden_grate         a carved lattice that fills one tile. Light falls through the holes. Its pivot is its middle.
  garden_pot, garden_bed, garden_tree       dry and bare. Those with _bloom at the end take their place. A pot hangs from its pivot.
  garden_roots         two tiles of old slabs, held shut by roots. The pivot is the middle.
The bell hall below the pagoda
  song_bell            a temple bell of bronze, mended with gold. It hangs from its pivot, and one drawing does for all five sizes.
  song_bell_lit        the light in that bell while it sounds, on the same pivot. song_ring is the ring that spreads from it.
  song_chain           one tile of the chain that it hangs from
  song_painting_1..3   paintings on plaster like those of the old stair, 2.9 tiles wide and 2 high: the rule, the five friends, and the gold
  song_stone           a round stone with a spiral cut into it, like an ear. song_stone_lit is only the light in the spiral, on the same pivot.
Behind the last door
  finn_way             that door in the hall of the great bowl, open, with warm light in it. Its frame is mended with gold.
  finn_door_1..3       a door of one, two or three tiles' height that rolls up. It hangs from its pivot.
  finn_drawing         a big one, a small one and a cat, drawn low on the wall with chalk
  finn_pebble          a pebble on a folded cloth
The windy peak
  peak_far, peak_ridges, peak_hills, peak_sea       strips of mountains and clouds that repeat every 14 tiles, from far to near. They stand on their pivot.
  peak_cloud           a long cloud with round ends, as in old prints
  peak_sun, peak_geese
  peak_kite_1..5       a carp, a diamond, a crane, a cat's face and a fan, each with its tail. The string is tied to the pivot.
  peak_pine            a tree bent by the wind, 3 tiles tall. peak_snag is the short one with bare twigs that a kite hangs in.
  peak_vane, peak_arrow       the post, and what turns on top of it, 1.42 tiles above the ground, pointing right
  peak_streak          a line of wind, one and a quarter tiles long. peak_petal flies along with it.
  peak_board_1..3      small painted boards to read, from the summit down
  peak_string          one tile of kite string, upwards from the pivot
In the street
  door_spring, door_kiln, door_tide, door_garden
"""
from parts import *
from backdrops import Strip, L as WIDE
from cedar_roots import blob, path
import places as fresco
PARTS.clear(); PLACES.clear()
PAL.update(dict(bz='#7c8a5c', bz1='#b4b47c', bz2='#4a5c4c', stw='#5c6488', stw2='#454c74', fur='#b9aa8c', fur1='#dccfae', fur2='#8a7c70', face='#c8705c', face1='#e09a80', face2='#984c48', towel='#ecdfbc', towel2='#3a6488', tub='#c4935a', tub1='#dcb47c', tub2='#8e6242', bamboo='#b8a860', bamboo1='#d8c888', bamboo2='#86803f',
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
    a = Art(); W, H = 158, 168; low = lambda t: (H + 24) * (1 - abs(t) ** 2.2) + 2; P = lambda t, v: (W * t * (1 - .22 * v * (1 - abs(t))), v * low(t))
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
# ---- the walled garden
PAL.update(dict(brz='#b9823f', brz1='#e4b765', brz2='#7a5232', shine='#f3dfa4', shine1='#fff6d4', gst='#d9a583', gst1='#f0cba4', gst2='#a9705f', gst3='#7c5156', loam='#6b4a48', loam1='#8c6656', seed='#d9b47c', leaf='#5f8a5c', leaf1='#93b272', leaf2='#345f52', ros='#cf5c62', ros1='#eb988c', ros2='#93384e', rosy='#f0b8a4', tl1='#2f6f86', tl2='#4c9c9c',
                almond='#efc0bc', almond1='#fbe9dc', almond2='#d68f9c', almond3='#a8637e', trunk='#85655a', trunk1='#a98670', trunk2='#58434c', cedarw='#96633f', cedarw1='#bb8450', cedarw2='#693f34', lav='#7a6aa8', lav1='#a796c8'))
def leaf_(a, x, y, L, turn, c='leaf', w=.5):
    """One leaf that points along `turn`, in degrees, 0 to the right and 90 down."""
    t = math.radians(turn); u, v = math.cos(t), math.sin(t); p = lambda f, g: f'{x+u*L*f-v*L*g:.1f},{y+v*L*f+u*L*g:.1f}'
    return a.fill(f'M{p(0,0)}C{p(.25,.34)} {p(.7,.3)} {p(1,0)}C{p(.7,-.3)} {p(.25,-.34)} {p(0,0)}Z', c, w).line(f'M{p(.12,0)}L{p(.78,0)}', .35)
def rose_(a, x, y, R, c=('ros', 'ros1', 'ros2'), seed=1):
    a.poly(blob(700 + seed, R, R * .92, .09, 14) + [x, y], c[0], .8).fill(f'M{x-R*.8:.1f},{y+R*.1:.1f}C{x-R*.6:.1f},{y+R*.8:.1f} {x+R*.6:.1f},{y+R*.9:.1f} {x+R*.84:.1f},{y:.1f}C{x+R*.4:.1f},{y+R*.5:.1f} {x-R*.3:.1f},{y+R*.55:.1f} {x-R*.8:.1f},{y+R*.1:.1f}Z', c[2], 0)
    a.ell(x - R * .1, y - R * .22, R * .5, R * .42, c[1], 0)
    return a.line(f'M{x-R*.5:.1f},{y-R*.15:.1f}C{x-R*.4:.1f},{y-R*.75:.1f} {x+R*.45:.1f},{y-R*.7:.1f} {x+R*.4:.1f},{y-R*.1:.1f}C{x+R*.3:.1f},{y+R*.3:.1f} {x-R*.25:.1f},{y+R*.2:.1f} {x-R*.18:.1f},{y-R*.18:.1f}C{x-R*.1:.1f},{y-R*.4:.1f} {x+R*.15:.1f},{y-R*.35:.1f} {x+R*.12:.1f},{y-R*.12:.1f}', .5)
def garden_mirror():
    b = Art().ell(0, 7, 68, 25, 'brz2', 1).ell(0, 0, 68, 25, 'brz', 1).ell(0, -1, 58, 18.5, 'shine', .6).fill('M-52,-6C-40,-16 -14,-19 10,-18L-16,16C-36,14 -52,7 -56,1Z', 'shine1', 0).fill('M22,-18L30,-16L6,17H-4Z', 'shine1', 0)
    for k in range(9): t = math.pi * (k + .5) / 9; b.line(f'M{63*math.cos(t):.1f},{4+22*math.sin(t):.1f}v6', .5)
    return Art().add(b, 0, 0, 1, False, 45)
def garden_stand():
    a = Art().fill('M-46,0C-46,-12 -30,-15 -14,-18H14C30,-15 46,-12 46,0Z', 'brz2').fill('M-46,0C-46,-12 -30,-15 -14,-18H-2C-14,-12 -20,-8 -22,0Z', 'brz', 0).fill('M-9,-17V-26H9V-17Z', 'brz')
    arc = [(56 * math.cos(t), -74 + 50 * math.sin(t)) for t in np.linspace(-.15, math.pi + .15, 50)]; a.fill(taper(arc, 7 + 5 * np.sin(np.linspace(0, math.pi, 50))), 'brz').fill(taper([(x + 1, y - 2) for x, y in arc[26:46]], [2.6] * 20), 'brz1', 0)
    for g in (-1, 1): a.fill(f'M{g*56-5},-80L{g*56-4},-112H{g*56+4}L{g*56+5},-80Z', 'brz', .8).ell(g * 56, -120, 8, 8, 'brz1', .8).fill(f'M{g*56-3},-127L{g*56},-139L{g*56+3},-127Z', 'brz', .6)
    return a.ell(0, -24, 7, 7, 'tl2', .7)
def garden_grate():
    """An eight-pointed star in a square, all in strips of stone."""
    a = Art(); q = 70.2; star = lambda R, o=0: 'M' + 'L'.join(f'{R*math.cos(i*math.pi/2+o):.1f},{R*math.sin(i*math.pi/2+o):.1f}' for i in range(4)) + 'Z'
    ribs = [star(56), star(56, math.pi / 4), 'M-60,-60L-39,-39M60,-60L39,-39M-60,60L-39,39M60,60L39,39M-62,-24L-39,-16M-62,24L-39,16M62,-24L39,-16M62,24L39,16M-24,-62L-16,-39M24,-62L16,-39M-24,62L-16,39M24,62L16,39', star(20), star(20, math.pi / 4)]
    for d in ribs: a.stroke(d, 'dark', 15)
    for d in ribs: a.stroke(d, 'gst', 9.5)
    for d in ribs: a.stroke(d, 'gst1', 2.4)
    for d, c in ((f'M{-q},{-q}H{q}L{q-14},{-q+14}H{-q+14}Z', 'gst1'), (f'M{-q},{-q}L{-q+14},{-q+14}V{q-14}L{-q},{q}Z', 'gst'), (f'M{q},{-q}V{q}L{q-14},{q-14}V{-q+14}Z', 'gst2'), (f'M{-q},{q}L{-q+14},{q-14}H{q-14}L{q},{q}Z', 'gst2')): a.fill(d, c, .8)
    return a.line('M-40,-70l5,9l-4,5M70,30l-9,4', .5)
def soil_(a, w, y, h): return a.fill(f'M{-w},{y}C{-w*.6:.0f},{y-h} {-w*.2:.0f},{y-h*.7:.0f} 0,{y-h}C{w*.3:.0f},{y-h*1.1:.0f} {w*.7:.0f},{y-h*.8:.0f} {w},{y}Z', 'loam', .8)
def almond_seed(a, x, y, s, turn=0): return a.add(Art().fill('M-13,0C-9,-10 4,-10 14,0C4,10 -9,10 -13,0Z', 'seed', .8).line('M-8,-2q9,-4 17,1M-7,3q8,1 13,0', .4), x, y, s, False, turn)
def garden_pot(bloom):
    a = Art()
    for x in (-72, 72): a.stroke(f'M0,4L{x},84', 'dark', 5.5).stroke(f'M0,4L{x},84', 'brz1', 2)
    a.ell(0, 6, 7, 7, 'brz', .8); r = random.Random(3)
    if bloom:
        for k in range(26): t = r.uniform(182, 358); L = r.uniform(26, 42); leaf_(a, r.uniform(-52, 52), 88, L, t, ('leaf2', 'leaf', 'leaf1')[k % 3])
        for x, y, R, k in ((-38, 58, 15, 1), (4, 46, 18, 2), (42, 60, 14, 3)): rose_(a, x, y, R, seed=k)
    else: soil_(a, 66, 86, 13); almond_seed(a, 4, 71, 1, -14); a.stroke('M-34,78C-36,62 -46,58 -44,46M-38,62L-28,52M36,78C38,66 48,64 46,54', 'dark', 3.4)
    a.fill('M-78,86H78C76,122 44,150 0,152C-44,150 -76,122 -78,86Z', 'gst').fill('M34,86H78C76,122 44,150 0,152C28,136 38,112 34,86Z', 'gst2', 0).fill('M-84,80H84V94H-84Z', 'gst1', .9)
    for x in range(-58, 60, 23): h = 118 - abs(x) * .13; a.fill(f'M{x},{h-13:.0f}l9,12l-9,12l-9,-12Z', 'tl1' if x % 2 else 'tl2', .6)
    a.fill('M-10,151H10L0,165Z', 'brz', .7)
    if bloom:
        for x, L, g in ((-70, 78, -1), (-44, 48, 1), (30, 56, -1), (68, 84, 1)):
            c = curve((x * .9, 84), (x, 84 + L * .3), (x + g * 9, 84 + L * .7), (x + g * 2, 84 + L)); a.fill(taper(c, [3.4] * len(c)), 'leaf2', .4)
            for i in range(1, 6): u, v = c[int(len(c) * i / 6.2)]; leaf_(a, u, v, 17, 30 if i % 2 else 150, 'leaf1' if i % 3 else 'leaf')
            rose_(a, *c[-1], 11, seed=int(L)); rose_(a, *c[int(len(c) * .42)], 8.5, ('rosy', 'almond1', 'ros1'), seed=int(L) + 1)
    return a
def garden_bed(bloom):
    a = Art(); r = random.Random(8)
    if bloom:
        for i, x in enumerate(np.linspace(-112, 112, 9)):
            H = 62 + 44 * abs(math.sin(i * 1.9 + .6)); c = curve((x, -46), (x + r.uniform(-8, 8), -46 - H * .4), (x + r.uniform(-12, 12), -46 - H * .7), (x + r.uniform(-10, 10), -46 - H)); a.fill(taper(c, np.linspace(5, 3, len(c))), 'leaf2', .5)
            for k in range(1, 6): u, v = c[int(len(c) * k / 6)]; leaf_(a, u, v, r.uniform(20, 28), -35 if k % 2 else -145, ('leaf', 'leaf1', 'leaf2')[(i + k) % 3])
            if i % 3 == 1: [a.ell(c[-1][0] + q * 5, c[-1][1] + abs(q) * 7 - 6 + 5 * (q % 2), 4.6, 5.6, 'lav' if q % 2 else 'lav1', .5) for q in (-2, 2, -1, 1, 0)]
            else: rose_(a, *c[-1], 15 if i % 2 else 18, seed=20 + i) if i % 3 else rose_(a, *c[-1], 16, ('rosy', 'almond1', 'ros1'), seed=20 + i)
        for k in range(34): leaf_(a, r.uniform(-118, 118), -44, r.uniform(20, 34), r.uniform(200, 340), ('leaf2', 'leaf', 'leaf1')[k % 3])
    else:
        soil_(a, 122, -44, 15); [almond_seed(a, x, y, .95, t) for x, y, t in ((-62, -60, 12), (8, -62, -20), (70, -60, 30))]
        a.stroke('M-96,-54C-98,-72 -108,-76 -106,-92M-100,-72L-90,-84M38,-58C40,-74 32,-82 36,-98M36,-78L48,-88M100,-54C102,-68 110,-72 108,-82', 'dark', 3.6)
    a.fill('M-136,0L-130,-46H130L136,0Z', 'gst').fill('M92,-46H130L136,0H100Z', 'gst2', 0).fill('M-140,-52H140V-38H-140Z', 'gst1')
    for k, x in enumerate(range(-108, 110, 24)): a.fill(f'M{x},-33l10,13l-10,13l-10,-13Z', ('tl1', 'tl2', 'brz1')[k % 3], .6)
    if bloom:
        for x, L in ((-124, 34), (-30, 26), (52, 30), (118, 36)):
            for i in range(4): leaf_(a, x + (4 if i % 2 else -4), -50 + L * i / 4, 17, 40 if i % 2 else 140, 'leaf1' if i % 2 else 'leaf')
            rose_(a, x, -48 + L, 9, seed=L)
    else: a.line('M-90,-38l6,14l-5,10M44,-52l-4,12l7,8', .6)
    return a
def branches():
    """The same tree each time: its limbs from the ground up as lines with widths, and where the twigs end."""
    r = random.Random(27); limbs, tips = [], []
    def grow(x, y, turn, L, w, deep):
        t0, t1 = math.radians(turn), math.radians(turn + r.uniform(-26, 26)); mid = (x + L * .5 * math.cos(t0), y + L * .5 * math.sin(t0)); end = (mid[0] + L * .5 * math.cos(t1), mid[1] + L * .5 * math.sin(t1))
        c = curve((x, y), (x + L * .3 * math.cos(t0), y + L * .3 * math.sin(t0)), mid, end); limbs.append((c, np.linspace(w, w * .62, len(c)), deep))
        if deep == 0: tips.append(end); return
        if deep <= 2: tips.append(c[len(c) // 2])
        spread = (26, 28, 32, 34)[deep]; [grow(*end, turn + g * spread * r.uniform(.7, 1.2), L * r.uniform(.68, .86), w * .6, deep - 1) for g in (-1, 1)]
        if deep in (1, 2): q = c[int(len(c) * .55)]; grow(*q, turn + r.choice((-1, 1)) * 50, L * .55, w * .4, 0)
    grow(-6, -150, -140, 175, 44, 3); grow(16, -160, -44, 180, 42, 3); grow(6, -175, -88, 150, 38, 3)
    return limbs, tips
def garden_tree(bloom):
    a = Art(); limbs, tips = branches(); r = random.Random(5); far = [(x, y) for i, (x, y) in enumerate(tips) if i % 2]; near = [(x, y) for i, (x, y) in enumerate(tips) if i % 2 == 0]
    def tuft(x, y, k, s=1):
        """A cluster of blossoms: round puffs of many sizes, as x, y and radius."""
        q = random.Random(800 + k); return [(x + 40 * s * math.cos(t) * (d := q.uniform(.55, 1)), y + 27 * s * math.sin(t) * d, q.uniform(12, 19) * s) for t in np.linspace(0, 6.283, 11)[:-1]] + [(x, y, 25 * s)]
    puff = lambda L, c, w=0, grow=1, dx=0, dy=0: [a.ell(x + dx, y + dy, q * grow, q * grow, c, w) for x, y, q in L]
    if bloom:
        for k, q in enumerate(far): puff(tuft(*q, k, 1.25), 'almond2', 1)
        for k, q in enumerate(far): puff(tuft(*q, k, 1.25), 'almond2')
    trunk = 'M-84,4C-56,-6 -46,-34 -44,-66C-42,-98 -50,-122 -48,-166C-36,-190 -16,-176 4,-206C22,-180 44,-196 56,-176C50,-146 38,-124 40,-92C42,-52 56,-12 92,4C64,2 48,-6 32,-2C12,3 -6,-6 -24,0C-44,5 -62,2 -84,4Z'
    for c, w, d in limbs: a.fill(taper(c, w), 'trunk', 1 if d else .7).ell(*c[-1], w[-1] / 2, w[-1] / 2, 'trunk', 1 if d else .7)
    for c, w, d in limbs: a.fill(taper(c, np.maximum(w - 1.5, 1)), 'trunk', 0).ell(*c[-1], w[-1] / 2 - .7, w[-1] / 2 - .7, 'trunk', 0) if d else a.ell(*c[1], w[1] / 2, w[1] / 2, 'trunk', 0)
    for c, w, d in limbs:
        if d > 1: a.fill(taper([(x - q * .12, y - q * .22) for (x, y), q in zip(c[3:-3], w[3:-3])], w[3:-3] * .22), 'trunk1', 0)
    a.fill(trunk, 'trunk', 1)
    for c, w, d in limbs:                                                                                              # the three great limbs run into the trunk without a line between them
        if d == 3: n = len(c) // 2; a.fill(taper(c[:n], w[:n] - 2), 'trunk', 0)
    a.fill('M92,4C56,-12 42,-52 40,-92C39,-116 46,-134 52,-156C34,-146 16,-120 16,-86C16,-50 20,-20 32,-2C48,-6 64,2 92,4Z', 'trunk2', 0)
    a.fill('M-44,-66C-42,-98 -48,-118 -47,-146C-36,-136 -26,-108 -28,-78C-30,-46 -40,-20 -60,-4C-50,-20 -45,-44 -44,-66Z', 'trunk1', 0).line('M-14,-14C-4,-50 -20,-84 -10,-120C-6,-138 -14,-150 -24,-160M6,-60C10,-90 -2,-110 12,-146M-28,-22C-22,-40 -22,-54 -24,-66M46,-20C40,-34 36,-46 34,-60', .7)
    a.fill('M-14,-92C-20,-106 -12,-120 -2,-118C8,-114 6,-96 -2,-88C-6,-86 -12,-88 -14,-92Z', 'dark', .5).line('M-19,-86C-28,-108 -12,-130 2,-126', .6)
    if not bloom:
        for x, y in tips: a.ell(x, y, 3.8, 4.4, 'almond3', .5)
        return a.fill('M-90,2C-50,-7 50,-7 98,2L88,7H-80Z', 'loam1', .6)
    order = sorted(range(len(near)), key=lambda i: near[i][1])
    for k in order:
        x, y = near[k]; L = tuft(x, y, k + 40, 1.2); puff(L, 'almond', .9); puff(L, 'almond'); puff([p for p in L if p[1] < y + 12], 'almond1', 0, .7, -3, -5)
        for i in range(5): u, v = x + r.uniform(-38, 38), y + r.uniform(2, 24); a.ell(u, v, 4, 3.4, 'almond2', 0)
    for k, (x, y) in enumerate(near + far):
        for _ in range(2 - k % 2): u, v, R = x + r.uniform(-34, 34), y + r.uniform(-22, 20), r.uniform(8, 12); petals = [(u + R * .62 * math.cos(i * 1.2566 + k), v + R * .62 * math.sin(i * 1.2566 + k)) for i in range(5)]; [a.ell(p, q, R * .5, R * .5, 'almond1', .5) for p, q in petals]; a.ell(u, v, R * .3, R * .3, 'almond3', 0)
    a.fill('M-90,2C-50,-7 50,-7 98,2L88,7H-80Z', 'leaf', .6)
    for k in range(16): a.ell(r.uniform(-150, 150), r.uniform(-1, 4), 5.5, 2.6, 'almond1' if k % 2 else 'almond', .4)
    return a
def garden_roots():
    a = Art(); r = random.Random(2)
    for x, w, c in ((-140, 92, 'gst'), (-48, 100, 'gst1'), (52, 88, 'gst')): a.fill(f'M{x+2},{-70+r.uniform(0,4):.0f}L{x+w-2},{-70+r.uniform(0,4):.0f}V{70-r.uniform(0,4):.0f}L{x+2},{70-r.uniform(0,4):.0f}Z', c).fill(f'M{x+w-14},-66H{x+w-3}V66H{x+3}V54H{x+w-14}Z', 'gst2', 0)
    a.line('M-118,-66l10,24l-8,20M-10,68l-8,-26l12,-16M96,-66l-6,26l12,12', .7)
    for p, w in ((((-142, -40), (-80, -62), (-30, 20), (30, -10)), 17), (((30, -10), (70, -30), (96, 30), (142, 22)), 14), (((-142, 48), (-90, 20), (-60, 62), (0, 30)), 13), (((0, 30), (50, 4), (80, -60), (142, -44)), 15), (((-30, -72), (-50, -30), (10, 10), (-14, 72)), 12), (((64, -72), (40, -20), (70, 20), (44, 72)), 10)):
        c = np.array(curve(*p)); n = len(c); c[:, 1] += 3 * np.sin(np.linspace(0, 14, n)); q = w * (.85 + .15 * np.sin(np.linspace(0, 11, n))); a.fill(taper(c, q), 'trunk').fill(taper(c[2:-2] - [0, w * .2], q[2:-2] * .28), 'trunk1', 0)
    a.poly(blob(77, 20, 17, .1, 16) + [30, -8], 'trunk').line('M20,-10q9,-10 20,0q-4,10 -13,5', .6); [leaf_(a, x, y, 17, t, c) for x, y, t, c in ((-92, -46, -60, 'leaf'), (-86, -44, 20, 'leaf1'), (104, 12, -80, 'leaf1'), (-18, 52, 200, 'leaf'))]
    return a
def door_garden():
    a = Art(); r = random.Random(14); steps_ = [(-128, -186), (128, -186)]
    a.fill('M-128,6V-196H128V6Z', 'gst').fill('M96,6V-196H128V6Z', 'gst2', 0)
    for k in range(7):
        y = -170 + k * 25; a.line(f'M-128,{y}h{r.uniform(18,34):.0f}M128,{y}h{-r.uniform(18,34):.0f}', .5)
        for g in (-1, 1): a.line(f'M{g*(104 if k % 2 else 114)},{y}v25', .5)
    for k, x in enumerate(range(-134, 132, 27)): a.fill(f'M{x},-196V-212C{x+2},-224 {x+24},-224 {x+26},-212V-196Z', ('ros', 'gst2')[k % 2], .8).fill(f'M{x+5},-200V-211C{x+6},-217 {x+13},-218 {x+15},-216C{x+10},-212 {x+10},-206 {x+10},-200Z', ('ros1', 'gst')[k % 2], 0)
    a.fill('M-136,-190H136V-200H-136Z', 'gst1', .9).fill('M-88,6V-104C-88,-150 -40,-168 0,-184C40,-168 88,-150 88,-104V6Z', 'gst1').fill('M-74,6V-102C-74,-138 -34,-152 0,-166C34,-152 74,-138 74,-102V6Z', 'tl1', .8)
    for t in np.linspace(0, 1, 9): x = 74 * (2 * t - 1); y = -112 - 58 * (1 - abs(2 * t - 1) ** 1.5); a.fill(f'M{x:.0f},{y-1:.0f}l5,7l-5,7l-5,-7Z', 'brz1', .4)
    a.fill('M-62,4V-98C-62,-126 -28,-138 0,-150C28,-138 62,-126 62,-98V4Z', 'cedarw').fill('M36,4V-134C52,-126 62,-116 62,-98V4Z', 'cedarw2', 0); [a.line(f'M{x},4V{-146+abs(x)*.5:.0f}', .6 if x else 1.1) for x in (-42, -21, 0, 21, 42)]
    for y in (-96, -28): a.fill(f'M-62,{y}H62V{y+9}H-62Z', 'brz2', .6); [a.ell(x, y + 4.5, 2.6, 2.6, 'brz1', 0) for x in range(-52, 60, 13)]
    [a.ell(g * 11, -58, 7, 7, 'brz1', .7).ell(g * 11, -57, 3.4, 3.4, 'cedarw2', .3) for g in (-1, 1)]; a.fill('M-92,8V-4H92V8Z', 'gst3')
    for x0, y0, n, g in ((-122, -204, 10, 1), (124, -202, 7, -1)):                                                       # roses climb over the wall from the inside
        for i in range(n * 3): u, v = x0 + g * r.uniform(-14, 9 * n), y0 + r.uniform(-22, 16) + (r.uniform(0, 8 * n) if i % 3 == 0 else 0); u = u if v < y0 + 18 else x0 + r.uniform(-12, 14); leaf_(a, u, v, r.uniform(17, 25), r.uniform(20, 160), ('leaf', 'leaf1', 'leaf2')[i % 3])
        for i in range(n // 2 + 1): rose_(a, x0 + g * i * 17 + r.uniform(-5, 5), y0 - 8 + r.uniform(-9, 14), 11 + i % 2 * 3, seed=50 + i + n)
        rose_(a, x0, y0 + 5 * n, 10, ('rosy', 'almond1', 'ros1'), seed=n)
    return a
part('garden_mirror', garden_mirror(), (0, 0)); part('garden_stand', garden_stand()); part('garden_grate', garden_grate(), (0, 0)); part('garden_roots', garden_roots(), (0, 0)); part('door_garden', door_garden(), motion=())
for k, bloom in enumerate(('', '_bloom')):
    part('garden_pot' + bloom, garden_pot(k), (0, 0), motion=[sway(1.4 + .5 * k, 5.1)], gust=True); part('garden_bed' + bloom, garden_bed(k)); part('garden_tree' + bloom, garden_tree(k))
# ---- the bell hall
def song_bell():
    a = Art().stroke('M-13,2C-13,-22 13,-22 13,2', 'brass2', 9).fill('M-20,6C-20,-6 20,-6 20,6L26,16H-26Z', 'bz2', .8)
    a.fill('M-58,150C-52,120 -52,74 -48,48C-44,24 -26,12 0,12C26,12 44,24 48,48C52,74 52,120 58,150C30,160 -30,160 -58,150Z', 'bz')
    a.fill('M22,14C40,20 46,32 48,48C52,74 52,120 58,150C48,154 38,156 28,157C36,110 34,50 22,14Z', 'bz2', 0).fill('M-40,46C-36,30 -26,22 -14,20C-26,34 -30,60 -32,96C-34,90 -42,70 -40,46Z', 'bz1', 0)
    a.fill('M-54,128C-20,138 20,138 54,128L56,139C20,149 -20,149 -56,139Z', 'bz1', .7).line('M-49,58C-20,66 20,66 49,58M-50,68C-20,76 20,76 50,68M-52,116C-20,125 20,125 52,116', .5)
    for x in (-30, -18, -6, 6, 18, 30): [a.ell(x * (1 - .02 * j), 32 + j * 12 - abs(x) * .06, 2.9, 2.9, 'bz1', .3) for j in range(2)]
    a.ell(0, 97, 13, 13, 'bz1', .7).ell(0, 97, 6, 6, 'bz2', 0); return a.stroke('M40,40L28,62L38,78L26,98L31,112', 'gold', 4).stroke('M28,62L12,70', 'gold', 3)
def song_chain():
    a = Art(); [a.ell(0, 11.7 + 23.4 * k, 7 if k % 2 else 4, 13, 'bz2', .9).ell(0, 11.7 + 23.4 * k, 3 if k % 2 else .6, 8, 'dark', 0) for k in range(6)]; return a
SPIRAL = 'M' + 'L'.join(f'{(5 + 5.4 * t) * math.cos(t):.1f},{-62 + (5 + 5.4 * t) * math.sin(t) * .96:.1f}' for t in np.linspace(0, 6.9, 60))
def song_stone(lit):
    if lit: return Art().ell(0, -62, 58, 56, see('halo3', 'f6d68c', .16), 0).stroke(SPIRAL, 'glow_core', 9)
    a = Art().poly(blob(601, 62, 60, .06, 40) + [0, -58], 'stone', 1.).poly(blob(602, 46, 40, .07, 36) + [-8, -68], 'ice1' if 'ice1' in PAL else 'cream2', 0).fill('M-74,10C-60,-12 -30,-10 0,-12C30,-10 62,-12 76,10Z', 'stone2', .9)
    return a.stroke(SPIRAL, 'stone2', 11).stroke('M34,-104L22,-92L30,-78', 'gold', 4)
def song_bell_lit():
    a = Art(); [a.ell(0, 84, q, q, see(f'halo_bell{q}', 'f6d68c', .13), 0) for q in (128, 104, 82)]
    a.fill('M-54,146C-48,118 -48,74 -44,50C-40,28 -24,16 0,16C24,16 40,28 44,50C48,74 48,118 54,146C28,155 -28,155 -54,146Z', 'glow_gold', 0).fill('M-42,142C-38,114 -36,76 -32,54C-28,36 -16,26 0,26C16,26 28,36 32,54C36,76 38,114 42,142C22,148 -22,148 -42,142Z', 'glow_paper', 0)
    return a.ell(0, 97, 13, 13, 'glow_gold', 0).stroke('M-49,58C-20,66 20,66 49,58M-52,120C-20,129 20,129 52,120', 'glow_gold', 4)
part('song_bell_lit', song_bell_lit(), (0, 0), motion=()); part('song_ring', Art().stroke('M-70,0a70,70 0 1,0 140,0a70,70 0 1,0 -140,0', 'glow_paper', 5), (0, 0), motion=())
part('song_bell', song_bell(), (0, 0), motion=()); part('song_chain', song_chain(), (0, 0), motion=()); part('song_stone', song_stone(False)); part('song_stone_lit', song_stone(True))
def painted_bell(a, x, y, s, rot=0, c='pig4', gold=False):
    """A bell as they painted it, hanging from its loop at x, y."""
    b = Art().stroke('M-9,4C-9,-14 9,-14 9,4', 'pig31', 6).fill('M-42,104C-38,84 -38,52 -34,34C-30,16 -16,8 0,8C16,8 30,16 34,34C38,52 38,84 42,104C20,111 -20,111 -42,104Z', c, .8).fill('M16,10C28,14 32,24 34,34C38,52 38,84 42,104C34,107 28,108 20,108.6C27,76 26,34 16,10Z', fresco.DEEP[c], 0)
    b.fill('M-39,86C-14,93 14,93 39,86L40.6,95C14,102 -14,102 -40.6,95Z', 'leafgold', .5).line('M-34,38C-14,44 14,44 34,38M-35,46C-14,52 14,52 35,46', .5).ell(0, 70, 9, 9, 'leafgold', .6)
    if gold: b.stroke('M27,18L14,34L24,48L10,62L16,82L4,108', 'leafgold1', 6).stroke('M14,34L-6,28M10,62L-12,58L-22,68', 'leafgold1', 4)
    return a.add(b, x, y, s, False, rot)
def song_painting(k):
    # On the old stair the colours are the same, so it is all one hand.
    w, h = 204, 282; a, r = fresco.plaster(w, h, 20 + k, (('mt1', 'fresco', 'fresco3'), ('dusk1', 'fresco', 'fresco3'), ('mt2', 'fresco', 'fresco3'))[k - 1])
    snow = lambda n: [a.ell(r.uniform(-168, 168), r.uniform(-246, -70), 3.2, 3.2, 'robe', 0) for _ in range(n)]
    if k == 1:                                                                          # a bell sounds, and somebody with a mallet answers on the other
        fresco.clouds(a, -118, -238, 46, ((0, .8), (.3, .8))); a.fill('M-178,-250H178V-240H-178Z', 'pig6', .7); painted_bell(a, -112, -236, 1.12, 5); painted_bell(a, 92, -236, .92, -7, 'pig1')
        for j, q in enumerate((40, 58, 76)): a.stroke(f'M{-84+q*.62:.0f},{-172-q*.55:.0f}C{-76+q:.0f},{-176-q*.2:.0f} {-76+q:.0f},{-160+q*.2:.0f} {-84+q*.62:.0f},{-164+q*.55:.0f}', 'pig2', 5 - j)
        a.fill('M-182,-34C-80,-44 80,-44 182,-34V-24H-182Z', 'pig31', .4); fresco.person(a, 8, -32, 112, 'pig2', 'pole', 'cloth', 1); a.fill(fresco.taper([(30, -124), (66, -152)], [5, 5]), 'pig6', .6).ell(68, -154, 11, 9, 'pig3', .7)
        fresco.person(a, -52, -32, 62, 'pig5', 'up', None, -1)
    if k == 2:                                                                          # five friends below their five bells
        a.fill('M-178,-96C-120,-120 -96,-176 -62,-196C-30,-176 10,-122 40,-112C70,-140 90,-150 108,-156C130,-146 156,-116 178,-104V-60H-178Z', 'mt2', .5).fill('M-88,-172C-78,-184 -70,-192 -62,-196C-52,-190 -42,-180 -32,-168L-46,-160L-58,-172L-70,-158Z', 'robe', .4)
        a.fill('M-182,-252C-60,-262 60,-262 182,-252L180,-243C60,-252 -60,-252 -180,-243Z', 'pig6', .7); a.fill('M-182,-34C-80,-42 80,-42 182,-34V-24H-182Z', 'fresco1', .4)
        for i, (c, hat, v) in enumerate((('pig2', 'cloth', 104), ('pig4', 'straw', 98), ('pig5', 'knot', 92), ('pig3', None, 88), ('pig1', 'cloth', 80))): painted_bell(a, -142 + 71 * i, -246, .82 - .075 * i, (-5, 4, -3, 5, -4)[i], ('pig4', 'pig1', 'pig4', 'pig1', 'pig4')[i]); fresco.person(a, -142 + 71 * i, -30, v, c, 'up', hat, 1 if i < 3 else -1)
    if k == 3:                                                                          # they fill the crack with gold, in the snow
        snow(26); a.ell(0, -160, 108, 100, 'fresco1', 0); a.fill('M-104,-250H104V-239H-104ZM-104,-250H-93V-30H-104ZM93,-250H104V-30H93Z', 'pig2', .7); painted_bell(a, 0, -234, 1.55, 0, 'pig4', True)
        a.fill('M-182,-36C-120,-52 -60,-34 0,-40C60,-48 120,-34 182,-42V-24H-182Z', 'robe', .5); fresco.person(a, 112, -32, 100, 'pig5', 'carry', 'knot', -1, 'clay'); a.ell(75, -92, 12, 5, 'leafgold1', .4); fresco.person(a, -126, -32, 108, 'pig1', 'pole', 'straw', 1); fresco.person(a, -74, -30, 58, 'pig3', 'up', None, 1)
    return fresco.wear(fresco.frame(a, r, w, h), r, w - 8, h - 10)
[part(f'song_painting_{k}', song_painting(k)) for k in (1, 2, 3)]
# ---- Finn's doors
def finn_way():
    """As low as a door for somebody small, with a gold seam all the way round."""
    a = Art().fill('M-104,8V-150C-104,-262 104,-262 104,-150V8Z', 'dark', .6); r = random.Random(31)
    for i, t in enumerate(np.linspace(0, math.pi, 9)):
        x, y = 93 * math.cos(t), -146 - 84 * math.sin(t); a.poly(blob(410 + i, 25, 21, .07, 26) + [x, y], ('stw', 'stw2')[i % 2], .9)
    [a.poly(blob(430 + 2 * k + (g > 0), 21, 25, .06, 26) + [g * 95, -20 - 42 * k], ('stw2', 'stw')[(k + (g > 0)) % 2], .9) for g in (-1, 1) for k in range(3)]
    a.fill('M-72,4V-144C-72,-214 72,-214 72,-144V4Z', 'glow_paper', .8).fill('M-54,4V-138C-54,-188 54,-188 54,-138V4Z', 'glow_core', 0)
    a.stroke('M-76,4V-144C-76,-218 76,-218 76,-144V4', 'glow_gold', 6)
    for d in ('M-76,-90L-96,-98L-104,-120', 'M76,-54L92,-46L112,-56', 'M-40,-196L-52,-216L-46,-236', 'M52,-188L72,-206L74,-226'): a.stroke(d, 'glow_gold', 4)
    steps(a, 72, ('stw', 'stw2', 'stw', 'stw2'), 2); star = [((15 if i % 2 == 0 else 6.5) * math.cos(i * math.pi / 5 - 1.57), -232 + (15 if i % 2 == 0 else 6.5) * math.sin(i * math.pi / 5 - 1.57)) for i in range(10)]; return a.poly(star, 'gold', .9)
def hand(a, x, y, s, c, turn):
    b = Art().ell(0, 0, 13, 14, c, 0); [b.stroke(f'M{8*math.sin(t):.1f},{-8*math.cos(t):.1f}L{25*math.sin(t):.1f},{-25*math.cos(t):.1f}', c, 7) for t in (-.62, -.2, .2, .62)]; b.stroke('M8,2L23,-6', c, 7); return a.add(b, x, y, s, False, turn)
def finn_door(tall):
    H = 140.4 * tall; a = Art().fill(f'M-48,0H48V{H-3:.0f}H-48Z', 'wood', .9); n = 3 * tall; q = H / n
    for i in range(n): a.fill(f'M-45,{i*q+3:.0f}H45V{(i+1)*q-4:.0f}H-45Z', ('tub', 'pine_w')[i % 2] if 'pine_w' in PAL else ('tub', 'tub1')[i % 2], .6).line(f'M-36,{i*q+q*.42:.0f}q24,{(-1)**i*5} 70,1', .4)
    a.fill(f'M-52,{H-16:.0f}H52V{H-2:.0f}H-52Z', 'gold', .8).fill('M-56,-6H56V10H-56Z', 'bark3', .8)
    c = ('red', 'teal', 'streak')[tall - 1]; hand(a, -12, H - 58, 1., c, -12)
    if tall > 1: hand(a, 18, H - 96, .8, 'gold1', 16)
    return a
def finn_drawing():
    """Only as high as somebody small can reach."""
    a = Art()
    for k, c in ((7, lambda q: 'bark2'), (0, lambda q: q)): chalk(a, 6 + k, c)          # dark round every stroke, so that it shows on pale boards
    return a
def chalk(a, w, c):
    a.stroke('M-78,-118C-106,-118 -106,-160 -78,-160C-50,-160 -50,-118 -78,-118M-78,-116V-52M-78,-54L-98,-6M-78,-54L-60,-6M-78,-98L-112,-72M-78,-98L-36,-74', c('cream'), w)
    a.stroke('M-104,-140C-112,-178 -46,-180 -52,-138M-104,-140L-110,-104M-52,-138L-46,-106', c('streak2'), w + 2).stroke('M-90,-134q12,12 24,0M-86,-144v2M-70,-144v2', c('cream'), w - 1)
    a.stroke('M0,-66C-26,-66 -26,-104 0,-104C26,-104 26,-66 0,-66M0,-64V-34M0,-36L-14,-6M0,-36L14,-6M0,-54L-32,-74M0,-54L28,-62', c('cream'), w).stroke('M-20,-96L-8,-112L2,-98L12,-114L20,-94', c('orange'), w).stroke('M-11,-80q11,11 22,0M-8,-89v2M8,-89v2', c('cream'), w - 1)
    a.stroke('M58,-6V-28C58,-42 104,-42 106,-26V-6M106,-28C124,-34 126,-56 114,-64M58,-28C36,-28 36,-58 46,-60L52,-52H64L72,-62C80,-56 78,-30 62,-28M50,-44v2M66,-44v2M54,-36q4,4 8,0', c('cream'), w - .5)
    a.stroke('M96,-150m-15,0a15,15 0 1,0 30,0a15,15 0 1,0 -30,0M96,-176v-12M96,-124v12M70,-150h-12M122,-150h12M77,-169l-8,-8M115,-169l8,-8M77,-131l-8,8M115,-131l8,8', c('gold1'), w - 1)
def finn_pebble():
    a = Art().ell(0, -30, 60, 46, see('halo2', 'f6d68c', .25), 0).poly(blob(501, 54, 13, .08, 30) + [0, -6], 'red', .9).poly(blob(502, 44, 9, .08, 30) + [-2, -11], 'red_e1', .4)
    return a.poly(blob(503, 25, 18, .06, 30) + [0, -28], 'stone', .9).poly(blob(504, 13, 7, .1, 24) + [-7, -36], 'stone1' if 'stone1' in PAL else 'cream2', 0).stroke('M-18,-22C-4,-30 6,-18 22,-30', 'glow_gold', 3)
part('finn_way', finn_way(), motion=()); part('finn_drawing', finn_drawing()); part('finn_pebble', finn_pebble())
[part(f'finn_door_{k}', finn_door(k), (0, 0), motion=()) for k in (1, 2, 3)]

# ---- the windy peak: open sky, five lost kites, and wind to ride on
PAL.update((k, '#' + v) for k, v in (q.split(':') for q in 'pk1:a9c4bc pk2:7fa9b2 pk3:5889a0 pk4:356b8a pk5:234f73 pkl:e9e2c2 pkw:f7ecd0 pkp:f2c9a0 pks:ee9a62'.split()))
def cloud_bank(y, seed, col, light, n=13, low=230):
    """Round heads of cloud along a line, each with a curl drawn into it."""
    r = random.Random(seed); s = Strip(); heads = [(WIDE * (i + r.uniform(.1, .9)) / n, r.uniform(34, 66)) for i in range(n)]
    s.land(y + 6, ((6, 2, seed), (4, 5, 1)), col, 0, low)
    for x, R in heads: s.put(Art().ell(0, 0, R, R * .72, col, .7).ell(-R * .1, -R * .16, R * .74, R * .46, light, 0).line(f'M{-R*.5:.0f},{R*.1:.0f}C{-R*.4:.0f},{-R*.4:.0f} {R*.3:.0f},{-R*.4:.0f} {R*.28:.0f},{-R*.02:.0f}C{R*.24:.0f},{R*.2:.0f} {-R*.1:.0f},{R*.16:.0f} {-R*.06:.0f},{-R*.06:.0f}', .6), x, y)
    return s.land(y + 20, ((6, 2, seed), (4, 5, 1)), col, 0, low)
def long_cloud(w, col, light):
    a = Art()
    for x, y, k in ((0, 0, 1.), (-w * .16, 17, .74), (w * .2, -16, .56)): h = 11; q = w * k / 2; a.fill(f'M{x-q+h},{y-h}H{x+q-h}A{h},{h} 0 0,1 {x+q-h},{y+h}H{x-q+h}A{h},{h} 0 0,1 {x-q+h},{y-h}Z', col, 0).fill(f'M{x-q+h},{y-h+3}H{x+q*.6}V{y-h+8}H{x-q+h}Z', light, 0)
    return a
def tail(a, x, y, n, cols, dx=5):
    pts = [(x + dx * i + 9 * math.sin(i * 1.1), y + 20 * i) for i in range(n + 1)]; a.stroke('M' + 'L'.join(f'{u:.0f},{v:.0f}' for u, v in pts), 'dark', 2.4)
    for i, (u, v) in enumerate(pts[1:]): a.fill(f'M{u-12:.0f},{v-7:.0f}L{u},{v}L{u-12:.0f},{v+7:.0f}ZM{u+12:.0f},{v-7:.0f}L{u},{v}L{u+12:.0f},{v+7:.0f}Z', cols[i % len(cols)], .6)
    return a
def peak_kite(k):
    """Tied at the pivot, which is the middle of the kite."""
    a = Art()
    if k == 1:
        tail(a, 0, 44, 3, ('red', 'cream')); a.fill('M0,-62C34,-52 40,-6 26,26L44,58L0,44L-44,58L-26,26C-40,-6 -34,-52 0,-62Z', 'cu1').fill('M0,-62C34,-52 38,-34 36,-22Q0,-6 -36,-22C-38,-34 -34,-52 0,-62Z', 'cream', .7)
        for y, n in ((-2, 3), (14, 2), (28, 1)): [a.stroke(f'M{(i-(n-1)/2)*19-8:.0f},{y}q8,12 16,0', 'red', 3.4) for i in range(n)]
        return a.ell(-14, -36, 9, 9, 'white', .7).ell(14, -36, 9, 9, 'white', .7).ell(-14, -36, 4.4, 4.4, 'dark', 0).ell(14, -36, 4.4, 4.4, 'dark', 0)
    if k == 2: return tail(a, 0, 60, 4, ('red', 'gold')).fill('M0,-64L46,-6L0,64L-46,-6Z', 'cream').fill('M0,-64L46,-6H0ZM0,64L-46,-6H0Z', 'red', .7).line('M0,-64V64M-46,-6H46', .9)
    if k == 3:
        a.fill('M0,-14C-30,-44 -70,-46 -98,-20C-72,-22 -62,-8 -48,0C-30,10 -14,8 0,10C14,8 30,10 48,0C62,-8 72,-22 98,-20C70,-46 30,-44 0,-14Z', 'white').fill('M-98,-20C-86,-32 -72,-38 -60,-37L-54,-6C-66,-14 -74,-22 -98,-20ZM98,-20C86,-32 72,-38 60,-37L54,-6C66,-14 74,-22 98,-20Z', 'dark', .5)
        a.fill('M-8,8L-14,54L0,46L14,54L8,8Z', 'white', .8).fill('M-14,54L0,46L14,54L0,66Z', 'dark', .5).fill('M-5,-10C-7,-34 -4,-50 4,-54L20,-50L5,-44C4,-34 6,-20 5,-10Z', 'white', .8).ell(4, -53, 7, 5, 'red', .5); return a.stroke('M-5,60C-12,84 2,92 -6,116M5,60C10,80 18,92 10,112', 'red', 4)
    if k == 4:
        tail(a, 0, 50, 3, ('teal', 'gold')); a.fill('M-46,-22L-44,-66L-18,-48H18L44,-66L46,-22C50,22 26,50 0,50C-26,50 -50,22 -46,-22Z', 'orange' if 'orange' in PAL else 'cu1').fill('M-38,-34L-38,-54L-24,-44ZM38,-34L38,-54L24,-44Z', 'blush', .5).fill('M-20,20C-20,4 20,4 20,20C20,42 -20,42 -20,20Z', 'cream', 0)
        [a.stroke(d, 'red2', 5) for d in ('M0,-46V-24M-13,-45L-10,-28M13,-45L10,-28', 'M-44,0L-30,2M-42,14L-30,12M44,0L30,2M42,14L30,12')]; return a.stroke('M-28,-8q9,-11 18,0M10,-8q9,-11 18,0', 'dark', 4).ell(0, 10, 5, 3.6, 'nose', .5).stroke('M-10,20q5,7 10,0q5,7 10,0', 'dark', 3)
    a = tail(tail(a, -26, 40, 3, ('gold', 'teal'), -4), 26, 40, 3, ('gold', 'teal'), 4); P = lambda t, R: (R * math.sin(t), 46 - R * math.cos(t)); T = np.linspace(-1.02, 1.02, 8)
    for i in range(7): a.poly([P(T[i], 24), P(T[i], 104), P((T[i] + T[i + 1]) / 2, 110), P(T[i + 1], 104), P(T[i + 1], 24)], ('teal', 'pkw')[i % 2], .7)
    return a.poly([P(t, 26) for t in np.linspace(-1.02, 1.02, 12)] + [P(t, 12) for t in np.linspace(1.02, -1.02, 12)], 'gold', .8).ell(0, -18, 15, 15, 'red', .6)
def leaning(tall, seed, bare=False):
    """The wind has always come from the right here."""
    a = Art(); r = random.Random(seed); H = tall * UNIT; c = curve((0, 8), (10, -H * .4), (-26, -H * .62), (-H * .34, -H * .9)); a.fill(taper(c, np.linspace(.12 * H if bare else 36, 7, len(c))), 'bark')
    for i in range(3, len(c) - 4, 5): x, y = c[i]; a.line(f'M{x-8:.0f},{y:.0f}q6,-9 12,-2', .55)
    for k, w in ((.42, .30), (.6, .40), (.78, .36)):
        x, y = c[int(k * (len(c) - 1))]; e = (x - w * H, y - w * H * .28); a.fill(taper(curve((x, y), (x - w * H * .3, y - 4), (x - w * H * .7, y - w * H * .3), e), np.linspace(12, 4, 24)), 'bark', .8)
        if not bare: a.add(pad(seed + int(k * 100), w * H * 1.15), e[0] + w * H * .3, e[1] + 8)
    if not bare: a.add(pad(seed + 7, .5 * H), -H * .36, -H * .88)
    else: [a.stroke(d, 'bark', 4) for d in (f'M{-H*.34:.0f},{-H*.9:.0f}l-22,-20M{-H*.3:.0f},{-H*.8:.0f}l8,-34',)]
    return a
def pad(seed, w):
    r = random.Random(seed); a = Art(); n = max(int(w / 17), 3)
    for row, col in ((0, 'pine'), (1, 'pine2')):
        for i in range(n): t = (i + .5) / n * 2 - 1; x = t * w * (.5 - .05 * row); h = (34 - 8 * row) * (1 - .6 * t * t) * r.uniform(.9, 1.15); a.fill(f'M{x-19:.0f},{4-9*row}C{x-21:.0f},{-h:.0f} {x+21:.0f},{-h:.0f} {x+19:.0f},{4-9*row}Z', col, .7)
    return a
def vane(): return Art().poly(blob(601, 40, 15, .1, 26) + [0, -4], 'stone2').poly(blob(602, 28, 10, .1, 22) + [-4, -12], 'stone', 0).fill('M-7,-8L-5,-200H5L7,-8Z', 'wood').fill('M-13,-150H13V-140H-13ZM-11,-206H11V-196H-11Z', 'gold', .8).stroke('M-10,-120C-34,-112 -30,-92 -46,-84M-10,-116C-28,-100 -20,-84 -32,-70', 'red', 5)
def arrow(): return Art().fill('M-66,-5H50V5H-66Z', 'steel', .9).fill('M46,-24L92,0L46,24L56,0Z', 'red').fill('M-94,-30L-54,-24L-42,0L-54,24L-94,30L-80,0Z', 'red', .9).line('M-84,-18L-50,-14M-84,18L-50,14', .6).ell(0, 0, 14, 14, 'gold', .9).ell(0, 0, 5, 5, 'dark', 0)
[part(n, q.a, period=WIDE, weight=1.) for n, q in (
    ('peak_far', Strip().crags(-150, 190, 21, 'pk1', 'pkl', 6)),
    ('peak_ridges', Strip().crags(-92, 190, 22, 'pk2', 'pk1', 7)),
    ('peak_hills', Strip().crags(-34, 130, 24, 'pk3', 'pk2', 8)),
    ('peak_sea', cloud_bank(-20, 25, 'pkw', 'white', low=150)))]
part('peak_cloud', long_cloud(520, 'pkw', 'white'), weight=1., motion=[bob(.3, .05, 11, 17)])
part('peak_sun', Art().ell(0, 0, 92, 92, 'pks', 0), weight=1.)
part('peak_geese', Art().stroke('M-60,20q10,-14 20,0q10,-14 20,0M-20,-2q10,-14 20,0q10,-14 20,0M20,-22q10,-14 20,0q10,-14 20,0M34,8q10,-14 20,0q10,-14 20,0', 'pk5', 4), motion=[bob(.6, .15, 9, 23)])
[part(f'peak_kite_{k}', peak_kite(k), motion=[sway(7, 2.9 + .3 * k)]) for k in range(1, 6)]
part('peak_pine', leaning(2.7, 31), motion=[bend(.06, 3.3, 1.6)]); part('peak_snag', leaning(1.75, 33, True), motion=[bend(.03, 3.1, 1.6)])
def board(k):
    """A small painted board under a roof: the whole way, a cushion to rest on, somebody in the wind."""
    a = Art().fill('M-52,4V-150H-42V4ZM42,4V-150H52V4Z', 'wood', .9).fill('M-62,-136H62V-52H-62Z', 'bark3' if 'bark3' in PAL else 'bark', .9).fill('M-55,-130H55V-58H-55Z', 'pkw', .6).fill('M-76,-142C-40,-150 -20,-172 0,-178C20,-172 40,-150 76,-142L70,-132H-70Z', 'teal', .9)
    if k == 1: a.fill('M-55,-58V-74L-20,-112L0,-84L18,-100L55,-66V-58Z', 'pk3', .6).fill('M-20,-112L-29,-102L-20,-98L-12,-101Z', 'white', 0).ell(34, -114, 8, 8, 'red', .5).stroke('M-46,-62C-30,-74 -8,-66 0,-76C6,-84 14,-80 20,-92', 'gold', 3)
    if k == 2: a.fill('M-30,-66C-36,-84 36,-84 30,-66Z', 'red', .8).line('M-22,-72q22,-8 44,0', .6).fill('M-8,-98H12V-88C12,-80 -8,-80 -8,-88Z', 'teal', .7).stroke('M-2,-104q5,-6 0,-12M6,-104q5,-6 0,-12', 'pk4', 2.4)
    if k == 3: a.ell(0, -100, 7, 7, 'am2', .6).stroke('M0,-93V-80M0,-88L-13,-98M0,-88L13,-98M0,-80L-7,-68M0,-80L7,-68', 'dark', 4); [a.stroke(f'M{x},-62C{x-5},-78 {x+5},-92 {x},-112M{x-6},-104L{x},-114L{x+6},-104', 'pk4', 3) for x in (-34, 34)]
    return a
[part(f'peak_board_{k}', board(k)) for k in (1, 2, 3)]
part('peak_vane', vane()); part('peak_arrow', arrow())
part('peak_streak', Art().fill(taper(curve((-90, 6), (-30, -10), (30, 14), (90, -4)), 8 * np.sin(np.linspace(0, np.pi, 24)) + .4), 'white', 0)); part('peak_string', Art().fill('M-1.5,0L-1.5,-140.4L1.5,-140.4L1.5,0Z', 'dark', 0)); part('peak_petal', Art().fill('M0,-9C8,-5 8,5 0,9C-8,5 -8,-5 0,-9Z', 'pinkf', .4))
if __name__ == '__main__': export(sys.argv[1] + '/SideStories', sys.argv[2:])
