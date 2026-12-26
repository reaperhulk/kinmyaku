"""The 21 things the player mends with gold, each drawn broken and mended, on a street 40 tiles wide.
Usage: village_repairs.py OUTDIR [PART ...]     writes the parts of village.py as well, so run this one for Art/parts/Village

Both states come from one drawing. Broken: faded colours, dark windows, tiles missing, cracks, and moss and
flowers that have moved in. Mended: every one of those same cracks is filled with gold, as in kintsugi.
Placements carry `repair` (the name in Village.swift) and `mended`. Parts without them are always there.
Letters on signs are outlines from Shippori Mincho and Dela Gothic One (SIL Open Font License).
"""
from parts import *
import village as V
OWN = dict(PARTS); VILLAGE = list(PLACES['village'])
from cedar_roots import blob, path, arc
from sea import claw
PARTS.clear(); PARTS.update(OWN); PLACES.clear(); PLACES['village'] = VILLAGE; S = 'street'
BACK = [dict(q) for q in VILLAGE]
GLYPHS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'glyphs.json')))
WORN = dict(wall='wallw', plaster='wallw', wood='woodw', wood2='wood2w', tile='tilew', tile2='tile2w', red='redw', red2='red2w', gold='goldw', cream='creamw', white='creamw', trim='creamw', teal='tealw', teal2='tealw', noren='norenw', stone='stonew', stone2='stone2w', straw='strawb', strawd='shade', pine='tealw', pine2='tile2w', steel='ag3', copper='tealw', copper2='tile2w', brick='redw', brick2='red2w', glow_paper='pane', glow_core='pane', glow_lava='crust2', glow_hot='crust', glow_glass='pane', dry1='strawb', cu2='woodw', cu3='wood2w', brass='goldw', cloud2='ag3', namako='stone2w')

