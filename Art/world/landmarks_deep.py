"""The landmarks of the two deep layers; see landmarks.py, which writes them."""
import landmarks as M
from landmarks import *
PARTS.clear(); PLACES.clear(); SETS, SIZE = {}, {}
def family(*a, **k): M.SIZE.clear(); M.family(*a, **k); [SIZE.setdefault(q, {}).update(v) for q, v in M.SIZE.items()]
def done(layer, folder): SETS[folder] = dict(PARTS), dict(PLACES); PARTS.clear(); PLACES.clear()

# ==== 4 Red Earth: Australia, white sails by a harbor bridge, set with opal
def sails():
    a = Art()
    def at(x): return -96 - 300 * (1 - (x / 330) ** 2)                 # the bridge: two bows, hangers, a road
    X = np.linspace(-330, 330, 60); up = [(x, at(x)) for x in X]; lo = [(x, at(x) * .86 + 2) for x in X]; [a.line(f'M{x:.0f},{at(x):.0f}L{x+22:.0f},{at(min(x+22,330))*.86+2:.0f}M{x+22:.0f},{at(min(x+22,330)):.0f}L{x+22:.0f},{at(min(x+22,330))*.86+2:.0f}', 1.1) for x in np.arange(-308, 300, 22)]; a.fill(taper(up, [11] * 60), 'iron2').fill(taper(lo, [9] * 60), 'iron2'); [a.line(f'M{x:.0f},{at(x)*.86:.0f}V-122', 1) for x in np.arange(-286, 300, 22) if at(x) * .86 < -126]
    box(a, -350, -126, 350, -108, 'ele2'); [a.fill(f'M{g*334-24},8V-196H{g*334+24}V8Z', 'sand2').fill(f'M{g*334+6},8V-196H{g*334+24}V8Z', 'sand3', 0).fill(f'M{g*334-28},-190H{g*334+28}V-206H{g*334-28}Z', 'sand1').line(f'M{g*334-20},-150h40M{g*334-20},-60h40', .6) for g in (-1, 1)]
    a.fill('M-262,8L-248,-58H248L262,8Z', 'red_e1'); a.fill('M120,-58H248L262,8H130Z', 'red_e', 0); [box(a, x, -46, x + 15, -24, 'glow_paper', .6) for x in range(-226, 226, 25)]; a.line('M-258,-12H258', .7)
    def shell(x, w, h, g, back=False):                               # one leaf of the roof: a curved triangle with ribs that fan from its foot
        t, b = (x + g * w * .98, -58 - h), (x, -58); q = curve(b, (x - g * w * .06, -58 - h * .55), (x + g * w * .30, -58 - h * .94), t, n=20); p = curve(t, (x + g * w * .82, -58 - h * .62), (x + g * w * .74, -58 - h * .28), (x + g * w * .80, -58), n=20); a.poly([*q, *p], 'ag1' if not back else 'ag2', 1); a.poly([*p, *[(u - g * w * .13 * math.sin(k * 3.14), v) for k, (u, v) in zip(np.linspace(0, 1, 20), p[::-1])]], 'ag2' if not back else 'stone', 0); [a.line(path(curve((x + g * w * .12 * i, -58), (x + g * w * (.05 + .1 * i), -58 - h * .4), (x + g * w * (.34 + .07 * i), -58 - h * .74), (t[0] - g * w * .015 * (6 - i), t[1] + h * .03 * i), n=12)), .5) for i in range(1, 6)]
        a.poly([(t[0] - g * 2, t[1] + 6), *p[4:], (x + g * w * 1.05, -58)], 'glass1' if not back else 'teal', .8); a.line(f'M{t[0]:.0f},{t[1]+h*.3:.0f}L{x+g*w*.98:.0f},-58M{t[0]-g*w*.1:.0f},{t[1]+h*.5:.0f}L{x+g*w*.9:.0f},-58', .5)
    for q in ((60, 108, 170, 1, True), (-10, 118, 212, 1, True), (150, 78, 112, 1, True), (-196, 96, 150, 1), (-118, 124, 236, 1), (-30, 104, 172, 1), (44, 80, 112, 1), (236, 64, 86, -1)): shell(*q)
    for i, c in enumerate(('glow_opal1', 'glow_opal2', 'glow_opal3', 'glow_opal1', 'glow_opal3', 'glow_opal2')): x = -238 + 96 * i; a.poly([(x - 20, 10), (x - 13, -9), (x + 3, -18), (x + 17, -8), (x + 24, 10)], 'red_e2').poly([(x - 10, 3), (x - 5, -7), (x + 5, -10), (x + 13, 3)], c, .5)
    return a
part('australia', sails(), (0, 8)); part('red_cockatoo', Art().fill('M-34,4C-20,-12 -4,-8 0,0C8,-14 26,-16 38,-4C24,-2 14,4 6,10L0,24L-6,10C-14,6 -24,4 -34,4Z', 'dark').fill('M-4,12L0,28L5,12Z', 'red', .5).ell(4, -8, 6, 6, 'dark'), motion=[bob(1.1, .3, 5.3, 11.0), squash(.9, y=(.45, 1.1))])
family('red_earth', 'australia', 6, 3, 4, [('red_cockatoo', -250, -350, False, dict(scale=.9)), ('red_cockatoo', 270, -390, False, dict(scale=.7))], .9)
# ==== Madagascar: a house inside a giant baobab, with a rope ladder for the lemurs
def baobab_house():
    a = Art(); a.fill('M-190,10C-150,-6 -132,-40 -128,-90C-136,-190 -128,-300 -96,-374C-140,-400 -190,-410 -232,-444C-190,-440 -160,-436 -128,-424C-150,-452 -160,-474 -168,-506C-140,-476 -116,-452 -84,-430C-76,-462 -70,-494 -74,-530C-54,-498 -44,-462 -36,-432C-20,-464 -6,-500 4,-548C14,-506 20,-468 30,-434C46,-462 62,-494 84,-522C82,-486 78,-458 78,-430C110,-448 140,-470 170,-498C160,-466 146,-440 126,-420C160,-428 196,-430 232,-428C190,-404 140,-396 100,-374C132,-300 140,-190 130,-90C134,-40 154,-6 192,10Z', 'roo1')
    a.fill('M44,10C60,-120 60,-280 40,-420L78,-430L126,-420L100,-374C132,-300 140,-190 130,-90C134,-40 154,-6 192,10Z', 'roo', 0); r = random.Random(4); [a.line(f'M{x:.0f},{y:.0f}q{r.uniform(-5,5):.0f},{L/2:.0f} {r.uniform(-4,4):.0f},{L:.0f}', .55) for x, y, L in ((r.uniform(-104, 104), r.uniform(-350, -60), r.uniform(24, 70)) for _ in range(26))]
    arch(a, 0, 4, 78, 128, 'boot2', 1); arch(a, 0, 2, 60, 110, 'wood', .8); a.line('M-10,0V-106M10,0V-106', .6).ell(20, -50, 4, 4, 'gold', .6); lit(a, 0, -72, 24, 22, 1, 'boot2')
    for x, y, w, h in ((-62, -178, 40, 54), (52, -210, 44, 58), (-34, -286, 34, 44), (46, -322, 28, 36)): lit(a, x, y, w, h, 1, 'boot2'); a.line(f'M{x-w/2:.0f},{y-h*.45:.0f}h{w}', .5); a.fill(f'M{x-w/2-8:.0f},{y}h{w+16}l-5,10h{-w-6}Z', 'wood', .8); [flower(a, x + d, y - 4, 7, c, 5, 'gold') for d, c in ((-12, 'red'), (2, 'white'), (14, 'orange'))]
    a.fill('M-134,-128C-60,-112 60,-112 136,-128V-117C60,-100 -60,-100 -134,-117Z', 'wood').line('M-128,-128V-154M-100,-122V-148M-72,-118V-144M72,-118V-144M100,-122V-148M128,-128V-154M-130,-152C-110,-146 -90,-143 -70,-142M70,-142C90,-143 110,-146 130,-152', 1.8)
    a.fill('M84,-406V-452H112V-416Z', 'brick').fill('M80,-450H116V-460H80Z', 'brick2', .8)
    for x, y, w in ((-226, -452, 74), (-164, -512, 70), (-74, -540, 78), (6, -560, 84), (86, -532, 76), (170, -506, 72), (232, -438, 72), (-120, -456, 56), (46, -478, 54)): a.fill(path(blob(int(x) + 400, w * .62, w * .30, .13, 26, 7) + [x, y]) + 'Z', 'cham').fill(path(blob(int(x) + 500, w * .42, w * .15, .13, 22, 5) + [x - 5, y - 6]) + 'Z', 'cham1', 0)
    return a
