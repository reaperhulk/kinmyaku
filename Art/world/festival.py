"""The village on the night everything is mended. Usage: festival.py PARTSDIR      writes PARTSDIR/Festival

The scene `festival` uses the same coordinates as `street` in the set Village and is laid over it once every repair is done: stalls in the gaps between the
houses, lanterns strung from post to post, a drum tower by the gate, a small shrine to carry, banners, and paper lanterns floating out to sea. The scene
`stalls` shows them side by side. The fireworks and the lanterns that rise belong to the set Story.
"""
from parts import *
from landmarks import box
import json, os
PARTS.clear(); PLACES.clear()
GLYPHS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'glyphs.json')))['dela']
def letter(a, ch, x, y, size, c): d, w = GLYPHS[ch]; a.items.append(('fill', d, c, 0, f'translate({x - w * size / 200:.1f} {y - size / 2:.1f}) scale({size / 100:.3f})')); return a
# ---- the stalls: one frame, five awnings, five counters
a = Art()
for x in (-88, 82): box(a, x, -206, x + 7, 4, 'wood', .8)
box(a, -92, -96, 92, -88, 'wood', .8); a.line('M-81,-190L-60,-206M82,-190L62,-206', .8); part('stall_frame', a)
def awning(c1, c2):
    a = Art(); n = 8; X = lambda i, w: -w + 2 * w * i / n
    for i in range(n): a.poly([(X(i, 88), -246), (X(i + 1, 88), -246), (X(i + 1, 108), -200), (X(i, 108), -200)], (c1, c2)[i % 2], .6)
    return a.line('M-88,-246H88L108,-200H-108Z', 1.1)
def valance(c1, c2):
    a = Art(); n = 8; w = 27
    for i in range(n): x = -108 + i * w; a.fill(f'M{x},0H{x+w}V15C{x+w},31 {x},31 {x},15Z', (c1, c2)[i % 2], .8)
    return a
def drape(c, emblem):
    a = Art().fill('M-88,-90H88L86,-6C60,2 40,-8 14,-2C-16,6 -50,-8 -86,-2Z', c).line('M-52,-86C-54,-60 -50,-30 -54,-6M56,-86C52,-60 58,-34 54,-6', .5); a.ell(0, -46, 31, 31, 'cream', .8); return emblem(a)
def e_fish(a): return a.fill('M-20,-46C-8,-62 10,-58 14,-46C10,-34 -8,-30 -20,-46Z', 'red', .7).fill('M12,-46L26,-58C22,-48 22,-44 26,-34Z', 'red', .7).ell(-10, -48, 2, 2, 'dark', 0)
def e_apple(a): return a.line('M0,-46V-22', 2).ell(0, -52, 14, 13, 'red', .8).ell(-5, -56, 4, 3, 'white', 0)
def e_ice(a): return letter(a, '氷', 0, -46, 42, 'teal2')
def e_octo(a): return a.fill('M-16,-44C-18,-70 18,-70 16,-44C20,-34 22,-30 18,-26C12,-26 12,-34 8,-36C8,-28 4,-24 0,-26C-4,-24 -8,-28 -8,-36C-12,-34 -12,-26 -18,-26C-22,-30 -20,-34 -16,-44Z', 'coral', .8).ell(-6, -50, 2.6, 3.4, 'dark', 0).ell(6, -50, 2.6, 3.4, 'dark', 0).ell(0, -42, 4, 3, 'coral2', .4)
def e_fox(a): return a.fill('M-18,-66L-8,-58H8L18,-66C22,-46 12,-28 0,-24C-12,-28 -22,-46 -18,-66Z', 'white', .8).fill('M-14,-60L-8,-55L-14,-50ZM14,-60L8,-55L14,-50Z', 'red', 0).line('M-11,-43q4,-4 8,0M3,-43q4,-4 8,0', 1).ell(0, -32, 2.6, 2, 'dark', 0)
KIND = dict(goldfish=('teal', 'white', 'teal2', e_fish), apples=('red', 'white', 'red2', e_apple), ice=('ice3', 'white', 'glaze', e_ice), dumplings=('orange', 'cream', 'rust', e_octo), masks=('streak', 'cream', 'rose4', e_fox))
for i, (k, (c1, c2, c3, e)) in enumerate(KIND.items()):
    part(f'awning_{k}', awning(c1, c2)); part(f'valance_{k}', valance(c1, c2), motion=[bend(.05, 3.1 + i * .3, 1.4, .5)], gust=True); part(f'drape_{k}', drape(c3, e), (0, -90), motion=[bend(.018, 3.9 + i * .3, 1.5, .4)], gust=True)
