"""Writes places of points on moving parts, worked out by play.py, for the app's motion test.

Usage: motion_check.py street GameCore/Tests/SceneryTests/motion.json Art/parts/Village Art/parts/TownWest Art/parts/TownEast
The scene is in the first folder, and its parts are in all of them.
"""
import json, random, sys
from play import Stage

scene, out, folder, *more = sys.argv[1:]; stage = Stage(folder, scene); [stage.parts.update(json.load(open(f"{f}/parts.json"))["parts"]) for f in more]; random.seed(4); rows = []
for i, q in enumerate(stage.list):
    if q.get("repeat"): continue
    w, h = stage.parts[q["part"]]["size"]
    for _ in range(3):
        t = random.uniform(0, 60); drift = next((m for m in stage.parts[q["part"]]["motion"] if m["type"] == "drift"), None); far = 0
        if drift: far = drift["speed"] * t % drift["wrap"]; far -= drift["wrap"] if q["x"] + far > drift["wrap"] - 6 else 0
        x, y = q["x"] + far + random.uniform(-w, w) * .4, q["y"] + max(random.uniform(-h, h) * .4, -h * stage.parts[q["part"]]["pivot"][1])      # nothing is drawn above that
        u, v = stage.inverse(q, x, y, t); rows.append([i, *(round(float(a), 5) for a in (t, x, y, u, v))])
json.dump(rows, open(out, "w"), separators=(",", ":")); print(len(rows))
