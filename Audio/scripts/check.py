"""Checks the rendered files: loop joins, levels when played together, event coverage and quick starts."""
import json
import re
import sys
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor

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
GENTLE = tuple(n for n in effects.EFFECTS if effects.EFFECTS[n][0].__module__ in ("props", "company", "garden", "finns_doors", "bell_hall"))


# Though they are made by props.py's helpers, these answer something that she does.
PROMPT = ("wall_", "kiln_hearth", "mirror_turns", "seed_blooms", "garden_blooms", "door_obeys", "song_", "pebble_given", "basin_opens", "finn_dozes", "cracker_", "rocket_spent", "pierce", "wide_blow", "wall_grip", "ground_smash", "treasure_shelved", "daruma_rises", "vein_falls")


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


def one(n):
    """Everything that can be said about one file alone."""
    found = []
    expect = lambda ok, text: found.append((ok, text))
    wav, aac = decode(OUT / "wav" / f"{n}.wav"), decode(OUT / "aac" / f"{n}.m4a")
    if n in LUFS or effects.EFFECTS[n][2]:
        for kind, x in (("wav", wav), ("aac", aac)):
            a, b = MARGIN, wav.shape[1] - MARGIN
            step = join(x, a, b)
            expect(step <= 1.2, f"{n} {kind} loops without a click (step {step:.2f} of normal)")
            # A decoder that keeps the 1024 or 2112 padding frames must still get a clean loop.
            step = max(join(np.pad(x, ((0, 0), (d, 0))), a, b) for d in (1024, 2112))
            expect(step <= 1.2, f"{n} {kind} loops cleanly with decoder padding")
    else:
        x = np.abs(wav).max(0)
        first = np.argmax(x > 0.1 * x.max()) / SR * 1000
        if not n.startswith(("jumped", "boulder_loosened", "steam", "nursery", "grapple_miss", "seal_lit", "sand_pour", "splash_out", "swim", "creature", "villager", "elara", "page_turn", "book",
                             "scroll", "lantern_out", "repair_", "shop_open", "spark", "finn_toy", "menu_open", "menu_close", "message", "music_opening",
                             "work_", "swing", "gave_up", "gold_", "promise", "treasure_", "umbrella", "first_", "doorway", "tide_turns", "hall_opens", "made_", "rope_home", "hatch", "achievement", "step_", "finn_climbs", "finn_bounces", "finn_hides", "wind_gust", "thunder", "snow_slides", "leaves_kicked", "falling_star", "rainbow", "lamps_lit", "gate_") + GENTLE) or n.startswith(PROMPT):
            expect(first < 12, f"{n} starts at once ({first:.1f} ms)")
        expect(x[0] < 0.01 and x[-50:].max() < 0.003, f"{n} starts and ends in silence")
    drift = min(wav.shape[1], aac.shape[1])
    expect(np.abs(aac[:, :drift] - wav[:, :drift]).std() < 0.35 * wav.std(), f"{n} AAC lines up with the WAV")
    # A phone speaker gives very little below about 300 Hz, so every sound needs something above it.
    mono = wav.mean(0)
    share = 20 * np.log10(band(mono, 300, order=4).std() / mono.std())
    expect(share > -9, f"{n} survives a phone speaker ({share:.1f} dB)")
    return found


# "check.py mix" leaves out what only concerns single files, and "check.py coins count_gold_1" looks at those files first.
chosen = [n for n in names if n in sys.argv[1:]] if sys.argv[1:] else names
with ProcessPoolExecutor(4) as pool:
    for found in pool.map(one, chosen, chunksize=4):
        for ok, text in found:
            expect(ok, text)
together = list(MUSIC) + list(ambience.PLACES)
with ThreadPoolExecutor(4) as pool:
    wav = dict(zip(together, pool.map(lambda n: decode(OUT / "wav" / f"{n}.wav").astype("f4"), together)))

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

players = [n for n in MUSIC if n.startswith("music_town")]
for n in players:
    peak = max(level(wav[v] + wav[n]) for v in village)
    expect(peak < -1, f"{n} with any village piece peaks at {peak:.1f} dBFS")

