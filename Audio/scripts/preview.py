"""Mixes tours of the game's sound, for listening only.

out/preview.m4a visits every place with its music, its ambience and some effects.
out/preview_tools.m4a is a run of the tools, sand and water, without music.
out/preview_music.m4a, preview_village.m4a and preview_creatures.m4a play the newer music and sounds one after another.
out/preview_weather.m4a is the village's air at each hour and in each weather, much louder than in the game.
out/preview_seasons.m4a is the music for the village at night, in snow and in spring, and for the shop, rooms and credits.
out/preview_town.m4a walks down the whole street, and preview_places.m4a is the music behind its doorways.
out/preview_moments.m4a has swings, selling, buying, tools and treasures, and preview_quests.m4a lanterns, letters and promises.
out/preview_ground.m4a digs and walks on every kind of ground, and preview_scenery.m4a plays the things that move.
out/preview_ambience.m4a plays the ambient loops alone, much louder than in the game.
"""
import subprocess

import numpy as np

import ambience
import effects

import ground
from build import MARGIN, OUT, decode, write_wav
from synth import SR, rng

STAGE = 28  # seconds in each place
# Name of the place, second of the music to start from, rock, and effects to play.
SCENES = [
    ("village", 0, None, ["menu_tap", "coins", "repair"]),
    ("layer1_cedar_roots", 30, "clay", ["collected_copper", "collected_gold", "boulder_loosened", "boulder_landed"]),
    ("layer2_fire_and_ice", 60, "stone", ["collected_silver", "steam", "lamp_out", "cat_purr_loop"]),
    ("layer3_rose_city", 88, "hardrock", ["collected_amethyst", "too_hard_1", "hurt", "collected_gold"]),
    ("layer4_red_earth", 52, "hardrock", ["collected_amethyst", "collected_gold", "jumped_1", "landed_hard"]),
    ("layer5_edge_of_the_sea", 52, "stone", ["collected_silver", "found_stamp", "jumped_2", "landed_soft"]),
    ("seam", 54, None, ["reached_seam", "collected_gold", "collected_gold"]),
]

def load(name):
    return decode(OUT / "wav" / f"{name}.wav")

def loop(name, start, n):
    x = load(name)
    return np.take(x[:, MARGIN:-MARGIN], np.arange(start * SR, start * SR + n), axis=1, mode="wrap")

def tour(pieces, stage, overlap=3):
    """Plays stereo pieces one after another, each fading into the next."""
    fade = overlap * SR
    out = np.zeros((2, len(pieces) * stage * SR + fade))
    ramp = np.sin(np.linspace(0, np.pi / 2, fade))
    for i, x in enumerate(pieces):
        x[:, :fade] *= ramp
        x[:, -fade:] *= ramp[::-1]
        out[:, i * stage * SR:][:, :x.shape[1]] += x
    return out * min(1, 0.85 / np.abs(out).max())

def scene(place, start, material, extras):
    r = rng(f"preview{place}")
    n = (STAGE + 3) * SR
    out = loop(f"music_{place}", start, n) + loop(f"ambient_{place}", 0, n)
    at = 5.0
    for k, extra in enumerate(extras):
        hits = [f"hit_{material}_{j % 3 + 1}" for j in range(3)] + [f"broke_{material}_{k % 3 + 1}"] if material else []
        for j, name in enumerate(hits + [extra]):
            i = int((at + 0.2 * min(j, 3) + (0.75 if name == "boulder_landed" else 0)) * SR)
            x = load(name)[:, :n - i]
            out[:, i:i + x.shape[1]] += x * r.uniform(0.9, 1)
        at += 5.5
    return out

def save(name, x):
    wav = OUT / f"{name}.wav"
    write_wav(wav, x)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "aac", "-b:a", "192k",
                    "-movflags", "+faststart", OUT / f"{name}.m4a"], check=True)
    wav.unlink()

def seasons():
    """The village by night, in snow and in spring, then the shop, a hand-made room, Finn's room and the credits."""
    return [("music_village_night", 60, 28), ("music_village_snow", 0, 26), ("music_village_blossom", 44, 30), ("music_shop", 14, 24),
            ("music_rooms", 14, 24), ("music_finns_room", 0, 28), ("music_credits", 14, 74)], 2

def town():
    """A walk down the whole street, with everything mended: the festival piece goes on, and the players around her change."""
    parts = ["harbour", "market", None, "crafts", "temple"]
    stage, over = 24, 5
    n = (len(parts) * stage + over) * SR
    out = loop("music_village_lively", 0, n) + loop("ambient_village_day", 0, n)
    for k, part in enumerate(parts):
        print(stamp(k * stage), part or "centre, with the fiddler")
        a, b = k * stage * SR, min(n, (k * stage + stage + over) * SR)
        ramp = np.clip(np.minimum(np.arange(b - a), np.arange(b - a)[::-1]) / (over * SR), 0, 1)
        for name, gain in [(f"music_town_{part}", 1), (f"ambient_town_{part}", 1.6)] if part else [("music_town_fiddler", 1)]:
            out[:, a:b] += loop(name, 0, n)[:, a:b] * ramp * gain
    out[:, -3 * SR:] *= np.linspace(1, 0, 3 * SR)
    return out * min(1, 0.85 / np.abs(out).max())

