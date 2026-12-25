"""Plays the village at an hour and in weather, as a check on weather.py and to show how its pieces go together.

Usage: weather_play.py PARTSDIR NAME OUT.png|OUT.mp4 SECONDS X0 X1      NAME is one of the skies in skies.json; WIDTH and HEIGHT as in play.py
"""
from play import *
from play import sky as _sky
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..'); MOON = {'evening': 'moon', 'night': 'moon'}
class Village(Stage):
    def __init__(self, folder, name, y0=-5.3):
        super().__init__(folder + '/Village', 'street', y0=y0); J = json.load(open(ROOT + '/Assets/World/skies.json')); self.name = name; self.S = J['skies'][name]; self.fall = J['falling'].get(name); more = {k: json.load(open(f'{folder}/{k}/parts.json')) for k in ('Weather', 'VillageSnow')}
        for k, d in more.items():
            for n, p in d['parts'].items(): self.parts[n] = {**p, 'files': {a: f'../{k}/{b}' for a, b in p['files'].items()}}
        W, N = more['Weather']['scenes'], more['VillageSnow']['scenes']; L = [q for q in self.list if q.get('mended') in (None, True)]; keep = {id(q) for q in L}
        if name == 'snow': on = {q['over']: {**q, **({'parent': q['rides']} if 'rides' in q else {})} for q in N['street_snow']}; full = self.list; L = [x for i, q in enumerate(full) if id(q) in keep for x in ([q, on[i]] if i in on else [q])] + N['street_ground_snow']
        if name == 'rain': L += W['puddles']; L[4:4] = [dict(part=f'storm_cloud_{1 + i % 2}', x=i * 4.2, y=-4.3 - .4 * (i % 3), depth=.12, phase=0) for i in range(8)]
        if name in ('blossom', 'autumn'):
            T = W[{'blossom': 'cherry', 'autumn': 'maple'}[name]]; k = next(i for i, q in enumerate(L) if q['depth'] >= 1 and q['y'] > -.5); L = [q for q in L if not q['part'].startswith('pine')]; k = next(i for i, q in enumerate(L) if q['depth'] >= 1 and q['part'].endswith('_mended') and q['y'] > -.5); L = L[:k] + T + L[k:]
        if name == 'night': L[:0] = W['stars']
        if name not in MOON: s = {'dusk': ('sun', 11.4, -1.9), 'dawn': ('sun', 13.4, -1.5), 'day': ('sun_pale', 13.4, -4.4), 'blossom': ('sun_pale', 13.4, -4.4), 'autumn': ('sun_pale', 13.4, -4.2)}.get(name); L = ([dict(part=s[0], x=s[1], y=s[2], depth=0, phase=0)] if s else []) + [q for q in L if q['part'] != 'moon']
        self.list = L; self.tags = {q['tag']: q for q in L if 'tag' in q}; S = [(t, hexc(c)) for t, c in self.S['sky']]; base, self.g = _sky(self.w, self.h, y0); y = np.arange(self.h)[:, None] / self.ppt + y0; t = (y + 5.3) / 5.3 + .005 * self.g; self.back = np.stack([np.interp(t, [q[0] for q in S], [q[1][k] for q in S]) for k in range(3)], -1).astype(f); self.back[np.broadcast_to(y > 0, self.back.shape[:2])] = hexc('1b3354') * hexc(self.S['light']); r = np.random.default_rng(3); self.seeds = r.random((400, 5))
    def art(self, n):
        new = n not in self.img; A, fl = super().art(n)
        if new:
            q = next((q for q in self.list if q['part'] == n), None)
            if not (q is None or n in ('sun', 'sun_pale', 'moon', 'rain_1') or n.startswith(('stars', 'twinkle'))):
                far = q['depth'] < 1; a = A[..., 3:4]; g = np.minimum(A[..., 4:5], a); c = A[..., :3]; lit = c * hexc(self.S['far' if far else 'light']); l = self.S['lamps']; glow = c * (l + (1 - l) * hexc('c8c4b0') * hexc(self.S['light'])); c = np.where(a > 0, lit * (1 - g / np.maximum(a, 1e-4)) + glow * g / np.maximum(a, 1e-4), 0); h, k = self.S['haze']; k = k * (1 - q['depth']) if far else 0; A[..., :3] = c * (1 - k) + hexc(h) * a * k
        return self.img[n]
    def water(self, *a): return super().water(*a) * hexc(self.S['far'])
    def frame(self, back, cam, t):
        im = self.draw(self.back.copy(), cam, t); F = self.fall
        if not F: return im
        wide = self.w / self.ppt; high = self.h / self.ppt; n = int(F['count'] * wide / 8); keep = self.list; new = []
        for i in range(n):
            u, v, w, p, k = self.seeds[i % 400]; near_ = .7 + .6 * w; x = (u * (wide + 4) + F['right'] * near_ * t - cam * near_ + F.get('sway', 0) * math.sin(TAU * (t / (3 + 2 * p) + p))) % (wide + 4) - 2; y = (v * (high + 4) + F['down'] * near_ * t) % (high + 4) - 2; new.append(dict(part=F['parts'][int(k * len(F['parts']))], x=cam + x, y=self.y0 + y, depth=1, phase=0, scale=near_ * (.9 if self.name != 'rain' else 1), turn=F.get('lean', 0) + 360 * F['turns'] * math.sin(TAU * (t * .31 * near_ + p)) + (0 if self.name == 'rain' else 360 * p)))
        self.list = new
        try: return self.draw(im, cam, t)
        finally: self.list = keep
    def inverse(self, q, x, y, t):
        if 'turn' not in q: return super().inverse(q, x, y, t)
        a = math.radians(q['turn']); c, s = math.cos(a), math.sin(a); u, v = (x - q['x']) / q['scale'], (y - q['y']) / q['scale']; return u * c + v * s, -u * s + v * c
def _chunk(a):
    folder, name, i0, i1, n, x0, x1, out = a; cv2.setNumThreads(1); st = Village(folder, name); pap = paper(st.w, st.h, st.g); P = f'{out}.{i0}.mp4'
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{st.w}x{st.h}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'fast', '-crf', '18', '-pix_fmt', 'yuv420p', P], stdin=subprocess.PIPE)
    for i in range(i0, i1): e = float(smooth(np.float32(i / max(n - 1, 1)), 0, 1)); p.stdin.write(((st.frame(None, x0 + (x1 - x0) * e, i / FPS) * pap).clip(0, 1) * 255 + .5).astype('u1').tobytes())
    p.stdin.close(); p.wait(); return P
if __name__ == '__main__':
    folder, name, out, sec, x0, x1 = sys.argv[1:7]; sec, x0, x1 = float(sec), float(x0), float(x1)
    if out.endswith('.png'): st = Village(folder, name); cv2.imwrite(out, ((st.frame(None, x0, sec) * paper(st.w, st.h, st.g)).clip(0, 1) * 255 + .5).astype('u1')[..., ::-1])
    else:
        n = int(sec * FPS); c = np.linspace(0, n, 5).astype(int)
        with ProcessPoolExecutor(4) as ex: fs = list(ex.map(_chunk, [(folder, name, c[i], c[i + 1], n, x0, x1, out) for i in range(4)]))
        open(out + '.txt', 'w').write(''.join(f"file '{os.path.abspath(q)}'\n" for q in fs)); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', out + '.txt', '-c', 'copy', '-movflags', '+faststart', out], check=True); [os.remove(q) for q in fs + [out + '.txt']]
