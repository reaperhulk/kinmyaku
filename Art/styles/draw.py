"""Flat drawings of everything in the first scene, as vector shapes shared by every style.

Colours are names, looked up in a style's palette when drawn. Key lines are kept apart from the
fills, so a style can thicken, tint, shift or drop them. Names starting with 'glow' give off light.
"""
import io, math, random
import numpy as np, cairosvg
from PIL import Image

class Art:
    """A list of shapes. Fill shapes may carry a key line; strokes are drawn detail."""
    def __init__(self): self.items = []
    def fill(self, d, color, key=1.): self.items.append(('fill', d, color, key, '')); return self
    def line(self, d, w=1.): self.items.append(('key', d, None, w, '')); return self
    def stroke(self, d, color, w): self.items.append(('stroke', d, color, w, '')); return self
    def ell(self, x, y, rx, ry, color, key=1.):
        return self.fill(f'M{x-rx},{y}a{rx},{ry} 0 1,0 {2*rx},0a{rx},{ry} 0 1,0 {-2*rx},0Z', color, key)
    def poly(self, pts, color, key=1.): return self.fill('M' + 'L'.join(f'{x:.1f},{y:.1f}' for x, y in pts) + 'Z', color, key)
    def add(self, other, x=0, y=0, s=1., flip=False, rot=0):
        t = f'translate({x:.1f} {y:.1f}) rotate({rot:.1f}) scale({-s if flip else s:.4f} {s:.4f})'
        for k, d, c, w, tr in other.items: self.items.append((k, d, c, w / s if k != 'stroke' else w, t + ' ' + tr))
        return self

def raster(art, size, pal, part='fill', weight=3.):
    """part: 'fill' colours only, 'key' lines only (as a mask), 'glow' light-giving shapes only."""
    W, H = size; o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><g stroke-linejoin="round" stroke-linecap="round">']
    for k, d, c, w, t in art.items:
        if part == 'key':
            f = '#000' if k != 'key' else 'none'                  # shapes in front hide the lines behind them
            if k == 'stroke': continue
            s = f' stroke="#fff" stroke-width="{w*weight:.2f}"' if w else ''
            o.append(f'<path transform="{t}" d="{d}" fill="{f}"{s}/>')
        else:
            if k == 'key': continue
            col = pal[c]
            if part == 'glow': col = '#fff' if c.startswith('glow') else '#000'
            a = f'fill="{col}"' if k == 'fill' else f'fill="none" stroke="{col}" stroke-width="{w}"'
            o.append(f'<path transform="{t}" d="{d}" {a}/>')
    o.append('</g></svg>'); im = Image.open(io.BytesIO(cairosvg.svg2png('\n'.join(o).encode()))).convert('RGBA')
    a = np.asarray(im).astype(np.float32) / 255
    return a[..., 0] * a[..., 3] if part in ('key', 'glow') else a

