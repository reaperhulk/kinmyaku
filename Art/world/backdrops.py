"""The great distances behind the caves, one set for each layer. Usage: backdrops.py OUTDIR [LAYER ...]

Writes OUTDIR/BackCedarRoots, OUTDIR/BackFireAndIce and so on. Every set has, from far to near:
  back_1  back_2  back_3   strips that repeat every 14 tiles. Their pivot is the line where they stand.
  mist_1  mist_2           long fingers of mist that repeat every 14 tiles and drift by themselves
and a few single things that move, such as floating lanterns or a balloon.
Strips and mist are drawn at half size and placed at scale 2, which suits their softness and saves memory.
The scene called back_LAYER shows the order, heights and depths for a view about ten tiles high.
"""
from parts import *
from cedar_roots import blob, path, rill
PARTS.clear(); PLACES.clear()
L = 7 * UNIT; SETS = {}
PAL.update((k, '#' + v) for k, v in (p.split(':') for p in '''bc1:7fa9a6 bc2:6796a0 bc3:4a7c90 bc4:336280 bc5:234b6c bcl:94bab0 bcw:c4d4bc bct:a8645a
bi1:9cc4c4 bi2:c4dccc bi3:74aab8 bi4:4c86a0 bi5:2e6488 bil:e4ead2 biv:5c6c84 biv2:445470
br1:e4b48c br2:d49a7c br3:bc7c6c br4:96606a br5:6c4a64 brl:f2d0a0 brn:6c9a9c brn2:8cb4a8
bd1:e8b880 bd2:d8946a bd3:c07458 bd4:985450 bd5:6c4050 bdl:f4d8a4 bdg:a89a64 bdg2:7c7c5c
bs1:a4c4b8 bs2:7cacb0 bs3:548c9c bs4:347088 bs5:205470 bsl:dce4c8
bg1:6a6890 bg2:545682 bg3:404672 bg4:2e3660 bg5:20284e bgl:8c84a0'''.split()))

class Strip:
    """A picture 14 tiles wide whose right side joins its left."""
    def __init__(self): self.a = Art()
    def put(self, art, x, y=0., s=1., flip=False):
        for o in (-L, 0, L): self.a.add(art, x + o, y, s, flip)
        return self
    def land(self, y, waves, col, key=.8, low=230):
        """Ground whose top edge is a sum of (height, waves across, phase)."""
        x = np.linspace(-40, L + 40, 260); u = x / L * math.tau; self.a.poly([*zip(x, y - sum(h * np.sin(u * n + p) for h, n, p in waves)), (L + 40, low), (-40, low)], col, key); self.last = y, waves; return self
    def grain(self, seed, light, dark, rows=5, gap=17, first=9, w=3.2):
        """Broken strokes of the brush that follow the back of the last land, light near its top and dark lower down."""
        r = random.Random(seed); y0, waves = self.last; f_ = lambda x: y0 - sum(h * math.sin(x / L * math.tau * n + p) for h, n, p in waves)
        for j in range(rows):
            x = r.uniform(0, 120); end = x + L - 30; k = j / max(rows - 1, 1)
            while x < end:
                q = r.uniform(70, 230); q = min(q, end - x); t = np.linspace(0, 1, 26); d = first + gap * j * (1 + .16 * j) + r.uniform(-3, 3); pts = [(x + q * v, f_(x + q * v) * (1 - k * .25) + y0 * k * .25 + d + 3 * math.sin(v * 5 + j)) for v in t]
                self.put(Art().fill(taper(pts, w * (1 + .35 * j) * np.sin(np.pi * np.clip(t * .94 + .03, 0, 1)) ** .8), light if j < rows / 2 else dark, 0), 0); x += q + r.uniform(24, 110)
        return self
    def tufts(self, seed, col, n=16, lo=6, hi=70, q=1.):
        """Tufts of dry grass on the last land."""
        r = random.Random(seed); y0, waves = self.last
        for _ in range(n):
            x = r.uniform(0, L); y = y0 - sum(h * math.sin(x / L * math.tau * m + p) for h, m, p in waves) + r.uniform(lo, hi); a = Art(); k = q * r.uniform(.7, 1.2)
            for g in (-1, -.45, .1, .6, 1.1): a.fill(taper([(0, 0), (g * 5, -9), (g * 12, -17 + abs(g) * 5)], [2.6, 2, .6]), col, 0)
            self.put(a, x, y, k)
        return self
    def crags(self, y, h, seed, col, light, n=7, low=230, key=.8):
        """Mountains with a lit side, standing in a row."""
        r = random.Random(seed); T = [((i + r.uniform(.2, .8)) * L / n, h * r.uniform(.55, 1), r.uniform(.7, 1.25)) for i in range(n)]; T.sort(key=lambda q: -q[1])
        for x, t, w in T:
            w *= L / n; q = [(-w, 0), (-w * .62, -t * .42), (-w * .42, -t * .50), (-w * .20, -t * .88), (0, -t), (w * .16, -t * .84), (w * .34, -t * .58), (w * .60, -t * .36), (w, 0)]; m = Art().poly(q + [(w, low - y), (-w, low - y)], col, 0).line('M' + 'L'.join(f'{u:.1f},{v:.1f}' for u, v in q), key).poly([q[1], q[2], q[3], q[4], (w * .02, -t * .72), (-w * .12, -t * .55), (-w * .10, -t * .30), (-w * .34, -t * .12)], light, 0)
            [m.line(f'M{w*k:.0f},{-t*(.80-k*1.1):.0f}l{w*.07:.0f},{t*.2:.0f}l{-w*.03:.0f},{t*.16:.0f}', .5) for k in (.06, .2, .34)]; self.put(m, x, y)
        return self
    def part(self, name, weight=1.25, **k): return part(name, self.a, period=L, weight=weight, **k)

def mist(name, seed, col, rows, speed, alpha=.8):
    """Fingers of mist with round ends, as printed across the middle of old landscapes."""
    r = random.Random(seed); s = Strip()
    for i in range(rows):
        y = (i - rows / 2) * 15; x = r.uniform(0, L); w = r.uniform(.28, .62) * L; h = 8.5
        s.put(Art().fill(f'M{h},{-h}H{w-h}A{h},{h} 0 0,1 {w-h},{h}H{h}A{h},{h} 0 0,1 {h},{-h}Z', col, 0), x, y)
    s.part(name, 1, motion=[drift(speed, 14)], fade=('y', alpha, alpha * .75))
def fall(name, colors, bands=5):
    part(name, Art().fill('M-34,-10C-30,70 -42,150 -36,250C-32,340 -42,430 -40,564H40C44,430 32,340 38,250C42,150 30,70 34,-10Z', 'bc3', .7), motion=[dict(type='flow', bands=bands, speed=0, wobble=.4, waves=2.2, run=.5, rough=.3, colors=colors)], extra=rill)
def layer(folder, scene, sky):
    """Starts a set. sky is the colour at the top and at the bottom, printed behind everything."""
    global S; S = scene; SETS[folder] = (scene, sky)
def show(n, x, y, depth, scale=2., **k): place(S, n, x, y, depth=depth, scale=scale, repeat=bool(PARTS[n]['period']), **k)
def close(folder):
    """Moves what was drawn since layer() into its set."""
    SETS[folder] += (dict(PARTS), dict(PLACES)); PARTS.clear(); PLACES.clear()

