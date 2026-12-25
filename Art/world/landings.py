"""Where the lift stops in the deep, and falling rocks for every layer. Usage: landings.py PARTSDIR      writes PARTSDIR/Landings

The landing of a layer is 3 tiles wide and 2 high. In the scene landing_LAYER, x counts from its left edge and y from its floor: a doorway in the style of the layer with its
name over it, a lamp, a stand with ink and stamp as at a railway station, and one small thing that belongs there. The leaves of the door, door_leaf, carry `lift` in
place of a tag: they stand shut until the lift is mended. When a ride starts or ends, slide them 0.42 tiles apart over 0.5 seconds.
rock_LAYER_1..2 are falling rocks for ice, rose, red, sea and seam, with the size, pivot and shape of boulder_1 and boulder_2, which stay for the first layer.
The set also holds the things to break open from stashes.py. All of it fits on one page.
"""
from parts import *
from cedar_roots import blob, path
from variety import ring, leaf, flower
from landmarks import box, arch, stick
import stashes
GLYPHS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'glyphs.json')))['dela']
def letter(a, ch, x, y, size, c): d, w = GLYPHS[ch]; a.items.append(('fill', d, c, 0, f'translate({x - w * size / 200:.1f} {y - size / 2:.1f}) scale({size / 100:.3f})')); return a
def plate(a, ch, bg, ink, rim, y=-262):
    box(a, -36, y - 32, 36, y + 32, rim, 1); box(a, -30, y - 26, 30, y + 26, bg, .5); letter(a, ch, 0, y, 46, ink); [a.ell(x, y + v, 2.4, 2.4, 'gold', .3) for x in (-31.5, 31.5) for v in (-27.5, 27.5)]; return a