part('madagascar', baobab_house(), (0, 8)); part('rope_ladder', Art().stroke('M-14,0V190M14,0V190', 'dry2', 4).stroke(''.join(f'M-20,{y}H20' for y in range(16, 190, 22)), 'wood', 6), motion=[bend(.06, 3.9, 1.3)], gust=True)
def lemur_hang():
    """A ring-tailed lemur that sits in the sun with its hands on its knees and lets its tail hang down."""
    a = Art(); c = through((0, -4), (-22, 22), (-2, 50), (28, 48), (42, 28), (30, 18), n=66); w = np.interp(np.linspace(0, 1, 66), [0, .2, .8, 1], [9, 12, 13, 8]); a.fill(taper(c, w), 'white', 1)
    [a.fill(taper(c[k:k + 5], w[k:k + 5]), 'dark', 0) for k in range(4, 62, 9)]
    a.fill('M-20,2C-27,-20 -18,-46 -6,-54H10C21,-46 28,-20 22,2C12,7 -10,7 -20,2Z', 'lem').fill('M10,-54C21,-46 28,-20 22,2L10,5C18,-14 16,-36 6,-54Z', 'lem2', 0).fill('M-9,2C-14,-18 -8,-38 1,-44C11,-38 16,-18 11,2C6,5 -4,5 -9,2Z', 'white', 0).line('M-4,-32l3,5M4,-34l3,5M-3,-20l3,5M5,-22l3,5', .4)
    a.ell(-17, -5, 11, 9.5, 'lem', .8).ell(19, -5, 11, 9.5, 'lem', .8).fill('M-17,-44C-28,-34 -30,-20 -23,-9L-14,-10C-20,-20 -18,-28 -10,-36ZM19,-44C30,-34 32,-20 25,-9L16,-10C22,-20 20,-28 12,-36Z', 'lem', .8).ell(-18, -8, 5.4, 3.6, 'dark', 0).ell(20, -8, 5.4, 3.6, 'dark', 0)
    a.fill('M-15,-72C-22,-80 -22,-92 -15,-96C-8,-94 -4,-86 -5,-78ZM17,-72C24,-80 24,-92 17,-96C10,-94 6,-86 7,-78Z', 'white', .8).fill('M-14,-78C-17,-83 -17,-88 -14,-91C-11,-88 -9,-84 -10,-79ZM16,-78C19,-83 19,-88 16,-91C13,-88 11,-84 12,-79Z', 'lem2', 0)
    a.fill('M1,-86C16,-87 23,-76 21,-66C18,-57 10,-53 1,-49C-8,-53 -16,-57 -19,-66C-21,-76 -14,-87 1,-86Z', 'white').fill('M1,-86C13,-86.6 20,-80 21,-71C14,-77 8,-78 1,-71C-6,-78 -12,-77 -19,-71C-18,-80 -11,-86.6 1,-86Z', 'lem', 0)
    a.fill('M-15,-68C-15,-75 -8,-76 -4,-71C-3,-66 -6,-62 -10,-62C-13,-63 -15,-65 -15,-68ZM17,-68C17,-75 10,-76 6,-71C5,-66 8,-62 12,-62C15,-63 17,-65 17,-68Z', 'dark', 0).ell(-9, -68, 3.5, 3.7, 'glow_sun', 0).ell(11, -68, 3.5, 3.7, 'glow_sun', 0).ell(-8.6, -68, 1.5, 2, 'dark', 0).ell(10.6, -68, 1.5, 2, 'dark', 0)
    return a.fill('M-3.6,-62C-2,-65 4,-65 5.6,-62C6,-57 4,-53 1,-51.6C-2,-53 -4,-57 -3.6,-62Z', 'dark', 0)
def puffs(P):
    """Smoke in one outline, with curls inside."""
    a = Art(); [a.ell(*q, 'steam', .8) for q in P]; [a.ell(x, y, u - .6, v - .6, 'steam', 0) for x, y, u, v in P]
    return a.line(''.join(f'M{x-u*.62:.0f},{y+v*.1:.0f}C{x-u*.6:.0f},{y-v*.62:.0f} {x+u*.5:.0f},{y-v*.66:.0f} {x+u*.5:.0f},{y-v*.02:.0f}C{x+u*.44:.0f},{y+v*.42:.0f} {x-u*.16:.0f},{y+v*.4:.0f} {x-u*.1:.0f},{y-v*.06:.0f}' for x, y, u, v in P if u > 11), .5)