def places():
    return [("music_lantern_path", 0, 34), ("music_hot_spring", 15, 28), ("music_climbing_kiln", 15, 28), ("music_tide_cave", 0, 30)], 2

def moments():
    """Tonight's single sounds, in the order in which a trip would bring them."""
    pick = lambda start: [n for n in effects.EFFECTS if n.startswith(start)]
    names = [(f"swing_{k}", .1) for k in (1, 2, 3)] + [(f"swing_fine_{k}", .1) for k in (1, 2, 3)]
    for hide, kind in (("soft", "piglet"), ("soft", "penguin"), ("shell", "scorpion"), ("spines", "echidna"), ("wet", "puffer")):
        names += [(f"strike_{hide}_1", -.2), (f"creature_{kind}_knocked", .2)]
    names += [("collected_copper", -.4)] + [(f"collected_copper_{k}", -.4) for k in (2, 3, 4)] + [("collected_copper_5", .3)] + pick("first_") + ["rope_home"]
    names += [(f"count_{ore}_{k}", -.14) for ore in ("copper", "silver", "amethyst", "opal", "pearl") for k in (1, 2, 3)] + ["sale_total_big"]
    names += [("made_pickaxe", 0), "level_2", ("made_boots", 0), "level_4", ("made_lamp", 0), "level_6", "made_rocket", "achievement", "achievement_secret"]
    names += ["umbrella_opens", ("cracker_lit", -.1), "cracker_blast_1", ("rocket_start", -.2), "rocket_spent", ("ground_dive", -.15), "ground_smash_1", "daruma_rises", "station_whistle"]
    return names + [n for n in pick("treasure_") if n != "treasure_shelved"]

def quests():
    pick = lambda start: [n for n in effects.EFFECTS if n.startswith(start)]
    return ["promise_made", "doorway_in"] + pick("painting_") + pick("lantern_lit_") + ["hall_opens", "letter_found", "letter_given", "promise_kept", "spring_returns", "kiln_lit", "kiln_opened", "tide_turns"]

def album():
    """The newer music, a stretch of each piece. The village plays the same bars at every stage of its mending."""
    stops = [("music_village_broken", 0, 15), ("music_village_waking", 15, 15), ("music_village", 60, 15), ("music_village_lively", 60, 15),
             ("music_village_festival", 60, 22), ("music_title", 0, 32), ("music_layer1_cedar_roots_2", 45, 24), ("music_layer2_fire_and_ice_2", 52, 24),
             ("music_layer3_rose_city_2", 22, 24), ("music_layer4_red_earth_2", 45, 24), ("music_layer5_edge_of_the_sea_2", 52, 24),
             ("music_low_lamp", 0, 12), ("music_danger", 0, 14), ("music_opening", None, 26), ("music_family", 38, 44)]
    return stops, 2

def sequence(gap, names):
    """Sounds one after another. A name may bring its own gap."""
    at, out, marks = 0.3, [], []
    for item in names:
        name, wait = item if isinstance(item, tuple) else (item, gap)
        x = load(name)
        out.append((at, x))
        marks.append((at, name))
        at += x.shape[1] / SR + wait
    total = np.zeros((2, int((at + 0.5) * SR)))
    for start, x in out:
        i = int(start * SR)
        total[:, i:i + x.shape[1]] += x
    return total * 0.85 / np.abs(total).max(), marks

def stamp(at):
    return f"{int(at // 60)}:{int(at % 60):02d}"

def play_album(album):
    stops, overlap = album()
    out, at = np.zeros((2, sum(n for *_, n in stops) * SR + overlap * SR)), 0
    ramp = np.sin(np.linspace(0, np.pi / 2, overlap * SR))
    for name, start, length in stops:
        n = (length + overlap) * SR
        x = load(name) if start is None else loop(name, start, n)
        x = np.pad(x, ((0, 0), (0, max(0, n - x.shape[1]))))[:, :n].copy()
        if start is not None:
            x[:, :len(ramp)] *= ramp
        x[:, -len(ramp):] *= ramp[::-1]
        out[:, at * SR:at * SR + n] += x
        print(stamp(at), name)
        at += length
    return out * min(1, 0.85 / np.abs(out).max())

def neighbourhood():
    names = [n for n in effects.EFFECTS]
    pick = lambda start: [n for n in names if n.startswith(start)]
    return pick("repair_") + pick("charm_") + ["found_ability"] + pick("found_elara_") + pick("elara_") + pick("finn_") \
        + pick("villager_") + pick("book_") + pick("page_") + pick("shop_") + ["tool_made", "message", "game_start"] + pick("menu_")

