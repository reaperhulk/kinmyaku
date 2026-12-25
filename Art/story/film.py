"""Films a story scene without a Mac, with the same shader code as the app.

Usage: film.py FRAMES.bin WIDTH POINTS_WIDE POINTS_HIGH OUT.mp4 [FRAMES_PER_SECOND]     a film
       film.py FRAMES.bin WIDTH POINTS_WIDE POINTS_HIGH OUT_FOLDER                      one PNG for each frame

FRAMES.bin comes from the StoryDump tool in Story, for a play area of the same size in points.
Needs clang++, ffmpeg and GLM (set GLM to the folder that holds glm/). Prepared artwork is kept in FILM_CACHE.
"""
import json, os, struct, subprocess, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "preview"))
from preview import NAMES, SETS, WORLD, flow_inks, picture, rgb

CACHE = Path(os.environ.get("FILM_CACHE", Path(tempfile.gettempdir()) / "kinmyaku_film"))

def is_new(target, sources): return target.exists() and target.stat().st_mtime > max(p.stat().st_mtime for p in sources)

def ground():
    out = CACHE / "ground.art"
    if is_new(out, [*WORLD.glob("*.png"), *(WORLD / "Ground").iterdir()]): return out
    materials = json.loads((WORLD / "Ground/materials.json").read_text()); data = struct.pack("i", len(NAMES))
    for n in NAMES:
        m = materials[n]; inks = sum((rgb(c) for c in m["inks"] + (m["second"] or m["inks"])), [])
        data += struct.pack("36f", *inks, bool(m["second"]), m["glow"], m["tiles"], 0)
    noise = np.dstack([np.asarray(Image.open(WORLD / "noise.png").convert("RGB")), np.asarray(Image.open(WORLD / "grain.png").convert("L"))])
    out.write_bytes(data + picture(noise) + b"".join(picture(np.asarray(Image.open(WORLD / f"Ground/{n}.png").convert("RGBA"))) for n in NAMES))
    return out

def part_set(name):
    folder, out = WORLD / "Parts" / name, CACHE / f"{name}.art"
    if is_new(out, folder.iterdir()): return out
    sheet = json.loads((folder / "parts.json").read_text()); data = [struct.pack("i", sheet["pages"])]
    for i in range(sheet["pages"]):
        page = np.asarray(Image.open(folder / f"page_{i}.png")).astype(np.uint16)
        data += [picture(np.dstack([page[..., :3] * page[..., 3:] // 255, page[..., 3]]).astype("u1")), picture(np.asarray(Image.open(folder / f"glow_{i}.png").convert("RGBA")))]
    flows = [sheet["parts"][n] for n in sorted(sheet["parts"]) if "flow" in sheet["parts"][n]]; w, h = sheet["flowSize"]
    out.write_bytes(b"".join(data) + struct.pack("3i", len(flows), w, h) + b"".join(flow_inks(sheet, p) for p in flows) + ((folder / "flow.raw").read_bytes() if flows else b""))
    return out

def main(frames, width, wide, high, out, rate="30"):
    CACHE.mkdir(parents=True, exist_ok=True); tool = CACHE / "film"; shaders = HERE.parents[1] / "App/Kinmyaku"
    if not is_new(tool, [HERE / "film.cpp", shaders / "Print.h", shaders / "Parts.h", HERE.parent / "preview/metal_shim.h"]):
        subprocess.run(["clang++", "-std=c++20", "-O3", "-march=native", "-ffast-math", "-w", "-pthread", f"-I{os.environ['GLM']}", str(HERE / "film.cpp"), "-o", str(tool)], check=True)
    with open(frames, "rb") as f: count, = struct.unpack("i", f.read(4)); used = struct.unpack(f"{count}i", f.read(4 * count))
    w, h = int(width), int(int(width) * float(high) / float(wide) / 2 + .5) * 2
    film = subprocess.Popen([str(tool), frames, str(ground()), width, wide, high, *(f"{i}:{part_set(SETS[i])}" for i in used)], stdout=subprocess.PIPE)
    if out.endswith(".mp4"):
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", rate, "-i", "-", "-c:v", "libx264", "-preset", "medium",
                        "-crf", "19", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out], stdin=film.stdout, check=True)
    else:
        Path(out).mkdir(parents=True, exist_ok=True); n = 0
        while data := film.stdout.read(w * h * 3): Image.frombytes("RGB", (w, h), data).save(Path(out) / f"{n:04}.png"); n += 1
    if film.wait(): sys.exit(film.returncode)

if __name__ == "__main__": main(*sys.argv[1:])
