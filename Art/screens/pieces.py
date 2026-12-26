"""Panels, buttons, touch controls and icons for the screens. Usage: pieces.py OUTDIR

Everything is saved at 3 pixels a point. pieces.json gives each picture's size in points and, for the ones that stretch, how much of
each edge must keep its shape. Pictures in Glyphs are one ink on clear, to be tinted by the app.
"""
import json
from concurrent.futures import ProcessPoolExecutor
from ink import *
from PIL import ImageDraw
from draw import crystals, nuggets
P = 3; META = {}; JOBS = []
def pathof(pts): return 'M' + 'L'.join(f'{x:.2f},{y:.2f}' for x, y in pts) + 'Z'
def carved(x0, y0, x1, y1, rad, seed, rough=.6, step=5):
    """A rounded box cut by hand: the edge wavers a little."""
    r = random.Random(seed); pts = []
    for cx, cy, a in ((x1 - rad, y0 + rad, -90), (x1 - rad, y1 - rad, 0), (x0 + rad, y1 - rad, 90), (x0 + rad, y0 + rad, 180)): pts += [(cx + rad * math.cos(math.radians(a + d)), cy + rad * math.sin(math.radians(a + d))) for d in range(0, 91, 15)]
    out = []
    for p, q in zip(pts, pts[1:] + pts[:1]):
        L = math.dist(p, q); n = max(1, int(L / step)); out += [(p[0] + (q[0] - p[0]) * i / n, p[1] + (q[1] - p[1]) * i / n) for i in range(n)]
    return [(x + r.uniform(-1, 1) * rough * .5, y + r.uniform(-1, 1) * rough * .5) for x, y in out]
PALS = dict(PAL, paper='#efe0b8', paper2='#dcc794', ink='#14284a', ink2='#1f3d68', ink3='#2f5a86', seal='#b8492f', seal2='#8a3428', off='#cdbb8e', line='#cbb27c', gold='#d8a640', gold1='#f6e4a4', gold2='#a8742c')
def art(name, a, w, h, weight=1.5, slice=None, glyph=False, wear=0, folder='.'):
    """Notes a drawing made in points, with 0,0 at its top left corner."""
    META[f'{folder}/{name}'.replace('./', '')] = dict(size=[w, h], **(dict(slice=slice) if slice else {})); JOBS.append((name, a, w, h, weight, glyph, wear, folder))
def job(k):
    name, a, w, h, weight, glyph, wear, folder, out = k; s = Sheet(w * P, h * P, 140); b = Art().add(a, 0, 0, P); path = Path(out) / folder / f'{name}.png'
    if glyph: m = raster(b, (s.w, s.h), {k: '#fff' for k in PALS}); return save(path, np.ones((s.h, s.w, 3), f), m[..., 3] * m[..., 0])
    c, al, _ = s.draw(b, weight * P, PALS, 2, 1); c = c / np.maximum(al, 1e-4)[..., None]
    if wear: n = smooth(s.noise(5 + len(name), 1.2) + .8 * s.noise(7, 9), 1.5, 2.4) * wear; c = mix(c, c * .75 + PAPER * .25, n)
    save(path, c, al)

# ---- panels and buttons
def button(fill, edge, seed, w=64, h=50, lip=None):
    a = Art().poly(carved(2, 3.5, w - 2, h - 1, 9, seed + 40), 'ink', 0).poly(carved(2, 1.5, w - 2, h - 4, 9, seed), fill, 1.)
    return a.fill(pathof(carved(5, 4.5, w - 5, h - 7, 6.5, seed + 1, .4)) + pathof(carved(5.9, 5.4, w - 5.9, h - 7.9, 5.8, seed + 2, .4)[::-1]), edge, 0)
for n, c, e, i in (('button_red', 'seal', 'cream2', 1), ('button_blue', 'ink3', 'cream2', 2), ('button_paper', 'paper', 'line', 3), ('button_gold', 'gold', 'gold1', 4), ('button_off', 'off', 'line', 5)): art(n, button(c, e, i), 64, 50, 1.4, [14, 14, 16, 14], wear=.6)
def frame(w, h, seed, pad=5):
    a = Art().fill(pathof(carved(3, 3, w - 3, h - 3, 12, seed, 1.1)) + pathof(carved(5.2, 5.2, w - 5.2, h - 5.2, 10.5, seed + 1, .7)[::-1]), 'ink', 0)
    return a.fill(pathof(carved(8, 8, w - 8, h - 8, 8, seed + 2, .4)) + pathof(carved(8.9, 8.9, w - 8.9, h - 8.9, 7.4, seed + 3, .4)[::-1]), 'ink', 0)
art('panel_frame', frame(96, 96, 21), 96, 96, 1, [28, 28, 28, 28])
def goldframe(w, h, seed):
    """The frame of something finished: its border is broken and joined with gold."""
    a = frame(w, h, seed); r = random.Random(seed)
    for p in ([(3, 20), (12, 17), (17, 9), (24, 3)], [(w - 3, h - 22), (w - 12, h - 20), (w - 15, h - 11), (w - 25, h - 3)]): a.fill(taper(p, [3.4, 2.6, 3, 2.2]), 'gold', .5); a.fill(taper([p[1], (p[1][0] + (6 if p[0][0] < 9 else -6), p[1][1] + (5 if p[0][0] < 9 else -6))], [2, .4]), 'gold', .4)
    return a
art('panel_frame_gold', goldframe(96, 96, 31), 96, 96, 1, [28, 28, 28, 28])
art('row_frame', Art().fill(pathof(carved(1.5, 1.5, 62.5, 62.5, 9, 51, .8)) + pathof(carved(2.9, 2.9, 61.1, 61.1, 8, 52, .6)[::-1]), 'ink', 0), 64, 64, 1, [14, 14, 14, 14])
art('plaque', Art().poly(carved(1.5, 1.5, 62.5, 42.5, 10, 61, .7), 'ink', 0).fill(pathof(carved(4, 4, 60, 40, 7.5, 62, .4)) + pathof(carved(4.8, 4.8, 59.2, 39.2, 7, 63, .4)[::-1]), 'cream2', 0), 64, 44, 1, [14, 14, 14, 14])
art('slot', Art().poly(carved(2, 2, 62, 62, 9, 71, .7), 'paper2', 1).fill(pathof(carved(5, 5, 59, 59, 6.5, 72, .4)) + pathof(carved(5.8, 5.8, 58.2, 58.2, 6, 73, .4)[::-1]), 'ink', 0), 64, 64, 1.5, [14, 14, 14, 14])
def noren(i):
    a = Art().poly([(2, 0), (78, 0), (78.6, 40), (77, 59), (58, 61.5), (40, 60), (20, 62), (2.6, 59.5), (1.4, 30)], 'ink3', 1.); a.fill('M66,1C69,20 66,42 71,60L77,59L78.6,40L78,1Z', 'ink2', 0).fill('M22,1C20,20 24,40 21,61L25,61.4C28,42 24,20 26,1Z', 'ink2', 0).fill('M46,1C48,20 45,40 48,60L51,60.4C49,42 52,20 49,1Z', 'ink2', 0)
    return a.stroke('M4,53C20,55.5 40,53.5 58,55.2C66,55 72,54 76,53', 'cream2', 1.1)