def taper(pts, widths):
    """A closed outline around a path whose width changes along it: brush strokes, roots, veins."""
    p = np.array(pts, float); t = np.gradient(p, axis=0); n = np.stack([-t[:, 1], t[:, 0]], 1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    w = np.array(widths)[:, None] / 2; q = np.concatenate([p + n * w, (p - n * w)[::-1]]); return 'M' + 'L'.join(f'{x:.1f},{y:.1f}' for x, y in q) + 'Z'

def curve(*c, n=24):
    t = np.linspace(0, 1, n)[:, None]; a, b, d, e = (np.array(k, float) for k in c)
    return (1-t)**3*a + 3*(1-t)**2*t*b + 3*(1-t)*t*t*d + t**3*e

def lock(a, b, c, d, w): t = np.linspace(0, 1, 24); return taper(curve(a, b, c, d), w * np.sin(np.pi * np.clip(t * .93 + .05, 0, 1)) ** .7)

# ------------------------------------------------------------------ people and animals
def heroine():
    """About 400 by 480, facing right, feet at y=455."""
    a = Art()
    # pickaxe and basket on her back
    a.fill(taper([(88, 306), (150, 62)], [11, 9]), 'wood'); a.fill('M86,96C108,56 150,40 208,58C168,60 128,72 86,96Z', 'steel')
    a.fill('M130,186C124,216 126,250 134,276L192,280L196,184Z', 'straw')
    for y in (206, 230, 254): a.line(f'M128,{y}L192,{y+3}', .6)
    # far leg, pushing off
    a.fill('M182,276C178,314 162,344 136,366L166,394C202,366 224,330 236,284Z', 'trousers2')
    a.fill('M139,362L168,390C164,404 158,416 156,428C158,440 152,450 142,446L108,408C116,398 130,382 139,362Z', 'boot2')
    # near leg, stepping forward
    a.fill('M206,280C222,322 240,360 252,402L294,394C292,352 282,316 272,280Z', 'trousers')
    a.line('M246,300C256,330 264,356 270,384', .6)
    a.fill('M250,398L295,390C296,404 298,416 302,424C318,428 334,436 336,452L254,455C254,436 252,416 250,398Z', 'boot'); a.line('M252,414L298,407', .6)
    # far sleeve hint, jacket
    a.fill('M204,156C186,178 176,226 170,292C204,304 246,304 284,294C282,246 274,196 252,156Z', 'coat')
    a.fill('M171,280C204,292 246,292 283,283L284,294C246,304 204,304 170,292Z', 'trim', .7)
    a.fill('M226,154C246,196 258,246 262,298L280,295C276,244 266,194 248,152Z', 'collar', .8)
    a.fill('M177,232C208,242 248,242 278,234L280,252C248,262 206,262 174,252Z', 'sash'); a.fill('M240,240C236,262 226,280 216,292L234,294C244,280 252,262 252,242Z', 'sash', .8)
    # head
    a.fill('M214,134L216,164C226,174 240,172 248,160L246,140Z', 'skin2', .8)
    a.fill('M206,96C206,70 230,62 252,66C272,74 278,94 280,108C284,116 290,122 288,127C286,131 281,130 280,133C281,138 281,141 278,144C280,154 270,164 256,163C234,162 212,140 206,112Z', 'skin')
    a.ell(252, 138, 11, 6, 'blush', 0)
    a.fill('M246,113C252,104 264,103 272,111C270,124 250,126 246,113Z', 'white', 0); a.ell(262, 114, 6.5, 9, 'hair', 0); a.ell(264, 110, 2.2, 2.8, 'white', 0)
    a.line('M244,117C247,102 263,97 274,106', 1.2); a.stroke('M263,145C267,152 274,152 279,146', 'lip', 4)
    # hair, streaming behind
    a.fill('M284,96C284,62 256,36 220,38C178,40 158,76 156,118C152,166 116,206 48,222C76,232 100,230 122,222C98,254 66,276 22,284C62,296 104,284 134,262C122,296 98,320 64,336C122,336 168,292 188,240C202,204 214,176 216,146C208,128 214,110 228,98C242,104 256,100 262,88C268,94 276,98 284,96Z', 'hair')
    for p in [((196, 52), (168, 96), (176, 196), (66, 330), 13), ((226, 44), (178, 78), (182, 170), (118, 272), 9), ((182, 62), (150, 130), (140, 220), (34, 285), 13), ((170, 84), (156, 160), (110, 208), (60, 223), 9), ((208, 100), (194, 160), (190, 230), (110, 318), 9), ((244, 42), (276, 54), (280, 78), (280, 92), 8), ((240, 52), (222, 66), (212, 90), (204, 124), 7)]:
        a.fill(lock(*p), 'streak', 0)
    for p in [((214, 46), (166, 90), (180, 190), (92, 306), 5), ((178, 74), (152, 146), (130, 220), (52, 286), 5), ((254, 46), (268, 58), (272, 72), (272, 90), 4)]: a.fill(lock(*p), 'streak2', 0)
    a.line('M186,60C150,130 160,200 88,262', .5); a.line('M206,110C196,170 186,220 134,262', .5)
    a.fill('M226,96C214,122 226,162 208,204C232,186 242,150 238,100Z', 'hair', .8); a.fill(lock((230, 104), (222, 132), (230, 160), (216, 192), 6), 'streak', 0)
    a.fill(taper(curve((200, 52), (224, 66), (252, 66), (282, 88)), [9] * 24), 'sash', .7)            # headband
    # near arm, lantern on a short pole
    a.fill(taper([(306, 214), (366, 176)], [6, 6]), 'wood', .8); a.stroke('M366,176L366,194', 'dark', 3)
    a.fill('M228,168C256,166 290,182 318,194C322,208 316,226 306,236C280,234 250,224 230,208C222,194 222,178 228,168Z', 'coat')
    a.fill('M308,190L318,194C322,208 316,226 306,236L296,234C306,222 310,206 308,190Z', 'trim', .7); a.line('M246,186C262,196 276,204 288,218', .6)
    a.ell(321, 212, 11, 10, 'skin')
    a.add(lantern(), 366, 224, .36)
    return a

def lantern():
    """A paper lantern about 120 by 190, centred on 0,0."""
    a = Art(); a.stroke('M0,-100L0,-76', 'dark', 4)
    a.fill('M-30,-68C-66,-48 -66,48 -30,68L30,68C66,48 66,-48 30,-68Z', 'glow_paper'); a.fill('M-14,-68C-32,-40 -32,40 -14,68L14,68C32,40 32,-40 14,-68Z', 'glow_core', 0)
    for i in range(-3, 4): y = i * 17; w = 57 - 1.45 * i * i; a.stroke(f'M{-w},{y}Q0,{y+9} {w},{y}', 'rib', 3.2)
    a.fill('M-32,-78L32,-78L34,-64L-34,-64Z', 'dark'); a.fill('M-34,64L34,64L32,78L-32,78Z', 'dark'); a.stroke('M0,78L0,104', 'sash', 6); return a

def cat():
    """Elara: seal-point Siamese, sitting. About 200 by 250, feet at y=240."""
    a = Art()
    a.fill(taper(np.concatenate([curve((128, 222), (182, 240), (202, 206), (184, 172)), curve((184, 172), (172, 150), (186, 132), (196, 138))]), np.linspace(20, 11, 48)), 'seal')
    a.fill('M72,108C52,140 40,186 50,226C54,242 142,244 150,226C160,186 142,138 118,106Z', 'cream')
    a.fill('M118,150C146,166 154,200 150,226C146,238 124,240 116,238C132,214 132,180 118,150Z', 'cream2', 0); a.line('M118,178C104,196 104,218 114,236', .7)
    for x in (70, 94): a.fill(f'M{x},146C{x-3},180 {x-2},210 {x-6},232C{x-6},242 {x+17},242 {x+16},232C{x+16},206 {x+18},176 {x+20},146Z', 'cream', 0); a.fill(f'M{x-1},188C{x-2},206 {x-3},220 {x-6},232C{x-6},242 {x+17},242 {x+16},232C{x+16},216 {x+17},202 {x+18},188Z', 'seal', .7)
    a.fill('M50,72L38,8C62,18 80,34 86,48Z', 'seal'); a.fill('M144,72L158,8C134,18 114,34 108,48Z', 'seal')
    a.fill('M54,56L47,22C60,30 70,40 74,48Z', 'ear', 0); a.fill('M140,56L149,22C136,30 126,40 121,48Z', 'ear', 0)
    a.fill('M97,40C62,38 46,58 48,80C52,106 76,128 97,128C118,128 142,106 146,80C148,58 132,38 97,40Z', 'cream')
    a.fill('M97,58C82,60 74,72 66,84C68,104 84,124 97,125C110,124 126,104 128,84C120,72 112,60 97,58Z', 'seal', 0)
    a.fill('M58,78C64,66 80,68 88,82C80,92 64,92 58,78Z', 'glow_eye'); a.fill('M136,78C130,66 114,68 106,82C114,92 130,92 136,78Z', 'glow_eye')
    a.ell(75, 80, 3.6, 8, 'dark', 0); a.ell(119, 80, 3.6, 8, 'dark', 0); a.fill('M90,101L104,101L97,109Z', 'nose', 0); a.stroke('M97,109L97,114M88,117Q97,120 106,117', 'cream2', 2.4)
    for s in (-1, 1): a.stroke(f'M{97+s*18},108L{97+s*62},100M{97+s*18},112L{97+s*62},116', 'cream', 2)
    return a

# ------------------------------------------------------------------ village
def roof(a, cx, y0, y1, r0, r1, tile='tile', tile2='tile2', lift=26, cols=22):
    """Curved tile roof from a ridge of half-width r0 at y0 to eaves of half-width r1 at y1."""
    def P(s, t): x = cx + s * (r0 + (r1 - r0) * t ** 1.45); return x, y0 + (y1 - y0) * t ** .82 - lift * abs(s) ** 5 * t ** 2
    S = np.linspace(-1, 1, 41); Tt = np.linspace(0, 1, 12)
    pts = [P(s, 0) for s in S] + [P(1, t) for t in Tt] + [P(s, 1) for s in S[::-1]] + [P(-1, t) for t in Tt[::-1]]
    under = [P(s, 1) for s in S]; a.poly([(x, y - 2) for x, y in under] + [(cx + (x - cx) * .965, y + 17) for x, y in under[::-1]], 'wood2')
    a.poly(pts, tile)
    c = np.linspace(-1, 1, cols + 1)
    for i in range(cols):                                         # each course catches moonlight on one side
        a.poly([P(c[i] + (c[1]-c[0]) * .52, t) for t in Tt] + [P(c[i + 1], t) for t in Tt[::-1]], tile2, 0)
    for s in c[1:-1]: a.line('M' + 'L'.join('%.1f,%.1f' % P(s, t) for t in Tt), .62)
    for t in (.3, .55, .78): a.line('M' + 'L'.join('%.1f,%.1f' % P(s, t) for s in S), .5)
    for s in (c[1:] + c[:-1]) / 2: x, y = P(s, 1); a.ell(x, y + 1, r1 / cols * .72, r1 / cols * .72, tile2, .7)
    rx = r0 + 12; a.fill(f'M{cx-rx-8},{y0-20}C{cx-rx/2},{y0-10} {cx+rx/2},{y0-10} {cx+rx+8},{y0-20}L{cx+rx},{y0+10}L{cx-rx},{y0+10}Z', tile2); a.line(f'M{cx-rx},{y0-3}L{cx+rx},{y0-3}', .7)
    for s in (-1, 1): a.fill(f'M{cx+s*rx},{y0+10}C{cx+s*(rx+22)},{y0+4} {cx+s*(rx+18)},{y0-30} {cx+s*(rx+4)},{y0-38}C{cx+s*(rx+2)},{y0-24} {cx+s*(rx-10)},{y0-14} {cx+s*(rx-12)},{y0+8}Z', tile)

def shoji(a, x, y, w, h, nx, ny):
    a.fill(f'M{x},{y}h{w}v{h}h{-w}Z', 'glow_paper'); a.fill(f'M{x},{y+h*.45}h{w}v{h*.55}h{-w}Z', 'glow_core', 0)
    for i in range(1, nx): a.stroke(f'M{x+w*i/nx},{y}v{h}', 'wood2', 3)
    for j in range(1, ny): a.stroke(f'M{x},{y+h*j/ny}h{w}', 'wood2', 3)
    a.line(f'M{x},{y}h{w}v{h}h{-w}Z', 1)

def noren(i):
    """One of the three curtain panels in the inn's doorway, hung from 0,0."""
    a = Art(); a.fill('M-20.5,0h41v56q-20,7 -41,0Z', 'noren', .8)
    if i == 1: a.ell(0, 26, 15, 15, 'white', 0); a.fill('M-6,38C-14,28 2,22 -3,12C10,20 12,30 6,38Z', 'noren', 0)       # hot-spring mark
    return a
HOUSE_LANTERNS = [(-124, -138), (124, -138)]; HOUSE_NOREN = [(-41.4, -166), (0, -166), (41.4, -166)]

def house(loose=True):
    """Two-storey inn, about 800 wide, ground at y=0, x centred on 0. loose=False leaves off the parts that move."""
    a = Art(); a.fill('M-330,-18H330V6H-330Z', 'stone')
    for x in range(-300, 330, 60): a.line(f'M{x},-18v22', .6)
    a.fill('M-300,-200H300V-18H-300Z', 'wall')
    a.fill('M-300,-66H300V-18H-300Z', 'wood')
    for x in range(-290, 300, 20): a.line(f'M{x},-64v44', .4)
    for x in (-290, -175, 82, 197): shoji(a, x, -160, 100, 118, 4, 4)
    a.fill('M-62,-172H62V-18H-62Z', 'glow_core')
    for x in (-300, -180, -70, 70, 190, 300): a.fill(f'M{x-6},-206h12v190h-12Z', 'wood2', .7)
    a.fill('M-306,-178H306V-166H-306Z', 'wood2', .7)
    a.fill('M-186,-400H186V-268H-186Z', 'wall')
    for x in (-160, -50, 60): shoji(a, x, -352, 100, 66, 4, 2)
    a.fill('M-196,-290H196V-278H-196Z', 'wood', .7)
    for x in range(-190, 200, 19): a.line(f'M{x},-290v24', .5)
    roof(a, 0, -292, -190, 215, 400, cols=30); roof(a, 0, -500, -380, 120, 285, cols=20)
    if loose:
        for i, (x, y) in enumerate(HOUSE_NOREN): a.add(noren(i), x, y)
        for x, y in HOUSE_LANTERNS: a.add(lantern(), x, y, .34)
    return a

def bush(seed, w=110, h=70):
    r = random.Random(seed); a = Art()
    for i in range(6): x = -w/2 + w * (i + .5) / 6; q = h * (.55 + .4 * math.sin(math.pi * (i + .5) / 6)) * r.uniform(.8, 1.1); a.ell(x, -q * .55, w * .15, q * .55, ['leaf', 'leaf2'][i % 2])
    return a

def cedar(h, seed):
    r = random.Random(seed); a = Art(); a.fill(f'M-5,0L-3,{-h*.9}L3,{-h*.9}L5,0Z', 'wood2', .7); n = 7
    for i in range(n):
        t = i / n; y = -h * (.12 + .74 * t); w = h * .24 * (1 - t) ** .8 + 7; d = h * .23
        a.fill(f'M{-w},{y+r.uniform(-3,3)}Q{-w*.5},{y+9} {-w*.35},{y+3}Q0,{y+13} {w*.4},{y+3}Q{w*.6},{y+9} {w},{y+r.uniform(-3,3)}Q{w*.32},{y-d*.45} 0,{y-d}Q{-w*.32},{y-d*.45} {-w},{y}Z', 'pine' if i % 2 else 'pine2', .7)
    return a

# ------------------------------------------------------------------ ores, roots, grass
def crystals(kind, seed):
    """A cluster of points about 120 across, centred on 0,0. Each has a light, middle and dark face."""
    r = random.Random(seed); a = Art(); n = 6
    for i in sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2)):
        ang = (-1.15 + 2.3 * i / (n - 1)) + r.uniform(-.1, .1); L = 72 * (1 - .34 * abs(ang)) * r.uniform(.85, 1.12); w = 13 * r.uniform(.85, 1.15)
        q = lambda x, y: (x * math.cos(ang) + y * math.sin(ang) + ang * 9, x * math.sin(ang) - y * math.cos(ang) + 26)
        tip = L + w * 1.25; a.poly([q(-w, 0), q(-w, L), q(-w*.2, tip), q(w, L*.94), q(w, 0)], kind + '2')
        a.poly([q(-w, 0), q(-w, L), q(-w*.2, tip), q(-w*.15, L*.9), q(-w*.15, 0)], kind + '1', 0); a.poly([q(w*.55, 0), q(w*.5, L*.9), q(-w*.2, tip), q(w, L*.94), q(w, 0)], kind + '3', 0)
        a.line('M%.1f,%.1fL%.1f,%.1f' % (*q(-w*.15, 0), *q(-w*.15, L*.9)), .45)
    a.poly([(-40, 34), (-32, 20), (-12, 25), (6, 17), (26, 23), (42, 33), (28, 44), (-26, 45)], kind + '3')
    return a