# What each one sells. y 0 is the top of the counter
part('goods_tank', Art().fill('M-70,0V-30H70V0Z', 'glass1').fill('M-70,-26H70V-18H-70Z', 'ice1', 0).line('M-76,-30H76', 1.6))
for i, c in enumerate(('red', 'orange', 'white')): part(f'goldfish_{i+1}', Art().fill('M-11,0C-5,-8 5,-7 8,0C5,6 -5,7 -11,0Z', c, .6).fill('M7,0C12,-8 17,-8 18,-5C14,-2 14,2 18,6C15,8 11,6 7,0Z', c, .5).ell(-6, -1, 1.4, 1.4, 'dark', 0), motion=[bob(.16 - .03 * i, .025, 5.2 + i * 1.7, 5.2 + i * 1.7), bend(.12, .9 + i * .2, 1.2, .5, 'x')])
a = Art().fill('M-76,0V-14H76V0Z', 'pine_w', .8)
for i in range(7): x = -62 + i * 20.6; a.line(f'M{x:.0f},-12L{x+(i-3)*1.2:.0f},-34', 1.6).ell(x + (i - 3) * 1.6, -44, 10.5, 10, 'red', .8).ell(x + (i - 3) * 1.6 - 4, -48, 3, 2.4, 'white', 0)
part('goods_apples', a)
a = Art().fill('M-66,0V-8H-22V0ZM-60,-8V-58H-52V-8ZM-36,-8V-58H-28V-8Z', 'red2', .8).fill('M-64,-58H-24V-66H-64Z', 'red2', .8).fill('M-56,-36H-32V-54H-56Z', 'ice2', .7).fill('M-52,-8L-54,-18H-34L-36,-8Z', 'white', .6)
for x, c in ((4, 'pinkf'), (36, 'lemon'), (66, 'cham1')): a.fill(f'M{x-13},-20C{x-12},-42 {x+12},-42 {x+13},-20Z', 'white', .8).fill(f'M{x-9},-28C{x-6},-40 {x+6},-40 {x+9},-28C{x+4},-24 {x-3},-32 {x-9},-28Z', c, 0).fill(f'M{x-14},-20H{x+14}L{x+7},-4H{x-7}Z', 'glass1', .7).line(f'M{x-8},0H{x+8}M{x+5},-36L{x+13},-50', 1)
part('goods_ice', a); part('ice_crank', Art().line('M0,0V-14H14', 2).ell(16, -14, 4, 5, 'wood', .6), motion=[bob(.03, 0, 1.7), sway(8, 1.7)])
a = Art().fill('M-72,0V-14H30V0Z', 'iron2', .9); [a.ell(x, -15, 8, 5, 'crust2', .4).ell(x, -18, 8, 7, c, .6) for x, c in zip(range(-60, 24, 19), ('dry2', 'dry', 'dry2', 'rust', 'dry'))]; a.fill('M38,0L34,-10H78L74,0Z', 'boot', .7); [a.ell(x, -14, 7, 6.5, 'dry2', .6).line(f'M{x-3},-18l5,2', .6) for x in (44, 56, 68)]; a.line('M56,-18L70,-36', 1); part('goods_dumplings', a)
part('stall_steam', Art().ell(0, 0, 8, 6, 'steam', .5).ell(8, -15, 11, 9, 'steam', .5).ell(0, -33, 12, 10, 'steam', .5).ell(9, -50, 8, 7, 'steam', .5), motion=[bend(.14, 3.1, 1.2, .6), squash(3.3, x=(.85, 1.1), y=(.86, 1.1))])
a = Art(); [a.line(f'M-78,{y}H78', 1.2) for y in (-88, -46)]
def mask(a, x, y, k):
    if k == 0: a.fill(f'M{x-16},{y-18}L{x-7},{y-11}H{x+7}L{x+16},{y-18}C{x+19},{y+2} {x+10},{y+14} {x},{y+18}C{x-10},{y+14} {x-19},{y+2} {x-16},{y-18}Z', 'white', .8).line(f'M{x-10},{y+1}q4,-4 7,0M{x+3},{y+1}q4,-4 7,0', 1).ell(x, y + 11, 2.2, 1.8, 'red', 0)
    if k == 1: a.ell(x, y, 16, 17, 'red', .8).fill(f'M{x-12},{y-13}L{x-9},{y-26}L{x-4},{y-15}ZM{x+12},{y-13}L{x+9},{y-26}L{x+4},{y-15}Z', 'gold', .6).ell(x - 6, y - 3, 3.4, 3.4, 'white', .4).ell(x + 6, y - 3, 3.4, 3.4, 'white', .4).fill(f'M{x-8},{y+7}H{x+8}L{x+5},{y+12}H{x-5}Z', 'white', .5)
    if k == 2: a.ell(x, y, 15, 17, 'cream', .8).line(f'M{x-9},{y-3}q3,-3 6,0M{x+3},{y-3}q3,-3 6,0M{x-4},{y+8}q4,4 8,0', .9).ell(x - 9, y + 4, 3, 2, 'pinkf', 0).ell(x + 9, y + 4, 3, 2, 'pinkf', 0).fill(f'M{x-14},{y-8}C{x-12},{y-22} {x+12},{y-22} {x+14},{y-8}C{x+6},{y-13} {x-6},{y-13} {x-14},{y-8}Z', 'hair', .4)
    if k == 3: a.fill(f'M{x-15},{y-20}L{x-7},{y-13}H{x+7}L{x+15},{y-20}L{x+16},{y+2}C{x+12},{y+18} {x-12},{y+18} {x-16},{y+2}Z', 'cream', .8).fill(f'M{x-15},{y-20}L{x-7},{y-13}L{x-15},{y-7}ZM{x+15},{y-20}L{x+7},{y-13}L{x+15},{y-7}Z', 'boot2', 0).fill(f'M{x-8},{y-4}H{x+8}L{x+4},{y+13}H{x-4}Z', 'boot2', 0).ell(x - 8, y - 1, 3, 3.4, 'glow_eye', .3).ell(x + 8, y - 1, 3, 3.4, 'glow_eye', .3).ell(x, y + 5, 2, 1.6, 'dark', 0)