def post(a, x0, x1, y0, y1, c): return box(a, min(x0, x1), y0, max(x0, x1), y1, c)
def frame(kind):
    a = Art()
    if kind == 'ice':
        for i in range(5):
            for g in (-1, 1): y = -46 * i; a.poly([(g * 96, y + 4), (g * (100 - 3 * (i % 2)), y - 42), (g * 64, y - 42), (g * 62, y + 4)], ('ice2', 'ice1')[(i + (g > 0)) % 2]); a.line(f'M{g*90},{y-34}l{-g*12},22', .6)
        a.fill('M-112,-216L-100,-262L-40,-272L40,-270L104,-258L112,-216Z', 'ice2').fill('M-112,-216L-108,-232L108,-230L112,-216Z', 'ice3', 0); a.fill('M-114,-252C-90,-286 -50,-272 -30,-284C10,-300 60,-276 116,-250C90,-256 70,-262 50,-258C20,-264 -20,-260 -50,-262C-70,-256 -96,-262 -114,-252Z', 'white', .8); [a.fill(f'M{x-6},-216L{x},{-216+L}L{x+6},-216Z', 'ice1', .6) for x, L in ((-52, 26), (-34, 40), (-16, 20), (18, 30), (40, 46), (54, 22))]
    if kind == 'rose':
        for g in (-1, 1): a.fill(f'M{g*98},4V-206H{g*62}V4Z', 'rose1'); a.fill(f'M{g*98},4V-206H{g*(88 if g > 0 else 90)}V4Z', 'rose2', 0); [a.line(f'M{g*x},-196V-16', .6) for x in (72, 80, 88)]; post(a, g * 104, g * 56, -16, 4, 'rose2'); a.fill(f'M{g*106},-206L{g*98},-226H{g*62}L{g*54},-206Z', 'sand1')
        box(a, -112, -242, 112, -224, 'rose1'); a.fill('M-112,-242L0,-292L112,-242Z', 'rose2').fill('M-84,-246L0,-282L84,-246Z', 'rose3', .6)
    if kind == 'red':
        for g in (-1, 1): a.fill(taper([(g * 82, 6), (g * 76, -110), (g * 80, -228)], [30, 25, 27]), 'boot'); a.line(f'M{g*86},-10V-200M{g*74},-40V-150', .6); [a.fill(taper([(g * 82 - 17, y), (g * 82 + 17, y + 5)], [9, 9]), 'dry', .6) for y in (-54, -170)]
        a.fill(taper([(-126, -236), (0, -230), (126, -238)], [30, 27, 31]), 'boot').line('M-112,-240H-46M40,-232H112', .6); [a.fill(f'M{x-15},-250L{x-6},-268L{x+8},-266L{x+16},-250Z', c, .6) for x, c in ((-92, 'glass1'), (-62, 'pinkf'), (66, 'glass4'), (96, 'glass1'))]
    if kind == 'sea':
        for g in (-1, 1): [a.poly([(g * 100, y + 4), (g * 100, y - 40), (g * 84, y - 45), (g * 64, y - 40), (g * 64, y + 4), (g * 80, y + 8)], ('basalt2', 'stone2')[(i + (g > 0)) % 2]) for i, y in enumerate(range(0, -216, -46))]; [a.ell(g * x, y, q, q * .9, c, .6) for x, y, q, c in ((98, -30, 9, 'marb2'), (94, -48, 7, 'coral'), (101, -120, 8, 'marb2'), (66, -76, 7, 'pinkf'))]
        a.fill('M-118,-212C-110,-262 -60,-276 0,-276C60,-276 110,-262 118,-212H64C54,-226 -54,-226 -64,-212Z', 'teal'); [a.line(f'M{66*math.cos(t):.0f},{-214-18*math.sin(t):.0f}L{116*math.cos(t):.0f},{-214-61*math.sin(t):.0f}', .7) for t in np.linspace(.2, 2.94, 11)]; a.fill('M-104,-216C-110,-190 -98,-170 -106,-140C-92,-160 -88,-190 -92,-216ZM94,-214C90,-180 104,-160 98,-124C112,-150 112,-190 106,-214Z', 'weed', .7)
    if kind == 'seam':
        for g in (-1, 1): post(a, g * 98, g * 64, -216, 4, 'vault1'); [box(a, g * 81 - 9, y - 26, g * 81 + 9, y, 'glaze', .6) and a.ell(g * 81, y - 13, 5, 5, 'white', .3) for y in range(-14, -200, -44)]; a.fill(taper([(g * 98, -150), (g * 84, -132), (g * 90, -118), (g * 64, -96)], [5, 6, 5, 6]), 'glow_seam', .3)
        a.fill('M-124,-214C-90,-226 -80,-252 -72,-276H72C80,-252 90,-226 124,-214L118,-200H-118Z', 'glaze'); [a.line(f'M{x*.62:.0f},-272Q{x*.7:.0f},-236 {x},-206', .6) for x in range(-104, 110, 16)]; a.fill('M-120,-210H120L117,-200H-117Z', 'gold', .5); a.fill(taper([(46, -274), (58, -250), (50, -234), (70, -206)], [5, 6, 5, 6]), 'glow_seam', .3)
    if kind == 'cedar':
        for g in (-1, 1): post(a, g * 92, g * 68, -226, 4, 'red'); post(a, g * 96, g * 64, -18, 4, 'wood2')
        a.fill('M-132,-262Q0,-238 132,-262L126,-234Q0,-214 -126,-234Z', 'red').fill('M-138,-272Q0,-246 138,-272L133,-258Q0,-234 -133,-258Z', 'wood2')
    # the shaft: a wheel with two cables, and the platform waiting at the bottom
    a.fill('M-63,2V-210H63V2Z', 'dark', .9).fill('M-56,2V-203H56V2Z', 'crust2', 0)
    for x in (-24, 24): post(a, x - 2, x + 2, -178, -20, 'iron2')
    a.fill(ring(0, -178, 26, 20), 'iron2', .6); post(a, -20, 20, -180, -176, 'iron2'); post(a, -2, 2, -198, -158, 'iron2'); a.ell(0, -178, 6, 6, 'brass', .5)
    for x in (-44, 40): post(a, x, x + 4, -56, -14, 'iron2')
    post(a, -48, 48, -60, -55, 'brass'); post(a, -52, 52, -14, 0, 'wood2'); a.line('M-26,-14V0M0,-14V0M26,-14V0', .7)
    return a
