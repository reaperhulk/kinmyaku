"""Draws a still of the game without a Mac, with the same shader code as the app.

Usage: preview.py WIDTH SCENE.bin...      writes SCENE.png beside each file from the SceneDump tool in GameCore

Needs clang++ and GLM (set GLM to the folder that holds glm/). A tile is 168 pixels at the default 1320.
"""
import json, os, struct, subprocess, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
WORLD = HERE.parents[1] / "Assets/World"
SETS = ["Common", "Village", "CedarRoots", "FireAndIce", "RoseCity", "RedEarth", "EdgeOfTheSea", "Extras", "Nursery", "TheSeam",
        "MoreCedarRoots", "MoreFireAndIce", "MoreRoseCity", "MoreRedEarth", "MoreEdgeOfTheSea", "MoreTheSeam",
        "BackCedarRoots", "BackFireAndIce", "BackRoseCity", "BackRedEarth", "BackEdgeOfTheSea", "BackTheSeam",
        "MarksCedarRoots", "MarksFireAndIce", "MarksRoseCity", "MarksRedEarth", "MarksEdgeOfTheSea", "Thresholds", "Stamps", "Weather", "VillageSnow", "Shrine", "Festival", "Landings", "Story"]     # as in SceneName
NAMES = [n for n in __import__("re").search(r"names = \[(.*?)\]", (HERE.parents[1] / "GameCore/Sources/Scenery/GroundMap.swift").read_text(), 16).group(1).replace('"', "").replace("\n", "").replace(" ", "").split(",") if n]

def rgb(h): return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1]
def picture(im): return struct.pack("2i", im.shape[1], im.shape[0]) + np.ascontiguousarray(im).tobytes()

def stacked(folder, sheet):
    """The used rows of every page in one or two columns, as `strips` in PartSheet.swift counts them, with the colours multiplied by alpha, and the glow."""
    ink, glow = [], []
    for i in range(sheet["pages"]):
        end = max(p["rect"][1] + p["rect"][3] for p in sheet["parts"].values() if p["page"] == i); rows = min((end + 4 + 7) // 8 * 8, sheet["side"])
        page = np.asarray(Image.open(folder / f"page_{i}.png"))[:rows].astype(np.uint16); ink.append(np.dstack([page[..., :3] * page[..., 3:] // 255, page[..., 3]]).astype("u1"))
        glow.append(np.asarray(Image.open(folder / f"glow_{i}.png").convert("RGBA"))[:rows // 2])
    rows = [len(i) for i in ink]; columns = [[] for _ in range(2 if sum(rows) > 8192 else 1)]
    for i in sorted(range(len(rows)), key=lambda i: (-rows[i], i)) if len(columns) == 2 else range(len(rows)): min(columns, key=lambda c: sum(rows[k] for k in c)).append(i)
    high = max(sum(rows[i] for i in c) for c in columns)
    def stand(pages, high): return np.hstack([np.pad(c, ((0, high - len(c)), (0, 0), (0, 0))) for c in (np.vstack([pages[i] for i in c]) for c in columns)])
    return stand(ink, high), stand(glow, high // 2)

def flow_inks(sheet, part):
    m = next(m for m in part["motion"] if m["type"] == "flow"); w, h = sheet["flowSize"]; x, y, a, b = part["flow"]
    inks = sum((rgb(c) for c in m.get("colors", ["1d3f68", "44708f", "93b0b0"])), [])
    return struct.pack("24f", *inks, x / w, y / h, a / w, b / h, m["bands"], m["speed"], m.get("wobble", .22), m.get("waves", 1.3), m.get("run", .09), m.get("rough", 0), 0, 0)

def sets_in(scene):
    """The numbers of the sets that a scene draws from."""
    data = Path(scene).read_bytes(); w, h, lamps, parts, batches = struct.unpack_from("5i", data); at = 44 + w * h * 4 + lamps * 24 + parts * 96
    return {struct.unpack_from("i", data, at + i * 16)[0] for i in range(batches)}

def main(width, scenes):
    used = set().union(*(sets_in(s) for s in scenes))
    materials = json.loads((WORLD / "Ground/materials.json").read_text()); data = struct.pack("i", len(NAMES))
    for n in NAMES:
        m = materials[n]; inks = sum((rgb(c) for c in m["inks"] + (m["second"] or m["inks"])), [])
        data += struct.pack("36f", *inks, bool(m["second"]), m["glow"], m["tiles"], NAMES.index(n))
    noise = np.dstack([np.asarray(Image.open(WORLD / "noise.png").convert("RGB")), np.asarray(Image.open(WORLD / "grain.png").convert("L"))])
    data += picture(noise) + b"".join(picture(np.asarray(Image.open(WORLD / f"Ground/{n}.png").convert("RGBA"))) for n in NAMES)
    data += struct.pack("i", len(SETS))
    for number, s in enumerate(SETS):
        folder = WORLD / "Parts" / s; sheet = json.loads((folder / "parts.json").read_text())
        data += b"".join(map(picture, stacked(folder, sheet))) if number in used else picture(np.zeros((1, 1, 4), "u1")) * 2
        flows = [sheet["parts"][n] for n in sorted(sheet["parts"]) if "flow" in sheet["parts"][n]]; w, h = sheet["flowSize"]
        data += struct.pack("3i", len(flows), w, h) + b"".join(flow_inks(sheet, p) for p in flows) + ((folder / "flow.raw").read_bytes() if flows else b"")
    with tempfile.TemporaryDirectory() as t:
        Path(t, "art").write_bytes(data)
        subprocess.run(["clang++", "-std=c++20", "-O2", "-ffast-math", "-w", "-pthread", f"-I{os.environ['GLM']}", str(HERE / "preview.cpp"), "-o", f"{t}/preview"], check=True)
        subprocess.run([f"{t}/preview", f"{t}/art", str(width), *(str(Path(s).with_suffix(".ppm")) for s in scenes)], check=True)
        for s in scenes: im = Path(s).with_suffix(".ppm"); Image.open(im).save(im.with_suffix(".png")); im.unlink()

if __name__ == "__main__": main(int(sys.argv[1]), sys.argv[2:])
