"""Draws a room as it looks in the game, with its own scenery, to judge it.

Usage: picture.py OUT.png ROOM [LAMPX LAMPY]      a tile is 84 pixels; the last two put the miner's lamp somewhere
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = HERE + '/../..'
os.environ.setdefault('WIDTH', '1344'); sys.path.insert(0, HERE + '/../world')
import cv2, numpy as np  # noqa: E402
import cave  # noqa: E402
SCENES = ['cedar_roots', 'fire_and_ice', 'rose_city', 'red_earth', 'edge_of_the_sea']; SETS = ['CedarRoots', 'FireAndIce', 'RoseCity', 'RedEarth', 'EdgeOfTheSea']
KIND = dict(s='s', c='c', t='t', h='h', n='h', N='h', O='t', S='B', G='t', **{'#': 'h', ':': 's', '%': 'c', '?': 's'}, **{k: 'c' for k in '12345g'})
ORE = {'1': 'copper', '2': 'silver', '3': 'amethyst', '4': 'opal', '5': 'pearl', 'g': 'gold', 'G': 'gold'}; E = 2      # earth drawn round the room

class Picture(cave.Room):
    def __init__(self, room, lamp=None):
        parts = {}; layer = room['layer']; rows = room['rows']; w, h = len(rows[0]) + 2 * E, len(rows) + 2 * E
        for s in ('Extras', 'CedarRoots', 'Stamps', 'Marks' + SETS[layer], SETS[layer]):
            for n, p in json.load(open(f'{ROOT}/Art/parts/{s}/parts.json'))['parts'].items(): parts[n] = dict(p, files={k: f'../{s}/{f}' for k, f in p['files'].items()})
        props = [dict(p, x=p['x'] + E, y=p['y'] + E, depth=p.get('depth', 1.), phase=p.get('phase', i * .618 % 1)) for i, p in enumerate(room['scenery'])]
        for y, r in enumerate(rows):
            for x, c in enumerate(r):
                at = dict(x=x + E + .5, y=y + E + .5, depth=1., phase=0.)
                if c in ORE: props.append(dict(at, part=f'ore_{ORE[c]}_{(x + y) % 3 + 1}'))
                if c == 'O': props.append(dict(at, part='boulder_1'))
                if c == '*' and 'stamp' in room: props.append(dict(at, y=y + E + 1., part='sign_' + room['stamp'].replace('rapaNui', 'rapa_nui'), scale=.75))
                if c == '*' and 'tool' in room: props.append(dict(at, y=y + E + .95, scale=.8, part=dict(springBoots='spring_boots', grapple='grapple', mirrorLamp='mirror_lamp', divingBell='diver_helmet')[room['tool']]))
        scene = SCENES[layer]; full = ['s' * w] * E + ['s' * E + ''.join(KIND.get(c, '.') for c in r) + 's' * E for r in rows] + ['s' * w] * (E + 1)
        full = [('t' * w)] + full; self.marks = rows
        keep = json.load; folder = f'{ROOT}/Art/parts/{SETS[layer]}'; data = dict(parts=parts, scenes={scene: props}, pixels_per_tile=168, home=w / 2)
        json.load = lambda fp: data if str(fp.name).startswith(folder + '/') else keep(fp)
        self.size = (w * 168, h * 168); os.environ['WIDTH'] = str(w * 168)
        init = cave.Stage.__init__; cave.Stage.__init__ = lambda me, f, s, y0=0, **k: init(me, f, s, w=w * 168, h=h * 168, y0=y0)
        try: super().__init__(folder, ROOT + '/Assets/World/Ground', scene, full, .5, .5, 0, lamp and (lamp[0] + E, lamp[1] + E, 6.5, .8))
        finally: json.load = keep; cave.Stage.__init__ = init

    def draw_all(self):
        im = self.frame(None, 0., 1.3); H, W = im.shape[:2]; y, x = np.mgrid[0:H, 0:W].astype('f') / 168; rows = self.marks
        for r, row in enumerate(rows):                                     # water over whatever stands in it, darker with depth
            for c, k in enumerate(row):
                if k != '~' and not (k in '*e' and '~' in (rows[r - 1][c], row[c - 1])): continue
                Y, X = (r + E) * 168, (c + E) * 168; top = rows[r - 1][c] not in '~*'; a = np.where(self.solid[Y:Y + 168, X:X + 168, None], 0, .5).astype('f')
                if top and rows[r - 1][c] in '.d': u = x[Y:Y + 168, X:X + 168]; line = y[Y:Y + 168, X:X + 168] - (r + E) - .12 - .04 * np.sin(u * 5); a = a * (line > 0)[..., None]; foam = (np.abs(line - .02) < .028)[..., None] * (a > 0)
                else: foam = 0 * a
                q = im[Y:Y + 168, X:X + 168]; q[:] = (q * (1 - a) + np.array((.17, .38, .52), 'f') * a) * (1 - foam) + np.array((.92, .87, .72), 'f') * foam
        return (im.clip(0, 1) * 255 + .5).astype('u1')

def draw(name, out, lamp=None):
    room = json.load(open(f'{ROOT}/GameCore/Sources/GameCore/Rooms/{name}.json')); im = Picture(room, lamp).draw_all(); im = cv2.resize(im, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); cv2.imwrite(out, im[42:-42, 42:-42, ::-1])

if __name__ == '__main__': draw(sys.argv[2], sys.argv[1], tuple(map(float, sys.argv[3:5])) if len(sys.argv) > 4 else None)
