"""Packs drawn parts into the pictures that the app loads.

Usage: pack.py [SET...]   packs every scene in Art/parts into Assets/World/Parts, or only the named ones

Parts that every layer needs, such as ore and splashes, go into a set of their own called Common.
The signs of hidden stamps go into Extras.
Falling rocks, things to break open and small animals go into the second set of their layer, which has room
and is loaded wherever they are seen. Those of the Seam go with the landings.
Nothing in the pictures is wasted on empty paper: each part is cut close to what is printed on it, a hollow one into up
to four pieces, and the pieces of a set are packed into one tall picture. The shader draws the pieces of a part together.
Writes that picture in pages of 2048 rows, page_N.png with fill and line already printed together and glow_N.png at half
size, flow.raw with the running-water fields as pairs of 16-bit numbers at half size, and parts.json with the places.
"""
import json
import sys
from functools import lru_cache
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

ROOT = Path(__file__).resolve().parents[2]
SOURCE, TARGET = ROOT / "Art/parts", ROOT / "Assets/World/Parts"
COMMON = ("ore_", "piece_", "vein_", "boulder_", "crack_", "glint", "chip_", "puff_", "spray_",
          "bits_", "powder_", "split_", "swing_", "hit_", "sparkle_", "splash_")
EXTRA = ("sign_", "letter", "place_stair", "place_rope", "door_spring", "door_kiln", "door_tide", "door_garden", "blast_", "dust_ring_")                                       # needed in every layer, but drawn elsewhere
LAYERS = dict(cedar="MoreCedarRoots", ice="MoreFireAndIce", rose="MoreRoseCity", red="MoreRedEarth", sea="MoreEdgeOfTheSea", seam="Landings")
BY_LAYER = ("rock", "stash")                             # the layer is the second word of the name
HALVED = ("Stamps",)                                      # never seen at more than a third of its size
SOFT = ("rainbow", "light_lamp", "light_small")            # flat light without an outline, which looks the same at half the size
ANGLED = ("firework_",)                                   # turned by the game, which the parts themselves do not say
TILED = ("snow_ground",)                                  # the game draws one tile of it at a time, so each is a piece
SIDE, STEP = 2048, 4                                     # cuts lie on whole texels of the smallest copy that the app makes, 4 pixels wide
TILE = 168 // STEP
PIECES, WORTH = 4, 2000                                  # most pieces of a part, and the pixels that one more has to save
INK = np.array([0x14, 0x28, 0x4a], np.float32) / 255

def load(path): return np.asarray(Image.open(path)).astype(np.float32) / 255

def composed(part):
    """Colour printed 2 pixels right and 1 down of the line, as straight alpha, and the glow."""
    fill, line = load(part["folder"] / part["files"]["fill"]), load(part["folder"] / part["files"]["line"])[..., None] * .95
    glow = load(part["folder"] / part["files"]["glow"]) if "glow" in part["files"] else None
    c = np.zeros_like(fill); c[1:, 2:] = fill[:-1, :-2]
    if part.get("repeats"): c[1:, :2] = fill[:-1, -2:]
    if part.get("cell"): c[0] = c[1]; c[:, :2] = c[:, 2:3]
    a = c[..., 3:]; o = c[..., :3] * a * (1 - line) + INK * line; a = a + line * (1 - a)
    # Running water is coloured by the shader, which only needs to know where the outline goes.
    if "flow" in part["files"]: o = np.repeat(line, 3, 2) * a
    return np.dstack([o / np.maximum(a, 1e-4), a]), glow