def nuggets(kind, seed):
    """Lumps of raw metal about 110 across, cut into three tones."""
    r = random.Random(seed); a = Art()
    for x, y, R in ((-30, 12, 25), (31, 14, 24), (4, -20, 27), (-3, 24, 21), (-38, -20, 11), (40, -20, 10)):
        n = 7; o = r.random(); v = [(x + R * r.uniform(.86, 1.1) * math.cos(6.283 * (i + o) / n), y + R * r.uniform(.8, 1.) * math.sin(6.283 * (i + o) / n)) for i in range(n)]
        c = (x - R * .16, y - R * .2); a.poly(v, kind + '2'); v2 = v + v[:1]
        for i in range(n):
            mx, my = (v2[i][0] + v2[i+1][0]) / 2 - x, (v2[i][1] + v2[i+1][1]) / 2 - y; d = -mx - 1.3 * my
            if abs(d) > R * .35: a.poly([c, v2[i], v2[i+1]], kind + ('1' if d > 0 else '3'), 0)
        k = r.randrange(n)
        for i in (k, k + 3): a.line('M%.1f,%.1fL%.1f,%.1f' % (*c, *v[i % n]), .45)
    return a

def root(seed, L):
    r = random.Random(seed); a = Art(); ph = r.random() * 6; t = np.linspace(0, 1, 40); k = r.uniform(18, 34)
    x = k * np.sin(t * 4.5 + ph) * t + 9 * np.sin(t * 13 + ph) * t; y = t * L; a.fill(taper(np.stack([x, y], 1), 15 * (1 - t) ** .8 + 2.5), 'root')
    for s in (.35, .6):
        i = int(s * 40); d = r.choice([-1, 1]); u = np.linspace(0, 1, 14); a.fill(taper(np.stack([x[i] + d * 42 * u ** .8, y[i] + 60 * u ** 1.5], 1), 7 * (1 - u) + 2), 'root', .8)
    return a

def grass(w, seed):
    r = random.Random(seed); a = Art()
    for i in range(int(w / 7)):
        x = r.uniform(0, w); h = r.uniform(12, 34); b = r.uniform(-14, 14); a.fill(f'M{x-3:.1f},3Q{x+b*.2:.1f},{-h*.6:.1f} {x+b:.1f},{-h:.1f}Q{x+b*.2+4:.1f},{-h*.5:.1f} {x+4:.1f},3Z', r.choice(['leaf', 'leaf2']), .5)
    return a
