"""Where one layer meets the next, one set for all five borders. Usage: thresholds.py OUTDIR [PART ...]

gate_1 to gate_5 are arches 5 tiles wide, open for 3 tiles in the middle. The left half belongs to the layer above and the right half to
the layer below, and gold holds them together. The plate at the top names the layer below.
mix_N_floor, mix_N_ceiling and mix_N_wall are small things with something of both layers, for the last and first few rows at border N.
The grounds frostroot, meltstone, redsand, tidemud and goldreef in ground.py belong to borders 1 to 5 in the same order.
"""
from parts import *
from cedar_roots import blob, path, old_root
from variety import limb, leaf, flower, ring
from edge_of_the_sea import letters
PARTS.clear(); PLACES.clear(); S = 'thresholds'
R0, R1, TOP = 212, 330, -210                                       # inner and outer half width, and where the curve begins

def half(side, base, light, dark, blocks, mark=None):
    """One half of an arch, in blocks that follow the curve."""
    a = Art(); s = side; P = lambda r, t: (s * r * math.sin(t), TOP - r * .92 * math.cos(t)); T = np.linspace(0, math.pi / 2, blocks + 1); r = random.Random(blocks)
    n = 4; Y = np.linspace(8, TOP, n + 1)
    for i in range(n):
        g = [r.uniform(-5, 5) for _ in range(2)]; q = [(s * (R0 + g[0]), Y[i]), (s * (R1 + g[1]), Y[i]), (s * (R1 + g[1]), Y[i + 1]), (s * (R0 + g[0]), Y[i + 1])]; a.poly(q, base); m = s * (R0 + (R1 - R0) * (.70 if s > 0 else .30)); a.poly([(m, Y[i]), q[1] if s > 0 else q[0], q[2] if s > 0 else q[3], (m, Y[i + 1])], dark, 0); x0 = s * (R0 + 8) if s > 0 else s * (R1 - 8); a.poly([(x0, Y[i] - 5), (x0 + 9, Y[i] - 5), (x0 + 9, Y[i + 1] + 5), (x0, Y[i + 1] + 5)], light, 0)
        mark and mark(a, s * (R0 + R1) / 2, (Y[i] + Y[i + 1]) / 2, i)
    for i in range(blocks):
        g = r.uniform(-4, 6); t = np.linspace(T[i], T[i + 1], 8); out, inn = [P(R1 + g, u) for u in t], [P(R0 + g * .5, u) for u in t]; a.poly(out + inn[::-1], base).poly([P(R1 - 6 + g, u) for u in t[1:-1]] + [P(R1 - 26 + g, u) for u in t[1:-1]][::-1], light, 0).poly([P(R0 + 5, u) for u in t[1:-1]] + [P(R0 + 27, u) for u in t[1:-1]][::-1], dark, 0)
        mark and mark(a, *P((R0 + R1) / 2, (T[i] + T[i + 1]) / 2), i + n)
    return a
def seam(a, seed):
    """The gold that joins the halves over the top, with runs into both."""
    r = random.Random(seed); y0, y1 = TOP - R1 * .92 - 6, TOP - R0 * .92 + 6; p = [(r.uniform(-14, 14) * (0 < i < 7), y0 + (y1 - y0) * i / 7) for i in range(8)]; a.fill(taper(p, [16, 12, 17, 12, 16, 11, 15, 12]), 'glow_seam', .7)
    for i in range(6):
        s = 1 if i % 2 else -1; q = [p[1 + i]]; g = r.uniform(-.2, .5)
        for _ in range(5): g += r.uniform(-.3, .4); q.append((q[-1][0] + s * r.uniform(17, 30) * math.cos(g), q[-1][1] + 21 * math.sin(g) + 5))
        a.fill(taper(q, np.linspace(10, 1.5, 6)), 'glow_seam', .6)
    return a.fill(taper(p, [5] * 8), 'glow_seam1', 0)
def plate(a, ch, bg, fg):
    y = TOP - (R0 + R1) / 2 * .92; a.fill(f'M-46,{y-46}H46V{y+46}H-46Z', 'wood').fill(f'M-38,{y-38}H38V{y+38}H-38Z', bg, .7); letters(a, ch, 0, y, 60, fg); [a.ell(u, y + v, 3.6, 3.6, 'gold', .4) for u in (-42, 42) for v in (-42, 42)]; return a
