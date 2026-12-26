"""Mixes tours of the game's sound, for listening only.

out/preview.m4a visits every place with its music, its ambience and some effects.
out/preview_tools.m4a is a run of the tools, sand and water, without music.
out/preview_music.m4a, preview_village.m4a and preview_creatures.m4a play the newer music and sounds one after another.
out/preview_weather.m4a is the village's air at each hour and in each weather, much louder than in the game.
out/preview_seasons.m4a is the music for the village at night, in snow and in spring, and for the shop, rooms and credits.
out/preview_town.m4a walks down the whole street, and preview_places.m4a is the music behind its doorways.
out/preview_moments.m4a has swings, selling, buying, tools and treasures, and preview_quests.m4a lanterns, letters and promises.
out/preview_underground.m4a walks, digs and slides through every layer with its music and air.
out/preview_compare.m4a, from "python preview.py folder", plays that against the sounds in the folder of an older version.
out/preview_ground.m4a digs and walks on every kind of ground, and preview_scenery.m4a plays the things that move.
out/preview_ambience.m4a plays the ambient loops alone, much louder than in the game.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.fft import irfft, rfft

import ambience
import effects
import ground
import synth as s
from build import MARGIN, MUSIC, OUT, decode, write_wav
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
    return ["promise_made", "doorway_in"] + pick("painting_") + pick("lantern_lit_") + ["hall_opens", "letter_found", "letter_given", "promise_kept", "spring_returns", "kiln_hearth_1", "kiln_hearth_2", "kiln_hearth_3", "kiln_hearth_4", "kiln_opened", "tide_turns"]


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


ECHOES = {"cedar_roots": (.35, .07), "fire_and_ice": (1.3, .13), "rose_city": (1.6, .14), "red_earth": (.8, .09), "edge_of_the_sea": (1.7, .13), "seam": (3.5, .18)}


def trip(kind, walk, ore, seed, folder=None, takes=5, echo=None):
    """Nine seconds of play: she walks, jumps, digs three tiles, takes what is in them and slides down a wall.

    `folder` holds the sounds of another version, to compare with, and `takes` says how many of each it had."""
    r = s.rng(f"trip {seed}")
    out = np.zeros((2, 10 * SR))
    last = {}

    def play(name, at, count=0, gain=1.0):
        if count:
            pick = r.choice([k for k in range(1, count + 1) if k != last.get(name)])
            last[name] = pick
            name = f"{name}_{pick}"
        path = (folder or OUT / "wav") / f"{name}.wav"
        if not path.exists():
            return
        x = decode(path)
        rate = r.uniform(.95, 1.05) if count else 1
        x = np.stack([np.interp(np.arange(0, x.shape[1] - 1, rate), np.arange(x.shape[1]), c) for c in x])
        i = int(at * SR)
        n = min(x.shape[1], out.shape[1] - i)
        out[:, i:i + n] += x[:, :n] * gain * (r.uniform(.82, 1) if count and not folder else 1)

    step = f"step_{walk}" if walk else "step"
    for k in range(6):
        play(step, .1 + .29 * k, 4 if folder else 6)
    play("jumped", 1.9, 3)
    play(f"landed_{walk or 'soft'}", 2.45)
    at = 2.9
    for k in range(3):
        for _ in range(4):
            play(f"hit_{kind}", at, takes)
            at += .2
        play(f"broke_{kind}", at, takes)
        if k:
            play(f"collected_{ore}", at + .03)
            play(f"clink_{ore}", at + .03, 4)
        at += .75
    if not folder:
        x = decode(OUT / "wav" / "wall_slide_loop.wav")[:, SR:SR + int(1.1 * SR)]
        i = int(at * SR)
        out[:, i:i + x.shape[1]] += np.stack([s.fade(c, .15, .15) for c in x])
    play("landed_hard", at + 1.15)
    if echo:
        length, share = ECHOES[echo]
        ir = s.room(f"cave {echo}", length, 3500, 0.012)
        n = out.shape[1] + ir.shape[1]
        wet = np.stack([irfft(rfft(out[c], n) * rfft(ir[c], n), n) for c in range(2)])[:, :out.shape[1]]
        out = out * (1 - share) + wet * share * np.sqrt((out ** 2).sum() / (wet ** 2).sum()) * 2
    return out


GROUND = [("soil", "", "copper", "cedar_roots"), ("stone", "rock", "silver", "cedar_roots"), ("ice", "ice", "amethyst", "fire_and_ice"), ("sandstone", "rock", "opal", "rose_city"),
          ("redearth", "", "amethyst", "red_earth"), ("limestone", "rock", "pearl", "edge_of_the_sea"), ("gold", "tile", "gold", "seam")]


def compare(before):
    """Each kind of ground twice: first as it was in the folder `before`, then as it is now."""
    parts = []
    for k, (kind, walk, ore, place) in enumerate(GROUND):
        print(f"{stamp(k * 21)} {kind} before, {stamp(k * 21 + 10.5)} after")
        for x in (trip(kind, walk, ore, k, before, 3), trip(kind, walk, ore, k, echo=place)):
            parts += [x, np.zeros((2, SR // 2))]
    return np.concatenate(parts, 1) * 1.6


def underground():
    """The same trips with the music and the air of their layers, at the levels of the game."""
    parts = []
    for k, (kind, walk, ore, place) in enumerate(GROUND):
        n = 10 * SR
        layer = "seam" if place == "seam" else next(m for m in MUSIC if m.startswith("music_layer") and m.endswith(place))[6:]
        x = trip(kind, walk, ore, k, echo=place) + loop(f"music_{layer}", 20, n) + loop(f"ambient_{layer}", 0, n)
        parts.append(np.stack([s.fade(c, .3, .3) for c in x]))
    return np.concatenate(parts, 1)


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


def company():
    """What was silent before: Finn's wall and his ride, the lanterns, the spring, and the wind above the clouds."""
    out = np.zeros((2, 66 * SR))

    def bed(name, start, length, gain=1.0):
        x = loop(name, 4, int(length * SR)) * gain
        edge = np.minimum(np.arange(x.shape[1]), np.arange(x.shape[1])[::-1]) / (1.5 * SR)
        i = int(start * SR)
        out[:, i:i + x.shape[1]] += x * np.minimum(1, edge)

    bed("ambient_layer1_cedar_roots", 0, 9)
    bed("music_finns_room", 3.5, 20, .6)
    bed("ambient_lantern_path", 23, 12)
    bed("music_lantern_path", 23, 12, .8)
    bed("stone_light_loop", 25, 9)
    bed("ambient_hot_spring", 35, 17)
    bed("music_hot_spring", 35, 17, .8)
    bed("spring_loop", 41, 11, .7)
    bed("ambient_village", 52, 7)
    bed("music_village", 52, 14, .7)
    bed("ambient_high_sky", 54.5, 11.5)
    bed("rocket_loop", 53.2, 2, .9)
    cues = [(.7, "wall_cracks_1"), (1.35, "wall_cracks_2"), (1.5, "finn_calls"), (2.5, "wall_falls"), (3.1, "nursery_opened"), (8, "found_finn"), (12.5, "finn_climbs"),
            (15.5, "jumped_1"), (16, "landed_soft"), (16, "finn_bounces_1"), (17.2, "jumped_2"), (17.7, "landed_soft"), (17.7, "finn_bounces_2"), (19, "finn_dozes"),
            (24.5, "lantern_lit_1"), (29, "lantern_lit_2"), (32, "gold_mote_1"), (36.5, "broke_clay_1"), (36.5, "basin_opens_1"), (39.5, "broke_clay_2"), (39.5, "basin_opens_2"),
            (41.5, "spring_returns"), (46, "monkeys_bathe_1"), (48.5, "monkeys_bathe_2"), (53, "rocket_start"), (55.2, "rocket_spent")]
    for at, name in cues:
        x = load(name)
        i = int(at * SR)
        x = x[:, :out.shape[1] - i]
        out[:, i:i + x.shape[1]] += x
    return out * 0.85 / np.abs(out).max()