[mask(a, x, -68, k) for x, k in ((-58, 0), (-20, 1), (20, 3), (58, 2))]; [mask(a, x, -26, k) for x, k in ((-58, 2), (-20, 3), (20, 0), (58, 1))]; part('goods_masks', a)
part('stall_lamp', Art().line('M0,-10V0', 1.2).fill('M-8,0H8V5H-8Z', 'dark', .4).ell(0, 21, 17, 17, 'glow_paper').line('M-16,14H16M-17,22H17M-15,30H15', .6).fill('M-8,36H8V41H-8Z', 'dark', .4), (0, -10), motion=[sway(4, 2.9)], gust=True)
# ---- strings of lanterns from post to post, 3 and 4 tiles long, and a string of paper flags
def string(L, sag, n, what):
    a = Art(); W = L * UNIT / 2; Y = lambda x: sag * (1 - (x / W) ** 2); a.line('M' + 'L'.join(f'{x:.0f},{Y(x):.1f}' for x in np.linspace(-W, W, 30)), 1.2)
    for i in range(n):
        x = -W + (i + .5) * 2 * W / n; y = Y(x)
        if what == 'lamp': c = ('glow_paper', 'glow_rose', 'glow_core')[i % 3]; a.fill(f'M{x-6:.0f},{y+3:.0f}h12v4h-12Z', 'dark', .3).ell(x, y + 21, 14, 15, c, .8).line(f'M{x-13:.0f},{y+15:.0f}h26M{x-14:.0f},{y+22:.0f}h28M{x-12:.0f},{y+29:.0f}h24', .5).fill(f'M{x-6:.0f},{y+35:.0f}h12v4h-12Z', 'dark', .3)
        else: a.poly([(x - 14, Y(x - 14)), (x + 14, Y(x + 14)), (x, y + 32)], ('red', 'teal', 'gold', 'white', 'streak')[i % 5], .7)
    return a
