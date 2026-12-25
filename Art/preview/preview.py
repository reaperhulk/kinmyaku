"""Draws a still of the game's print look without a Mac. Usage: preview.py OUT.png [WIDTH HEIGHT TIME]

Needs clang++ and GLM (set GLM to the folder that holds glm/). The scene is the small map below.
"""
import json, os, struct, subprocess, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
WORLD = HERE.parents[1] / "Assets/World"
NAMES = ["soil", "clay", "stone", "hard", "wall1", "wall2"]
# s soil, c clay, t stone, h hard rock, . open, 1-3 damaged clay. The first row is just below the village.
MAP = """
ssss.sssssss
ssss.sscssss
scss.sssscss
sccs.sssccss
ccc......ccs
ct........1c
cc........2c
ccc...cc.ccc
cctc..ct.tcc
ctt...cc.ttc
ctt.cccc..tt
thtt.....ttt
thht..htthtt
tthhthhhtttt
thhhhhtthhht
"""

def main(out, width=1320, height=2868, time=0.):
    rows = MAP.split()
    kind = {"s": 1, "c": 2, "t": 3, "h": 4, ".": 0, "1": 2, "2": 2, "3": 2}
    cells = bytearray()
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            fresh = 255 if (x, y) == (9, 6) else 0
            cells += bytes([kind[c], 4 if y < 8 else 5, int(c) * 80 if c.isdigit() else 0, fresh])
    lamps = [(6.4, 5.3, 6.5, 1, 0, 0), (8.6, 11.3, 3.2, .8, 0, 0), (3.4, 10.6, 2.4, .6, 1, 0)]
    materials = json.loads((WORLD / "Ground/materials.json").read_text())
    rgb = lambda h: [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1]
    data = struct.pack("4i5f", len(rows[0]), len(rows), len(NAMES), len(lamps), 1.6, -3.5, 168. * width / 1320, 3. * width / 1320, time) + cells
    for lamp in lamps: data += struct.pack("6f", *lamp)
    for n in NAMES:
        m = materials[n]
        inks = sum((rgb(c) for c in m["inks"] + (m["second"] or m["inks"])), [])
        data += struct.pack("36f", *inks, bool(m["second"]), m["glow"], m["tiles"], 0)
    for path in [WORLD / "noise.png"] + [WORLD / f"Ground/{n}.png" for n in NAMES]:
        im = Image.open(path).convert("RGBA")
        if path.name == "noise.png": im.putalpha(Image.open(WORLD / "grain.png").convert("L"))
        data += struct.pack("2i", *im.size) + im.tobytes()
    with tempfile.TemporaryDirectory() as t:
        Path(t, "in").write_bytes(data)
        subprocess.run(["clang++", "-std=c++20", "-O2", "-ffast-math", "-w", "-pthread", f"-I{os.environ['GLM']}", str(HERE / "preview.cpp"), "-o", f"{t}/preview"], check=True)
        subprocess.run([f"{t}/preview", f"{t}/in", f"{t}/out.ppm", str(width), str(height)], check=True)
        Image.open(f"{t}/out.ppm").save(out)

main(sys.argv[1], *map(int, sys.argv[2:4]), *map(float, sys.argv[4:5]))
