"""Checks the rendered files: loop joins, levels when played together, event coverage and quick starts."""
import re
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

import ambience
import effects
import music
from build import HERE, MARGIN, OUT, decode
from synth import SR, band

bad = []


def expect(ok, text):
    print("ok  " if ok else "FAIL", text)
    if not ok:
        bad.append(text)


def join(x, a, b):
    """The step at the join, compared with the largest step between neighbours close to it."""
    near = np.concatenate([x[:, b - 200:b], x[:, a:a + 200]], 1)
    steps = np.abs(np.diff(near, axis=1)).max(1)
    return (np.abs(x[:, a] - x[:, b - 1]) / np.maximum(steps, 1e-6)).max()


names = list(music.THEMES) + list(ambience.PLACES) + list(effects.EFFECTS)
with ThreadPoolExecutor(4) as pool:
    wav = dict(zip(names, pool.map(lambda n: decode(OUT / "wav" / f"{n}.wav"), names)))
    aac = dict(zip(names, pool.map(lambda n: decode(OUT / "aac" / f"{n}.m4a"), names)))

for n in names:
    looped = n in music.THEMES or n in ambience.PLACES or effects.EFFECTS[n][2]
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
        if not n.startswith(("jumped", "boulder_loosened", "steam", "nursery", "grapple_miss", "seal_lit", "sand_pour", "splash_out", "swim")):
            expect(first < 12, f"{n} starts at once ({first:.1f} ms)")
        expect(x[0] < 0.01 and x[-50:].max() < 0.003, f"{n} starts and ends in silence")
    drift = min(wav[n].shape[1], aac[n].shape[1])
    expect(np.abs(aac[n][:, :drift] - wav[n][:, :drift]).std() < 0.35 * wav[n].std(), f"{n} AAC lines up with the WAV")

lengths = {wav[n].shape[1] for n in music.THEMES}
expect(lengths == {music.LENGTH + 2 * MARGIN}, "all seven music loops have the same length")
base = wav["music_village"]
for n in list(music.THEMES)[1:]:
    peak = 20 * np.log10(np.abs(base * 0.5 + wav[n]).max())
    expect(peak < -1, f"village at half volume under {n} peaks at {peak:.1f} dBFS")
for a, b in zip(list(music.THEMES)[1:], list(music.THEMES)[2:]):
    peak = 20 * np.log10((np.abs(wav[a] + wav[b]) * 0.5 ** 0.5).max())
    expect(peak < -1, f"halfway through a fade from {a} to {b} peaks at {peak:.1f} dBFS")
for n in ambience.PLACES:
    theme = n.replace("ambient", "music")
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

print(len(bad), "problems")
sys.exit(bool(bad))
