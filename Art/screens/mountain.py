"""The mountain, the sun, the mist and the cedar ridges of the title. Everything is in points, with y counted up from the ground."""
from ink import *

PAL.update(ink='#14284a', ridge='#18305c', ridge2='#3d6684')
TOP = 184  # how high the mountain stands
SPAN = 340  # how far each side reaches from the edge of the crater


def crack(a, p, ang, L, w, r, drift=None, depth=0, colour=('gold', 'gold1'), P=3):
    """A run of gold that thins to a point and throws off splinters."""
    n = max(5, int(L / 8 / P)); pts = [np.array(p, float)]; k = ang
    for _ in range(n): k += r.uniform(-.5, .5); k = k * .78 + (ang if drift is None else drift) * .22; pts.append(pts[-1] + L / n * np.array([math.cos(k), math.sin(k)]))
    ws = [max(.5 * P, w * r.uniform(.62, 1.15) * (1 - .93 * t ** 1.5)) for t in np.linspace(0, 1, n + 1)]
    if depth < 2: [crack(a, pts[i], k + r.choice([-1, 1]) * r.uniform(.55, 1.2), L * r.uniform(.16, .36), ws[i] * .62, r, None, depth + 1, colour, P) for i in range(1, n - 1) if r.random() < (.40, .24)[depth]]
    a.fill(taper(pts, ws), colour[0])
    if w > 2.3 * P: a.fill(taper([q - [1, w * .14] for q in pts], [v * .30 for v in ws]), colour[1], 0)
    return a


def height(x):
    """The outline: a small flat crater and two long, hollow sides."""
    t = np.clip((np.abs(x) - 19) / SPAN, 0, 1)
    return TOP * (1 - t) ** 1.95 + np.where(np.abs(x) < 19, 2.2 * np.cos(x / 3.4), 0) + 1.1 * np.sin(x / 7.1) * (1 - t) * (np.abs(x) > 19)


