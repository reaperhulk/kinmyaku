"""The 15 travel stamps and the small signs that mark them in the caves. Usage: stamps.py OUTDIR

They follow the rubber stamps kept at Japanese railway stations: one colour of ink, a picture inside, the name of
the place above it in Japanese and below it in English, and a worn edge where the rubber did not press.
Each picture is built from the game's own drawings. Dark colours print solid, middle tones print as lines, and
light ones stay bare, so a stamp is transparent wherever there is no ink and can be pressed on any paper.
  stamp_PLACE   the stamp, about 4 tiles wide, for the stamp book. It has no outline file of its own
  stamp_empty   the dotted ring that waits in the book until a stamp is found
  sign_PLACE    a small wooden sign, one tile high, that stands where a stamp is hidden
"""
from parts import *
import parts, cv2
def grab(name):
    m = __import__(name); ALL.update(PARTS); return m
ALL = {}; cedar = grab('cedar_roots'); fire = grab('fire_and_ice'); rose = grab('rose_city'); red = grab('red_earth'); sea = grab('edge_of_the_sea'); vil = grab('village'); import village_repairs as R; ALL.update({k: v for k, v in PARTS.items() if k not in ALL})
from sea import claw
from cedar_roots import path
def group(rows):
    """Placements, in tiles, drawn as one picture with its foot at 0,0."""
    a = Art()
    for q in rows:
        p = ALL[q['part']]; s = q.get('scale', 1.); g = Art().add(p['art'], -p['pivot'][0], -p['pivot'][1]); a.add(g, q['x'] * UNIT, q['y'] * UNIT, s, q.get('flip', False))
    return a
def made(mod, fn, *k): mod.S = 'tmp'; PLACES['tmp'] = []; fn(0, 0, 1., *k); r = list(PLACES['tmp']); return group(r)
def rows(*r): return group([dict(part=n, x=x, y=y, scale=s, flip=f) for n, x, y, s, f in r])
def one(n): return rows((n, 0, 0, 1., False))
G = dict(
    palm=made(rose, rose.put_palm, 'a'), baobab=made(red, red.put_baobab, 'b'), elephant=made(red, red.put_elephant, 'c'), acacia=made(red, red.put_acacia, 'd'), roo=made(red, red.put_roo, 'e'))
def cow(): u = 1 / UNIT; return rows(('highland_tail', -88 * u, -122 * u, 1., False), ('highland_cow', 0, 0, 1., False), ('highland_head', 84 * u, -116 * u, 1., False))
def guan(): u = 1 / UNIT; return rows(('guanaco_head', 54 * u, -168 * u, 1., False), ('guanaco', 0, 0, 1., False))
G.update(cow=cow(), guanaco=guan(), camel=rows(('camel_head', .82, -1.153, 1., False), ('camel', 0, 0, 1., False)), lemur=rows(('lemur_tail', .19, -.125, .94, False), ('lemur', 0, 0, 1., False), ('lemur_head', -.024, -.612, 1., False)), giraffe=rows(('giraffe_neck', .27, -1.44, 1., False), ('giraffe', 0, 0, 1., False)),
    penguin=rows(('penguin', 0, 0, 1., False), ('penguin_flipper', -.27, -.88, 1., False), ('penguin_flipper', .27, -.88, 1., True)), puffin=rows(('puffin', 0, 0, 1., False), ('puffin_wing', .03, -.4, 1., False)), meerkat=rows(('meerkat', 0, 0, 1., False), ('meerkat_head', .02, -.73, 1., False)))
def peak(pts, cap, c='basalt3'): return Art().poly(pts, c).poly(cap, 'white', .5)
def sun(r=46, c='dark'): return Art().ell(0, 0, r, r, c)
def ridge(y, c, seed, amp=14): r = random.Random(seed); xs = np.linspace(-260, 260, 60); p = [r.uniform(0, 6) for _ in range(3)]; return Art().poly([*zip(xs, y + amp * (np.sin(xs / 90 + p[0]) + .4 * np.sin(xs / 37 + p[1]))), (260, 300), (-260, 300)], c)
def waves(y): 
    a = Art().fill(f'M-260,{y}H260V300H-260Z', 'sea1')
    for j in range(5): a.fill(taper([(x, y + 14 + 20 * j + 4 * math.sin(x / 19 + j * 1.7)) for x in np.linspace(-260, 260, 90)], 7 + 3 * np.sin(np.linspace(0, 20, 90) + j)), 'white', 0)
    return a