art('noren', noren(0), 80, 64, 1.4, [4, 8, 14, 8], wear=.7)
def shelf_board(w, h):
    """The front of a wooden shelf on two brackets. The middle has only grain that runs along it, so it can be stretched."""
    a = Art()
    for x, g in ((13, 1), (w - 13, -1)): a.fill(f'M{x-3.2},8H{x+3.2}V{h-1.4}H{x-3.2}Z', 'pine_w2', .8).fill(f'M{x+3.2*g},9L{x+11*g},9Q{x+4.4*g},{h*.55:.1f} {x+3.2*g},{h-4}Z', 'pine_w2', .7)
    a.poly(carved(1.5, 1.6, w - 1.5, 11.4, 1.6, 83, .35), 'pine_w', 1).fill(f'M3,2.6H{w-3}V4.6H3Z', 'pine_w1', 0).fill(f'M3,9H{w-3}V10.6H3Z', 'pine_w2', 0)
    return a.line(f'M4,6.4H{w-4}M22,7.8H{w-22}', .32).ell(13, 6.3, 1.3, 1.3, 'wood2', .5).ell(w - 13, 6.3, 1.3, 1.3, 'wood2', .5)
art('shelf_board', shelf_board(120, 22), 120, 22, 1.3, [4, 26, 4, 26])
art('noren_rod', Art().poly(carved(1, 3, 79, 11, 3.6, 81, .4), 'wood', 1).stroke('M8,5.6H70', 'pine_w1', 1.2).ell(5, 7, 4.4, 6, 'wood2', .8).ell(75, 7, 4.4, 6, 'wood2', .8), 80, 14, 1.3, [2, 14, 2, 14])
tab = 'M4,48V14C4,6 10,2 18,2H46C54,2 60,6 60,14V48Z'; art('tab_on', Art().fill(tab, 'paper', 1), 64, 48, 1.7, [20, 22, 6, 22]); art('tab_off', Art().fill(tab.replace('4,48V14', '4,48V18').replace('4,6 10,2 18,2H46C54,2 60,6 60,14', '4,10 10,6 18,6H46C54,6 60,10 60,18'), 'ink3', 1).stroke('M10,42V19C10,14 14,11 19,11H45C50,11 54,14 54,19V42', 'cream2', .9), 64, 48, 1.4, [20, 22, 6, 22])
# ---- touch controls. Each has a held version, printed in the other ink.
def disc(R, fill, ring, seed, n=90, rough=.7):
    r = random.Random(seed); q = lambda k, z: [(R + (k + r.uniform(-1, 1) * z) * math.cos(t), R + (k + r.uniform(-1, 1) * z) * math.sin(t)) for t in np.linspace(0, 6.2832, n, endpoint=False)]
    return Art().poly(q(R - 2.2, rough * .5), fill, 1.).fill(pathof(q(R - 6, .2)) + pathof(q(R - 7.2, .2)[::-1]), ring, 0)
def up(cx, cy, s, c): return Art().fill(f'M{cx},{cy-15*s}C{cx+6*s},{cy-7*s} {cx+13*s},{cy-2*s} {cx+19*s},{cy+1*s}C{cx+14*s},{cy+4*s} {cx+9*s},{cy+3*s} {cx+6*s},{cy+1*s}C{cx+6*s},{cy+7*s} {cx+8*s},{cy+13*s} {cx+11*s},{cy+17*s}C{cx+4*s},{cy+14*s} {cx-4*s},{cy+14*s} {cx-11*s},{cy+17*s}C{cx-8*s},{cy+13*s} {cx-6*s},{cy+7*s} {cx-6*s},{cy+1*s}C{cx-9*s},{cy+3*s} {cx-14*s},{cy+4*s} {cx-19*s},{cy+1*s}C{cx-13*s},{cy-2*s} {cx-6*s},{cy-7*s} {cx},{cy-15*s}Z', c, 0)
def ring(cx, cy, rx, ry, w): return pathof([(cx + rx * math.cos(t), cy + ry * math.sin(t)) for t in np.linspace(0, 6.283, 48)]) + pathof([(cx + (rx - w) * math.cos(t), cy + (ry - w) * math.sin(t)) for t in np.linspace(6.283, 0, 48)])
def hook(c):
    """A claw that opens upward over a coil of line. An arched head on a stick would look like a pickaxe. Its middle is at 0,0."""
    a = Art().fill(taper([(0, 6), (0, -8)], [3.4, 3.8]), c, 0).fill('M-4.2,-8.6H4.2L0,-19.4Z', c, 0)
    for k in (-1, 1): a.fill(f'M0,1.6C{8*k},1.4 {12.4*k},-3.4 {12.6*k},-9.4L{9*k},-7.4L{12.8*k},-18L{19.4*k},-9L{16*k},-9.6C{15.8*k},-1 {10*k},6.2 0,6.4Z', c, 0)
    for y in (9.2, 13.8, 18.4): a.fill(ring(0, y, 11.6, 3.9, 2.3), c, 0)
    return a.stroke('M11,18.4C14.4,19.4 16.6,18.4 18.4,15.8', c, 2.3)
def strike(c):
    """The pickaxe at the end of a swing, with the sweep of it behind: the sign for swinging it. Its middle is at 0,0."""
    return Art().fill(taper([(-11, 11), (5.6, -5.6)], [3.6, 3]), c, 0).fill('M-3.4,-9.6C5,-11.4 11.4,-5 9.6,3.4C8.6,-1.4 6.6,-4 5,-5C4,-6.6 1.4,-8.6 -3.4,-9.6Z', c, 0).stroke('M-12.6,-2.4C-12,-8.6 -8.6,-12 -2.4,-12.6M12.6,8.4C12,10.4 10.6,12 8.4,12.6', c, 1.8)
for held in (0, 1):
    f_, r_, g_ = (('ink', 'cream2', 'cream'), ('cream', 'ink', 'ink'))[held]; n = '_held' * held
    art('jump' + n, disc(44, f_, r_, 1).add(up(44, 42, 1.12, g_)), 88, 88, 1.6); art('swing' + n, disc(32, f_, r_, 3).add(strike(g_), 32, 32, 1.18), 64, 64, 1.5); art('grapple' + n, disc(32, f_, r_, 2).add(hook(g_), 32, 32, .98), 64, 64, 1.5)
