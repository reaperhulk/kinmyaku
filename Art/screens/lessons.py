"""The small pictures on the How to play page. Usage: lessons.py MINER ANIMALS OUTDIR

MINER holds what `PuppetPreview MINER 30 walk run dig wall stand` wrote, and ANIMALS what `CreaturePreview ANIMALS 15 piglet` wrote.
Each picture is 112 by 88 points at 3 pixels a point, a piece of cave with rock drawn as in the game and the miner caught in one move.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from ink import *
import figures
P, W, H, T = 3, 112, 88, 42                                       # T is the size of a tile in points
COLOURS = dict(PAL, ink='#14284a', seal='#b8492f', cream='#f4e8c8', gold='#d8a640', gold1='#f6e4a4')
MINER, ANIMALS, OUT = (sys.argv[1:] + ['', '', ''])[:3]

def arrow(pts, head=8.5, wide=3.6, c='seal'):
    """A printed arrow along some points, with a cream edge so that it shows on rock and on light alike."""
    (x0, y0), (x1, y1) = pts[-2:]; L = math.dist(pts[-2], pts[-1]); u, v = (x1 - x0) / L, (y1 - y0) / L; tip = (x1 + u * head, y1 + v * head); w = head * .78
    d = 'M' + 'L'.join(f'{x:.1f},{y:.1f}' for x, y in pts); t = f'M{x1 - v * w:.1f},{y1 + u * w:.1f}L{tip[0]:.1f},{tip[1]:.1f}L{x1 + v * w:.1f},{y1 - u * w:.1f}Z'
    return Art().stroke(d, 'cream', wide + 3.2).fill(t, 'cream', 0).stroke(t, 'cream', 3.2).stroke(d, c, wide).fill(t, c, 0)
def bend_(a, b, c, n=14): return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in np.linspace(0, 1, n)]
def paste(im, layer): a = np.asarray(layer, f) / 255; return mix(im, a[..., :3], a[..., 3])
def star(x, y, r): return Art().fill('M' + 'L'.join(f'{x + (r if k % 2 == 0 else r * .42) * math.sin(k * math.pi / 5):.1f},{y - (r if k % 2 == 0 else r * .42) * math.cos(k * math.pi / 5):.1f}' for k in range(10)) + 'Z', 'gold1', 1)

def cave(rock, light, seed, reach=95, floor=.10, sky=None):
    """Rock wherever `rock`, a list of boxes in points, says so. The lamp is at `light`."""
    s = Sheet(W * P, H * P, T * P); x, y = s.x / P, s.y / P; d = np.full((s.h, s.w), 99, f)
    for x0, y0, x1, y1 in rock: u, v = np.maximum(x0 - x, x - x1), np.maximum(y0 - y, y - y1); d = np.minimum(d, np.hypot(np.maximum(u, 0), np.maximum(v, 0)) + np.minimum(np.maximum(u, v), 0))
    solid = d + 1.1 * s.fbm(seed, 16 * P) < 0; sd = EDT(solid) - EDT(~solid)
    L = np.clip(1 - np.hypot(x - light[0], y - light[1]) / reach, floor, 1) ** 1.1; shade = L * np.exp(-np.clip(sd, 0, None) / P / 26)
    back = s.strata(L * .82, CAVE, seed + 40, .85, .36)
    if sky is not None: back = np.where((y < sky)[..., None], mix(np.zeros_like(back) + rgb('d9cb9e'), rgb('8fa9a6'), smooth(y, sky * .75, 0)), back)
    near_ = s.strata(shade, CLAY, seed); fk, fa, fl = s.lip(sd, shade, seed); near_ = mix(mix(near_, fk, fa), INK, fl * .9)
    im = np.where(solid[..., None], near_, back); return s, mix(im, INK, near(np.abs(sd), 1.5 * P))

def art_on(s, im, a, weight=1.1): c, al, _ = s.draw(Art().add(a, 0, 0, P), weight * P, COLOURS, 1, 1); return over(im, c, al)
def person(im, scene, time, x, y, folder=None, tile=T, flip=False):
    head, meshes = figures.frame(folder or MINER, scene, time)
    return paste(im, figures.draw((W * P, H * P), figures.inks(folder or MINER), meshes[-1], (head[1], head[2]), (x * P, y * P), tile * P, .02, flip))
def finish(s, im, name):
    """Cut out by hand, with a worn print and a line round it."""
    from pieces import carved, pathof
    im = s.wear(im, .8); edge = Art().fill(pathof(carved(1, 1, W - 1, H - 1, 9, len(name) + 5, .9)), 'ink', 0); line = Art().fill(pathof(carved(1, 1, W - 1, H - 1, 9, len(name) + 5, .9)) + pathof(carved(3, 3, W - 3, H - 3, 7.5, len(name) + 6, .6)[::-1]), 'ink', 0)
    a = raster(Art().add(edge, 0, 0, P), (s.w, s.h), COLOURS)[..., 3]; k = raster(Art().add(line, 0, 0, P), (s.w, s.h), COLOURS)[..., 3]; save(Path(OUT) / 'Lessons' / f'{name}.png', mix(im, INK, k), a)

GROUND = 74
def walk():
    s, im = cave([(-9, GROUND, 130, 99), (-9, -9, 130, 6)], (56, 48), 11); im = person(im, 'walk', 1.9, 50, GROUND); return s, art_on(s, im, arrow([(76, 44), (92, 44)]))
def jump():
    s, im = cave([(-9, GROUND + 4, 130, 99), (84, 58, 130, 99)], (54, 34), 21); im = person(im, 'run', 2.85, 50, 60, flip=True); return s, art_on(s, im, arrow(bend_((13, 70), (14, 34), (24, 18))).add(arrow(bend_((78, 14), (96, 20), (97, 39)), 7, 3)))
def dig():
    s, im = cave([(-9, 56, 36, 99), (66, 56, 130, 99), (20, 80, 90, 99)], (46, 44), 31); im = person(im, 'dig', 1.1667, 50, 80); return s, art_on(s, im, arrow([(95, 22), (95, 37)]))
def climb():
    s, im = cave([(68, 10, 130, 99), (-9, -9, 16, 99)], (50, 40), 41); im = person(im, 'wall', 1.95, 55.5, 66); return s, art_on(s, im, arrow(bend_((31, 78), (22, 60), (30, 44)), 6, 3).add(arrow(bend_((30, 35), (22, 22), (30, 10)), 6, 3)))
def swing():
    s, im = cave([(-9, GROUND, 130, 99), (-9, -9, 130, 5)], (52, 48), 51); im = person(im, 'piglet', 5, 87, GROUND - 5, ANIMALS); im = person(im, 'dig', 2.4334, 36, GROUND); return s, art_on(s, im, star(80, 34, 5).add(star(92, 29, 4)).add(star(103, 36, 4.4)))
def lamp():
    s, im = cave([(-9, GROUND, 130, 99), (-9, -9, 130, 6)], (68, 46), 61, 52, .0); im = person(im, 'stand', 3, 52, GROUND); g = np.exp(-((s.x / P - 63.5) ** 2 + (s.y / P - 49) ** 2) / 150)[..., None]; im = im + (1 - im) * g * rgb('f8c860') * .7; heart = Image.open(ROOT / 'Assets/Screens/Icons/heart.png').convert('RGBA'); sheet = Image.new('RGBA', (s.w, s.h)); [sheet.alpha_composite(heart.resize((48, 48), Image.LANCZOS), (252, 28 + 50 * k)) for k in range(3)]; return s, paste(im, sheet)
def home():
    s, im = cave([(-9, 46, 30, 99), (62, 46, 130, 99)], (46, 72), 71, 80, .1, sky=48); house = Image.open(ROOT / 'Assets/Screens/Repairs/workshop_mended.png').convert('RGBA'); house = house.crop(house.getbbox()); k = 40 * P / house.height; house = house.resize((int(house.width * k), 40 * P), Image.LANCZOS); sheet = Image.new('RGBA', (s.w, s.h)); sheet.alpha_composite(house, (64 * P, 47 * P - house.height)); im = paste(im, sheet)
    im = person(im, 'wall', 1.95, 51, 84, tile=34); return s, art_on(s, im, arrow([(46, 40), (46, 22)]))
def village():
    s, im = cave([(-9, GROUND, 130, 99)], (56, 20), 81, 200, .3, sky=GROUND + 3); house = Image.open(ROOT / 'Assets/Screens/Repairs/teahouse_mended.png').convert('RGBA'); house = house.crop(house.getbbox()); k = 62 * P / house.height; house = house.resize((int(house.width * k), 62 * P), Image.LANCZOS); coin = Image.open(ROOT / 'Assets/Screens/Icons/coin.png').convert('RGBA'); sheet = Image.new('RGBA', (s.w, s.h)); sheet.alpha_composite(house, (min(s.w - house.width - 12, 44 * P), (GROUND + 1) * P - house.height)); im = paste(im, sheet); im = person(im, 'stand', 3, 24, GROUND)
    sheet = Image.new('RGBA', (s.w, s.h)); [sheet.alpha_composite(coin.resize((n, n), Image.LANCZOS), (x, y)) for n, x, y in ((48, 104, 24), (39, 76, 48))]; return s, paste(im, sheet)
def job(name): s, im = globals()[name](); finish(s, im, name)
NAMES = 'walk jump dig climb swing lamp home village'.split()
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: list(ex.map(job, NAMES))