def bark(a, x, y, i): a.line(f'M{x-34:.0f},{y-8:.0f}q18,-9 34,0t34,0M{x-26:.0f},{y+10:.0f}q14,-6 28,0t24,-2', .6); i % 3 == 0 and a.ell(x + 12, y, 10, 13, 'bark2', .7)
def crystal(a, x, y, i): a.line(f'M{x-28:.0f},{y+16:.0f}L{x-6:.0f},{y-18:.0f}L{x+20:.0f},{y+6:.0f}M{x-6:.0f},{y-18:.0f}L{x-2:.0f},{y+20:.0f}', .6)
def hatch(a, x, y, i): [a.line(f'M{x+k*9-14:.0f},{y+18:.0f}l12,-24', .5) for k in range(3 + i % 2)]
def star(a, x, y, i): a.poly([(x + q * math.cos(t), y + q * math.sin(t)) for t, q in zip(np.linspace(0, 6.283, 17)[:-1], (25, 15) * 8)], ('teal', 'teal2')[i % 2], .7).ell(x, y, 7, 7, 'cream', .5)
def band(a, x, y, i): a.fill(taper([(x - 40, y + 5), (x - 14, y - 7), (x + 12, y + 7), (x + 40, y - 4)], [6, 13, 11, 6]), ('red_e1', 'bone')[i % 2], 0).line(f'M{x-40:.0f},{y+18:.0f}q22,-14 40,0t38,-6', .5)
def shell_(a, x, y, i): a.add(Art().fill('M0,18C-24,14 -24,-14 0,-20C24,-14 24,14 0,18Z', ('pearl1', 'pinkf')[i % 2], .7).line('M0,16L-15,-6M0,16V-18M0,16L15,-6', .5), x, y, .9, False, i * 40)
def wave(a, x, y, i): a.stroke(f'M{x-32:.0f},{y+6:.0f}q8,-18 22,-8q6,6 -2,10M{x-2:.0f},{y+6:.0f}q8,-18 22,-8q6,6 -2,10', 'glow_seam', 4)
STONES = dict(cedar=('bark', 'root', 'bark2', bark), ice=('ice2', 'ice1', 'ice3', crystal), basalt=('basalt2', 'basalt1', 'basalt3', hatch), rose=('sand1', 'cream', 'sand2', star), rose2=('rose2', 'rose1', 'rose3', star), red=('red_e', 'red_e1', 'red_e2', band), sea=('stone', 'cloud2', 'stone2', shell_), sea2=('seap1', 'glass1', 'seap2', shell_), seam=('vault1', 'farseam3', 'vault', wave))
HOLD = dict(cedar=5, ice=4, basalt=6, rose=7, rose2=6, red=5, sea=6, sea2=5, seam=6)
def gate(n, up, down, ch, bg, fg, trim):
    a = Art(); a.add(half(-1, *STONES[up][:3], HOLD[up], STONES[up][3])).add(half(1, *STONES[down][:3], HOLD[down], STONES[down][3])); trim(a); seam(a, n); plate(a, ch, bg, fg); part(f'gate_{n}', a); place(S, f'gate_{n}', n * 6 - 2.5, 5)
UPY = lambda x, r: TOP - .92 * math.sqrt(max(r * r - x * x, 0))      # height of the curve at x
def snow(a, x0, x1):
    x = np.linspace(x0, x1, 34); k = np.sin(np.linspace(.03, 3.11, 34)) ** .5; a.poly([(u, UPY(u, R1) + 3 - k0 * (19 + 6 * math.sin(u / 17))) for u, k0 in zip(x, k)] + [(u, UPY(u, R1) + 3 + k0 * (11 + 6 * math.sin(u / 13))) for u, k0 in zip(x[::-1], k[::-1])], 'foam', .8)
def t1(a):
    for x in (-310, -262, -200, -140): a.ell(x, UPY(x, R1) + 7, 28, 14, 'leaf2' if x % 4 else 'leaf', .7)
    [a.fill(f'M{x-9},{UPY(x,R0)-6:.0f}L{x},{UPY(x,R0)+L:.0f}L{x+9},{UPY(x,R0)-6:.0f}Z', 'ice1', .7) for x, L in ((60, 54), (84, 36), (112, 66), (142, 40), (168, 52))]; snow(a, 48, 320)
    [a.fill(limb(((x, UPY(x, R0) - 8), (x + b, UPY(x, R0) + L * .3), (x - b, UPY(x, R0) + L * .7), (x, UPY(x, R0) + L)), 8, 2), 'root', .7) for x, L, b in ((-160, 90, 12), (-120, 60, -10), (-78, 78, 9))]
