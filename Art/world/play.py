"""Plays a scene of parts, to judge the movement and to show what each motion word means.

Usage: play.py PARTSDIR SCENE OUT.mp4|OUT.png SECONDS X0 X1 [Y0]   the camera slides from X0 to X1 (tiles, left edge)
"""
import json, math, sys, os, subprocess
from concurrent.futures import ProcessPoolExecutor
import cv2, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'styles'))
f = np.float32; TAU = math.tau; FPS = 30
def hexc(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], f) / 255
def smooth(a, lo, hi): t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def gust(x, t):
    """A push of wind that crosses the village about every eight seconds, from 0 to 1."""
    return sum(math.exp(-(((t * 3.2 - x + 40 + k * 26) % 52 - 26) / 2.2) ** 2) for k in (0,)) + .35 * math.exp(-(((t * 2.1 - x + 9) % 31 - 15) / 1.6) ** 2)

class Stage:
    def __init__(self, folder, scene, w=int(os.environ.get("WIDTH", 1344)), h=int(os.environ.get("HEIGHT", 1008)), ppt=168, y0=-5.3, props=None):
        d = json.load(open(folder + '/parts.json')); self.parts = d['parts']; self.list = d['scenes'][scene]; self.k = ppt / d['pixels_per_tile']; self.ppt = ppt; self.w, self.h, self.y0 = w, h, y0; self.tags = {p['tag']: p for p in self.list if 'tag' in p}; self.img = {}; self.dir = folder; self.home = d['home']
    def art(self, n):
        if n not in self.img:
            p = self.parts[n]; r = lambda q: cv2.imread(f"{self.dir}/{q}", cv2.IMREAD_UNCHANGED); c = r(p['files']['fill']).astype(f)[..., [2, 1, 0, 3]] / 255; k = r(p['files']['line']).astype(f)[..., None] / 255 * .95; g = r(p['files']['glow']).astype(f)[..., None] / 255 if 'glow' in p['files'] else c[..., 3:] * 0
            m = np.zeros_like(c); m[1:, 2:] = c[:-1, :-2]; m[1:, :2] = c[:-1, -2:] if p.get('repeats') else 0; c = m; a = c[..., 3:]; o = c[..., :3] * a; ink = hexc('14284a'); o = o * (1 - k) + ink * k; a = a + k * (1 - a); o = np.dstack([o, a, g] + ([k] if 'flow' in p['files'] else [])); self.img[n] = np.hstack([o, o[:, :1]]) if p.get('repeats') else o, (r(p['files']['flow'])[..., ::-1].astype(f) / 65535 if 'flow' in p['files'] else None)
        return self.img[n]
    def inverse(self, q, x, y, t):
        """World point back to the part's own space (tiles from its pivot, before mirroring)."""
        if 'parent' in q:
            m = self.tags[q['parent']]; px, py = self.inverse(m, x, y, t); s = m.get('scale', 1.) * (-1 if m.get('flip') else 1); x, y = m['x'] + px * s, m['y'] + py * abs(s)
        p = self.parts[q['part']]; ph = q['phase']; s = q.get('scale', 1.); u, v = x - q['x'], y - q['y']; wind = gust(q['x'], t) if p['gust'] else 0; M = p['motion']
        for m in M:
            if m['type'] == 'drift': d = m['speed'] * t; w = m['wrap']; u = u - (d % w if q.get('repeat') else (d + ph * 0) % w - (w if (q['x'] + d % w) > w - 6 else 0))
            if m['type'] == 'bob': u = u - m['x'] * math.sin(TAU * (t / m['period_x'] + ph)); v = v - m['y'] * math.sin(TAU * (t / m['period'] + ph + .25))
        u, v = u / s * (-1 if q.get('flip') else 1), v / s
        for m in M:
            if m['type'] in ('sway', 'spin'):
                a = math.radians(m['degrees'] * (math.sin(TAU * (t / m['period'] + ph)) * (.72 + .28 * math.sin(TAU * (t / m['period'] / 3.7 + ph * 5))) + 1.7 * wind * math.cos(1.1 * t * TAU / m['period']) ** 2) if m['type'] == 'sway' else m['speed'] * t); c, z = math.cos(a), math.sin(a); u, v = u * c + v * z, -u * z + v * c
            if m['type'] == 'squash': e = .5 + .5 * math.sin(TAU * (t / m['period'] + ph)); X, Y = (m[k][0] * (1 - e) + m[k][1] * e for k in 'xy'); u, v = u / X, v / (Y if abs(Y) > .08 else math.copysign(.08, Y))
            if m['type'] == 'bend':
                size = p['size'][0 if m['axis'] == 'x' else 1]; l = np.clip(np.abs(u if m['axis'] == 'x' else v) / size, 0, 1.2); d = m['amount'] / s * l ** m['power'] * (np.sin(TAU * (t / m['period'] + ph - m['ripple'] * l)) + .35 * np.sin(TAU * (t / m['period'] * 2.3 + ph * 3 - m['ripple'] * l)) + 1.9 * wind)
                if m['axis'] == 'x': v = v - d
                else: u = u - d * (-1 if q.get('flip') else 1)
        return u, v
    def frame(self, back, cam, t): return self.draw(back.copy(), cam, t)
    def draw(self, im, cam, t, tint=None):
        y0 = self.y0
        for q in self.list:
            p = self.parts[q['part']]; A, fl = self.art(q['part']); H, W = A.shape[:2]; s = q.get('scale', 1.); r = max(p['size']) * s * 1.25 + .5; dx = (cam + self.w / self.ppt / 2 - self.home) * q['depth'] + self.home - self.w / self.ppt / 2; ax, ay = q['x'] - dx, q['y']; c = math.hypot(*p['size']) * s * 1.15 + .35
            if q.get('repeat'): X0, X1 = 0, self.w
            else:
                D = [m for m in p['motion'] if m['type'] == 'drift']; k = 0
                if D or 'parent' in q:
                    e = q
                    while 'parent' in e: e = self.tags[e['parent']]
                    c += abs(q['x'] - e['x']) * .1
                    for m in self.parts[e['part']]['motion']:
                        if m['type'] == 'drift': d = m['speed'] * t % m['wrap']; k += d - (m['wrap'] if e['x'] + d > m['wrap'] - 6 else 0)
                X0, X1 = int((ax + k - c) * self.ppt), int((ax + k + c) * self.ppt) + 1
            Y0, Y1 = int((ay - c - y0) * self.ppt), int((ay + c - y0) * self.ppt) + 1; X0, X1, Y0, Y1 = max(X0, 0), min(X1, self.w), max(Y0, 0), min(Y1, self.h if q['depth'] >= 1 else int(-y0 * self.ppt) if y0 < 0 else self.h)
            if X1 <= X0 or Y1 <= Y0: continue
            y, x = np.mgrid[Y0:Y1, X0:X1].astype(f); u, v = self.inverse(q, (x + .5) / self.ppt + dx, (y + .5) / self.ppt + y0, t); mx = u * 168 + p['pivot'][0] * W - .5; my = v * 168 + p['pivot'][1] * H - .5
            if q.get('repeat'): mx = np.mod(mx, W - 1)
            mx, my = mx.astype(f), my.astype(f); B = cv2.remap(A, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT); a = B[..., 3:4]; o = B[..., :3]
            if fl is not None: F = cv2.remap(fl, mx, my, cv2.INTER_LINEAR); o = self.water(F[..., 0], F[..., 1], next(m for m in p['motion'] if m['type'] == 'flow'), t) * a; o = o * (1 - B[..., 5:6]) + hexc('14284a') * B[..., 5:6]
            if tint is not None and q['depth'] >= 1: g = np.minimum(B[..., 4:5], a); o = o * tint[Y0:Y1, X0:X1] * (1 - g) + o * g
            im[Y0:Y1, X0:X1] = im[Y0:Y1, X0:X1] * (1 - a) + o
        return im
    def water(self, s, u, m, t):
        """Bands that climb the wave: across it by s, narrowing toward the tip as u nears 1."""
        q = s * m['bands'] - t * m['speed'] + m.get('wobble', .22) * np.sin(TAU * (u * m.get('waves', 1.3) - t * m.get('run', .09))) + m.get('rough', 0) * np.sin(TAU * (u * m.get('waves', 1.3) * 2.6 + s * 1.7 - t * m.get('run', .09) * 1.6)); i = np.floor(q); g = q - i; w = .74 + .16 * np.sin(i * 2.3 + TAU * (u * .8 - t * .06)); e = np.minimum(np.abs(g - w), np.minimum(g, 1 - g)); dq = np.maximum(np.hypot(cv2.Sobel(q, cv2.CV_32F, 1, 0, ksize=3) / 8, cv2.Sobel(q, cv2.CV_32F, 0, 1, ksize=3) / 8), 1e-4)
        K = [hexc(h) for h in m.get('colors', ['1d3f68', '44708f', '93b0b0'])]; c = np.where((np.mod(i, 3) == 1)[..., None], K[2], K[1]); a = np.clip((w - g) / dq + .5, 0, 1)[..., None]; a = a * ((s > .045) & (s < .955))[..., None]; c = c * a + K[0] * (1 - a); k = np.clip(1.1 - e / dq, 0, 1)[..., None] * ((s > .03) & (s < .965))[..., None] * (1 - smooth(u, .86, .97))[..., None] * .95; return c * (1 - k) + hexc('14284a') * k