def digging():
    """Three steps, three blows and the break, for every kind of ground."""
    kinds = list(ground.HITS)
    walk = {dig: step for dig, step in ground.GROUNDS.values() if dig and step}
    out = np.zeros((2, int((len(kinds) * 2.6 + 1.5) * SR)))
    for k, kind in enumerate(kinds):
        start = 0.3 + 2.6 * k
        feet = f"step_{walk[kind]}" if kind in walk else "step"
        cues = [(0.3 * j, f"{feet}_{j + 1}") for j in range(3)]
        cues += [(1.0 + 0.2 * j, f"hit_{kind}_{j + 1}") for j in range(3)] + [(1.6, f"broke_{kind}_1")]
        print(stamp(start), kind, "walked on as", feet)
        for at, name in cues:
            x, i = load(name), int((start + at) * SR)
            out[:, i:i + x.shape[1]] += x
    return out * 0.85 / np.abs(out).max()

def scenery():
    """Everything in props.py and work.py, and the moments in weather.py. Loops are heard for three seconds."""
    parts = []
    for name, (make, _, looped) in effects.EFFECTS.items():
        if make.__module__ in ("props", "work", "weather") and not name.endswith(("_2", "_3")) or name.startswith("gate_"):
            x = load(name) if not looped else loop(name, 0, 3 * SR)
            if looped:
                x = x * np.minimum(1, np.minimum(np.arange(3 * SR), np.arange(3 * SR)[::-1]) / (0.4 * SR))
            parts.append((name, x * 0.2 / max(np.abs(x).max(), 1e-9)))  # evened out, for listening
    at, out = 0.3, np.zeros((2, sum(x.shape[1] for _, x in parts) + SR))
    for name, x in parts:
        out[:, int(at * SR):][:, :x.shape[1]] += x
        print(stamp(at), name)
        at += max(0.5, x.shape[1] / SR * 0.8)
    return out[:, :int((at + 1.5) * SR)] * 4

def tools():
    """(second, sound), and for a loop how long to play it."""
    cues = [(0.4 + 0.33 * k, f"step_{k % 4 + 1}") for k in range(8)]
    for m, material in enumerate(["sand", "denserock", "ancientrock"]):
        cues += [(3.6 + 1.9 * m + 0.2 * k, f"hit_{material}_{k + 1}") for k in range(3)] + [(4.2 + 1.9 * m, f"broke_{material}_1")]
    cues += [(9.6 + 0.5 * k, f"sand_pour_{k % 3 + 1}") for k in range(5)]
    cues += [(13, "grapple_miss"), (14, "grapple_hit"), (14.15, "grapple_reel", 1.4)]
    cues += [(16.6, "seal_lit"), (17.4, "seal_broken"), (19.6, "collected_opal")]
    cues += [(21.6, "splash_in"), (22, "underwater", 6)] + [(22.8 + 0.8 * k, f"swim_{k % 3 + 1}") for k in range(5)]
    cues += [(25.4, "collected_pearl"), (27, "breath_low"), (28, "splash_out"), (29.6, "splash_in_hard")]
    out = np.zeros((2, int(31.5 * SR)))
    for at, name, *length in cues:
        x = loop(name, 0, int(length[0] * SR)) if length else load(name)
        if length:
            edge = np.minimum(np.arange(x.shape[1]), np.arange(x.shape[1])[::-1]) / (0.3 * SR)
            x = x * np.minimum(1, edge)
        i = int(at * SR)
        out[:, i:i + x.shape[1]] += x
    return out * 0.85 / np.abs(out).max()

def skies():
    names = [n for n in ambience.PLACES if n.startswith("ambient_village")]
    for k, name in enumerate(names):
        print(stamp(k * 13), name)
    return tour([loop(name, 12, 16 * SR) * 5 for name in names], 13)

if __name__ == "__main__":
    save("preview_weather", skies())
    save("preview_ground", digging())
    save("preview_scenery", scenery())
    save("preview_music", play_album(album))
    save("preview_seasons", play_album(seasons))
    save("preview_town", town())
    save("preview_places", play_album(places))
    for title, names in (("preview_village", neighbourhood()), ("preview_creatures", [n for n in effects.EFFECTS if n.startswith("creature_")]), ("preview_moments", moments()), ("preview_quests", quests())):
        x, marks = sequence(0.3, names)
        print(title, *(f"{stamp(at)} {name}" for at, name in marks), sep="\n")
        save(title, x)
    save("preview_tools", tools())
    save("preview", tour([scene(*s) for s in SCENES], STAGE))
    save("preview_ambience", tour([loop(name, 0, 15 * SR) * 4 for name in ambience.PLACES], 12))