# ---- layer 1: a drowned cedar forest, with a path of red gates and paper lanterns floating on the lake
layer('BackCedarRoots', 'back_cedar_roots', ('4f8296', 'b4c8b4'))
def trunk(w, h, c, d, l, seed):
    r = random.Random(seed); a = Art()
    for s in (-1, 1): a.fill(taper(curve((s * w * .3, -w * 1.1), (s * w * .6, -w * .3), (s * w * 1.2, -w * .2), (s * w * r.uniform(1.7, 2.2), 30)), np.linspace(w * .5, w * .12, 24)), d, .8)
    a.fill(f'M{-w*.42},{-h}C{-w*.46},{-h*.5} {-w*.52},{-w*1.6} {-w*1.05},14H{w*1.0}C{w*.5},{-w*1.5} {w*.46},{-h*.5} {w*.40},{-h}Z', c)
    a.fill(f'M{w*.12},{-h}C{w*.16},{-h*.5} {w*.14},{-w*1.4} {w*.42},14H{w*1.0}C{w*.5},{-w*1.5} {w*.46},{-h*.5} {w*.40},{-h}Z', d, 0).fill(f'M{-w*.36},{-h}C{-w*.40},{-h*.5} {-w*.44},{-w*1.5} {-w*.84},8L{-w*.62},8C{-w*.34},{-w*1.5} {-w*.30},{-h*.5} {-w*.27},{-h}Z', l, 0)
    for k in (-.18, -.04, .1, .24): y0, y1 = sorted((r.uniform(.2, .95) * h, r.uniform(.1, .9) * h)); a.line(f'M{w*k},{-y1}C{w*(k+.04)},{-(y0+y1)/2} {w*k},{-y0-9} {w*(k*1.3)},{-y0}', .7)
    for _ in range(2): y = -r.uniform(.4, .8) * h; s = r.choice((-1, 1)); a.fill(taper(curve((s * w * .3, y), (s * w * .8, y - 8), (s * w * 1.1, y + 6), (s * w * 1.35, y + 40)), np.linspace(w * .2, 2, 24)), d, .7)
    return a
def gate(c='bct', d='bc5'): return Art().fill('M-30,4L-26,-62H-19L-20,4ZM30,4L26,-62H19L20,4Z', c, .8).fill('M-34,-50H34V-44H-34Z', c, .7).fill('M-46,-72C-20,-66 20,-66 46,-72L44,-60C20,-56 -20,-56 -44,-60Z', d, .8)
s = Strip().crags(-150, 150, 4, 'bc1', 'bcl', 6); [s.put(trunk(w, 420, 'bc2', 'bc2', 'bc1', i), x, -60) for i, (x, w) in enumerate(((60, 26), (190, 34), (300, 22), (430, 38), (560, 24), (680, 32), (800, 20), (905, 30)))]; s.land(-62, ((8, 2, 0), (5, 5, 1)), 'bc2', 0).part('back_1', .9)
s = Strip(); [s.put(trunk(w, 560, 'bc3', 'bc4', 'bc2', 10 + i), x, -34) for i, (x, w) in enumerate(((90, 50), (330, 64), (545, 44), (850, 70)))]; s.land(-40, ((13, 2, 1), (6, 5, 0), (3, 11, 2)), 'bc3')
for i, (x, y, k) in enumerate(((610, -52, .52), (648, -49, .66), (694, -45, .82), (752, -38, 1.02))): s.put(gate(), x, y, k)
for x, y, k in ((585, -46, .5), (722, -32, .7), (420, -42, .7), (210, -34, .6)): s.put(Art().fill('M-9,4L-6,-22H6L9,4Z', 'bc4', .7).fill('M-11,-38H11V-22H-11Z', 'glow_paper', .7).fill('M-18,-38L0,-52L18,-38Z', 'bc5', .8), x, y, k)
s.part('back_2')
s = Strip().land(-6, ((5, 3, 0), (3, 7, 1)), 'bc4'); [s.a.fill(taper([(x, y + 3 * math.sin(x / L * math.tau * n + n)) for x in np.linspace(-40, L + 40, 120)], [3.4 + 2.6 * math.sin(x / L * math.tau * n * 2 + n) for x in np.linspace(-40, L + 40, 120)]), c, .4) for y, n, c in ((12, 3, 'bc2'), (26, 4, 'bcl'), (44, 3, 'bc3'), (64, 5, 'bc2'), (90, 4, 'bc3'))]
for x, k in ((120, 1), (480, 1.3), (500, .7), (870, 1.1)): s.put(Art().fill(path(blob(int(x), 46, 20, .1)) + 'Z', 'bc5').fill(path(blob(int(x), 40, 9, .1) + [-3, -9]) + 'Z', 'bc3', 0).add(gate('bc5'), 4, -14, .01), x, 2, k)
for x, k in ((30, 1), (56, .8), (640, 1.1), (668, .7), (930, .9)): s.put(Art().fill(taper(curve((0, 8), (2, -30), (8, -60), (26, -80)), np.linspace(4, 1, 24)), 'bc5', .5).fill(taper(curve((-6, 8), (-8, -26), (-14, -46), (-28, -58)), np.linspace(4, 1, 24)), 'bc5', .5).ell(28, -86, 4, 12, 'bc4', .6), x, 0, k)
s.part('back_3')
mist('mist_1', 5, 'bcw', 4, .05); mist('mist_2', 9, 'bcl', 5, .09, .7); fall('back_fall', ['4a7c90', '7fa9a6', 'c4d4bc'])
part('float_lantern', Art().fill('M-30,0H30L24,9H-24Z', 'wood').fill('M-19,-40H19V0H-19Z', 'glow_paper').fill('M-19,-20H19V0H-19Z', 'glow_core', 0).fill('M-21,-43H21V-38H-21Z', 'wood', .7).stroke('M0,-38V0', 'wood', 2).fill('M-17,11H17L10,30H-12ZM-8,34H9L4,44H-4Z', 'glow_core', 0), motion=[drift(.10, 30), bob(.05, .035, 3.4, 5.1), sway(2.4, 3.9)])
part('white_heron', Art().fill('M-46,-2C-26,-14 6,-14 26,-6C40,-22 44,-26 54,-24C62,-24 64,-20 78,-17L60,-16C52,-16 48,-8 40,0C20,10 -20,10 -46,-2Z', 'white').stroke('M-40,2L-84,8M-40,0L-82,3', 'dark', 2.4).ell(57, -20, 1.8, 1.8, 'dark', 0), motion=[drift(.42, 34), bob(0, .10, 2.4)])
part('white_heron_wing', Art().fill('M-14,2C-30,-26 -28,-60 -6,-88C2,-62 20,-34 22,0Z', 'white').fill('M-14,-52C-12,-68 -10,-78 -6,-88C-3,-76 0,-66 4,-56Z', 'bc5', 0).line('M-4,-60L-8,-24M4,-44L4,-14M12,-28L13,-8', .6), motion=[squash(1.2, y=(1, -.5))])
for n, x, y, d in (('back_1', 0, 8.0, .10), ('mist_1', 0, 6.4, .14), ('back_fall', 13.2, 2.4, .16), ('back_2', 0, 8.3, .22), ('mist_2', 0, 7.7, .26), ('back_3', 0, 8.8, .34)): show(n, x, y, d, 1.5 if n == 'back_fall' else 2)
for i, (x, y, k) in enumerate(((3, 8.95, .45), (8.4, 9.1, .6), (14.2, 8.92, .42), (19.6, 9.25, .72), (25, 9.0, .5))): show('float_lantern', x, y, .34, k)
show('white_heron', 2, 4.4, .28, .55, tag='h'); show('white_heron_wing', 2, 4.4, .28, .55, parent='h', phase=.4)
close('BackCedarRoots')

