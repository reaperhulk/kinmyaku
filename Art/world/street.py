"""The village street, 120 tiles long, and where everything on it stands. Usage: street.py PARTSDIR [PART ...]
Writes PARTSDIR/Village, PARTSDIR/TownWest and PARTSDIR/TownEast.

x is in tiles. The mountain lies under 0 to 40, and the street goes on past it on both sides, from -40 to 80:
    harbour -40 to -17, market to 5, centre to 21, craftspeople to 52, temple hill to 80.
Every home belongs to one of the 21 repairs and comes back together with it. NAME_ruin and NAME_home carry `repair` like the repairs themselves.
Parts that only stand in the west or in the east go into a set of their own, so that no more than what is near has to be loaded.
The scene `street` has all placements, back to front. The scene `stands` has no pictures: `door_REPAIR`, `door_shop`, `mine`, `lift` and `gap_N` as tags, with
the place in front of each door and the free places between the houses where people can stand.
"""
import town as T
from village_repairs import BACK, BUILD, V, UNIT
from parts import *
PARTS.clear(); PARTS.update(T.KEPT[0]); PARTS.update(T.SMALL); PLACES.clear(); S = 'street'
LEFT, RIGHT, UP, MID = -40, 80, -1.55, 11.
WEST, EAST = -6, 28                                               # what never stands between these two goes into TownWest or TownEast

def P(n, x, y=0., repair=None, mended=None, **k):
    place(S, n, x, y, **k)
    if repair: PLACES[S][-1].update(repair=repair, mended=mended)
def put(repair, x, y=0., s=1., movers=(), idle=(), door=0):
    """Both states of one building, then what moves when it is mended and what keeps it company while broken. Offsets are in drawing units."""
    n = BUILD[repair][0]; u = s / UNIT; P(f'{n}_broken', x, y, repair, False, scale=s, tag=f'{repair}_old'); P(f'{n}_mended', x, y, repair, True, scale=s, tag=repair)
    for L, m in ((movers, True), (idle, False)):
        for q, dx, dy, *k in L: k = k[0] if k else dict(scale=.6 / s) if q == 'sparrow' else {}; P(q, x + dx * u, y + dy * u, repair, m, scale=s * k.get('scale', 1), flip=k.get('flip', False), parent=repair if m else f'{repair}_old')
    if repair != 'lanterns': stand(f'door_{repair}', x + door * u)
def stand(tag, x): place('stands', 'stand', x, 0, tag=tag, phase=0)
COUNT = {}
def home(repair, name, x, y=0., s=.92, movers=(), idle=(), **k):
    """A home, a fence or a garden that comes back with a repair."""
    i = COUNT[name] = COUNT.get(name, 0) + 1; tag = f'{name}_{i}'; u = s / UNIT; g = -1 if k.get('flip') else 1
    P(f'{name}_ruin', x, y, repair, False, scale=s, tag=f'{tag}_old', **k); P(f'{name}_home', x, y, repair, True, scale=s, tag=tag, **k)
    for L, m in ((movers, True), (idle, False)):
        for q, dx, dy, z in L: P(q, x + g * dx * u, y + dy * u, repair, m, scale=z, parent=tag if m else f'{tag}_old')
def back(repair, name, x, s=.86, **k): home(repair, name, x, UP, s, **k)
SMOKE = lambda dx, dy, z=.55, i=1: (f'smoke_{i}', dx, dy, z)
BIRD = lambda dx, dy: ('sparrow', dx, dy, .6)

# ---- far away
for q in BACK:
    if q['depth'] == 1: continue
    q = dict(q)
    if q['part'] == 'fuji': q['depth'] = .04                      # so far off that it hardly moves along the whole street
    if 'speed' not in q: q['x'] = round(q['x'] + (MID - HOME) * q['depth'], 4)
    PLACES.setdefault(S, []).append(q)
    if q['part'] == 'headland_1':
        for n, x in (('headland_2', -3.2), ('headland_2', 9.), ('headland_1', 24.8)): P(n, x, V.SHORE + .06, depth=.23, flip=n == 'headland_1')