def clouds(*c): a = Art(); [a.fill(f'M{x-w},{y}C{x-w},{y-16} {x-w*.5},{y-20} {x-w*.3},{y-12}C{x-w*.1},{y-34} {x+w*.4},{y-30} {x+w*.4},{y-10}C{x+w*.8},{y-20} {x+w},{y-8} {x+w},{y}Z', 'white', .8) for x, y, w in c]; return a

# ---- each picture, in a circle of radius 168 about 0,0: (drawing, x, y, size, turned round)
g = G; o = one
torres = peak([(-190, 60), (-120, -20), (-90, -40), (-74, -118), (-50, -138), (-32, -100), (-22, -60), (-6, -140), (16, -166), (38, -126), (48, -56), (66, -110), (88, -126), (104, -80), (118, -20), (200, 60)], [(-74, -118), (-50, -138), (-32, -100), (-48, -92), (-60, -104)])
kili = peak([(-210, 40), (-90, -70), (-40, -100), (60, -98), (110, -66), (220, 40)], [(-90, -70), (-40, -100), (60, -98), (110, -66), (70, -62), (52, -78), (28, -52), (0, -74), (-22, -50), (-48, -72), (-66, -56)], 'far2'); uluru = Art().fill('M-150,30C-146,-30 -120,-44 -60,-46C0,-56 80,-52 116,-34C140,-20 148,10 152,30Z', 'red2').line('M-100,-36L-108,28M-60,-44L-66,28M-10,-48V28M40,-48L46,28M90,-40L100,28', .7)
pyr = Art().poly([(-150, 40), (-40, -90), (70, 40)], 'sand1').poly([(-40, -90), (70, 40), (-8, 40)], 'dark').poly([(20, 40), (100, -46), (180, 40)], 'sand1').poly([(100, -46), (180, 40), (124, 40)], 'dark')
cliff = Art().fill('M-260,-260H-74C-66,-160 -92,-90 -84,-20C-80,60 -96,120 -90,260H-260ZM260,-260H74C66,-170 94,-100 84,-10C78,60 96,120 90,260H260Z', 'dark')
PLACE = dict(
 japan=('日本', 'JAPAN', 'b23a2e', 'circle', [(sun(40), 66, -92, 1), (o('fuji'), 60, 66, .42), (waves(64), 0, 0, 1), (o('torii'), -44, 128, .60, 1)], 'torii'),
 antarctica=('南極', 'ANTARCTICA', '2a5f96', 'hexagon', [(Art().stroke('M-190,-60C-120,-150 -60,-60 10,-120C70,-170 110,-100 190,-140', 'dark', 9).stroke('M-190,-88C-120,-178 -60,-88 10,-148C70,-198 110,-128 190,-168', 'dark', 5), 0, 24, 1), (o('iceberg'), 40, 56, .42), (waves(56), 0, 0, 1), (Art().fill('M-260,120C-120,96 60,104 260,126V300H-260Z', 'white'), 0, -6, 1), (g['penguin'], -44, 130, .84, 1), (o('penguin_chick'), 50, 134, .8, 1)], 'penguin'),
 australia=('オーストラリア', 'AUSTRALIA', 'c0562a', 'scallop', [(sun(44), -84, -92, 1), (uluru, 20, 34, 1), (ridge(66, 'red_e2', 2, 5), 0, 0, 1), (Art().fill('M-260,82H260V300H-260Z', 'white', 0), 0, 0, 1), (g['roo'], 14, 134, .98, 1)], 'roo'),
 chile=('チリ', 'CHILE', '1f7470', 'octagon', [(torres, 4, 12, 1), (ridge(62, 'pine', 5, 7), 0, 0, 1), (Art().fill('M-260,86H260V300H-260Z', 'white', 0), 0, 0, 1), (g['guanaco'], 20, 134, .92, 1)], 'guanaco'),
 madagascar=('マダガスカル', 'MADAGASCAR', '3c7a46', 'scallop', [(sun(34), 96, -94, 1), (g['baobab'], -48, 108, .50), (g['baobab'], 98, 96, .30), (ridge(104, 'pine', 7, 5), 0, 0, 1), (g['lemur'], 48, 136, .78, 1)], 'lemur'),
 egypt=('エジプト', 'EGYPT', '96642a', 'octagon', [(sun(30), -104, -88, 1), (pyr, 0, 0, 1), (ridge(62, 'wood', 3, 6), 0, 0, 1), (Art().fill('M-260,90H260V300H-260Z', 'white', 0), 0, 0, 1), (g['camel'], -10, 136, .70, 1)], 'camel'),
 iceland=('アイスランド', 'ICELAND', '35508f', 'circle', [(o('geyser'), -66, 74, .66), (o('geyser_top'), -66, 74 - 290 * .66, .66), (o('turf_house'), 68, 74, .46), (ridge(82, 'basalt3', 8, 6), 0, 0, 1), (g['puffin'], 14, 140, .84, 1)], 'puffin'),
 ireland=('アイルランド', 'IRELAND', '2f7d4c', 'clover', [(ridge(30, 'leaf', 11, 12), 0, 0, 1), (o('round_tower'), -76, 64, .50), (o('causeway_2'), 64, 122, .66), (waves(112), 0, 0, 1), (o('harp'), -14, 134, .78, 1)], 'harp'),
 scotland=('スコットランド', 'SCOTLAND', '6b4a94', 'square', [(clouds((-90, -88, 44), (92, -108, 36)), 0, 0, 1), (o('castle'), 34, 16, .46), (waves(14), 0, 0, 1), (Art().fill('M-260,70C-120,56 100,64 260,72V300H-260Z', 'white', .8), 0, 0, 1), (g['cow'], -10, 138, .66, 1)], 'cow'),
 botswana=('ボツワナ', 'BOTSWANA', '8a4a34', 'hexagon', [(sun(56), 70, -62, 1), (g['acacia'], -92, 70, .42), (ridge(70, 'wood', 13, 4), 0, 0, 1), (Art().fill('M-260,86H260V300H-260Z', 'white', 0), 0, 0, 1), (g['elephant'], -10, 134, .74, 1)], 'elephant'),
 tanzania=('タンザニア', 'TANZANIA', 'a3423c', 'octagon', [(kili, 0, 10, 1), (ridge(64, 'dark', 17, 4), 0, 0, 1), (Art().fill('M-260,78H260V300H-260Z', 'white', 0), 0, 0, 1), (g['acacia'], 84, 116, .54), (g['giraffe'], -52, 138, .57, 1)], 'giraffe'),
 rapa_nui=('ラパ・ヌイ', 'RAPA NUI', '5a5248', 'circle', [(sun(30), 110, -78, 1), (waves(40), 0, 0, 1), (Art().fill('M-260,96C-100,78 100,84 260,98V300H-260Z', 'leaf'), 0, 0, 1), (o('moai_plain'), -92, 112, .48), (o('moai_plain'), 92, 112, .48), (o('moai'), 0, 134, .72, 1)], 'moai'),
 jordan=('ヨルダン', 'JORDAN', 'b25a56', 'square', [(o('treasury'), 0, 112, .34), (cliff, 0, 0, 1), (ridge(118, 'rose3', 4, 4), 0, 0, 1), (g['camel'], 0, 146, .40, 1)], 'treasury'),
 italy=('イタリア', 'ITALY', '2c7f8c', 'scallop', [(sun(34), -98, -92, 1), (o('aqueduct'), 24, 58, .52), (waves(58), 0, 0, 1), (o('gondola'), 0, 128, .56, 1)], 'aqueduct'),
 morocco=('モロッコ', 'MOROCCO', '2f56a8', 'star', [(o('tile_arch'), 0, 116, .74), (g['palm'], -128, 118, .46), (g['palm'], 122, 118, .46), (ridge(114, 'sand1', 6, 3), 0, 0, 1), (o('teapot'), 0, 142, .74, 1)], 'teapot'))