def mountain(s, P, cx, line, seed=4):
    """Printed blue that pales towards the mist, with snow, carved lines and a seam of gold. Returns colour and cover."""
    r = random.Random(seed); at = lambda x, y: (cx + x * P, line - y * P); xs = np.linspace(-SPAN - 19, SPAN + 19, 420)
    body = Art().poly([at(x, height(x)) for x in xs], 'dark', 1.3); size = (s.w, s.h); cover = raster(body, size, PAL)[..., 3]
    up = np.clip((line - s.y) / P / TOP, 0, 1) + .012 * s.fbm(61, 30 * P, 3, 1); ink = np.zeros((s.h, s.w, 3), f); stops = [(0, 'a9b2a2'), (.20, '7f9fa6'), (.45, '3f6f94'), (.72, '24507c'), (1, '1a3a63')]
    ink = np.stack([np.interp(up, [q[0] for q in stops], [rgb(q[1])[k] for q in stops]) for k in range(3)], -1).astype(f)
    # The side away from the sun, cut as long uneven strips of darker blue.
    shade = Art()
    for i in range(17):
        x0 = -24 - i * 11 + r.uniform(-3, 3); h0 = float(height(np.array(x0))) - r.uniform(1, 12); run = r.uniform(22, 62)
        if h0 < 26: continue
        t = np.linspace(0, 1, 9); x = x0 - run * .55 * t; y = np.maximum(h0 - run * t, 6); y = np.minimum(y, height(x) - 1.5); shade.fill(taper([at(a, b) for a, b in zip(x, y)], 7 * P * np.sin(np.pi * np.clip(t * .9 + .1, 0, 1)) + .4 * P), 'ink', 0)
    ink = mix(ink, mix(ink, INK, .38), raster(shade, size, PAL)[..., 3] * smooth(up, .12, .4))
    # Fine lines that run down with the slope.
    cuts = Art()
    for i in range(46):
        x0 = r.uniform(-1, 1); x0 = math.copysign(abs(x0) ** 1.25 * 190, x0); h = float(height(np.array(x0))); lean = x0 / 210; y0 = h * r.uniform(.45, .92); run = r.uniform(12, 40); t = np.linspace(0, 1, 7)
        cuts.fill(taper([at(x0 + lean * run * a + 1.2 * math.sin(3 * a + i), y0 - run * a) for a in t], 1.15 * P * np.sin(np.pi * np.clip(t, .06, .94))), 'ink', 0)
    ink = mix(ink, INK, raster(cuts, size, PAL)[..., 3] * .55 * smooth(up, .08, .3))
    # Snow, with long uneven fingers.
    e = 66; top = [(x, float(height(np.array(x)))) for x in np.linspace(-e, e, 90)]; n = 15; low = []
    for i in range(n + 1):
        x = -e + 2 * e * i / n; m = 1 - abs(i / n - .5) * 2; g = float(height(np.array(x))); low.append((x, g - (6 + 15 * m if 0 < i < n else .5)))
        if i < n: q = x + e / n * r.uniform(.7, 1.3); low.append((q * 1.02, float(height(np.array(q))) - (13 + 40 * m) * r.uniform(.62, 1.2)))
    snow = Art().poly([at(*q) for q in top + low[::-1]], 'snow', 1.1); c, a, _ = s.draw(snow, 1.0 * P); im = over(ink * cover[..., None], c, a * cover)
    fold = Art()
    for x0, y0, run, w in ((-13, 176, 26, 3.4), (-29, 160, 24, 3), (9, 178, 30, 2.4), (30, 161, 22, 2.2), (-45, 141, 15, 2.2)): fold.fill(taper([at(x0 + x0 * .016 * run * t, y0 - run * t) for t in np.linspace(0, 1, 7)], w * P * np.sin(np.pi * np.linspace(.08, .95, 7))), 'ink', 0)
    im = mix(im, rgb('9fb8b2'), raster(fold, size, PAL)[..., 3] * .8 * cover)
    gold = Art(); q = random.Random(7); run = [(3, 182), (-6, 160), (9, 139), (-3, 116), (13, 92), (2, 68), (15, 42), (6, 16), (12, -6)]
    path = np.array([at(x, y) for x, y in run]); u = np.linspace(0, len(run) - 1, 41); path = np.stack([np.interp(u, range(len(run)), path[:, i]) + [q.uniform(-1.3, 1.3) * P * (1 - i) for _ in u] for i in (0, 1)], 1); wide = np.interp(u, [0, 3, 8], [3.2, 6.2, 9]) * P * np.array([q.uniform(.75, 1.2) for _ in u])
    for i, ang, L in ((2, .62, 46), (3, 2.5, 60), (4, .5, 74), (5, 2.62, 88), (6, .42, 96)): crack(gold, at(*run[i]), ang, L * P, 3.6 * P, q, ang, P=P)
    gold.fill(taper(path, wide), 'gold').fill(taper(path - [.8 * P, 0], wide * .28), 'gold1', 0); g, ga, _ = s.draw(gold, .75 * P); gm = raster(gold, size, PAL)[..., 3]
    im = np.clip(im + (blur(gm, 7 * P) * .22 * cover)[..., None] * rgb('f0b850'), 0, 1); im = over(im, g * cover[..., None], ga * cover)
    key = raster(body, size, PAL, 'key', 1.25 * P); im = mix(im, INK * np.maximum(cover, key)[..., None], key * smooth(up, -.02, .25))
    return im, np.maximum(cover, key)


def sun(cx, cy, radius): return Art().ell(cx, cy, radius, radius, 'red')


def mist(w, bars, P, line):
    """Flat bands with round ends, stacked like the clouds in an old print. They join copies of themselves at both sides."""
    a = Art()
    for x, y, length, thick, ink in bars:
        for copy in (-w, 0, w):
            x0, x1, h = (x + copy) * P, (x + copy + length) * P, thick * P / 2; yy = line - y * P
            a.fill(f'M{x0+h},{yy-h}L{x1-h},{yy-h}C{x1+h*.33},{yy-h} {x1+h*.33},{yy+h} {x1-h},{yy+h}L{x0+h},{yy+h}C{x0-h*.33},{yy+h} {x0-h*.33},{yy-h} {x0+h},{yy-h}Z', ink, 0)
    return a