sb = Art().fill(pathof([(60 + 57 * math.cos(t), 60 + 57 * math.sin(t)) for t in np.linspace(0, 6.283, 120)]), 'ink', 0); base = Art()
base.fill(pathof([(60 + 58 * math.cos(t), 60 + 58 * math.sin(t)) for t in np.linspace(0, 6.283, 120)]) + pathof([(60 + 55.5 * math.cos(t), 60 + 55.5 * math.sin(t)) for t in np.linspace(6.283, 0, 120)]), 'cream', .6)
for k in range(4):
    a_ = k * 90; base.add(Art().fill('M0,-50C3,-45 7,-42 12,-40C5,-39 -5,-39 -12,-40C-7,-42 -3,-45 0,-50Z', 'cream', .6), 60, 60, 1, False, a_)
art('stick_base', base, 120, 120, 1.); art('stick_knob', disc(28, 'cream', 'ink', 6).ell(28, 28, 7, 7, 'ink', 0).ell(28, 28, 4.4, 4.4, 'cream', 0), 56, 56, 1.6)
art('round_paper', disc(22, 'paper', 'line', 7, 60, .5), 44, 44, 1.5); art('round_red', disc(22, 'seal', 'cream2', 8, 60, .5), 44, 44, 1.5); art('round_ink', disc(22, 'ink', 'cream2', 9, 60, .5), 44, 44, 1.2)
# ---- the buttons of a game controller and the keys of a keyboard. The app puts a sign or letters on them, a little above the middle.
def cap(outer, inner, line):
    """A button of paper seen from a little above: its side shows below."""
    return Art().poly(outer, 'ink', 0).poly(inner, 'paper', 0).fill(pathof(line(0)) + pathof(line(.8)[::-1]), 'line', 0)
def circle(cx, cy, r, seed, z=.2): q = random.Random(seed); return [(cx + (r + q.uniform(-z, z)) * math.cos(t), cy + (r + q.uniform(-z, z)) * math.sin(t)) for t in np.linspace(0, 6.2832, 60, endpoint=False)]
art('pad_round', cap(circle(21, 19.6, 18.6, 101) + [(39.6, 19.6), (39.6, 22.4)] + circle(21, 22.4, 18.6, 102)[:31] + [(2.4, 19.6)], circle(21, 19.6, 16.4, 103), lambda k: circle(21, 19.6, 14 - k, 104, .15)), 42, 42, 1.2)
art('pad_key', cap(carved(1.5, 2, 40.5, 41, 8, 105, .7), carved(3.8, 4.2, 38.2, 35.6, 6, 106, .5), lambda k: carved(6 + k, 6.4 + k, 36 - k, 33.4 - k, 4.4 - k * .5, 107, .25)), 42, 42, 1.2, [13, 13, 15, 13])
def shoulder(x0, y0, x1, y1, R, r_, seed, z):
    """High round corners above and tight ones below, like the button at the edge of a controller."""
    q = random.Random(seed); arc = lambda cx, cy, r, a: [(cx + r * math.cos(math.radians(a + d)), cy + r * math.sin(math.radians(a + d))) for d in range(0, 91, 10)]
    return [(x + q.uniform(-z, z), y + q.uniform(-z, z)) for x, y in arc(x1 - R, y0 + R, R, -90) + arc(x1 - r_, y1 - r_, r_, 0) + arc(x0 + r_, y1 - r_, r_, 90) + arc(x0 + R, y0 + R, R, 180)]
art('pad_shoulder', cap(shoulder(1.5, 5, 40.5, 38.6, 15, 5, 108, .3), shoulder(3.8, 7.2, 38.2, 33.6, 13, 3.6, 109, .25), lambda k: shoulder(6 + k, 9.4 + k, 36 - k, 31.4 - k, 11 - k, 2.4, 110, .12)), 42, 42, 1.2, [18, 17, 11, 17])
# ---- the ring around what a controller has chosen: a seam of gold, thicker at two corners, where it runs on a little
def hoop(edge, n_out, n_in, col, a): return a.fill(pathof(edge(n_out)) + pathof(edge(n_in)[::-1]), col, 0)
def focus_box(k, seed=120):
    """The ring's edge, k points from the picture's edge."""
    return carved(k, k, 72 - k, 72 - k, 17.4 - k, seed + int(k * 10), .5, 4)
fr = hoop(focus_box, .8, 7.4, 'ink', Art()); hoop(focus_box, 2.4, 6, 'gold', fr); hoop(focus_box, 2.5, 3.5, 'gold1', fr)
for t in (0, 180):
    c = Art()
    for w, col in ((2.2, 'ink'), (0, 'gold')): c.fill(taper([(-32, -14), (-31.6, -24), (-28.6, -28.6), (-24, -31.6), (-14, -32)], [3 + w, 5 + w, 7.4 + w, 5 + w, 3 + w]), col, 0)
    fr.add(c.stroke('M-31.4,-22C-30.6,-28 -28,-30.6 -22,-31.4', 'gold1', 1.1), 36, 36, 1, False, t)
