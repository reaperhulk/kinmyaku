"""The sea behind the village, after Hokusai: a great wave with clawed foam, and swells below it.

Vector shapes like those in draw.py. The claws are reused by the game for dug-out chips and dust.
"""
from scene import *

def claw(size, seed, n=4, lean=1):
    """A hand of foam reaching along +y from 0,0, each finger hooked at its tip."""
    r = random.Random(seed); a = Art()
    for i in range(n):
        s = (i / max(n - 1, 1) - .5) * 2; L = size * r.uniform(.75, 1.1) * (1 - .22 * abs(s)); x = s * size * .52; h = lean * size * r.uniform(.34, .50)
        c = curve((x * .5, -size * .1), (x * .9, L * .35), (x + h * .1, L * 1.12), (x + h, L * .74), n=16); a.fill(taper(c, size * np.interp(np.linspace(0, 1, 16), [0, .5, .85, 1], [.32, .23, .13, .03])), 'foam', .85)
    return a.ell(0, -size * .08, size * .40, size * .24, 'foam', 0)

def lip(a, pts, seed, size, side=1, lean=1, both=False):
    """Foam along the front of a wave: a scalloped band with claws reaching off it."""
    r = random.Random(seed); d = np.gradient(np.array(pts), axis=0); n = len(pts); step = np.hypot(*d.T).mean(); q = max(1, int(size * .62 / step))
    for i in range(0, n, q):
        k = np.interp(i / n, [0, .25, 1], [.55, .9, 1.1]); ang = math.degrees(math.atan2(d[i][1], d[i][0])) + (0 if side > 0 else 180)
        a.add(claw(size * k * r.uniform(.8, 1.15), seed * 50 + i, r.choice([3, 4, 4]), lean), *pts[i], 1., False, ang + r.uniform(-14, 14))
    for i in range(0, n, max(1, q // 2)): R = size * np.interp(i / n, [0, .3, 1], [.24, .36, .42]) * r.uniform(.85, 1.15); a.ell(*pts[i], R, R * .9, 'foam', .7 if both else 0)
    a.stroke('M' + 'L'.join('%.1f,%.1f' % tuple(p) for p in pts), 'foam', size * .42)
    for i in range(q // 2, n, q): x, y = pts[i]; s = size * .2; a.fill(taper(curve((x - s, y - s * .3), (x - s * .4, y + s * .7), (x + s * .5, y + s * .6), (x + s, y - s * .2), n=10), np.sin(np.linspace(.1, 3.04, 10)) * size * .09), 'foam2', 0)

def spray(a, x, y, sx, sy, n, seed):
    r = random.Random(seed)
    for _ in range(n): R = r.uniform(2.2, 6.5); a.ell(x + r.gauss(0, sx), y + r.gauss(0, sy), R, R, 'foam', .55)

def _wave_curves():
    p = lambda *q: [(X(x), Y(y)) for x, y in q]; join = lambda *c: np.concatenate(c)
    back = join(curve(*p((5.2, .1), (6.6, -1.6), (7.0, -4.75), (9.15, -4.85)), n=50), curve(*p((9.15, -4.85), (10.2, -4.88), (10.85, -4.3), (10.95, -3.45)), n=40)[1:])
    return back, join(curve(*p((12.3, .1), (10.5, -.2), (9.35, -1.1), (9.25, -2.5)), n=50), curve(*p((9.25, -2.5), (9.2, -3.6), (10.2, -4.2), (10.95, -3.45)), n=40)[1:])

def great_wave_parts():
    """[(name, drawing, pivot)], back to front: the body, claws that open and close, the foam cap over their roots."""
    back, face = _wave_curves(); out = []; n = len(back); u = np.linspace(0, 1, n); body = Art().poly(np.concatenate([back, face[::-1]]), 'sea1')
    for i, s in enumerate(np.linspace(.12, .93, 11)):                                       # bands run up the wave and meet at its tip
        c = back * (1 - s) + face * s; w = 30 * np.interp(u, [0, .5, .85, 1], [1.15, 1, .42, .1]) * (1 + .25 * math.sin(i * 2.3)); m = u < .97 - .05 * (i % 3); body.fill(taper(c[m], w[m]), 'sea3' if i % 3 == 1 else 'sea2', .55)
    out.append(('wave_body', body, tuple(back[0]))); m = np.arange(int(n * .40), n); a = Art()
    for q, k in ((26, .55), (16, .8)):                                                     # small claws trail off the back of the crest
        for i in range(n - q, n - 4, 6): a.add(claw(52 * k, 900 + i + q, 3, -1), *back[i], 1., False, math.degrees(math.atan2(*(back[i + 1] - back[i])[::-1])) + 180 + (i * 37) % 30 - 15)
    out.append(('wave_claws_back', a, tuple(back[n - 16]))); lead = face[int(n * .66):]; k = len(lead); groups = 4; hands = [[Art(), []] for _ in range(groups)]
    for row, (step, size, off) in enumerate(((5, 1.15, 0), (6, .8, -16))):                 # big claws hang from the lip, a second row over the first
        for i in range(6 + row * 4, k, step):
            t = i / k; d = lead[min(i + 1, k - 1)] - lead[max(i - 1, 0)]; g = np.array([-d[1], d[0]]) / np.hypot(*d); s = (16 + 62 * t ** .9) * size * (.8 + .4 * ((i * 7919) % 11) / 10); h = hands[min(int(t * groups), groups - 1)]; at = lead[i] + g * off; h[1].append(at)
            h[0].add(claw(s, 300 + i * 3 + row, 4 if s > 45 else 3, 1), *at, 1., False, math.degrees(math.atan2(d[1], d[0])) + (i * 53) % 36 - 18)
    out += [(f'wave_claws_{j}', h[0], tuple(np.mean(h[1], 0))) for j, h in enumerate(hands)]; tip = back[-1]; cap = Art()
    out += [(f'wave_tip_{i}', Art().add(claw(62 - i * 5, 70 + i, 4, 1), *(tip + [34 - 22 * i, -26 + 9 * i]), 1., False, -62 + 26 * i), tuple(tip + [34 - 22 * i, -26 + 9 * i])) for i in range(4)]
    cap.fill(taper(back[m] * .95 + face[m] * .05, 62 * np.linspace(0, 1, len(m)) ** .8 + 3), 'foam', .8); cap.fill(taper(lead - [0, 6], 1 + 57 * np.linspace(0, 1, k) ** .6), 'foam', 0); cap.ell(*(tip + [-8, -22]), 46, 42, 'foam', 0); r = random.Random(2)
    for i in range(int(n * .80), n, 5): x, y = back[i] * .88 + face[i] * .12; s = 8 + 6 * r.random(); cap.fill(taper(curve((x - s, y - 3), (x - s * .4, y + s * .7), (x + s * .5, y + s * .6), (x + s, y - 2), n=10), np.sin(np.linspace(.1, 3.04, 10)) * 5), 'foam2', 0)
    return out + [('wave_cap', cap, tuple(tip))]

def great_wave():
    a = Art()
    for _, p, _ in great_wave_parts(): a.items += p.items
    spray(a, X(11.15), Y(-3.0), 62, 52, 34, 4); spray(a, X(10.5), Y(-4.95), 120, 12, 14, 6); return a

def swells(y, amp, length, phase, seed, size, fill='sea2', band='sea3', repeat=False):
    """A row of waves with pointed crests that lean the way they travel. repeat=True makes every crest alike."""
    a = Art(); xs = np.linspace(X0 - .3, X0 + 9.7, 260); t = (xs + phase) / length; crest = lambda t: (1 - np.abs(np.sin(np.pi * (t + .10 * np.sin(2 * np.pi * t))))) ** 1.5
    top = np.stack([X(xs), Y(y - amp * crest(t) - (0 if repeat else .05 * np.sin(xs * 2.7 + seed)))], 1); a.poly([*top, (W + 40, GROUND + 14), (-40, GROUND + 14)], fill)
    for k in range(1, 5):
        w = 13 * (.35 + .65 * np.abs(np.sin(np.pi * t + .5 * k))); a.fill(taper(np.stack([top[:, 0] + 10 * k, top[:, 1] * (1 - .16 * k) + .16 * k * GROUND + 13 * k], 1), w), band, .5)
    for c in range(int(t[0]) - 1, int(t[-1]) + 2):
        m = np.abs(t - c) < .13
        if m.sum() > 8: lip(a, top[m], seed * 7 + (0 if repeat else c), size, 1, 1); spray(a, *top[m][m.sum() // 2] - [0, size * .55], size * .7, size * .25, 7, seed + (0 if repeat else c))
    return a