part('lemur_sitting', lemur_hang(), motion=[squash(3.4, y=(.97, 1.03))]); part('chimney_smoke', puffs(((0, 0, 9, 9), (7, -14, 12, 11), (-1, -32, 15, 13), (11, -53, 18, 16))), motion=[bend(.22, 4.1, 1.3, .6), squash(4.7, y=(.9, 1.1))])
family('red_earth', 'madagascar', 4, 4, 9.6, [('chimney_smoke', 98, -464, True, {}), ('rope_ladder', -104, -124, False, dict(scale=.7)), ('lemur_sitting', 86, -148, False, dict(scale=.62)), ('lemur_sitting', -172, -424, False, dict(scale=.5, flip=True))], .95)
# ==== Botswana: a lodge on stilts over the pool where the hippos live
def lodge():
    a = Art(); [box(a, x - 8, -158, x + 8, 8, 'wood') for x in (-256, -180, -96, -10, 76, 152)]; a.line('M-256,-100L-180,-40M-180,-100L-256,-40M-10,-100L76,-40M76,-100L-10,-40', 1.4); box(a, -288, -168, 268, -148, 'wood'); [a.line(f'M{x},-166v16', .5) for x in range(-270, 262, 24)]
    box(a, -210, -268, 110, -168, 'clay1'); box(a, 40, -268, 110, -168, 'clay', 0); [lit(a, x, -192, 38, 50, 1, 'boot2', head=False) for x in (-172, -112, 72)]; arch(a, -24, -168, 74, 88, 'boot2'); arch(a, -24, -168, 60, 80, 'glow_paper', 0); a.fill('M-54,-168V-240C-46,-220 -46,-190 -40,-168ZM6,-168V-240C-2,-220 -2,-190 -8,-168Z', 'cream', .7)
    a.fill('M-262,-250C-220,-290 -180,-360 -150,-404C-90,-416 -10,-416 52,-404C84,-360 124,-290 166,-250C100,-262 -190,-262 -262,-250Z', 'dry').fill('M20,-408L52,-404C84,-360 124,-290 166,-250C130,-257 90,-259 66,-259C56,-310 40,-360 20,-408Z', 'dry2', 0); [a.line(f'M{x*.45-50:.0f},-400Q{x*.8-48:.0f},-320 {x-48:.0f},{-257 - 2*math.cos(x/70):.0f}', .45) for x in range(-190, 210, 17)]; a.fill('M-160,-396C-90,-408 -10,-408 62,-396L56,-420C-10,-432 -90,-432 -154,-420Z', 'dry1')
    a.stroke('M-284,-168V-214M-250,-168V-210M-284,-210H-212M130,-168V-210M180,-168V-210M230,-168V-210M262,-168V-214M112,-208H264', 'dark', 9).stroke('M-284,-168V-214M-250,-168V-210M-284,-210H-212M130,-168V-210M180,-168V-210M230,-168V-210M262,-168V-214M112,-208H264', 'wood', 5); a.fill('M268,-160L330,8H306L250,-152Z', 'wood').line('M276,-130h-18M286,-100h-18M296,-70h-18M306,-40h-18M316,-12h-18', 1.6)
    a.poly([(x, -20 - 3 * math.sin(x / 23)) for x in np.linspace(-310, 292, 60)] + [(300, 10), (-318, 10)], 'teal2').poly([(x, -20 - 3 * math.sin(x / 23)) for x in np.linspace(-310, 292, 60)] + [(x, -12 - 3 * math.sin(x / 23 + .4)) for x in np.linspace(292, -310, 60)], 'glow_teal', .4); [a.fill(taper([(x, y), (x + 24, y - 2), (x + 50, y)], [1, 4, 1]), 'sea3', 0) for x, y in ((-270, -4), (-150, 0), (-30, -5), (110, -2), (210, -6))]; return a
part('botswana', lodge(), (0, 8))
PAL.update(hip='#8f7888', hip1='#b39aa2', hip2='#62536c')
def hippo():
    """A hippo that has come up for air: its wide muzzle, eyes, ears and back above the water."""
    a = Art().fill('M-8,14C-4,-20 6,-40 32,-45C58,-44 76,-22 78,14Z', 'hip').fill('M52,-40C66,-32 76,-14 78,14H20C40,12 58,-6 52,-40Z', 'hip2', 0).fill('M14,-34C22,-41 34,-42 44,-39C34,-38 24,-35 14,-28Z', 'hip1', 0)
    a.fill('M-4,-38C-6,-52 4,-56 9,-52C12,-46 8,-40 2,-36Z', 'hip', .8).ell(4, -47, 2.6, 4, 'cu1', 0).fill('M-80,14C-88,0 -82,-18 -66,-20C-52,-20 -46,-27 -39,-38C-32,-47 -16,-48 -7,-41C6,-32 12,-10 11,14Z', 'hip')
    a.fill('M-80,14C-84,8 -84,0 -82,-5C-68,4 -52,2 -42,-4C-32,-8 -22,-4 -16,2C-10,6 -2,2 6,-14C10,-4 11,4 11,14Z', 'cu1', 0).fill('M-7,-41C6,-32 12,-10 11,14H-6C2,-4 2,-26 -7,-41Z', 'hip2', 0).line('M-82,-4C-68,5 -52,3 -42,-3C-32,-8 -24,-4 -19,3', .8)
    a.fill('M-76,-14C-79,-22 -70,-28 -64,-22C-62,-19 -62,-17 -63,-15ZM-61,-16C-62,-25 -52,-28 -48,-21C-47,-18 -48,-16 -50,-14Z', 'hip1', .7).ell(-70, -20, 2.6, 2, 'dark', 0).ell(-55, -20.5, 2.6, 2, 'dark', 0)
    a.fill('M-38,-36C-40,-48 -28,-54 -20,-48C-16,-43 -17,-38 -20,-34Z', 'hip1', .8).ell(-29, -42, 5, 4.6, 'white', .5).ell(-30, -41.6, 2.8, 3.4, 'dark', 0).fill('M-36,-43C-34,-50 -24,-50 -21,-43C-26,-46 -32,-46 -36,-43Z', 'hip', .4).fill('M-20,-42C-24,-54 -16,-60 -10,-57C-6,-51 -8,-44 -12,-40Z', 'hip', .8).ell(-14.6, -50, 2.8, 4.4, 'cu1', 0)
    a.line('M-72,-6v.1M-64,-3v.1M-56,-4v.1M-68,-10v.1M-58,-9v.1', 1.4).line('M40,-26C48,-24 54,-18 56,-10M30,-16C36,-14 40,-10 42,-4', .5)
    return a.fill('M-90,13C-50,4 50,4 88,13C76,24 -74,24 -90,13Z', 'glow_teal', .5).line('M-70,15C-40,10 -10,10 14,14M30,13C48,12 62,13 74,15', .5)
