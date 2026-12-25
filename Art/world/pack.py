"""Packs drawn parts into the pictures that the app loads.

Usage: pack.py            packs every scene in Art/parts into Assets/World/Parts, which takes a few seconds

Parts that every layer needs, such as ore and splashes, go into a set of their own called Common.
The signs of hidden stamps go into Extras.
Falling rocks, things to break open and small animals go into the second set of their layer, which has room
and is loaded wherever they are seen. Those of the Seam go with the landings.
Writes page_N.png with fill and line already printed together, glow_N.png at half size, flow.raw with
the running-water fields as pairs of 16-bit numbers at half size, and parts.json with the places.
"""
import json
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
EXTRA = ("sign_",)                                       # needed in every layer, but drawn elsewhere
LAYERS = dict(cedar="MoreCedarRoots", ice="MoreFireAndIce", rose="MoreRoseCity", red="MoreRedEarth", sea="MoreEdgeOfTheSea", seam="Landings")
BY_LAYER = ("rock", "stash")                             # the layer is the second word of the name
SIDE, GAP = 2048, 8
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

def padded(im, part):
    """A border that keeps neighbours on the page from showing at the edges."""
    g = GAP // 2
    if part.get("cell"): return np.pad(im, ((g, g), (g, g), (0, 0)), "edge")
    if part.get("repeats"): return np.pad(np.pad(im, ((0, 0), (g, g), (0, 0)), "wrap"), ((g, g), (0, 0), (0, 0)))
    return np.pad(im, ((g, g), (g, g), (0, 0)))

def pack(name, data):
    target = TARGET / name; target.mkdir(parents=True, exist_ok=True); [f.unlink() for f in target.iterdir()]
    ready = {n: composed(p) for n, p in data["parts"].items()}
    order = sorted(ready, key=lambda n: -ready[n][0].shape[0]); pages, glows, shelves, places = [], [], [], {}
    for n in order:
        im = padded(ready[n][0], data["parts"][n]); h, w = im.shape[:2]
        assert w <= SIDE and h <= SIDE, n
        spot = next((s for s in shelves if s[3] >= h and s[2] + w <= SIDE), None)
        if not spot:
            page = next((i for i in range(len(pages)) if max(s[1] + s[3] for s in shelves if s[0] == i) + h <= SIDE), len(pages))
            if page == len(pages): pages.append(np.zeros((SIDE, SIDE, 4), np.float32)); glows.append(np.zeros((SIDE, SIDE), np.float32))
            top = max([s[1] + s[3] for s in shelves if s[0] == page], default=0); spot = [page, top, 0, h]; shelves.append(spot)
        page, y, x = spot[:3]; pages[page][y:y + h, x:x + w] = im; g = GAP // 2; oh, ow = ready[n][0].shape[:2]
        if ready[n][1] is not None: glows[page][y + g:y + g + oh, x + g:x + g + ow] = ready[n][1]
        spot[2] += w; places[n] = dict(page=page, rect=[x + g, y + g, ow, oh])
    q = lambda a: (a.clip(0, 1) * 255 + .5).astype("u1")
    for i, (p, g) in enumerate(zip(pages, glows)):
        Image.fromarray(q(p)).save(target / f"page_{i}.png")
        Image.fromarray(q((g[::2, ::2] + g[1::2, ::2] + g[::2, 1::2] + g[1::2, 1::2]) / 4)).save(target / f"glow_{i}.png")
    flows = [n for n, p in data["parts"].items() if "flow" in p["files"]]; rows, width = [], 0
    for n in flows:
        f = cv2.imread(str(data["parts"][n]["folder"] / data["parts"][n]["files"]["flow"]), cv2.IMREAD_UNCHANGED)[..., ::-1][..., :2]
        inside = ready[n][0][..., 3] > .5; near = distance_transform_edt(~inside, return_distances=False, return_indices=True); f = f[near[0], near[1]][::2, ::2]
        rows.append(f); width = max(width, f.shape[1])
    y, height = 0, sum(f.shape[0] for f in rows)
    if rows:
        sheet = np.zeros((height, width, 2), "<u2")
        for n, f in zip(flows, rows): sheet[y:y + f.shape[0], :f.shape[1]] = f; places[n]["flow"] = [0, y, f.shape[1], f.shape[0]]; y += f.shape[0]
        (target / "flow.raw").write_bytes(sheet.tobytes())
    parts = {n: dict(places[n], size=p["size"], pivot=p["pivot"], motion=p["motion"], gust=p["gust"], **({"repeats": True} if p.get("repeats") else {})) for n, p in data["parts"].items()}
    (target / "parts.json").write_text(json.dumps(dict(side=SIDE, pages=len(pages), flowSize=[width, height], home=data["home"], parts=parts, scenes=data["scenes"], **({"sky": data["sky"]} if "sky" in data else {})), separators=(",", ":")))
    return f"{name}: {len(parts)} parts on {len(pages)} pages, {sum(f.stat().st_size for f in target.iterdir()) // 1024} KB"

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
    for name, data in list(sets.items()):
        for n in [n for n in data["parts"] if homes.get(n, name) != name]: sets[homes[n]]["parts"][n] = data["parts"].pop(n)
        for k in [k for k, v in data["scenes"].items() if homes.get(v[0]["part"], name) != name]: v = data["scenes"].pop(k); sets[homes[v[0]["part"]]]["scenes"][k] = v
    sets = {name: data for name, data in sets.items() if data["parts"]}
    sets["Common"] = dict(home=9.6, parts=common, scenes={})
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(pack, sets.keys(), sets.values()): print(line)

if __name__ == "__main__": main()
