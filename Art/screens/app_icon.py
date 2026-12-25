"""The app icon. Usage: app_icon.py OUTDIR

A mountain with a vein of gold running down through it, under the crest of the great wave. Drawn at 1024, with a dark and a
tinted version for the Home Screen, and the separate layers in case they are wanted for Icon Composer.
"""
from ink import *
from sea import great_wave_parts
import scene
from title import crack
S = 1024
def peak(x): return 300 + max(abs(x - 560) - 34, 0) ** .86 * 1.62
def main(out):
    out = Path(out); s = Sheet(S, S, 300); r = random.Random(11)
    t = s.y / S + .012 * s.fbm(460, 120, 4, 1) + .005 * s.grain; stops = [(0, '1d3f66'), (.10, '3c6a8c'), (.30, 'c4bb98'), (.46, 'ead2a0'), (.8, 'd6c79e')]
    sky = np.stack([np.interp(t, [q[0] for q in stops], [rgb(q[1])[k] for q in stops]) for k in range(3)], -1).astype(f)
    sun = Art().ell(806, 236, 92, 92, 'red')
    xs = np.linspace(-40, S + 40, 200); top = [(x, peak(x) + 7 * math.sin(x / 31)) for x in xs]; hill = Art().poly(top + [(S + 40, S + 40), (-40, S + 40)], 'dark', 2.2)
    n = 11; a0, a1 = 372, 748; snow = [(x, peak(x) + 7 * math.sin(x / 31)) for x in np.linspace(a0, a1, 60)]; low = []
    for i in range(n + 1): x = a0 + (a1 - a0) * i / n; m = 1 - abs(i / n - .5) * 2; low += [(x, peak(x) + (22 + 40 * m if 0 < i < n else 4)), (x + (a1 - a0) / n / 2, peak(x + 17) + (50 + 110 * m) * r.uniform(.8, 1.2))]
    cap = Art().poly(snow + low[:-1][::-1], 'snow', 1.6)
    def rough(p, w, k):
        """A run broken into short uneven edges, the way leaf fills a crack."""
        p, w = np.array(p, float), np.array(w, float); u = np.linspace(0, len(p) - 1, (len(p) - 1) * 4 + 1); q = np.stack([np.interp(u, range(len(p)), p[:, i]) for i in (0, 1)], 1); v = np.interp(u, range(len(p)), w); j = np.array([r.uniform(-1, 1) for _ in u]); q[:, 0] += j * v * .16 * k; return q, v * [r.uniform(.82, 1.16) for _ in u]
    gold = Art(); main_run = [(562, 292), (540, 372), (592, 452), (548, 548), (598, 640), (560, 742), (600, 842), (572, 950), (590, 1060)]; w = [16, 40, 50, 58, 64, 70, 78, 86, 92]
    for i, ang, L, q in ((3, 2.5, 280, 34), (4, .55, 330, 38), (5, 2.35, 420, 46), (6, .75, 360, 46), (7, 2.75, 420, 46), (2, .7, 170, 22)):
        p = np.array(main_run[i], float); pts = [p]; k = ang
        for _ in range(5): k = ang + r.uniform(-.55, .55); pts.append(pts[-1] + L / 5 * np.array([math.cos(k), math.sin(k)]))
        j = pts[2]; b = [j]; e = ang + (.8 if ang < 1.5 else -.8)
        for _ in range(3): b.append(b[-1] + L / 9 * np.array([math.cos(e + r.uniform(-.3, .3)), math.sin(e)]))
        gold.fill(taper(b, [q * .6, q * .45, q * .3, 2]), 'gold', 1.5); c, v = rough(pts, q * np.array([1, .95, .8, .62, .4, .06]), .8); gold.fill(taper(c, v), 'gold', 1.5); gold.fill(taper(c - v[:, None] * [0, .2], v * .24), 'gold1', 0)
    q, v = rough(main_run, w, 1); gold.fill(taper(q, v), 'gold', 1.5); gold.fill(taper(q - v[:, None] * [.20, 0], v * .24), 'gold1', 0)
    wave = Art(); K = .86; [wave.add(a, -470, 1010 - scene.GROUND * K, K) for _, a, _ in great_wave_parts()]
    def make(dark):
        im = sky.copy() if not dark else mix(np.zeros((S, S, 3), f) + rgb('0c1a33'), rgb('23456c'), smooth(s.y, 0, S * .7)); sc, sa, _ = s.draw(sun, 5, ox=5, oy=3); im = over(im, sc * (rgb('f3e6c0') if dark else 1), sa) if not dark else mix(im, rgb('f3e6c0'), near(np.hypot(s.x - 806, s.y - 236), 88))
        hm = raster(hill, (S, S), PAL)[..., 3]; gm = raster(gold, (S, S), PAL)[..., 3] * hm; glow = np.clip(blur(gm, 46) * 1.5, 0, 1); L = .02 + .15 * glow + (0 if dark else .10 * np.exp(-np.clip(s.y - np.interp(s.x, xs, [q[1] for q in top]), 0, None) / 40))
        rock = s.strata(L, CLAY, 414, .62, .27); im = mix(im, rock, hm); k = raster(hill, (S, S), PAL, 'key', 4); im = mix(im, INK, k)
        c, a, _ = s.draw(cap, 5, ox=4, oy=2); im = over(im, c * (.82 if dark else 1), a)
        c, a, _ = s.draw(gold, 5, ox=2, oy=1); im = np.clip(im + (blur(gm, 16) * (1 - gm) * .30)[..., None] * rgb('f0b850') * hm[..., None], 0, 1); im = over(im, c, a)
        c, a, _ = s.draw(wave, 5, ox=4, oy=2); im = over(im, c * (.72 if dark else 1), a); return s.wear(im, .45, .3 * gm)
    im = make(False); save(out / 'AppIcon.png', im); d = make(True); save(out / 'AppIcon-Dark.png', d)
    g = d.mean(-1); save(out / 'AppIcon-Tinted.png', np.repeat(np.clip((g - .06) * 1.25, 0, 1)[..., None], 3, 2))
if __name__ == '__main__': main(*sys.argv[1:])