art('focus_ring', fr, 72, 72, 1, [26, 26, 26, 26])
fo = Art(); hoop(lambda k: circle(30, 30, 30 - k, 130 + int(k * 10)), .8, 7.4, 'ink', fo); hoop(lambda k: circle(30, 30, 30 - k, 130 + int(k * 10)), 2.4, 6, 'gold', fo); hoop(lambda k: circle(30, 30, 30 - k, 130 + int(k * 10), .15), 2.5, 3.5, 'gold1', fo)
art('focus_round', fo, 60, 60, 1)
# ---- one-ink signs, 28 points
g = {}
g['pause'] = Art().fill('M6,4.5L12,4L11.6,24L6.4,23.6ZM16.4,4.2L22,4.6L21.7,23.5L16,24Z', 'ink', 0); g['close'] = Art().fill('M5,7.6L8,5L14.1,11.4L20.4,4.8L23.2,7.7L16.8,14.1L23,20.6L20.2,23.4L13.8,16.8L7.6,23.2L4.8,20.3L11.2,14Z', 'ink', 0)
g['play'] = Art().fill('M7,3.6C13,7 19,10.4 24,14.2C18.6,17.6 12.6,21.4 7.4,24.6C6.6,17 6.4,10 7,3.6Z', 'ink', 0); g['back'] = Art().fill('M16.5,4L20,7.6L13,14L20.2,20.4L16.8,24L6,14Z', 'ink', 0)
g['house'] = Art().fill('M1.5,13C7,10.5 11,7 14,2.5C17,7 21,10.5 26.5,13L25,15.6L23.4,15V24.6H16.6V17.4H11.4V24.6H4.6V15L3,15.6Z', 'ink', 0); g['village'] = Art().fill('M1,8.4C9,6.8 19,6.8 27,8.4L26.4,3.6C18,5.4 10,5.4 1.6,3.6ZM4.4,12H23.6V14.8H4.4ZM6.6,9.2H9.8V25H6.6ZM18.2,9.2H21.4V25H18.2Z', 'ink', 0)
g['lift'] = Art().fill('M12.8,1.6H15.2V6.4H21V25H7V6.4H12.8ZM9.4,9V22.6H18.6V9Z', 'ink', 0); g['lift'].items[-1] = ('fill', 'M12.8,1.6H15.2V6.4H21V25H7V6.4H12.8ZM9.4,9V13.8H18.6V9ZM9.4,16V22.6H12.9V16ZM15.1,16V22.6H18.6V16Z', 'ink', 0, 'evenodd')
g['send'] = Art().fill('M5,12.6C5,8.6 23,8.6 23,12.6L24.4,24.4C18,26.6 10,26.6 3.6,24.4Z', 'ink', 0).fill('M14,.8L20.4,7H16.2V10.6H11.8V7H7.6Z', 'ink', 0)
g['map'] = Art().fill('M2.4,6L9.4,3.4V22L2.4,24.8ZM10.8,3.6L17.2,6.2V24.6L10.8,22ZM18.6,6.2L25.6,3.4V22L18.6,24.6Z', 'ink', 0)
def cog():
    p = [(14 + r_ * math.cos(math.radians(t)), 14 + r_ * math.sin(math.radians(t))) for k in range(8) for t, r_ in ((k * 45 - 15, 8.6), (k * 45 - 10, 12.4), (k * 45 + 10, 12.4), (k * 45 + 15, 8.6))]; h = [(14 + 4.1 * math.cos(t), 14 + 4.1 * math.sin(t)) for t in np.linspace(6.283, 0, 24)]; return Art().fill(pathof(p) + pathof(h), 'ink', 0)
g['settings'] = cog(); g['sound'] = Art().fill('M3,10.2H8L14.6,4.4V23.6L8,17.8H3Z', 'ink', 0).stroke('M18,10C19.8,12.4 19.8,15.6 18,18M21.4,7C25,11 25,17 21.4,21', 'ink', 2.4); g['music'] = Art().fill('M10,4.6L23.4,2.4V7.4L12.6,9.4V21H10Z', 'ink', 0).ell(8.4, 21.4, 4.6, 3.6, 'ink', 0).ell(19.4, 19.2, 4.4, 3.5, 'ink', 0).fill('M21,6H23.4V19H21Z', 'ink', 0)
g['touch'] = Art().stroke('M4,9C2.4,12 2.4,16 4,19M24,9C25.6,12 25.6,16 24,19', 'ink', 2.2).fill('M9,4H19C20,4 20.6,4.6 20.6,5.6V22.4C20.6,23.4 20,24 19,24H9C8,24 7.4,23.4 7.4,22.4V5.6C7.4,4.6 8,4 9,4Z', 'ink', 0); g['lock'] = Art().stroke('M9,13V9C9,2.6 19,2.6 19,9V13', 'ink', 2.8).fill('M5.6,12.4H22.4V24.6H5.6Z', 'ink', 0); g['tick'] = Art().fill('M3.6,14.4L7,11.4L11.4,16.4L21.8,4.6L25,7.4L11.8,23.4Z', 'ink', 0)
g['here'] = Art().fill('M14,26C9,18.6 5.4,14.6 5.4,10.2C5.4,-.6 22.6,-.6 22.6,10.2C22.6,14.6 19,18.6 14,26Z', 'ink', 0); g['paw'] = Art().ell(14, 18.6, 6.6, 5.4, 'ink', 0).ell(5.6, 12.4, 2.8, 3.7, 'ink', 0).ell(11, 7.4, 2.8, 3.9, 'ink', 0).ell(17.4, 7.4, 2.8, 3.9, 'ink', 0).ell(22.6, 12.4, 2.8, 3.7, 'ink', 0)
def pick(): return Art().fill(taper([(5, 25), (20.4, 7)], [3.6, 3]), 'ink', 0).fill('M7,5.6C14,1.4 23.6,3 26.6,16.4C22.6,10 17,6.6 7,5.6Z', 'ink', 0)
g['medal'] = Art().fill('M8.4,15.6L4.6,25.4L9,24.4L11.2,27.4L14,20.4L16.8,27.4L19,24.4L23.4,25.4L19.6,15.6Z', 'ink', 0).fill('M5.4,10a8.6,8.6 0 1,1 17.2,0a8.6,8.6 0 1,1 -17.2,0ZM8.4,10a5.6,5.6 0 1,0 11.2,0a5.6,5.6 0 1,0 -11.2,0Z', 'ink', 0).ell(14, 10, 2.9, 2.9, 'ink', 0)
g['shop'] = pick(); g['mend'] = Art().fill('M3,8.6H25C25,17.4 20.6,22.4 14,22.4C7.4,22.4 3,17.4 3,8.6ZM9.4,23.4H18.6V25.8H9.4Z', 'ink', 0); g['charm'] = Art().fill('M9,8.4L14,4.8L19,8.4H21.6V25.6H6.4V8.4Z', 'ink', 0).stroke('M14,5C10,3 12,.8 14,1.6C16,.8 18,3 14,5', 'ink', 1.6); g['stamp'] = Art().fill('M10.6,4.4C10.6,.6 17.4,.6 17.4,4.4C17.4,8 15.8,9.4 16.2,13.4H23V20H5V13.4H11.8C12.2,9.4 10.6,8 10.6,4.4ZM5.6,22.2H22.4V25H5.6Z', 'ink', 0)
# ---- the signs of the short prompts
g['heart'] = Art().fill('M14,25C6.4,19.4 2.6,15 2.6,9.9C2.6,6 5.4,3.4 8.6,3.4C11,3.4 13,4.8 14,7C15,4.8 17,3.4 19.4,3.4C22.6,3.4 25.4,6 25.4,9.9C25.4,15 21.6,19.4 14,25Z', 'ink', 0)
g['help'] = Art().fill(glyphs('?', ROOT / 'Assets/Screens/Fonts/ReggaeOne-Regular.ttf', 30, 5.6, 25)[0], 'ink', 0)
g['swing'] = Art().add(strike('ink'), 14, 14); g['jump'] = up(14, 13.4, .68, 'ink')
g['stick'] = Art().ell(14, 14, 6, 6, 'ink', 0); [g['stick'].add(Art().fill('M0,-13.4L4.6,-8.8H-4.6Z', 'ink', 0), 14, 14, 1, False, t) for t in (0, 90, 180, 270)]
g['dig'] = Art().fill('M14,17.6L6.6,9.8H11.4V1.8H16.6V9.8H21.4Z', 'ink', 0).fill('M1.6,14H6L9,18.4L7.6,21.4L14,24.8L20.4,21.4L19,18.4L22,14H26.4V27H1.6Z', 'ink', 0)
g['climb'] = Art().fill('M20,1H27V27H20.4L21.4,20L19.6,14L21.2,8Z', 'ink', 0).stroke('M6,25C11,24.6 14.4,23 16.6,19.6C11,18.6 8.6,16.4 8.2,12.6C11.4,12.6 13.6,11 14.2,8.4', 'ink', 2.6).fill('M14.8,2L18.4,9.4L10.2,8.6Z', 'ink', 0)
g['lamp'] = Art().stroke('M9.6,7C9.6,.6 18.4,.6 18.4,7', 'ink', 2).fill('M8,6.6H20V9H8Z', 'ink', 0).fill('M8,23.6H20V26.4H8Z', 'ink', 0).fill('M7.6,10.2H20.4C23,14 23,18.6 20.4,22.4H7.6C5,18.6 5,14 7.6,10.2ZM14,12C11.4,15 10.6,16.4 11.2,18.4C11.8,20.6 16.2,20.6 16.8,18.4C17.4,16.4 16.6,15 14,12Z', 'ink', 0)
g['coin'] = Art().fill(pathof([(14 + 12 * math.cos(t), 14 + 12 * math.sin(t)) for t in np.linspace(0, 6.283, 60)]) + 'M10.4,10.4V17.6H17.6V10.4Z', 'ink', 0)
g['whistle'] = Art().fill('M11,8.4H27V15.4H18.6A8.6,8.6 0 1,1 11,8.4ZM10.4,14.2A3,3 0 1,0 10.4,20.2A3,3 0 1,0 10.4,14.2Z', 'ink', 0).stroke('M4.6,7.4L1.6,4.4M9.4,5L8.2,1M2.4,11.4H-1', 'ink', 2)
g['cross'] = Art().fill('M5.4,8L8.2,5.2L14.1,11.4L20.2,5L23,7.9L16.8,14L22.8,20.2L19.9,23L13.9,16.9L7.8,23.1L5,20.1L11.2,14.1Z', 'ink', 0); g['ring'] = Art().fill(ring(14, 14, 10.4, 10.4, 3.5), 'ink', 0)
g['square'] = Art().fill('M4.6,4.8L23.3,4.5L23.5,23.4L4.4,23.2ZM8.2,8.2V19.8H19.9V8.1Z', 'ink', 0); g['triangle'] = Art().fill('M14,2.6L25.8,23.2H2.3ZM14,9.6L8.3,19.8H19.8Z', 'ink', 0)
g['bars'] = Art().fill('M4.4,5.6L23.4,5.2V8.6L4.6,8.9ZM4.6,12.4L23.6,12.2V15.7L4.4,15.6ZM4.4,19.2L23.4,19.4V22.7L4.7,22.9Z', 'ink', 0); g['arrow'] = Art().fill('M14,3L24.4,14.2L20.8,16.6L16.2,12.4V25H11.8V12.4L7.2,16.6L3.6,14.2Z', 'ink', 0)
g['dpad'] = Art().fill('M9.4,1.6H18.6V9.4H26.4V18.6H18.6V26.4H9.4V18.6H1.6V9.4H9.4ZM14,4.4L11.2,8H16.8ZM14,23.6L16.8,20H11.2ZM4.4,14L8,16.8V11.2ZM23.6,14L20,11.2V16.8Z', 'ink', 0)
g['thumbstick'] = Art().fill(ring(14, 14, 13, 13, 2), 'ink', 0).ell(14, 14, 6.4, 6.4, 'ink', 0); [g['thumbstick'].add(Art().fill('M0,-10.6L2.4,-8H-2.4Z', 'ink', 0), 14, 14, 1, False, t) for t in (0, 90, 180, 270)]
for k, a in g.items():
    if k in ('lift', 'lamp', 'coin', 'square', 'triangle', 'dpad'): a.items = [('fill', i[1], i[2], 0, '') for i in a.items]
    art(k, a, 28, 28, glyph=True, folder='Glyphs')