def halved(im): h, w = (n // 2 * 2 for n in im.shape[:2]); return (im[:h:2, :w:2] + im[1:h:2, :w:2] + im[:h:2, 1:w:2] + im[1:h:2, 1:w:2]) / 4

def smaller(im, glow):
    """At half the size."""
    even = ((0, im.shape[0] % 2), (0, im.shape[1] % 2)); im = np.pad(im, (*even, (0, 0))); a = halved(im[..., 3:])
    return np.dstack([halved(im[..., :3] * im[..., 3:]) / np.maximum(a, 1e-4), a]), None if glow is None else halved(np.pad(glow, even))

def turning(data):
    """Parts that may stand at an angle. Two pieces that meet in the middle of the ink could then show a hair of a gap."""
    moved = {n for n, p in data["parts"].items() if {m["type"] for m in p["motion"]} & {"sway", "spin", "bend"}}
    moved |= {n for n in data["parts"] if n.startswith(ANGLED)}
    return moved | {q["part"] for v in data["scenes"].values() for q in v if q.get("parent")}

def pieces(im, part, turns):
    """The boxes around what is printed, in steps: left, top, right, bottom."""
    h, w = (-(-n // STEP) for n in im.shape[:2]); inked = np.zeros((h * STEP, w * STEP), bool)
    inked[:im.shape[0], :im.shape[1]] = im[..., 3] > .5 / 255; inked = inked.reshape(h, STEP, w, STEP).any((1, 3))
    def close(x, y, r, b):
        s = inked[y:b, x:r]; i, j = np.flatnonzero(s.any(1)), np.flatnonzero(s.any(0)); return int(x + j[0]), int(y + i[0]), int(x + j[-1] + 1), int(y + i[-1] + 1)
    def cost(box): return (box[2] - box[0] + 2) * (box[3] - box[1] + 2) + WORTH // STEP ** 2
    @lru_cache(None)
    def best(box, most):
        """The cheapest boxes found, by cutting in two again and again, from the ten best cuts each time."""
        found = cost(box), (box,)
        if most == 1: return found
        x, y, r, b = box; s = inked[y:b, x:r]; halves = []
        for axis in 0, 1:
            for i in range(1, s.shape[axis]):
                if turns and (s.take(i - 1, axis) & s.take(i, axis)).any(): continue
                two = (close(x, y, x + i, b), close(x + i, y, r, b)) if axis else (close(x, y, r, y + i), close(x, y + i, r, b))
                halves.append((cost(two[0]) + cost(two[1]), *two))
        for _, one, other in sorted(halves)[:10]:
            for i in range(1, most):
                p, q = best(one, i), best(other, most - i)
                if p[0] + q[0] < found[0]: found = p[0] + q[0], p[1] + q[1]
        return found
    # A bend needs the strips of the whole part.
    return best(close(0, 0, w, h), 1 if any(m["type"] == "bend" for m in part["motion"]) else PIECES)[1]

def cell(im, part, box):
    """One piece with a border that keeps its neighbours in the picture from showing at the edges."""
    x, y, r, b = (n * STEP for n in box); rows, columns = np.arange(y - STEP, b + STEP), np.arange(x - STEP, r + STEP); h, w = im.shape[:2]
    if part.get("cell"): return im[rows.clip(0, h - 1)][:, columns.clip(0, w - 1)]
    if part.get("repeats"): columns = columns % w
    out = np.zeros((len(rows), len(columns), *im.shape[2:]), im.dtype); i, j = (rows >= 0) & (rows < h), (columns >= 0) & (columns < w)
    out[np.ix_(i, j)] = im[np.ix_(rows[i], columns[j])]; return out

def packed(sizes, order, width):
    """Places boxes in a strip: always the first in `order` that fits the lowest gap, beside its taller neighbour. Returns the height and the corners."""
    left, line, at, height = list(order), [(0, width, 0)], {}, 0       # line: the gaps from left to right, as x, width and y
    while left:
        i = min(range(len(line)), key=lambda i: (line[i][2], line[i][0])); x, w, y = line[i]
        before, after = line[i - 1][2] if i else 1 << 30, line[i + 1][2] if i + 1 < len(line) else 1 << 30
        n = next((n for n in left if sizes[n][0] == w), None)
        if n is None: n = next((n for n in left if sizes[n][0] < w), None)
        if n is None: line[i] = (x, w, min(before, after))
        else:
            left.remove(n); a, h = sizes[n]; p = x if before >= after else x + w - a; at[n] = p, y; height = max(height, y + h)
            line[i:i + 1] = [s for s in ((x, p - x, y), (p, a, y + h), (p + a, x + w - p - a, y)) if s[1]]
        i = 0
        while i + 1 < len(line):
            if line[i][2] == line[i + 1][2]: line[i:i + 2] = [(line[i][0], line[i][1] + line[i + 1][1], line[i][2])]
            else: i += 1
    return height, at

def arranged(sizes, width):
    """The lowest of many ways to pack, from orders by width, height, area and longer side, each shaken a little."""
    r = np.random.default_rng(1); s = np.array(sizes, float); keys = s[:, 0], s[:, 1], s[:, 0] * s[:, 1], s.max(1)
    orders = (np.argsort(-keys[i % 4] * np.exp(r.normal(0, r.uniform(0, .25) if i > 3 else 0, len(s))), kind="stable") for i in range(200))
    return min((packed(sizes, o.tolist(), width) for o in orders), key=lambda p: p[0])

def tiles(im, part):
    """One piece for each tile from left to right, all of the same height."""
    _, y, _, b = pieces(im, dict(part, motion=[dict(type="bend")]), True)[0]; w = im.shape[1] // STEP; n = round(part["size"][0])
    assert w == n * TILE and w * STEP == im.shape[1]; return [(i * TILE, y, (i + 1) * TILE, b) for i in range(n)]

def pack(name, data):
    target = TARGET / name; target.mkdir(parents=True, exist_ok=True); [f.unlink() for f in target.iterdir()]
    ready = {n: composed(p) for n, p in data["parts"].items()}; turns = (turning(data) | set(SOFT)) if name not in ("Common", "Extras", *HALVED) else ready.keys()
    drawn = {n: smaller(*r) if name in HALVED or n in SOFT else r for n, r in ready.items()}
    boxes = [(n, b) for n, p in data["parts"].items() for b in (tiles(drawn[n][0], p) if n in TILED else pieces(drawn[n][0], p, n in turns))]
    height, at = arranged([(b[2] - b[0] + 2, b[3] - b[1] + 2) for _, b in boxes], SIDE // STEP); tall = (height + 1) // 2 * 2 * STEP; count = -(-tall // SIDE)      # whole texels of the smallest copy of the glow too
    ink, glow = np.zeros((count * SIDE, SIDE, 4), np.float32), np.zeros((count * SIDE, SIDE), np.float32); places = {n: dict(pixels=[*drawn[n][0].shape[1::-1]], pieces=[]) for n in ready}
    for i, (n, box) in enumerate(boxes):
        x, y = (c * STEP for c in at[i]); part, (im, light) = data["parts"][n], drawn[n]; c = cell(im, part, box); h, w = c.shape[:2]; ink[y:y + h, x:x + w] = c
        if light is not None: glow[y:y + h, x:x + w] = cell(light, part, box)
        l, t, r, b = (v * STEP for v in box); r, b = min(r, im.shape[1]), min(b, im.shape[0]); places[n]["pieces"].append([l, t, r - l, b - t, x + STEP, y + STEP])
    q = lambda a: (a.clip(0, 1) * 255 + .5).astype("u1"); glow = halved(glow)
    for i in range(count):
        Image.fromarray(q(ink[i * SIDE:][:SIDE])).save(target / f"page_{i}.png"); Image.fromarray(q(glow[i * SIDE // 2:][:SIDE // 2])).save(target / f"glow_{i}.png")
    flows = [n for n, p in data["parts"].items() if "flow" in p["files"]]; rows, width = [], 0
    for n in flows:
        f = cv2.imread(str(data["parts"][n]["folder"] / data["parts"][n]["files"]["flow"]), cv2.IMREAD_UNCHANGED)[..., ::-1][..., :2]
        inside = ready[n][0][..., 3] > .5; near = distance_transform_edt(~inside, return_distances=False, return_indices=True); f = f[near[0], near[1]][::2, ::2]
        rows.append(f); width = max(width, f.shape[1])
    y, deep = 0, sum(f.shape[0] for f in rows)
    if rows:
        sheet = np.zeros((deep, width, 2), "<u2")
        for n, f in zip(flows, rows): sheet[y:y + f.shape[0], :f.shape[1]] = f; places[n]["flow"] = [0, y, f.shape[1], f.shape[0]]; y += f.shape[0]
        (target / "flow.raw").write_bytes(sheet.tobytes())
    parts = {n: dict(places[n], size=p["size"], pivot=p["pivot"], motion=p["motion"], gust=p["gust"], **({"repeats": True} if p.get("repeats") else {})) for n, p in data["parts"].items()}
    (target / "parts.json").write_text(json.dumps(dict(side=SIDE, height=tall, flowSize=[width, deep], home=data["home"], parts=parts, scenes=data["scenes"], **({"sky": data["sky"]} if "sky" in data else {})), separators=(",", ":")))
    return f"{name}: {len(parts)} parts in {len(boxes)} pieces, {tall} rows, {sum(f.stat().st_size for f in target.iterdir()) // 1024} KB"

def main():
    sets, common = {}, {}
    for file in sorted(SOURCE.glob("*/parts.json")):
        data = json.loads(file.read_text())
        for n, p in data["parts"].items(): p["folder"] = file.parent
        shared = {n: p for n, p in data["parts"].items() if n.startswith(COMMON)}
        assert not shared.keys() & common.keys(), "a common part is drawn twice"
        common |= shared; data["parts"] = {n: p for n, p in data["parts"].items() if n not in shared}
        data["scenes"] = {k: [q for q in v if q["part"] not in shared] for k, v in data["scenes"].items()}; sets[file.parent.name] = data
    for name, data in sets.items():
        if name == "Extras": continue
        moved = {n: p for n, p in data["parts"].items() if n.startswith(EXTRA)}; sets["Extras"]["parts"] |= moved
        data["parts"] = {n: p for n, p in data["parts"].items() if n not in moved}
        data["scenes"] = {k: kept for k, v in data["scenes"].items() if (kept := [q for q in v if q["part"] not in moved])}
    homes = {n: LAYERS[n.split("_")[1]] for data in sets.values() for n in data["parts"] if n.split("_")[0] in BY_LAYER}
    homes |= {q["part"]: LAYERS[k[5:]] for k, v in sets["SmallLife"]["scenes"].items() for q in v}
    homes["finn_way"] = LAYERS["seam"]                   # the hall has no room for the rest of the side stories
    for name, data in list(sets.items()):
        for n in [n for n in data["parts"] if homes.get(n, name) != name]: sets[homes[n]]["parts"][n] = data["parts"].pop(n)
        for k in [k for k, v in data["scenes"].items() if homes.get(v[0]["part"], name) != name]: v = data["scenes"].pop(k); sets[homes[v[0]["part"]]]["scenes"][k] = v
    sets = {name: data for name, data in sets.items() if data["parts"]}
    sets["Common"] = dict(home=9.6, parts=common, scenes={})
    if len(sys.argv) > 1: sets = {n: sets[n] for n in sys.argv[1:]}
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(pack, sets.keys(), sets.values()): print(line)

if __name__ == "__main__": main()