def far(repair, i, x, d=.82, y=UP + .28): home(repair, f'far_row_{i}', HOME + (x - HOME) * d, y, 1., depth=d)
for r_, i, x in (('storehouse', 1, -13.4), ('assayOffice', 2, -9), ('stampOffice', 3, -4.6), ('teahouse', 1, -.2), ('teahouse', 2, 4.2), ('lanterns', 3, 8.6), ('lift', 1, 13), ('workshop', 2, 17.4), ('forge', 3, 25.6), ('carpenter', 1, 30), ('toolmaker', 2, 34.4), ('pottery', 3, 38.8), ('glassworks', 1, 43.2), ('herbGarden', 2, 47.4), ('bathhouse', 3, 57.4), ('festivalHall', 1, 62)): far(r_, i, x)

# ---- the ground that the houses stand on: a sea wall in the harbour, and a terrace for the upper lane elsewhere
[P('moored_boat', x, -.5, scale=z, flip=x < -30) for x, z in ((-35.9, .8), (-25.4, .95))]
for x in range(-41, -19, 4): P('quay', x, -.02, phase=0)
P('quay_end', -17, -.02)
P('mound', 74.3, UP + .55, scale=2.3)
for x in (-15.4, -9.4, -3.4, 2.6, 8.6, 14.6, 23.7, 29.7, 35.7, 41.7, 45.2, 54.2, 60.2, 66.2, 72.2, 78.2): P('terrace', x, UP, phase=0)

def put_pine(x, y, s=1., flip=False, tag='pine'):
    f = -1 if flip else 1; P('pine_trunk', x, y + .02, scale=s, flip=flip, tag=tag); [P(f'pine_pad_{n}', x + f * dx * s / UNIT, y + dy * s / UNIT, scale=s, flip=flip, parent=tag) for n, dx, dy in ((1, -92, -150), (2, 132, -222), (3, -62, -290), (1, 88, -352))]
def put_willow(x, y=0., s=1., flip=False):
    f = -1 if flip else 1; t = f'willow_{x}'; P('willow_trunk', x, y + .02, scale=s, flip=flip, tag=t); [P(f'willow_{n}', x + f * dx * s / UNIT, y + dy * s / UNIT, scale=s, parent=t) for n, dx, dy in ((1, -98, -240), (2, -62, -256), (1, -22, -262), (2, 14, -250), (2, 56, -260), (1, 102, -238))]
def put_bridge(repair, x):
    """A stream across the street, with a flat bridge and a willow on its bank."""
    P('canal', x, 0); P('canal_koi', x, 0); P('canal_koi_2', x + .46, .41); P('canal_lines', x, 0); home(repair, 'bridge', x, 0, 1.); P('bridge_deck', x, 0)
def laundry(x, y, s=.8): P('laundry_poles', x, y, scale=s, tag=f'poles_{x}'); P('laundry', x, y - 140 * s / UNIT, scale=s, parent=f'poles_{x}')

# ---- the upper lane
back('storehouse', 'farmhouse', -13.6, movers=[SMOKE(30, -330)], idle=[BIRD(-60, -322)]); back('assayOffice', 'townhouse', -11.3); back('assayOffice', 'inn', -8.9, idle=[BIRD(60, -372)])
back('stampOffice', 'paper_shop', -6.4); put_pine(-4.6, UP, .8, False, 'pine0'); back('stampOffice', 'townhouse', -2.9, flip=False); back('teahouse', 'row_house', -.1, idle=[BIRD(-90, -246)]); laundry(2.35, UP)
back('teahouse', 'sake_shop', 4.1); back('lanterns', 'townhouse', 6.2); put_pine(10.2, UP, .8, True, 'pine1'); back('lift', 'farmhouse', 14.4, movers=[SMOKE(-30, -330, .55, 2)]); back('workshop', 'townhouse', 16.6, idle=[BIRD(20, -352)]); back('workshop', 'rice_shop', 18.5)
back('forge', 'timber_shed', 24.7); back('forge', 'inn', 27.1, idle=[BIRD(-70, -374)]); back('carpenter', 'townhouse', 29.5); back('carpenter', 'timber_shed', 31.2, flip=True); back('toolmaker', 'farmhouse', 33.6, movers=[SMOKE(40, -330)]); laundry(35.6, UP)
back('toolmaker', 'townhouse', 37.2); back('pottery', 'row_house', 39.8, idle=[BIRD(120, -246)]); put_pine(42.3, UP, .75, False, 'pine2'); back('glassworks', 'paper_shop', 44.0); back('glassworks', 'farmhouse', 46.4, movers=[SMOKE(-20, -330, .55, 2)]); back('herbGarden', 'fence', 48.6); P('persimmon', 49.8, UP + .02, scale=.95)
back('bathhouse', 'inn', 55.6); back('bathhouse', 'townhouse', 58.6); P('persimmon', 60.3, UP + .02, scale=.9, flip=True); back('observatory', 'pavilion', 61.7)
put('observatory', 64.4, UP, .84, [('telescope', 22, -330), ('star_vane_pole', -30, -390), ('star_vane', -30, -446)], [('sparrow', -80, -292)])
back('festivalHall', 'farmhouse', 67.2, movers=[SMOKE(30, -330)]); put_pine(69.4, UP, .85, True, 'pine3')
HILL = UP - .92
put_pine(71.3, HILL + .12, .7, True, 'pine4'); put('pagoda', 74.4, HILL, .86, [('pagoda_bell', d * w, y) for w, y in ((172, -152), (146, -300), (120, -440)) for d in (-1, 1)], [('sparrow', -60, -346)]); put_pine(77.2, HILL + .16, .72, False, 'pine5')
[P('little_torii', x, y, scale=z) for x, y, z in ((70.3, UP + .02, .62), (71.2, UP + .02, .62), (72.1, UP + .02, .62))]

