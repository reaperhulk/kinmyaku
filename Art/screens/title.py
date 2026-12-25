"""The title screen, in layers. Usage: title.py OUTDIR [PREVIEW.png]

Everything is drawn on one sheet of 960 by 1060 points at 3 pixels a point. The water meets the rock at y 480, and x 480 is the
middle of the screen on every phone. title.json says where each layer sits on that sheet, and how it moves.
"""
import json, os
from ink import *
from sea import claw, great_wave_parts, swells, _wave_curves
import scene, sea
def ribbon(p, w):
    """Bands along a swell keep their width straight down, so that they do not fold over at its sharp crests."""
    if len(p) != 260: return taper(p, w)
    h = np.array(w) / 2; return 'M' + 'L'.join(f'{x:.1f},{y:.1f}' for x, y in [*zip(p[:, 0], p[:, 1] - h), *zip(p[::-1, 0], (p[:, 1] + h)[::-1])]) + 'Z'
sea.taper = ribbon
P = int(os.environ.get('PIXELS', 3)); W, H = 960 * P, 1060 * P; LINE = 480 * P; CX = 480 * P; FONT = Path.home() / 'fonts/ShipporiMinchoB1-ExtraBold.ttf'
def crack(a, p, ang, L, w, r, drift=None, depth=0, colour=('gold', 'gold1')):
    """A run of gold that thins to a point and throws off splinters."""
    n = max(5, int(L / 8 / P)); pts = [np.array(p, float)]; k = ang
    for _ in range(n): k += r.uniform(-.5, .5); k = k * .78 + (ang if drift is None else drift) * .22; pts.append(pts[-1] + L / n * np.array([math.cos(k), math.sin(k)]))
    ws = [max(.5 * P, w * r.uniform(.62, 1.15) * (1 - .93 * t ** 1.5)) for t in np.linspace(0, 1, n + 1)]
    if depth < 2: [crack(a, pts[i], k + r.choice([-1, 1]) * r.uniform(.55, 1.2), L * r.uniform(.16, .36), ws[i] * .62, r, None, depth + 1, colour) for i in range(1, n - 1) if r.random() < (.40, .24)[depth]]
    a.fill(taper(pts, ws), colour[0])
    if w > 2.3 * P: a.fill(taper([q - [1, w * .14] for q in pts], [v * .30 for v in ws]), colour[1], 0)
    return a
def gold_of(s, art, weight=3):
    """Gold leaf: pale where it faces up, brown at the lower edge, with small worn flecks."""
    c, a, _ = s.draw(art, weight); return c, a