# ---- layer 2: a frozen sea inside the mountain, under a burning cone and the lights of the north
layer('BackFireAndIce', 'back_fire_and_ice', ('2c5c84', 'b4d0c4'))
def cone():
    a = Art().fill('M-330,60C-190,20 -90,-120 -52,-250H46C90,-120 200,20 340,60Z', 'biv').fill('M46,-250C90,-120 200,20 340,60H70C60,-60 30,-160 12,-250Z', 'biv2', 0).fill('M-52,-250C-66,-206 -84,-160 -104,-120L-78,-138L-66,-104L-46,-150L-28,-112L-6,-160L18,-118L34,-150L58,-116L74,-142L92,-122C70,-168 56,-216 46,-250Z', 'bil', .7).ell(-3, -250, 49, 9, 'glow_lava', .8)
    for q in (((-14, -250), (-8, -170), (-40, -110), (-36, 20)), ((-36, -110), (-70, -60), (-96, -20), (-130, 40)), ((10, -250), (26, -190), (30, -120), (74, 30))): a.fill(taper(curve(*q), np.interp(np.linspace(0, 1, 24), [0, .3, .8, 1], [3, 7, 6, .5]) * (1 + .3 * np.sin(np.arange(24) * 1.3))), 'glow_lava', .5)
    return a
def ice_cliff(w, h, seed):
    r = random.Random(seed); a = Art(); x = -w / 2; top = []; n = 6
    for i in range(n): d = w / n; t = -h * r.uniform(.78, 1); top += [(x, t), (x + d * r.uniform(.7, .95), t + r.uniform(-6, 8))]; x += d
    a.poly([(-w / 2 - 14, 30)] + top + [(w / 2 + 14, 30)], 'bi1')
    for i in range(0, len(top), 2): (u, t), (v, q) = top[i:i + 2]; a.poly([(u + (v - u) * .55, t), (v, q), (v + 5, 24), (u + (v - u) * .7, 24)], 'bi3', 0).poly([(u + 3, t + 3), (u + (v - u) * .28, t + 4), (u + (v - u) * .2, 10), (u, 14)], 'bil', 0).line(f'M{u+(v-u)*.55:.0f},{t:.0f}L{u+(v-u)*.7:.0f},20M{u:.0f},{t+8:.0f}L{u-2:.0f},16', .6)
    return a
Strip().crags(-120, 210, 8, 'bi3', 'bi1', 6).put(cone(), 610, -60, .92).crags(-54, 80, 9, 'bi3', 'bi2', 9).part('back_1', 1.)
s = Strip(); [s.put(ice_cliff(w, h, i), x, -30) for i, (x, w, h) in enumerate(((110, 250, 150), (420, 190, 210), (690, 220, 120), (880, 170, 180)))]; s.land(-26, ((4, 3, 0), (3, 8, 2)), 'bi2').grain(73, 'bil', 'bi1', 7, 14, 9, 3).part('back_2')
s = Strip().land(0, ((3, 4, 0), (2, 9, 1)), 'bi5'); [s.a.fill(taper([(x, y + 3 * math.sin(x / L * math.tau * n + n)) for x in np.linspace(-40, L + 40, 120)], [3.4 + 2.6 * math.sin(x / L * math.tau * n * 2 + n) for x in np.linspace(-40, L + 40, 120)]), c, .4) for y, n, c in ((14, 4, 'bi4'), (32, 3, 'bi1'), (54, 5, 'bi4'), (82, 4, 'bi3'))]
for x, y, k in ((90, 8, 1.1), (300, 24, 1.5), (520, 6, .8), (640, 38, 1.7), (860, 14, 1.2)): s.put(Art().poly([(-60, 0), (-40, -9), (-8, -11), (24, -8), (56, -2), (40, 8), (-34, 9)], 'bil').poly([(-60, 0), (-34, 2), (40, 1), (56, -2), (40, 8), (-34, 9)], 'bi3', 0), x, y, k)
s.part('back_3')
mist('mist_1', 15, 'bil', 4, .06, .75); mist('mist_2', 19, 'bi2', 5, .10, .7)
def curtain(seed, cols):
    r = random.Random(seed); a = Art(); c = np.concatenate([curve((-420, 20), (-280, -60), (-200, 70), (-60, 0)), curve((-60, 0), (80, -70), (180, 60), (420, -20))[1:]]); n = len(c)
    for k, col in enumerate(cols): h = (250 - 62 * k) * (1 + .22 * np.sin(np.linspace(0, 9, n) + seed + k)) * np.sin(np.linspace(.02, 3.12, n)) ** .7; a.poly([*c, *(c - np.stack([np.zeros(n) - 14, h], 1))[::-1]], col, 0)
    return a
for i, cols in enumerate((('aurora2', 'aurora1', 'aurora0'), ('aurora3', 'aurora2', 'aurora1'))): part(f'back_aurora_{i+1}', curtain(i, cols), motion=[bend(.16, 7.3 + 2 * i, 1.1, .5), bob(.25, .05, 9, 13)], fade=('y', .75, .0))
part('back_whale', Art().fill('M-14,60C-10,20 -8,-10 -6,-34H6C8,-10 10,20 14,60Z', 'bi5').fill('M0,-24C-16,-40 -52,-34 -84,-62C-72,-26 -36,-12 0,-14C36,-12 72,-26 84,-62C52,-34 16,-40 0,-24Z', 'bi5').fill('M-58,-42C-40,-30 -20,-28 -6,-24C-22,-20 -46,-26 -58,-42Z', 'bi3', 0), (0, 60), motion=[bob(.02, .20, 8.5, 6), sway(5, 8.5)])
part('back_steam', Art().add(Art().ell(0, 0, 34, 28, 'steam', .5).ell(30, -34, 42, 34, 'steam', .5).ell(74, -70, 52, 38, 'steam', .5).ell(128, -96, 40, 26, 'steam', .5).ell(4, 0, 26, 21, 'steam', 0).ell(34, -34, 34, 27, 'steam', 0).ell(76, -70, 43, 31, 'steam', 0)), motion=[squash(6.4, x=(.94, 1.08), y=(.95, 1.06)), sway(3, 9)], fade=('y', .9, .35))
part('back_floe', Art().poly([(-110, 0), (-84, -30), (-50, -34), (-30, -76), (4, -92), (22, -48), (60, -40), (96, 0), (60, 14), (-70, 14)], 'bi1').poly([(4, -92), (22, -48), (60, -40), (96, 0), (60, 14), (0, 14), (-8, -40)], 'bi3', 0).poly([(-84, -30), (-50, -34), (-30, -76), (4, -92), (-20, -40), (-64, -8)], 'bil', 0).ell(-68, -44, 8, 15, 'dark', .5).ell(-48, -46, 7, 13, 'dark', .5).ell(-66, -41, 4.6, 11, 'white', 0).ell(-46, -43, 4, 9, 'white', 0).fill('M-62,-52l9,2l-9,3ZM-43,-53l8,2l-8,3Z', 'orange', 0), motion=[drift(.05, 34), bob(0, .04, 4.7), sway(1.2, 6.1)])
for n, x, y, d, k in (('back_aurora_2', 16, 4.6, .05, 1.1), ('back_aurora_1', 7, 4.2, .07, 1.2), ('back_1', 0, 8.2, .10, 2), ('back_steam', 9.7, 3.62, .10, .9), ('mist_1', 0, 7.0, .14, 2), ('back_2', 0, 8.4, .20, 2), ('mist_2', 0, 7.9, .25, 2), ('back_whale', 6.0, 9.15, .30, .7), ('back_3', 0, 8.7, .33, 2), ('back_floe', 12, 9.1, .36, .8), ('back_floe', 27, 9.35, .4, 1.)): show(n, x, y, d, k)
close('BackFireAndIce')