CUTS = dict(mend='M4.6,12.6L9.6,14.4L12.4,11.4L16.4,16.4L15,21.6', charm='M10,14.4H18M10,18.4H18', shop=None)
# ---- tools at each level: the metal and the trim get finer
METAL = [('8c8c80', 'b4b09c', '5c6468'), ('b86a44', 'e0a47a', '7c4236'), ('8d9aa0', 'c2cbc0', '55667c'), ('4f86a4', 'a4cfcc', '2a5c80'), ('8464ac', 'cbb4d8', '4c4684'), ('d8a640', 'f6e4a4', '98682e')]
for i, (m, hi, lo) in enumerate(METAL):
    for k, v in (('m', m), ('h', hi), ('l', lo)): PALS[f'{k}{i}'] = PAL[f'{k}{i}'] = '#' + v
def tool_pick(i):
    M, Hi, Lo = f'm{i}', f'h{i}', f'l{i}'; a = Art().fill(taper([(12, 53), (39, 18)], [6.6, 5.4]), 'wood', 1).stroke('M15,48L36,21', 'pine_w1', 1.4)
    a.fill(taper([(13.6, 51), (17.6, 45.8)], [8, 7.6]), 'seal2' if i < 5 else 'gold2', .8); a.fill('M9,13C22,2 48,4 56,34C49,25 43,21 38.6,21.6L33.6,17.4C29,13.6 21,11.6 9,13Z', M, 1.1); a.fill('M9,13C22,2 48,4 56,34C50,20 38,8.6 9,13Z', Hi, 0).fill('M33,10.4L43.4,18.8L38.4,24.6L28.4,16.4Z', Lo, .9)
    if i >= 3: a.fill('M36,13.4L39.6,16.4L37.6,19L34,16Z', 'gold1' if i < 5 else 'seal', .6)
    return a
def tool_lamp(i):
    M, Hi, Lo = f'm{i}', f'h{i}', f'l{i}'; a = Art().stroke('M20,18C20,2 44,2 44,18', 'dark', 2.6); a.fill('M19,20C13,30 13,42 18,50H46C51,42 51,30 45,20Z', 'glow_paper', 1).fill('M27,20C22,30 22,42 26,50H38C42,42 42,30 37,20Z', 'glow_core', 0).fill('M32,45C25,41 28,33 32,26C36,33 39,41 32,45Z', 'orange', .7)
    a.line('M15,30H49M14.6,40H49.4', .6).fill('M17,14H47V21H17Z', M, 1).fill('M17,14H47V16.4H17Z', Hi, 0).fill('M15,49H49V57H15Z', M, 1).fill('M15,49H49V51.4H15Z', Hi, 0); [a.stroke(f'M{x},21V49', Lo, 2.2) for x in ((17.6, 46.4) if i < 2 else (17.6, 32 - 9, 32 + 9, 46.4) if i < 4 else (17.6, 46.4))]
    if i >= 4: a.fill('M6,32L10,30.4L12,32L10,33.6ZM58,32L54,30.4L52,32L54,33.6Z', 'glow_hot', .5)
    return a