# ---- the harbour
P('sea_light', -38.6, 0, scale=1.05); home('windmill', 'net_rack', -36.6)
put('windmill', -34.7, 0, .95, [('windmill_sails', 0, -352)], [('sparrow', 60, -418)])
put('boathouse', -32., 0, .95, [('hung_boat', -44, -178), ('lantern_small', 184, -214)], [('sparrow', 150, -72)])
P('bollard', -30.1, .02); home('boathouse', 'fisher_hut', -28.8, idle=[BIRD(-40, -196)]); home('boathouse', 'net_loft', -26.9); P('crates', -25.55, .02, scale=.85); home('fishMarket', 'crane', -24.6)
put('fishMarket', -22.2, 0, .95, [('hung_fish', -78, -178), ('hung_fish', 78, -178), ('catch_flag_pole', 196, 0), ('catch_flag', 199, -296)], [('weather_doll', -80, -172)]); home('fishMarket', 'fisher_hut', -19.75, flip=True, movers=[SMOKE(30, -190, .5)])
put_bridge('fishMarket', -17.35); put_willow(-15.95, 0, .95)

# ---- the market
put('storehouse', -14.55, 0, .92, [('rice_bale', 96, -262, dict(scale=.8))], [('sparrow', 40, -376)]); home('storehouse', 'sake_shop', -12.45); home('storehouse', 'well', -11.); P('camellia', -10.45, .02, scale=.85)
home('assayOffice', 'row_house', -8.6, idle=[BIRD(60, -246)]); put('assayOffice', -5.75, 0, .92, [('scale_post', 0, -278), ('scale_beam', 0, -350), ('scale_pan', -58, -348, dict(scale=.8)), ('scale_pan', 58, -348, dict(scale=.8))], [('weather_doll', 40, -150)])
P('handcart', -4.1, .02, scale=.85); home('stampOffice', 'rice_shop', -2.75); put('stampOffice', -.65, 0, .98, [('giant_stamp', 0, -302)], [('sparrow', 60, -292)], 56); P('barrels', .72, .02, scale=.8)
put('teahouse', 2.9, 0, .95, [('smoke_1', -92, -292, dict(scale=.7)), ('tea_curtain', 36, -150), ('tea_bench', -80, 0), ('tea_parasol', -132, 0)], [('weather_doll', -60, -162)], 36); home('teahouse', 'townhouse', 5.25)