# ---- layer 3: a carved city on a green river, with an aqueduct, towers and a caravan
layer('BackRoseCity', 'back_rose_city', ('b87868', 'f4d8a4'))
def facade(w, h, seed):
    """A tomb front cut into the cliff: columns, a broken gable and a dark door."""
    a = Art().fill(f'M{-w*.62},8V{-h*1.14}H{w*.62}V8Z', 'br3', .7).fill(f'M{-w*.5},6V{-h}H{w*.5}V6Z', 'br2', .8); n = 4
    a.fill(f'M{-w*.56},{-h*.58}H{w*.56}V{-h*.52}H{-w*.56}Z', 'br1', .7).fill(f'M{-w*.56},{-h}L0,{-h*1.24}L{w*.56},{-h}Z' if seed % 2 else f'M{-w*.56},{-h}H{w*.56}V{-h*1.06}H{w*.30}L{w*.18},{-h*1.18}H{-w*.18}L{-w*.30},{-h*1.06}H{-w*.56}Z', 'br1', .8)
    for y0, y1 in ((-h * .96, -h * .58), (-h * .52, 4)): [a.fill(f'M{x-w*.045},{y1}L{x-w*.036},{y0}H{x+w*.036}L{x+w*.045},{y1}Z', 'brl', .6) for x in np.linspace(-w * .42, w * .42, n)]
    a.fill(f'M{-w*.09},4V{-h*.34}H{w*.09}V4Z', 'br5', .6); [a.fill(f'M{x-w*.05},{-h*.62}V{-h*.8}Q{x},{-h*.9} {x+w*.05},{-h*.8}V{-h*.62}Z', 'br5' if (i + seed) % 3 else 'glow_glass', .5) for i, x in enumerate((-w * .28, 0, w * .28))]; return a
def tower(h): return Art().fill(f'M-17,6V{-h}H17V6Z', 'br2', .8).fill(f'M4,6V{-h}H17V6Z', 'br3', 0).fill(f'M-22,{-h}H22V{-h-8}H18V{-h-14}H10V{-h-8}H4V{-h-14}H-4V{-h-8}H-10V{-h-14}H-18V{-h-8}H-22Z', 'br1', .7).fill(f'M-9,{-h-12}V{-h-36}H9V{-h-12}Z', 'br2', .7).fill(f'M-11,{-h-36}Q0,{-h-60} 11,{-h-36}Z', 'brn', .7).ell(0, -h - 54, 2.6, 2.6, 'gold', .4).fill(f'M-6,{-h*.62}V{-h*.78}Q0,{-h*.86} 6,{-h*.78}V{-h*.62}Z', 'glow_glass', .6).line(f'M-17,{-h*.5}H17M-17,{-h*.3}H17', .5)
def arches(n, w=40, h=74):
    a = Art(); a.fill(f'M0,4V{-h*1.62}H{n*w}V4Z', 'br2', .8)
    for i in range(n): x = i * w + w / 2; a.fill(f'M{x-w*.34},8V{-h*.62}A{w*.34},{w*.34} 0 0,1 {x+w*.34},{-h*.62}V8Z', 'br1', .7); [a.fill(f'M{u-w*.16},{-h*1.10}V{-h*1.28}A{w*.16},{w*.16} 0 0,1 {u+w*.16},{-h*1.28}V{-h*1.10}Z', 'br1', .5) for u in (x - w * .25, x + w * .25)]
    return a.fill(f'M-4,{-h*1.04}H{n*w+4}V{-h*.98}H-4ZM-6,{-h*1.66}H{n*w+6}V{-h*1.56}H-6Z', 'brl', .6)
def palm(s=1): 
    a = Art().fill(taper(curve((0, 4), (4, -30), (-4, -60), (6, -92)), np.linspace(8, 4, 24)), 'br5', .6); [a.fill(taper(curve((6, -92), (6 + 18 * k, -112 - 5 * (2 - abs(k))), (6 + 32 * k, -100), (6 + 38 * k, -70 - 12 * (2 - abs(k)))), np.sin(np.linspace(.2, 3.1, 24)) * 10), 'brn', .6) for k in (-1.3, -.8, -.25, .25, .8, 1.3)]; return a
s = Strip().crags(-130, 230, 24, 'br2', 'br1', 5); [s.put(Art().poly([(-k, 0), (0, -k * .84), (k, 0)], 'br1', .8).poly([(k * .16, 0), (0, -k * .84), (k, 0)], 'br3', 0).line(''.join(f'M{-k*q+k*o:.0f},{-k*.84*(1-q):.0f}h{k*w:.0f}' for q, o, w in ((.3, .1, .2), (.5, .2, .34), (.7, .05, .3), (.7, .6, .22), (.88, .3, .4))), .45), x, -128) for x, k in ((250, 120), (372, 78), (764, 150))]; s.land(-126, ((9, 2, 1), (4, 5, 0)), 'brl', .6).grain(71, 'cream', 'br1', 9, 13, 8, 2.4).part('back_1', 1.)
s = Strip().land(-54, ((9, 2, 0), (4, 5, 1)), 'br1', .6).grain(72, 'brl', 'br2', 8, 13); s.put(arches(7), 30, -44); [s.put(facade(w, h, i), x, -40) for i, (x, w, h) in enumerate(((420, 120, 170), (556, 96, 120)))]; [s.put(tower(h), x, -40) for x, h in ((330, 128), (650, 190), (900, 112))]
for i, (x, w, h) in enumerate(((705, 74, 66), (772, 62, 88), (832, 66, 58), (960, 60, 70))): s.put(Art().fill(f'M{-w/2},8V{-h}H{w/2}V8Z', ('br2', 'br1')[i % 2], .8).fill(f'M{w*.2},8V{-h}H{w/2}V8Z', 'br3', 0).fill(f'M{-w*.12},8V{-h*.34}Q0,{-h*.5} {w*.12},{-h*.34}V8Z', 'br5', .5).fill(f'M{-w*.36},{-h*.62}h11v-14h-11ZM{w*.0},{-h*.62}h11v-14h-11Z', 'glow_glass', .4).add(Art().fill(f'M{-w*.3},0A{w*.3},{w*.34} 0 0,1 {w*.3},0Z', 'brn', .7) if i % 2 else Art(), 0, -h), x, -36)
s.part('back_2')
s = Strip().land(-4, ((5, 2, 1), (3, 5, 0)), 'br3', .8); xs = np.linspace(-40, L + 40, 160); u = xs / L * math.tau; s.a.poly([*zip(xs, 22 + 5 * np.sin(u * 2)), *zip(xs[::-1], (64 + 7 * np.sin(u * 3 + 1))[::-1])], 'brn', .8); [s.a.fill(taper([(x, y + 3 * math.sin(x / L * math.tau * n)) for x in xs], [2.6 + 2.2 * math.sin(x / L * math.tau * n * 2 + n) for x in xs]), 'brn2', .3) for y, n in ((34, 3), (48, 4))]; s.land(84, ((8, 3, 2), (3, 7, 0)), 'br4')
[s.put(palm(), x, y, k, x % 2 > 0) for x, y, k in ((70, 0, .9), (101, 4, .7), (380, 0, .8), (505, 86, 1.25), (547, 90, .95), (733, 2, .75), (760, 0, 1), (935, 88, 1.2))]; s.part('back_3')
mist('mist_1', 25, 'brl', 4, .05, .75); mist('mist_2', 29, 'br1', 4, .08, .7)
def camel(rider): 
    a = Art().fill('M-40,-52C-30,-60 -20,-78 -8,-76C4,-78 12,-58 26,-54C36,-52 40,-66 44,-82C48,-90 62,-92 72,-84L70,-78L56,-76C54,-60 50,-40 36,-36H-34C-42,-38 -44,-46 -40,-52Z', 'br5').fill('M-24,-62L6,-66L12,-40H-22Z', 'bct' if rider else 'brn', .7)
    if rider: a.fill('M-16,-66C-16,-90 -8,-98 0,-98C10,-96 12,-80 10,-66Z', 'brl', .8).ell(-1, -104, 8, 9, 'br4', .7).fill('M-10,-104C-10,-118 10,-118 9,-104Z', 'brl', .7)
    return a
