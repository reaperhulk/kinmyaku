"""Plays an underground room: ground, foam, lamplight and parts together, as a check on the art.

Usage: cave.py PARTSDIR GROUNDDIR SCENE OUT.mp4|OUT.png SECONDS X0 X1 Y0      WIDTH=1344 and HEIGHT=1008 pixels, 168 to a tile
"""
from play import *
from play import _chunk
from sheet import pick
from scipy.ndimage import distance_transform_edt as EDT, map_coordinates, gaussian_filter as G
from PIL import Image
FAR = dict(nursery=('5f8c9c', '8faea8'), the_seam=('2c3464', 'd8b070'), edge_of_the_sea=('1e4870', 'a4c4b4'), red_earth=('a85a48', 'f0c080'), rose_city=('a8685e', 'f0d0a0'), cedar_roots=('5f8c9c', '8faea8'), fire_and_ice=('234a70', 'a9c4b8'))
MAPS = dict(nursery=dict(kinds=dict(s='soil', c='clay', t='stone', h='hard', B='stone'), walls=('wall1', 'wall2'), split=99), the_seam=dict(kinds=dict(s='seamrock', c='seamrock', t='seamrock', h='seamrock', B='seamrock'), walls=('seamwall', 'seamwall'), split=8), edge_of_the_sea=dict(kinds=dict(s='mossbank', c='causeway', t='limestone', h='causeway', B='mosaic'), walls=('seawall', 'grottowall'), split=8), red_earth=dict(kinds=dict(s='redearth', c='redearth', t='fossil', h='opal', B='baobab'), walls=('redwall', 'rootwall'), split=8), rose_city=dict(kinds=dict(s='sand', c='rose', t='zellige', h='rose', B='zellige'), walls=('rosewall', 'tombwall'), split=8), fire_and_ice=dict(kinds=dict(s='snow', c='ice', t='basalt', h='ember', B='basalt'), walls=('icewall', 'basaltwall'), split=8), cedar_roots=dict(kinds=dict(s='soil', c='clay', t='stone', h='hard', B='stone'), walls=('wall1', 'wall2'), split=7))
LAMPS = [('moon_light', 0, 0, 3.6, .8), ('paper_star_lamp', 0, .75, 4.2, .95), ('great_bowl', 0, -2.4, 5.6, .8), ('great_bowl_4', 0, -1.6, 5.2, .8), ('gold_lantern', 0, .7, 4.6, .9), ('pillar_flame', 0, -.2, 3.4, .6), ('gold_fall', 0, 2, 4, .6), ('ship_lantern', 0, .55, 5, .95), ('jellyfish', 0, .1, 2.2, .4), ('lighthouse', 0, -2.6, 4, .7), ('cottage', 0, -.4, 2.8, .5), ('diving_bell', 0, -.6, 3, .55), ('miner_lamp', 0, .5, 4.8, .95), ('sun_disc_lit', 0, -.4, 3.4, .7), ('mirror_lamp', 0, -.5, 4, .8), ('opal_big', 0, -.4, 2.0, .34), ('dugout', 0, -.5, 3, .5), ('lantern_hung', 0, .82, 5.2, .95), ('stone_lantern', 0, -.80, 2.4, .5), ('mushroom_glow', 0, -.3, 1.5, .26), ('lantern_big', 0, .7, 5, .95), ('brass_lamp_1', 0, .8, 5, .95), ('brass_lamp_2', 0, .75, 4.6, .9), ('brass_lamp_3', 0, .7, 3.6, .7), ('treasury', 0, -.5, 2.2, .5), ('ice_lantern', 0, -.25, 5.2, .95), ('turf_house', 0, -.4, 3, .5), ('lava_fall', 0, 1.2, 5.4, .95), ('steam_vent', 0, -.8, 2.6, .5)]

ROOMS = dict(nursery=['s' * 24] * 3 + ['s' * 6 + '.' * 7 + 's' * 11] * 4 + ['c' * 24] * 6, the_seam=['s' * 30] * 3 + ['.' * 30] * 8 + ['s' * 30] * 5)       # rooms with a shape of their own; the others use the test map