# ---- the centre
SHOP = 7.5
for i, n in enumerate(('worn', 'mended')): P(f'shop_{n}', SHOP, tag='shop'); PLACES[S][-1]['stage'] = i
P('shop_curtain', SHOP + 56 / UNIT, -150 / UNIT, parent='shop'); P('lantern_small', SHOP - 112 / UNIT, -172 / UNIT, scale=1.15, parent='shop'); P('shop_basket', SHOP - 92 / UNIT, .02, scale=.8, parent='shop'); stand('door_shop', SHOP + 56 / UNIT)
put('shrine', 10, 0, .95, [('shrine_rope', 0, -176, dict(scale=.78)), *[('paper_streamer', d, -158 + abs(d) * .2, dict(scale=.6)) for d in (-52, 0, 52)]], [('sparrow', -70, -304)])
put('lift', 15.1, 0, .92, [('lift_wheel', 0, -284, dict(scale=1)), ('lift_cage', 0, -250)], [('sparrow', 60, -340)])
P('notice_board', 16.55, .02, scale=.9); put('workshop', 18.35, 0, .95, [('grindstone', 30, -76), ('wind_chime', 170, -190)], [('weather_doll', 112, -186)]); P('woodpile', 20.05, .02, scale=.8)

# ---- the craftspeople
put_bridge('forge', 22.1); put_willow(23.65, 0, .95, True)
put('forge', 25.4, 0, 1., [('smoke_2', 126, -250), ('lantern_small', -150, -140)], [('sparrow', -60, -236)]); home('forge', 'timber_shed', 27.75)
put('carpenter', 30.4, 0, .92, [('sawhorse', 190, 0), ('pinwheel_stick', -196, 0), ('pinwheel', -196, -100)], [('sparrow', 30, -98)]); home('carpenter', 'townhouse', 33.05, idle=[BIRD(20, -352)])
put('toolmaker', 35.2, 0, .98, [('smoke_1', -40, -412, dict(scale=.6)), ('pick_sign', 142, -196)], [('sparrow', 60, -276)], -44); home('toolmaker', 'well', 36.95); home('toolmaker', 'row_house', 39.2)
P('hydrangea', 41.15, .02, scale=.85)
put('pottery', 43.4, 0, .92, [('smoke_3', 190, -270, dict(scale=.9)), ('jars_mended', -232, 0)], [('jars_broken', -232, 0), ('sparrow', -90, -286)])
put('glassworks', 46.2, 0, .95, [('smoke_2', 74, -430, dict(scale=.8)), *[(f'glass_float_{i%3+1}', x, -186) for i, x in enumerate((-110, -76, -42, -8, 26))]], [('weather_doll', -70, -184)])
put('herbGarden', 49., 0, .92, [(f'herb_{i%3+1}', x, -38) for i, x in enumerate((-160, -108, -58, 60, 112, 162))] + [('butterfly', 90, -120, dict(scale=.6)), ('butterfly', -120, -140, dict(scale=.45))], [('sparrow', -146, -102)])

# ---- the temple hill
put_bridge('bathhouse', 52.4); put_willow(51., 0, .9)
put('bathhouse', 55.6, 0, .92, [('smoke_3', 167, -478), ('smoke_2', -120, -430, dict(scale=.8)), ('shadow_mother', -150, -80, dict(scale=.9)), ('shadow_child', -118, -80, dict(scale=.9)), ('bath_curtain', 0, -160), ('lantern_small', -92, -190), ('lantern_small', 92, -190), ('wind_chime', 230, -198), ('wind_chime', -230, -198)], [('weather_doll', -90, -190), ('sparrow', -120, -286)])
home('bathhouse', 'garden', 58.15); home('observatory', 'row_house', 60.7); P('jizo', 62.95, .02, scale=.85); P('stone_lamp', 63.75, .02, scale=.9)
home('festivalHall', 'pavilion', 65.); put('festivalHall', 67.75, 0, .92, [('festival_drum', 0, -58)] + [(f'paper_lamp_{i%2+1}', x, -214 + 8 * abs(i - 2.5)) for i, x in enumerate((-170, -118, -66, 66, 118, 170))], [('weather_doll', -110, -212)])
home('festivalHall', 'town_gate', 70.95, s=1.05); P('stone_lamp', 72.6, .02); P('fox', 73.4, .02, scale=.9); P('stone_steps', 74.4, 0, scale=1.25); P('fox', 75.4, .02, scale=.9, flip=True); P('stone_lamp', 76.2, .02); home('pagoda', 'fence', 77.9); P('camellia', 77.4, .02)
stand('door_pagoda', 74.4)