for L in (3, 4): part(f'lamp_garland_{L}', string(L, 34 + 10 * (L - 3), 3 * L - 2, 'lamp'), motion=[bend(.03, 3.6 + L * .3, 1.3, .4)], gust=True); part(f'flag_garland_{L}', string(L, 26 + 8 * (L - 3), 4 * L - 1, 'flag'), motion=[bend(.05, 2.7 + L * .3, 1.3, .6)], gust=True)
# ---- the drum tower
a = Art()
for g in (-1, 1): a.fill(taper([(g * 104, 4), (g * 82, -178)], [13, 11]), 'wood')
a.fill(taper([(-94, -70), (84, -170)], [7, 7]), 'pine_w2', .8).fill(taper([(94, -70), (-84, -170)], [7, 7]), 'pine_w2', .8); box(a, -112, -190, 112, -176, 'wood'); box(a, -106, -222, 106, -214, 'red', .8); [box(a, x - 3, -214, x + 3, -190, 'red', .6) for x in range(-100, 110, 25)]
for g in (-1, 1): box(a, g * 82 - 5, -330, g * 82 + 5, -190, 'wood')
part('drum_tower', a); a = Art().fill('M-128,-318C-90,-328 -60,-350 -44,-372H44C60,-350 90,-328 128,-318L122,-306H-122Z', 'tile'); [a.line(f'M{x*.4:.0f},-370Q{x*.55:.0f},-334 {x},-310', .6) for x in range(-108, 120, 24)]; box(a, -50, -382, 50, -370, 'tile2'); a.fill('M-124,-310H124V-300H-124Z', 'gold', .6); part('drum_tower_roof', a)
a = Art(); w = 224 / 8
for i in range(8): x = -112 + i * w; a.fill(f'M{x:.0f},0H{x+w:.0f}V44L{x+w/2:.0f},50L{x:.0f},44Z', ('red', 'white')[i % 2], .7)
part('drum_tower_cloth', a, motion=[bend(.035, 3.7, 1.4, .5)], gust=True)
a = Art().fill('M-32,0L-20,-24M20,-24L32,0', 'wood').line('M-26,2L-10,-26M26,2L10,-26', 3).ell(0, -44, 37, 36, 'red2').ell(0, -44, 28, 27, 'cream', .9); [a.ell(32 * math.cos(t), -44 + 31 * math.sin(t), 1.8, 1.8, 'gold', 0) for t in np.arange(16) * .3927]
for i in range(3): t = i * 2.094 - 1.57; X, Y = 9 * math.cos(t), -44 + 9 * math.sin(t); a.ell(X, Y, 7.5, 7.5, 'dark', 0).fill(taper(curve((X, Y), (X + 16 * math.cos(t + .9), Y + 16 * math.sin(t + .9)), (X + 19 * math.cos(t + 1.7), Y + 19 * math.sin(t + 1.7)), (X + 10 * math.cos(t + 2.7), Y + 10 * math.sin(t + 2.7)), n=14), np.linspace(9, 1, 14)), 'dark', 0)
part('great_drum', a, motion=[squash(.95, x=(1, 1.025), y=(1, 1.025))])
# ---- the small shrine that is carried through the street, resting on its stands
a = Art(); box(a, -120, -44, 120, -35, 'wood'); [box(a, x - 5, -36, x + 5, 4, 'wood2', .8) for x in (-62, 62)]; [box(a, x - 14, -2, x + 14, 5, 'wood2', .7) for x in (-62, 62)]; [box(a, g * 112 - 9, -46, g * 112 + 9, -33, 'gold', .6) for g in (-1, 1)]
box(a, -46, -56, 46, -44, 'hair'); box(a, -34, -112, 34, -56, 'red'); box(a, -24, -106, 24, -56, 'gold', .7); a.line('M0,-106V-56M-12,-106V-56M12,-106V-56', .6); [a.ell(x, -80, 2.6, 2.6, 'red', 0) for x in (-5, 5)]; a.fill('M-68,-104C-44,-112 -30,-130 -22,-146H22C30,-130 44,-112 68,-104L74,-114L70,-98H-70L-74,-114Z', 'hair').fill('M-66,-104H66L64,-98H-64Z', 'gold', .4); box(a, -26, -152, 26, -145, 'gold', .6); a.ell(0, -124, 9, 9, 'gold', .6)
part('carried_shrine', a); part('shrine_bird', Art().fill('M-3,0L-6,-12C-22,-14 -24,-30 -12,-26C-6,-24 2,-28 2,-36C2,-44 12,-46 13,-38L20,-36L13,-33C14,-22 10,-14 4,-12L5,0Z', 'gold').fill('M-8,-16C-26,-18 -36,-34 -30,-48C-22,-38 -12,-34 2,-26Z', 'gold1', .7).line('M-28,-44C-22,-34 -14,-28 -4,-24', .5), motion=[sway(1.6, 2.3)])
part('shrine_tassel', Art().line('M0,0V8', 1).fill('M-4,8H4L6,34H-6Z', 'silk', .6).ell(0, 8, 5, 5, 'gold', .5), motion=[sway(8, 1.9)], gust=True)
# ---- banners on poles, and a rack of pinwheels
for i, (c, ch) in enumerate((('red', '祭'), ('glaze', '海'), ('teal', '山'))):
    ch = ch if ch in GLYPHS else '日'; a = Art().fill('M0,0H54V214C38,220 22,208 0,216Z', c); letter(a, ch, 27, 40, 40, 'cream'); [a.ell(27, y, 12, 12, 'cream', .5).ell(27, y, 6, 6, c, 0) for y in (92,)]; a.fill('M0,140C12,122 20,134 27,124C36,112 44,130 54,118V176C44,164 38,182 27,170C18,160 10,178 0,168Z', 'cream', .6); part(f'banner_cloth_{i+1}', a, motion=[bend(.055, 2.6 + i * .35, 1.5, .8, 'x')], gust=True)
