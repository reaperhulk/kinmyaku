"""The title screen, in layers. Usage: title.py OUTDIR

Everything is drawn on one sheet of 960 by 1130 points at 3 pixels a point. The ridge meets the rock at y 480, and x 480 is the
middle of the screen on every phone. title.json says where each layer sits on that sheet, and how it moves.
"""
import json, os
from ink import *
import mountain as hills
P = int(os.environ.get('PIXELS', 3)); W, H = 960 * P, 1130 * P; LINE = 480 * P; CX = 480 * P; FONT = Path.home() / 'fonts/ShipporiMinchoB1-ExtraBold.ttf'
crack = lambda *a: hills.crack(*a, P=P)
def gold_of(s, art, weight=3):
    """Gold leaf: pale where it faces up, brown at the lower edge, with small worn flecks."""
    c, a, _ = s.draw(art, weight); return c, a

def main(out):
    out = Path(out); s = Sheet(W, H, 56 * P); layers = {}
    def put(name, c, a, **motion):
        """Saves a cropped layer and notes its place in points."""
        m = np.argwhere(a > .004); (y0, x0), (y1, x1) = m.min(0) // P * P, -(-(m.max(0) + 1) // P) * P; save(out / f'{name}.png', c[y0:y1, x0:x1], a[y0:y1, x0:x1], premultiplied=True)
        layers[name] = dict(file=f'{name}.png', frame=[int(v) // P for v in (x0, y0, x1 - x0, y1 - y0)], **motion); return c, a
    # ---- sky, moon and mountain
    t = s.y / LINE + .014 * s.fbm(460, 90, 4, 1) + .005 * s.grain; stops = [(0, '1d3f66'), (.16, '2f5a80'), (.40, '8fa39c'), (.56, 'dccda2'), (.74, 'd6c79e'), (.92, 'b5b493'), (1.1, '9ba59c')]
    sky = np.stack([np.interp(t, [q[0] for q in stops], [rgb(q[1])[k] for q in stops]) for k in range(3)], -1).astype(f); sky = s.wear(sky)
    red = hills.sun(CX + 176 * P, LINE - 146 * P, 35 * P); fc, fa = hills.mountain(s, P, CX, LINE)
    # ---- rock, with the light of the gold in it
    edge = LINE + 4 * P + 10 * P * np.sin(s.x / (74 * P) + .8) + 5 * P * s.fbm(12, 60 * P); solid = s.y > edge; sd = EDT(solid) - EDT(~solid)
    gx, gy, r = CX, LINE + 150 * P, random.Random(5); size = 172 * P
    kd, kw = glyphs('金脈', FONT, size, 0, 0, 4 * P); word = Art().fill(kd, 'gold', 1.6); placed = Art().add(word, gx - kw / 2, gy + size * .375)
    vein = Art(); L0, R0 = gx - kw / 2, gx + kw / 2
    at = lambda x, y: (gx + (x - 480) * P, gy + (y - 630) * P)                      # where each run leaves a stroke
    for p, ang, L, w, d in ((at(352, 622), math.pi - .3, 400, 10, math.pi - .02), (at(618, 590), -.12, 400, 10, .10), (at(356, 696), 1.95, 330, 9, 1.75), (at(604, 688), 1.2, 360, 10, 1.35), (at(486, 692), 1.6, 84, 5, 1.55), (at(376, 592), math.pi + .5, 200, 6, math.pi + .15), (at(632, 690), .7, 280, 7, .75), (at(338, 700), 2.5, 260, 6.5, 2.4), (at(500, 566), -1.7, 84, 7, -1.5)): crack(vein, p, ang, L * P, w * P, r, d)
    glowmask = blur(np.maximum(raster(placed, (W, H), PAL)[..., 3], raster(vein, (W, H), PAL)[..., 3] * .9), 26 * P); near_gold = np.clip(glowmask * 1.05, 0, 1) * .17
    top_light = .30 * np.exp(-np.clip(sd, 0, None) / (17 * P)); L = np.maximum(near_gold + .012, top_light * solid)
    rock = s.strata(L, CLAY, 410); fk, fa_, fl = s.lip(sd, np.maximum(L, top_light)); rock = mix(mix(rock, fk, fa_), INK, fl * .9); rock = mix(rock, INK, near(np.abs(sd), 2.2 * P)); deep = smooth(s.y, LINE + 300 * P, H) * .35; rock = mix(rock, rgb('0f2040'), deep); rock = s.wear(rock, .8); ra = np.clip(sd + 2 * P, 0, 1).astype(f)
    # ---- a lit cave for her to stand in, only shown on tall screens
    X_, Y_ = (s.x - CX) / P, (s.y - LINE) / P; box = lambda x0, x1, y0, y1, k: np.hypot(np.maximum(np.maximum(x0 - X_, X_ - x1), 0), np.maximum(np.maximum(y0 - Y_, Y_ - y1), 0)) - k + 1.6 * s.fbm(77, 40 * P)
    d = np.minimum(np.minimum(box(-104, 78, 352, 406, 20), box(40, 134, 384, 406, 20)), box(-138, -70, 380, 406, 20)); inside = d < 0; cd = EDT(~inside) - EDT(inside); hx, hy = 26, 398
    LL = np.clip(1 - np.hypot(X_ - hx, (Y_ - hy) * 1.15) / 190, 0, 1) ** 1.25 * .95; shade = np.exp(-np.clip(cd, 0, None) / P / 30); LL = np.where(inside, LL, LL * shade * .92)
    back = s.strata(LL, CAVE, 450, .85, .36); near_rock = s.strata(np.maximum(LL, near_gold), CLAY, 410); fk, fb, fl = s.lip(cd, LL, 9); near_rock = mix(mix(near_rock, fk, fb), INK, fl * .9)
    cave = np.where(inside[..., None], back, near_rock); cave = mix(cave, INK, near(np.abs(cd), 1.7 * P)); cave = s.wear(cave, .8); ca = 1 - smooth(np.hypot(X_ / 1.35, Y_ - 396), 92, 150)
    # ---- mist, cedars and roofs, each on a strip that repeats
    def strip(name, k, up, down, art, haze=None, fade=0, **motion):
        tile = Sheet(k * P, (up + down) * P, 56 * P); c, a, _ = tile.draw(art(up * P), 0, ox=1); c = c if haze is None else mix(c, rgb(haze[0]) * a[..., None], smooth(tile.y, (up - haze[1]) * P, (up - haze[2]) * P) * haze[3])
        if fade: thin = 1 - smooth(tile.y, (up + down - fade) * P, (up + down - 1) * P); c, a = c * thin[..., None], a * thin
        save(out / f'{name}.png', c, a, premultiplied=True); layers[name] = dict(file=f'{name}.png', frame=[0, 480 - up, k, up + down], repeats=True, **motion)
    strip('title_mist_far', 1100, 200, 0, lambda y: hills.mist(1100, [(60, 118, 250, 9, 'foam'), (130, 106, 330, 8, 'foam'), (610, 176, 190, 7, 'foam'), (660, 166, 260, 6, 'foam'), (840, 92, 200, 8, 'foam')], P, y), drift=[3, 0])
    strip('title_mist_near', 1300, 110, 0, lambda y: hills.mist(1300, [(20, 62, 380, 10, 'foam'), (150, 49, 420, 12, 'foam'), (640, 70, 260, 8, 'foam'), (700, 55, 430, 12, 'foam'), (1060, 42, 260, 9, 'foam')], P, y), drift=[-5, 0])
    wavy = lambda w, *q: lambda x: sum(h * math.sin(2 * math.pi * n * x / w + o) for h, n, o in q[1:]) + q[0]
    strip('title_ridge_far', 1180, 90, 10, lambda y: hills.ridge(1180, P, y, wavy(1180, 26, (9, 2, .6), (4, 5, 2)), 120, 3, 'ridge2', 24), haze=('a9b2a2', 34, 4, .55))
    strip('title_ridge_near', 1340, 80, 40, lambda y: hills.ridge(1340, P, y, wavy(1340, 9, (5, 3, 1.4), (2, 7, .4)), 105, 8, 'ridge', 27), fade=24)
    roofs, lit = hills.village(P, LINE); roofs = Art().add(roofs, CX - 128 * P, 0); lit = Art().add(lit, CX - 128 * P, 0)
    flock = hills.birds(P, 480 - 152, 480 - 170, [(0, 0, .8), (17, 6, .66), (31, 14, .56), (-15, 9, .62), (-27, 19, .5)])
    # ---- save
    save(out / 'title_sky.jpg', sky[:LINE + 60 * P:1], quality=90); layers['title_sky'] = dict(file='title_sky.jpg', frame=[0, 0, 960, 540])
    c, a, _ = s.draw(red, .87 * P); put('title_sun', c, a); put('title_fuji', fc, fa); c, a, _ = s.draw(flock, 0); put('title_birds', c, a, bob=[26, 5, 31])
    c, a, _ = s.draw(roofs, 0); w, wa, _ = s.draw(lit, 0); put('title_village', over(c, w, wa), np.maximum(a, wa)); put('title_windows', w, wa, blend='plusLighter', pulse=[0, .35, 3.7])
    save(out / 'title_rock.png', rock[LINE - 24 * P:], ra[LINE - 24 * P:]); layers['title_rock'] = dict(file='title_rock.png', frame=[0, 480 - 24, 960, 1130 - 456])
    put('title_cave', cave * ca[..., None], ca); vc, va = gold_of(s, vein, .87 * P); put('title_vein', vc, va)
    # the word: gold leaf with a lit upper edge
    wm = raster(placed, (W, H), PAL)[..., 3]; hi = np.clip(wm - np.pad(wm, ((3 * P, 0), (2 * P, 0)))[:-3 * P, :-2 * P], 0, 1); lo = np.clip(wm - np.pad(wm, ((0, 3 * P), (0, 2 * P)))[3 * P:, 2 * P:], 0, 1); g = mix(np.zeros((H, W, 3), f) + rgb('d8a640'), rgb('f0cc78'), smooth(gy - s.y, -70 * P, 70 * P) * .75); g = mix(g, rgb('a8742c'), lo); g = mix(g, rgb('fbeeba'), hi); fleck = smooth(s.noise(88, 5, 3, 1), 1.55, 2.1) * .35; g = mix(g, rgb('b98436'), fleck)
    ol = np.clip(raster(placed, (W, H), PAL, 'key', 2 * P), 0, 1); ol = np.maximum(ol, 0) * (1 - wm); wordc = g * wm[..., None] + INK * (ol * (1 - wm))[..., None]; worda = wm + ol * (1 - wm); put('title_word', wordc, worda, gleam=[1.4, 7])
    halo = np.clip(blur(wm, 9 * P) * .55 + blur(wm, 26 * P) * .55, 0, 1); q = 4; h2 = np.asarray(Image.fromarray(halo).resize((W // q, H // q), 2)); m = np.argwhere(h2 > .01); (y0, x0), (y1, x1) = m.min(0), m.max(0); 
    save(out / 'title_glow.png', np.zeros((*h2.shape, 3), f)[y0:y1, x0:x1] + rgb('f0b850'), h2[y0:y1, x0:x1]); layers['title_glow'] = dict(file='title_glow.png', frame=[int(round(v * q / P)) for v in (x0, y0, x1 - x0, y1 - y0)], blend='plusLighter', pulse=[.35, .6, 4.6])
    order = ['title_sky', 'title_sun', 'title_mist_far', 'title_birds', 'title_fuji', 'title_mist_near', 'title_ridge_far', 'title_rock', 'title_village', 'title_windows', 'title_ridge_near', 'title_cave', 'title_vein', 'title_glow', 'title_word']
    (out / 'title.json').write_text(json.dumps(dict(sheet=[960, 1130], line=480, centre=480, miner=dict(feet=[480 + 6, 480 + 427], height=62, faces='right'), order=order, layers={k: layers[k] for k in order}), indent=1))
if __name__ == '__main__': main(*sys.argv[1:])