for i in (0, 1): part(f'back_camel_{i+1}', camel(i == 0), motion=[drift(.13, 34), bob(0, .012, .9)])
part('back_camel_leg', Art().fill('M-5,-4H5L3,40H7V44H-4L-3,16Z', 'br5', .7), motion=[sway(15, 1.8)])
part('back_sail_boat', Art().fill('M-70,0C-40,10 40,10 74,-8C64,18 40,24 0,24C-40,24 -60,16 -70,0Z', 'br5').fill('M-8,0L-4,-104H0L2,0Z', 'br4', .7).fill('M-58,-24C-30,-60 10,-110 46,-146C40,-96 24,-40 4,-10C-16,-20 -36,-24 -58,-24Z', 'brl').line('M-40,-34C-20,-34 0,-30 10,-24M-14,-62C2,-62 18,-58 26,-52', .6), (0, 10), motion=[drift(.07, 34), bob(0, .03, 4.1), sway(1.6, 5.3)])
part('back_birds', Art().add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'br5', 3.4), 0, 0).add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'br5', 4), 48, 22, .8).add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'br5', 4), -46, 26, .75).add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'br5', 4), 88, 50, .6).ell(0, 0, .1, .1, 'br5', 0), motion=[drift(.3, 34), bob(.1, .12, 3.7, 6), squash(.9, y=(.55, 1.2))])
for n, x, y, d, k in (('back_1', 0, 8.6, .10, 2), ('mist_1', 0, 6.5, .13, 2), ('back_birds', 4, 4.0, .16, .6), ('back_2', 0, 8.6, .20, 2), ('mist_2', 0, 8.05, .25, 2), ('back_3', 0, 8.7, .33, 2), ('back_sail_boat', 9, 9.25, .33, .62)): show(n, x, y, d, k)
for i in range(4):
    x = 2.4 + i * 1.05; t = f'cam{i}'; [show('back_camel_leg', x + dx * .42, 8.72 - 44 / UNIT * .42, .33, .42, parent=t, phase=p) for dx, p in ((-.20, .5), (.16, 0))]; show(f'back_camel_{1 + (i % 2)}', x, 8.72, .33, .42, tag=t, phase=.2 * i); [show('back_camel_leg', x + dx * .42, 8.72 - 44 / UNIT * .42, .33, .42, parent=t, phase=p) for dx, p in ((-.13, 0), (.23, .5))]
close('BackRoseCity')

# ---- layer 4: red plains at evening, with the great rock, an avenue of baobabs and a balloon
layer('BackRedEarth', 'back_red_earth', ('8c5466', 'f6cc84'))
def far_pad(a, x, y, w, h, c, l, seed, k=.7):
    """A flat pad of leaves far away: a ragged edge above, level below, light on top and a few leaves in the shade."""
    r = random.Random(seed); n = max(5, int(w / 5)); top = []
    for i in range(n + 1): u = i / n * 2 - 1; v = -h * (1 - u * u) ** .55; top += [(x + u * w, y + v + r.uniform(0, .10) * h), (x + (u + 1 / n) * w, y - h * (max(0, 1 - (u + 1 / n) ** 2)) ** .55 - h * r.uniform(.10, .26))] if i < n else [(x + w, y)]
    low = [(x + u * w, y + h * .34 * (1 - u * u) + r.uniform(-.06, .06) * h) for u in np.linspace(.9, -.9, 9)]; a.poly(top + low, c, k)
    a.poly([(x + u * w * .80 - w * .06, y - h * (1 - u * u) ** .55 * .84 + h * .04) for u in np.linspace(-1, 1, 15)] + [(x + u * w * .80 - w * .06, y - h * (.30 + r.uniform(0, .20)) * (1 - u * u) ** .4 + h * .04) for u in np.linspace(.9, -.9, 13)], l, 0)
    for _ in range(int(w / 6)): u = r.uniform(-.75, .75); a.fill(taper([(x + u * w, y + h * .10), (x + u * w + 3, y - h * .10), (x + u * w + 7, y - h * .16)], [1, 3, .8]), l, 0)
    return a
def baobab(c, l, g):
    a = Art().fill('M-26,6C-18,-40 -22,-90 -16,-130H16C22,-90 18,-40 28,6Z', c).fill('M-19,4C-13,-40 -16,-90 -11,-128H-4C-8,-90 -6,-40 -8,4Z', l, 0)
    for x1, y1, w in ((-62, -166, 11), (-36, -182, 10), (-6, -190, 10), (24, -184, 10), (58, -168, 11)): a.fill(taper(curve((x1 * .15, -126), (x1 * .2, -146), (x1 * .8, -150), (x1, y1)), np.linspace(w, 4, 24)), c, .8)
    for x, y, w in ((-64, -170, 26), (-34, -187, 22), (0, -195, 24), (30, -188, 22), (62, -172, 26)): far_pad(a, x, y + 5, w * 1.06, 17, g, 'bdg', int(x) + 90)
    return a
def rock(): return Art().fill('M-250,10C-236,-60 -210,-92 -160,-98C-100,-112 60,-116 130,-100C190,-92 226,-50 246,10Z', 'bd3').fill('M-250,10C-236,-60 -210,-92 -160,-98L-60,-107C-100,-80 -120,-40 -126,10Z', 'bd2', 0).line('M-190,-84C-200,-50 -200,-20 -206,4M-130,-96C-140,-60 -134,-30 -140,4M-60,-102C-66,-60 -60,-40 -64,4M10,-104C6,-70 14,-30 8,4M80,-102C84,-60 76,-30 84,4M146,-92C156,-60 152,-30 160,4', .8)
def snowcap(): return Art().fill('M-300,20C-190,-20 -130,-110 -70,-146C-30,-162 40,-162 76,-144C140,-104 200,-20 310,20Z', 'bd4').fill('M-70,-146C-30,-162 40,-162 76,-144C96,-130 112,-114 126,-98L96,-108L84,-86L56,-118L30,-92L4,-122L-26,-94L-50,-118L-76,-92L-94,-104L-118,-90C-100,-112 -86,-134 -70,-146Z', 'bdl', .7)
def thorn(): 
    a = Art().fill(taper(curve((0, 4), (3, -24), (-4, -40), (-20, -66)), np.linspace(7, 3, 24)), 'bd5', .6).fill(taper(curve((0, -20), (6, -40), (16, -50), (30, -66)), np.linspace(5, 3, 24)), 'bd5', .6); return far_pad(far_pad(far_pad(a, -27, -62, 33, 15, 'bdg2', 'bdg', 5), 34, -63, 32, 15, 'bdg2', 'bdg', 8), 3, -70, 42, 20, 'bdg2', 'bdg', 3)
