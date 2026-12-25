"""Checks the rendered files: loop joins, levels when played together, event coverage and quick starts."""
import json
import re
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

import ambience
import effects
import ground
import music
import pieces
from build import HERE, LUFS, MARGIN, MUSIC, OUT, decode
from synth import SR, band

bad = []
# Things in the scenery may begin softly. Everything that props.py makes is one of them.
GENTLE = tuple(n for n in effects.EFFECTS if effects.EFFECTS[n][0].__module__ == "props")


def expect(ok, text):
    print("ok  " if ok else "FAIL", text)
    if not ok:
        bad.append(text)


def join(x, a, b):
    """The step at the join, compared with the largest step between neighbours close to it."""
    near = np.concatenate([x[:, b - 200:b], x[:, a:a + 200]], 1)
    steps = np.abs(np.diff(near, axis=1)).max(1)
    return (np.abs(x[:, a] - x[:, b - 1]) / np.maximum(steps, 1e-6)).max()


names = list(MUSIC) + list(ambience.PLACES) + list(effects.EFFECTS)
with ThreadPoolExecutor(4) as pool:
    wav = dict(zip(names, pool.map(lambda n: decode(OUT / "wav" / f"{n}.wav"), names)))
    aac = dict(zip(names, pool.map(lambda n: decode(OUT / "aac" / f"{n}.m4a"), names)))

for n in names:
    looped = n in LUFS or effects.EFFECTS[n][2]
    if looped:
        for kind, x in (("wav", wav[n]), ("aac", aac[n])):
            a, b = MARGIN, wav[n].shape[1] - MARGIN
            step = join(x, a, b)
            expect(step <= 1.2, f"{n} {kind} loops without a click (step {step:.2f} of normal)")
            # A decoder that keeps the 1024 or 2112 padding frames must still get a clean loop.
            step = max(join(np.pad(x, ((0, 0), (d, 0))), a, b) for d in (1024, 2112))
            expect(step <= 1.2, f"{n} {kind} loops cleanly with decoder padding")
    else:
        x = np.abs(wav[n]).max(0)
        first = np.argmax(x > 0.1 * x.max()) / SR * 1000
        if not n.startswith(("jumped", "boulder_loosened", "steam", "nursery", "grapple_miss", "seal_lit", "sand_pour", "splash_out", "swim", "creature", "villager", "elara", "page_turn", "book",
                             "scroll", "lantern_out", "repair_", "shop_open", "spark", "finn_toy", "menu_open", "menu_close", "message", "music_opening",
                             "work_", "step_", "wind_gust", "thunder", "snow_slides", "leaves_kicked", "falling_star", "rainbow", "lamps_lit", "gate_") + GENTLE):
            expect(first < 12, f"{n} starts at once ({first:.1f} ms)")
        expect(x[0] < 0.01 and x[-50:].max() < 0.003, f"{n} starts and ends in silence")
    drift = min(wav[n].shape[1], aac[n].shape[1])
    expect(np.abs(aac[n][:, :drift] - wav[n][:, :drift]).std() < 0.35 * wav[n].std(), f"{n} AAC lines up with the WAV")

village = [n for n in MUSIC if n.startswith("music_village")]
second = [n for n in pieces.PIECES if n.endswith("_2")]
tension = ["music_danger", "music_low_lamp"]
for n in MUSIC:
    beats = (wav[n].shape[1] - 2 * MARGIN) / music.BEAT
    whole = music.BEATS if n in music.THEMES or n in village or n in second or n == "music_family" else beats
    expect(beats == whole and music.BEATS % beats == 0, f"{n} is {beats:g} beats long and fits the shared {music.BEATS}")
level = lambda x: 20 * np.log10(np.abs(x).max())
layers = [n for n in music.THEMES if n != "music_village"]
for n in layers:
    peak = max(level(wav[v] * 0.5 + wav[n]) for v in village)
    expect(peak < -1, f"any village at half volume under {n} peaks at {peak:.1f} dBFS")
for pairs in (zip(layers, layers[1:]), zip(village, village[1:]), [(n[:-2], n) for n in second]):
    for a, b in pairs:
        peak = level((wav[a] + wav[b]) * 0.5 ** 0.5)
        expect(peak < -1, f"halfway through a fade from {a} to {b} peaks at {peak:.1f} dBFS")