def tool_pack(i):
    M, Hi, Lo = f'm{i}', f'h{i}', f'l{i}'; w = 17 + 1.2 * i; a = Art().stroke(f'M26,12C26,4 38,4 38,12', 'cu3', 3); a.fill(f'M{32-w+1},18C{32-w+1},8 {32+w-1},8 {32+w-1},18L{32+w+3},54C{32+8},59 {32-8},59 {32-w-3},54Z', 'straw', 1).fill(f'M{32+w*.45},12C{32+w-1},13 {32+w-1},15 {32+w-1},18L{32+w+3},54L{32+w*.5},57C{32+w*.66},40 {32+w*.66},26 {32+w*.45},12Z', 'strawd', 0)
    a.line(f'M{32-w-.6},30C{32-6},33 {32+6},33 {32+w+.6},30M{32-w-1.8},42C{32-6},45 {32+6},45 {32+w+1.8},42M{32-w*.4},20L{32-w*.45},56M{32+w*.4},20L{32+w*.45},56', .6); a.fill(f'M{32-w-1},19C{32-w},7.4 {32+w},7.4 {32+w+1},19C{32+8},25.4 {32-8},25.4 {32-w-1},19Z', M, 1).fill(f'M{32-w-1},19C{32-w},7.4 {32+w},7.4 {32+w+1},19C{32+w*.6},10.6 {32-w*.6},10.6 {32-w-1},19Z', Hi, 0).ell(32, 22, 3.4, 3.4, 'gold' if i else Lo, .8)
    return a
def boot(x, y, i, spring=False):
    M, Hi, Lo = f'm{i}', f'h{i}', f'l{i}'; return Art().fill(f'M{x},{y}L{x+17},{y+1}C{x+17},{y+12} {x+17},{y+20} {x+20},{y+25}C{x+28},{y+27} {x+34},{y+30} {x+34},{y+38}H{x-1}C{x+1},{y+26} {x+1},{y+12} {x},{y}Z', 'boot', 1).fill(f'M{x-1},{y+34}H{x+34.4}V{y+40}H{x-1}Z', M, 1).fill(f'M{x-1},{y}H{x+18}V{y+6}H{x-.6}Z', M, .9).fill(f'M{x-1},{y}H{x+18}V{y+2}H{x-1}Z', Hi, 0).fill(f'M{x+22},{y+26}C{x+30},{y+28} {x+33.6},{y+31} {x+34},{y+34}H{x+24}C{x+25},{y+31} {x+24},{y+28} {x+22},{y+26}Z', M, .8).line(f'M{x+6},{y+13}L{x+16},{y+15}M{x+6},{y+19}L{x+17},{y+21}', .7)
def tool_boots(i): return Art().add(boot(25, 9, i), 0, 0, 1).add(boot(8, 16, i), 0, 0, 1)
for i in range(6):
    for n, fn in (('pickaxe', tool_pick), ('lamp', tool_lamp), ('pack', tool_pack), ('boots', tool_boots)): art(f'{n}_{i + 1}', fn(i), 64, 64, 1.7, folder='Tools')
sp = Art().add(boot(14, 4, 5)); sp.stroke('M18,47L44,49L18,52L44,54L18,57L44,59', 'dark', 4.2).stroke('M18,47L44,49L18,52L44,54L18,57L44,59', 'steel', 2.2); art('springBoots', sp, 64, 64, 1.7, folder='Tools')
def coil(cx, y, rx, ry, n, step, w):
    """Turns of straw rope lying on each other, seen a little from above."""
    a = Art()
    for i in range(n):
        q = y - i * step; a.fill(ring(cx, q, rx, ry, w), 'straw', 1.1)
        a.line(''.join(f'M{cx + (rx - .6) * math.cos(t):.1f},{q + (ry - .6) * math.sin(t):.1f}L{cx + (rx - w + .6) * math.cos(t + .16):.1f},{q + (ry - w + .6) * math.sin(t + .16):.1f}' for t in np.linspace(.2, 2.94, 11)), .6)
    return a
gr = Art().add(coil(32, 53, 21, 7.4, 3, 5.4, 4.2)).fill('M29.8,45V24H34.2V45Z', 'steel', 1).fill('M27,22H37L32,4Z', 'steel', 1.1)
for k in (-1, 1): gr.fill(f'M32,33C{32+12*k},33 {32+17*k},27 {32+17*k},19.6L{32+12*k},22L{32+18*k},6L{32+27*k},19L{32+22*k},19C{32+22*k},31 {32+15*k},40 32,40Z', 'steel', 1.1)
gr.ell(32, 37, 4.4, 4.4, 'gold', .9); art('grapple_line', gr, 64, 64, 1.7, folder='Tools')
ro = Art().add(coil(32, 48, 25, 9.6, 5, 6, 5.6)).stroke('M55,46C61,48 60,55 53,58', 'dark', 5.6).stroke('M55,46C61,48 60,55 53,58', 'straw', 3.6)
ro.fill('M23,20H41V44L32,50L23,44Z', 'seal', 1.1).fill('M32,24L39,31H36.6V40H27.4V31H25Z', 'cream', 0); art('rope', ro, 64, 64, 1.7, folder='Tools')
mi = Art().add(tool_lamp(5), -7, 4, .92).fill('M42,6C60,10 62,38 50,54C46,38 45,22 42,6Z', 'ice2', 1.1).fill('M45,13C54,20 55,36 50,46C48,34 47,24 45,13Z', 'ice1', 0); art('mirrorLamp', mi, 64, 64, 1.7, folder='Tools')
di = Art().fill('M14,34C14,8 50,8 50,34V46H14Z', 'brass', 1.1).fill('M20,30C20,16 32,13 38,14C30,18 26,26 26,40H20Z', 'brass1', 0).fill('M42,18C50,24 50,36 50,46H42C46,36 46,26 42,18Z', 'brass2', 0).fill('M9,44H55V54H9Z', 'brass2', 1).ell(32, 32, 10.6, 10.6, 'brass2', 1).ell(32, 32, 7.6, 7.6, 'glow_teal', .8).fill('M27,30C28,26 31,25 34,25.6C31,27 29,29 28.6,32Z', 'white', 0).stroke('M32,12V4M26,4H38', 'dark', 2.6); [di.ell(x, 49, 1.8, 1.8, 'brass1', .6) for x in (14, 23, 32, 41, 50)]; art('divingBell', di, 64, 64, 1.7, folder='Tools')
# ---- small ornaments
# ---- what is bought or found later on: the umbrella, crackers, the festival rocket and the treasures, as they lie in the mountain
from extras import BARE, umbrella  # noqa: E402
art('umbrella', umbrella(Art(), 31, 21, .47), 64, 64, 1.4, folder='Tools')
art('cracker', Art().add(BARE['cracker'], 32, 53, .66), 64, 64, 1.4, folder='Tools')
def firework():
    a = Art().stroke('M37.4,18V61', 'dark', 4.6).stroke('M37.4,18V60', 'pine_w', 2.4).fill('M20,20H36V48H20Z', 'red').fill('M31,20H36V48H31Z', 'red2', 0)
    a.fill('M17.4,20.6C22,15 26,9.4 28,3C30,9.4 34,15 38.6,20.6Z', 'gold').fill('M28,3C30,9.4 34,15 38.6,20.6H32C31.6,14 30,8 28,3Z', 'gold2', 0)
    return a.fill('M19,25H37V30H19ZM19,40H37V45H19Z', 'cream', .8).fill('M22,48.6H34C34,53 30,56 28,61.6C26,56 22,53 22,48.6Z', 'glow_lava', .7).fill('M25,48.8H31C31,51.6 29,53.4 28,56C27,53.4 25,51.6 25,48.8Z', 'glow_core', 0)