Strip().land(-170, ((10, 2, 0), (5, 5, 2)), 'bd2', .6).put(snowcap(), 260, -160, .9).put(rock(), 720, -146, .8).land(-140, ((6, 2, 2), (4, 6, 0)), 'bd1', .7).grain(61, 'bdl', 'bd2', 9, 13, 8, 2.4).part('back_1', 1.)
s = Strip().land(-62, ((8, 2, 1), (4, 5, 0)), 'bd2', .8).grain(62, 'bd1', 'bd3', 2, 11, 7, 2.6); [s.put(baobab('bd4', 'bd3', 'bdg2'), x, y, k, i % 2 > 0) for i, (x, y, k) in enumerate(((560, -60, .62), (850, -60, .62), (490, -52, .82), (915, -50, .84), (400, -42, 1.1), (80, -40, 1.14)))]; s.put(thorn(), 250, -56, .8).put(thorn(), 710, -58, .6).put(thorn(), 680, -56, .42); s.land(-38, ((5, 3, 2), (3, 7, 1)), 'bd3', .7).grain(63, 'bd2', 'bd4', 8, 14).tufts(64, 'bdg', 18).tufts(65, 'bd4', 14, 30, 130).part('back_2')
s = Strip().land(0, ((9, 2, 0), (4, 5, 2)), 'bd4').grain(66, 'bd3', 'bd5', 7, 18, 10, 3.6).tufts(67, 'bdg2', 20, 8, 120, 1.2)
for x, y, k in ((120, 4, 1.2), (420, 6, 1), (650, 4, 1.5), (900, 2, .9)): s.put(thorn(), x, y, k)
for x, k in ((40, 1), (230, 1.3), (330, .8), (540, 1.2), (780, 1), (840, .7)): s.put(Art().fill('M-22,8C-20,-30 -14,-50 -8,-60C-4,-40 0,-66 6,-72C10,-46 18,-30 22,8Z', 'bd5', .8).line('M-8,-20q5,-4 9,0M2,-40q4,-3 7,0', .5) if x % 4 else Art().add(Art().fill('M-30,6C-34,-20 -36,-34 -44,-44C-30,-36 -26,-28 -20,-14C-20,-40 -16,-50 -18,-66C-8,-46 -6,-30 -2,-10C2,-32 10,-44 18,-54C14,-36 14,-22 16,-8C24,-22 32,-28 44,-32C32,-20 30,-8 28,6Z', 'bdg2', .7)), x, 4, k * .8)
s.part('back_3')
mist('mist_1', 35, 'bdl', 4, .05, .7); mist('mist_2', 39, 'bd1', 4, .08, .65)
def balloon():
    a = Art().fill('M-10,96L-30,58M0,0Z', 'bd5', 0).fill('M0,-120C62,-120 92,-76 88,-34C84,6 44,40 20,70H-20C-44,40 -84,6 -88,-34C-92,-76 -62,-120 0,-120Z', 'cream')
    for x0, x1, c in ((-88, -52, 'bct'), (-18, 18, 'bct'), (52, 88, 'bct')): f = lambda x: f'C{x},-76 {x*.95:.0f},0 {x*.22:.0f},70'; b = lambda x: f'C{x*.95:.0f},0 {x},-76 0,-120'; a.fill(f'M0,-120{f(x0)}H{x1*.22:.0f}{b(x1)}Z', c, .7)
    return a.fill('M-22,70H22L16,82H-16Z', 'glow_lava', .7).line('M-18,82L-14,106M18,82L14,106', .7).fill('M-17,106H17L14,128H-14Z', 'wood').ell(-6, 100, 5, 6, 'br5', .5).ell(6, 99, 5, 6, 'br5', .5)
part('back_balloon', balloon(), (0, -40), motion=[drift(.07, 34), bob(.06, .16, 7.1, 11), sway(1.8, 6.2)])
part('back_giraffe', Art().fill('M-34,-60C-20,-70 6,-74 18,-72L46,-140C48,-150 58,-152 70,-142L68,-137L56,-137L34,-62C32,-48 28,-42 22,-40H-30C-40,-44 -40,-54 -34,-60Z', 'bd5').line('M49,-149l-2,-9M55,-150l1,-9', 1).fill('M-36,-56C-44,-46 -44,-36 -42,-28L-39,-30L-38,-46Z', 'bd5', .6), motion=[drift(.10, 34), bob(0, .012, 1.1), sway(.8, 2.2)])
part('back_giraffe_leg', Art().fill('M-5,-4H5L3,44H-3Z', 'bd5', .7), motion=[sway(12, 2.2)])
part('back_birds', Art().add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'bd5', 3.4), 0, 0).add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'bd5', 4), 48, 22, .8).add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'bd5', 4), -46, 26, .75).add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'bd5', 4), 88, 50, .6).ell(0, 0, .1, .1, 'bd5', 0), motion=[drift(.26, 34), bob(.1, .12, 3.7, 6), squash(1., y=(.55, 1.2))])
part('back_sun', Art().ell(0, 0, 92, 92, 'glow_sun', 0).ell(0, 0, 76, 76, 'glow_core', 0))
for n, x, y, d, k in (('back_sun', 8.6, 5.0, .03, 1.), ('back_1', 0, 8.5, .10, 2), ('mist_1', 0, 6.7, .13, 2), ('back_birds', 7, 3.9, .16, .6), ('back_balloon', 12.4, 4.6, .18, .62), ('back_balloon', 23, 4.0, .14, .36), ('back_2', 0, 8.5, .21, 2), ('mist_2', 0, 8.0, .25, 2)): show(n, x, y, d, k)
for i, (x, k) in enumerate(((5.0, .8), (6.3, .7), (7.2, .46))):
    t = f'gir{i}'; y = 8.95 - 40 / UNIT * k; [show('back_giraffe_leg', x + dx * k, y - 42 / UNIT * k + .3 * k, .33, k, parent=t, phase=p) for dx, p in ((-.20, .5), (.16, 0))]; show('back_giraffe', x, y + .3 * k, .33, k, tag=t, phase=.3 * i); [show('back_giraffe_leg', x + dx * k, y - 42 / UNIT * k + .3 * k, .33, k, parent=t, phase=p) for dx, p in ((-.13, 0), (.10, .5))]
show('back_3', 0, 9.0, .34)
close('BackRedEarth')

# ---- layer 5: a sea with no shore, standing stones, stone faces and a lighthouse
layer('BackEdgeOfTheSea', 'back_edge_of_the_sea', ('3c7490', 'd4e0c0'))
def moai(c, l): return Art().fill('M-24,8V-30C-24,-36 -16,-38 -18,-46L-20,-88C-18,-104 18,-104 22,-90L20,-46C18,-40 26,-36 26,-30V8Z', c).fill('M-20,-88C-18,-104 18,-104 22,-90L21,-80H-20Z', c, .8).fill('M2,-80L12,-52H-2Z', l, .6).fill('M-15,-78H-3V-70H-15ZM7,-78H18V-70H8Z', 'bs5', .4).line('M-8,-44H12M-20,-30V4', .7).fill('M-18,-60L-16,-46C-16,-38 -22,-36 -22,-28V4H-14V-40Z', l, 0)
def towers(): return Art().poly([(-190, 40), (-150, -60), (-110, -90), (-96, -240), (-70, -286), (-48, -240), (-40, -130), (-22, -150), (-6, -300), (22, -340), (46, -296), (58, -160), (80, -180), (92, -268), (116, -296), (140, -250), (156, -110), (200, -60), (250, 40)], 'bs3').poly([(-190, 40), (-150, -60), (-110, -90), (-96, -240), (-70, -286), (-76, -120), (-110, 30)], 'bs2', 0).poly([(-22, -150), (-6, -300), (22, -340), (14, -160), (-20, 20), (-50, 30)], 'bs2', 0).poly([(80, -180), (92, -268), (116, -296), (108, -140), (84, 30), (50, 30)], 'bs2', 0).line('M-70,-286L-60,-140L-80,20M22,-340L30,-150L10,30M116,-296L122,-140L130,20', .7)
def castle(): return Art().fill('M-120,30C-100,-10 -80,-26 -40,-30H50C90,-24 110,0 130,30Z', 'bs3').fill('M-46,-28V-74H-28V-66H-20V-74H-12V-66H-4V-110H4V-116H10V-110H18V-116H24V-110H32V-28Z', 'bs4', .8).fill('M32,-28V-60H52V-52H58V-28Z', 'bs4', .7).fill('M10,-84h7v13h-7ZM-32,-52h7v12h-7Z', 'glow_glass', .4)
def rows(s, y, h, n, cols, count=4):
    """Rows of long low swells, each row nearer and larger, with cut lines that follow their backs."""
    x = np.linspace(-40, L + 40, 300); u = x / L * math.tau
    for j in range(count):
        m = n - j; hh = h * (1 + .3 * j); q = u * m + 2.3 * j; top = y + 24 * j - hh * (.42 * np.sin(q) + .13 * np.sin(2 * q + 1.1) + .12 * np.sin(3 * u + j)); s.a.poly([*zip(x, top), (L + 40, y + 24 * j + 70), (-40, y + 24 * j + 70)], cols[j], .8)
        for i in range(m):
            for k, (off, w) in enumerate(((7, .30), (14, .20))):
                c = ((i + .28 + .16 * k) * math.tau - 2.3 * j) / m / math.tau * L % L; t = np.linspace(-1, 1, 18)
                for o in (-L, 0, L): p = c + o + w * L / m * t; s.a.fill(taper(np.stack([p, np.interp(p % L, x, top) + off * (.8 + .2 * j)], 1), (2.6 + .7 * j) * (1 - t * t) ** .7 + .2), 'bsl', 0)
    s.a.fill(f'M-40,{y+24*count}H{L+40}V230H-40Z', cols[-1], 0); return s