def sky(w, h, y0, ppt=168):
    from scipy.ndimage import gaussian_filter as G
    r = np.random.default_rng(5); y = np.arange(h)[:, None] / ppt + y0; n = G(r.standard_normal((h, w)).astype(f), (12, 160)); n /= n.std(); x = np.arange(w)[None]; g = np.sin((y * ppt + 26 * n) / 5.6); t = (y + 5.3) / 5.3 + .012 * n + .005 * g
    S = [(0, '234a70'), (.07, '3c6484'), (.24, 'a9b2a0'), (.36, 'dccda2'), (.55, 'd6c79e'), (.74, '9ba59c'), (.90, '5f7a88'), (1, '5f7a88')]; c = np.stack([np.interp(t, [q[0] for q in S], [hexc(q[1])[k] for q in S]) for k in range(3)], -1).astype(f); c[np.broadcast_to(y > 0, (h, w))] = hexc('1b3354'); return c, g.astype(f)
def paper(w, h, g):
    """Wear that stays still on the screen: fibre, toned edges, a few spots."""
    from scipy.ndimage import gaussian_filter as G
    r = np.random.default_rng(9); n = G(r.standard_normal((h, w)).astype(f), 1.2); n /= n.std(); m = (1 + .028 * g + .024 * n)[..., None]; y, x = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / 168; a = (.35 + .4 * (1 - smooth(e, 0, .8)))[..., None]; return m * (1 - a + a * hexc('e6cc9c'))