def side_quests():
    """The walled garden to 0:36, the kiln to 0:52, the cave by the sea to 1:10, then the things in Finn's jars."""
    out = np.zeros((2, 98 * SR))

    def bed(name, start, end, gain=1.0):
        x = loop(name, 0, int((end - start) * SR)) * gain
        edge = np.minimum(np.arange(x.shape[1]), np.arange(x.shape[1])[::-1]) / (1.5 * SR)
        out[:, int(start * SR):int(start * SR) + x.shape[1]] += x * np.minimum(1, edge)

    for place, start, end in (("walled_garden", 0, 37), ("climbing_kiln", 36, 53), ("tide_cave", 52, 71)):
        bed(f"ambient_{place}", start, end)
        bed(f"music_{place}", start, end, .7)
    bed("almond_bees_loop", 28, 37)
    bed("kiln_fire_loop", 39, 53, .7)
    bed("music_finns_room", 70, 98, .35)
    cues = [(3, "mirror_turns_1"), (3.6, "seed_blooms_1"), (9, "mirror_turns_2"), (9.6, "seed_blooms_2"), (15, "mirror_turns_3"), (15.6, "seed_blooms_3"), (22, "mirror_turns_1"), (22.6, "garden_blooms")]
    cues += [(38.5 + 2.5 * k, f"kiln_hearth_{k + 1}") for k in range(4)] + [(47.5, "kiln_opened"), (54, "tide_falls"), (59, "tide_rises"), (64, "tide_turns")]
    at = 71
    for name in [n for n in effects.EFFECTS if n.startswith("keepsake_")]:
        cues.append((at, name))
        at += load(name).shape[1] / SR - .3
    for at, name in cues:
        x = load(name)[:, :out.shape[1] - int(at * SR)]
        out[:, int(at * SR):int(at * SR) + x.shape[1]] += x
    return out * 0.85 / np.abs(out).max()