s = Strip().crags(-120, 110, 44, 'bs2', 'bs1', 7).put(towers(), 330, -110, .78).put(castle(), 780, -112, .9).land(-110, ((3, 3, 0),), 'bs1', .5).part('back_1', 1.)
s = rows(Strip(), -86, 11, 12, ('bs2', 'bs2', 'bs3'), 3); s.put(Art().fill('M-220,30C-190,-14 -110,-22 0,-22C120,-22 200,-10 226,30Z', 'bs3').fill('M-150,-20H150V-8H-150Z', 'bs4', .7), 520, -46)
for x, k in ((420, .9), (466, .96), (514, .86), (562, .94), (612, .9)): s.put(moai('bs4', 'bs3'), x, -64, k)
[s.put(Art().fill(path(blob(int(x), 40, 46, .14)) + 'Z', 'bs4').fill(path(blob(int(x), 22, 30, .12) + [-12, -8]) + 'Z', 'bs3', 0), x, -30, k) for x, k in ((120, 1.3), (172, .7), (850, 1))]; s.land(-24, ((3, 6, 0), (2, 9, 1)), 'bs3', .7).part('back_2')
rows(Strip(), 0, 17, 8, ('bs4', 'bs4', 'bs5'), 3).part('back_3', motion=[drift(.10, 14), bob(0, .05, 4.6)])
rows(Strip(), 0, 13, 11, ('bs3', 'bs4', 'bs4'), 3).part('back_waves', motion=[drift(-.07, 14), bob(0, .04, 5.3)])
mist('mist_1', 45, 'bsl', 4, .06, .75); mist('mist_2', 49, 'bs1', 4, .10, .7)
part('back_whale', Art().fill('M-150,40C-140,-20 -80,-64 10,-62C70,-60 100,-36 112,-6C90,16 60,30 20,40Z', 'bs5').fill('M112,-6C90,16 60,30 20,40H-40C0,30 60,14 112,-6Z', 'bsl', .7).line('M20,34L80,12M-4,36L60,14M-28,38L36,18', .6).ell(74, -14, 3.4, 3.4, 'bsl', .5).fill('M-10,20C-20,44 -40,56 -56,58C-52,40 -40,20 -26,12Z', 'bs4', .8), (-40, 60), motion=[drift(.09, 34), bob(.1, .26, 9.3, 14), sway(9, 9.3)])
part('back_spout', Art().fill(taper(curve((0, 4), (-2, -30), (-8, -56), (-34, -64)), np.linspace(4, 13, 24)), 'bsl', .7).fill(taper(curve((0, 4), (2, -34), (12, -62), (38, -62)), np.linspace(4, 13, 24)), 'bsl', .7).ell(-40, -56, 8, 8, 'bsl', .6).ell(44, -54, 8, 8, 'bsl', .6).ell(4, -76, 6, 6, 'bsl', .6), motion=[squash(9.3, x=(.2, 1), y=(-.1, 1))])
part('back_ship', Art().fill('M-100,0H-70V-14H60C76,-20 92,-22 116,-24C100,6 84,24 64,28H-66C-84,24 -94,14 -100,0Z', 'bs5').line('M-60,-6H70', .6).stroke('M-46,-14V-120M14,-14V-146M66,-16V-108M96,-24L140,-50', 'bs5', 5).fill('M-78,-34C-70,-60 -70,-80 -76,-108H-22C-14,-80 -14,-60 -20,-34C-40,-28 -60,-28 -78,-34Z', 'bsl').fill('M-22,-30C-12,-64 -14,-100 -20,-136H44C54,-100 54,-64 46,-30C26,-24 0,-24 -22,-30Z', 'bsl').fill('M46,-32C54,-56 54,-76 50,-98H88C96,-76 96,-56 90,-32C76,-28 60,-28 46,-32Z', 'bsl').fill('M14,-146L44,-154L14,-160Z', 'bct', .6), (0, 20), motion=[drift(.06, 34), bob(0, .05, 5.1), sway(2.6, 6.7)])
part('back_gulls', Art().add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'bsl', 4), 0, 0).add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'bsl', 4.4), 52, 20, .8).add(Art().stroke('M-16,-6Q-8,-14 0,0Q8,-14 16,-6', 'bsl', 4.4), -40, 30, .7).ell(0, 0, .1, .1, 'bsl', 0), motion=[drift(.24, 34), bob(.1, .14, 4.1, 7), squash(1.1, y=(.6, 1.2))])
for n, x, y, d, k in (('back_1', 0, 8.3, .09, 2), ('mist_1', 0, 6.7, .12, 2), ('back_gulls', 5, 4.4, .16, .7), ('back_2', 0, 8.4, .18, 2), ('back_ship', 13.5, 8.05, .22, .62), ('back_waves', 0, 8.4, .25, 2), ('back_whale', 6.5, 8.9, .29, .72), ('back_3', 0, 9.0, .35, 2)): show(n, x, y, d, k)
PLACES[S][-2]['tag'] = 'wh'; PLACES[S].insert(-1, dict(part='back_spout', x=6.7, y=8.42, depth=.29, phase=PLACES[S][-2]['phase'], scale=.6, parent='wh'))
close('BackEdgeOfTheSea')

# ---- the Seam: a dark without end, where whole islands of broken pots hang on threads of gold
layer('BackTheSeam', 'back_the_seam', ('1c2450', '6c6490'))
def goldline(a, seed, x, y, n, step, w, spread=.5):
    """A vein that wanders, forks and thins to nothing at both ends."""
    r = random.Random(seed)
    def run(x, y, ang, n, w, left):
        p = [(x, y)]; k = ang; n *= 4; d = step / 4
        for i in range(n): k += r.uniform(-spread, spread) * .55; k = ang + (k - ang) * .93; p.append((p[-1][0] + d * math.cos(k), p[-1][1] + d * math.sin(k)))
        u = np.linspace(0, 1, n + 1); q = w * np.interp(u, [0, .12, .5, 1], [.15 if left == 2 else .7, .8, 1, .05]) * (1 + .28 * np.sin(u * n * .9 + seed) + np.array([r.uniform(-.15, .15) for _ in u]))
        if left: [run(*p[i], ang + s * r.uniform(.5, 1.), max(2, int((n - i) / 4 * .5)), w * .6, left - 1) for s, i in zip((1, -1) * n, range(r.randrange(4, 9), n - 4, r.randrange(8, 13)))]
        a.fill(taper(p, q), 'glow_seam', 0).fill(taper(p, q * .3), 'glow_seam1', 0)
    run(x, y, r.uniform(-.25, .25), n, w * 1.25, 2)