swift = (HERE.parent / "GameCore/Sources/GameCore/Game.swift").read_text()
cases = re.findall(r"\b(\w+)\b(?:\([^)]*\))?", " ".join(re.findall(r"case (.*)", swift.split("enum Event")[1].split("}")[0])))
snake = lambda c: re.sub(r"([A-Z])", lambda k: "_" + k[1].lower(), c)
# Events whose sounds are named after the thing rather than the event.
named = {"grappled": "grapple_hit", "grappleMissed": "grapple_miss", "poured": "sand_pour", "splashed": "splash_in",
         "surfaced": "splash_out", "swam": "swim",
         "swung": "swing", "struck": "strike", "smashed": "broke_wood", "earned": "achievement", "lit": "lantern_lit", "gateOpened": "hall_opens",
         "rose": "daruma_rises", "healed": "heart_returns", "launched": "rocket_start", "stomped": "ground_smash", "exploded": "cracker_blast",
         "putBack": "pack_swap", "springReturned": "spring_returns", "tideTurned": "tide_rises", "turned": "mirror_turns", "bloomed": "seed_blooms", "obeyed": "door_obeys", "handedPebble": "pebble_handed"}
for c in cases:
    expect(any(n.startswith(named.get(c, snake(c))) for n in names), f"Event.{c} has a sound")

world = (HERE.parent / "GameCore/Sources/GameCore/World.swift").read_text()
members = lambda kind: re.findall(r"\w+", " ".join(re.findall(r"^    case (.*)", re.search(rf"enum {kind}\b(.*?)\n    public var", world, re.S)[1], re.M)))
for m in set(members("Material")) - {"air", "boulder", "bedrock", "seal"}:
    expect(all(f"{kind}_{m.lower()}_{i}" in names for kind in ("hit", "broke") for i in range(1, 6)), f"Material.{m} has its sounds")
for o in members("Ore"):
    expect(f"collected_{o}" in names and all(f"clink_{o}_{i}" in names for i in (1, 2, 3, 4)), f"Ore.{o} has its sounds")

scenery = (HERE.parent / "GameCore/Sources/Scenery/GroundMap.swift").read_text()
pictures = set(json.loads((HERE.parent / "Assets/World/Ground/materials.json").read_text()))
for name, (dig, walk) in ground.GROUNDS.items():
    expect(name in pictures, f"ground {name} is a picture that exists")
    expect(not dig or all(f"{kind}_{dig}_{i}" in names for kind in ("hit", "broke") for i in range(1, 6)), f"ground {name} can be dug")
    expect(not walk or (f"landed_{walk}" in names and all(f"step_{walk}_{i}" in names for i in range(1, 7))), f"ground {name} can be walked on")
used = set(re.findall(r'"(\w+)"', scenery.split("static func ground")[1].split("static func wall")[0]))
expect(used <= set(ground.GROUNDS), f"every ground that the game digs has its sounds {used - set(ground.GROUNDS) or ''}")
walls = {n for n in pictures if "wall" in n}
expect(pictures - walls == set(ground.GROUNDS), f"every picture of ground has its sounds {(pictures - walls) ^ set(ground.GROUNDS) or ''}")
for sky in set(json.loads((HERE.parent / "Assets/World/skies.json").read_text())["skies"]) - {"evening"}:
    expect(f"ambient_village_{sky}" in names, f"the village has its own air at {sky}")
for n in [n for n in names if n.startswith("hit_")]:
    expect(decode(OUT / "wav" / f"{n}.wav").shape[1] <= 0.31 * SR, f"{n} is short enough to repeat")

animals = (HERE.parent / "GameCore/Sources/GameCore/Creatures.swift").read_text().split("enum CreatureKind")[1].split("public enum")[0]
for kind in re.findall(r"\w+", " ".join(re.findall(r"^    case (.*)", animals, re.M))):
    expect(f"creature_{kind.lower()}_knocked" in names, f"CreatureKind.{kind} can be knocked back")

listed = {e["name"] for e in json.loads((OUT / "sounds.json").read_text())}
expect(listed == set(names), f"sounds.json lists every file {listed ^ set(names) or ''}")

village_swift = (HERE.parent / "GameCore/Sources/GameCore/Village.swift").read_text()
repairs = re.findall(r"\w+", " ".join(re.findall(r"^    case (.*)", village_swift.split("enum Repair")[1].split("public var")[0], re.M)))
for r in repairs:
    expect(f"repair_{r.lower()}" in names, f"Repair.{r} has a sound")
for p in re.findall(r"case \.(\w+): \"", village_swift.split("var charm")[1].split("}")[0]):
    expect(f"charm_{p.lower()}" in names, f"Place.{p} has a sound")

print(len(bad), "problems")
sys.exit(bool(bad))
