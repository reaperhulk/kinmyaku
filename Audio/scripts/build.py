"""Renders every sound to Audio/out (WAV masters and AAC) and writes the tables in Audio/README.md.

    pip install -r requirements.txt     (ffmpeg must also be on the path)
    python build.py [name ...]          (no names renders everything)
"""
import os

os.environ.setdefault("OMP_NUM_THREADS", "1")

import json
import re
import struct
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

import ambience
import company  # adds its sounds to effects.EFFECTS and ambience.PLACES
import creatures  # this, impacts, moves, neighbours, props, story, treasures, weather and work add their sounds to effects.EFFECTS
import story
import districts  # adds to ambience.PLACES and pieces.PIECES
import effects
import ground
import impacts
import moves
import music
import neighbours
import pieces
import places
import garden
import finns_doors
import bell_hall
import props
import seasons  # adds to pieces.PIECES
import treasures
import weather
import work
from synth import SR

HERE = Path(__file__).resolve().parent.parent
OUT = HERE / "out"
# Loops carry a second of themselves on each side, so AAC padding never lands inside the loop.
MARGIN = SR
# Places are all equally loud. The ambient loops sit well under the music.
MUSIC = {**dict.fromkeys(music.THEMES, music), **dict.fromkeys(pieces.PIECES, pieces)}
LUFS = {**dict.fromkeys(music.THEMES, -20.0), **{n: lufs for n, (_, lufs) in pieces.PIECES.items()},
        **dict.fromkeys(ambience.PLACES, -32.0)}


def write_wav(path, x, loop=None):
    """24-bit WAV, with the loop points in a standard `smpl` chunk."""
    data = np.clip(np.round(x.T * 8388607), -8388608, 8388607).astype("<i4")
    raw = data.reshape(-1, 1).view("u1").reshape(-1, 4)[:, :3].tobytes()
    ch = x.shape[0]
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, ch, SR, SR * ch * 3, ch * 3, 24)
    chunks += b"data" + struct.pack("<I", len(raw)) + raw + b"\0" * (len(raw) % 2)
    if loop:
        body = struct.pack("<9I", 0, 0, 10 ** 9 // SR, 60, 0, 0, 0, 1, 0)
        body += struct.pack("<6I", 0, 0, loop[0], loop[1] - 1, 0, 0)  # the end frame is inclusive here
        chunks += b"smpl" + struct.pack("<I", len(body)) + body
    path.write_bytes(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


def decode(path):
    probe = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels,sample_rate", "-of", "csv=p=0", path],
                           capture_output=True, text=True, check=True).stdout.strip().split(",")
    assert int(probe[0]) == SR, path
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, int(probe[1])).T


def loudness(path):
    log = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"],
                         capture_output=True, text=True).stderr.split("Summary:")[-1]
    pick = lambda key: float(re.search(key + r":\s+(-?[\d.]+|-inf|nan)", log)[1])
    return pick("I"), pick("Peak")


def build(name):
    is_music, is_ambience = name in MUSIC, name in ambience.PLACES
    x = (MUSIC[name] if is_music else ambience if is_ambience else effects).render(name)
    looped = is_music or is_ambience or effects.EFFECTS[name][2]
    frames, loop = x.shape[1], None
    if looped:
        x = np.concatenate([x[:, -MARGIN:], x, x[:, :MARGIN]], 1)
        loop = [MARGIN, MARGIN + frames]
    wav, aac = OUT / "wav" / f"{name}.wav", OUT / "aac" / f"{name}.m4a"
    if name in LUFS:
        write_wav(wav, x * 0.5 / np.abs(x).max())
        x = x * 0.5 / np.abs(x).max() * 10 ** ((LUFS[name] - loudness(wav)[0]) / 20)
    write_wav(wav, x, loop)
    rate = "192k" if is_music else "160k" if len(x) == 2 else "96k"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-map_metadata", "-1", "-c:a", "aac",
                    "-b:a", rate, "-movflags", "+faststart", aac], check=True)
    lufs, peak = loudness(aac)
    return dict(name=name, channels=len(x), frames=x.shape[1], seconds=round(x.shape[1] / SR, 3),
                loop=loop, lufs=lufs, peak=peak)


def main(names):
    for kind in ("wav", "aac"):
        (OUT / kind).mkdir(parents=True, exist_ok=True)
    every = list(MUSIC) + list(ambience.PLACES) + list(effects.EFFECTS)
    listing = OUT / "sounds.json"
    known = {e["name"]: e for e in json.loads(listing.read_text())} if listing.exists() else {}
    with ProcessPoolExecutor(os.cpu_count()) as pool:
        for entry in pool.map(build, names or every):
            known[entry["name"]] = entry
            print(entry["name"], entry["seconds"], "s", entry["lufs"], "LUFS", entry["peak"], "dBTP")
    entries = [known[n] for n in every if n in known]
    listing.write_text(json.dumps(entries, indent=1))
    grounds = {name: {"dig": dig, "step": step} for name, (dig, step) in ground.GROUNDS.items()}
    (OUT / "grounds.json").write_text(json.dumps(grounds, indent=1))
    rows = ["| File | Length (s) | Frames | Channels | Loop start | Loop end |", "| --- | --- | --- | --- | --- | --- |"]
    for e in entries:
        start, end = e["loop"] or ("", "")
        rows.append(f"| {e['name']} | {e['seconds']:.3f} | {e['frames']} | {'stereo' if e['channels'] == 2 else 'mono'} | {start} | {end} |")
    readme = HERE / "README.md"
    if readme.exists():
        head, rest = readme.read_text().split("<!-- table -->\n")[0], readme.read_text().split("<!-- end -->")[-1]
        readme.write_text(head + "<!-- table -->\n" + "\n".join(rows) + "\n<!-- end -->" + rest)


if __name__ == "__main__":
    main(sys.argv[1:])