def island(seed, w, cols=('bg3', 'bg2', 'bg1')):
    """Half of a great broken bowl with a garden on its rim, turned over in the dark."""
    r = random.Random(seed); a = Art(); h = w * .52; e = [(-w / 2 + w * i / 9, r.uniform(-w * .05, w * .05) * (0 < i < 9)) for i in range(10)]; b = curve((w / 2, 0), (w * .40, h * .8), (w * .14, h), (0, h)); c = curve((0, h), (-w * .14, h), (-w * .40, h * .8), (-w / 2, 0))
    a.poly([*e, *b, *c[1:]], cols[0]).poly([*e[:4], *curve((-w * .16, 0), (-w * .16, h * .5), (-w * .1, h * .8), (0, h)), *c[1:]], cols[1], 0).fill(f'M{-w*.12},{h*.96}H{w*.12}L{w*.10},{h*1.12}H{-w*.10}Z', cols[0], .8); [a.line(path(curve((-w * (.48 - k * .3), h * k), (-w * .2, h * (k + .17)), (w * .2, h * (k + .17)), (w * (.48 - k * .3), h * k))), .6) for k in (.16, .3)]
    for q in range(2): goldline(a, seed + q, -w * .3 + q * w * .34, h * (.12 + .3 * q), 3, w * .10, w * .035, .9)
    for i in range(3): x = r.uniform(-.36, .36) * w; k = w / 190 * r.uniform(.6, 1); a.fill(f'M{x-3*k},4L{x-1*k},{-30*k}H{x+2*k}L{x+4*k},4Z', 'bg5', .6); [a.ell(x + u * k, -v * k, 19 * k, 9 * k, cols[2] if i % 2 else cols[1], .7) for u, v in ((-10, 30), (12, 38), (0, 50))]
    return a
s = Strip(); s.a.fill(f'M-40,-420H{L+40}V230H-40Z', 'bg4', 0)
r = random.Random(3)
for i in range(70): x, y = r.uniform(0, L), r.uniform(-400, 120); k = r.uniform(1.2, 3); s.put(Art().ell(0, 0, k, k, 'glow_seam1' if i % 3 else 'bgl', 0), x, y)
for i, (x, y) in enumerate(((60, -330), (380, -250), (640, -360), (240, -90), (760, -120))): b = Art(); goldline(b, i + 4, 0, 0, 8, 34, 6 - i * .6); s.put(b, x, y)
s.part('back_1', 1, fade=None)
s = Strip().crags(-10, 170, 61, 'bg3', 'bg2', 6); [s.put(Art().fill(f'M{-w*.5},20V{-h}H{w*.5}V20Z', 'bg3').fill(f'M{-w*.5},20V{-h}H{-w*.2}V20Z', 'bg2', 0).fill(f'M{-w*.7},{-h}H{w*.7}V{-h-12}H{-w*.7}Z', 'bg2', .8).fill(taper([(-w * .5, -h * .4), (-w * .1, -h * .45), (w * .1, -h * .62), (w * .5, -h * .7)], [5, 6, 5, 4]), 'glow_seam', 0), x, -20) for x, w, h in ((120, 40, 230), (470, 48, 300), (790, 42, 190))]; s.land(-16, ((6, 3, 0), (4, 7, 1)), 'bg3', .7)
b = Art(); goldline(b, 40, 0, 0, 9, 40, 7, .5); s.put(b, 200, -6); s.part('back_2')
s = Strip().land(0, ((10, 2, 0), (5, 5, 2)), 'bg5')
for x, k in ((60, 1), (300, .8), (530, 1.2), (830, .9)): s.put(Art().poly([(-60, 14), (-52, -20), (-30, -8), (-14, -52), (6, -22), (24, -40), (40, -4), (58, 14)], 'bg4').poly([(-52, -20), (-30, -8), (-14, -52), (-10, 10), (-54, 12)], 'bg2', 0).fill(taper([(-14, -50), (-6, -26), (-12, -6), (0, 10)], [3, 5, 4, 5]), 'glow_seam', 0), x, 2, k)
b = Art(); goldline(b, 51, 0, 0, 8, 40, 9, .4); s.put(b, 340, 34).part('back_3')
mist('mist_1', 55, 'bgl', 4, .04, .5); mist('mist_2', 59, 'bg1', 4, .07, .6); fall('back_gold_fall', ['b07c28', 'e8b040', 'fce49c'], 4)
for i, w in enumerate((330, 230, 150)): part(f'back_island_{i+1}', island(70 + i, w), motion=[bob(.08, .12, 8.1 + i * 1.7, 13 + i), sway(1.4, 9.7 + i)])
part('back_crane', Art().fill('M-40,0L6,-10L60,-34L46,-14L20,10L-6,14Z', 'cream').fill('M-40,0L6,-10L20,10L-6,14Z', 'cream2', .6).fill('M60,-34L78,-28L56,-24Z', 'bct', .6).fill('M-40,0L-66,-22L-30,-8Z', 'cream', .7), motion=[drift(.20, 34), bob(.08, .14, 3.4, 7)])
part('back_crane_wing', Art().fill('M-14,0L-6,-66L16,2Z', 'cream').fill('M-6,-66L16,2L4,2Z', 'cream2', .6), motion=[squash(1.7, y=(1, -.35))])
part('back_leaf', Art().poly([(-11, -3), (-2, -10), (10, -6), (12, 4), (1, 9), (-9, 6)], 'glow_seam', .5).poly([(-11, -3), (-2, -10), (1, 9), (-9, 6)], 'glow_seam1', 0), motion=[drift(.06, 30), bob(.3, .5, 9.1, 7.3), squash(2.9, x=(-1, 1)), sway(40, 5.3)])
for n, x, y, d, k in (('back_1', 0, 8.4, .06, 2), ('back_island_3', 5.8, 4.3, .10, .8), ('back_island_2', 17, 5.0, .11, .8), ('back_gold_fall', 14.2, 2.2, .13, 1.6), ('mist_1', 0, 6.4, .12, 2), ('back_2', 0, 8.7, .18, 2), ('back_island_1', 9.8, 4.2, .22, .8), ('back_island_3', 24, 4.7, .24, 1.1), ('mist_2', 0, 8.1, .26, 2), ('back_3', 0, 9.2, .34, 2)): show(n, x, y, d, k)
for i, (x, y) in enumerate(((3, 5.6), (4.1, 5.15), (5.3, 5.7))): show('back_crane', x, y, .28, .42, tag=f'cr{i}'); show('back_crane_wing', x, y - .02, .28, .42, parent=f'cr{i}', phase=.2 * i)
for i in range(12): show('back_leaf', i * 2.4, 4.2 + (i * 37 % 10) / 2.2, .3, .5 + (i % 3) * .2)
close('BackTheSeam')

if __name__ == '__main__':
    for folder, (scene, sky, parts, places) in SETS.items():
        if sys.argv[2:] and scene[5:] not in sys.argv[2:]: continue
        PARTS.clear(); PARTS.update(parts); PLACES.clear(); PLACES.update(places); out = f'{sys.argv[1]}/{folder}'; export(out)
        d = json.load(open(f'{out}/parts.json')); d['sky'] = ['#' + c for c in sky]; json.dump(d, open(f'{out}/parts.json', 'w'), indent=1)