def rim(kind, r):
    """The outer edge, as a shape about 0,0."""
    t = np.linspace(0, 2 * math.pi, 720, endpoint=False); q = lambda n, turn=0: 1 / np.cos((t + turn) % (2 * math.pi / n) - math.pi / n)
    k = dict(circle=1 + 0 * t, scallop=1.02 + .028 * np.abs(np.sin(t * 9)), octagon=np.minimum(q(8), 1.06), hexagon=np.minimum(q(6, math.pi / 6), 1.11), square=np.minimum(q(4, math.pi / 4), 1.16) * .97, clover=1.035 + .035 * np.cos(4 * (t + math.pi / 4)), star=np.maximum(np.minimum(q(4), 1.13), np.minimum(q(4, math.pi / 4), 1.13)))[kind]; return np.stack([r * k * np.cos(t), r * k * np.sin(t)], 1)
def arc_text(a, text, r, size, mid, font, top, gap=0.):
    """Letters set round a circle, upright at the top and at the bottom."""
    adv = np.array([R.GLYPHS[font][c][1] * size / 100 + gap for c in text]); at = np.cumsum(adv) - adv / 2 - adv.sum() / 2
    for c, u in zip(text, at): g = mid + (u / r if top else -u / r); h = R.House(True).letters(c, 0, 0, size, 'dark', font); a.add(h, r * math.cos(g), r * math.sin(g), 1, False, math.degrees(g) + (90 if top else -90))