LOOK = dict(cedar=('根', 'cream', 'sea1', 'wood'), ice=('氷', 'cream', 'ice4', 'wood'), rose=('薔', 'cream', 'red', 'rose4'), red=('土', 'dry1', 'red_e2', 'boot2'), sea=('海', 'cream', 'teal2', 'basalt3'), seam=('継', 'vault2', 'gold', 'gold2'))
for k, q in LOOK.items(): part(f'landing_{k}', plate(frame(k), *q))
a = Art(); box(a, -28, -198, 28, 2, 'wood'); box(a, -22, -192, 22, -92, 'glow_paper', .6); a.line('M0,-192V-92M-22,-167H22M-22,-142H22M-22,-117H22', .8); box(a, -22, -84, 22, -6, 'boot', .5); a.line('M-8,-84V-6M8,-84V-6', .4).ell(20, -84, 3.4, 5, 'gold', .5); part('door_leaf', a)
a = Art().fill('M-22,4L-16,-70H16L22,4Z', 'wood').fill('M-32,-70L-28,-80H28L32,-70Z', 'boot2').line('M-19,-34H19', .7); box(a, -24, -89, 4, -80, 'red', .6); box(a, -21, -92, 1, -88, 'red2', 0); a.fill('M9,-80V-90H23V-80ZM12,-90V-100H20V-90Z', 'pine_w', .7).ell(16, -104, 7, 7, 'pine_w', .7); part('stamp_stand', a)
def lamp(c, cap): return Art().line('M0,-12V6', 1.4).fill('M-14,6H14L20,18H-20Z', cap).fill('M-16,18H16L12,58H-12Z', c).line('M-6,18L-5,58M6,18L5,58', .6).fill('M-15,58H15L10,66H-10Z', cap)
for k, c, cap in (('cedar', 'glow_paper', 'wood2'), ('ice', 'glow_core', 'ice3'), ('rose', 'glow_glass', 'brass'), ('red', 'glow_hot', 'rust'), ('sea', 'glow_paper', 'copper2'), ('seam', 'glow_gold1', 'glaze')): part(f'landing_lamp_{k}', lamp(c, cap), (0, -12), motion=[sway(4, 3.3 + len(k) * .2)], gust=True)
part('landing_kettle', Art().fill('M-30,4L-24,-8H24L30,4Z', 'iron2').ell(0, -28, 26, 20, 'basalt3').fill('M22,-32L42,-46L46,-40L26,-22Z', 'basalt3', .8).stroke('M-20,-42C-18,-66 18,-66 20,-42', 'dark', 4).ell(0, -49, 5, 4, 'gold', .5)); part('landing_steam', Art().ell(0, 0, 6, 5, 'steam', .6).ell(6, -13, 8, 7, 'steam', .6).ell(0, -28, 9, 8, 'steam', .6), motion=[bend(.12, 2.9, 1.2, .6), squash(3.1, x=(.8, 1.1), y=(.85, 1.1))])
part('landing_basket', Art().fill('M-30,4L-36,-30H36L30,4Z', 'dry').line('M-34,-18H34M-32,-6H32M-18,-30L-15,4M0,-30V4M18,-30L15,4', .5).ell(-18, -36, 13, 12, 'orange').ell(8, -38, 13, 12, 'red').ell(24, -34, 11, 10, 'gold').fill('M-40,-28H40V-34H-40Z', 'dry2', .7))
part('landing_case', Art().fill('M-40,4V-40H40V4Z', 'boot').fill('M-40,-28H40V-20H-40Z', 'boot2', .5).stroke('M-12,-41V-50H12V-41', 'dark', 4).ell(-22, -10, 9, 9, 'red', .5).fill('M8,-16h20v14h-20Z', 'cream', .5).fill('M-6,-37h14l-3,8h-9Z', 'teal', .5).ell(0, -24, 4, 4, 'gold', .4))
part('landing_float', Art().ell(0, -22, 26, 25, 'glass1').ell(-8, -30, 7, 5, 'white', 0).line('M-24,-30C-8,-20 10,-20 24,-30M-24,-14C-8,-24 10,-24 24,-14M-8,-46C-14,-30 -14,-14 -8,2M8,-46C14,-30 14,-14 8,2', 1.1))
part('landing_bonsai', Art().fill('M-30,4L-34,-14H34L30,4Z', 'glaze').fill(taper(curve((0, -12), (-16, -34), (16, -46), (2, -74), n=16), np.linspace(13, 4, 16)), 'bark').ell(-18, -56, 19, 10, 'leaf').ell(20, -66, 20, 10, 'pine2').ell(2, -84, 19, 11, 'leaf').ell(-3, -88, 11, 5, 'leaf2', 0).fill(taper([(-34, -8), (-20, -2), (-24, 3)], [3, 4, 3]), 'glow_seam', .2))
for i, (k, small) in enumerate((('cedar', 'landing_bonsai'), ('ice', 'landing_kettle'), ('rose', 'landing_basket'), ('red', 'landing_case'), ('sea', 'landing_float'), ('seam', 'landing_bonsai'))):
    S = f'landing_{k}'; place(S, f'landing_{k}', 1.5, 0, scale=.86)
    for g in (-1, 1): place(S, 'door_leaf', 1.5 + g * .172, 0, scale=.86, flip=g > 0); PLACES[S][-1]['lift'] = True
    place(S, f'landing_lamp_{k}', *((.8, -1.27) if k == 'seam' else (.42, -1.96)), scale=.8); place(S, 'stamp_stand', 2.62, 0, scale=.8); place(S, small, .42, 0, scale=.72)
    if small == 'landing_kettle': place(S, 'landing_steam', .42 + 45 * .72 / UNIT, -.33, scale=.7)
