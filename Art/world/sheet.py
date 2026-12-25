"""Contact sheet of ground materials, two repeats wide under a lamp. Usage: sheet.py GROUNDDIR OUT.png NAME ..."""
import json, sys
import numpy as np
from PIL import Image
def h(c): return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)]) / 255
def pick(inks, L):
    o = np.zeros(L.shape + (3,)) + h(inks[0])
    for s, c in zip((.055, .19, .46), inks[1:]): m = np.clip((L - s) / .012 + .5, 0, 1)[..., None]; o = o * (1 - m) + h(c) * m
    return o
def draw(m, t, L):
    """The ink lookup the game does: t is the material's three masks, L the lamp level."""
    line, form, sec = t[..., 0], t[..., 1], t[..., 2]
    def three(inks): lo, mid, hi = (pick(inks, np.clip(L * a, 0, 1)) for a in (.52, 1, 1.7)); a = np.clip(1 - 2 * form, 0, 1)[..., None]; b = np.clip(2 * form - 1, 0, 1)[..., None]; return mid * (1 - a - b) + lo * a + hi * b
    c = three(m['inks'])
    if m['second']: s = pick(m['second'], np.maximum(L, .1) * 1.6) if m['glow'] else three(m['second']); c = c * (1 - sec[..., None]) + s * sec[..., None]
    dark = np.clip((L - .055) / .012 + .5, 0, 1)[..., None]; k = h('41658a') * (1 - dark) + h('14284a') * dark; a = (line * (.60 + .32 * dark[..., 0]))[..., None]; return c * (1 - a) + k * a
if __name__ == '__main__':
    d, out, *names = sys.argv[1:]; M = json.load(open(d + '/materials.json')); S = 760; y, x = np.mgrid[0:S, 0:S]; L = np.clip(1 - np.hypot(x - 290, y - 290) / 640, 0, 1) ** 1.25
    tiles = [draw(M[n], np.asarray(Image.open(f'{d}/{n}.png'))[(y + 640) % 1024, (x + 640) % 1024] / 255, L) for n in names]; c = 3
    while len(tiles) % c: tiles.append(tiles[0] * 0)
    Image.fromarray((np.vstack([np.hstack(tiles[i:i + c]) for i in range(0, len(tiles), c)]) * 255).clip(0, 255).astype('u1')).save(out)