Z = 1.25                                                           # stamps are saved this much larger, as the book shows them close up
def stamp(key, seed):
    jp, en, ink, kind, pic, _ = PLACE[key]; W = H = int(2 * 292 * D * Z); C = W / 2; s = D * Z
    y, x = np.mgrid[0:H, 0:W].astype(np.float32); u, v = (x - C) / s, (y - C) / s
    def pressed(group):
        """One colour of ink for some of the drawings, and the area they cover."""
        a = Art(); [a.add(*p[:4]) for p in group]; b = Art().add(a, C, C, s); q = raster(b, (W, H), PAL); key_ = raster(b, (W, H), PAL, 'key', 2.3 * s); L = q[..., :3] @ np.array([.3, .59, .11], np.float32) * q[..., 3] + 1 - q[..., 3]
        solid = np.clip((.36 - L) * 40 + .5, 0, 1); lines = np.abs(((v + 1.6 * np.sin(u / 23 + v / 31)) / 6.4) % 1 - .5) * 2; duty = np.clip((.70 - L) / .34, 0, 1) * .62 * (L < .66); tone = np.clip((duty - lines) * 6.4 * s / 2 + .5, 0, 1) * (duty > .02)
        return np.maximum(np.maximum(solid * (1 - key_), tone * (1 - solid)), key_ * (1 - solid)), np.maximum(q[..., 3], key_)
    pict, _ = pressed([p for p in pic if len(p) < 5]); n = int(4.5 * s) * 2 + 1
    for p in (p for p in pic if len(p) == 5): q, cover = pressed([p]); pict = pict * (1 - cv2.dilate(cover, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n)))) + q      # figures in front stand clear of what is behind
    pict = pict * np.clip((168 - np.hypot(u, v)) * s + .5, 0, 1)
    f = Art(); o1, o2 = rim(kind, 250), rim(kind, 239); f.fill(path(o1) + 'Z', 'dark', 0).fill(path(o2) + 'Z', 'white', 0); f.fill(path(rim(kind, 233)) + 'Z', 'dark', 0).fill(path(rim(kind, 230)) + 'Z', 'white', 0).ell(0, 0, 175, 175, 'dark', 0).ell(0, 0, 169, 169, 'white', 0)
    n = len(jp); arc_text(f, jp, 203, (50, 46, 41)[(n > 3) + (n > 6)], -math.pi / 2, 'mincho', True, 16 if n < 4 else 2); arc_text(f, en, 203, 34, math.pi / 2, 'dela', False, 3)
    for sgn, ch in ((-1, '旅'), (1, '印')): f.ell(sgn * 203, 0, 19, 19, 'dark', 0); f.add(R.House(True).letters(ch, 0, 0, 25, 'white', 'mincho'), sgn * 203, 0)
    q = raster(Art().add(f, C, C, s), (W, H), PAL); frame = (1 - (q[..., :3] @ np.array([.3, .59, .11], np.float32) - .16) / .72).clip(0, 1) * q[..., 3]
    r = np.random.default_rng(seed); nz = lambda k: (lambda m: (m - m.mean()) / m.std())(cv2.GaussianBlur(r.standard_normal((H, W)).astype(np.float32), (0, 0), k)); worn = np.clip(1.9 + .55 * np.clip((160 - np.hypot(u, v)) / 25, 0, 1) - .55 * nz(1.3) - .55 * nz(9) - .35 * nz(60), 0, 1); faint = np.clip(1.02 - .10 * nz(40), .72, 1)
    A = np.maximum(pict, frame) * worn * faint * .96; im = np.dstack([np.full((H, W, 3), [int(ink[i:i + 2], 16) for i in (0, 2, 4)], np.uint8), (A * 255 + .5).astype(np.uint8)]); g = np.argwhere(A > .02); (y0, x0), (y1, x1) = g.min(0) - 4, g.max(0) + 5; return im[y0:y1, x0:x1], (C - x0, C - y0)