# ---- falling rocks: the outline and size of the two in cedar_roots.py, each in the stone of its layer
def rock(seed, kind):
    a = Art(); r = random.Random(seed + len(kind)); p = blob(seed, 64, 62, .07); c1, c2, c3 = dict(ice=('ice3', 'ice2', 'ice1'), rose=('rose3', 'rose2', 'rose1'), red=('red_e2', 'red_e', 'red_e1'), sea=('basalt3', 'basalt2', 'marb3'), seam=('vault2', 'vault', 'vault1'))[kind]; a.fill(path(p) + 'Z', c1); a.fill(path(p * [.93, .92] + [-4, -5]) + 'Z', c2, 0); a.fill(path(np.concatenate([p[33:52] * .86, p[33:52][::-1] * .66 + [-3, -2]])) + 'Z', c3, 0)
    if kind == 'ice': [a.line(f'M{x},{y}l{u},{v}', .8) for x, y, u, v in ((-30, -20, 34, 40), (4, 20, 26, -30), (4, 20, -10, 26), (-6, -50, 22, 26))]; a.fill('M-50,-32C-42,-52 -10,-60 18,-56C36,-50 48,-42 52,-30C44,-40 30,-38 20,-40C4,-36 -12,-42 -24,-34C-34,-36 -42,-32 -50,-32Z', 'white', .8)
    if kind == 'rose': [a.fill(taper([(x, y + 5 * math.sin(x / 17 + y)) for x in np.linspace(-w, w, 24)], 6 * np.sin(np.linspace(.1, 3.04, 24))), c, .4) for y, w, c in ((-32, 40, 'sand1'), (-8, 52, 'rose4'), (16, 50, 'sand1'), (38, 36, 'rose4'))]
    if kind == 'red': [a.poly([(x + q * u, y + q * v) for u, v in ((-1, .1), (-.3, -.7), (.7, -.5), (1, .3), (.1, .8))], c, .7) for x, y, q, c in ((-20, 4, 17, 'glass1'), (18, -22, 13, 'pinkf'), (24, 24, 15, 'glass4'), (-14, 38, 9, 'pinkf'), (-34, -24, 8, 'glass4'))]
    if kind == 'sea': [a.ell(x, y, q, q * .92, c, .7).ell(x, y, q * .4, q * .36, 'dark', 0) for x, y, q, c in ((-28, 8, 12, 'marb2'), (-8, 20, 9, 'marb2'), (-24, 28, 8, 'coral'), (26, -26, 10, 'marb2'), (38, -8, 7, 'pinkf'))]; a.fill('M-44,-42C-20,-60 16,-62 38,-46C30,-44 34,-28 26,-24C22,-34 14,-44 8,-42C6,-30 0,-20 -6,-20C-6,-34 -12,-44 -18,-42C-24,-34 -28,-28 -34,-28C-32,-36 -38,-42 -44,-42Z', 'weed', .8)
    if kind == 'seam': [a.fill(taper(q, [6, 7, 6, 5]), 'glow_seam', .4) for q in (((-60, -10), (-24, 4), (0, -14), (58, 6)), ((-24, 4), (-30, 26), (-16, 42), (-22, 60)), ((0, -14), (6, -34), (-4, -46), (6, -62)))]; a.poly([(20, 16), (42, 14), (40, 34), (22, 36)], 'white', .7).ell(31, 25, 5, 5, 'glaze', .3)
    return a
for kind in ('ice', 'rose', 'red', 'sea', 'seam'): [part(f'rock_{kind}_{i+1}', rock(3 + 4 * i, kind)) for i in range(2)]
if __name__ == '__main__': export(f'{sys.argv[1]}/Landings')