def finns_doors():
    """The arch in the great hall, then his three doors from 0:09 and the pebble at 0:27."""
    out = np.zeros((2, 36 * SR))
    for name, gain in (("ambient_finns_doors", 1), ("music_finns_room", .8)):
        x = loop(name, 0, 28 * SR) * gain
        edge = np.minimum(np.arange(x.shape[1]), np.arange(x.shape[1])[::-1]) / (1.5 * SR)
        out[:, 8 * SR:] += x * np.minimum(1, edge)
    cues = [(.6, "door_listens_1"), (1.5, "way_opens")]
    for k in range(3):
        cues += [(10 + 5.5 * k, f"door_listens_{1 + k % 2}"), (10.9 + 5.5 * k, f"door_obeys_{k + 1}")]
    for at, name in cues + [(27.5, "pebble_given")]:
        x = load(name)[:, :out.shape[1] - int(at * SR)]
        out[:, int(at * SR):int(at * SR) + x.shape[1]] += x
    return out * 0.85 / np.abs(out).max()


def bell_hall():
    """The three phrases: the hall sings, she answers. The first time she gets the second one wrong."""
    out = np.zeros((2, 46 * SR))
    for name in ("ambient_bell_hall", "music_bell_hall"):
        x = loop(name, 0, 46 * SR)
        edge = np.minimum(np.arange(x.shape[1]), np.arange(x.shape[1])[::-1]) / (1.5 * SR)
        out += x * np.minimum(1, edge)
    cues, at = [], 2.0

    def phrase(bells, gap):
        nonlocal at
        for k in bells:
            cues.append((at, f"song_bell_{k}"))
            at += gap

    for bells, answer in (((1, 3, 2), (1, 3, 2)), ((2, 1, 4, 3), (2, 1, 3)), ((2, 1, 4, 3), (2, 1, 4, 3)), ((5, 3, 4, 1, 2), (5, 3, 4, 1, 2))):
        phrase(bells, .7)
        at += 1.2
        phrase(answer, .8)
        cues.append((at, "song_done" if bells == answer else "song_wrong"))
        at += 3.6 if bells == answer else 1.6
    for at, name in cues:
        x = load(name)[:, :out.shape[1] - int(at * SR)]
        out[:, int(at * SR):int(at * SR) + x.shape[1]] += x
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
    save("preview_underground", underground())
    if sys.argv[1:]:
        save("preview_compare", compare(Path(sys.argv[1])))
    save("preview_places", play_album(places))
    for title, names in (("preview_village", neighbourhood()), ("preview_creatures", [n for n in effects.EFFECTS if n.startswith("creature_")]), ("preview_moments", moments()), ("preview_quests", quests())):
        x, marks = sequence(0.3, names)
        print(title, *(f"{stamp(at)} {name}" for at, name in marks), sep="\n")
        save(title, x)
    save("preview_company", company())
    save("preview_side_quests", side_quests())
    save("preview_finns_doors", finns_doors())
    save("preview_bell_hall", bell_hall())
    save("preview_tools", tools())
    save("preview", tour([scene(*s) for s in SCENES], STAGE))
    save("preview_ambience", tour([loop(name, 0, 15 * SR) * 4 for name in ambience.PLACES], 12))
