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
def lemur_hang(): return Art().stroke('M-2,-4C-6,20 10,40 30,42C48,44 52,28 40,24', 'dark', 12).stroke('M-2,-4C-6,20 10,40 30,42C48,44 52,28 40,24', 'white', 8).stroke('M-3,8l8,2M4,26l7,-6M18,38l4,-8M34,44l1,-8M48,36l-8,-3', 'dark', 4).fill('M-20,-4C-24,-40 -12,-56 4,-56C22,-54 26,-20 18,-2C8,4 -10,4 -20,-4Z', 'lem').ell(2, -66, 17, 15, 'white').ell(-12, -80, 6, 7, 'white').ell(16, -80, 6, 7, 'white').ell(-4, -68, 5, 6, 'dark', 0).ell(9, -68, 5, 6, 'dark', 0).ell(-4, -68, 2.4, 2.8, 'glow_sun', 0).ell(9, -68, 2.4, 2.8, 'glow_sun', 0).ell(3, -58, 3, 2.4, 'dark', 0)
part('lemur_sitting', lemur_hang(), motion=[squash(3.4, y=(.97, 1.03))]); part('chimney_smoke', Art().ell(0, 0, 9, 8, 'steam', .7).ell(8, -18, 12, 11, 'steam', .7).ell(-2, -40, 15, 13, 'steam', .7).ell(12, -64, 18, 15, 'steam', .7), motion=[bend(.22, 4.1, 1.3, .6), squash(4.7, y=(.9, 1.1))])
family('red_earth', 'madagascar', 4, 4, 9.6, [('chimney_smoke', 98, -464, True, {}), ('rope_ladder', -104, -124, False, dict(scale=.7)), ('lemur_sitting', 86, -148, False, dict(scale=.62)), ('lemur_sitting', -172, -424, False, dict(scale=.5, flip=True))], .95)
# ==== Botswana: a lodge on stilts over the pool where the hippos live
def lodge():
    a = Art(); [box(a, x - 8, -158, x + 8, 8, 'wood') for x in (-256, -180, -96, -10, 76, 152)]; a.line('M-256,-100L-180,-40M-180,-100L-256,-40M-10,-100L76,-40M76,-100L-10,-40', 1.4); box(a, -288, -168, 268, -148, 'wood'); [a.line(f'M{x},-166v16', .5) for x in range(-270, 262, 24)]
    box(a, -210, -268, 110, -168, 'clay1'); box(a, 40, -268, 110, -168, 'clay', 0); [lit(a, x, -192, 38, 50, 1, 'boot2', head=False) for x in (-172, -112, 72)]; arch(a, -24, -168, 74, 88, 'boot2'); arch(a, -24, -168, 60, 80, 'glow_paper', 0); a.fill('M-54,-168V-240C-46,-220 -46,-190 -40,-168ZM6,-168V-240C-2,-220 -2,-190 -8,-168Z', 'cream', .7)
    a.fill('M-262,-250C-220,-290 -180,-360 -150,-404C-90,-416 -10,-416 52,-404C84,-360 124,-290 166,-250C100,-262 -190,-262 -262,-250Z', 'dry').fill('M20,-408L52,-404C84,-360 124,-290 166,-250C130,-257 90,-259 66,-259C56,-310 40,-360 20,-408Z', 'dry2', 0); [a.line(f'M{x*.45-50:.0f},-400Q{x*.8-48:.0f},-320 {x-48:.0f},{-257 - 2*math.cos(x/70):.0f}', .45) for x in range(-190, 210, 17)]; a.fill('M-160,-396C-90,-408 -10,-408 62,-396L56,-420C-10,-432 -90,-432 -154,-420Z', 'dry1')
    a.stroke('M-284,-168V-214M-250,-168V-210M-284,-210H-212M130,-168V-210M180,-168V-210M230,-168V-210M262,-168V-214M112,-208H264', 'dark', 9).stroke('M-284,-168V-214M-250,-168V-210M-284,-210H-212M130,-168V-210M180,-168V-210M230,-168V-210M262,-168V-214M112,-208H264', 'wood', 5); a.fill('M268,-160L330,8H306L250,-152Z', 'wood').line('M276,-130h-18M286,-100h-18M296,-70h-18M306,-40h-18M316,-12h-18', 1.6)
    a.poly([(x, -20 - 3 * math.sin(x / 23)) for x in np.linspace(-310, 292, 60)] + [(300, 10), (-318, 10)], 'teal2').poly([(x, -20 - 3 * math.sin(x / 23)) for x in np.linspace(-310, 292, 60)] + [(x, -12 - 3 * math.sin(x / 23 + .4)) for x in np.linspace(292, -310, 60)], 'glow_teal', .4); [a.fill(taper([(x, y), (x + 24, y - 2), (x + 50, y)], [1, 4, 1]), 'sea3', 0) for x, y in ((-270, -4), (-150, 0), (-30, -5), (110, -2), (210, -6))]; return a
