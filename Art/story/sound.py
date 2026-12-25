"""Puts the sounds under a filmed scene. Usage: sound.py FILM.mp4 CUES.txt SOUNDS_FOLDER OUT.mp4

CUES.txt is what StoryDump printed. Sounds that are missing are named and left out.
"""
import re, subprocess, sys
from pathlib import Path

def main(film, cues, sounds, out):
    inputs, chains = [], []
    for time, kind, name in re.findall(r'^\s*([\d.]+) (play|music)\("(\w+)"\)', Path(cues).read_text(), re.M):
        found = next((p for e in ("wav", "m4a") if (p := Path(sounds, f"{name}.{e}")).exists()), None)
        if not found: print("no sound called", name); continue
        inputs += ["-i", str(found)]; ms = int(float(time) * 1000); loud = .55 if kind == "play" and name != "finale" else 1
        chains.append(f"[{len(chains) + 1}:a]aresample=48000,aformat=channel_layouts=stereo,volume={loud},adelay={ms}|{ms}[a{len(chains)}]")
    mix = ";".join(chains) + ";" + "".join(f"[a{i}]" for i in range(len(chains))) + f"amix={len(chains)}:normalize=0,alimiter=limit=0.95[a]"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", film, *inputs, "-filter_complex", mix, "-map", "0:v", "-map", "[a]", "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", out], check=True)

if __name__ == "__main__": main(*sys.argv[1:])