def _job(k):
    i, key, out = k; im, (px, py) = stamp(key, 300 + i); H, W = im.shape[:2]; Image.fromarray(im).save(f'{out}/stamp_{key}.png'); Image.fromarray(np.zeros((H, W), np.uint8)).save(f'{out}/stamp_{key}_line.png')
    return f'stamp_{key}', dict(files=dict(fill=f'stamp_{key}.png', line=f'stamp_{key}_line.png'), size=[round(W / PX, 4), round(H / PX, 4)], pivot=[round(px / W, 4), round(py / H, 4)], motion=[], gust=False)

PARTS.clear(); PLACES.clear(); S = 'stamps'
def thin(a, k): b = Art(); b.items = [(i[0], i[1], i[2], i[3] * k if i[0] != 'stroke' else i[3], i[4]) for i in a.items]; return b
SMALL = dict(torii=(o('torii'), .19, 0), penguin=(g['penguin'], .36, 0), roo=(g['roo'], .33, 0), guanaco=(g['guanaco'], .34, -4), lemur=(g['lemur'], .50, 0), camel=(g['camel'], .28, -6), puffin=(g['puffin'], .52, 4), harp=(o('harp'), .33, 0), cow=(g['cow'], .33, -8), elephant=(g['elephant'], .27, -10), giraffe=(g['giraffe'], .27, -8), moai=(o('moai'), .22, 0), treasury=(o('treasury'), .10, 0), aqueduct=(o('aqueduct'), .165, 0), teapot=(o('teapot'), .47, -10))
for key, (jp, en, ink, kind, pic, small) in PLACE.items():
    PAL['st_' + key] = '#' + ink; a = Art().fill('M-7,-60H7V6H-7Z', 'pine_w2', .9).fill('M-30,6C-24,-8 24,-8 30,6Z', 'stone', .8).fill(path(rim(kind, 52) + [0, -96]) + 'Z', 'pine_w').fill(path(rim(kind, 45) + [0, -96]) + 'Z', 'st_' + key, .5).fill(path(rim(kind, 40) + [0, -96]) + 'Z', 'cream', 0); art, k, dx = SMALL[small]; a.add(thin(art, .55 * k), dx, -68, k); part('sign_' + key, a)
ring = Art(); [ring.fill(taper([(240 * math.cos(t + d), 240 * math.sin(t + d)) for d in np.linspace(0, .085, 6)], [5] * 6), 'cream2', 0) for t in np.linspace(0, 6.2832, 45)[:-1]]; part('stamp_empty', ring)
for i, k in enumerate(PLACE): place(S, 'stamp_empty', 2 + 4 * (i % 5), 2 + 4 * (i // 5)); place(S, 'stamp_' + k, 2 + 4 * (i % 5), 2 + 4 * (i // 5), scale=.8); place('stamp_signs', 'sign_' + k, 1 + 1.2 * i, 3)
if __name__ == '__main__':
    out = sys.argv[1]; export(out)
    with ProcessPoolExecutor(4) as ex: done = dict(ex.map(_job, [(i, k, out) for i, k in enumerate(PLACE)]))
    j = json.load(open(out + '/parts.json')); j['parts'].update(done); json.dump(j, open(out + '/parts.json', 'w'), indent=1)