part('botswana', lodge(), (0, 8))
def hippo(): return Art().fill('M-70,14C-82,-14 -60,-44 -20,-46C30,-46 60,-36 66,-10L64,14Z', 'am1').fill('M-70,14C-76,-4 -66,-14 -46,-14C-34,-10 -30,2 -32,14Z', 'cu1', .7).ell(-60, -16, 5, 4, 'ele2', .5).ell(-46, -20, 5, 4, 'ele2', .5).ell(-12, -48, 9, 8, 'am1').ell(-13, -49, 3.4, 3.8, 'dark', 0).ell(14, -50, 8, 10, 'am1').ell(14, -50, 4, 6, 'cu1', 0).ell(40, -40, 7, 9, 'am1').fill('M-76,12C-40,4 40,4 72,12L70,20H-74Z', 'glow_teal', .5)
part('hippo', hippo(), motion=[bob(.02, .06, 4.7)]); part('hippo_bird', Art().stroke('M-2,0V-9M3,0V-9', 'red', 2).fill('M-14,-14C-6,-26 8,-26 14,-20L26,-18L15,-14C8,-6 -4,-6 -14,-14L-24,-10Z', 'wood').ell(11, -20, 1.7, 1.7, 'glow_sun', .4), motion=[bob(0, .06, 4.7), squash(1.6, y=(.94, 1.04))]); part('tea_steam_lamp', Art().line('M0,0V16', 1.2).fill('M-10,16H10L13,24H-13Z', 'iron2').ell(0, 36, 11, 13, 'glow_paper').fill('M-10,48H10L7,54H-7Z', 'iron2'), motion=[sway(4, 3.5)], gust=True)
family('red_earth', 'botswana', 5, 3, 15.4, [('hippo', -140, -16, False, dict(scale=.95, phase=.2)), ('hippo_bird', -110, -58, False, dict(phase=.2)), ('hippo', 150, -14, False, dict(scale=.62, flip=True, phase=.6)), ('tea_steam_lamp', -232, -255, False, {}), ('tea_steam_lamp', 142, -252, False, {})], .95)
# ==== Tanzania: the snowy mountain behind the plain, and a balloon at dawn
def kibo():
    a = Art(); T = [(-356, 8), (-300, -56), (-226, -112), (-150, -196), (-96, -256), (-60, -276), (-20, -270), (24, -282), (70, -268), (116, -226), (180, -146), (250, -86), (320, -40), (366, 8)]; a.fill(path(np.array(T)) + 'Z', 'farred1'); a.fill('M70,-268L116,-226L180,-146L250,-86L320,-40L366,8H150C130,-90 104,-180 70,-268Z', 'rose4', 0)
    a.fill('M-150,-196L-96,-256L-60,-276L-20,-270L24,-282L70,-268L116,-226L142,-194L120,-200L108,-168L88,-206L66,-150L44,-200L22,-172L4,-214L-18,-146L-38,-206L-62,-172L-78,-214L-104,-166L-118,-204Z', 'snow').fill('M70,-268L116,-226L142,-194L120,-200L108,-168L88,-206L82,-226Z', 'ag2', 0)
    r = random.Random(2); [a.line(f'M{x:.0f},{y:.0f}q{g*14:.0f},{L*.4:.0f} {g*30:.0f},{L:.0f}', .5) for x, y, g, L in ((-190, -130, -1, 44), (-130, -130, -.6, 60), (-70, -120, -.3, 60), (0, -120, .1, 64), (70, -118, .5, 60), (140, -120, .8, 50), (214, -84, 1, 40))]
    a.poly([(-372, 10), *[(x, -34 - 13 * math.sin(x / 74) - 6 * math.sin(x / 31)) for x in np.linspace(-360, 372, 60)], (384, 10)], 'dry'); a.poly([(-380, 10), *[(x, -13 - 7 * math.sin(x / 60 + 1)) for x in np.linspace(-370, 380, 60)], (392, 10)], 'red_e1')
    for x, y, s in ((-250, -28, .8), (-60, -34, .6), (196, -26, .9)): b = Art().fill('M-4,4C-2,-20 -6,-32 -18,-50L-12,-52C-4,-42 2,-38 4,-30C8,-40 14,-48 24,-54L28,-50C16,-40 8,-24 6,4Z', 'boot2').fill('M-62,-50C-44,-68 -10,-76 14,-74C44,-74 62,-62 70,-50C40,-56 -30,-58 -62,-50Z', 'cham2').fill('M-50,-54C-30,-68 0,-72 20,-70C10,-62 -24,-60 -50,-54Z', 'cham', 0); a.add(b, x, y, s)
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
part('train_engine', engine(), motion=[bob(.8, 0, 26)]); part('train_coach', coach(), motion=[bob(0, .006, .83)]); part('train_wheel', wheel_(17), motion=[sway(470, 26)]); part('train_steam', Art().ell(0, 0, 13, 12, 'steam', .8).ell(-24, -16, 18, 16, 'steam', .8).ell(-56, -26, 23, 19, 'steam', .8).ell(-94, -32, 26, 20, 'steam', .8).ell(-130, -30, 20, 15, 'steam', .8).ell(-50, -14, 34, 10, 'steam', 0), motion=[bend(.14, 1.9, 1.2, 1.1, 'x'), squash(1.3, x=(.94, 1.05), y=(.92, 1.08))])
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
part('italy', ruins(), (0, 8)); part('ruin_cat', Art().stroke('M-20,-6C-40,-6 -44,-26 -34,-34', 'dark', 9).fill('M-22,0C-28,-30 -10,-40 4,-44C16,-40 22,-20 20,0Z', 'orange').ell(6, -50, 14, 12.5, 'orange').fill('M-5,-57L-4,-72L6,-62ZM8,-62L17,-71L18,-56Z', 'orange').ell(2, -51, 1.8, 2.4, 'dark', 0).ell(12, -51, 1.8, 2.4, 'dark', 0).line('M-14,-26l8,3M-16,-16l9,2', 1), motion=[squash(3.7, y=(.97, 1.03))]); part('ivy_fall', Art().add(leaf(leaf(leaf(leaf(leaf(Art().stroke('M0,0C-8,30 8,60 0,104', 'pine', 3), (0, 14), (12, 14), (24, 22), 12, 'leaf'), (-2, 32), (-14, 32), (-24, 42), 12, 'leaf2'), (2, 52), (14, 52), (24, 62), 12, 'leaf'), (2, 72), (-10, 72), (-20, 82), 11, 'leaf2'), (0, 98), (4, 108), (2, 122), 11, 'leaf'), 0, 0), motion=[bend(.10, 4.1, 1.4, .5)], gust=True)
family('edge_of_the_sea', 'italy', 6, 4, 31.4, [('ruin_cat', 72, -160, False, dict(scale=.72)), ('ivy_fall', -26, -260, False, dict(scale=.8)), ('ivy_fall', -196, -352, False, dict(scale=.8)), ('ivy_fall', -166, -352, False, dict(scale=.6))], .95)
S = 'marks_edge_of_the_sea'; ride(S, 11.45, -2.262, .8)
place(S, 'cable_car', 24.4 + 24 * .95 / UNIT, -202 * .95 / UNIT, scale=.665, parent='cable', phase=.75)
done('edge_of_the_sea', 'MarksEdgeOfTheSea')