art('rocket', firework(), 64, 64, 1.4, folder='Tools')
for n, a in BARE.items():
    if n == 'cracker': continue
    whole = Art().add(a, 32, 57, dict(hotSpringStone=.53, caravanKnot=.6, everlastingWick=.54).get(n, .63)); art(n, whole, 64, 64, 1.4, folder='Treasures')
    # As it was found: the same cracks, open.
    broken = Art(); broken.items = [tuple('dark' if part == 'glow_gold' else part for part in item) for item in whole.items]; art(n + '_broken', broken, 64, 64, 1.4, folder='Treasures')
def bang(c):
    """A round cracker with its fuse alight. Its middle is at 0,0."""
    a = Art().fill('M-8.8,.4L-1.4,7.8L-9.6,16L-17,8.6ZM-7.4,-1L1,-9.4L8.4,-2L0,6.4Z', c, 0).stroke('M5.4,-6.4C6.4,-12 10,-13.6 12.6,-11.6', c, 2)
    return a.stroke('M15,-15.6L17.4,-18M16.2,-11.6H20M12,-16.4V-20', c, 1.9)
def whistle(c): return Art().fill('M-3,-10H17V-1.6H7.4A10.4,10.4 0 1,1 -3,-10ZM-3,-3.4A3.8,3.8 0 1,0 -3,4.2A3.8,3.8 0 1,0 -3,-3.4Z', c, 0).stroke('M-15,-12L-18,-15M-10,-15L-11.4,-19M-17,-7H-21', c, 1.9)
for held in (0, 1):
    f_, r_, g_ = (('ink', 'cream2', 'cream'), ('cream', 'ink', 'ink'))[held]; n = '_held' * held
    for name, sign, seed in (('light', bang, 4), ('whistle', whistle, 5)): art(name + n, disc(32, f_, r_, seed).add(sign(g_), 31, 34, 1.05), 64, 64, 1.5)

def burst():
    """Rays that stand behind something rare as it is picked up."""
    r = random.Random(12); a = Art()
    for k in range(16):
        t = math.radians(k * 22.5); n, m = 27 + r.uniform(-2, 2), (46 if k % 2 else 38) + r.uniform(-3, 3); a.fill(taper([(48 + n * math.cos(t), 48 + n * math.sin(t)), (48 + m * math.cos(t), 48 + m * math.sin(t))], [1.4, 4.4 if k % 2 else 3.2]), 'gold' if k % 2 else 'gold1', .7)
    return a
art('burst', burst(), 96, 96, 1)
def crackline(w, seed, y=8):
    r = random.Random(seed); xs = np.linspace(2, w - 2, 26); p = [(x, y + r.uniform(-3.4, 3.4) * math.sin(math.pi * i / 25) ** .5) for i, x in enumerate(xs)]; v = [2.8 * r.uniform(.6, 1.2) * math.sin(math.pi * (i + .6) / 26.2) ** .6 + .3 for i in range(26)]; a = Art()
    for i in range(3, 24, 4): q = p[i]; s = r.choice([-1, 1]); a.fill(taper([q, (q[0] + 6, q[1] + 3 * s), (q[0] + 10, q[1] + 6.4 * s)], [1.6, 1.1, .2]), 'gold', 0)
    return a.fill(taper(p, v), 'gold', 0)
art('gold_line', crackline(240, 4), 240, 16, 0); art('gold_line_dull', Art().add(Art(), 0, 0), 4, 4) if False else None
def seal():
    k, w = glyphs('金脈', Path.home() / 'fonts/ShipporiMinchoB1-ExtraBold.ttf', 23); a = Art().poly(carved(2, 2, 34, 58, 5, 91, 1.2), 'seal', 0)
    for i, ch in enumerate('金脈'): d, w = glyphs(ch, Path.home() / 'fonts/ShipporiMinchoB1-ExtraBold.ttf', 24, 18 - 12, 26 + 25 * i); a.fill(d, 'cream', 0)
    return a
art('seal', seal(), 36, 60, 0, wear=1.4)