def t2(a):
    snow(a, -320, -56); [a.fill(taper([(x, y), (x + 14, y + 20), (x + 2, y + 40), (x + 16, y + 62)], [3, 8, 7, 2]), 'glow_lava', .6) for x, y in ((-286, -190), (-262, -96), (-292, -330))]
    a.fill('M190,10C216,-26 262,-40 300,-30C336,-22 356,-6 366,10Z', 'sand1').fill('M300,-30C336,-22 356,-6 366,10H300C312,-6 312,-20 300,-30Z', 'sand2', 0)
def t3(a):
    leaf(a, (-250, UPY(-250, R1)), (-290, -420), (-340, -330), 26, 'palm'); leaf(a, (-250, UPY(-250, R1)), (-230, -430), (-170, -470), 24, 'palm2'); leaf(a, (-250, UPY(-250, R1)), (-280, -460), (-300, -450), 22, 'palm3')
    for x in (150, 200, 250, 290): [a.fill(taper(curve((x, UPY(x, R1) + 4), (x + g * .3, UPY(x, R1) - 20), (x + g, UPY(x, R1) - 34), (x + g * 1.5, UPY(x, R1) - 30)), np.linspace(6, 1, 24)), 'dry' if g % 2 else 'dry1', .5) for g in (-17, -6, 7, 18)]
    a.fill('M-366,10C-340,-20 -290,-34 -250,-26C-220,-20 -204,-4 -190,10Z', 'sand1')
def t4(a):
    [a.fill(limb(((x, UPY(x, R0) - 8), (x + b, UPY(x, R0) + L * .3), (x - b, UPY(x, R0) + L * .7), (x, UPY(x, R0) + L)), 10, 3), 'roo2', .7) for x, L, b in ((-160, 80, 12), (-110, 66, -10))]; [a.fill(taper(curve((x, UPY(x, R0) - 8), (x + 10, UPY(x, R0) + L * .3), (x - 14, UPY(x, R0) + L * .6), (x + 4, UPY(x, R0) + L)), np.interp(np.linspace(0, 1, 24), [0, .3, 1], [15, 13, 2])), c, .7) for x, L, c in ((70, 80, 'weed'), (100, 116, 'weed2'), (130, 70, 'weed3'), (160, 96, 'weed'))]
    [a.poly([(q * math.cos(t) + x, q * math.sin(t) + y) for t, q in zip(np.linspace(.3, 6.583, 11)[:-1], (26, 11) * 5)], c, .8) for x, y, c in ((262, -40, 'orange'), (300, -250, 'coral'))]; [a.ell(x, UPY(x, R1) - 4, 24, 13, ('coral', 'anem2', 'coral')[i], .8) for i, x in enumerate((170, 214, 256))]
def t5(a):
    [a.fill(taper(curve((x, UPY(x, R0) - 8), (x + 12, UPY(x, R0) + L * .3), (x - 12, UPY(x, R0) + L * .6), (x, UPY(x, R0) + L)), np.interp(np.linspace(0, 1, 24), [0, .3, 1], [14, 12, 2])), c, .7) for x, L, c in ((-160, 90, 'weed'), (-126, 60, 'weed2'), (-90, 84, 'weed'))]
    [a.fill(f'M{x-7},{UPY(x,R0)-6:.0f}L{x},{UPY(x,R0)+L:.0f}L{x+7},{UPY(x,R0)-6:.0f}Z', 'glow_seam', .6) for x, L in ((70, 60), (96, 36), (124, 74), (154, 44))]; [a.ell(x, UPY(x, R1) - 4, 22, 12, 'coral' if x % 4 else 'pinkf', .8) for x in (-290, -240, -186)]
gate(1, 'cedar', 'ice', '氷', 'cream', 'noren', t1); gate(2, 'basalt', 'rose2', '薔', 'cream', 'red', t2); gate(3, 'rose', 'red', '土', 'dry1', 'red_e2', t3); gate(4, 'red', 'sea2', '海', 'pearl1', 'glaze', t4); gate(5, 'sea', 'seam', '継', 'dark', 'glow_seam', t5)

# ---- small mixtures
def tint(a, m): b = Art(); b.items = [(k, d, m.get(c, c), w, t) for k, d, c, w, t in a.items]; return b
def fern_(m): 
    a = Art()
    for i, s in enumerate((-1, 1, -.55, .55, 0)):
        c = curve((s * 4, 4), (s * 16, -44), (s * 44, -66), (s * 66, -44)) if s else curve((0, 4), (-4, -30), (4, -60), (10, -78)); d = np.gradient(c, axis=0); N = np.stack([-d[:, 1], d[:, 0]], 1) / np.hypot(*d.T)[:, None]; w = 14 * np.sin(np.linspace(.4, 3.05, 24)); z = np.where(np.arange(24) % 2, 1, .4); a.fill(path(np.concatenate([c + N * (w * z)[:, None], (c - N * (w * z)[:, None])[::-1]])) + 'Z', m[i % 2], .6)
    return a