class House(Art):
    """A drawing that knows whether it is mended."""
    def __init__(self, mended, seed=1): super().__init__(); self.m = mended; self.W = None; self.r = random.Random(seed)
    def rect(self, x0, y0, x1, y1, c, key=1.): return self.fill(f'M{x0},{y0}H{x1}V{y1}H{x0}Z', c, key)
    def base(self, w): self.W = w - 24; self.rect(-w, -14, w, 6, 'stone'); [self.line(f'M{x},-14V6', .5) for x in range(-w + 40, w, 44)]; return self
    def walls(self, w, top, dado=52):
        self.rect(-w, top, w, -14, 'wall')
        if dado: self.rect(-w, -14 - dado, w, -14, 'wood'); [self.line(f'M{x},{-12-dado}V-15', .4) for x in range(-w + 14, w, 17)]
        return self
    def posts(self, xs, top, w=11, bottom=-14): [self.rect(x - w / 2, top, x + w / 2, bottom, 'wood2', .8) for x in xs]; return self
    def roofed(self, cx, y0, y1, r0, r1, cols=16, holes=(), tile='tile', tile2='tile2'):
        roof(self, cx, y0, y1, r0, r1, tile, tile2, cols=cols)
        def P(s, t): return cx + s * (r0 + (r1 - r0) * t ** 1.45), y0 + (y1 - y0) * t ** .82 - 26 * abs(s) ** 5 * t ** 2
        for s, t, ds, dt in holes:
            n = 9; g = [self.r.uniform(.72, 1.1) for _ in range(n)]; e = [P(s + ds * g[i] * math.cos(i * 6.283 / n), min(max(t + dt * g[i] * math.sin(i * 6.283 / n), .03), .97)) for i in range(n)]
            if self.m: self.seam(e + e[:1], 5); self.seam([e[1], P(s + ds * 1.9, min(t + dt * .9, .95)), P(s + ds * 2.4, min(t + dt * 1.6, .97))], 4); self.seam([e[5], P(s - ds * 1.7, max(t - dt * .7, .03))], 4)
            else:
                self.poly(e, 'crust2', 1.); x0, y_ = e[4]; x1 = e[0][0]
                for k in (.3, .62): a, b = P(s - ds * .8, t + dt * (k * 2 - 1)), P(s + ds * .8, t + dt * (k * 2 - 1)); self.fill(taper([a, b], [7, 7]), 'wood', .6)
                for k in range(2): x, y = P(s + ds * self.r.uniform(-1.3, 1.3), min(t + dt * 1.5 + .06 * k, .9)); self.add(Art().fill('M-11,-8H11L9,9H-9Z', 'tile2', .8), x, y, 1, False, self.r.uniform(-50, 50))
        return self
    def seam(self, pts, w=5.):
        """A crack. Dark when broken, and a raised line of gold when mended."""
        p = np.array(pts, float); q = [p[0]]
        for a, b in zip(p[:-1], p[1:]): d = b - a; n = np.array([-d[1], d[0]]) / (np.hypot(*d) + 1e-6); m = max(1, int(np.hypot(*d) / 17)); q += [a + d * (i + 1) / m + n * (self.r.uniform(-4, 4) if i < m - 1 else 0) for i in range(m)]
        q = np.array(q); k = np.linspace(0, 1, len(q))
        if self.m: return self.fill(taper(q, w * 1.25 * (.8 + .2 * np.sin(k * 9))), 'glow_gold', .42)
        return self.fill(taper(q, w * .62 * (1 - .4 * k)), 'dark', .3)
    def crack(self, x, y, angle, L):
        """A branching crack from x, y; angle in degrees, 90 is down."""
        def run(p, g, L):
            o = [p]
            for i in range(max(2, int(L / 20))): g += self.r.uniform(-.5, .5); p = (p[0] + 20 * math.cos(g), min(p[1] + 20 * math.sin(g), 2)); p = (min(max(p[0], -self.W), self.W), p[1]) if self.W else p; o.append(p)
            return o, g
        g = math.radians(angle); o, _ = run((x, y), g, L); b, _ = run(o[len(o) // 2], g + self.r.choice([-.9, .9]), L * .45); self.seam(b, 4); return self.seam(o, 5.5)
    def window(self, x, y, w, h, nx=3, ny=3):
        if self.m: shoji(self, x, y, w, h, nx, ny); return self
        self.rect(x, y, x + w, y + h, 'pane'); self.rect(x, y, x + w, y + h * .4, 'pane2', 0)
        for _ in range(2): i, j = self.r.randrange(nx), self.r.randrange(ny); u, v = x + w * i / nx, y + h * j / ny; self.fill(f'M{u+2},{v+2}L{u+w/nx-3},{v+4}L{u+w/nx*.7},{v+h/ny*.5}L{u+w/nx-4},{v+h/ny-3}L{u+3},{v+h/ny*.7}Z', 'crust2', .4)
        [self.stroke(f'M{x+w*i/nx},{y}v{h}', 'wood2', 3) for i in range(1, nx)]; [self.stroke(f'M{x},{y+h*j/ny}h{w}', 'wood2', 3) for j in range(1, ny)]; self.line(f'M{x},{y}h{w}v{h}h{-w}Z')
        return self.fill(taper([(x - 8, y + h * .75), (x + w + 8, y + h * .25)], [12, 12]), 'wood', .8) if self.r.random() < .6 else self
    def door(self, x, w, h, bottom=-14):
        self.rect(x - w / 2, bottom - h, x + w / 2, bottom, 'glow_core' if self.m else 'crust2')
        if not self.m: [self.fill(taper([(x - w / 2 - 8, bottom - h * a), (x + w / 2 + 8, bottom - h * b)], [14, 14]), 'wood', .9) for a, b in ((.35, .62), (.72, .5))]
        return self
    def letters(self, text, x, y, size, c='dark', font='dela', down=False):
        """Centred on x, y."""
        adv = [GLYPHS[font][ch][1] * size / 100 for ch in text]; u = x - (sum(adv) / 2 if not down else size / 2); v = y - (size * len(text) / 2 if down else size / 2)
        for ch, a in zip(text, adv):
            d = GLYPHS[font][ch][0]
            if d: self.items.append(('fill', d, c, 0, f'translate({u:.1f} {v:.1f}) scale({size/100:.3f})'))
            if down: v += size
            else: u += a
        return self
    def sign(self, text, x, y, size=34, bg='wood', fg='trim', down=False, font='dela'):
        n = len(text); w, h = (size * 1.35, size * n + 14) if down else (size * n + 16, size * 1.35); self.rect(x - w / 2, y - h / 2, x + w / 2, y + h / 2, bg, .9); return self.letters(text, x, y, size, fg, font, down)
    def moss(self, pts):
        """What moves in when a house is left alone: moss, sprouts and small white flowers. Broken state only."""
        if self.m: return self
        for x, y, w in pts:
            for i in range(max(3, int(w / 13))): u = x + (i / max(int(w / 13) - 1, 1) - .5) * w; self.ell(u, y - 3, 11, 6.5, 'grown' if i % 2 else 'grown2', .6)
            for _ in range(max(1, int(w / 40))): u = x + self.r.uniform(-.4, .4) * w; h = self.r.uniform(16, 26); self.stroke(f'M{u},{y-5}Q{u+4},{y-h*.7} {u+2},{y-h}', 'grown', 2.4); [self.ell(u + 2 + 4.5 * math.cos(k * 1.257), y - h + 4.5 * math.sin(k * 1.257), 3, 3, 'flower', .3) for k in range(5)]; self.ell(u + 2, y - h, 2, 2, 'gold1', 0)
        return self
PAL.update(grown=PAL['leaf'], grown2=PAL['leaf2'], flower='#f4e8c8')
def finish(h, lean=0.):
    """Fades the colours of a broken building and lets it lean a little."""
    if h.m: return h
    a = Art(); b = Art(); b.items = [(k, d, WORN.get(c, c), w, t) for k, d, c, w, t in h.items]; return a.add(b, rot=lean)
def thatch(a, y0, y1, r0, r1, hole=None):
    """A thick straw roof with a clipped edge and a bamboo-tied ridge."""
    a.fill(f'M{-r0},{y0}C{-r0-20},{y0+40} {-r1+20},{y1-50} {-r1},{y1}C{-r1+20},{y1+14} {r1-20},{y1+14} {r1},{y1}C{r1-20},{y1-50} {r0+20},{y0+40} {r0},{y0}Z', 'straw').fill(f'M{-r1},{y1}C{-r1+20},{y1+14} {r1-20},{y1+14} {r1},{y1}L{r1-6},{y1-16}C{r1-30},{y1-4} {-r1+30},{y1-4} {-r1+6},{y1-16}Z', 'strawd', .7)
    for i in range(-7, 8): x = i / 7; a.line(f'M{x*r0*.94:.0f},{y0+8}Q{x*(r0+r1)*.42:.0f},{(y0+y1)/2:.0f} {x*r1*.94:.0f},{y1-18}', .45)
    if hole:
        x, y, q = hole; e = [(x + q * a.r.uniform(.75, 1.15) * math.cos(i * .785), y + q * .7 * a.r.uniform(.75, 1.15) * math.sin(i * .785)) for i in range(8)]
        if a.m: a.seam(e + e[:1], 5); a.seam([e[1], (x + q * 2, y + q * 1.1)], 4)
        else: a.poly(e, 'crust2'); a.stroke(f'M{x-q},{y+q*.2}H{x+q}M{x-q*.2},{y-q*.6}V{y+q*.7}', 'wood', 5)
    a.fill(f'M{-r0-14},{y0-14}H{r0+14}L{r0+8},{y0+14}H{-r0-8}Z', 'strawd'); [a.stroke(f'M{x-10},{y0-22}L{x+10},{y0+16}M{x+10},{y0-22}L{x-10},{y0+16}', 'wood2', 5) for x in np.linspace(-r0, r0, 4)]; return a

# ---- the first four: Cedar Roots
def lamp_post(m):
    a = House(m, 3); a.rect(-7, -196, 7, 4, 'wood2').rect(-15, -10, 15, 6, 'stone', .9); a.fill('M-4,-182H58V-172H-4ZM4,-150L38,-174L44,-170L8,-142Z', 'wood2', .8); a.fill('M-22,-196H70L52,-216H-4Z', 'tile').line('M-14,-202H62', .6)
    if m: a.seam([(-6, -120), (5, -100), (-3, -80), (6, -62)], 5)
    else: a.moss([(0, -10, 34)]).add(Art().fill('M44,-172V-160', 'dark', 1).ell(46, -134, 19, 25, 'pane').fill('M34,-140L50,-146L56,-126L44,-116Z', 'crust2', .5).fill('M36,-160H56V-154H36ZM36,-114H56V-108H36Z', 'dark', 0)); a.crack(-4, -130, 80, 60)
    return finish(a, -5)
def tool_shop(m):
    """Workshop: an open front with a wall of tools, a bench, and a grinding wheel that turns when mended."""
    a = House(m, 5).base(170); a.walls(150, -190, 0); a.rect(-138, -164, 60, -14, 'crust2'); a.rect(-138, -164, 60, -150, 'wood', .7)
    for d in ('M-116,-150V-96M-126,-96h20l-4,-10h-12Z', 'M-86,-150V-84M-98,-92q12,-10 24,0', 'M-54,-150V-120M-66,-120h24l-4,48h-6Z', 'M-22,-150V-104M-30,-104h16v22h-16Z'): a.stroke(d, 'steel', 5)
    a.rect(-134, -62, -8, -50, 'wood').rect(-126, -50, -114, -14, 'wood', .8).rect(-28, -50, -16, -14, 'wood', .8); a.fill('M-104,-62V-74H-96L-92,-84H-66V-76L-74,-72V-62Z', 'steel', .8).fill('M12,-14L24,-60H36L48,-14Z', 'wood', .8)
    a.window(76, -158, 60, 70, 3, 3).rect(68, -78, 144, -14, 'wood', .8); a.posts((-150, -138, 64, 150), -196); a.roofed(0, -300, -186, 96, 196, 16, [(-.42, .52, .16, .2), (.55, .3, .09, .14)]); a.sign('工', 0, -232, 34); a.crack(104, -78, 80, 60).crack(-146, -186, 100, 40)
    return finish(a.moss([(-120, -14, 70), (60, -302, 50), (130, -14, 50)]), 1.1)
part('grindstone', Art().ell(0, 0, 25, 25, 'stone').ell(0, 0, 17, 17, 'cloud2', .5).ell(0, 0, 5, 5, 'wood2').stroke('M-14,-10L-9,-7M10,13L13,9M-4,17L-6,21M14,-6L19,-8', 'stone2', 3), motion=[spin(-95)])
def lift_house(m):
    a = House(m, 7); a.add(V.lift())
    if m: [a.seam(p, 6) for p in ([(-78, -110), (-64, -96), (-72, -78), (-56, -62)], [(48, -230), (60, -214), (52, -196)], [(-30, -356), (-8, -342), (10, -350), (32, -336)])]
    else: a.stroke('M-6,-262C10,-230 -14,-210 4,-176', 'straw', 5).fill('M-80,-26L48,-130L56,-120L-72,-16Z', 'wood', .9); a.crack(-60, -120, 100, 60)
    a.sign('昇', 0, -402, 30); return finish(a.moss([(-96, 0, 54), (92, 0, 50), (10, -436, 40)]), -2.4)
def teahouse(m):
    a = House(m, 9).base(168); a.walls(146, -170, 46); a.door(36, 92, 134); a.window(-128, -150, 96, 80, 4, 3); a.window(96, -150, 40, 80, 2, 3); a.posts((-146, -20, 90, 146), -178); a.rect(-134, -70, -26, -60, 'wood', .8)
    [a.fill(f'M{x-9},-84H{x+9}L{x+6},-71H{x-6}Z', c, .7) for x, c in ((-112, 'teal'), (-84, 'cream'), (-56, 'red'))]; thatch(a, -292, -164, 74, 194, (66, -222, 26)); a.sign('茶', -96, -196, 32, 'cream', 'dark'); a.crack(140, -160, 95, 70)
    return finish(a.moss([(-110, -14, 80), (-40, -304, 60), (110, -186, 40)]), 1.4)
def cloth(text, w, h, bg='noren', fg='white', size=None, slits=2, font='dela'):
    """A door curtain with one letter, hung from 0,0."""
    a = House(True); a.fill(f'M{-w/2},0H{w/2}V{h}Q0,{h+10} {-w/2},{h}Z', bg, .9); [a.line(f'M{-w/2+w*i/(slits+1)},{h*.35}V{h+4}', .8) for i in range(1, slits + 1)]; a.letters(text, 0, h * .5, size or min(w / max(len(text), 1) * .9, h * .8), fg, font); return a.fill(f'M{-w/2-6},-5H{w/2+6}V4H{-w/2-6}Z', 'wood2', .7)
def curtain(name, text, w, h, **k): return part(name, cloth(text, w, h, **k), motion=[bend(.045, 3.4, 1.4, .3)], gust=True)
curtain('tea_curtain', '茶', 96, 54, bg='leaf')
part('tea_parasol', Art().stroke('M0,8V-190', 'wood', 7).fill('M-104,-142C-80,-196 -30,-214 0,-216C30,-214 80,-196 104,-142C86,-150 70,-150 52,-140C36,-150 18,-150 0,-140C-18,-150 -36,-150 -52,-140C-70,-150 -86,-150 -104,-142Z', 'red').line('M0,-216V-142M0,-216C-30,-200 -46,-170 -52,-142M0,-216C30,-200 46,-170 52,-142', .6).fill('M52,-140C46,-170 30,-200 0,-216C30,-214 80,-196 104,-142C86,-150 70,-150 52,-140Z', 'red2', 0).ell(0, -218, 5, 6, 'gold', .6), motion=[sway(1.6, 4.4)], gust=True)
part('tea_bench', Art().fill('M-62,-34H62V-24H-62Z', 'red').fill('M-54,-24h10V6h-10ZM44,-24h10V6h-10Z', 'wood', .8).fill('M-62,-24H-10V-10Q-36,-4 -62,-10Z', 'red', .7).fill('M10,-36C6,-54 40,-54 36,-36Z', 'crust', .8).stroke('M12,-50C14,-66 32,-66 34,-50M36,-44L46,-50', 'crust', 4).ell(-28, -40, 8, 6, 'teal', .7).stroke('M-46,-38V-62', 'straw', 3).ell(-46, -46, 6, 6, 'blush', .6).ell(-46, -56, 6, 6, 'white', .6).ell(-46, -66, 6, 6, 'leaf2', .6))

# ---- Fire and Ice
def bathhouse(m):
    a = House(m, 11); a.rect(150, -470, 184, -200, 'brick'); [a.line(f'M150,{y}H184', .5) for y in range(-450, -230, 22)]; a.rect(144, -482, 190, -464, 'brick2', .9)
    a.base(236).walls(214, -190, 56); a.door(0, 116, 150); [a.window(x, -158, 104, 84, 4, 3) for x in (-190, 86)]; a.posts((-214, -72, 72, 214), -196, 12); a.rect(-132, -346, 132, -260, 'wall'); [a.window(x, -330, 74, 54, 3, 2) for x in (-118, -37, 44)]
    a.roofed(0, -276, -182, 148, 278, 22, [(-.55, .55, .13, .2), (.30, .42, .09, .16)]); a.roofed(0, -430, -334, 84, 196, 16, [(.36, .5, .15, .2)]); a.letters('ゆ', 0, -384, 0.01); a.fill('M-40,-262H40V-216H-40Z', 'wood', .9).letters('湯', 0, -239, 36, 'trim'); a.crack(-200, -186, 80, 70).crack(196, -80, 60, 50).crack(160, -440, 85, 70)
    return finish(a.moss([(-160, -14, 90), (170, -14, 70), (-90, -282, 60), (30, -436, 50)]), .8)
curtain('bath_curtain', 'ゆ', 116, 66, font='mincho')
def forge(m):
    a = House(m, 13); b = V.smithy(); a.add(b, 0, 0, .74); a.crack(-150, -120, 80, 60).crack(118, -230, 95, 50)
    R = [(-.5, .5, .13, .2), (.42, .35, .1, .16)]; k = House(m, 15); k.roofed(0, -222, -127, 111, 207, 20, R); a.add(k); a.fill('M-20,-188h40v36h-40Z', 'wood', .9).letters('鍛', 0, -170, 30, 'trim'); return finish(a.moss([(-120, 0, 70), (140, 0, 60), (-40, -230, 50)]), -1.1)
def stamp_office(m):
    """A little station building with a giant stamp on its roof."""
    a = House(m, 17).base(140); a.walls(120, -190, 48); a.rect(-104, -150, -4, -62, 'glow_paper' if m else 'pane'); a.stroke('M-104,-106H-4M-54,-150V-62', 'wood2', 4).rect(-114, -64, 6, -52, 'wood', .8); a.door(56, 80, 140); a.posts((-120, 12, 100, 120), -196)
    a.ell(-54, -182, 0.1, 0.1, 'white', 0); a.roofed(0, -286, -184, 66, 162, 14, [(-.45, .5, .17, .2)], 'red2' if False else 'tile', 'tile2'); a.rect(-34, -312, 34, -292, 'wood', .8); a.ell(0, -236, 27, 27, 'white').stroke('M0,-236V-252M0,-236L11,-230', 'dark', 4); [a.stroke(f'M{22*math.sin(i*1.571):.0f},{-236-22*math.cos(i*1.571):.0f}l0,.1', 'dark', 4) for i in range(4)]
    a.rect(-136, -84, -112, -14, 'red', .9).fill('M-140,-84H-108L-114,-96H-134Z', 'red2', .8).rect(-131, -72, -117, -68, 'dark', 0); a.crack(110, -180, 100, 80); return finish(a.moss([(60, -14, 70), (-60, -290, 40)]), 1.3)
part('giant_stamp', House(True).fill('M-10,-86C-26,-92 -26,-120 0,-122C26,-120 26,-92 10,-86L14,-46H-14Z', 'wood').fill('M4,-120C26,-116 26,-92 10,-86L14,-46H4Z', 'cu3', 0).fill('M-34,-48H34V-22H-34Z', 'cu2').fill('M-38,-24H38V-8H-38Z', 'red').letters('印', 0, -35, 21, 'trim'), (0, -8), motion=[bob(0, .055, 2.6), squash(2.6, y=(1.02, .98))])
def assay(m):
    """Assay office: a white gabled front where gold and ore are weighed."""
    a = House(m, 19).base(142); a.rect(-122, -200, 122, -14, 'plaster'); a.fill('M-122,-200H122L92,-236H64L44,-268H-44L-64,-236H-92Z', 'plaster').fill('M-134,-196H134V-210H-134ZM-100,-232H-60L-40,-264H40L60,-232H100V-244H68L46,-278H-46L-68,-244H-100Z', 'tile', .9)
    a.door(0, 82, 132); [a.window(x, -146, 52, 76, 2, 3) for x in (-108, 56)]; a.rect(-122, -46, -48, -14, 'namako', .8).rect(48, -46, 122, -14, 'namako', .8); a.ell(0, -230, 24, 24, 'gold').ell(0, -230, 17, 17, 'gold1' if m else 'creamw', .6).letters('両', 0, -230, 23, 'dark'); a.sign('両', 0, -172, 0.01); a.rect(-54, -168, 54, -152, 'wood', .8)
    a.crack(-110, -196, 60, 90).crack(96, -60, -70, 60).crack(40, -262, 110, 40); return finish(a.moss([(-90, -14, 60), (90, -210, 40)]), -1.2)
part('scale_beam', Art().fill('M-62,-5L0,-10L62,-5L62,3L0,6L-62,3Z', 'gold').ell(0, -2, 9, 9, 'gold1'), motion=[sway(6, 4.8)], gust=True)
part('scale_post', Art().fill('M-26,6H26L16,-8H-16Z', 'wood').fill('M-6,-8L-4,-72H4L6,-8Z', 'gold2')); part('scale_pan', Art().line('M0,0L-22,54M0,0L22,54', .9).stroke('M0,0L-22,54M0,0L22,54', 'gold2', 2.5).fill('M-28,54H28C22,72 -22,72 -28,54Z', 'gold').fill('M-16,54L-10,42H0L6,48L14,46L18,54Z', 'cu1', .7), motion=[sway(3, 3.1)], gust=True)

# ---- Rose City
def storehouse(m):
    """A fireproof storehouse with thick white walls and a lower wall of black tiles set on the diagonal."""
    a = House(m, 21).base(132); a.rect(-116, -290, 116, -14, 'plaster'); a.rect(-116, -124, 116, -14, 'namako'); [a.stroke(f'M{x},-124L{min(x+110,116)},{-124+min(110,116-x)}M{x+0},-124L{max(x-110,-116)},{-124+min(110,x+116)}', 'white', 5) for x in range(-116, 117, 29)]; a.line('M-116,-124H116', .9)
    [a.stroke(f'M-116,{-124+k}L{-116+110-k},-14M116,{-124+k}L{116-110+k},-14', 'white', 5) for k in (29, 58, 87)]; a.rect(-50, -146, 50, -14, 'plaster').rect(-34, -132, 34, -14, 'glow_core' if m else 'crust2'); a.fill('M-34,-132L-62,-124V-10L-34,-14ZM34,-132L62,-124V-10L34,-14Z', 'plaster').line('M-40,-124V-18M40,-124V-18', .6)
    a.rect(-30, -246, 30, -188, 'plaster').window(-22, -238, 44, 42, 3, 1); a.fill('M-22,-238L-44,-232V-192L-22,-196ZM22,-238L44,-232V-192L22,-196Z', 'plaster', .9); a.roofed(0, -372, -284, 82, 154, 14, [(.4, .5, .17, .2)]); a.ell(0, -270, 17, 17, 'plaster', .9).letters('蔵', 0, -270, 22); a.crack(-110, -286, 70, 120).crack(110, -200, 130, 70); return finish(a.moss([(-90, -14, 50), (-40, -378, 50), (96, -14, 40)]), 1.0)
part('rice_bale', Art().stroke('M0,-6V44', 'straw', 4).fill('M-34,46C-40,60 -40,80 -34,94H34C40,80 40,60 34,46Z', 'straw').ell(-34, 70, 9, 24, 'dry1').ell(34, 70, 9, 24, 'strawd').stroke('M-16,45V95M0,45V95M16,45V95', 'wood', 4), motion=[sway(4, 3.3)], gust=True)
def carpenter(m):
    a = House(m, 23).base(170); a.rect(-148, -170, 148, -14, 'crust2'); a.rect(-148, -170, -60, -14, 'wood'); [a.line(f'M{x},-168V-16', .5) for x in range(-134, -60, 15)]
    [a.rect(-44 + 5 * i, -34 - 15 * i, 74 - 4 * i, -20 - 15 * i, ('wood', 'cu1', 'straw')[i % 3], .8) for i in range(5)]; [a.fill(taper([(94 + 11 * i, -14), (104 + 9 * i, -160)], [9, 9]), ('straw', 'cu1', 'wood')[i % 3], .7) for i in range(4)]
    a.stroke('M-124,-128H-88V-104H-106L-124,-128M-134,-90L-84,-74L-82,-84', 'steel', 5); a.posts((-148, -54, 148), -178); a.roofed(0, -272, -168, 104, 192, 16, [(-.3, .45, .13, .2), (.6, .6, .1, .16)]); a.sign('大工', 0, -212, 32); a.crack(-140, -160, 75, 80); return finish(a.moss([(-110, -14, 70), (20, -112, 50), (60, -278, 60)]), -1.5)
part('sawhorse', Art().fill('M-52,-54H52V-42H-52Z', 'wood').fill('M-44,-42L-56,4H-46L-34,-42ZM44,-42L56,4H46L34,-42Z', 'wood', .8).fill('M-70,-66H58V-55H-70Z', 'cu1').stroke('M-14,-66C-10,-82 8,-80 6,-70C4,-64 -4,-66 -2,-72M20,-66C22,-78 36,-78 34,-68', 'straw', 3.4))
wheel = Art()
for i in range(4): wheel.add(Art().fill('M0,0C-8,-24 6,-44 30,-44C22,-34 18,-18 0,0Z', ('red', 'cream', 'teal', 'gold')[i], .9), 0, 0, 1, False, i * 90)
part('pinwheel_stick', Art().stroke('M0,8V-100', 'straw', 5)); part('pinwheel', wheel.ell(0, 0, 5, 5, 'gold', .7), motion=[spin(150)], gust=True)
def toolmaker(m):
    a = House(m, 25).base(136); a.walls(116, -190, 54); a.door(-44, 84, 142); a.window(16, -156, 86, 82, 3, 3); a.posts((-116, 6, 116), -196); a.rect(-86, -322, 86, -266, 'wall'); [a.window(x, -314, 62, 42, 3, 2) for x in (-70, 8)]
    a.roofed(0, -272, -184, 92, 164, 14, [(.45, .5, .16, .2)]); a.roofed(0, -400, -312, 48, 126, 12, [(-.35, .5, .2, .2)]); a.sign('道具', 34, -218, 27); a.crack(-108, -186, 95, 60).crack(80, -310, 90, 40); return finish(a.moss([(70, -14, 70), (-60, -278, 40)]), 1.2)
part('pick_sign', Art().stroke('M0,-6V16', 'dark', 4).fill('M-6,18H6L8,98H-8Z', 'wood').fill('M-58,46C-34,14 34,14 58,46C34,34 -34,34 -58,46Z', 'steel').fill('M-58,46C-34,14 0,18 0,28C-20,30 -44,36 -58,46Z', 'ag1', 0).stroke('M-6,60H6', 'gold', 5), motion=[sway(6, 3.4)], gust=True)
def herb_garden(m):
    a = House(m, 27); a.rect(-190, -30, -20, 6, 'wood').rect(20, -30, 190, 6, 'wood'); [a.line(f'M{x},-28V4', .5) for x in (*range(-168, -24, 24), *range(44, 188, 24))]; a.rect(-186, -40, -24, -28, 'bark', .7).rect(24, -40, 186, -28, 'bark', .7)
    for x in (-190, -146, -102, 102, 146, 190): a.rect(x - 5, -96, x + 5, -30, 'straw', .8)
    for y in (-84, -58): a.rect(-194, y, -98, y + 8, 'straw', .7).rect(98, y, 194, y + 8, 'straw', .7)
    a.posts((-62, 62), -178, 13, 6); a.roofed(0, -228, -172, 50, 112, 12, [(.4, .5, .22, .22)]); a.sign('薬草', 0, -152, 29); a.crack(-62, -140, 90, 50); [a.fill(f'M{x-9},-40C{x-14},-56 {x+14},-56 {x+9},-40Z', 'crust', .7) for x in ()]
    if not m: [a.stroke(f'M{x},-40Q{x+6},-58 {x+16},-60M{x+4},-40Q{x},-52 {x-8},-54', 'strawb', 3) for x in (-160, -120, -70, 60, 110, 160)]
    return finish(a.moss([(-120, -40, 90), (130, -40, 60), (10, -236, 60)]), 0)
def herb(k):
    r = random.Random(k); a = Art()
    for i in range(6):
        x = (i - 2.5) * 13; h = r.uniform(40, 74); b = r.uniform(-8, 8); a.fill(taper(curve((x, 4), (x, -h * .4), (x + b, -h * .7), (x + b, -h)), np.linspace(4, 2.4, 24)), 'leaf', .5); [a.fill(lock((x + b * u, -h * u), (x + s * 12, -h * u - 8), (x + s * 18, -h * u - 6), (x + s * 22, -h * u + 2), 9), ('leaf2', 'pine2')[i % 2], .6) for u, s in ((.35, 1), (.55, -1), (.75, 1))]
        if k == 0: [a.ell(x + b + 7 * math.cos(q * 1.047), -h + 7 * math.sin(q * 1.047), 4.6, 4.6, 'white', .5) for q in range(6)]; a.ell(x + b, -h, 4, 4, 'gold', 0)
        elif k == 1: [a.ell(x + b + (q % 2) * 5 - 2.5, -h + q * 6, 4.6, 4.2, 'streak2' if q % 2 else 'streak', .4) for q in range(5)]
        else: a.fill(f'M{x+b-9},{-h-2}C{x+b-12},{-h-16} {x+b-4},{-h-12} {x+b},{-h-20}C{x+b+4},{-h-12} {x+b+12},{-h-16} {x+b+9},{-h-2}Z', 'orange', .7)
    return a
for i in range(3): part(f'herb_{i+1}', herb(i), motion=[bend(.045, 2.8 + .5 * i, 1.6)], gust=True)
part('butterfly', Art().fill('M0,-2C-12,-30 -38,-30 -34,-10C-30,2 -14,4 0,2C-14,6 -28,14 -20,24C-10,30 -2,14 0,4C2,14 10,30 20,24C28,14 14,6 0,2C14,4 30,2 34,-10C38,-30 12,-30 0,-2Z', 'streak2').fill('M-2.5,-10H2.5L2,16H-2Z', 'dark', .6), motion=[squash(.42, x=(.25, 1.05)), bob(.7, .3, 3.1, 7.9)])

# ---- Red Earth
def observatory(m):
    a = House(m, 29).base(124); a.fill('M-100,-14L-84,-270H84L100,-14Z', 'plaster').fill('M50,-14L44,-270H84L100,-14Z', 'cloud2', 0); a.fill('M-94,-270H94V-288H-94Z', 'wood'); a.fill('M-80,-288C-84,-378 -30,-400 0,-400C30,-400 84,-378 80,-288Z', 'copper').fill('M36,-392C70,-376 84,-340 80,-288H48C56,-330 50,-366 36,-392Z', 'copper2', 0).line('M-52,-288C-54,-344 -30,-384 0,-398', .6)
    a.fill('M4,-288C4,-330 8,-370 6,-400C22,-398 34,-392 42,-386C48,-350 46,-316 44,-288Z', 'glow_paper' if m else 'crust2'); a.rect(-32, -148, 32, -14, 'wood2').door(0, 48, 124); a.ell(0, -208, 25, 25, 'glow_paper' if m else 'pane').stroke('M-25,-208H25M0,-233V-183', 'wood2', 4); a.sign('星', -62, -128, 28)
    [a.line(d, .5) for d in ('M-84,-240h30M50,-190h36M-92,-90h24M58,-80h34M-78,-170h22M44,-250h30')]; a.crack(-86, -262, 65, 120).crack(80, -160, 110, 90); a.crack(-60, -370, 60, 50); return finish(a.moss([(-70, -14, 60), (60, -288, 50)]), -1.6)
part('telescope', Art().fill('M-40,8L64,-52L76,-32L-32,24Z', 'brass').fill('M58,-58L88,-74L102,-50L72,-32Z', 'brass1').fill('M-52,10L-38,2L-28,20L-42,30Z', 'brass2', .9).stroke('M12,-24L24,-4M34,-36L46,-16', 'brass2', 5), (0, 0), motion=[sway(9, 13)])
star = Art().stroke('M0,8V-40', 'dark', 4); part('star_vane_pole', star); part('star_vane', Art().poly([((26 if i % 2 == 0 else 11) * math.sin(i * math.pi / 5), -(26 if i % 2 == 0 else 11) * math.cos(i * math.pi / 5)) for i in range(10)], 'glow_gold'), motion=[squash(5.4, x=(-1, 1)), sway(3, 3.7)])
def glassworks(m):
    a = House(m, 31); a.fill('M44,-300L56,-420H92L104,-300Z', 'brick').rect(48, -432, 100, -416, 'brick2', .9); [a.line(f'M50,{y}H98', .5) for y in range(-400, -300, 20)]
    a.base(152); a.rect(-132, -180, 132, -14, 'crust2'); a.fill('M18,-14V-90C18,-164 124,-164 124,-90V-14Z', 'brick'); [a.line(f'M{22+abs(y+60)*.05:.0f},{y}H{120-abs(y+60)*.05:.0f}', .4) for y in range(-120, -20, 18)]; a.fill('M46,-30V-72C46,-108 96,-108 96,-72V-30Z', 'glow_lava').fill('M58,-30V-62C58,-84 84,-84 84,-62V-30Z', 'glow_hot', 0)
    a.rect(-120, -78, 6, -68, 'wood', .8).rect(-120, -130, 6, -120, 'wood', .8)
    for i, (x, y) in enumerate(((-104, -78), (-76, -78), (-46, -78), (-16, -78), (-98, -130), (-66, -130), (-34, -130), (-8, -130))): c = f'glass{i%4+1}' if m else ('pane', 'ag3')[i % 2]; a.fill((f'M{x-9},{y}C{x-14},{y-20} {x-4},{y-20} {x-4},{y-32}H{x+4}C{x+4},{y-20} {x+14},{y-20} {x+9},{y}Z', f'M{x-10},{y-24}H{x+10}L{x+4},{y-10}L{x+8},{y}H{x-8}L{x-4},{y-10}Z')[i % 2], c, .7)
    a.rect(-132, -52, 12, -14, 'wood', .9); a.posts((-132, 12, 132), -188); a.roofed(0, -282, -178, 86, 178, 16, [(-.42, .5, .15, .2)]); a.sign('硝子', -10, -222, 29); a.crack(110, -110, 100, 70).crack(60, -410, 80, 60); return finish(a.moss([(-80, -14, 70), (30, -290, 50)]), 1.3)
for i in range(3): part(f'glass_float_{i+1}', Art().stroke('M0,-6V28', 'straw', 3).ell(0, 44, 17, 17, f'glass{(1, 2, 4)[i]}').ell(-5, 38, 5, 6, 'white', 0).stroke('M-12,32L12,56M12,32L-12,56', 'straw', 2).stroke('M0,61V72', 'red', 3).fill('M-5,72h10v20h-10Z', 'trim', .6), motion=[sway(7 + i, 2 + .37 * i)], gust=True)
def pottery(m):
    """A climbing kiln: three chambers going up the slope, under a long roof."""
    a = House(m, 33); a.fill('M-196,6V-14H-60V-34H60V-54H196V6Z', 'stone')
    for i, x in enumerate((-124, 0, 124)): y = -14 - 20 * i; a.fill(f'M{x-66},{y}V{y-46}C{x-66},{y-120} {x+66},{y-120} {x+66},{y-46}V{y}Z', 'brick').fill(f'M{x+24},{y-98}C{x+56},{y-88} {x+66},{y-70} {x+66},{y-46}V{y}H{x+40}C{x+48},{y-40} {x+44},{y-80} {x+24},{y-98}Z', 'brick2', 0).fill(f'M{x-22},{y}V{y-34}C{x-22},{y-62} {x+22},{y-62} {x+22},{y-34}V{y}Z', 'glow_lava').fill(f'M{x-12},{y}V{y-28}C{x-12},{y-46} {x+12},{y-46} {x+12},{y-28}V{y}Z', 'glow_hot', 0); a.crack(x - 40, y - 74, 60, 50)
    a.posts((-190, -62, 62, 190), -206, 10, -8); a.roofed(0, -276, -200, 170, 224, 20, [(-.3, .5, .12, .22), (.55, .45, .1, .2)]); a.sign('陶', 0, -222, 32); return finish(a.moss([(-150, -14, 60), (130, -54, 50), (90, -282, 60)]), -.8)
def jars(m):
    a = House(m, 35)
    for i, (x, w, h, c) in enumerate(((-40, 22, 58, 'teal'), (6, 28, 44, 'cream'), (48, 18, 70, 'cu2'))): a.fill(f'M{x-w*.5},4C{x-w*1.2},{-h*.3} {x-w*1.1},{-h*.75} {x-w*.45},{-h*.9}L{x-w*.6},{-h}H{x+w*.6}L{x+w*.45},{-h*.9}C{x+w*1.1},{-h*.75} {x+w*1.2},{-h*.3} {x+w*.5},4Z', c); a.crack(x - w * .5, -h * .7, 60, h * .42)
    return finish(a)
def windmill(m):
    a = House(m, 37).base(112); a.fill('M-90,-14L-58,-330H58L90,-14Z', 'wood').fill('M34,-14L22,-330H58L90,-14Z', 'cu3' if m else 'wood2', 0); [a.line(f'M{-88+k*.103*1:.0f},{-14-k}H{88-k*.103:.0f}', .5) for k in range(22, 310, 24)]
    thatch(a, -404, -318, 22, 92); a.door(0, 56, 116); a.window(-20, -236, 40, 44, 2, 2); a.sign('風', 0, -160, 30); a.crack(-70, -200, 80, 90).crack(56, -100, 100, 60)
    if not m: a.fill(taper([(0, -352), (84, -440)], [12, 9]), 'wood').fill(taper([(0, -352), (-60, -300)], [12, 9]), 'wood').fill('M30,-388L80,-440L98,-414L70,-392L78,-380L52,-366Z', 'cream', .8).ell(0, -352, 13, 13, 'wood2')
    return finish(a.moss([(-60, -14, 60), (30, -330, 60)]), 1.8)
sails = Art()
for i in range(4): sails.add(Art().stroke('M0,0V-176', 'wood', 8).fill('M4,-34C24,-60 32,-120 52,-168L4,-172Z', 'cream').fill('M4,-34C16,-60 18,-120 24,-170L4,-172Z', 'white', 0).line('M5,-70L24,-74M5,-104L34,-108M5,-138L43,-142', .6), 0, 0, 1, False, i * 90)
part('windmill_sails', sails.ell(0, 0, 14, 14, 'wood2').ell(0, 0, 6, 6, 'gold', .7), motion=[spin(24)], gust=True)

# ---- Edge of the Sea
def fish_market(m):
    a = House(m, 39).base(178); a.rect(-156, -178, 156, -14, 'crust2'); a.rect(-156, -72, 156, -14, 'wood'); [a.line(f'M{x},-70V-16', .4) for x in range(-140, 156, 18)]
    for i, x in enumerate((-116, -38, 40, 116)):
        a.fill(f'M{x-36},-92H{x+36}L{x+32},-66H{x-32}Z', 'straw', .9)
        if m: [a.add(fish(c), x + (j - .5) * 27, -96 - 5 * j, .42, False, -8 + 18 * j) for j, c in enumerate((('sea3', 'red', 'teal', 'sea2')[i], ('red', 'sea3', 'sea2', 'gold')[i]))]
    a.posts((-156, 0, 156), -186); a.roofed(0, -270, -178, 116, 206, 18, [(.35, .5, .13, .2), (-.6, .6, .1, .16)]); a.sign('魚市', 0, -216, 32); a.crack(-130, -68, 60, 50).crack(150, -170, 100, 50); return finish(a.moss([(-120, -14, 70), (110, -14, 60), (-50, -276, 60)]), -1.2)
def fish(c): return Art().fill('M-40,0C-24,-20 14,-20 34,-4L56,-18L50,0L56,18L34,4C14,20 -24,20 -40,0Z', c).fill('M-36,4C-16,16 14,14 32,4C14,10 -20,10 -36,4Z', 'white', 0).ell(-24, -4, 4, 4, 'white', .5).ell(-24, -4, 2, 2, 'dark', 0).stroke('M-10,-10q6,10 0,18M4,-10q6,9 0,16', 'dark', 2)
part('hung_fish', Art().stroke('M-46,0H46', 'straw', 4).add(fish('sea3'), -30, 40, .62, False, 90).add(fish('red'), 0, 40, .62, False, 90).add(fish('sea2'), 30, 40, .62, False, 90), motion=[sway(4, 2.7)], gust=True)
part('catch_flag_pole', Art().fill('M-5,6L-3,-300H3L5,6Z', 'wood').ell(0, -304, 6, 6, 'gold')); part('catch_flag', House(True).fill('M0,0H150V92H0Z', 'sea1').fill('M0,60C30,40 50,74 80,58C110,42 126,66 150,54V92H0Z', 'sea3', .7).ell(96, 34, 19, 19, 'red', .8).add(fish('gold'), 48, 46, .8).stroke('M2,0V92', 'trim', 5), motion=[bend(.22, 2.2, 1.1, .8, 'x')], gust=True)
def boathouse(m):
    a = House(m, 41); [a.rect(x - 7, -60, x + 7, 6, 'wood2', .9) for x in (-168, -90, 0, 90, 168)]; a.line('M-168,-10L-90,-54M90,-10L168,-54', 1.4).rect(-190, -66, 190, -50, 'wood'); a.rect(-160, -220, 160, -66, 'crust2'); a.rect(66, -220, 160, -66, 'wall').window(80, -196, 66, 72, 3, 3).rect(66, -112, 160, -66, 'wood', .8)
    [a.fill(taper([(-146 + 13 * i, -70), (-140 + 11 * i, -206)], [7, 5]), 'cu1', .7).fill(f'M{-153+12.4*i:.0f},-206C{-153+12.4*i:.0f},-222 {-137+12.4*i:.0f},-222 {-137+12.4*i:.0f},-206L{-140+12.4*i:.0f},-184H{-150+12.4*i:.0f}Z', ('red', 'teal', 'cream')[i], .8) for i in range(3)]
    a.posts((-160, 60, 160), -226, 11, -66); a.roofed(0, -314, -216, 118, 206, 18, [(-.4, .5, .14, .2)]); a.sign('舟', 0, -258, 33); a.crack(150, -216, 100, 80); return finish(a.moss([(120, -66, 60), (-30, -322, 60)]), 1.6)
part('hung_boat', Art().stroke('M-64,-6V40M64,-6V40', 'straw', 4).fill('M-104,26C-76,40 76,40 104,26C92,62 60,74 40,76H-40C-60,74 -92,62 -104,26Z', 'red').fill('M-104,26C-76,40 76,40 104,26C100,36 96,42 90,46C40,56 -40,56 -90,46C-96,42 -100,36 -104,26Z', 'cream', .7), motion=[sway(2, 4.2), bob(0, .01, 3.1)], gust=True)
def pagoda(m):
    a = House(m, 43).base(140); a.rect(-104, -26, 104, -14, 'stone2', .8); T = [(0, 100, 150, 176), (-150, 80, 120, 150), (-290, 62, 96, 124)]
    for k, (y, w, r0, r1) in enumerate(T):
        a.rect(-w, y - 150 + 8 * k, w, y - 26 + 2 * k, 'red' if True else 0); q = w * .44; a.rect(-q, y - 132 + 8 * k, q, y - 34, 'wall', .8)
        a.door(0, q * 1.2, 92 - 10 * k, y - 34) if k == 0 else a.window(-q * .8, y - 118, q * 1.6, 62, 4, 2); a.posts((-w, -q, q, w), y - 150, 9, y - 26); a.rect(-w - 16, y - 46, w + 16, y - 38, 'red2', .7); [a.rect(x - 2.5, y - 46, x + 2.5, y - 26, 'red2', .4) for x in np.linspace(-w - 10, w + 10, 9)]
        a.roofed(0, y - 206 + 6 * k, y - 140, w * .72, r1, 14 - k, [((.45, -.4, .3)[k], .5, .17, .22)])
    a.rect(-5, -590, 5, -482, 'gold', .9); [a.rect(-15 + i, -500 - 15 * i, 15 - i, -494 - 15 * i, 'gold', .8) for i in range(5)]; a.fill('M0,-606C12,-596 10,-584 0,-580C-10,-584 -12,-596 0,-606Z', 'gold'); a.crack(-94, -130, 70, 70).crack(70, -270, 100, 60); return finish(a.moss([(-80, -14, 60), (40, -206, 50), (-50, -352, 40)]), 1.2)
part('pagoda_bell', Art().stroke('M0,-6V10', 'dark', 3).fill('M-9,30C-9,6 9,6 9,30L12,35H-12Z', 'gold').stroke('M0,35V46', 'dark', 2).fill('M-5,46H5V60H-5Z', 'teal', .6), motion=[sway(9, 2.3)], gust=True)
def festival_hall(m):
    a = House(m, 45); a.rect(-214, -48, 214, 6, 'wood'); [a.line(f'M{x},-46V4', .5) for x in range(-196, 214, 20)]; a.rect(-226, -58, 226, -44, 'wood2', .9); a.rect(-190, -230, 190, -58, 'cream' if m else 'crust2'); a.stroke('M0,0', 'dark', 0)
    if m: [a.rect(x, -230, x + 27, -58, 'red', .5) for x in range(-163, 190, 54)]
    else: a.fill('M-190,-230H-90C-100,-190 -120,-160 -128,-110L-150,-120L-160,-90L-190,-100Z', 'cream', .8).fill('M-163,-230H-136C-140,-180 -150,-150 -156,-104L-163,-98Z', 'red', .5)
    a.fill('M-150,-58V-196C-150,-206 -100,-216 0,-216C100,-216 150,-206 150,-196V-58Z', 'wall', .8).ell(0, -138, 0.1, 0.1, 'gold', 0)
    if m: a.ell(0, -140, 60, 60, 'red', 0).fill('M0,-140L-84,-180L-90,-160ZM0,-140L84,-180L90,-160ZM0,-140L-94,-112L-84,-94ZM0,-140L94,-112L84,-94Z', 'red', 0)
    a.posts((-190, -150, 150, 190), -238, 12, -58); a.roofed(0, -332, -226, 144, 252, 22, [(-.45, .5, .12, .2), (.5, .42, .1, .18)]); a.fill('M-62,-300C-40,-306 -20,-322 0,-344C20,-322 40,-306 62,-300L52,-262H-52Z', 'wood').fill('M-76,-296C-44,-304 -20,-326 0,-352C20,-326 44,-304 76,-296L70,-284C40,-292 16,-312 0,-330C-16,-312 -40,-292 -70,-284Z', 'tile2').letters('祭', 0, -285, 38, 'trim'); a.crack(-180, -226, 80, 70).crack(170, -40, 30, 50); return finish(a.moss([(-150, -58, 70), (120, -58, 60), (90, -338, 60)]), -.8)
part('festival_drum', Art().fill('M-44,6L-26,-26H26L44,6H30L18,-14H-18L-30,6Z', 'wood').fill('M-48,-66C-48,-96 -30,-108 0,-108C30,-108 48,-96 48,-66C48,-36 30,-24 0,-24C-30,-24 -48,-36 -48,-66Z', 'red2').ell(0, -66, 38, 38, 'cream').fill('M0,-66C-14,-84 10,-94 16,-80C8,-84 2,-78 0,-66ZM0,-66C22,-62 22,-40 6,-40C14,-46 10,-54 0,-66ZM0,-66C-10,-46 -30,-54 -26,-70C-22,-60 -14,-60 0,-66Z', 'noren', 0), motion=[squash(1.05, x=(.985, 1.02), y=(1.012, .985))])
def paper_lamp(c, t): return House(True).stroke('M0,-6V8', 'dark', 3).fill('M-9,8H9V13H-9ZM-9,55H9V60H-9Z', 'dark', .6).fill('M-19,20C-22,28 -22,42 -19,50C-14,56 14,56 19,50C22,42 22,28 19,20C14,12 -14,12 -19,20Z', c).line('M-20,26H20M-21,34H21M-20,42H20', .4).letters(t, 0, 35, 20, 'dark')
part('paper_lamp_1', paper_lamp('glow_paper', '祭'), motion=[sway(5, 2.7)], gust=True); part('paper_lamp_2', paper_lamp('glow_rose', '金'), motion=[sway(5, 3.0)], gust=True)
part('lamp_string', Art().stroke('M-250,0Q-125,40 0,10Q125,40 250,0', 'dark', 3))

# ---- the shrine comes last
def shrine(m):
    a = House(m, 47); a.add(V.shrine()); k = House(m, 48); k.roofed(0, -300, -168, 60, 200, 16, [(-.42, .52, .15, .2), (.4, .35, .12, .16)], 'pine', 'pine2'); a.add(k)
    if m: a.stroke('M-46,-318L-86,-362M46,-318L86,-362', 'gold', 9)
    [a.crack(*q) for q in ((-90, -166, 80, 90), (84, -160, 100, 60), (-100, -40, 60, 24), (70, -40, 120, 24))]
    if not m: a.fill(taper([(-60, -52), (52, -150)], [15, 13]), 'wood', .9)
    return finish(a.moss([(-120, -26, 60), (120, -26, 70), (20, -308, 70)]), -.7)

# ---- small things that keep the broken street company, and shared movement
part('weather_doll', Art().stroke('M0,-8V8', 'red', 2.6).ell(0, 20, 14, 14, 'white').fill('M-4,32C-10,48 -22,58 -26,70C-18,66 -14,74 -8,68C-4,76 4,76 8,68C14,74 18,66 26,70C22,58 10,48 4,32Z', 'white').stroke('M-8,33q8,4 16,0', 'red', 3).stroke('M-7,19q2,-4 5,0M3,19q2,-4 5,0M-3,25q3,3 6,0', 'dark', 2), motion=[sway(8, 2.6)], gust=True)
part('sparrow', Art().fill('M-22,-10L-42,-4L-40,-14L-20,-22Z', 'cu3', .8).fill('M-24,-12C-24,-32 -4,-40 8,-38C10,-52 32,-52 32,-36C34,-14 16,-2 0,-2C-14,-2 -22,-6 -24,-12Z', 'cream').fill('M-24,-12C-24,-32 -4,-40 8,-38C10,-52 32,-52 32,-40C20,-42 14,-34 10,-22C0,-10 -16,-8 -24,-12Z', 'cu2', .7).fill('M32,-38L42,-34L31,-31Z', 'dark', .5).ell(24, -39, 2.6, 2.6, 'dark', 0).stroke('M-2,-2V6M8,-2V6', 'dark', 2.4), (0, 6), motion=[bob(0, .02, .7), sway(5, 1.9)])
def smoke(seed, h):
    r = random.Random(seed); n = 15; c = curve((0, -4), (-34, -h * .35), (40, -h * .6), (10, -h), n=n); a = Art(); P = [(x + (9 if i % 2 else -9) * min(i / 4, 1), y, 7 + 21 * math.sin(min(i / 9, 1) * 1.57) * (1 - .55 * max(0, (i - 9) / 5)) * r.uniform(.88, 1.12)) for i, (x, y) in enumerate(c)]
    [a.ell(x, y, q, q * .9, 'steam', .9) for x, y, q in P]; [a.ell(x, y, q, q * .9, 'steam', 0) for x, y, q in P]
    for i in range(3, n - 1, 2): x, y, q = P[i]; a.stroke(f'M{x-q*.5:.1f},{y+q*.2:.1f}C{x-q*.5:.1f},{y-q*.5:.1f} {x+q*.4:.1f},{y-q*.5:.1f} {x+q*.35:.1f},{y:.1f}C{x+q*.3:.1f},{y+q*.3:.1f} {x-q*.1:.1f},{y+q*.3:.1f} {x-q*.08:.1f},{y:.1f}', 'foam2', 3)
    return a
for i in range(3): part(f'smoke_{i+1}', smoke(i + 2, 170 + 24 * i), motion=[bend(.30, 4.6 + .8 * i, 1.2, .8), squash(5.8 + i, y=(.9, 1.1))])
def terrace(seed):
    """A dry stone wall with grass along its top, six tiles long, for the houses that stand higher up the hill."""
    r = random.Random(seed); a = Art(); L = 6 * UNIT; a.fill(f'M-6,-8H{L+6}V232H-6Z', 'stone2', .8); y = -2
    for row in range(7):
        x = -r.uniform(0, 40); h = r.uniform(28, 36); W = []
        while x < L - 20: w = r.uniform(40, 74); W.append((x, w)); x += w
        W = [(u, (L + W[0][0] - u) if i == len(W) - 1 else w) for i, (u, w) in enumerate(W)]
        for u, w in W: c = r.choice(['stone', 'stonew', 'stone', 'stone2w']); q = r.uniform(-2, 2); [a.fill(f'M{u+o+4},{y+3}Q{u+o+w/2},{y+q} {u+o+w-3},{y+3}Q{u+o+w},{y+h/2} {u+o+w-4},{y+h-2}Q{u+o+w/2},{y+h+q} {u+o+4},{y+h-3}Q{u+o},{y+h/2} {u+o+4},{y+3}Z', c, .7) for o in (0, L, -L) if -90 < u + o < L + 10]
        y += h
    n = 48
    for i in range(-1, n + 1): x = (i + .5) * L / n; a.ell(x, -8, 13, 9, ('leaf', 'leaf2', 'pine2', 'leaf')[i % 4], .6)
    return a
part('terrace', terrace(3), period=6 * UNIT)
part('stone_steps', Art().add(Art().fill('M-70,6V-22H70V6ZM-62,-22V-50H62V-22ZM-54,-50V-78H54V-50ZM-46,-78V-106H46V-78ZM-38,-106V-134H38V-106ZM-30,-134V-160H30V-134Z', 'stone')).line('M-20,-22V6M34,-50V-22M-10,-78V-50M20,-106V-78M-16,-134V-106', .5))

# ---- the shop: open from the first day, and smarter once much of the street is mended. No repair owns it.
def pick(x, y, s=1., rot=0.): return Art().add(Art().fill('M-5,-30H5L7,44H-7Z', 'cu1', .8).fill('M-44,-22C-26,-46 26,-46 44,-22C26,-32 -26,-32 -44,-22Z', 'steel', .9).fill('M-8,-41H8V-26H-8Z', 'dark', 0), x, y, s, False, rot)
def shop(m):
    """A peddler's stall that became a house: a counter full of tools on the left, a door on the right, light in both."""
    a = House(m, 51).base(120); a.rect(-104, -186, 104, -14, 'wall'); a.rect(14, -66, 104, -14, 'wood'); [a.line(f'M{x},-64V-15', .4) for x in range(26, 104, 13)]
    a.posts((-104, 8, 104), -192, 11); a.roofed(0, -266, -180, 62, 124, 14, [(-.42, .55, .15, .2), (.5, .32, .1, .15)]); a.crack(90, -180, 100, 50)
    if not m:                                                       # the holes are patched with boards, and a prop holds up the eave
        for x, y, r in ((-34, -214, -7), (-40, -200, 4), (42, -238, 9)): a.add(Art().fill('M-30,-6H30V6H-30Z', 'cu1', .9).ell(-24, 0, 1.8, 1.8, 'dark', 0).ell(24, 0, 1.8, 1.8, 'dark', 0), x, y, 1, False, r)
        a.fill(taper([(116, 2), (106, -176)], [9, 9]), 'wood', .9)
    a.moss([(76, -14, 40), (18, -268, 40)]); b = finish(a, 0); L = House(True, 52)
    L.rect(-97, -160, 2, -58, 'glow_paper').rect(-97, -160, 2, -118, 'glow_core', 0).rect(-97, -114, 2, -107, 'wood', .7)       # the lit counter
    L.add(pick(-76, -138, .42)).add(Art().fill('M-4,-30H4L5,30H-5Z', 'cu1', .8).fill('M-13,18H13L11,46Q0,58 -11,46Z', 'steel', .8), -44, -140, .5); L.add(pick(-15, -138, .42, 0))
    for i, x in enumerate((-84, -62, -39, -16)): L.fill(f'M{x-7},-62L{x-9},-68H{x+9}L{x+7},-62ZM{x-9},-86H{x+9}L{x+4},-93H{x-4}Z', 'dark', .5).rect(x - 7, -86, x + 7, -68, ('red', 'teal', 'orange', 'sea3')[i], .7).stroke(f'M{x-5},-93Q{x},-104 {x+5},-93', 'dark', 2)      # small lamps in a row
    L.rect(-106, -60, 10, -48, 'cu1', .9).rect(-100, -48, 4, -14, 'wood', .8); [L.line(f'M{x},-46V-15', .4) for x in range(-86, 4, 14)]; L.ell(-48, -31, 13, 13, 'gold', .8).rect(-52, -35, -44, -27, 'crust2', .5)
    L.rect(24, -146, 88, -14, 'glow_core', .9).fill('M24,-14L40,-34H72L88,-14Z', 'glow_paper', 0).rect(40, -78, 72, -73, 'straw', 0).rect(44, -92, 51, -78, 'glow_paper', 0).rect(56, -88, 67, -78, 'straw', 0).stroke('M40,-34V-78M72,-34V-78', 'straw', 3)                               # the door, wide open
    L.fill('M-58,-318H58L64,-308V-262H-64V-308Z', 'wood', 1.).rect(-54, -308, 54, -268, 'cream' if m else 'straw', .7); L.add(pick(-24, -288, .5, 38)); L.ell(24, -288, 16, 16, 'gold', .9).rect(19, -293, 29, -283, 'crust2', .6)
    if m: L.rect(-110, -192, -99, -14, 'red', .8).rect(2, -192, 13, -14, 'red', .8).rect(98, -192, 109, -14, 'red', .8).fill('M90,-14L86,-34H112L108,-14Z', 'cu2', .8).ell(92, -42, 9, 9, 'pine2', .6).ell(106, -43, 9, 9, 'pine2', .6).ell(99, -53, 9, 9, 'leaf2', .6).ell(97, -48, 2.6, 2.6, 'red', 0).ell(106, -42, 2.6, 2.6, 'red', 0)
    if m: L.fill('M-74,-318L-58,-332H58L74,-318Z', 'tile', .9); [L.fill(f'M{x-9},-181h18l-3,20h-12Z', c, .6) for x, c in zip(range(-94, 6, 19), ('red', 'cream', 'teal', 'cream', 'red', 'cream'))]
    else: L.stroke('M-54,-262V-246M54,-262V-246', 'wood', 6)
    return Art().add(b).add(L)
for m in (False, True): part(f'shop_{"mended" if m else "worn"}', shop(m), (0, 0), weight=2.7)
part('shop_curtain', cloth('万屋', 78, 50, size=33, slits=1), motion=[bend(.045, 3.1, 1.4, .3)], gust=True)
part('shop_basket', Art().add(pick(-12, -46, .62, -14)).add(pick(12, -44, .56, 16)).fill('M-26,-40H26L20,4H-20Z', 'straw').line('M-24,-28H24M-23,-16H23M-21,-5H21M-10,-40L-8,4M10,-40L8,4', .5))

# ---- the mine mouth under the torii: the one place where the street opens
def hatch():
    """Two tiles of planks on a frame, with open gaps that show the dark below. Its top is at 0."""
    a = Art(); w = UNIT; a.fill(f'M{-w:.0f},0H{w:.0f}V25H{-w:.0f}Z', 'crust2', .9); r = random.Random(6); x = -w + 9; n = 10; q = (2 * w - 18) / n
    for i in range(n): a.fill(f'M{x+3:.0f},{r.uniform(-1,1):.1f}H{x+q-3:.0f}V{17+r.uniform(-1,2):.1f}H{x+3:.0f}Z', ('cu1', 'wood', 'straw')[i % 3], .8).ell(x + q / 2, 8, 1.9, 1.9, 'dark', 0); x += q
    a.fill(f'M{-w:.0f},17H{w:.0f}V25H{-w:.0f}Z', 'wood', .8); return a.fill(f'M{-w:.0f},-3H{-w+12:.0f}V25H{-w:.0f}ZM{w-12:.0f},-3H{w:.0f}V25H{w-12:.0f}Z', 'steel', .8)
part('mine_hatch', hatch())
def props():
    """What holds the first tile below open, with a short ladder on the left."""
    a = Art(); w = UNIT
    for s in (-1, 1): a.fill(f'M{s*w:.0f},25H{s*(w-15):.0f}V{w:.0f}H{s*w:.0f}Z', 'wood', .9).line(f'M{s*(w-8):.0f},34V{w-8:.0f}', .5).fill(f'M{s*(w-14):.0f},58L{s*(w-48):.0f},25H{s*(w-34):.0f}L{s*(w-14):.0f},45Z', 'cu1', .8)
    return a.add(ladder(24, 128, (42, 66, 90, 114)), -.52 * w)
def ladder(top, end, rungs):
    a = Art(); [a.fill(f'M-22,{y-3}H22V{y+4}H-22Z', 'straw', .7) for y in rungs]
    for x, d in ((-18, 0), (18, 9)): a.fill(f'M{x-4},{top-d}H{x+4}V{end-d}H{x-4}Z', 'cu1', .8)
    return a
part('mine_props', props()); part('mine_ladder', ladder(-62, 4, (-42, -16)))
part('mine_lamp', V.lamp(.21), motion=[sway(4, 3.3)], gust=True)
part('mine_sign', House(True).fill('M-5,6V-132H5V6Z', 'wood').fill('M-36,-150H36V-62H-36Z', 'cream').fill('M-42,-150L0,-168L42,-150V-142H-42Z', 'tile', .9).letters('坑', 0, -124, 34, 'dark').fill('M-7,-104H7V-88H18L0,-68L-18,-88H-7Z', 'red', .7))
def paving(seed=8):
    """Worn flagstones, three tiles long, trodden flat in front of the houses."""
    r = random.Random(seed); a = Art(); L = 3 * UNIT; x = 0
    while x < L - 12:
        w = min(r.uniform(38, 74), L - x); w = L - x if L - x - w < 26 else w; q = r.uniform(12, 19); a.fill(f'M{x+2:.0f},1Q{x+w/2:.0f},{r.uniform(-2.5,0):.1f} {x+w-2:.0f},1L{x+w-3:.0f},{q-3:.0f}Q{x+w/2:.0f},{q+3:.0f} {x+4:.0f},{q-2:.0f}Z', r.choice(('stone', 'stonew', 'stone2w')), .8); x += w
    return a
part('paving', paving())

BUILD = dict(lanterns=('lamp_post', lamp_post), workshop=('tool_shop', tool_shop), lift=('lift_house', lift_house), teahouse=('teahouse', teahouse), bathhouse=('bathhouse', bathhouse), forge=('forge', forge), stampOffice=('stamp_office', stamp_office), assayOffice=('assay_office', assay), storehouse=('storehouse', storehouse), carpenter=('carpenter', carpenter), toolmaker=('toolmaker', toolmaker), herbGarden=('herb_garden', herb_garden), observatory=('observatory', observatory), glassworks=('glassworks', glassworks), pottery=('pottery', pottery), windmill=('windmill', windmill), fishMarket=('fish_market', fish_market), boathouse=('boathouse', boathouse), pagoda=('pagoda', pagoda), festivalHall=('festival_hall', festival_hall), shrine=('shrine', shrine))
for n, f_ in BUILD.values(): [part(f'{n}_{"mended" if m else "broken"}', f_(m), (0, 0), weight=2.7) for m in (False, True)]
[part(f'jars_{"mended" if m else "broken"}', jars(m)) for m in (False, True)]

# ---- the street. x in tiles from the left edge of the 40-tile world. Things set back stand on the terrace.
def P(n, x, y=0., repair=None, mended=None, **k):
    place(S, n, x, y, **k)
    if repair: PLACES[S][-1].update(repair=repair, mended=mended)
UP = -1.55
def put(repair, x, y=0., s=1., movers=(), idle=()):
    """Both states of one building, then what moves when it is mended and what keeps it company while broken. Offsets are in drawing units."""
    n = BUILD[repair][0]; u = s / UNIT; P(f'{n}_broken', x, y, repair, False, scale=s, tag=f'{repair}_old'); P(f'{n}_mended', x, y, repair, True, scale=s, tag=repair)
    for L, m in ((movers, True), (idle, False)):
        for q, dx, dy, *k in L: k = k[0] if k else dict(scale=.6 / s) if q == 'sparrow' else {}; P(q, x + dx * u, y + dy * u, repair, m, scale=s * k.get('scale', 1), flip=k.get('flip', False), parent=repair if m else f'{repair}_old')
MID = 20.6
for q in BACK:
    if q['depth'] == 1: continue
    q = dict(q); 'speed' in q or q.update(x=round(q['x'] + (MID - HOME) * q['depth'], 4)); PLACES.setdefault(S, []).append(q)
for x in (0, 6, 12, 22, 28, 34): P('terrace', x, UP, phase=0)
def put_pine(x, y, s=1., flip=False, tag='pine'):
    f = -1 if flip else 1; P('pine_trunk', x, y + .02, scale=s, flip=flip, tag=tag); [P(f'pine_pad_{n}', x + f * dx * s / UNIT, y + dy * s / UNIT, scale=s, flip=flip, parent=tag) for n, dx, dy in ((1, -92, -150), (2, 132, -222), (3, -62, -290), (1, 88, -352))]
put_pine(.5, UP, .85, False, 'pine1'); put_pine(10.2, UP, .8, True, 'pine2'); put_pine(38.2, UP, .7, True, 'pine3')
put('windmill', 3.6, UP, .86, [('windmill_sails', 0, -352)], [('sparrow', 60, -418)])
put('pagoda', 7.35, UP, .78, [('pagoda_bell', d * w, y) for w, y in ((172, -152), (146, -300), (120, -440)) for d in (-1, 1)], [('sparrow', -60, -346)])
put('assayOffice', 13.3, UP, .88, [('scale_post', 0, -278), ('scale_beam', 0, -350), ('scale_pan', -58, -348, dict(scale=.8)), ('scale_pan', 58, -348, dict(scale=.8))], [('weather_doll', 40, -150)])
put('storehouse', 16.1, UP, .88, [('rice_bale', 96, -262, dict(scale=.8))], [('sparrow', 40, -376)])
put('festivalHall', 25.15, UP, .80, [('festival_drum', 0, -58)] + [(f'paper_lamp_{i%2+1}', x, -214 + 8 * abs(i - 2.5)) for i, x in enumerate((-170, -118, -66, 66, 118, 170))], [('weather_doll', -110, -212)])
put('carpenter', 28.95, UP, .84, [('sawhorse', 190, 0), ('pinwheel_stick', -196, 0), ('pinwheel', -196, -100)], [('sparrow', 30, -98)])
put('herbGarden', 36.1, UP, .84, [(f'herb_{i%3+1}', x, -38) for i, x in enumerate((-160, -108, -58, 60, 112, 162))] + [('butterfly', 90, -120, dict(scale=.6)), ('butterfly', -120, -140, dict(scale=.45))], [('sparrow', -146, -102)])
put('observatory', 32.3, UP, .84, [('telescope', 22, -330), ('star_vane_pole', -30, -390), ('star_vane', -30, -446)], [('sparrow', -80, -292)])
put('boathouse', 1.75, 0, .9, [('hung_boat', -44, -178), ('lantern_small', 184, -214)], [('sparrow', 150, -72)])
put('fishMarket', 5.05, 0, .92, [('hung_fish', -78, -178), ('hung_fish', 78, -178), ('catch_flag_pole', 196, 0), ('catch_flag', 199, -296)], [('weather_doll', -80, -172)])
SHOP = 7.5
for i, n in enumerate(('worn', 'mended')): P(f'shop_{n}', SHOP, tag='shop'); PLACES[S][-1]['stage'] = i
P('shop_curtain', SHOP + 56 / UNIT, -150 / UNIT, parent='shop'); P('lantern_small', SHOP - 112 / UNIT, -172 / UNIT, scale=1.15, parent='shop'); P('shop_basket', SHOP - 92 / UNIT, .02, scale=.8, parent='shop')
put('shrine', 10, 0, .95, [('shrine_rope', 0, -176, dict(scale=.78)), *[('paper_streamer', d, -158 + abs(d) * .2, dict(scale=.6)) for d in (-52, 0, 52)]], [('sparrow', -70, -304)])
put('stampOffice', 14.55, 0, .98, [('giant_stamp', 0, -302)], [('sparrow', 60, -292)])
put('teahouse', 17.3, 0, .95, [('smoke_1', -92, -292, dict(scale=.7)), ('tea_curtain', 36, -150), ('tea_bench', -80, 0), ('tea_parasol', -132, 0)], [('weather_doll', -60, -162)])
put('bathhouse', 20.75, 0, .92, [('smoke_3', 167, -478), ('smoke_2', -120, -430, dict(scale=.8)), ('shadow_mother', -150, -80, dict(scale=.9)), ('shadow_child', -118, -80, dict(scale=.9)), ('bath_curtain', 0, -160), ('lantern_small', -92, -190), ('lantern_small', 92, -190), ('wind_chime', 230, -198), ('wind_chime', -230, -198)], [('weather_doll', -90, -190), ('sparrow', -120, -286)])
put('lift', 23.35, 0, .8, [('lift_wheel', 0, -284, dict(scale=1)), ('lift_cage', 0, -250 + 0)], [('sparrow', 60, -340)])
put('workshop', 26.35, 0, .95, [('grindstone', 30, -76), ('wind_chime', 170, -190)], [('weather_doll', 112, -186)])
put('forge', 29.55, 0, 1., [('smoke_2', 126, -250), ('lantern_small', -150, -140)], [('sparrow', -60, -236)])
put('toolmaker', 32.55, 0, .98, [('smoke_1', -40, -412, dict(scale=.6)), ('pick_sign', 142, -196)], [('sparrow', 60, -276)])
put('pottery', 35.35, 0, .88, [('smoke_3', 190, -270, dict(scale=.9)), ('jars_mended', -232, 0)], [('jars_broken', -232, 0), ('sparrow', -90, -286)])
put('glassworks', 38.35, 0, .95, [('smoke_2', 74, -430, dict(scale=.8)), *[(f'glass_float_{i%3+1}', x, -186) for i, x in enumerate((-110, -76, -42, -8, 26))]], [('weather_doll', -70, -184)])
for i, x in enumerate((3.55, 8.52, 13.5, 15.85, 18.65, 22.55 + 1.75, 27.95, 31.15, 37.05)): put('lanterns', x, 0, .8, [('lantern_small', 46, -172)], [('sparrow', 10, -218)] if i % 4 == 1 else [])
MINE, K = 12, 1.15
P('torii', MINE, 0, scale=K, tag='torii'); P('shrine_rope', MINE, -1.21 * K / .78, scale=K, parent='torii'); [P('paper_streamer', MINE + d * K / .78, (-1.07 + .05 * abs(d)) * K / .78, scale=.8, parent='torii') for d in (-.36, 0, .36)]
P('lantern_big', MINE - .5, -1.44, scale=.6, parent='torii'); P('mine_sign', MINE + .5, .02, scale=.9); P('mine_ladder', MINE - .52, .02)
P('mine_props', MINE); P('mine_lamp', MINE + .62, .17); P('mine_hatch', MINE)
[P('paving', x, 0) for x in (-1, 2, 5, 8, *range(13, 40, 3))]
P('streamer_pole', 39.15, UP, tag='pole'); [P(n, 39.11, UP + y, flip=True) for n, y in (('carp_father', -3.75), ('carp_mother', -3.10), ('carp_finn', -2.55))]
r = random.Random(5)
[P(b, x, .02, scale=.8) for b, x in (('bush_1', 8.85), ('bush_2', 13.35), ('bush_1', 24.45), ('bush_2', 33.95), ('bush_1', 3.35))]; [P('plume_grass', x, .02, flip=x > 20, scale=.85) for x in (.15, 18.9, 24.2, 27.75, 36.9)]
for i in range(56): x = i * .72 + r.uniform(-.3, .3); g, k = r.randrange(4) + 1, r.random() < .5; abs(x - MINE) < 1.12 or P(f'grass_{g}', x, .02, flip=k, scale=.8)
# the first village, which this street replaced, and the parts that only it used
for n in ('inn', 'curtain_1', 'curtain_2', 'curtain_3', 'workshop', 'shrine', 'lift_frame'): del PARTS[n]
del PLACES['village']
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
