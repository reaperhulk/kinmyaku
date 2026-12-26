"""Turns drawings into game parts: cropped PNGs, a line mask, a glow mask, and how each one moves.

Every part has one attachment point (its pivot). Motion is described, not drawn:
  sway    turns about the pivot: degrees, period
  bend    pushes the far end sideways by `amount` tiles, more with distance (`power`); `ripple` is how
          many waves travel along it; axis "x" is for things attached at one side, such as flags
  bob     moves by x, y tiles; `period_x` if the two differ
  drift   moves along x at `speed` tiles a second and starts again after `wrap` tiles
  squash  scales about the pivot between the two values of x and y
  spin    turns steadily, degrees a second
  flow    draws moving bands from the part's _flow.png: `bands` across it, sliding sideways at `speed`, with a
          wobble that travels along it at `run`, uneven by `rough`; `colors` are the gap, the bands and every third band (see play.py)
Periods are seconds. Each placed copy has its own phase from 0 to 1. `gust` parts also give way to a
passing gust or to the player. `parent` parts ride on another part.
"""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'styles'))
import numpy as np
from PIL import Image
from draw import *
UNIT = 1320 / 9.4                                                  # drawing units in a tile
HOME = 9.6; PX = 168; D = PX / UNIT; PAD = 4
PAL = dict((k, '#' + v) for k, v in (p.split(':') for p in '''mist:e4d8b6 wood:94683f wood2:3a3a48 steel:c2cbc0 straw:cfa964 trousers:55667c trousers2:3b4d68 boot:8a5236 boot2:5e3c36 coat:24517f trim:ecdcb6 collar:ecdcb6 sash:b8492f
skin:efd3a6 skin2:cfa273 blush:dc9474 white:f4e8c8 hair:1c1c3c lip:ab4030 streak:7d4aa8 streak2:b48ccc glow_paper:e2a24c glow_core:f8df9c rib:a8623a dark:1c2a44
seal:4b3a3c cream:efe0ba cream2:cdb88e ear:966258 glow_eye:62aec8 nose:b27868 tile:27486e tile2:4f7690 wall:dfcc9e stone:7e9094 stone2:5a7080 noren:27517e leaf:4c6b58 leaf2:7f9468 root:8a6644
cu1:e0a47a cu2:b86a44 cu3:7c4236 ag1:ece4c8 ag2:a9bab8 ag3:5f7a90 au1:f4dd92 au2:d6a544 au3:98682e am1:cbb4d8 am2:8464ac am3:4c4684 gold:d8a640 gold1:f6e4a4 gold2:a8742c fuji:46698a snow:efe2bf
sea1:1d3f68 sea2:44708f sea3:93b0b0 foam:efe2bf foam2:a3bab4 cloud:e8d9b2 cloud2:c3c3a8 moon:f3e6c0 red:b8492f red2:8a3a34 pine:2c5450 pine2:4a7464 bark:6a4a40 bark2:4a3840 shade:7a5a3c
ice1:e6ecd2 ice2:a4cfcc ice3:5a94aa ice4:2a5c80 basalt1:8d8c84 basalt2:5a6472 basalt3:323f58 glow_lava:f0923e glow_hot:fbdc84 crust:463a4c crust2:2c2c44 steam:d6dcc8
rose1:f0c6a0 rose2:d08e70 rose3:a45c56 rose4:62405c sand1:f0d8a0 sand2:d4ac70 sand3:a27a54 teal:3c8490 teal2:2c5c84 brass:cf9a48 brass1:f0d080 brass2:8a5c34 glow_glass:f2b45c glow_teal:7cc4b8 glow_rose:e07858 glow_blue:5c8cc0
glow_gold:f0c050 glow_gold1:fdeeb0 palm:5a7f5c palm2:86a06c palm3:35594e bone:e6dab4 bone2:b9ab8a far1:2c5070 far2:3d6684 far3:4a7890 far4:5d8c9e farice1:3f7690 farice2:5a94a6 farice3:6ba3b0 farice4:86b8bc farrose1:7a4a5e farrose2:9c6468 farrose3:b47c70 farrose4:cc9a80 aurora0:d4e4c4 aurora1:86bea4 aurora2:6a9fb4 aurora3:8a7cac orange:d87c3c
red_e:b4502f red_e1:dc8450 red_e2:7c3c40 roo:c07c50 roo1:e0ac7c roo2:8a5242 ele:98a0a4 ele1:bcc0b8 ele2:68738a dry:d8b464 dry1:ecd494 dry2:a07c44 iron1:b4bcb4 iron2:7c8c94 rust:a45c3c lem:a8a6a0 lem2:74788a cham:5c9c6c cham1:98c07c cham2:2f6a68
farred1:7c4450 farred2:a05c50 farred3:b87454 farred4:d49a6c glow_opal1:8ce0cc glow_opal2:f0a4b0 glow_opal3:7cb4ec glow_sun:f8c860
wallw:b4b09c woodw:80705c wood2w:4c4c52 tilew:4a5a6c tile2w:687c86 redw:94685a red2w:6c4c4c goldw:94845c pane:7c8684 pane2:5c6a72 creamw:c4b898 tealw:607e80 norenw:52647a stonew:828c8c stone2w:606c78 strawb:a8946c strawd:b48c50 plaster:ece2c8 namako:3c4c62 copper:5c9488 copper2:3c6c70 brick:b0644a brick2:80463e glass1:7cc4c8 glass2:e08c74 glass3:e8c464 glass4:8c9cd0
pearl1:f6ecdc pearl2:dcd0cc pearl3:a49cb4 shell1:c8a898 shell2:8c6c74 shell3:5c4c60 pinkf:dc94a4 pinkf2:b4607c weed:5c7048 weed2:3c5648 weed3:8c8c4c frost:dcecdc lich:d89c48 anem:c8606c anem2:e8a08c moai:8c8c80 moai1:b4b09c moai2:5c6468 scoria:a45444 cow:b4643c cow1:d08c54 cow2:7c4434 sheep:ece4cc lemon:ecc84c marb1:f0e6cc marb2:c8c4ac marb3:8c9c98 coral:d8745c coral2:a04c50 deep:14365c deep2:1e5074 octo:b45c54 octo2:7c3c4c glow_jelly:a4dce0 glow_jelly2:e0b4d0 seap1:4c94a0 seap2:2c6880 farsea1:28587c farsea2:3c7490 farsea3:5490a0 farsea4:80b0ac glaze:1c3e6c glaze2:142a50 glaze1:3a6890 clay:c89468 clay2:8c5c4c clay1:e4bc8c vault:3c4468 vault1:646888 vault2:262c50 farseam1:343c68 farseam2:c89c4c farseam3:62608a farseam4:a49078 glow_seam:e8b040 glow_seam1:fce49c silk:a84058 silk2:6c3050 nurs:c4d4b0 nurs1:d8e0bc nurs2:9cb494 pine_w:c89c60 pine_w1:e0bc84 pine_w2:94683c quilt:e8d8b0'''.split()))
PARTS, PLACES = {}, {}