part('banner_pole', Art().fill(taper([(0, 4), (0, -262)], [7, 5]), 'pine_w').line('M0,-250H60', 2).ell(0, -266, 6, 6, 'gold', .6))
part('garland_pole', Art().fill(taper([(0, 4), (0, -324)], [7, 5]), 'wood').ell(0, -327, 6, 6, 'red', .6))
a = Art(); [box(a, x - 3, -120, x + 3, 4, 'wood', .7) for x in (-62, 62)]; [box(a, -68, y - 3, 68, y + 3, 'wood', .7) for y in (-108, -62)]; part('pinwheel_rack', a)
for i, (c, d) in enumerate((('red', 'white'), ('teal', 'lemon'), ('streak', 'pinkf'))):
    a = Art()
    for j in range(4): t = j * 1.5708; P = [(0, 0), (20 * math.cos(t), 20 * math.sin(t)), (15 * math.cos(t + .8), 15 * math.sin(t + .8))]; a.poly(P, c if j % 2 else d, .7)
    part(f'festival_pinwheel_{i+1}', a.ell(0, 0, 3, 3, 'gold', .4), motion=[spin(70 + 25 * i)])
# ---- paper lanterns on the sea
for i, c in enumerate(('glow_core', 'glow_paper', 'glow_rose')):
    a = Art().fill('M-24,0L-20,8H20L24,0Z', 'pine_w', .8).fill('M-17,0V-34H17V0Z', c, .9).line('M-17,-17H17M-6,-34V0M6,-34V0', .5).fill('M-20,-34H20V-39H-20Z', 'pine_w', .7); a.ell(0, -16, 6, 6, 'red', .4) if i == 0 else None; a.fill('M-22,13C-10,10 12,16 24,12C14,20 -12,18 -22,13Z', c, 0); part(f'sea_lantern_{i+1}', a, motion=[bob(.05, .03, 3.4 + i * .6), sway(2.2, 2.9 + i * .5)])
# ---- how they stand
def stall(S, k, x, y=0., s=.78, flip=False):
    P = lambda n, dx, dy, q=1., **o: place(S, n, x + dx * s, y + dy * s, scale=s * q, **o); C = -96 / UNIT
    P('stall_frame', 0, 0)
    if k == 'goldfish': P('goods_tank', -.02, C); [P(f'goldfish_{i+1}', (-.24, .14, .02)[i], C - (.07, .11, .06)[i], .9) for i in range(3)]
    if k == 'apples': P('goods_apples', 0, C)
    if k == 'ice': P('goods_ice', 0, C); P('ice_crank', -.31, C - .47)
    if k == 'dumplings': P('goods_dumplings', 0, C); P('stall_steam', -.18, C - .2, .8)
    if k == 'masks': P('goods_masks', 0, C, .86)
    P(f'drape_{k}', 0, -90 / UNIT); P(f'awning_{k}', 0, 0); P(f'valance_{k}', 0, -200 / UNIT); [P('stall_lamp', g * .7, -192 / UNIT, .8) for g in (-1, 1)]