part('hippo', hippo(), motion=[bob(.02, .06, 4.7)]); part('hippo_bird', Art().stroke('M-2,0V-9M3,0V-9', 'red', 2).fill('M-14,-14C-6,-26 8,-26 14,-20L26,-18L15,-14C8,-6 -4,-6 -14,-14L-24,-10Z', 'wood').ell(11, -20, 1.7, 1.7, 'glow_sun', .4), motion=[bob(0, .06, 4.7), squash(1.6, y=(.94, 1.04))]); part('tea_steam_lamp', Art().line('M0,0V16', 1.2).fill('M-10,16H10L13,24H-13Z', 'iron2').ell(0, 36, 11, 13, 'glow_paper').fill('M-10,48H10L7,54H-7Z', 'iron2'), motion=[sway(4, 3.5)], gust=True)
family('red_earth', 'botswana', 5, 3, 15.4, [('hippo', -140, -16, False, dict(scale=.95, phase=.2)), ('hippo_bird', -110, -58, False, dict(phase=.2)), ('hippo', 150, -14, False, dict(scale=.62, flip=True, phase=.6)), ('tea_steam_lamp', -232, -255, False, {}), ('tea_steam_lamp', 142, -252, False, {})], .95)
# ==== Tanzania: the snowy mountain behind the plain, and a balloon at dawn
def elephant(a, x, y, s, flip=False):
    b = Art().fill('M-40,-2C-42,-18 -46,-30 -42,-46C-36,-62 -14,-68 8,-64C16,-74 34,-74 42,-62C48,-52 48,-40 46,-26C45,-14 46,-6 52,-2C46,2 40,0 38,-8C36,-20 37,-30 33,-36C28,-32 24,-30 22,-28L22,0H8L7,-20C-2,-17 -12,-17 -20,-20L-22,0H-36Z', 'crust', .8).fill('M14,-62C4,-56 4,-38 14,-32C24,-32 30,-44 28,-56C24,-62 18,-64 14,-62Z', 'rose4', .5).fill('M34,-36L46,-30L36,-31Z', 'ag1', .3).line('M-42,-46C-48,-38 -48,-30 -46,-24', .8); return a.add(b, x, y, s, flip)
def acacia(a, x, y, s, flip=False):
    b = Art().fill('M-5,5C-3,-20 -7,-34 -22,-54L-15,-56C-6,-46 0,-40 3,-32C7,-42 16,-50 28,-57L33,-52C18,-42 9,-24 7,5Z', 'boot2', .7).line('M-10,-44L-40,-56M12,-40L48,-55', 1.3)
    for u, v, w, c in ((34, -56, 36, 'cham2'), (-34, -58, 36, 'cham2'), (2, -68, 50, 'cham')): b.fill(f'M{-w+u},{v}C{u-w*.9:.0f},{v-10} {u-w*.6:.0f},{v-9} {u-w*.5:.0f},{v-11}C{u-w*.3:.0f},{v-19} {u+w*.1:.0f},{v-18} {u+w*.2:.0f},{v-13}C{u+w*.5:.0f},{v-17} {u+w*.8:.0f},{v-10} {u+w},{v}C{u+w*.4:.0f},{v+4} {u-w*.4:.0f},{v+4} {u-w},{v}Z', c, .7).line(''.join(f'M{u+w*k:.0f},{v-1}v-4' for k in (-.6, -.25, .1, .45, .7)), .4)
    return a.add(b, x, y, s, flip)
def kibo():
    """Kilimanjaro at dawn, red as the famous print of Fuji, with ice on its flat top, a band of cloud, and elephants on the plain."""
    a = Art(); r = random.Random(2); L = through((-372, 8), (-300, -52), (-214, -110), (-150, -184), (-104, -246), (-66, -272), n=60); R = through((74, -268), (112, -240), (170, -164), (236, -100), (310, -44), (380, 8), n=60); top = through((-66, -272), (-36, -278), (-8, -268), (26, -280), (74, -268), n=20)
    a.poly([*L, *top, *R], 'farred1').poly([*R, (150, 8), (128, -60), (112, -140), (94, -210)], 'rose4', 0)
    h = lambda x: np.interp(x, [p[0] for p in [*L, *top, *R]], [p[1] for p in [*L, *top, *R]])
    for i, k in enumerate(np.linspace(-1, 1, 15)):                                                               # ridges that run down from the ice and spread
        x0, y0 = 4 + k * 92, h(4 + k * 92) + 34 + 20 * (i % 2); x1 = 4 + k * (226 + 20 * (i % 3)); q = through((x0, y0), (x0 + (x1 - x0) * .32, y0 + 48), (x1, h(x1) + (178 if abs(k) < .7 else 60) * (1 - abs(k) * .5)), n=20); a.fill(taper(q, np.interp(np.linspace(0, 1, 20), [0, .4, 1], [1, 5.5, 1])), 'crust' if k > .25 else 'rose4', 0)
    lo, X = [], np.linspace(-128, 142, 160)                                                                      # the ice: tongues of every length
    tips = [(-116, 26, 10), (-94, 62, 12), (-70, 36, 11), (-46, 88, 13), (-20, 48, 11), (4, 104, 14), (30, 56, 12), (54, 92, 12), (78, 50, 11), (102, 74, 12), (126, 24, 10)]
    for x in X: lo.append((x, h(x) + 13 + max(d * max(0, 1 - ((x - c) / w) ** 2) ** .8 for c, d, w in tips)))
    a.poly([*[(x, h(x)) for x in X], *lo[::-1]], 'snow', .9); E = [(x, y) for x, y in lo if x > 62]; a.poly([*[(x, h(x) + 2) for x, _ in E], *[(x, y - 1) for x, y in E[::-1]]], 'ag2', 0); a.line(''.join(f'M{c:.0f},{h(c)+16:.0f}q{c*.04:.0f},{d*.3:.0f} {c*.05:.0f},{d*.6:.0f}' for c, d, w in tips if d > 45), .4)
    for x, y, w, rows in ((-196, -84, 96, ((0, 1.), (.34, .8))), (214, -98, 100, ((0, .9), (-.3, 1.))), (36, -74, 74, ((0, 1.), (.36, .7)))):   # flat clouds with round ends
        for l in (.7, 0):
            for k, (dx, q) in enumerate(rows): u, v, e = x + dx * w, y + k * 17, 9.5 if l else 8.9; a.fill(f'M{u-q*w:.0f},{v-e:.1f}H{u+q*w:.0f}a{e},{e} 0 0,1 0,{2*e}H{u-q*w:.0f}a{e},{e} 0 0,1 0,{-2*e}Z', 'ag1', l)
        a.line(f'M{x-w*.7:.0f},{y-3}h{w*.9:.0f}', .4)
    a.poly([(-376, 10), *[(x, -37 - 9 * math.sin(x / 90) - 4 * math.sin(x / 31)) for x in np.linspace(-366, 372, 60)], (384, 10)], 'dry'); [a.line(f'M{x:.0f},{y:.0f}l-3,-8m6,8l1,-10m2,10l5,-7', .5) for x, y in ((r.uniform(-340, 350), r.uniform(-27, -22)) for _ in range(20))]
    elephant(a, -148, -20, .56); elephant(a, -98, -18, .30); elephant(a, 78, -19, .48, True); acacia(a, -262, -24, .98); acacia(a, 206, -24, 1.12, True); acacia(a, 292, -28, .62)
    a.poly([(-384, 10), *[(x, -13 - 6 * math.sin(x / 60 + 1)) for x in np.linspace(-374, 380, 60)], (392, 10)], 'red_e1'); [a.line(f'M{x:.0f},{r.uniform(-4, 4):.0f}h{r.uniform(14, 40):.0f}', .5) for x in np.linspace(-340, 320, 13)]
    return a