def part(name, art, pivot=(0, 0), motion=(), gust=False, period=None, weight=2.6, extra=None, cell=False, clip=None, fade=None):
    """period: the part repeats sideways every that many drawing units and is cropped to one repeat.
    cell: cropped to exactly one tile with no clear border, so that neighbours meet edge to edge.
    clip: a closed path; only what is inside it is kept, as with one piece of a broken bowl.
    fade: for beams of light: (axis, how solid at the pivot end, how solid at the far end)."""
    PARTS[name] = dict(art=art, pivot=pivot, motion=list(motion), gust=gust, period=period, weight=weight, extra=extra, cell=cell, clip=clip, fade=fade); return name
def place(scene, name, x, y, depth=1., phase=None, scale=1., flip=False, parent=None, tag=None, repeat=False):
    """x and y are the pivot's position in tiles, y down from the ground line. Order in the list is back to front.

    Parts with depth below 1 stand at x when the middle of the screen is at HOME, and slide by
    `depth` times the camera's movement from there."""
    L = PLACES.setdefault(scene, []); L.append(dict(part=name, x=round(x, 4), y=round(y, 4), depth=depth, phase=round((len(L) * .618) % 1 if phase is None else phase, 3)))
    for k, v, d in (('scale', scale, 1.), ('flip', flip, False), ('parent', parent, None), ('tag', tag, None), ('repeat', repeat, False)):
        if v != d: L[-1][k] = v
def sway(degrees, period): return dict(type='sway', degrees=degrees, period=period)
def bend(amount, period, power=1.6, ripple=0., axis='y'): return dict(type='bend', amount=amount, period=period, power=power, ripple=ripple, axis=axis)
def bob(x, y, period, period_x=None): return dict(type='bob', x=x, y=y, period=period, period_x=period_x or period)
def drift(speed, wrap): return dict(type='drift', speed=speed, wrap=wrap)
def squash(period, x=(1, 1), y=(1, 1)): return dict(type='squash', period=period, x=list(x), y=list(y))
def spin(speed): return dict(type='spin', speed=speed)