OPEN = float(os.environ.get('OPEN', 0))      # OPEN=1 takes the wall away in the middle of large rooms, to show the backdrop of BACK

class Room(Stage):
    def __init__(self, folder, ground, scene, rows, x0, x1, y0, lamp=None):
        super().__init__(folder, scene, y0=y0); self.M = json.load(open(ground + '/materials.json')); mp = MAPS[scene]; self.scene = scene; self.ox, self.lamp = min(x0, x1) - .5, lamp
        W, H = int((abs(x1 - x0) + 1) * 168) + self.w, self.h; y, x = np.mgrid[0:H, 0:W].astype(f); wx, wy = x / 168 + self.ox, y / 168 + y0; g = np.array([list(r) for r in rows]); r = np.random.default_rng(3); n = lambda s: (lambda a: a / a.std())(G(r.standard_normal((H, W)).astype(f), s))
        cx, cy = np.clip(np.floor(wx).astype(int), 0, g.shape[1] - 1), np.clip(np.floor(wy + 1).astype(int), 0, g.shape[0] - 1); q = 3; so = (g != '.')[cy, cx].astype(f); solid = cv2.resize(G(so[::q, ::q], 168 * .13 / q), (W, H)) + .05 * n(20) > .5; self.sd = ((EDT(solid) - EDT(~solid)) / 168).astype(f)
        tex = {k: np.asarray(Image.open(f'{ground}/{k}.png')).astype(f) / 255 for k in {*mp['kinds'].values(), *mp['walls']}}; tx, ty = np.round(wx * 1024 / 6).astype(int) % 1024, np.round((wy + 60) * 1024 / 6).astype(int) % 1024
        split = wy + .12 * n(60) > mp['split']; ks = sorted(set(mp['kinds'].values())); near_ = np.stack([G(np.isin(g, [c for c in mp['kinds'] if mp['kinds'][c] == k])[cy, cx][::6, ::6].astype(f), 168 * .4 / 6) for k in ks]); near_ = np.stack([cv2.resize(a, (W, H)) for a in near_]) + np.stack([n(28) * .05 for _ in ks]); which = near_.argmax(0)
        self.mats = [(self.M[k], tex[k][ty, tx], solid & (which == i)) for i, k in enumerate(ks)] + [(self.M[k], tex[k][ty, tx], ~solid & (split == bool(i))) for i, k in enumerate(mp['walls'])]; e = (np.abs(np.diff(which, axis=0, prepend=which[:1])) + np.abs(np.diff(which, axis=1, prepend=which[:, :1])) > 0) & solid; self.join = np.clip(G(e.astype(f), 1.2) * 3, 0, 1)
        c = np.argwhere(np.abs(self.sd * 168 - 3) < 1.1); c = c[r.permutation(len(c))]; c = c[np.unique(c // 19, axis=0, return_index=True)[1]]; from scipy.spatial import cKDTree; b = (self.sd > -.02) & (self.sd < .22); d, i = cKDTree(c).query(np.argwhere(b), k=5); R = r.uniform(6, 17, len(c)); L = np.full((H, W), -9, f); L[b] = (R[i] - d).max(1); self.foam = np.maximum(L, 7 - self.sd * 168) * solid - 9 * ~solid; self.solid = solid; self.wob = n(34) * .02; self.W = W
        a = n(1.2) * .7 + n((3, 60)) * .8; self.wear = smooth(a + 1.2 * smooth(n(150), -.5, 1.4), 1.3, 3.1) * .22
        # openings in the wall, where the far caves show through
        o = n((130, 150)) - .9 * smooth(-self.sd, 1.1, .2); self.hole = (o + 9 * OPEN * smooth(-self.sd, .55, .75) > .45) & (self.sd < -.42); self.holed = (EDT(self.hole) - EDT(~self.hole)).astype(f)
        self.sky = FAR[scene]
        d2 = os.environ.get('BACK') or f"{os.path.dirname(os.path.abspath(folder))}/Back{scene.title().replace('_', '')}"
        if os.path.exists(d2):                                      # the distance, written by backdrops.py
            b = json.load(open(d2 + '/parts.json')); self.dir2 = d2; self.sky = [c[1:] for c in b['sky']]; self.back = Stage(self.dir2, next(iter(b['scenes'])), y0=y0 - float(os.environ.get('BACKY', 0))); self.list = [p for p in self.list if p['depth'] >= 1]
        self.lights = []; occ = solid[::12, ::12].astype(f); oy, ox = np.mgrid[0:occ.shape[0], 0:occ.shape[1]].astype(f)
        src = [(p['x'] + dx, p['y'] + dy * p.get('scale', 1), rad, I, p['phase']) for p in self.list for n_, dx, dy, rad, I in LAMPS if p['part'] == n_] + ([lamp + (0,)] if lamp else [])
        for lx, ly, rad, I, ph in src:
            px, py = (lx - self.ox) * 14, (ly - y0) * 14
            if not (-60 < px < occ.shape[1] + 60 and -60 < py < occ.shape[0] + 60): continue
            d = np.hypot(ox - px, oy - py) / 14; acc = sum(map_coordinates(occ, [py + (oy - py) * t, px + (ox - px) * t], order=1, mode='nearest') for t in (np.arange(40) + .5) / 40); self.lights.append((G(np.exp(-np.maximum(acc / 40 * d - .3, 0) * 2.1), 1.2) * np.clip(1 - d / rad, 0, 1) ** 1.25 * I, ph))
    def light(self, x0, t):
        """Lamps sway, so their light slides a little; it never blinks."""
        y, x = np.mgrid[0:self.h, 0:self.w].astype(f); L = 0
        for A, ph in self.lights: s = .05 * math.sin(TAU * (t / 4.4 + ph)); L = np.maximum(L, cv2.remap(A.astype(f), (x + x0 - s * (y - 200) * .25) / 12, y / 12, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE) * (1 + .03 * math.sin(t * 2.1 + ph * 9)))
        return L
    def frame(self, back, cam, t):
        x0 = int(round((cam - self.ox) * 168)); c = slice(x0, x0 + self.w); L = np.clip(self.light(x0, t) + self.wob[:, c] * .8, 0, 1); B = [np.clip((L - s) / .012 + .5, 0, 1) for s in (.055, .19, .46)]; im = np.zeros((self.h, self.w, 3), f); hole = np.clip(self.holed[:, c] + .5, 0, 1)
        far = np.zeros_like(im) + hexc(self.sky[0]); v = np.linspace(0, 1, self.h)[:, None, None]; far = far * (1 - v) + hexc(self.sky[1]) * v; far = self.back.draw(far, cam, t) if hasattr(self, 'back') else far; self.sub = [p for p in self.list if p['depth'] < 1]; far = self.sprites(far, cam, t, None, self.sub)
        for m, T, w in self.mats:
            w = w[:, c]
            if not w.any(): continue
            ys = np.flatnonzero(w.any(1)); a, b = ys[0], ys[-1] + 1; S = (slice(a, b),); im[a:b] += self.ink(m, T[a:b, c], L[a:b], t) * w[a:b, :, None]
        near_h = np.clip(1.6 - np.abs(self.holed[:, c] + 3) / 2, 0, 1); shade = np.clip((-self.holed[:, c] - 1) / 9, 0, 1); dark = B[0][..., None]; ink = hexc('41658a') * (1 - dark) + hexc('14284a') * dark
        im = im * (.72 + .28 * np.maximum(shade, self.solid[:, c]))[..., None]; im = im * (1 - hole[..., None]) + far * hole[..., None]; im = im * (1 - near_h[..., None] * .8) + ink * near_h[..., None] * .8
        j = self.join[:, c, None] * .8; im = im * (1 - j) + ink * j; fo = self.foam[:, c]; a = (np.clip(fo + .5, 0, 1) * B[1])[..., None]; q = (np.clip(1.6 - np.abs(fo), 0, 1) * B[1])[..., None]; fc = hexc('9fb8b2') * (1 - B[2][..., None]) + hexc('ead9b0') * B[2][..., None]; im = im * (1 - a) + fc * a; im = im * (1 - q) + ink * q
        k = np.clip(2.6 - np.abs(self.sd[:, c] * 168), 0, 1)[..., None]; im = im * (1 - k) + hexc('0f2040') * k; w = self.wear[:, c, None] * (.3 + .7 * im.mean(-1, keepdims=True) ** .6); im = im * (1 - w) + hexc('ead9b0') * w
        tint = np.zeros_like(im) + np.array((.40, .50, .66), f)
        for v, b in zip(((.62, .70, .80), (.94, .92, .86), (1.02, .99, .92)), B): tint = tint * (1 - b[..., None]) + np.array(v, f) * b[..., None]
        return self.sprites(im, cam, t, tint, [p for p in self.list if p['depth'] >= 1])
    def ink(self, m, T, L, t):
        line, form, sec = T[..., 0], T[..., 1], T[..., 2]; a, b = np.clip(1 - 2 * form, 0, 1)[..., None], np.clip(2 * form - 1, 0, 1)[..., None]; P = lambda inks, L: self.pick(inks, L); three = lambda i: P(i, L) * (1 - a - b) + P(i, L * .52) * a + P(i, L * 1.7 + .01) * b; c = three(m['inks'])
        if m['second']: s = P(m['second'], np.maximum(L, .1) * 1.6) if m['glow'] else three(m['second']); c = c * (1 - sec[..., None]) + s * sec[..., None]
        d = np.clip((L - .055) / .012 + .5, 0, 1)[..., None]; k = hexc('41658a') * (1 - d) + hexc('14284a') * d; q = line[..., None] * (.60 + .32 * d); return c * (1 - q) + k * q
    @staticmethod
    def pick(inks, L):
        o = np.zeros(L.shape + (3,), f) + hexc(inks[0])
        for s, c in zip((.055, .19, .46), inks[1:]): m = np.clip((L - s) / .012 + .5, 0, 1)[..., None]; o = o * (1 - m) + hexc(c) * m
        return o
    def sprites(self, im, cam, t, tint, parts):
        keep, self.list = self.list, parts
        try: return self.draw(im, cam, t, tint)
        finally: self.list = keep

def _job(a):
    A, i0, i1, n, x0, x1, out = a; cv2.setNumThreads(1); st = Room(*A[:3], A[3], x0, x1, A[4], A[5]); g = np.sin((np.arange(st.h)[:, None] + 26 * G(np.random.default_rng(1).standard_normal((st.h, st.w)), (12, 160)) * 60) / 5.6).astype(f); pap = paper(st.w, st.h, g); P = f'{out}.{i0}.mp4'
    if out.endswith('.png'): cv2.imwrite(out, ((st.frame(None, x0, i0 / FPS) * pap).clip(0, 1) * 255 + .5).astype('u1')[..., ::-1]); return out
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{st.w}x{st.h}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'fast', '-crf', '17', '-pix_fmt', 'yuv420p', P], stdin=subprocess.PIPE)
    for i in range(i0, i1): e = float(smooth(np.float32(i / max(n - 1, 1)), 0, 1)); p.stdin.write(((st.frame(None, x0 + (x1 - x0) * e, i / FPS) * pap).clip(0, 1) * 255 + .5).astype('u1').tobytes())
    p.stdin.close(); p.wait(); return P
if __name__ == '__main__':
    from scene import ROWS
    folder, ground, scene, out, sec, x0, x1, y0 = sys.argv[1:9]; sec, x0, x1, y0 = map(float, (sec, x0, x1, y0)); A = (folder, ground, scene, ROOMS.get(scene, ROWS), y0, None)
    if out.endswith('.png'): _job((A, int(sec * FPS), 0, 1, x0, x1, out))
    else:
        n = int(sec * FPS); c = np.linspace(0, n, 5).astype(int)
        with ProcessPoolExecutor(4) as ex: fs = list(ex.map(_job, [(A, c[i], c[i + 1], n, x0, x1, out) for i in range(4)]))
        open(out + '.txt', 'w').write(''.join(f"file '{os.path.abspath(q)}'\n" for q in fs)); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', out + '.txt', '-c', 'copy', '-movflags', '+faststart', out], check=True); [os.remove(q) for q in fs + [out + '.txt']]