part('tanzania', kibo(), (0, 8))
def balloon():
    a = Art().line('M-26,-50L-46,-104M26,-50L46,-104M-12,-50L-18,-108M12,-50L18,-108', 1.1); full = 'M0,-330C-86,-330 -122,-268 -116,-214C-110,-162 -66,-136 -44,-98H44C66,-136 110,-162 116,-214C122,-268 86,-330 0,-330Z'; a.fill(full, 'red')
    for i, c in enumerate(('gold', 'white', 'coat', 'white', 'gold')): u, v = -.84 + .336 * i, -.84 + .336 * (i + 1); a.fill(f'M0,-330C{86*u:.0f},-330 {122*u:.0f},-268 {116*u:.0f},-214C{110*u:.0f},-162 {66*u:.0f},-136 {44*u:.0f},-98H{44*v:.0f}C{66*v:.0f},-136 {110*v:.0f},-162 {116*v:.0f},-214C{122*v:.0f},-268 {86*v:.0f},-330 0,-330Z', c, .6)
    [a.fill(f'M{x-12},{-204+abs(x)*.10:.0f}l12,-20l12,20l-12,20Z', c, .5) for x, c in ((-84, 'red'), (-46, 'red'), (0, 'gold'), (46, 'red'), (84, 'red'))]; a.fill('M-46,-104H46V-92H-46Z', 'boot2'); a.fill('M-8,-62C-14,-78 -4,-86 0,-98C4,-86 14,-78 8,-62Z', 'glow_hot', .6)
    a.fill('M-32,-54H32L27,-2H-27Z', 'dry').fill('M8,-54H32L27,-2H10Z', 'dry2', 0).fill('M-35,-58H35V-48H-35Z', 'boot2').line('M-30,-34H30M-29,-18H29M-14,-48V-3M0,-48V-3M14,-48V-3', .5); return a
part('balloon', balloon(), (0, -210), motion=[bob(.34, .22, 6.7, 11.3), sway(2.2, 5.9)], gust=True)
family('red_earth', 'tanzania', 6, 4, 21.8, [('balloon', 176, -352, False, dict(scale=.74)), ('balloon', -214, -300, True, dict(scale=.34))], .9)
done('red_earth', 'MarksRedEarth')

# ==== 5 Edge of the Sea: Ireland, the old passage mound that lets one beam of winter sun in
def passage_mound():
    a = Art(); a.fill('M-352,8C-330,-90 -240,-186 -100,-208C-40,-216 40,-216 100,-208C240,-186 330,-90 352,8Z', 'leaf'); a.fill('M100,-208C240,-186 330,-90 352,8H210C220,-90 170,-170 100,-208Z', 'pine', 0); a.fill('M-300,-60C-220,-170 -110,-196 0,-198C-120,-176 -210,-130 -262,-50Z', 'leaf2', 0)
    a.fill('M-318,4V-66C-250,-104 -160,-124 -84,-128V4ZM318,4V-66C250,-104 160,-124 84,-128V4Z', 'marb1'); r = random.Random(6)
    for g in (-1, 1): [a.ell(g * x, y, r.uniform(8, 12), r.uniform(6, 8), r.choice(('white', 'marb1', 'marb2', 'marb1', 'stone')), .5) for y in range(-8, -118, -14) for x in range(96, 316, 21) if y > -122 + (x - 84) * .24 + 6]
    a.fill('M-84,4V-138C-74,-150 -60,-152 -44,-152H44C60,-152 74,-150 84,-138V4Z', 'stone2'); box(a, -42, -100, 42, 0, 'dark'); a.fill('M-32,0L-16,-92H16L32,0Z', 'glow_core', 0); a.fill('M-58,0V-104H-34L-38,0ZM58,0V-104H34L38,0Z', 'marb3').fill('M-68,-100L-60,-118H60L68,-100Z', 'marb3'); box(a, -32, -142, 32, -122, 'dark'); a.fill('M-24,-122L-20,-138H20L24,-122Z', 'glow_core', 0).fill('M-42,-140H42L36,-152H-36Z', 'marb3', .8)
    a.fill('M-96,10C-104,-30 -86,-46 -40,-48H40C86,-46 104,-30 96,10Z', 'marb2')
    for x, q in ((-58, 1), (-14, -1), (32, 1), (68, -1)): t = np.linspace(0, 6.283 * 1.9, 46); w = (22 if abs(x) < 50 else 17) * t / t[-1]; a.stroke(path(np.c_[x + q * w * np.cos(t), -20 + w * .86 * np.sin(t)]), 'stone2', 3)
    return a
part('ireland', passage_mound(), (0, 8)); part('winter_beam', Art().fill('M-12,0L-150,200H150L12,0Z', 'glow_core', 0), fade=('y', 0, .38), motion=[sway(1.4, 11)])
def thorn(): a = Art().fill(taper(curve((0, 6), (-10, -50), (16, -80), (34, -118)), np.linspace(16, 5, 24)), 'bark').fill(taper(curve((4, -62), (-6, -90), (-24, -104), (-40, -112), n=16), np.linspace(8, 3, 16)), 'bark'); r = random.Random(3); [a.fill(path(blob(i + 60, 27, 18, .16, 22, 6) + [x, y]) + 'Z', c, .7) for i, (x, y, c) in enumerate(((34, -114, 'pine'), (62, -124, 'leaf'), (6, -128, 'leaf'), (34, -142, 'leaf2'), (-38, -116, 'leaf'), (-14, -140, 'leaf2'), (78, -108, 'leaf2')))]; [a.ell(r.uniform(-50, 90), r.uniform(-150, -100), 3, 3, 'white', 0) for _ in range(22)]; return a
part('fairy_thorn', thorn(), motion=[sway(1.2, 4.9)], gust=True); part('thorn_ribbon', Art().fill('M-3,0C-10,14 2,26 -5,42H3C10,26 -2,14 4,0Z', 'red', .7), motion=[bend(.10, 1.8, 1.3, .6)], gust=True)
family('edge_of_the_sea', 'ireland', 5, 3, 4, [('winter_beam', 0, -138, False, dict(scale=.6)), ('fairy_thorn', 214, -150, True, dict(scale=.9)), ('thorn_ribbon', 214 + 26, -256, False, dict(scale=.7)), ('thorn_ribbon', 214 + 50, -250, False, dict(scale=.6))], .95)
# ==== Scotland: a steam train that crosses a curved line of arches
def viaduct():
    a = Art(); a.fill('M-420,8C-400,-60 -350,-110 -300,-120L-280,8ZM420,8C400,-60 350,-110 300,-120L280,8Z', 'leaf').fill('M-420,8C-404,-40 -370,-70 -340,-84C-352,-50 -350,-20 -346,8ZM420,8C404,-40 370,-70 340,-84C352,-50 350,-20 346,8Z', 'am2', .8)
    n = 7; w = 560 / n; q = w / 2 - 12; mid = [-280 + w * (i + .5) for i in range(n)]          # the arches are open, so that the distance shows through
    a.fill('M-290,-286H290V8H-290Z' + ''.join(f'M{x+q:.1f},4V{-254+q:.1f}A{q:.1f},{q:.1f} 0 0,0 {x-q:.1f},{-254+q:.1f}V4Z' for x in mid), 'marb2')
    for i in range(n):
        x = -280 + w * (i + .5); a.fill(f'M{x-q:.1f},4V{-254+q:.1f}A{q:.1f},{q:.1f} 0 0,1 {x:.1f},-254C{x-q*.5:.1f},-246 {x-q+9:.1f},{-250+q:.1f} {x-q+9:.1f},{-240+q:.1f}V4Z', 'stone2', .5); [a.line(f'M{x + (w/2-12)*math.cos(t):.1f},{-254 + (w/2-12) + -(w/2-12)*math.sin(t):.1f}L{x + (w/2-3)*math.cos(t):.1f},{-254 + (w/2-12) - (w/2-3)*math.sin(t):.1f}', .6) for t in np.linspace(.2, 2.94, 9)]
        for y in range(-200, 6, 25): a.line(f'M{x+w/2-11:.0f},{y}h{10 + 6 * (y % 2)}', .5)
        a.poly([(x - w / 2 + 12, 10), (x - w / 2 + 12, -10 - 7 * (i % 2)), (x, -18), (x + w / 2 - 12, -8), (x + w / 2 - 12, 10)], 'leaf2', .6)
    box(a, -300, -300, 300, -284, 'marb1'); box(a, -304, -318, 304, -300, 'marb2'); [a.line(f'M{x},-316v14', .5) for x in range(-280, 300, 26)]; return a