def _export(job):
    name, p, out = job; a, (qx, qy), w = p['art'], p['pivot'], p['weight']; R = 2000; s = .2
    lo = raster(Art().add(a, R * s, R * s, s), (int(2 * R * s),) * 2, PAL); k = raster(Art().add(a, R * s, R * s, s), (int(2 * R * s),) * 2, PAL, 'key', w * 1.4)
    cut = lambda x, y, z, size: raster(Art().add(Art().fill(p['clip'], 'white'), x, y, z), size, PAL)[..., 3]
    if p['clip']: g = cut(R * s, R * s, s, (int(2 * R * s),) * 2); lo[..., 3] *= g; k = k * g
    m = np.argwhere(np.maximum(lo[..., 3], k) > .004); (y0, x0), (y1, x1) = m.min(0) / s - R - 7, m.max(0) / s - R + 12
    if p['period']: x0 = 0; x1 = p['period']
    pad = 0 if p['period'] else PAD; W, H = int(round((x1 - x0) * D)) + 2 * pad, int(np.ceil((y1 - y0) * D)) + 2 * PAD; ox, oy = pad - x0 * D, PAD - y0 * D
    if p['cell']: W = H = PX; ox = oy = PX / 2
    b = Art().add(a, ox, oy, D); c = raster(b, (W, H), PAL); key = raster(b, (W, H), PAL, 'key', w * D); glow = raster(b, (W, H), PAL, 'glow')
    if p['clip']: g = cut(ox, oy, D, (W, H)); c = c.copy(); c[..., 3] *= g; key = key * g; glow = glow * g
    if p['fade']:
        axis, near_, far_ = p['fade']; n = W if axis == 'x' else H; t = np.linspace(0, 1, n) if axis == 'x' else np.linspace(1, 0, n); g = near_ + (far_ - near_) * t; c = c.copy(); c[..., 3] *= g if axis == 'x' else g[:, None]
    q = lambda v: (np.clip(v, 0, 1) * 255 + .5).astype('u1'); files = dict(fill=f'{name}.png', line=f'{name}_line.png'); Image.fromarray(q(c)).save(f'{out}/{name}.png'); Image.fromarray(q(key)).save(f'{out}/{name}_line.png')
    if glow.max() > .1: files['glow'] = f'{name}_glow.png'; Image.fromarray(q(glow)).save(f'{out}/{name}_glow.png')
    if p['extra']: files.update(p['extra'](name, out, W, H, ox, oy))
    r = dict(files=files, size=[round(W / PX, 4), round(H / PX, 4)], pivot=[round((ox + qx * D) / W, 4), round((oy + qy * D) / H, 4)], motion=p['motion'], gust=p['gust'])
    if p['period']: r['repeats'] = True
    if p['cell']: r['cell'] = True
    return name, r
def export(out, only=()):
    os.makedirs(out, exist_ok=True); path = f'{out}/parts.json'; jobs = [(n, p, out) for n, p in PARTS.items() if not only or n in only]
    with ProcessPoolExecutor(4) as ex: done = dict(ex.map(_export, jobs))
    old = json.load(open(path))['parts'] if only and os.path.exists(path) else {}
    json.dump(dict(pixels_per_tile=PX, home=HOME, parts={n: done.get(n) or old[n] for n in PARTS}, scenes=PLACES), open(path, 'w'), indent=1)

def dripstone(seed, stones, inks, up=False):
    """Stones that hang from a cave ceiling, or stand on its floor, built up ring by ring by dripping water.
    `stones` lists (x, length, width), and `inks` the stone, its lit side and its shaded side."""
    r = random.Random(seed); a = Art(); stone, lit, shade = inks; s = -1 if up else 1; n = 64
    def edge(p): return 'L'.join(f'{x:.1f},{s * y:.1f}' for x, y in p)
    for x, L, w in sorted(stones, key=lambda q: -q[1]):
        rings = sorted(r.uniform(.16, .9) for _ in range(max(2, int(L / 26)))); t = np.linspace(0, 1, n); lean = r.uniform(-.10, .10) * w
        # A hanging stone runs out to a point. A standing one stays stout, and ends in a rounded head.
        half = w / 2 * ((1 - t) ** .62 * .80 + .20 * (1 - t) ** 5 if up else (1 - t) ** 1.12 * .86 + .10 * (1 - t) ** 6 + .05)
        side = [half * (1 + sum(.13 * np.exp(-((t - k + (.03 * d)) / .035) ** 2) for k in rings) + .05 * np.sin(t * 17 + r.uniform(0, 6))) for d in (-1, 1)]
        if not up: side = [h * np.minimum(1, (1 - t) * 14 + .35) for h in side]
        mid = x + lean * np.sin(t * 2.6) ; y = -10 + (L + 10) * t; left = np.stack([mid - side[0], y], 1); right = np.stack([mid + side[1], y], 1)
        a.fill(f'M{edge(left)}Q{mid[-1]:.1f},{s * (L + 5):.1f} {edge(right[::-1])}Z', stone)
        cut = lambda a0, a1, i0, i1, wob: np.stack([mid + np.where(np.full(n, a0) < 0, side[0], side[1]) * (a0 + wob * np.sin(t * 23 + seed)), y], 1)[i0:i1]
        a.fill(f'M{edge(cut(-.86, 0, 2, 52, 0))}L{edge(cut(-.30, 0, 2, 52, .13)[::-1])}Z', lit, 0)
        a.fill(f'M{edge(cut(.34, 0, 1, 60, .12))}L{edge(cut(.93, 0, 1, 60, 0)[::-1])}Z', shade, 0)
        for k in rings:  # the lip of each ring, broken off part of the way round
            i = int(k * (n - 1)); b, c = -side[0][i], side[1][i]; q0, q1 = (b * .92, c * r.uniform(-.1, .5)) if r.random() < .6 else (b * r.uniform(-.1, .4), c * .92); sag = 5 + w * .08
            if c - b > 9: a.line(f'M{mid[i] + q0:.1f},{s * y[i]:.1f}Q{mid[i] + (q0 + q1) / 2:.1f},{s * y[i] + sag:.1f} {mid[i] + q1:.1f},{s * y[i] + 1:.1f}', .7)
        for q in (-.12, .22):  # grain that runs down between the rings
            i = r.randrange(5, 16); j = min(n - 14, i + r.randrange(9, 20)); a.line('M' + edge(np.stack([mid + (side[1] if q > 0 else side[0]) * q, y], 1)[i:j:3]), .45)
    return a