for n in tension:
    long = np.tile(wav[n][:, MARGIN:-MARGIN], 4)
    peak = max(level(wav[m][:, MARGIN:-MARGIN] * 0.7 + long) for m in layers + second)
    expect(peak < -1, f"{n} over any layer at 70% peaks at {peak:.1f} dBFS")
for n in ambience.PLACES:
    theme = n.replace("ambient", "music")
    if theme.startswith("music_village"):
        theme = "music_village_festival"  # the loudest it gets
    if theme in wav:
        # They drift against each other, so assume that their loudest moments meet.
        peak = 20 * np.log10(np.abs(wav[theme]).max() + np.abs(wav[n]).max())
        expect(peak < -1, f"{n} with its music never passes {peak:.1f} dBFS")

# A phone speaker gives very little below about 300 Hz, so every sound needs something above it.
for n in names:
    m = wav[n].mean(0)
    share = 20 * np.log10(band(m, 300, order=4).std() / m.std())
    expect(share > -9, f"{n} survives a phone speaker ({share:.1f} dB)")

swift = (HERE.parent / "GameCore/Sources/GameCore/Game.swift").read_text()
cases = re.findall(r"\b(\w+)\b(?:\([^)]*\))?", " ".join(re.findall(r"case (.*)", swift.split("enum Event")[1].split("}")[0])))
snake = lambda c: re.sub(r"([A-Z])", lambda k: "_" + k[1].lower(), c)
# Events whose sounds are named after the thing rather than the event.
named = {"grappled": "grapple_hit", "grappleMissed": "grapple_miss", "poured": "sand_pour", "splashed": "splash_in",
         "surfaced": "splash_out", "swam": "swim"}
for c in cases:
    expect(any(n.startswith(named.get(c, snake(c))) for n in names), f"Event.{c} has a sound")

world = (HERE.parent / "GameCore/Sources/GameCore/World.swift").read_text()
members = lambda kind: re.findall(r"\w+", " ".join(re.findall(r"^    case (.*)", re.search(rf"enum {kind}\b(.*?)\n    public var", world, re.S)[1], re.M)))
for m in set(members("Material")) - {"air", "boulder", "bedrock", "seal"}:
    expect(all(f"{kind}_{m.lower()}_{i}" in names for kind in ("hit", "broke") for i in (1, 2, 3)), f"Material.{m} has its sounds")
for o in members("Ore"):
    expect(f"collected_{o}" in names, f"Ore.{o} has a sound")

scenery = (HERE.parent / "GameCore/Sources/Scenery/GroundMap.swift").read_text()
pictures = set(json.loads((HERE.parent / "Assets/World/Ground/materials.json").read_text()))
for name, (dig, walk) in ground.GROUNDS.items():
    expect(name in pictures, f"ground {name} is a picture that exists")
    expect(not dig or all(f"{kind}_{dig}_{i}" in names for kind in ("hit", "broke") for i in (1, 2, 3)), f"ground {name} can be dug")
    expect(not walk or (f"landed_{walk}" in names and all(f"step_{walk}_{i}" in names for i in (1, 2, 3, 4))), f"ground {name} can be walked on")
used = set(re.findall(r'"(\w+)"', scenery.split("static func ground")[1].split("static func wall")[0]))
expect(used <= set(ground.GROUNDS), f"every ground that the game digs has its sounds {used - set(ground.GROUNDS) or ''}")
walls = {n for n in pictures if "wall" in n}
expect(pictures - walls == set(ground.GROUNDS), f"every picture of ground has its sounds {(pictures - walls) ^ set(ground.GROUNDS) or ''}")
for sky in set(json.loads((HERE.parent / "Assets/World/skies.json").read_text())["skies"]) - {"evening"}:
    expect(f"ambient_village_{sky}" in names, f"the village has its own air at {sky}")
for n in [n for n in names if n.startswith("hit_")]:
    expect(wav[n].shape[1] <= 0.31 * SR, f"{n} is short enough to repeat")

village_swift = (HERE.parent / "GameCore/Sources/GameCore/Village.swift").read_text()
repairs = re.findall(r"\w+", " ".join(re.findall(r"^    case (.*)", village_swift.split("enum Repair")[1].split("public var")[0], re.M)))
for r in repairs:
    expect(f"repair_{r.lower()}" in names, f"Repair.{r} has a sound")
for p in re.findall(r"case \.(\w+): \"", village_swift.split("var charm")[1].split("}")[0]):
    expect(f"charm_{p.lower()}" in names, f"Place.{p} has a sound")

print(len(bad), "problems")
sys.exit(bool(bad))