def textures(out):
    """Paper, hemp leaf cloth and the rock of the map. They all repeat without a seam, 256 points across."""
    n = 512; r = np.random.default_rng(3); w = lambda sx, sy, k: (lambda a: a / a.std())(G(np.random.default_rng(k).standard_normal((n, n)).astype(f), (sy, sx), mode='wrap')); y, x = np.mgrid[0:n, 0:n].astype(f)
    grain = np.sin(2 * np.pi * (y / n * 34 + .55 * w(60, 18, 1))); im = np.zeros((n, n, 3), f) + rgb('ecdcb4'); im = im * (1 + .016 * grain + .014 * w(1, 1, 2) + .016 * w(9, 1.1, 4) + .018 * w(40, 40, 5))[..., None]
    sp = smooth(w(2.6, 2.2, 6), 3.0, 3.7) * .25; im = mix(im, im * rgb('c79a62'), sp); save(out / 'paper.jpg', im, quality=90)
    k = 4; W, H = n / 7, n / 4; z = Image.new('L', (n * k, n * k)); pen = ImageDraw.Draw(z)                    # asanoha: threes of leaves in every triangle
    def line(p, q, wide): pen.line([(p[0] * k, p[1] * k), (q[0] * k, q[1] * k)], fill=255, width=wide)
    for row in range(-1, 9):
        for col in range(-1, 9):
            X, Y = (col + (row % 2) / 2) * W, row * H / 2; p, q = (X, Y), (X + W, Y)
            for end in (-1, 1):
                tip = (X + W / 2, Y + end * H / 2); mid = (X + W / 2, Y + end * H / 6)
                for t in (p, q, tip): line(t, mid, 7)
                line(p, tip, 7); line(q, tip, 7)
            line(p, q, 7)
    leaf = np.asarray(z.resize((n, n), 1)).astype(f) / 255; c = np.zeros((n, n, 3), f) + rgb('16294b'); c = mix(c, rgb('27466f'), leaf * (.6 + .16 * np.clip(w(30, 30, 8), -2, 2)))
    save(out / 'cloth.jpg', np.clip(c * (1 + .03 * w(1.1, 1.1, 9) + .02 * grain)[..., None], 0, 1), quality=90); META['paper'] = META['cloth'] = dict(size=[256, 256], repeats=True)
    for name, (ground, dark, base, light, vein) in MAP_ROCK.items():                                             # the prints of the ground itself, in two quiet tones
        ink, tone, second = np.moveaxis(np.asarray(Image.open(ROOT / f'Assets/World/Ground/{ground}.png').convert('RGB').resize((n, n), 1)).astype(f) / 255, 2, 0)
        c = mix(rgb(dark), rgb(base), smooth(tone, .1, .5)); c = mix(c, rgb(light), smooth(tone, .55, 1) * .8); c = mix(c, rgb(vein), second * .55); c = mix(c, rgb(dark) * .82, ink * .6)
        save(out / f'map_{name}.jpg', np.clip(c * (1 + .02 * grain)[..., None], 0, 1), quality=88); META[f'map_{name}'] = dict(size=[256, 256], repeats=True)
# For each layer: the ground it borrows, its shade, its colour, its light side and what runs through it.
MAP_ROCK = dict(cedarRoots=('stone', '34526b', '3f6079', '4b6d86', '4b6d86'), fireAndIce=('ice', '3b748c', '4585a0', '5595ae', '7fb3c4'), roseCity=('strata', '9f625e', 'ae716a', 'bb8078', 'c48f7c'),
                redEarth=('redearth', '934c33', 'a35839', 'b06846', 'b8794f'), edgeOfTheSea=('causeway', '275670', '2f6480', '3c7590', '4a7f8c'), theSeam=('seamrock', '38356a', '43407a', '504d88', 'c79a48'))
def borrowed(out):
    """Pictures the world already has, at the size the screens show them."""
    A = ROOT / 'Art/parts'
    def inked(folder, part):
        c = Image.open(A / folder / f'{part}.png').convert('RGBA'); lp = Image.open(A / folder / f'{part}_line.png').convert('L'); z = Image.new('RGBA', c.size); z.paste(c, (2, 1)); ln = Image.new('RGBA', c.size, (0x14, 0x28, 0x4a, 0)); ln.putalpha(lp); z.alpha_composite(ln); return z.crop(z.getbbox())
    def sized(z, k): return z.convert('RGBa').resize((max(1, round(z.width * k)), max(1, round(z.height * k))), 3).convert('RGBA')
    def take(folder, part, name, w, h, sub):
        z = inked(folder, part); k = min(w * P / z.width, h * P / z.height, 1.35); z = sized(z, k); o = Image.new('RGBA', (w * P, h * P)); o.paste(z, ((o.width - z.width) // 2, (o.height - z.height) // (2 if sub in ('Icons', 'Stamps', 'Achievements') else 1)))
        if name == 'lanterns_mended': n = sized(inked('Village', 'lantern_small'), k * 1.25); o.alpha_composite(n, (172 - n.width // 2, 46))      # the lantern hangs from the arm
        p = out / sub; p.mkdir(exist_ok=True); o.save(p / f'{name}.png'); META[f'{sub}/{name}'] = dict(size=[w, h])
    for n in ('heart', 'heart_empty', 'heart_gold', 'lamp', 'pack', 'coin', 'gold'): take('Extras', f'icon_{n}', n, 32, 32, 'Icons')
    for n in ('copper', 'silver', 'amethyst', 'gold'): take('CedarRoots', f'piece_{n}', f'ore_{n}', 32, 32, 'Icons')
    for n in ('opal', 'pearl'): take('Extras', f'piece_{n}', f'ore_{n}', 32, 32, 'Icons')
    V = dict(lanterns='lamp_post', workshop='tool_shop', lift='lift_house', stampOffice='stamp_office', assayOffice='assay_office', herbGarden='herb_garden', fishMarket='fish_market', festivalHall='festival_hall')
    for n in ('lanterns workshop lift teahouse bathhouse forge stampOffice assayOffice storehouse carpenter toolmaker herbGarden observatory glassworks pottery windmill fishMarket boathouse pagoda festivalHall shrine').split(): [take('Village', f'{V.get(n, n)}_{s}', f'{n}_{s}', 92, 84, 'Repairs') for s in ('broken', 'mended')]
    for n in 'japan iceland antarctica jordan egypt morocco australia madagascar botswana tanzania ireland scotland rapa_nui chile italy'.split(): take('Stamps', f'stamp_{n}', 'rapaNui' if n == 'rapa_nui' else n, 108, 108, 'Stamps')
    take('Stamps', 'stamp_empty', 'empty', 108, 108, 'Stamps'); e = np.asarray(Image.open(out / 'Stamps/empty.png')).copy(); e[..., :3] = (0x14, 0x28, 0x4a); e[..., 3] = e[..., 3] * .45; Image.fromarray(e).save(out / 'Stamps/empty.png')
    for name, part in dict(stashes='Landings/stash_cedar', darkHome='CedarRoots/lantern_lost', steam='FireAndIce/steam_vent', vault='RoseCity/tile_arch', animals='MarksCedarRoots/gate_fox',
                           fireAndIce='Thresholds/gate_1', roseCity='Thresholds/gate_2', redEarth='Thresholds/gate_3', edgeOfTheSea='Thresholds/gate_4', seam='Thresholds/gate_5',
                           firstRepair='CedarRoots/pot_mended', tenRepairs='Village/lantern_big', wholeStreet='Village/festival_drum', charms='MoreCedarRoots/wish_plaques',
                           firstStamp='Village/giant_stamp', allStamps='Landings/landing_case', allElaras='Story/scroll_paw', everything='SeamWonders/moon_gate_mended').items():
        take(*part.split('/'), name, 60, 60, 'Achievements')
if __name__ == '__main__':
    out = Path(sys.argv[1]); textures(out); (out / 'Icons').mkdir(parents=True, exist_ok=True); borrowed(out)
    with ProcessPoolExecutor(4) as ex: list(ex.map(job, [(*j, str(out)) for j in JOBS], chunksize=4))
    (out / 'pieces.json').write_text(json.dumps(META, indent=0, sort_keys=True))