def tower(S, x, y=0., s=.8): P = lambda n, dx, dy, q=1.: place(S, n, x + dx * s / UNIT, y + dy * s / UNIT, scale=s * q); P('drum_tower', 0, 0); P('great_drum', 0, -190); P('drum_tower_roof', 0, 0); P('drum_tower_cloth', 0, -176); [P('stall_lamp', g * 104, -296) for g in (-1, 1)]
def shrine(S, x, y=0., s=.7): P = lambda n, dx, dy: place(S, n, x + dx * s / UNIT, y + dy * s / UNIT, scale=s); P('carried_shrine', 0, 0); P('shrine_bird', 0, -152); [P('shrine_tassel', g * 64, -98) for g in (-1, 1)]
def banner(S, i, x, y=0., s=.7): place(S, 'banner_pole', x, y, scale=s); place(S, f'banner_cloth_{i}', x + 3 * s / UNIT, y - 249 * s / UNIT, scale=s)
def wheels(S, x, y=0., s=.7): place(S, 'pinwheel_rack', x, y, scale=s); [place(S, f'festival_pinwheel_{(i + j) % 3 + 1}', x + (i - 1) * 42 * s / UNIT, y - (108, 62)[j] * s / UNIT, scale=s) for j in (0, 1) for i in range(3)]
for i, k in enumerate(KIND): stall('stalls', k, 1 + i * 1.75)
tower('stalls', 10.1); shrine('stalls', 12.1); wheels('stalls', 13.5); [banner('stalls', i + 1, 14.4 + i * .6) for i in range(3)]; place('stalls', 'lamp_garland_4', 3, -2.5); place('stalls', 'lamp_garland_3', 6.6, -2.5); place('stalls', 'flag_garland_4', 13.8, -2.5); [place('stalls', f'sea_lantern_{i+1}', 11.5 + i * .5, -2.2) for i in range(3)]
# ---- along the whole street
FESTIVAL = dict(PARTS), dict(PLACES); import street
PARTS.clear(); PARTS.update(FESTIVAL[0]); PLACES.clear(); PLACES.update(FESTIVAL[1])
S = 'festival'; X = street.LAMPS
for k, x in zip(('goldfish', 'apples', 'ice', 'dumplings', 'masks') * 3, (-25.4, -18.95, -11.7, -4.4, 1.1, 29., 34., 38., 39.3, 58.4, 63.4, 69.3, 73., 76.6)): stall(S, k, x, s=.66)
tower(S, 16.65, s=.7); shrine(S, 9.1, s=.58); [wheels(S, x, s=.6) for x in (-30.2, 6.3, 50.2, 79.4)]; [banner(S, i % 3 + 1, x, s=.62) for i, x in enumerate((-38.6, -33.6, -20.6, -13.2, -7.2, 4.2, 10.95, 13.35, 23.9, 32.4, 45., 54., 60., 66., 72.4, 76.))]
for i, (l, r) in enumerate(zip(X, X[1:])):
    n = max(1, round((r - l) / 3.5)); d = (r - l) / n
    for j in range(n + (r == X[-1])): place(S, 'garland_pole', l + j * d, 0)
    for j in range(n): L = 4 if d > 3.5 else 3; place(S, f'{("lamp", "flag")[(i + j) % 2]}_garland_{L}', l + (j + .5) * d, -2.28, scale=d / L)
r = random.Random(4)
for i, z in enumerate(sorted(r.uniform(.2, .95) for _ in range(16))): i = i * 7 % 16; place(S, f'sea_lantern_{i % 3 + 1}', -4 + i * .29 + r.uniform(-.1, .1), -1.05 + .95 * z, depth=.7, scale=.22 + .42 * z)
PLACES[S].sort(key=lambda q: q['part'] != 'garland_pole')      # the poles stand behind everything else
if __name__ == '__main__': export(f'{sys.argv[1]}/Festival')