def main(out, preview=None):
    out = Path(out); s = Sheet(W, H, 56 * P); layers = {}
    def put(name, c, a, **motion):
        """Saves a cropped layer and notes its place in points."""
        m = np.argwhere(a > .004); (y0, x0), (y1, x1) = m.min(0) // P * P, -(-(m.max(0) + 1) // P) * P; save(out / f'{name}.png', c[y0:y1, x0:x1], a[y0:y1, x0:x1], premultiplied=True)
        layers[name] = dict(file=f'{name}.png', frame=[int(v) // P for v in (x0, y0, x1 - x0, y1 - y0)], **motion); return c, a
    # ---- sky, moon and mountain
    t = s.y / LINE + .014 * s.fbm(460, 90, 4, 1) + .005 * s.grain; stops = [(0, '1d3f66'), (.16, '2f5a80'), (.40, '8fa39c'), (.56, 'dccda2'), (.74, 'd6c79e'), (.92, 'b5b493'), (1.1, '9ba59c')]
    sky = np.stack([np.interp(t, [q[0] for q in stops], [rgb(q[1])[k] for q in stops]) for k in range(3)], -1).astype(f); sky = s.wear(sky)
    moon = Art().ell(CX + 112 * P, LINE - 268 * P, 33 * P, 33 * P, 'moon')
    Fu = scene.fuji(); fuji = Art().add(Fu, CX + 96 * P - scene.X(10.9) * .317 * P, LINE - 158 * P - scene.Y(-3.62) * .317 * P, .317 * P)
    fc, fa, _ = s.draw(fuji, .93 * P); haze = smooth(s.y, LINE - 90 * P, LINE) * .8; fc = mix(fc, rgb('a9b2a2') * fa[..., None], haze)
    # ---- rock, with the light of the gold in it
    edge = LINE + 4 * P + 10 * P * np.sin(s.x / (74 * P) + .8) + 5 * P * s.fbm(12, 60 * P); solid = s.y > edge; sd = EDT(solid) - EDT(~solid)
    gx, gy, r = CX, LINE + 150 * P, random.Random(5); size = 172 * P
    kd, kw = glyphs('金脈', FONT, size, 0, 0, 4 * P); word = Art().fill(kd, 'gold', 1.6); placed = Art().add(word, gx - kw / 2, gy + size * .375)
    vein = Art(); L0, R0 = gx - kw / 2, gx + kw / 2
    at = lambda x, y: (gx + (x - 480) * P, gy + (y - 630) * P)                      # where each run leaves a stroke
    for p, ang, L, w, d in ((at(352, 622), math.pi - .3, 400, 10, math.pi - .02), (at(618, 590), -.12, 400, 10, .10), (at(356, 696), 1.95, 330, 9, 1.75), (at(604, 688), 1.2, 360, 10, 1.35), (at(486, 692), 1.6, 84, 5, 1.55), (at(376, 592), math.pi + .5, 200, 6, math.pi + .15), (at(632, 690), .7, 280, 7, .75), (at(338, 700), 2.5, 260, 6.5, 2.4)): crack(vein, p, ang, L * P, w * P, r, d)
    glowmask = blur(np.maximum(raster(placed, (W, H), PAL)[..., 3], raster(vein, (W, H), PAL)[..., 3] * .9), 26 * P); near_gold = np.clip(glowmask * 1.05, 0, 1) * .17
    top_light = .30 * np.exp(-np.clip(sd, 0, None) / (17 * P)); L = np.maximum(near_gold + .012, top_light * solid)
    rock = s.strata(L, CLAY, 410); fk, fa_, fl = s.lip(sd, np.maximum(L, top_light)); rock = mix(mix(rock, fk, fa_), INK, fl * .9); rock = mix(rock, INK, near(np.abs(sd), 2.2 * P)); deep = smooth(s.y, LINE + 300 * P, H) * .35; rock = mix(rock, rgb('0f2040'), deep); rock = s.wear(rock, .8); ra = np.clip(sd + 2 * P, 0, 1).astype(f)
    # ---- a lit cave for her to stand in, only shown on tall screens
    X_, Y_ = (s.x - CX) / P, (s.y - LINE) / P; box = lambda x0, x1, y0, y1, k: np.hypot(np.maximum(np.maximum(x0 - X_, X_ - x1), 0), np.maximum(np.maximum(y0 - Y_, Y_ - y1), 0)) - k + 1.6 * s.fbm(77, 40 * P)
    d = np.minimum(np.minimum(box(-104, 78, 352, 406, 20), box(40, 134, 384, 406, 20)), box(-138, -70, 380, 406, 20)); inside = d < 0; cd = EDT(~inside) - EDT(inside); hx, hy = 26, 398
    LL = np.clip(1 - np.hypot(X_ - hx, (Y_ - hy) * 1.15) / 190, 0, 1) ** 1.25 * .95; shade = np.exp(-np.clip(cd, 0, None) / P / 30); LL = np.where(inside, LL, LL * shade * .92)
    back = s.strata(LL, CAVE, 450, .85, .36); near_rock = s.strata(np.maximum(LL, near_gold), CLAY, 410); fk, fb, fl = s.lip(cd, LL, 9); near_rock = mix(mix(near_rock, fk, fb), INK, fl * .9)
    cave = np.where(inside[..., None], back, near_rock); cave = mix(cave, INK, near(np.abs(cd), 1.7 * P)); cave = s.wear(cave, .8); ca = 1 - smooth(np.hypot(X_ / 1.35, Y_ - 396), 92, 150)
    # ---- sea
    gw = Art(); K = .327 * P; ox, oy = CX - 60 * P - 640 * K, LINE + 6 * P - scene.GROUND * K; parts_ = great_wave_parts(); [gw.add(a, ox, oy, K) for _, a, _ in parts_]
    from sea import spray; drops = Art(); spray(drops, scene.X(11.15), scene.Y(-3.0), 62, 52, 34, 4); gw.add(drops, ox, oy, K); wc, wa, _ = s.draw(gw, .93 * P)
    def sea_row(y, amp, length, seed, sz, c1, c2, z, lift):
        """One crest of a row of waves, cut so that copies side by side join."""
        u = 1320 / 9.4 * length * z; row = Art(); unit = swells(y, amp, length, 0, seed, sz, c1, c2, repeat=True); x0 = scene.X(math.ceil(5.3 / length) * length)
        row.add(unit, -x0 * z, (lift) * P - scene.GROUND * z, z); return row, u
    def strip(name, spec, **motion):
        row, u = sea_row(*spec); wide = Art()
        k = round(u / P); u2 = k * P; tile = Sheet(u2 + 0, 220 * P, 56 * P); a = Art(); a.add(row, -u2, 130 * P, u2 / u)
        c, al, _ = tile.draw(a, .93 * P); save(out / f'{name}.png', c, al, premultiplied=True); layers[name] = dict(file=f'{name}.png', frame=[0, LINE // P - 130, k, 220], repeats=True, **motion)
        reps = -(-W // u2); return np.tile(c, (1, reps, 1))[:, :W], np.tile(al, (1, reps))[:, :W]
    far = strip('title_swell_far', (-1.02, .42, 2.5, 2, 26, 'sea3', 'sea2', .317 * P, 4), drift=[6, 0], bob=[0, 3, 5.2]); nearw = strip('title_swell_near', (-.50, .66, 3.1, 5, 38, 'sea1', 'sea2', .317 * P, 14), drift=[10, 0], bob=[0, 4, 4.4])
    # ---- save
    save(out / 'title_sky.jpg', sky[:LINE + 60 * P:1], quality=90); layers['title_sky'] = dict(file='title_sky.jpg', frame=[0, 0, 960, 540])
    mc, ma, _ = s.draw(moon, .87 * P); put('title_moon', mc, ma, bob=[0, 2, 9]); put('title_fuji', fc, fa)
    put('title_wave', wc, wa, sway=[1.1, 7.5], anchor=[round((ox + 60) / P), LINE // P])
    save(out / 'title_rock.png', rock[LINE - 24 * P:], ra[LINE - 24 * P:]); layers['title_rock'] = dict(file='title_rock.png', frame=[0, 480 - 24, 960, 1060 - 456])
    put('title_cave', cave * ca[..., None], ca); vc, va = gold_of(s, vein, .87 * P); put('title_vein', vc, va)
    # the word: gold leaf with a lit upper edge
    wm = raster(placed, (W, H), PAL)[..., 3]; hi = np.clip(wm - np.pad(wm, ((3 * P, 0), (2 * P, 0)))[:-3 * P, :-2 * P], 0, 1); lo = np.clip(wm - np.pad(wm, ((0, 3 * P), (0, 2 * P)))[3 * P:, 2 * P:], 0, 1); g = mix(np.zeros((H, W, 3), f) + rgb('d8a640'), rgb('f0cc78'), smooth(gy - s.y, -70 * P, 70 * P) * .75); g = mix(g, rgb('a8742c'), lo); g = mix(g, rgb('fbeeba'), hi); fleck = smooth(s.noise(88, 5, 3, 1), 1.55, 2.1) * .35; g = mix(g, rgb('b98436'), fleck)
    ol = np.clip(raster(placed, (W, H), PAL, 'key', 2 * P), 0, 1); ol = np.maximum(ol, 0) * (1 - wm); wordc = g * wm[..., None] + INK * (ol * (1 - wm))[..., None]; worda = wm + ol * (1 - wm); put('title_word', wordc, worda, gleam=[1.4, 7])
    halo = np.clip(blur(wm, 9 * P) * .55 + blur(wm, 26 * P) * .55, 0, 1); q = 4; h2 = np.asarray(Image.fromarray(halo).resize((W // q, H // q), 2)); m = np.argwhere(h2 > .01); (y0, x0), (y1, x1) = m.min(0), m.max(0); 
    save(out / 'title_glow.png', np.zeros((*h2.shape, 3), f)[y0:y1, x0:x1] + rgb('f0b850'), h2[y0:y1, x0:x1]); layers['title_glow'] = dict(file='title_glow.png', frame=[int(round(v * q / P)) for v in (x0, y0, x1 - x0, y1 - y0)], blend='plusLighter', pulse=[.35, .6, 4.6])
    order = ['title_sky', 'title_moon', 'title_fuji', 'title_swell_far', 'title_wave', 'title_rock', 'title_swell_near', 'title_cave', 'title_vein', 'title_glow', 'title_word']
    (out / 'title.json').write_text(json.dumps(dict(sheet=[960, 1060], line=480, centre=480, miner=dict(feet=[480 + 6, 480 + 427], height=62, faces='right'), order=order, layers={k: layers[k] for k in order}), indent=1))
    if preview:
        im = sky if sky.shape[0] == H else sky; im = over(over(im, mc, ma), fc, fa); band = np.zeros((H, W, 3), f); ba = np.zeros((H, W), f)
        def row(im, r): b, a = band * 0, ba * 0; y0 = LINE - 130 * P; b[y0:y0 + 220 * P], a[y0:y0 + 220 * P] = r; return over(im, b, a)
        im = over(row(im, far), wc, wa); im = mix(im, rock, ra); im = row(im, nearw); im = mix(im, cave, ca); im = over(im, vc, va); im = np.clip(im + halo[..., None] * rgb('f0b850') * .45, 0, 1); im = over(im, wordc, worda); save(preview, im)
if __name__ == '__main__': main(*sys.argv[1:])