def cedar(a, x, y, h, r, P, line, ink):
    """One cedar: a thin spire of drooping tiers."""
    n = 6; left, right = [], []
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n; w = h * .21 * (t1 ** .8) * r.uniform(.85, 1.15); inner = h * .21 * (t1 ** .8) * .5
        left += [(x - w, y + h * (1 - t1 * .92)), (x - inner, y + h * (1 - t1 * .92 + .015))]; right += [(x + w * r.uniform(.9, 1.1), y + h * (1 - t1 * .92)), (x + inner, y + h * (1 - t1 * .92 + .015))]
    a.poly([(px * P, line - py * P) for px, py in [(x, y + h), *left, (x - h * .03, y - 4), (x + h * .03, y - 4), *right[::-1]]], ink, 0)


def ridge(w, P, line, ground, trees, seed, ink, hill):
    """A hill with a line of cedars on it, which joins copies of itself at both sides."""
    r = random.Random(seed); a = Art()
    for _ in range(trees):
        x = r.uniform(0, w); h = r.uniform(.6, 1.25) * hill
        for copy in (-w, 0, w): state = r.getstate(); cedar(a, x + copy, float(ground(x)) - 3, h, r, P, line, ink); r.setstate(state)
        r.random()
    xs = np.linspace(-20, w + 20, 300); a.poly([(x * P, line - float(ground(x)) * P) for x in xs] + [((w + 20) * P, line + 60 * P), (-20 * P, line + 60 * P)], ink, 0)
    return a


def birds(P, x, y, spots):
    a = Art()
    for dx, dy, k in spots:
        X, Y = (x + dx) * P, (y + dy) * P; q = k * P
        a.fill(f'M{X-9*q},{Y-3.5*q}C{X-6*q},{Y-5*q} {X-2.4*q},{Y-3.4*q} {X},{Y}C{X+2.4*q},{Y-3.4*q} {X+6*q},{Y-5*q} {X+9*q},{Y-3.5*q}C{X+5*q},{Y-3*q} {X+2.2*q},{Y-.6*q} {X+.3*q},{Y+2*q}L{X-.5*q},{Y+2*q}C{X-2.2*q},{Y-.6*q} {X-5*q},{Y-3*q} {X-9*q},{Y-3.5*q}Z', 'ink', 0)
    return a


def village(P, line):
    """A few roofs of the village above the mine, small enough to be only shapes and lit windows. Returns roofs and windows."""
    a = Art(); lit = Art()
    def roof(x, y, w, h):
        X = lambda v: (x + v) * P; Y = lambda v: line - (y + v) * P
        a.fill(f'M{X(-w*.62)},{Y(0)}C{X(-w*.42)},{Y(h*.12)} {X(-w*.34)},{Y(h*.5)} {X(-w*.27)},{Y(h)}L{X(w*.27)},{Y(h)}C{X(w*.34)},{Y(h*.5)} {X(w*.42)},{Y(h*.12)} {X(w*.62)},{Y(0)}Z', 'sea1', 0)
        a.fill(f'M{X(-w*.31)},{Y(h+1.6)}L{X(w*.31)},{Y(h+1.6)}L{X(w*.27)},{Y(h-.6)}L{X(-w*.27)},{Y(h-.6)}Z', 'ink', 0); a.fill(f'M{X(-w*.62)},{Y(.9)}L{X(w*.62)},{Y(.9)}L{X(w*.58)},{Y(-.8)}L{X(-w*.58)},{Y(-.8)}Z', 'ink', 0)
    def walls(x, y, w, h, panes):
        a.fill(f'M{(x-w/2)*P},{line-y*P}h{w*P}v{-h*P}h{-w*P}Z', 'ink', 0)
        for i in range(panes): u = w / panes; lit.fill(f'M{(x-w/2+u*(i+.2))*P},{line-(y+h*.22)*P}h{u*.6*P}v{-h*.52*P}h{-u*.6*P}Z', 'gold1', 0)
    for x, y, w, h, n in ((-52, 10, 30, 10, 3), (-14, 12, 24, 9, 2), (20, 11, 32, 11, 3), (60, 9, 26, 9, 2)): walls(x, y, w, h, n); roof(x, y + h, w + 7, 9)
    for i, w in enumerate((21, 17.5, 14.5)): walls(92, 9 + i * 13, w, 8, 2); roof(92, 17 + i * 13, w + 6, 5.5)
    a.fill(f'M{91.4*P},{line-60*P}h{1.2*P}v{14*P}h{-1.2*P}Z', 'ink', 0)
    return a, lit
