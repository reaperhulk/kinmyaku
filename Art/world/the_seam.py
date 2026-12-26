"""The Seam, the hall of broken gold at the bottom of the mountain. Usage: the_seam.py OUTDIR [PART ...]

The hall is eight tiles high. In the middle stands a great tea bowl, broken into seven pieces that float a little
apart. Around it are five pillars, one for each layer of the journey. The last repair goes in this order:
  1. great_bowl_1..7 slide to their places in the scene the_seam_joined and stop moving
  2. great_bowl (whole, with dark cracks) takes the place of the pieces
  3. bowl_seam_1..7 fade in over it one at a time, at their own places
  4. each pillar_X_broken changes to pillar_X_mended, with a pillar_flame lit on top
  5. bowl_light rises from the bowl, and message_scroll, which is blank, can hold the words
Placements that change carry `repair` ('bowl' or 'pillar') and `mended`, as in the village street.
"""
from parts import *
from cedar_roots import blob, path, rill, arc, taper
from animals import foam
import village_repairs as R
PARTS.clear(); PLACES.clear(); S = 'the_seam'
def goldline(a, pts, w, core=True):
    p = np.array(pts, float); k = np.linspace(0, 1, len(p)); a.fill(taper(p, w * (.8 + .25 * np.sin(k * 11)) * (1 - .45 * k)), 'glow_seam', .5)
    return a.fill(taper(p, w * .3 * (1 - .5 * k)), 'glow_seam1', 0) if core else a

# ---- the great bowl
OUT = np.concatenate([curve((-392, -520), (-396, -270), (-270, -78), (-136, -44)), [(-146, 0), (146, 0)], curve((136, -44), (270, -78), (396, -270), (392, -520)), curve((392, -520), (260, -468), (-260, -468), (-392, -520), n=30)[1:-1]])
BODY = path(OUT) + 'Z'; HUB = np.array([46., -262.])
def crackline(ang, seed):
    """A jagged crack from the place where the bowl was struck to beyond its edge."""
    r = random.Random(seed); p = [HUB]; g = ang
    while abs(p[-1][0]) < 460 and -640 < p[-1][1] < 60: g = ang + (g - ang) * .3 + r.uniform(-.5, .5); p.append(p[-1] + r.uniform(34, 60) * np.array([math.cos(g), math.sin(g)]))
    return np.array(p)