part('scotland', viaduct(), (0, 8))
def engine():
    a = Art(); box(a, -88, -40, 84, -20, 'dark'); a.fill('M-30,-40V-84H66C78,-84 82,-74 82,-62V-40Z', 'pine').fill('M-88,-40V-104H-30V-40Z', 'pine'); lit(a, -60, -62, 28, 28, 0, 'gold', head=False); a.fill('M-96,-104H-22L-28,-114H-90Z', 'red2').fill('M52,-84L48,-116H72L68,-84Z', 'dark').fill('M44,-116H76V-124H44Z', 'brass').fill('M4,-84C4,-100 26,-100 26,-84Z', 'brass').ell(82, -62, 5, 13, 'brass').line('M-10,-84V-40M20,-84V-40M50,-84V-40', .9).fill('M84,-24L104,-14V-8H78V-24Z', 'red'); return a.fill('M-88,-46H82V-40H-88Z', 'red', .6)
def coach(): a = Art(); box(a, -70, -100, 70, -24, 'silk'); a.fill('M-74,-100C-60,-116 60,-116 74,-100Z', 'cream2'); box(a, -70, -94, 70, -58, 'cream', .6); [lit(a, x, -62, 24, 26, 0, 'silk2', head=False) for x in (-46, -15, 16, 47)]; box(a, -70, -24, 70, -16, 'dark'); return a.fill('M-84,-26H-68V-20H-84Z', 'dark', .5)
def wheel_(R): a = Art().ell(0, 0, R, R, 'red').ell(0, 0, R * .74, R * .74, 'cream2', .5); [a.fill(taper([(0, 0), (R * .82 * math.cos(t), R * .82 * math.sin(t))], [3.4, 3]), 'red2', 0) for t in np.arange(0, 6.2, 1.047)]; return a.ell(0, 0, R * .22, R * .22, 'dark', .5)
part('train_engine', engine(), motion=[bob(.8, 0, 26)]); part('train_coach', coach(), motion=[bob(0, .006, .83)]); part('train_wheel', wheel_(17), motion=[sway(470, 26)]); part('train_steam', puffs(((0, 0, 13, 12), (-22, -14, 18, 16), (-52, -24, 24, 20), (-90, -30, 27, 21), (-126, -29, 20, 15))), motion=[bend(.14, 1.9, 1.2, 1.1, 'x'), squash(1.3, x=(.94, 1.05), y=(.92, 1.08))])
def ride(L, x0, y, s):
    """A train that keeps its shape: the engine shunts slowly to and fro, and everything else rides on the engine."""
    u = s / UNIT; g = 'train'; place(L, 'train_steam', x0 + 60 * u, y - 128 * u, scale=s, parent=g); place(L, 'train_engine', x0, y, scale=s, tag=g, phase=0)
    for i, x in enumerate((-172, -330)): place(L, 'train_coach', x0 + x * u, y, scale=s, parent=g)
    for x in (-62, -20, 22, 64, -214, -130, -372, -288): place(L, 'train_wheel', x0 + x * u, y - 17 * u, scale=s * (1 if x > -70 else .8), parent=g, phase=0)
family('edge_of_the_sea', 'scotland', 6, 4, 11, [])
# ==== Rapa Nui: a row of stone giants who look inland, with topknots of red stone
def ahu():
    a = Art(); a.fill('M-330,8L-312,-52H312L330,8Z', 'stone2'); r = random.Random(9); x = -308
    while x < 300: w = r.uniform(26, 58); a.fill(path(blob(int(x) + 900, w * .5, 13, .08, 20, 5) + [x + w / 2, -38]) + 'Z', r.choice(('stone', 'moai', 'marb3')), .7).fill(path(blob(int(x) + 700, w * .5, 13, .08, 20, 5) + [x + w / 2 - 7, -12]) + 'Z', r.choice(('stone', 'moai', 'marb3')), .7); x += w
    a.fill('M-318,-50H318V-62H-318Z', 'moai1')
    def giant(x, s, hat, eyes):
        k = Art(); k.fill('M-50,0C-58,-60 -60,-120 -44,-150H44C60,-120 58,-60 50,0Z', 'moai').fill('M16,0C24,-60 22,-120 12,-150H44C60,-120 58,-60 50,0Z', 'moai2', 0).line('M-46,-128C-54,-80 -50,-40 -38,-22M46,-128C54,-80 50,-40 38,-22M-32,-14C-14,-22 14,-22 32,-14M-36,-22q10,-6 20,2M36,-22q-10,-6 -20,2', 1)
        k.fill('M-40,-146C-48,-190 -46,-250 -38,-284H38C46,-250 48,-190 40,-146C22,-132 -22,-132 -40,-146Z', 'moai').fill('M14,-138C24,-180 26,-240 20,-284H38C46,-250 48,-190 40,-146C34,-140 24,-138 14,-138Z', 'moai2', 0); k.fill('M-42,-262C-20,-272 20,-272 42,-262L38,-240C20,-250 -20,-250 -38,-240Z', 'moai1', .9); k.fill('M-9,-252C-12,-220 -18,-200 -20,-188C-8,-180 8,-180 20,-188C18,-200 12,-220 9,-252Z', 'moai1', .9); k.fill('M-24,-168C-10,-176 10,-176 24,-168C10,-160 -10,-160 -24,-168Z', 'moai2', .8)
        [k.fill(f'M{g*12},-236C{g*18},-246 {g*30},-246 {g*34},-236C{g*28},-228 {g*18},-228 {g*12},-236Z', 'white' if eyes else 'moai2', .8) for g in (-1, 1)]; [k.ell(g * 23, -237, 5, 5.4, 'scoria', .4) for g in (-1, 1) if eyes]; k.fill('M-40,-250C-54,-250 -54,-180 -42,-172ZM40,-250C54,-250 54,-180 42,-172Z', 'moai', .8)
        if hat: k.fill('M-44,-282C-50,-300 -46,-322 -34,-326H34C46,-322 50,-300 44,-282C20,-276 -20,-276 -44,-282Z', 'scoria').fill('M12,-279C20,-296 18,-316 12,-326H34C46,-322 50,-300 44,-282C34,-280 24,-279 12,-279Z', 'cow2', 0).fill('M-18,-326C-18,-342 18,-342 18,-326Z', 'scoria')
        a.add(k, x, -60, s)
    for q in ((-246, .86, False, False), (-124, 1.0, True, False), (6, 1.12, True, True), (138, .98, True, False), (252, .80, False, False)): giant(*q)
    return a.fill('M-346,10C-330,-10 -300,-14 -280,-8C-262,-20 -240,-10 -226,10ZM346,10C330,-12 300,-10 284,-4C270,-14 250,-6 240,10Z', 'leaf')