def _chunk(a):
    folder, scene, i0, i1, n, x0, x1, out, y0 = a; st = Stage(folder, scene, y0=y0); back, g = sky(st.w, st.h, y0); pap = paper(st.w, st.h, g); cv2.setNumThreads(1); P = f'{out}.{i0}.mp4'
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{st.w}x{st.h}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'fast', '-crf', '17', '-pix_fmt', 'yuv420p', P], stdin=subprocess.PIPE)
    for i in range(i0, i1): e = smooth(np.float32(i / max(n - 1, 1)), 0, 1); im = st.frame(back, x0 + (x1 - x0) * float(e), i / FPS) * pap; p.stdin.write((im.clip(0, 1) * 255 + .5).astype('u1').tobytes())
    p.stdin.close(); p.wait(); return P
if __name__ == '__main__':
    folder, scene, out, sec, x0, x1 = sys.argv[1:7]; sec, x0, x1 = float(sec), float(x0), float(x1); y0 = float(sys.argv[7]) if len(sys.argv) > 7 else -5.3
    if out.endswith('.png'): st = Stage(folder, scene, y0=y0); b, g = sky(st.w, st.h, y0); im = st.frame(b, x0, sec) * paper(st.w, st.h, g); cv2.imwrite(out, (im.clip(0, 1) * 255)[..., ::-1])
    else:
        n = int(sec * FPS); c = np.linspace(0, n, 5).astype(int)
        with ProcessPoolExecutor(4) as ex: fs = list(ex.map(_chunk, [(folder, scene, c[i], c[i + 1], n, x0, x1, out, y0) for i in range(4)]))
        open(out + '.txt', 'w').write(''.join(f"file '{os.path.abspath(q)}'\n" for q in fs)); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', out + '.txt', '-c', 'copy', '-movflags', '+faststart', out], check=True); [os.remove(q) for q in fs + [out + '.txt']]