ANG = [-2.62, -1.88, -1.12, -.42, .62, 1.72, 2.72]; CR = [crackline(g, 40 + i) for i, g in enumerate(ANG)]
def bowl_art():
    """Blue glaze with Fuji over a calm bay on it, a gold sun, mist and two cranes, over bare clay at the foot, and a dark inside seen over the rim."""
    a = Art(); rim = curve((-392, -520), (-260, -576), (260, -576), (392, -520), n=30); a.poly([*rim, *curve((392, -520), (260, -462), (-260, -462), (-392, -520), n=30)], 'glaze2').poly([*rim[4:-4], *curve((330, -532), (200, -500), (-200, -500), (-330, -532), n=30)], 'gold2', 0); a.fill(BODY, 'glaze')
    a.fill('M392,-520C396,-270 270,-78 136,-44L60,-44C200,-90 320,-280 330,-494Z', 'glaze2', 0).fill('M-374,-500C-372,-300 -270,-120 -170,-78C-260,-160 -330,-300 -336,-488Z', 'glaze1', 0)
    a.ell(222, -384, 46, 46, 'gold', .8); t = np.linspace(-1, 1, 90); up = lambda u: 236 * (np.exp(-3.2 * np.maximum(np.abs(u) - .05, 0)) - .048) / .952
    a.poly([*zip(-90 + 330 * t, -196 - up(t)), (240, -170), (-420, -170)], 'fuji', .8).poly([*[(-90 + 330 * u, -196 - up(u)) for u in np.linspace(.03, 1, 40)], (240, -170), (40, -170), (10, -230), (-10, -250), (-22, -300), (-40, -320), (-46, -372), (-66, -396)], 'glaze2', 0)
    e = .24; low = [(-90 + 330 * u, -196 - up(u) + d * (1 - abs(u) / e) ** .6 + 3) for u, d in zip(np.linspace(-e, e, 15), (0, 20, 12, 58, 24, 84, 34, 62, 30, 96, 26, 54, 16, 22, 0))]; a.poly([*[(-90 + 330 * u, -196 - up(u)) for u in np.linspace(-e, e, 50)], *low[::-1]], 'snow', .5)
    for x, y, w in ((-236, -250, 150), (-190, -226, 190), (150, -262, 130), (196, -238, 170)): a.fill(f'M{x-w/2},{y-11}H{x+w/2}a11,11 0 0,1 0,22H{x-w/2}a11,11 0 0,1 0,-22Z', 'foam', .5)
    xs = np.linspace(-420, 420, 120)
    for j, (y, c) in enumerate(((-204, 'sea3'), (-178, 'sea2'), (-146, 'sea1'))): a.poly([*zip(xs, y + 2.5 * np.sin(xs / 40 + j * 1.9)), (420, -50), (-420, -50)], c, .6)
    r = random.Random(8)
    for j in range(5):
        for i in range(5 - j // 2): x, y, w = -300 + 150 * i + r.uniform(-40, 40), -192 + 15 * j, r.uniform(26, 58); a.fill(taper([(x + w * k, y + 2 * math.sin(k * 5)) for k in np.linspace(-1, 1, 16)], (3 + .7 * j) * (1 - np.linspace(-1, 1, 16) ** 2) ** .7 + .2), 'foam', 0)
    a.fill('M88,-190C110,-182 140,-182 164,-194C160,-178 152,-172 142,-170H108C98,-174 90,-180 88,-190Z', 'wood', .7).fill('M104,-250C120,-254 140,-254 152,-250C158,-230 158,-216 151,-200C138,-196 118,-196 104,-200C110,-216 110,-234 104,-250Z', 'white', .7)
    for x, y, k in ((66, -398, .8), (128, -344, .56)):
        c = Art().fill('M4,-2C-4,-26 -26,-50 -62,-62C-54,-54 -52,-50 -58,-46C-46,-44 -44,-38 -48,-34C-34,-32 -20,-14 -14,2Z', 'cream2', .6).fill('M-46,6C-26,-6 -4,-8 14,-6C32,-8 44,-18 66,-20L78,-16L66,-14C50,-8 36,4 16,8C-6,12 -28,12 -46,6Z', 'white', .7).stroke('M-40,5L-78,14', 'dark', 2.6)
        a.add(c.fill('M16,-4C24,-32 18,-62 -4,-92C-4,-80 -8,-76 -14,-76C-10,-66 -14,-60 -20,-60C-12,-42 -16,-16 -14,4Z', 'white', .8).fill('M-4,-92C-4,-80 -8,-76 -14,-76C-10,-66 -14,-60 -20,-60C-18,-54 -16,-48 -16,-42C-8,-52 2,-60 9,-66C6,-75 2,-84 -4,-92Z', 'dark', 0).ell(64, -18, 4.4, 3.4, 'red', 0), x, y, k)
    a.fill('M-420,60V-120C-300,-132 -260,-98 -190,-104C-120,-112 -90,-78 -30,-88C40,-98 70,-70 140,-84C200,-96 240,-124 420,-120V60Z', 'clay', .9).fill('M60,-86C100,-76 120,-80 140,-84C200,-96 240,-124 420,-120V60H80Z', 'clay2', 0).line('M-240,-70H260M-136,-44H136', .7)
    return a.fill(path([*curve((-392, -520), (-260, -462), (260, -462), (392, -520), n=30), *curve((398, -506), (262, -446), (-262, -446), (-398, -506), n=30)]) + 'Z', 'brass1', .6)
SIL = np.concatenate([OUT[:50], curve((392, -520), (260, -576), (-260, -576), (-392, -520), n=30)[1:-1]]); WHOLE = path(SIL) + 'Z'
def wedge(i):
    """The part of the plane between crack i and the next one."""
    a, b = CR[i], CR[(i + 1) % 7]; g0, g1 = (math.atan2(*(p[-1] - HUB)[::-1]) for p in (a, b)); g1 += 6.2832 * (g1 < g0); return np.concatenate([a, [HUB + 900 * np.array([math.cos(g), math.sin(g)]) for g in np.linspace(g0, g1, 14)], b[::-1]])
def inside(p, poly):
    x, y = p; q = np.roll(poly, -1, 0); c = (poly[:, 1] > y) != (q[:, 1] > y); t = (y - poly[:, 1]) / np.where(q[:, 1] == poly[:, 1], 1e-9, q[:, 1] - poly[:, 1]); return (c & (x < poly[:, 0] + t * (q[:, 0] - poly[:, 0]))).sum() % 2 == 1
def cut_to(poly, by):
    """The shape shared by two outlines, found on a fine grid and traced again."""
    import cv2; o = 700; m = [np.zeros((1400 * 2, 1400 * 2), 'u1') for _ in '12']; [cv2.fillPoly(k, [np.round((p + [o, o + 100]) * 2).astype(np.int32)], 1) for k, p in zip(m, (np.array(poly), np.array(by)))]
    c = max(cv2.findContours(m[0] & m[1], cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0], key=cv2.contourArea)[:, 0]; c = cv2.approxPolyDP(c, 1.2, True)[:, 0]; return c / 2 - [o, o + 100]
SHIFT = []
for i in range(7):
    q = cut_to(wedge(i), SIL); c = q.mean(0); a = bowl_art(); [a.fill(taper(p, [26] * len(p)), 'clay1', .5).line(path(p), 1.6) for p in (CR[i], CR[(i + 1) % 7])]; a.line(WHOLE, 1.)
    part(f'great_bowl_{i+1}', a, tuple(c), motion=[bob(.03, .05, 4.3 + .5 * i, 7.1 + .4 * i), sway(1.5 + .3 * (i % 3), 5.7 + .6 * i)], clip=path(q) + 'Z'); d = c - HUB; SHIFT.append((c, d / np.hypot(*d) * (46 if c[1] > -150 else 74)))
whole = bowl_art(); [whole.fill(taper(p, [6] * len(p)), 'dark', .3) for p in CR]; whole.line(WHOLE, 1.); part('great_bowl', whole, clip=path(SIL) + 'Z')
MID = []
for i, p in enumerate(CR):
    r = random.Random(70 + i); a = Art(); k = max(2, len(p) // 2); b = [p[k]]; g = ANG[i] + r.choice([-1, 1]) * 1.0
    for _ in range(3): g += r.uniform(-.4, .4); b.append(b[-1] + 30 * np.array([math.cos(g), math.sin(g)]))
    goldline(a, b, 9); goldline(a, p, 19); i == 0 and a.ell(*HUB, 17, 15, 'glow_seam', .4).ell(HUB[0] - 3, HUB[1] - 4, 7, 6, 'glow_seam1', 0); m = [q for q in p if q[1] > -560 and q[1] < 0]; MID.append((m[0] + m[-1]) / 2); part(f'bowl_seam_{i+1}', a, tuple(MID[-1]), clip=path(SIL) + 'Z')
def dais():
    a = Art(); [a.fill(f'M{-w},{y}H{w}V{y-34}H{-w}Z', c, .9).fill(f'M{w*.55},{y}H{w}V{y-34}H{w*.6}Z', 'vault2', 0).fill(f'M{-w-10},{y-34}H{w+10}V{y-46}H{-w-10}Z', 'vault1', .9) for w, y, c in ((400, 8, 'vault'), (330, -38, 'vault'), (250, -84, 'vault'))]
    [goldline(a, p, 7) for p in ([(-300, 8), (-286, -14), (-300, -40), (-262, -66), (-270, -84)], [(210, -130), (196, -108), (216, -84), (190, -60)], [(60, -38), (76, -18), (58, 8)])]; [a.fill(f'M{x},{-64}q12,-22 24,0t24,0', 'gold', .5) for x in range(-216, 190, 52)]; return a
part('dais', dais())
part('bowl_light', Art().fill('M-250,20C-300,-300 -380,-620 -420,-900H420C380,-620 300,-300 250,20Z', 'glow_gold1', 0), motion=[squash(5.1, x=(.94, 1.05))], fade=('y', .62, 0))

# ---- the five pillars
LOOK = dict(cedar=('木', 'wood', 'shade', 'straw', 'bark'), ice=('氷', 'ice3', 'ice4', 'ice1', 'ice2'), rose=('砂', 'rose2', 'rose3', 'sand1', 'rose1'), earth=('土', 'red_e', 'red_e2', 'dry1', 'red_e1'), sea=('海', 'basalt2', 'basalt3', 'cloud2', 'sea3'))
def pillar(kind, mended):
    ch, c, dark, light, mid = LOOK[kind]; a = R.House(mended, 11 + len(kind)); a.W = 58; T = -560 if mended else -330; w = 60
    a.rect(-96, -26, 96, 8, 'vault').rect(-82, -52, 82, -26, 'vault1').rect(-w, T, w, -52, c).fill(f'M{w*.35},{T}H{w}V-52H{w*.35}Z', dark, 0).fill(f'M{-w+6},{T}H{-w+16}V-52H{-w+6}Z', mid, 0)
    if kind == 'cedar': [a.line(f'M{x},{T+8}C{x+6},{T*.7} {x-7},{T*.4} {x+2},-56', .55) for x in range(-46, 56, 13)]; a.ell(-24, -290, 9, 15, dark, .5)
    if kind == 'ice': [a.fill(f'M-60,{y}L-10,{y-46}L18,{y-6}L60,{y-60}V{y-40}L20,{y+12}L-8,{y-24}L-60,{y+22}Z', 'ice2', .5) for y in range(-80, T + 40, -96)]
    if kind == 'rose': [a.rect(-w, y - 14, w, y, k, .8) for y, k in ((-76, 'teal'), (-96, 'gold'), (-300, 'teal'))]; [a.fill(f'M{x-13},-112C{x-15},-150 {x-6},-164 {x},-176C{x+6},-164 {x+15},-150 {x+13},-112Z', 'teal', .6) for x in (-40, 0, 40)]
    if kind == 'earth': [a.ell(x, y, 5.5, 5.5, k, 0) for j, y in enumerate(range(-70, T + 14, -19)) for x, k in ((-44 + 9 * math.sin(j), 'dry1'), (44 - 9 * math.sin(j), 'white'), (26 * math.sin(j * .7), 'dry'))]
    if kind == 'sea': a.fill(f'M-22,{T}V-52M22,{T}V-52', c, 0).line(f'M-22,{T}V-52M22,{T}V-52', .9); [a.line(f'M-60,{y}l38,8h44l38,-8', .5) for y in range(-90, T + 20, -70)]; [a.ell(x, y, 12, 8, k, .6) for x, y, k in ((-52, -58, 'coral'), (-34, -54, 'weed'), (50, -56, 'coral2'))]
    a.ell(0, -230, 46, 46, 'gold' if mended else 'goldw', .9).ell(0, -230, 38, 38, light, .6).letters(ch, 0, -230, 54, 'dark', 'mincho')
    if mended:
        a.fill(f'M-60,{T}C-64,{T-24} -92,{T-34} -96,{T-52}H96C92,{T-34} 64,{T-24} 60,{T}Z', 'vault1').rect(-106, T - 68, 106, T - 52, 'gold').fill(f'M-44,{T-68}C-50,{T-96} -66,{T-100} -70,{T-108}H70C66,{T-100} 50,{T-96} 44,{T-68}Z', 'brass', .9)
        [goldline(a, p, 9) for p in ([(-60, -340), (-32, -352), (-6, -330), (22, -346), (60, -322)], [(-60, -470), (-38, -448), (-14, -462), (6, -424), (34, -418), (60, -392)], [(-60, -120), (-30, -138), (-12, -112), (18, -128), (60, -150)])]
    else:
        a.fill(f'M-60,{T+2}L-44,{T-40}L-22,{T-14}L-2,{T-58}L18,{T-20}L38,{T-34}L60,{T+2}Z', c).fill(f'M-44,{T-40}L-22,{T-14}L-2,{T-58}L18,{T-20}L38,{T-34}L30,{T-6}L4,{T-26}L-20,{T+4}Z', dark, .5); a.seam([(-60, -150), (-30, -138), (-12, -112), (18, -128), (60, -150)], 7); a.seam([(-22, T), (-30, -290), (-8, -280)], 7)
        for x, y, g, s in ((118, -16, 24, 1), (-128, -12, -40, .8), (160, 0, 70, .6)): a.add(Art().fill('M-34,-26L20,-34L38,4L10,28L-36,18Z', c).fill('M20,-34L38,4L10,28L0,-4Z', dark, .5), x, y, s, False, g)
    return a
for k in LOOK: part(f'pillar_{k}_broken', pillar(k, False)); part(f'pillar_{k}_mended', pillar(k, True))
part('pillar_flame', Art().fill('M-34,10C-60,-30 -26,-60 -14,-104C6,-84 6,-66 16,-50C24,-62 24,-72 22,-84C52,-44 58,-14 34,10Z', 'glow_seam').fill('M-18,8C-32,-18 -10,-34 -2,-64C12,-44 34,-18 18,8Z', 'glow_seam1', 0), motion=[bend(.06, 1.3, 1.4, .5), squash(.9, x=(.95, 1.05), y=(.93, 1.07))], gust=True)

# ---- gold that runs, hangs and drifts
part('gold_fall', Art().fill('M-30,-10C-26,80 -40,180 -34,300C-30,400 -44,470 -40,564H40C44,470 30,400 34,300C40,180 26,80 30,-10Z', 'glow_seam'), motion=[dict(type='flow', bands=5, speed=0, wobble=.4, waves=1.8, run=.5, rough=.45, colors=['a8742c', 'e8b040', 'fce8b0'])], extra=rill)
part('gold_splash', foam(((-46, -13, 26, 19), (46, -13, 26, 19), (-24, -27, 24, 20), (25, -26, 24, 19), (0, -35, 27, 21), (0, -11, 44, 18)), ((-60, -43, 4), (-34, -59, 5), (6, -69, 4), (38, -57, 5), (64, -39, 4)), 'glow_seam', 'glow_seam1'), motion=[squash(1.7, x=(.95, 1.05), y=(.9, 1.1))])
def pool():
    a = Art(); L = 6 * UNIT; xs = np.linspace(-20, L + 20, 200); u = xs / L * 6.2832; a.poly([*zip(xs, 3.5 * np.sin(u * 4)), (xs[-1], 90), (xs[0], 90)], 'gold2')
    [a.fill(taper([(x, 12 + 19 * j + 5 * math.sin(4 * x / L * 6.2832 + j * 1.6)) for x in xs], 7 + 4 * np.sin(u * 5 + j * 2)), c, .4) for j, c in enumerate(('glow_seam1', 'glow_seam', 'gold', 'glow_seam'))]; return a
part('gold_pool', pool(), period=6 * UNIT, motion=[drift(.05, 6), bob(0, .012, 3.9)])
def dust(seed):
    r = random.Random(seed); a = Art(); [a.fill(f'M{x},{y-s}L{x+s*.35},{y-s*.35}L{x+s},{y}L{x+s*.35},{y+s*.35}L{x},{y+s}L{x-s*.35},{y+s*.35}L{x-s},{y}L{x-s*.35},{y-s*.35}Z', r.choice(['glow_seam', 'glow_seam1']), 0) for x, y, s in ((r.uniform(-150, 150), r.uniform(-120, 120), r.uniform(2.5, 9)) for _ in range(24))]; return a
for i in (1, 2): part(f'gold_dust_{i}', dust(i), motion=[bob(.18, .30, 9.5 + i, 13 + i), sway(6, 11 + i)])
VAULT = ('vault', 'vault1', 'vault2')
def veined(seed, stones, up=False):
    """Dripstone with a thin seam of gold down each of the larger stones."""
    a = dripstone(seed, stones, VAULT, up); s = -1 if up else 1
    for x, L, w in stones:
        if L > 70: goldline(a, [(x + w * .16, -6 * s), (x - w * .02, s * L * .2), (x + w * .12, s * L * .42), (x - w * .04, s * L * .6), (x + w * .03, s * L * .84)], 5.5)
    return a
part('gold_stalactite_1', veined(3, ((-37, 108, 40), (0, 168, 52), (37, 78, 36)))); part('gold_stalactite_2', veined(8, ((-74, 124, 44), (-38, 62, 34), (0, 172, 54), (38, 92, 38), (74, 130, 42))))
part('gold_stalagmite', veined(5, ((-36, 104, 46), (6, 174, 56), (44, 74, 40)), True))
def thread(seed, n):
    """A vein of gold creeping over the rock from its pivot."""
    r = random.Random(seed); a = Art()
    def go(p, g, L, w, d): 
        q = [np.array(p, float)]
        for _ in range(int(L / 22)): g += r.uniform(-.45, .45); q.append(q[-1] + 22 * np.array([math.cos(g), math.sin(g)]))
        if d < 2: [go(q[k], g + r.choice([-1, 1]) * r.uniform(.5, 1.1), L * .55, w * .6, d + 1) for k in (len(q) // 3, 2 * len(q) // 3)]
        goldline(a, q, w)
    [go((0, 0), -1.57 + (i - (n - 1) / 2) * .8, 250, 15, 0) for i in range(n)]; return a
part('gold_vein_1', thread(4, 2)); part('gold_vein_2', thread(9, 3))

# ---- broken pottery from every place on the way down
def shard(i):
    r = random.Random(i + 20); v = np.array([(46 * math.cos(6.283 * k / 6 + .3) * r.uniform(.72, 1.15), 40 * math.sin(6.283 * k / 6 + .3) * r.uniform(.72, 1.15)) for k in range(6)]); P = path(v) + 'Z'; a = Art()
    a.fill(P, ('white', 'cu2', 'teal', 'dry1', 'marb1')[i])
    if i == 0: [a.stroke(f'M-60,{y}q10,-14 20,0t20,0t20,0t20,0t20,0t20,0', 'sea2', 5) for y in (-22, -4, 14)]
    if i == 1: a.fill('M-60,-6H60V8H-60Z', 'dark', 0); a.stroke('M-60,-22L-45,-12L-30,-22L-15,-12L0,-22L15,-12L30,-22L45,-12L60,-22', 'cream', 4)
    if i == 2: a.fill('M0,-24L7,-7L24,0L7,7L0,24L-7,7L-24,0L-7,-7Z', 'gold', .6).ell(0, 0, 5, 5, 'white', 0)
    if i == 3: [a.ell(20 * math.cos(t) * q, 20 * math.sin(t) * q, 3.2, 3.2, 'red_e', 0) for q in (.5, 1, 1.5) for t in np.linspace(0, 6.283, int(10 * q) + 1)[:-1]]
    if i == 4: a.stroke('M-50,10C-30,-20 0,-20 10,0C16,14 -4,18 -4,4', 'glaze', 6).stroke('M14,-30C24,-20 30,0 50,-6', 'glaze', 5)
    k = path([v[1], v[2], v[2] * .8 + [2, 7], v[1] * .8 + [2, 7]]) + 'Z'; return a.line(P, 1.), P
for i in range(5): a, P_ = shard(i); part(f'shard_{i+1}', a, clip=P_, motion=[bob(.03, .11, 4.1 + .6 * i, 8 + i), sway(9, 6.3 + .5 * i)])
def heap(): a = Art(); r = random.Random(2); [a.add(shard(j % 5)[0].__class__().fill(path(np.array([(30 * math.cos(6.283 * k / 5 + j) * r.uniform(.7, 1.2), 24 * math.sin(6.283 * k / 5 + j) * r.uniform(.7, 1.2)) for k in range(5)])) + 'Z', ('white', 'cu2', 'teal', 'dry1', 'glaze1', 'rose2', 'clay')[j % 7]).stroke('M-14,-3q7,-8 14,0t14,0', ('sea2', 'dark', 'gold', 'red_e', 'white', 'cream', 'clay2')[j % 7], 3.4), x, y, s, False, r.uniform(-40, 40)) for j, (x, y, s) in enumerate(((-84, -10, .9), (-46, -18, 1), (0, -16, 1.1), (44, -14, 1), (84, -6, .8), (-22, -46, .95), (22, -44, .9), (0, -70, .7)))]; return a
part('shard_heap', heap())
def plate(i):
    a = Art().ell(0, 0, 62, 62, ('white', 'teal', 'silk')[i]).ell(0, 0, 46, 46, ('cream', 'teal2', 'silk2')[i], .5)
    if i == 0: a.fill('M-34,16C-20,-6 -8,6 0,-18C10,4 24,-8 34,16Z', 'fuji', .6).ell(18, -20, 8, 8, 'red', 0)
    if i == 1: [a.fill('M0,-8C9,-20 8,-32 0,-40C-8,-32 -9,-20 0,-8Z', 'white', .5) if j < 0 else a.add(Art().fill('M0,-8C9,-20 8,-32 0,-40C-8,-32 -9,-20 0,-8Z', 'white', .5), 0, 0, 1, False, 45 * j) for j in range(8)]; a.ell(0, 0, 8, 8, 'gold', .5)
    if i == 2: a.fill('M-30,12C-20,-10 4,-14 20,-2L34,-12L30,14L18,8C2,20 -18,20 -30,12Z', 'gold', .6).ell(-16, 4, 2.6, 2.6, 'dark', 0)
    r = random.Random(i + 5); g0 = r.uniform(0, 6); h = np.array([r.uniform(-14, 14), r.uniform(-14, 14)])
    for j in range(4): g = g0 + j * 1.57 + r.uniform(-.3, .3); goldline(a, [h, h * .6 + 24 * np.array([math.cos(g + .3), math.sin(g + .3)]), 44 * np.array([math.cos(g - .1), math.sin(g - .1)]), 61 * np.array([math.cos(g), math.sin(g)])], 7)
    return a
for i in range(3): part(f'plate_{i+1}', plate(i))

# ---- paper cranes, lanterns, and a scroll for the words
def crane(c, c2): return Art().fill('M-6,6L-58,-6L-22,14Z', c2, .8).fill('M-10,12L-34,-52L16,2Z', c2, .8).fill('M-22,14L6,-6L28,8L4,26Z', c).fill('M6,8L34,-60L24,8Z', c, .9).fill('M22,8L62,-22L74,-14L60,-14L30,18Z', c, .8).line('M-22,14L28,8M6,8L4,26', .4)
for i, c in enumerate((('red', 'red2'), ('white', 'cloud2'), ('gold1', 'gold'))): part(f'paper_crane_{i+1}', crane(*c), motion=[bob(.12, .14, 5.3 + i, 9.7 + i), sway(5, 4.7 + .6 * i)])
def strings(seed, n):
    r = random.Random(seed); a = Art(); a.fill(f'M{-24*n},-10H{24*n}V2H{-24*n}Z', 'wood', .8)
    for i in range(n):
        x = (i - (n - 1) / 2) * 44; L = 5 + (i * 2 + seed) % 3; a.stroke(f'M{x},0V{L*42+16}', 'gold2', 2)
        for j in range(L): c, d = (('red', 'red2'), ('white', 'cloud2'), ('gold', 'gold2'), ('teal', 'teal2'), ('streak2', 'streak'), ('pinkf', 'silk'))[(i * 2 + j) % 6]; a.add(crane(c, d), x, 28 + j * 42, .52, r.random() < .5, r.uniform(-8, 8))
        a.fill(f'M{x-5},{L*42+12}h10l3,26h-16Z', 'red', .5)
    return a
part('crane_strings_1', strings(1, 3), motion=[bend(.06, 4.4, 1.4, .1)], gust=True); part('crane_strings_2', strings(2, 5), motion=[bend(.05, 4.9, 1.4, .1)], gust=True)
part('gold_lantern', Art().stroke('M0,-10V26', 'dark', 3).fill('M-26,30H26L40,48H-40Z', 'gold', .9).fill('M-36,48H36L28,120H-28Z', 'glow_paper').ell(0, 92, 13, 20, 'glow_core', 0).stroke('M-18,48L-14,120M0,48V120M18,48L14,120M-34,72H34M-31,96H31', 'gold2', 2.6).fill('M-34,120H34L22,134H-22Z', 'gold', .9).fill('M-6,134H6L9,166H-9Z', 'red', .7), motion=[sway(3.5, 4.6)], gust=True)
def scroll():
    """A wide hanging scroll with nothing on it. The writing space is 4 tiles by 2.2, centred on the pivot."""
    w, h = 2 * UNIT, 1.1 * UNIT; a = Art().rect if False else Art(); a.fill(f'M{-w-54},{-h-44}H{w+54}V{h+44}H{-w-54}Z', 'silk2').fill(f'M{-w-18},{-h-18}H{w+18}V{h+18}H{-w-18}Z', 'white', .8)
    [a.fill(f'M{x},{y-9}L{x+9},{y}L{x},{y+9}L{x-9},{y}Z', 'gold', 0) for x in np.linspace(-w - 36, w + 36, 15) for y in (-h - 31, h + 31)]; [a.fill(f'M{x},{y-9}L{x+9},{y}L{x},{y+9}L{x-9},{y}Z', 'gold', 0) for y in np.linspace(-h + 12, h - 12, 6) for x in (-w - 36, w + 36)]
    [a.fill(f'M{-w-74},{y-11}H{w+74}V{y+11}H{-w-74}Z', 'wood', .9).ell(-w - 78, y, 13, 15, 'gold', .9).ell(w + 78, y, 13, 15, 'gold', .9) for y in (-h - 50, h + 50)]; return a.line(f'M{-w*.5},{-h-60}L0,{-h-120}L{w*.5},{-h-60}', 1.)
part('message_scroll', scroll(), motion=[bob(0, .02, 5.2)])
part('stone_steps', Art().fill('M-150,8V-20H150V8ZM-110,-20V-48H150V-20ZM-70,-48V-76H150V-48ZM-30,-76V-104H150V-76Z', 'vault1').line('M-150,-20H150M-110,-48H150M-70,-76H150M-60,-20V8M40,-20V8M-10,-48V-20M80,-48V-20M30,-76V-48M100,-104V-76', .6))

# ---- behind the hall: arches that go on into the distance, with other bowls already mended

# ---- the hall itself, from y 2 to y 10
def P(n, x, y, repair=None, mended=None, **k):
    place(S, n, x, y, **k)
    if repair: PLACES[S][-1].update(repair=repair, mended=mended)
for x, n in ((3.6, 'gold_vein_1'), (15.4, 'gold_vein_2')): P(n, x, 6.2)
for i, (x, y, s) in enumerate(((5.1, 4.6, .9), (14.1, 4.5, .9), (13.1, 5.6, .7))): P(f'plate_{i+1}', x, y, scale=s)
PX_ = dict(cedar=2.2, ice=4.4, rose=14.8, earth=17., sea=19.2)
for k, x in PX_.items():
    P(f'pillar_{k}_broken', x, 10.03, 'pillar', False); P('pillar_flame', x, 10.03 - 668 / UNIT, 'pillar', True); P(f'pillar_{k}_mended', x, 10.03, 'pillar', True)
P('bowl_light', 9.6, 6.2, 'bowl', True); P('dais', 9.6, 10.02, scale=.95); BY = 10.02 - 130 * .95 / UNIT; BS = .8
for i, (c, d) in enumerate(SHIFT): P(f'great_bowl_{i+1}', 9.6 + (c + d)[0] * BS / UNIT, BY + min((c + d)[1], c[1] + 6) * BS / UNIT - .12, 'bowl', False, scale=BS)
P('great_bowl', 9.6, BY, 'bowl', True, scale=BS); [P(f'bowl_seam_{i+1}', 9.6 + MID[i][0] * BS / UNIT, BY + MID[i][1] * BS / UNIT, 'bowl', True, scale=BS) for i in range(7)]
for i, (x, y, s) in enumerate(((6.4, 7.2, .8), (12.8, 7.4, .8), (7.2, 4.2, .7), (12.2, 3.9, .7), (6.2, 5.6, .55))): P(f'shard_{i+1}', x, y, 'bowl', False, scale=s)
P('gold_dust_1', 7.6, 5.4); P('gold_dust_2', 11.6, 5.); P('crane_strings_1', 6.0, 2.0); P('crane_strings_2', 13.3, 2.0, scale=.9); P('gold_lantern', 4.4 + 1.0, 2.0); P('gold_lantern', 14.4, 2.); P('gold_lantern', 9.6, 2.0); P('gold_stalactite_2', 3.2, 2.); P('gold_stalactite_1', 11.35, 2.0, scale=.8); P('gold_stalactite_1', 16.2, 2.); P('shard_heap', 6.1, 10.03, scale=.8); P('gold_stalagmite', 13.2, 10.03, scale=.7); P('paper_crane_1', 8.2, 3.5, scale=.8); P('paper_crane_3', 11.0, 3.2, scale=.7)
S = 'the_seam_joined'
for i, (c, d) in enumerate(SHIFT): P(f'great_bowl_{i+1}', 9.6 + c[0] * BS / UNIT, BY + c[1] * BS / UNIT, scale=BS)
# The hall in the game is 40 tiles wide, so this fills both ends. The lift stops on the far left.
S = 'the_seam_sides'
for x in (-2.8, 24.6): P('gold_fall', x, 1.9, scale=1.94); P('gold_splash', x, 10.05, scale=1.7)
for x, y, s in ((-5.6, 2., 1.), (-.4, 2., 1.2), (21.8, 2., 1.1), (28.2, 2., 1.)): P('gold_stalactite_2', x, y, scale=s)
for x, s in ((-7., .8), (-1.2, .7), (22.4, .8), (26.8, 1.)): P('gold_stalactite_1', x, 2., scale=s)
for x, s in ((-.2, .8), (22.2, .9), (27.6, 1.1)): P('gold_stalagmite', x, 10.03, scale=s)
for x in (-4.8, .9, 20.6, 26.4): P('gold_lantern', x, 2.)
P('shard_heap', -5., 10.03, scale=.9); P('shard_heap', 26.2, 10.03, scale=.7); P('gold_vein_1', -5.8, 6.4); P('gold_vein_2', 27.2, 6.4); P('plate_1', -.6, 5.2, scale=.8); P('plate_2', 22.2, 5., scale=.9)
P('paper_crane_2', -6.2, 4.4, scale=.8); P('paper_crane_1', 21.2, 4., scale=.7); P('paper_crane_3', 27.8, 4.8, scale=.8); P('gold_dust_1', -4.2, 6.); P('gold_dust_2', 26.2, 5.4)
S = 'the_seam_more'
P('message_scroll', 4, 4.2); P('gold_fall', 8, 2); P('gold_splash', 8, 6); P('gold_pool', 0, 7, repeat=True); P('stone_steps', 10, 7); P('paper_crane_2', 10, 4)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