def shrub(seed, w, h, inks, size=17, blooms=()):
    """A round clipped shrub, leaf over leaf, light on its upper left. `inks` runs from the lightest leaf to the darkest,
    and its last ink fills the gaps. `blooms` are drawings laid over it, with their places from -1 to 1 across and 0 to 1 up."""
    r = random.Random(seed); a = Art(); heaps = [(q * w, y * h, k) for q, y, k in ((-.60, -.27, .30), (.60, -.25, .30), (-.24, -.46, .40), (.28, -.42, .38), (0, -.40, .42))]; spots = []
    for o in (1, 0): [a.ell(x, y, k * w * .92, k * h * 1.02, inks[-1], o) for x, y, k in heaps]
    for x, y, k in heaps:
        for ring, n in ((1, 11), (.62, 7), (.2, 3)):
            for i in range(n):
                g = 6.283 * (i + .5 * (ring < 1)) / n + r.uniform(-.16, .16); u, v = x + math.cos(g) * k * w * .90 * ring, y + math.sin(g) * k * h * ring
                if v < 2: spots.append((u, v, x, y))
    for u, v, x, y in sorted(spots, key=lambda q: q[1]):
        g = math.atan2(v - y - h * .22, u - x) + r.uniform(-.3, .3); e = np.array([math.cos(g), math.sin(g)]); L = size * r.uniform(.85, 1.15); light = -.42 * u / w - .85 * v / h + r.uniform(-.17, .17); c = inks[0 if light > .72 else 1 if light > .36 else 2]
        p = np.array([u, min(v, 1)]); a.fill(taper(curve(p - e * L * .5, p - e * L * .1 + [0, -1.5], p + e * L * .3 + [0, -1.5], p + e * L * .6), np.sin(np.linspace(.35, 3.0, 24)) * L * .52), c, .5)
    for bloom, u, v in blooms: a.add(bloom, u * w, -v * h)
    return a

def leaf_pad(a, x, y, w, h, seed, inks=('leaf2', 'leaf', 'pine2'), size=13):
    """A flat pad of small leaves, as at the end of a savanna tree's branch: level below, rounded and light on top."""
    r = random.Random(seed); light, mid, dark = inks; spots = []; t = np.linspace(0, 2 * np.pi, 40, endpoint=False); v = np.sin(t); edge = np.stack([x + w * .90 * np.cos(t), y + np.where(v < 0, h * .62 * v, h * .22 * v)], 1)
    a.poly(edge, dark)
    for k in (1, .66, .3):
        n = int((w * 2.6 * k + 14) / (size * .62))
        for i in range(n):
            g = 6.283 * (i + r.uniform(-.25, .25)) / n; s = math.sin(g); spots.append((x + math.cos(g) * w * .9 * k, y + (h * .62 if s < 0 else h * .22) * s * k, g))
    for u, v, g in sorted(spots, key=lambda q: q[1]):
        d = math.atan2(math.sin(g) * .8 - .55, math.cos(g)) + r.uniform(-.35, .35); e = np.array([math.cos(d), math.sin(d)]) * size * r.uniform(.8, 1.15); p = np.array([u, v]); up = (y - v) / (h * .62) - .25 * (u - x) / w + r.uniform(-.2, .2)
        a.fill(taper(curve(p - e * .4, p - e * .1, p + e * .3, p + e * .7), np.sin(np.linspace(.35, 3.0, 24)) * size * .46), light if up > .42 else mid if up > -.12 else dark, .45)
    return a
