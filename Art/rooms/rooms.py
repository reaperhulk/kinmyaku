"""The hand-made rooms of the mountain, and what stands in them.

Usage: rooms.py            writes GameCore/Sources/GameCore/Rooms/*.json, one file for each room
Rows are explained in GameCore/Rooms.md. Scenery is `part x y [scale] [flip]`, with y at the feet of what stands and
at the top of what hangs, in tiles from the room's top left corner. Later things are drawn in front, but the large
landmarks, `@jordan x y [scale]`, stand behind everything else, with all their moving pieces.
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE + '/../../GameCore/Sources/GameCore/Rooms/'
STORIES = set(json.load(open(HERE + '/../parts/SideStories/parts.json'))['parts'])
SETS = ['CedarRoots', 'FireAndIce', 'RoseCity', 'RedEarth', 'EdgeOfTheSea']; U = 168
MORE = [set(json.load(open(f'{HERE}/../parts/More{s}/parts.json'))['parts']) - set(json.load(open(f'{HERE}/../parts/{s}/parts.json'))['parts']) for s in SETS]
ROOMS = []
MARKS = ['Marks' + s for s in SETS]

# Things made of several parts: (part, x, y, scale, flip) in drawing units from the feet. The first is the body.
def bodies(kind):
    return {
        'moth': [('moth', 0, 0), ('moth_wing', 0, -3), ('moth_wing', 0, -3, 1, True)],
        'penguins': [('penguin', 0, 0), ('penguin_flipper', -45, -148), ('penguin_flipper', 45, -148, 1, True)],
        'puffins': [('puffin', 0, 0), ('puffin_wing', 4, -67)],
        'camels': [('camel', 0, 0), ('camel_head', 138, -194)],
        'fennecs': [('fennec', 0, 0), ('fennec_head', 20, -62)],
        'torches': [('torch', 0, 0), ('flame', 0, -40)],
        'palm': [('palm_trunk', 0, 0)] + [('palm_frond_' + n, 30, -238, q, f) for n, f, q in (('up', False, .9), ('up', True, .9), ('down', False, .95), ('down', True, .95), ('2', False, 1.1), ('2', True, 1.1), ('1', False, 1), ('1', True, 1))] + [('dates', 24, -226)],
        'baobabs': [('baobab', 0, 0), ('baobab_crown_1', 34, -384), ('baobab_crown_2', -30, -384, 1, True), ('baobab_crown_1', 0, -384, .8, True)],
        'elephants': [('elephant', 0, 0), ('elephant_trunk', 152, -140), ('elephant_head', 86, -164), ('elephant_ear', 106, -168)],
        'acacias': [('acacia', 0, 0), ('acacia_canopy_2', -84, -272), ('acacia_canopy_2', 96, -276), ('acacia_canopy_1', 4, -300)],
        'roo': [('kangaroo', 0, 0), ('kangaroo_tail', -44, -34), ('kangaroo_head', 6, -176), ('joey', 18, -52, .72)],
        'giraffes': [('giraffe', 0, 0), ('giraffe_neck', 45, -242)],
        'lemurs': [('lemur', 0, 0), ('lemur_tail', 25, -17), ('lemur_head', -3, -87)],
        'meerkats': [('meerkat', 0, 0), ('meerkat_head', 3, -123)],
        'chameleons': [('chameleon', 0, 0), ('chameleon_eye', 52, -76)],
        'windpumps': [('windpump', 0, 0), ('windpump_wheel', 0, -335, .9)],
        'windlasses': [('windlass', 0, 0), ('windlass_bucket', 0, -78, .62)],
        'mirrors': [('mirror_stand', 0, 0), ('mirror', 0, -104)],
        'cow': [('highland_cow', 0, 0), ('highland_tail', -88, -122), ('highland_head', 84, -116)],
        'sheeps': [('sheep', 0, 0), ('sheep_head', 60, -48)],
        'guanacos': [('guanaco', 0, 0), ('guanaco_head', 54, -168)],
        'crabs': [('crab', 0, 0), ('crab_claw', 30, -24), ('crab_claw', -30, -24, 1, True)],
        'turtle': [('sea_turtle', 0, 0), ('turtle_flipper', 26, 8)],
        'lighthouses': [('lighthouse', 0, 0), ('light_beam', 0, -349)],
    }.get(kind)

def landmark(layer, name, x, y, scale, tag):
    """All pieces of a large landmark, placed as in the scene that its set shows."""
    scene, = json.load(open(f'{HERE}/../parts/{MARKS[layer]}/parts.json'))['scenes'].values()
    body = next(p for p in scene if p.get('tag') == name); near = {name} | ({'train'} if name == 'scotland' else set()); props = []
    while True:         # pieces of pieces
        more = {p['tag'] for p in scene if p.get('parent') in near and 'tag' in p} - near
        if not more: break
        near |= more
    for p in scene:
        if p is not body and p.get('parent') not in near and p.get('tag') not in near: continue
        q = dict(set=MARKS[layer], part=p['part'], x=round(x + (p['x'] - body['x']) * scale, 3), y=round(y + (p['y'] - body['y']) * scale, 3))
        size = round(p.get('scale', 1) * scale, 3)
        if size != 1: q['scale'] = size
        if p.get('flip'): q['flip'] = True
        q['phase'] = p['phase']                                         # pieces that move together share it
        for k in ('tag', 'parent'):
            if k in p: q[k] = f'{tag}{p[k]}'
        props.append(q)
    return props

def furnish(layer, text):
    props = []
    for number, line in enumerate(t for t in text.replace('\n', ';').split(';') if t.strip()):
        name, x, y, *more = line.split(); flip = 'flip' in more; scale = next((float(m) for m in more if m != 'flip'), 1.); x, y = float(x), float(y)
        if name[0] == '@': props += landmark(layer, name[1:], x, y, scale, f'm{number}_'); continue
        family = bodies(name)
        for i, (part, dx, dy, *rest) in enumerate(family or [(name, 0, 0)]):
            q, f = (rest + [1, False])[:2] if len(rest) < 2 else rest
            p = dict(set='Extras' if part.startswith('grow_') else 'Places' if part.startswith('path_') else 'SideStories' if part in STORIES else ('More' if part in MORE[layer] else '') + SETS[layer], part=part, x=round(x + dx * scale / U * (-1 if flip else 1), 3), y=round(y + dy * scale / U, 3))
            if scale * q != 1: p['scale'] = round(scale * q, 3)
            if flip != f: p['flip'] = True
            if family: p.update(dict(tag=f't{number}') if i == 0 else dict(parent=f't{number}'))
            props.append(p)
    return sorted(props, key=lambda p: not p['set'].startswith('Marks'))

def room(name, layer, kind, rows, scenery='', needs=(), stamp=None, tool=None, pickaxe=None):
    rows = [r.strip() for r in rows.strip().split('\n')]; assert len({len(r) for r in rows}) == 1, (name, [(i, len(r)) for i, r in enumerate(rows)])
    r = dict(name=name, kind=kind, layer=layer, needs=list(needs), rows=rows, scenery=furnish(layer, scenery))
    for k, v in dict(stamp=stamp, tool=tool, pickaxe=pickaxe).items():
        if v is not None: r[k] = v
    ROOMS.append(r)

sys.modules.setdefault('rooms', sys.modules[__name__])
import cedar_roots, fire_and_ice, rose_city, red_earth, edge_of_the_sea  # noqa: E402  each file calls room()

def write(rooms, folder):
    """One file for each room."""
    os.makedirs(folder, exist_ok=True); names = {r['name'] + '.json' for r in rooms}
    assert len(names) == len(rooms)
    parts = {s: set(json.load(open(f'{HERE}/../parts/{s}/parts.json'))['parts']) for s in SETS + MARKS + ['Extras', 'Places', 'SideStories'] + ['More' + s for s in SETS]}
    for r in rooms:
        for p in r['scenery']: assert p['part'] in parts[p['set']], (r['name'], p['part'])
        head = {k: v for k, v in r.items() if k not in ('rows', 'scenery')}
        text = json.dumps(head, indent=2)[:-2] + ',\n  "rows": [\n' + ',\n'.join('    ' + json.dumps(q) for q in r['rows']) + '\n  ],\n  "scenery": [\n' + ',\n'.join('    ' + json.dumps(p) for p in r['scenery']) + '\n  ]\n}\n'
        open(folder + r['name'] + '.json', 'w').write(text)
    for old in set(os.listdir(folder)) - names: print('no longer drawn here:', old)
    print(len(rooms), 'rooms')

if __name__ == '__main__': write(ROOMS, OUT)