sw = lambda p: dict(motion=[bend(.04, p, 1.5)], gust=True)
def mix(n, spot, a, **k): part(f'mix_{n}_{spot}', a, **k); place(S, f'mix_{n}_{spot}', n * 6 - 2.5 + dict(floor=-.8, ceiling=0, wall=.9)[spot], dict(floor=5, ceiling=2.6, wall=4)[spot])
a = fern_(('ice1', 'leaf')); [a.ell(x, y, 3, 3, 'white', .4) for x, y in ((-60, -46), (62, -46), (10, -80), (-34, -56), (36, -56))]; mix(1, 'floor', a.fill('M-40,6C-30,-8 -10,-12 4,-8C20,-12 34,-4 42,6Z', 'foam', .8), **sw(3.8))
a = Art(); [a.fill(limb(((x, -8), (x + b, L * .3), (x - b, L * .6), (x, L * .72)), 9, 5), 'root', .7).fill(f'M{x-6},{L*.55}C{x-8},{L*.75} {x-2},{L*.9} {x},{L}C{x+3},{L*.9} {x+8},{L*.75} {x+6},{L*.55}Z', 'ice1', .7) for x, L, b in ((-26, 74, 8), (0, 112, -10), (24, 84, 7))]; mix(1, 'ceiling', a, **sw(4.4))
a = Art(); [a.fill(f'M-4,{y}C{w*.4},{y-h} {w},{y-h*.9} {w},{y}C{w*.7},{y+h*.35} {w*.3},{y+h*.3} -4,{y+h*.2}Z', 'cu2').fill(f'M-4,{y-2}C{w*.4},{y-h} {w},{y-h*.9} {w},{y-4}C{w*.7},{y-h*.3} {w*.4},{y-h*.1} -4,{y-h*.3}Z', 'foam', .6) for y, w, h in ((26, 32, 18), (-2, 50, 24), (-30, 34, 18))]; mix(1, 'wall', a)
a = Art().fill('M-56,6C-40,-14 -16,-22 6,-20C30,-20 46,-6 58,6Z', 'sand1'); [a.poly([(x - w, y), (x - w * .8 + g, y - h * .7), (x + g * 1.4, y - h), (x + w + g * .4, y)], c).poly([(x - w, y), (x - w * .8 + g, y - h * .7), (x + g * 1.4, y - h), (x + g * .3, y)], d, 0) for x, y, w, h, g, c, d in ((-24, -8, 10, 50, -8, 'ice3', 'ice1'), (22, -10, 11, 40, 8, 'basalt3', 'basalt1'), (0, -14, 11, 66, 1, 'ice3', 'ice1'))]; mix(2, 'floor', a.line('M-34,0q14,-8 28,0t28,0', .5))
a = Art(); [a.fill(f'M{x-w},-8C{x-w},{L*.4} {x-3},{L*.7} {x},{L}C{x+3},{L*.7} {x+w},{L*.4} {x+w},-8Z', c).fill(f'M{x-w*.8},-6C{x-w*.8},{L*.3} {x-3},{L*.6} {x-1},{L*.88}C{x-2},{L*.4} {x-1},{L*.2} {x},-6Z', d, 0) for x, w, L, c, d in ((-28, 13, 60, 'basalt3', 'basalt1'), (28, 13, 66, 'rose2', 'rose1'), (0, 15, 100, 'basalt3', 'basalt1'))]; mix(2, 'ceiling', a)
a = Art().fill(path(blob(4, 34, 36, .16) + [26, 0]) + 'Z', 'basalt2').ell(26, 0, 21, 21, 'dark', .8); [a.fill(taper([(26 + 5 * math.cos(t), 5 * math.sin(t)), (26 + 19 * math.cos(t), 19 * math.sin(t))], [5, 8]), c, .4) for t, c in zip(np.linspace(0, 6.283, 9)[:-1], ('rose1', 'rose2', 'ice1', 'rose1') * 2)]; mix(2, 'wall', a.ell(26, 0, 5, 5, 'glow_lava', .4))
a = Art(); [a.fill(limb(((x * .2, 4), (x * .4, -h * .6), (x * .9, -h * .8), (x * 1.3, -h * .8)), 5, 1), c, .5) for x, h, c in ((-40, 46, 'dry'), (40, 44, 'dry1'), (-20, 62, 'dry1'), (22, 64, 'dry'), (4, 72, 'dry'))]; [flower(a, x, y, 9, 'pinkf', 6) for x, y in ((-26, -52), (6, -74), (30, -54))]; mix(3, 'floor', a.fill('M-44,6C-30,-10 0,-14 20,-8C34,-6 42,0 46,6Z', 'red_e', .8), **sw(3.1))
a = Art(); [a.fill(limb(((x, -8), (x + b, L * .3), (x - b, L * .7), (x, L)), 7, 2), 'roo', .6) for x, L, b in ((-22, 60, 8), (20, 72, -8))]; a.stroke('M0,-8V60', 'dry1', 3).fill('M-13,60H13L9,92H-9Z', 'glow_glass', .7).fill('M-16,54H16L12,62H-12ZM-12,90H12V97H-12Z', 'brass', .7); mix(3, 'ceiling', a, **sw(4.1))
a = Art().fill('M-4,-34H36V34H-4Z', 'red_e'); star(a, 16, 0, 0); mix(3, 'wall', a.fill('M22,-34H36V-16Z', 'red_e2', .7).fill('M-4,34V14L14,34Z', 'red_e2', .7))
a = Art(); [a.fill(taper([(x + 7 * math.sin(t * 6 + x), 4 - h * t) for t in np.linspace(0, 1, 24)], 13 * np.sin(np.linspace(.5, 3.05, 24)) ** .6), c, .7) for x, h, c in ((-26, 66, 'weed3'), (0, 96, 'weed'), (24, 74, 'weed3'))]; shell_(a, -40, -2, 0); shell_(a, 40, -4, 1); mix(4, 'floor', a.fill('M-34,6C-20,-10 14,-12 34,6Z', 'red_e', .8), motion=[bend(.08, 3.3, 1.4, .3)], gust=True)
a = Art(); [a.fill(limb(((x, -8), (x + b, L * .3), (x - b, L * .7), (x, L)), 8, 3), 'roo2', .6) for x, L, b in ((-24, 70, 8), (24, 60, -8))]; a.fill(taper([(5 * math.sin(t * 8), -8 + 108 * t) for t in np.linspace(0, 1, 26)], 13 * np.interp(np.linspace(0, 1, 26), [0, .3, 1], [1, .9, .2])), 'weed2', .6); [a.ell(x, y, 6, 6, 'pearl1', .5) for x, y in ((-24, 74), (24, 64), (3, 104))]; mix(4, 'ceiling', a, **sw(3.7))
a = Art(); [a.fill(path(blob(i + 2, q, q * .8, .18) + [x, y]) + 'Z', c, .8) for i, (x, y, q, c) in enumerate(((12, -20, 20, 'coral'), (16, 16, 22, 'red_e1'), (40, 0, 15, 'anem2')))]; [a.ell(x, y, 3, 3, 'pearl1', .3) for x, y in ((6, -24), (18, -16), (10, 14), (24, 20), (40, 0))]; mix(4, 'wall', a)
def twig(a, x, y, g, L, c, n=0):
    e = (x + L * math.cos(g), y + L * math.sin(g)); a.fill(taper([(x, y), ((x + e[0]) / 2 + 3, (y + e[1]) / 2), e], [9 - 2 * n, 7 - 2 * n, 5 - 1.4 * n]), c, .6); n < 2 and [twig(a, *e, g + s, L * .74, c, n + 1) for s in (-.55, .5)]; n == 2 and a.ell(*e, 4, 4, c, .5); return a
mix(5, 'floor', twig(twig(Art(), -6, 4, -1.9, 34, 'coral'), 10, 4, -1.2, 32, 'glow_seam')); a = twig(twig(Art(), -6, -6, 1.9, 34, 'glow_seam'), 10, -6, 1.2, 34, 'coral2'); mix(5, 'ceiling', a)
a = Art().fill('M-4,-30C24,-40 48,-16 44,6C40,30 10,36 -4,28Z', 'pearl1').line('M-4,0C14,-20 34,-10 32,4C30,16 12,16 12,4', .8).fill(taper([(-4, -14), (14, -18), (22, 2), (42, 8)], [4, 6, 6, 3]), 'glow_seam', .5).fill(taper([(22, 2), (14, 18), (18, 32)], [6, 5, 2]), 'glow_seam', .5); mix(5, 'wall', a)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
