"""Packs what the app needs into Audio/out/app-sounds.zip: AAC music and ambience, WAV effects and the two tables.

The effects are packed at 16 bits, which saves a third. The masters in Audio/out/wav keep 24.
"""
import json
import subprocess
import zipfile
from concurrent.futures import ThreadPoolExecutor

from build import LUFS, OUT


def small(name):
    path = OUT / "app" / f"{name}.wav"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", OUT / "wav" / f"{name}.wav", "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-af", "aresample=dither_method=triangular", "-c:a", "pcm_s16le", path], check=True)
    return path


(OUT / "app").mkdir(exist_ok=True)
names = [e["name"] for e in json.loads((OUT / "sounds.json").read_text())]
with ThreadPoolExecutor(4) as pool:
    files = list(pool.map(lambda n: OUT / "aac" / f"{n}.m4a" if n in LUFS else small(n), names))
with zipfile.ZipFile(OUT / "app-sounds.zip", "w", zipfile.ZIP_DEFLATED) as pack:
    for file in [*files, OUT / "sounds.json", OUT / "grounds.json"]:
        pack.write(file, f"Sounds/{file.name}")