LAMPS = [-37.7, -30.55, -25.8, -20.95, -13.5, -10., -6.85, -1.75, 1.35, 6.15, 8.52, 13.5, 17.05, 21., 26.75, 32.1, 36.45, 41.7, 47.35, 54., 57.4, 62.3, 66.15, 69.6, 78.9]
for i, x in enumerate(LAMPS): put('lanterns', x, 0, .8, [('lantern_small', 46, -172)], [('sparrow', 10, -218)] if i % 4 == 1 else [])
MINE, K = 12, 1.15
P('torii', MINE, 0, scale=K, tag='torii'); P('shrine_rope', MINE, -1.21 * K / .78, scale=K, parent='torii'); [P('paper_streamer', MINE + d * K / .78, (-1.07 + .05 * abs(d)) * K / .78, scale=.8, parent='torii') for d in (-.36, 0, .36)]
P('lantern_big', MINE - .5, -1.44, scale=.6, parent='torii'); P('mine_sign', MINE + .5, .02, scale=.9); P('mine_ladder', MINE - .52, .02); stand('mine', MINE)
P('mine_props', MINE); P('mine_lamp', MINE + .62, .17); P('mine_hatch', MINE)
STREAMS = [-17.35, 22.1, 52.4]
OPEN = [(MINE - 1, MINE + 1)] + [(x - 1.25, x + 1.25) for x in STREAMS]
def paved(a, b):
    """Flagstones from a to b, in lengths of three tiles. The last ones lie closer."""
    n = max(1, math.ceil((b - a) / 3 - 1e-6)); [P('paving', a + (b - a - 3) * i / max(n - 1, 1), 0) for i in range(n)]
edges = [LEFT] + [e for o in sorted(OPEN) for e in o] + [RIGHT]; [paved(a, b) for a, b in zip(edges[::2], edges[1::2])]
P('streamer_pole', 5.35, UP, tag='pole'); [P(n, 5.31, UP + y, flip=True) for n, y in (('carp_father', -3.75), ('carp_mother', -3.10), ('carp_finn', -2.55))]
r = random.Random(5)
[P(b, x, .02, scale=.8) for b, x in (('bush_1', 8.85), ('bush_2', 13.35), ('bush_1', -29.8), ('bush_2', -10.6), ('bush_1', 33.95), ('bush_2', 48.), ('bush_1', 59.2), ('bush_2', 69.2), ('bush_1', 79.4))]; [P('plume_grass', x, .02, flip=x > 20, scale=.85) for x in (-39.6, -37.2, -30.8, -18.95, -15.6, 20.75, 23.5, 37.8, 50.6, 54.1, 72.1, 79.7)]
for i in range(167):
    x = LEFT + i * .72 + r.uniform(-.3, .3); g, k = r.randrange(4) + 1, r.random() < .5
    if not any(a - .12 < x < b + .12 for a, b in OPEN): P(f'grass_{g}', x, .02, flip=k, scale=.8)
for i, x in enumerate((-37.4, -30.3, -25.3, -11.6, -4.4, 1.1, 6.35, 13.4, 16.2, 20.4, 28.95, 34., 37.5, 41.2, 47.75, 58.4, 63.4, 69.4, 73., 76.6)): stand(f'gap_{i+1}', x)

# ---- which set each part goes into
def sets():
    near = {}
    for q in PLACES[S]: near.setdefault(q['part'], []).append(q['x'] if q['depth'] == 1 else HOME + (q['x'] - HOME) / q['depth'] if q['part'].startswith('far_row') else MID)
    side = {n: 'TownWest' if max(v) < WEST else 'TownEast' if min(v) > EAST else 'Village' for n, v in near.items()}; return {n: side.get(n, 'Village') for n in PARTS}
for n in [n for n in PARTS if n in T.SMALL and n not in T.KEPT[0] and not any(q['part'] == n for q in PLACES[S])]: del PARTS[n]
if __name__ == '__main__':
    side, parts, places = sets(), dict(PARTS), dict(PLACES)
    for name in ('Village', 'TownWest', 'TownEast'):
        PARTS.clear(); PARTS.update({n: p for n, p in parts.items() if side[n] == name}); PLACES.clear(); PLACES.update(places if name == 'Village' else {}); export(f'{sys.argv[1]}/{name}', [n for n in sys.argv[2:] if n in PARTS])