part('rapa_nui', ahu(), (0, 8))
part('sea_tern', Art().fill('M-46,-18C-30,-28 -12,-16 0,-2C12,-16 30,-28 46,-18C30,-14 16,-2 8,8L2,24L-3,12L-9,8C-16,-2 -30,-14 -46,-18Z', 'white').ell(0, -4, 6, 6, 'dark', .5), motion=[bob(1.2, .3, 4.9, 12.7), squash(1.1, y=(.55, 1.1))])
family('edge_of_the_sea', 'rapa_nui', 5, 3, 18, [('sea_tern', -150, -400, True, dict(scale=.7)), ('sea_tern', 70, -440, True, dict(scale=.55))], .95)
# ==== Chile: painted houses that climb a hill, and the little cable car between them
def hill_town():
    a = Art(); a.fill('M-310,8C-300,-90 -260,-190 -190,-262C-120,-330 -10,-400 100,-430C190,-440 286,-430 304,-380C326,-250 328,-90 318,8Z', 'cow2'); r = random.Random(12)
    def home(x, y, w, h, c, roof, kind): 
        box(a, x, y - h, x + w, y, c); [a.line(f'M{x+2},{v:.0f}h{w-4}', .3) for v in np.arange(y - h + 9, y - 2, 9)]
        if kind == 0: a.fill(f'M{x-7},{y-h+2}L{x+w/2:.0f},{y-h-28}L{x+w+7},{y-h+2}Z', roof)
        elif kind == 1: a.fill(f'M{x-6},{y-h+2}L{x},{y-h-15}H{x+w}L{x+w+6},{y-h+2}Z', roof)
        else: a.fill(f'M{x-6},{y-h+2}L{x+w+6},{y-h-20}V{y-h+2}Z', roof)
        n = max(1, int(w / 27)); [lit(a, x + w * (i + .5) / n, y - 10 - 32 * j, 13, 18, 1, 'cream', head=False) for i in range(n) for j in range(max(1, int(h / 38))) if r.random() < .86]
    C = ('teal', 'gold', 'coral', 'pinkf', 'glass4', 'cham1', 'red', 'cream', 'orange', 'glass1'); R_ = ('red2', 'sea1', 'cow2', 'shell3')
    for j, (y, x0, x1) in enumerate(((-392, 40, 280), (-316, -90, 300), (-238, -186, 300), (-158, -248, 300), (-78, -284, 300), (6, -302, 300))):
        x = x0; i = j
        while x < x1 - 34:
            w = r.uniform(48, 74); w = min(w, x1 - x)
            home(x, y, w - 4, r.uniform(46, 66), C[(i * 3 + j) % 10], R_[(i + j) % 4], r.randrange(3))
            x += w; i += 1
    # the slope for the car: a straight track with ties, from the foot up to the station
    p, q = np.array([-120, 6]), np.array([168, -410]); d = (q - p) / np.hypot(*(q - p)); m = np.array([-d[1], d[0]]); a.poly([p + m * 30, q + m * 30, q - m * 30, p - m * 30], 'shell3', 1); [a.fill(taper([p + d * k + m * 24, p + d * k - m * 24], [6, 6]), 'wood', .5) for k in range(10, 500, 17)]; [a.fill(taper([p + m * g, q + m * g], [5, 5]), 'iron1', .6) for g in (-14, 14)]
    box(a, 126, -474, 236, -404, 'cream'); a.fill('M116,-472L181,-506L246,-472Z', 'red'); arch(a, 168, -404, 56, 58, 'dark'); lit(a, 214, -420, 20, 26, 1, 'red2', head=False); box(a, -176, -56, -88, 8, 'cream'); a.fill('M-186,-54L-132,-84L-78,-54Z', 'red'); arch(a, -126, 8, 54, 52, 'dark'); return a.fill('M-320,10C-240,-6 200,-6 312,10Z', 'marb2')
part('chile', hill_town(), (0, 8))
def cablecar(): a = Art(); a.fill('M-34,14L26,14V-6L-34,14Z', 'iron2'); box(a, -36, -66, 36, 0, 'red'); box(a, -36, -20, 36, 0, 'gold', .7); [lit(a, x, -24, 17, 28, 0, 'cream', head=False) for x in (-23, 0, 23)]; a.fill('M-42,-64H42L36,-76H-36Z', 'cream2'); return a.ell(-20, 6, 6, 6, 'dark').ell(20, 0, 6, 6, 'dark')
part('cable_car', cablecar(), (0, -30), motion=[bob(0, -1.0, 23)])
# The car climbs at a slant: a weight hidden behind the hill moves sideways, and the car rides on it and only moves up and down.
part('cable_weight', Art().ell(0, 0, 12, 12, 'iron2'), motion=[bob(.692, 0, 23)])
part('washing', Art().line('M-70,0Q0,16 70,0', 1).fill('M-52,5h22v30h-22ZM18,8h26l-4,30h-18Z', 'cream', .8).fill('M-20,9h28l4,8l-8,4v18h-20v-18l-8,-4Z', 'teal', .8), motion=[bend(.05, 2.3, 1.2, .5)], gust=True)
family('edge_of_the_sea', 'chile', 5, 4, 24.4, [('cable_weight', 24, -202, True, dict(scale=.7, phase=0, tag='cable')), ('washing', -190, -186, False, dict(scale=.55)), ('washing', 238, -268, False, dict(scale=.5))], .95)
# ==== Italy: the leaning tower by a broken ring of arches, half under water
def ruins():
    a = Art(); sh = [(-330, -330), (-300, -352), (-60, -360), (-40, -338), (-22, -262), (10, -248), (30, -176), (74, -160), (96, -92), (130, -70), (140, 8), (-336, 8)]; a.poly(sh, 'marb1'); a.poly([(-330, -330), (-300, -352), (-250, -354), (-258, 8), (-336, 8)], 'marb2', 0)
    top = lambda x: np.interp(x, [q[0] for q in sh[1:-2]], [q[1] for q in sh[1:-2]])
    for y, h in ((-8, 88), (-112, 88), (-216, 84)):
        [arch(a, x, y, 38, h - 14, 'shell3', .9) and arch(a, x + 4, y, 28, h - 20, 'dark', 0) for x in range(-300, 130, 56) if top(x + 24) < y - h + 6]; [a.fill(f'M{x-5},{y+2}V{y-h+4}H{x+5}V{y+2}Z', 'white', .6) for x in range(-272, 130, 56) if top(x + 8) < y - h - 2]; X = [x for x in range(-334, 140, 4) if top(x) < y - h - 8 or x < -300]; box(a, min(X), y - h - 10, max(X), y - h + 2, 'white', .8)
    [box(a, x - 8, -334, x + 8, -318, 'shell3', .6) for x in range(-292, -50, 40)]; r = random.Random(4); [a.fill(path(blob(i + 30, 26, 11, .2, 20, 6) + [x, y]) + 'Z', c, .7) for i, (x, y, c) in enumerate(((-26, -264, 'leaf2'), (24, -186, 'leaf'), (92, -98, 'leaf2'), (-210, -356, 'leaf')))]
    t = Art(); W = 62; box(t, -W - 9, -34, W + 9, 0, 'marb2')
    for j in range(7):
        y = -34 - 62 * j; w = W - 1.2 * j - (14 if j == 6 else 0); box(t, -w, y - 62, w, y, 'white'); t.fill(f'M{w*.36:.0f},{y-62}H{w:.0f}V{y}H{w*.36:.0f}Z', 'marb2', 0); [arch(t, x, y - 4, 13, 44, 'marb3' if j else 'marb2', .6) for x in np.linspace(-w + 10, w - 10, 7 if j < 6 else 5)]; box(t, -w - 6, y - 66, w + 6, y - 59, 'marb1', .8)
    t.fill('M-40,-468H40V-478H-40Z', 'marb1', .8); a.add(t, 226, 0, 1, False, 5.5); a.fill('M-344,10L-336,-14C-260,-22 -150,-10 -60,-16C60,-24 200,-8 330,-18L340,10Z', 'sand2'); [a.poly([(x - 20, 6), (x - 15, -h), (x + 13, -h - 4), (x + 19, 6)], 'marb1') for x, h in ((108, 24), (152, 16), (-70, 14))]; return a
def roman_cat():
    """One of the cats that live in the ruins: a ginger tabby with a white bib, half asleep."""
    a = Art(); t = through((14, -5), (-14, 4), (-38, 0), (-40, -18), (-32, -28), n=40)
    a.fill('M-23,0C-31,-20 -22,-38 -8,-46H12C22,-36 28,-16 24,0C14,4 -14,4 -23,0Z', 'orange').fill('M12,-46C22,-36 28,-16 24,0L12,2C18,-14 16,-32 6,-46Z', 'cu2', 0).fill('M-5,-44C-10,-30 -7,-16 0,-8C9,-16 13,-30 9,-44Z', 'white', 0)
    a.fill(taper([(-20, -36), (-15, -32), (-11, -32)], [1, 5, 1]), 'cu3', 0).fill(taper([(-25, -26), (-18, -22), (-12, -23)], [1, 5, 1]), 'cu3', 0).fill(taper([(-27, -15), (-19, -12), (-13, -14)], [1, 5, 1]), 'cu3', 0)
    a.fill(taper(t, np.interp(np.linspace(0, 1, 40), [0, .7, 1], [9, 9, 6])), 'orange', .9); [a.fill(taper(t[k:k + 4], [9.4] * 4), 'cu3', 0) for k in (14, 21, 28)]; a.ell(-3, -1, 6, 4.4, 'white', .7).ell(9, -1, 6, 4.4, 'white', .7)
    a.fill('M-13,-56L-13,-74L0,-65ZM17,-56L18,-74L5,-65Z', 'orange', .9).fill('M-10.4,-62L-10.4,-69L-4,-64ZM14.6,-62L15.4,-69L9,-64Z', 'cu1', 0).fill('M2.6,-67C14,-67 20,-59 19,-52C18,-43 11,-39 2.6,-39C-6,-39 -13,-43 -14,-52C-15,-59 -9,-67 2.6,-67Z', 'orange')
    a.fill('M2.6,-54C6,-50 14,-50 15,-46C12,-41 8,-39.6 2.6,-39.6C-3,-39.6 -7,-41 -10,-46C-9,-50 -1,-50 2.6,-54Z', 'white', 0).fill('M-1,-66L0,-59L1.4,-66ZM4,-66L5.2,-59L6.4,-66Z', 'cu3', 0).fill('M.6,-49H4.6L2.6,-46.6Z', 'red', 0)
    return a.line('M-8,-53.6C-6,-51.6 -3.6,-51.6 -2,-53.6M7.4,-53.6C9,-51.6 11.6,-51.6 13.4,-53.6', .95).line('M2.6,-46.6C2,-44 -1,-43.6 -2.4,-45M2.6,-46.6C3.2,-44 6.2,-43.6 7.6,-45M-8,-46L-18,-48M-8,-44L-17,-43M13,-46L23,-48M13,-44L22,-43', .45)
part('italy', ruins(), (0, 8)); part('ruin_cat', roman_cat(), motion=[squash(3.7, y=(.97, 1.03))]); part('ivy_fall', Art().add(leaf(leaf(leaf(leaf(leaf(Art().stroke('M0,0C-8,30 8,60 0,104', 'pine', 3), (0, 14), (12, 14), (24, 22), 12, 'leaf'), (-2, 32), (-14, 32), (-24, 42), 12, 'leaf2'), (2, 52), (14, 52), (24, 62), 12, 'leaf'), (2, 72), (-10, 72), (-20, 82), 11, 'leaf2'), (0, 98), (4, 108), (2, 122), 11, 'leaf'), 0, 0), motion=[bend(.10, 4.1, 1.4, .5)], gust=True)
family('edge_of_the_sea', 'italy', 6, 4, 31.4, [('ruin_cat', 72, -160, False, dict(scale=.72)), ('ivy_fall', -26, -260, False, dict(scale=.8)), ('ivy_fall', -196, -352, False, dict(scale=.8)), ('ivy_fall', -166, -352, False, dict(scale=.6))], .95)
S = 'marks_edge_of_the_sea'; ride(S, 11.45, -2.262, .8)
place(S, 'cable_car', 24.4 + 24 * .95 / UNIT, -202 * .95 / UNIT, scale=.665, parent='cable', phase=.75)
done('edge_of_the_sea', 'MarksEdgeOfTheSea')
