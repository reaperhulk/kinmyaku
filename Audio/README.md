# Kinmyaku sound

All music and effects are calculated by the scripts in `scripts/`. There are no samples or recordings, so there is nothing to license.

    pip install -r scripts/requirements.txt    # ffmpeg must also be installed
    python scripts/build.py                    # everything, about 7 minutes on 4 cores
    python scripts/build.py cat_purr_loop      # only the named sounds
    python scripts/check.py                    # loop joins, levels, event coverage
    python scripts/pack.py                     # out/app-sounds.zip, AAC loops and WAV effects for the app
    python scripts/preview.py                  # out/preview*.m4a, for listening

Output goes to `out/`, which git ignores:

- `out/wav/<name>.wav`: 48 kHz, 24-bit masters
- `out/aac/<name>.m4a`: AAC of the same sound
- `out/sounds.json`: the table below, for code to read
- `out/grounds.json`: which sounds suit each picture of ground

## Loops

Every loop has one extra second on each side: the end of the loop before it, and its beginning again after it. Decode the file, take frames from loop start up to but not including loop end, and repeat that range. Playing the whole file on repeat will not loop properly.

The extra second is there because AAC decoders can leave padding at the front. The loop stays clean even if the audio lands a couple of thousand frames late. The WAV files also carry the loop points in a `smpl` chunk.

In `AVAudioEngine`, copy those frames into an `AVAudioPCMBuffer` and schedule it with `.loops`.

## Layering the music

The first seven music loops have the same length, tempo (64 beats a minute) and chords, so any mix of them stays in time and in key. Start all seven players at the same `AVAudioTime`, keep them running, and only change their volumes.

| Where | Village | Its layer |
| --- | --- | --- |
| Village | 1.0 | 0 |
| Inside a layer | 0 to 0.5 | 1.0 |

Fades of 2 to 4 seconds suit the tempo. All seven are at -20 LUFS. `music_seam` is for the hall of gold and counts as a layer.

In the hall, start `reached_seam` first and bring `music_seam` in under it over about 4 seconds.

### More music

Everything here has the same tempo. Lengths are 128 beats unless noted.

| Music | Use |
| --- | --- |
| `music_village_broken`, `_waking`, `music_village`, `_lively`, `_festival` | The village as it is mended, from one koto to a full street. Suggested: from 0, 2, 6, 11 and 17 repairs |
| `music_<layer>_2` | A second piece for each layer |
| `music_title` (64 beats) | Title screen |
| `music_family` | The bathhouse scene after the ending. Music box first, the full village from 60 seconds |
| `music_village_night`, `_snow`, `_blossom` | In place of the village piece for that sky, once the village has had about 6 repairs. Before that, the broken and waking versions say more |
| `music_shop` (64 beats) | Any shop in the village |
| `music_rooms` (64 beats) | Hand-made rooms, in place of the layer's music |
| `music_finns_room` (64 beats) | Finn's room, in place of the layer's music |
| `music_credits` | Credits. The tune goes round ice, desert, red earth and sea, and everyone joins at 60 seconds. It plays with the `credits` scene in Story, whose layers change with its instruments |
| `music_low_lamp`, `music_danger` (32 beats) | Tension, played on top of a layer's music |

- The five village pieces share their chords, so fade between them at any moment, about 4 seconds. They get louder on purpose, from -23 to -19 LUFS.
- Night, snow and blossom share those chords too. For the shop, rooms, Finn's room and credits, take every other piece down to 0.
- The second pieces share a different chord plan. **Turn the village down to 0 while one plays**, or the two will clash. Swap a layer's two pieces every two or three times round, over about 4 seconds, starting where the loop starts.
- For `music_low_lamp` and `music_danger`, lower the layer's music to 0.7 and fade the tension in over about 2 seconds. Use one at a time. They fit over every layer piece.
- Only the pieces being heard need to be running. To bring one in, start it at the frame the others have reached, so that the beat matches. For a 32-beat loop, use the remainder.
- `music_opening` is a stereo WAV that plays once, timed to the 24-second opening: tremor at 5.0, shock at 6.2, the fall past the layers from 9 (one second for each), the bowl at 14.0, the spark from 14.9, Elara's leap at 19.0 and the last chord at 22.8. That chord is D, so start `music_village_broken` or `music_layer1_cedar_roots` from its beginning at 24.0. The opening rings on for 2.4 seconds over it. If the player skips, fade it over half a second.
- In `finale`, notes fall every 0.4 seconds from 9.1 to 11.5: seven, one for each seam of the bowl.

## Ambience

Each place has a quiet loop of its own, `ambient_<place>`, named to match its music. The Seam has one too. Start it on arrival and keep it running, faded in and out with the layer's music but as a separate volume.

- They have no beat or chords, so they don't need to start with the music. Each is 67 to 83 seconds long, so it meets a different part of the music each time round.
- They are at -32 LUFS, 12 below the music. If the music ever drops out, raise the ambience by about 6 dB so that the place still sounds alive.
- None of them contains anything like falling rock or a steam vent. Those sounds are warnings, so they should only ever mean the real thing.

## Effects

The app gets the effects at 16 bits (`pack.py` does this), which saves a third of their size.

Load the effects (not the music or ambience) from the WAV files, not the AAC ones. AAC can start tens of milliseconds late, which is noticeable on a pickaxe hit. The levels are already balanced against each other, so play them all at the same volume.

| Event | Sound |
| --- | --- |
| `hit(_, material)` | `hit_<material>_1` to `_3` |
| `broke(_, material)` | `broke_<material>_1` to `_3` |
| `collected(ore)` | `collected_<ore>` |
| `packFull` | `pack_full` |
| `tooHard` | `too_hard_1` to `_3` |
| `jumped` | `jumped_1` to `_3` |
| `landed(speed)` | `landed_soft`, or `landed_hard` from about speed 12 |
| `boulderLoosened` | `boulder_loosened`, as long as the 0.7 second shake |
| `boulderLanded` | `boulder_landed` |
| `found(.elara)`, `found(.stamp)`, `found(.finn)` | `found_elara`, `found_stamp`, `found_finn` |
| `nurseryOpened` | `nursery_opened`; start it about 2 seconds after `found_elara`, which arrives in the same step |
| `steamLift` | `steam_lift` |
| `reached(.fireAndIce)`, `reached(.roseCity)` | `reached_layer` |
| `reached(.seam)` | `reached_seam` (stereo) |
| `grappled`, `grappleMissed` | `grapple_hit`, `grapple_miss` |
| `sealLit`, `sealBroken` | `seal_lit`, `seal_broken` |
| `poured` | `sand_pour_1` to `_3` |
| `splashed(speed)` | `splash_in`, or `splash_in_hard` for a fast fall |
| `surfaced`, `swam` | `splash_out`, `swim_1` to `_3` |
| `hurt` | `hurt` |
| `fainted` | `fainted` |
| `lampOut` | `lamp_out` |

- Materials are in lower case in file names: `hardrock`, `denserock`, `ancientrock`. Sand is `sand`.
- There is no `hit` for boulder, bedrock or air, because the rules never send one. `broke_boulder` is for a boulder shattering on the player.
- Pick a variant at random, but not the same one twice running. A random playback rate from 0.96 to 1.04 adds more variety.
- `tooHard` repeats every 0.2 seconds while the player keeps pushing. Playing every second one is easier on the ears.
- `broke` and `collected` arrive together and are meant to overlap. So do `hurt` and `fainted`.
- `finale` (stereo) replaces `repair` when the shrine is mended. Fade all music out over about a second as it starts, because its last chord is G major and the loops are not. That chord lands at 12.3 seconds, a good moment for the message to appear. Bring the village back gently after it ends.
- `grapple_reel` is a loop for while the line pulls.
- `seal_lit` climbs for the 0.8 seconds that a seal takes to warm. If the beam slips off early, fade `seal_lit` out rather than cutting it.
- `step_1` to `_4` are footsteps. They and `sand_pour` are very quiet because they repeat so often.
- Play `breath_low` when air is short. `underwater` is a loop for while the player's head is below the surface. Dropping the music by about 6 dB at the same time makes the change clearer.
- Not tied to an event: `coins` (selling), `repair` (stereo), `lift_ride` (up or down), `menu_tap`, `steam` (start it when a vent starts blowing; it fills the 1.2 seconds), `steam_loop` (steady steam, for the bathhouse) and `cat_purr_loop` (Elara). Fade every one of these loops in and out over about 0.3 seconds.

## Story, village and creature sounds

Names are in lower case throughout, so `stampOffice` is `stampoffice` and `frilledLizard` is `frilledlizard`.

| When | Sound |
| --- | --- |
| Opening and ending | `quake`, `bowl_breaks`, `spark_rises`, `lantern_out`, `scroll_unrolls`, `firework_1` to `_3` |
| A building is mended or tapped | `repair_<building>`. After `repair`, start it about 2.5 seconds in |
| A stamp is found or worn | `charm_<place>`: a phrase on an instrument from its layer. After `found_stamp`, start it about 1.2 seconds in. `charm_off` takes one off |
| A new tool is found | `found_ability` |
| Elara is found | `found_elara_1` to `_5`, one for each layer from the top, in place of `found_elara` |
| Elara about the village | `elara_meow_1` to `_3`, `elara_chirrup` |
| Finn | `finn_toy`, `finn_steps`, `finn_music_box` |
| Villagers | `villager_<elder, man, woman, child>_<hello, hum, ask, thanks, laugh, wonder>`. Wordless |
| Stamp book | `book_open`, `book_close`, `page_turn_1` to `_3` |
| Shop | `shop_open`, `shop_close`, `shop_buy`; `tool_made` for a better tool |
| Menus | `menu_open`, `menu_close`, `menu_back`, `menu_select`, `menu_slide`, `menu_on`, `menu_off`, `menu_refused`, `message`, and `game_start` to leave the title |
| Creatures | `creature_<kind>_<act>`. Quieter with distance |

Not every creature has all four acts. If a file is missing, stay silent.

## Ground, weather and scenery sounds

### Ground

`grounds.json` has an entry for every picture in `Assets/World/Ground` that can be dug, such as `"ice": {"dig": "ice", "step": "ice"}`.

- **Digging:** play `hit_<dig>_1` to `_3` and `broke_<dig>_1` to `_3` in place of the material's own. If `dig` is null, keep the material's: `hit_soil`, `hit_stone` and so on. For `denseRock` and `ancientRock`, always keep the material's own, because their weight tells the player how hard they are. The mosaic is the one exception, if you like the tiles better there.
- **Walking:** play `step_<step>_1` to `_4`, and `landed_<step>` in place of `landed_soft`. If `step` is null, use `step_1` to `_4`. `landed_hard` stays the same everywhere, because it is a warning.
- Dig sounds: ash, basalt, brick, ember, gold, gravel, ice, limestone, moss, opal, redearth, sandstone, snow, tile, wood. Step sounds: gravel, ice, leaves, moss, rock, sand, snow, tile, wet, wood.
- In the village: `step_wood` on porches, `step_wet` in rain, `step_snow` in snow and `step_leaves` in autumn.

### Village weather

| Sky in `skies.json` | Ambience |
| --- | --- |
| `evening` | `ambient_village` |
| any other | `ambient_village_<sky>` |

Play one at a time in place of `ambient_village`, at the same volume, and fade between them over about 4 seconds.

| Moment | Sound |
| --- | --- |
| Lightning | `thunder_near_1`, `_2`; `thunder_far_1` to `_3`, 2 or 3 seconds after a distant flash. Only ever in the village |
| Snow slipping off a roof, an icicle falling | `snow_slides_1`, `_2`; `icicle_falls_1`, `_2` |
| Wind catching the trees or streamers | `wind_gust_1` to `_3` |
| Walking through a drift of leaves or petals | `leaves_kicked_1`, `_2` |
| Falling star, rainbow, lamps at nightfall | `falling_star`, `rainbow`, `lamps_lit` |
| Dawn, or now and then | `temple_bell` |

### Villagers at work

`work_<building>_1` and `_2` are one stroke of each trade, in time with `VillagerWork.swift`. For those who strike (workshop, forge, windmill, pagoda, festival hall, stamp office), start it when `since` goes back to 0. For the rest, start it once in each round of the movement. They are quiet, and should fade out within about 6 tiles. If somebody is close for long, every second stroke is enough.

### Scenery

Play these from where the thing stands, quieter with distance, and only when it can be seen or nearly. Names ending in `_loop` are loops. The rest suit one play every 10 to 40 seconds, or when the player brushes past.

| Where | Sounds |
| --- | --- |
| Village | `wind_chime_1` to `_3`, `carp_flap_1` to `_3`, `cloth_flap_1`, `_2`, `pinwheel`, `lift_wheel`, `boat_rocks_1`, `_2`, `scale_tips`, `festival_drum`, `windmill_loop`, `spring_loop` |
| Cedar Roots | `deer_scarer` (the knock is at 0.62 s), `bamboo_knocks_1` to `_3`, `shrine_bell`, `wish_plaques_1`, `_2`, `well_bucket`, `umbrella_opens`, `paper_cranes_1`, `_2`, `mushroom_glows`, `waterfall_loop`, `rain_drips_loop` |
| Fire and Ice | `ice_chimes_1` to `_3`, `ice_sings_1` to `_3`, `lava_blob_1` to `_3`, `weather_cups`, `aurora`, `lava_loop`, and `spring_loop` for the hot spring |
| Rose City | `fire_loop`, `fountain_loop`, `sand_fall_loop`, `lamp_catches`, `tea_poured`, `camel_grumbles`, `brass_star_1`, `_2` |
| Red Earth | `windpump`, `tank_drip_1` to `_3`, `gourds_knock_1`, `_2`, `seed_pods_1`, `_2`, `tyre_swing`, `elephant_rumbles`, `truck_ticks`, `billy_boils`, `opal_shimmers`, and `fire_loop` for the camp fire |
| Edge of the Sea | `buoy_bell_1`, `_2`, `harp_brushed`, `bagpipe_sighs`, `shell_bunting_1`, `_2`, `glass_floats_1`, `_2`, `clam_opens`, `chest_opens`, `ship_wheel`, `lighthouse_horn`, `sheep_bleats_1`, `_2`, `highland_cow`, `whale_song_1`, `_2`, `bubbles_rise_1` to `_3`, `kelp_loop` |
| The Seam | `shards_chime_1` to `_3`, `candle_lit`, `gold_mote_1` to `_3`, `pillar_mended`, `gold_fall_loop` |
| Finn's room | `mobile_turns`, `toy_train`, `toy_ball`, `blocks_tumble`, `star_lamp` |
| Arches between layers | `gate_1` to `gate_5`, from the top down, the first time through |
| Hand-made rooms | `room_entered` the first time in, `room_solved` when its prize is taken (before the find's own sound, or instead of it for ore) |

`lava_loop` and `fire_loop` mutter and crackle but never hiss, because hissing means a steam vent.

Read these sounds when they are first needed. All the effects together would take about 180 MB of memory.

## Files

Loop start and end are frame numbers at 48 kHz. The end frame is not part of the loop. Names are the same in `wav/` and `aac/`.

<!-- table -->
| File | Length (s) | Frames | Channels | Loop start | Loop end |
| --- | --- | --- | --- | --- | --- |
| music_village | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer1_cedar_roots | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer2_fire_and_ice | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer3_rose_city | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer4_red_earth | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer5_edge_of_the_sea | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_seam | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_village_broken | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_village_waking | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_village_lively | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_village_festival | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_title | 62.000 | 2976000 | stereo | 48000 | 2928000 |
| music_opening_before | 32.000 | 1536000 | stereo | 48000 | 1488000 |
| music_family | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer1_cedar_roots_2 | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer2_fire_and_ice_2 | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer3_rose_city_2 | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer4_red_earth_2 | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_layer5_edge_of_the_sea_2 | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_low_lamp | 32.000 | 1536000 | stereo | 48000 | 1488000 |
| music_danger | 32.000 | 1536000 | stereo | 48000 | 1488000 |
| music_village_night | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_village_snow | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_village_blossom | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| music_shop | 62.000 | 2976000 | stereo | 48000 | 2928000 |
| music_rooms | 62.000 | 2976000 | stereo | 48000 | 2928000 |
| music_finns_room | 62.000 | 2976000 | stereo | 48000 | 2928000 |
| music_credits | 122.000 | 5856000 | stereo | 48000 | 5808000 |
| ambient_village | 76.000 | 3648000 | stereo | 48000 | 3600000 |
| ambient_layer1_cedar_roots | 69.000 | 3312000 | stereo | 48000 | 3264000 |
| ambient_layer2_fire_and_ice | 81.000 | 3888000 | stereo | 48000 | 3840000 |
| ambient_layer3_rose_city | 73.000 | 3504000 | stereo | 48000 | 3456000 |
| ambient_layer4_red_earth | 75.000 | 3600000 | stereo | 48000 | 3552000 |
| ambient_layer5_edge_of_the_sea | 85.000 | 4080000 | stereo | 48000 | 4032000 |
| ambient_seam | 79.000 | 3792000 | stereo | 48000 | 3744000 |
| ambient_village_dawn | 78.000 | 3744000 | stereo | 48000 | 3696000 |
| ambient_village_day | 83.000 | 3984000 | stereo | 48000 | 3936000 |
| ambient_village_dusk | 80.000 | 3840000 | stereo | 48000 | 3792000 |
| ambient_village_night | 85.000 | 4080000 | stereo | 48000 | 4032000 |
| ambient_village_rain | 79.000 | 3792000 | stereo | 48000 | 3744000 |
| ambient_village_snow | 84.000 | 4032000 | stereo | 48000 | 3984000 |
| ambient_village_blossom | 81.000 | 3888000 | stereo | 48000 | 3840000 |
| ambient_village_autumn | 82.000 | 3936000 | stereo | 48000 | 3888000 |
| hit_soil_1 | 0.200 | 9600 | mono |  |  |
| hit_soil_2 | 0.200 | 9600 | mono |  |  |
| hit_soil_3 | 0.200 | 9600 | mono |  |  |
| hit_clay_1 | 0.200 | 9600 | mono |  |  |
| hit_clay_2 | 0.200 | 9600 | mono |  |  |
| hit_clay_3 | 0.200 | 9600 | mono |  |  |
| hit_stone_1 | 0.220 | 10560 | mono |  |  |
| hit_stone_2 | 0.220 | 10560 | mono |  |  |
| hit_stone_3 | 0.220 | 10560 | mono |  |  |
| hit_hardrock_1 | 0.260 | 12480 | mono |  |  |
| hit_hardrock_2 | 0.260 | 12480 | mono |  |  |
| hit_hardrock_3 | 0.260 | 12480 | mono |  |  |
| hit_sand_1 | 0.200 | 9600 | mono |  |  |
| hit_sand_2 | 0.200 | 9600 | mono |  |  |
| hit_sand_3 | 0.200 | 9600 | mono |  |  |
| hit_denserock_1 | 0.260 | 12480 | mono |  |  |
| hit_denserock_2 | 0.260 | 12480 | mono |  |  |
| hit_denserock_3 | 0.260 | 12480 | mono |  |  |
| hit_ancientrock_1 | 0.300 | 14400 | mono |  |  |
| hit_ancientrock_2 | 0.300 | 14400 | mono |  |  |
| hit_ancientrock_3 | 0.300 | 14400 | mono |  |  |
| broke_soil_1 | 0.500 | 24000 | mono |  |  |
| broke_soil_2 | 0.500 | 24000 | mono |  |  |
| broke_soil_3 | 0.500 | 24000 | mono |  |  |
| broke_clay_1 | 0.500 | 24000 | mono |  |  |
| broke_clay_2 | 0.500 | 24000 | mono |  |  |
| broke_clay_3 | 0.500 | 24000 | mono |  |  |
| broke_stone_1 | 0.620 | 29760 | mono |  |  |
| broke_stone_2 | 0.620 | 29760 | mono |  |  |
| broke_stone_3 | 0.620 | 29760 | mono |  |  |
| broke_hardrock_1 | 0.720 | 34560 | mono |  |  |
| broke_hardrock_2 | 0.720 | 34560 | mono |  |  |
| broke_hardrock_3 | 0.720 | 34560 | mono |  |  |
| broke_boulder_1 | 1.050 | 50400 | mono |  |  |
| broke_boulder_2 | 1.050 | 50400 | mono |  |  |
| broke_boulder_3 | 1.050 | 50400 | mono |  |  |
| broke_sand_1 | 0.600 | 28800 | mono |  |  |
| broke_sand_2 | 0.600 | 28800 | mono |  |  |
| broke_sand_3 | 0.600 | 28800 | mono |  |  |
| broke_denserock_1 | 0.800 | 38400 | mono |  |  |
| broke_denserock_2 | 0.800 | 38400 | mono |  |  |
| broke_denserock_3 | 0.800 | 38400 | mono |  |  |
| broke_ancientrock_1 | 0.950 | 45600 | mono |  |  |
| broke_ancientrock_2 | 0.950 | 45600 | mono |  |  |
| broke_ancientrock_3 | 0.950 | 45600 | mono |  |  |
| collected_copper | 0.700 | 33600 | mono |  |  |
| collected_silver | 0.900 | 43200 | mono |  |  |
| collected_amethyst | 1.300 | 62400 | mono |  |  |
| collected_opal | 1.500 | 72000 | mono |  |  |
| collected_pearl | 1.700 | 81600 | mono |  |  |
| collected_gold | 2.200 | 105600 | mono |  |  |
| pack_full | 0.550 | 26400 | mono |  |  |
| too_hard_1 | 0.200 | 9600 | mono |  |  |
| too_hard_2 | 0.200 | 9600 | mono |  |  |
| too_hard_3 | 0.200 | 9600 | mono |  |  |
| jumped_1 | 0.200 | 9600 | mono |  |  |
| jumped_2 | 0.200 | 9600 | mono |  |  |
| jumped_3 | 0.200 | 9600 | mono |  |  |
| landed_soft | 0.200 | 9600 | mono |  |  |
| landed_hard | 0.400 | 19200 | mono |  |  |
| boulder_loosened | 0.750 | 36000 | mono |  |  |
| boulder_landed | 0.950 | 45600 | mono |  |  |
| found_elara | 2.800 | 134400 | mono |  |  |
| found_stamp | 1.800 | 86400 | mono |  |  |
| found_finn | 4.600 | 220799 | mono |  |  |
| nursery_opened | 4.200 | 201600 | mono |  |  |
| steam_lift | 0.700 | 33600 | mono |  |  |
| hurt | 0.600 | 28800 | mono |  |  |
| fainted | 3.600 | 172800 | mono |  |  |
| lamp_out | 1.800 | 86400 | mono |  |  |
| coins | 1.000 | 48000 | mono |  |  |
| repair | 4.500 | 216000 | stereo |  |  |
| reached_layer | 2.400 | 115200 | mono |  |  |
| reached_seam | 6.800 | 326400 | stereo |  |  |
| lift_ride | 1.780 | 85440 | mono |  |  |
| finale | 18.600 | 892800 | stereo |  |  |
| menu_tap | 0.120 | 5760 | mono |  |  |
| steam | 1.700 | 81600 | mono |  |  |
| grapple_hit | 0.450 | 21600 | mono |  |  |
| grapple_miss | 0.420 | 20160 | mono |  |  |
| seal_lit | 0.950 | 45600 | mono |  |  |
| seal_broken | 1.800 | 86400 | mono |  |  |
| sand_pour_1 | 0.700 | 33600 | mono |  |  |
| sand_pour_2 | 0.700 | 33600 | mono |  |  |
| sand_pour_3 | 0.700 | 33600 | mono |  |  |
| splash_in | 0.800 | 38400 | mono |  |  |
| splash_in_hard | 1.300 | 62400 | mono |  |  |
| splash_out | 0.800 | 38400 | mono |  |  |
| swim_1 | 0.550 | 26400 | mono |  |  |
| swim_2 | 0.550 | 26400 | mono |  |  |
| swim_3 | 0.550 | 26400 | mono |  |  |
| breath_low | 0.950 | 45600 | mono |  |  |
| step_1 | 0.160 | 7680 | mono |  |  |
| step_2 | 0.160 | 7680 | mono |  |  |
| step_3 | 0.160 | 7680 | mono |  |  |
| step_4 | 0.160 | 7680 | mono |  |  |
| grapple_reel | 4.000 | 192000 | mono | 48000 | 144000 |
| underwater | 12.000 | 576000 | mono | 48000 | 528000 |
| steam_loop | 6.000 | 288000 | mono | 48000 | 240000 |
| cat_purr_loop | 8.000 | 384000 | mono | 48000 | 336000 |
| repair_lanterns | 2.200 | 105600 | mono |  |  |
| repair_workshop | 2.000 | 96000 | mono |  |  |
| repair_lift | 2.200 | 105600 | mono |  |  |
| repair_teahouse | 2.600 | 124800 | mono |  |  |
| repair_bathhouse | 2.800 | 134400 | mono |  |  |
| repair_forge | 2.400 | 115200 | mono |  |  |
| repair_stampoffice | 1.600 | 76800 | mono |  |  |
| repair_assayoffice | 2.000 | 96000 | mono |  |  |
| repair_storehouse | 2.000 | 96000 | mono |  |  |
| repair_carpenter | 2.100 | 100800 | mono |  |  |
| repair_toolmaker | 2.100 | 100800 | mono |  |  |
| repair_herbgarden | 2.600 | 124800 | mono |  |  |
| repair_observatory | 3.000 | 144000 | mono |  |  |
| repair_glassworks | 2.600 | 124800 | mono |  |  |
| repair_pottery | 2.300 | 110399 | mono |  |  |
| repair_windmill | 3.000 | 144000 | mono |  |  |
| repair_fishmarket | 2.300 | 110399 | mono |  |  |
| repair_boathouse | 3.000 | 144000 | mono |  |  |
| repair_pagoda | 4.000 | 192000 | mono |  |  |
| repair_festivalhall | 2.800 | 134400 | mono |  |  |
| repair_shrine | 3.600 | 172800 | mono |  |  |
| charm_japan | 1.800 | 86400 | mono |  |  |
| charm_iceland | 1.800 | 86400 | mono |  |  |
| charm_antarctica | 1.800 | 86400 | mono |  |  |
| charm_jordan | 1.800 | 86400 | mono |  |  |
| charm_egypt | 1.800 | 86400 | mono |  |  |
| charm_morocco | 1.800 | 86400 | mono |  |  |
| charm_australia | 1.800 | 86400 | mono |  |  |
| charm_madagascar | 1.800 | 86400 | mono |  |  |
| charm_botswana | 1.800 | 86400 | mono |  |  |
| charm_tanzania | 1.800 | 86400 | mono |  |  |
| charm_ireland | 1.800 | 86400 | mono |  |  |
| charm_scotland | 1.800 | 86400 | mono |  |  |
| charm_rapanui | 1.800 | 86400 | mono |  |  |
| charm_chile | 1.800 | 86400 | mono |  |  |
| charm_italy | 1.800 | 86400 | mono |  |  |
| charm_off | 0.700 | 33600 | mono |  |  |
| found_ability | 4.000 | 192000 | mono |  |  |
| found_elara_1 | 3.000 | 144000 | mono |  |  |
| found_elara_2 | 3.000 | 144000 | mono |  |  |
| found_elara_3 | 3.000 | 144000 | mono |  |  |
| found_elara_4 | 3.000 | 144000 | mono |  |  |
| found_elara_5 | 3.000 | 144000 | mono |  |  |
| elara_meow_1 | 1.050 | 50400 | mono |  |  |
| elara_meow_2 | 1.350 | 64800 | mono |  |  |
| elara_meow_3 | 0.720 | 34560 | mono |  |  |
| elara_chirrup | 0.600 | 28800 | mono |  |  |
| finn_toy | 1.300 | 62400 | mono |  |  |
| finn_steps | 1.700 | 81600 | mono |  |  |
| finn_music_box | 5.200 | 249600 | mono |  |  |
| page_turn_1 | 0.340 | 16320 | mono |  |  |
| page_turn_2 | 0.340 | 16320 | mono |  |  |
| page_turn_3 | 0.340 | 16320 | mono |  |  |
| book_open | 0.950 | 45600 | mono |  |  |
| book_close | 0.600 | 28800 | mono |  |  |
| menu_open | 0.500 | 24000 | mono |  |  |
| menu_close | 0.450 | 21600 | mono |  |  |
| menu_back | 0.220 | 10560 | mono |  |  |
| menu_select | 0.300 | 14400 | mono |  |  |
| menu_slide | 0.090 | 4320 | mono |  |  |
| menu_on | 0.300 | 14400 | mono |  |  |
| menu_off | 0.300 | 14400 | mono |  |  |
| menu_refused | 0.350 | 16800 | mono |  |  |
| game_start | 3.400 | 163200 | mono |  |  |
| shop_open | 1.500 | 72000 | mono |  |  |
| shop_close | 1.000 | 48000 | mono |  |  |
| shop_buy | 1.300 | 62400 | mono |  |  |
| tool_made | 2.400 | 115200 | mono |  |  |
| message | 0.800 | 38400 | mono |  |  |
| villager_elder_hello | 1.700 | 81600 | mono |  |  |
| villager_elder_hum | 1.700 | 81600 | mono |  |  |
| villager_elder_ask | 1.700 | 81600 | mono |  |  |
| villager_elder_thanks | 1.700 | 81600 | mono |  |  |
| villager_elder_laugh | 1.700 | 81600 | mono |  |  |
| villager_elder_wonder | 1.700 | 81600 | mono |  |  |
| villager_man_hello | 1.700 | 81600 | mono |  |  |
| villager_man_hum | 1.700 | 81600 | mono |  |  |
| villager_man_ask | 1.700 | 81600 | mono |  |  |
| villager_man_thanks | 1.700 | 81600 | mono |  |  |
| villager_man_laugh | 1.700 | 81600 | mono |  |  |
| villager_man_wonder | 1.700 | 81600 | mono |  |  |
| villager_woman_hello | 1.700 | 81600 | mono |  |  |
| villager_woman_hum | 1.700 | 81600 | mono |  |  |
| villager_woman_ask | 1.700 | 81600 | mono |  |  |
| villager_woman_thanks | 1.700 | 81600 | mono |  |  |
| villager_woman_laugh | 1.700 | 81600 | mono |  |  |
| villager_woman_wonder | 1.700 | 81600 | mono |  |  |
| villager_child_hello | 1.700 | 81600 | mono |  |  |
| villager_child_hum | 1.700 | 81600 | mono |  |  |
| villager_child_ask | 1.700 | 81600 | mono |  |  |
| villager_child_thanks | 1.700 | 81600 | mono |  |  |
| villager_child_laugh | 1.700 | 81600 | mono |  |  |
| villager_child_wonder | 1.700 | 81600 | mono |  |  |
| creature_piglet_notice | 0.850 | 40800 | mono |  |  |
| creature_piglet_act | 1.150 | 55199 | mono |  |  |
| creature_piglet_bump | 0.500 | 24000 | mono |  |  |
| creature_bat_act | 1.200 | 57600 | mono |  |  |
| creature_tanuki_act | 1.000 | 48000 | mono |  |  |
| creature_tanuki_settle | 0.600 | 28800 | mono |  |  |
| creature_newt_act | 1.000 | 48000 | mono |  |  |
| creature_newt_bump | 0.600 | 28800 | mono |  |  |
| creature_penguin_notice | 0.850 | 40800 | mono |  |  |
| creature_penguin_act | 1.300 | 62400 | mono |  |  |
| creature_penguin_bump | 0.400 | 19200 | mono |  |  |
| creature_fox_notice | 0.450 | 21600 | mono |  |  |
| creature_fox_act | 1.050 | 50400 | mono |  |  |
| creature_scorpion_notice | 0.800 | 38400 | mono |  |  |
| creature_scorpion_bump | 0.180 | 8640 | mono |  |  |
| creature_scarab_act | 1.250 | 60000 | mono |  |  |
| creature_jerboa_act | 0.700 | 33600 | mono |  |  |
| creature_echidna_notice | 0.900 | 43200 | mono |  |  |
| creature_echidna_act | 0.950 | 45600 | mono |  |  |
| creature_echidna_bump | 0.300 | 14400 | mono |  |  |
| creature_frilledlizard_act | 1.150 | 55199 | mono |  |  |
| creature_frilledlizard_settle | 1.100 | 52800 | mono |  |  |
| creature_meerkat_notice | 0.600 | 28800 | mono |  |  |
| creature_meerkat_act | 0.950 | 45600 | mono |  |  |
| creature_puffer_act | 0.950 | 45600 | mono |  |  |
| creature_puffer_settle | 1.200 | 57600 | mono |  |  |
| creature_puffer_bump | 0.400 | 19200 | mono |  |  |
| creature_seal_notice | 0.900 | 43200 | mono |  |  |
| creature_seal_act | 1.200 | 57600 | mono |  |  |
| creature_hermitcrab_act | 0.400 | 19200 | mono |  |  |
| creature_hermitcrab_settle | 0.800 | 38400 | mono |  |  |
| music_opening | 26.400 | 1267200 | stereo |  |  |
| quake | 3.900 | 187200 | stereo |  |  |
| bowl_breaks | 3.000 | 144000 | mono |  |  |
| spark_rises | 2.400 | 115200 | mono |  |  |
| lantern_out | 0.800 | 38400 | mono |  |  |
| scroll_unrolls | 2.400 | 115200 | mono |  |  |
| firework_1 | 2.600 | 124800 | mono |  |  |
| firework_2 | 2.600 | 124800 | mono |  |  |
| firework_3 | 2.600 | 124800 | mono |  |  |
| hit_snow_1 | 0.220 | 10560 | mono |  |  |
| broke_snow_1 | 0.550 | 26400 | mono |  |  |
| hit_snow_2 | 0.220 | 10560 | mono |  |  |
| broke_snow_2 | 0.550 | 26400 | mono |  |  |
| hit_snow_3 | 0.220 | 10560 | mono |  |  |
| broke_snow_3 | 0.550 | 26400 | mono |  |  |
| hit_ice_1 | 0.260 | 12480 | mono |  |  |
| broke_ice_1 | 0.850 | 40800 | mono |  |  |
| hit_ice_2 | 0.260 | 12480 | mono |  |  |
| broke_ice_2 | 0.850 | 40800 | mono |  |  |
| hit_ice_3 | 0.260 | 12480 | mono |  |  |
| broke_ice_3 | 0.850 | 40800 | mono |  |  |
| hit_basalt_1 | 0.220 | 10560 | mono |  |  |
| broke_basalt_1 | 0.720 | 34560 | mono |  |  |
| hit_basalt_2 | 0.220 | 10560 | mono |  |  |
| broke_basalt_2 | 0.720 | 34560 | mono |  |  |
| hit_basalt_3 | 0.220 | 10560 | mono |  |  |
| broke_basalt_3 | 0.720 | 34560 | mono |  |  |
| hit_ember_1 | 0.260 | 12480 | mono |  |  |
| broke_ember_1 | 0.950 | 45600 | mono |  |  |
| hit_ember_2 | 0.260 | 12480 | mono |  |  |
| broke_ember_2 | 0.950 | 45600 | mono |  |  |
| hit_ember_3 | 0.260 | 12480 | mono |  |  |
| broke_ember_3 | 0.950 | 45600 | mono |  |  |
| hit_sandstone_1 | 0.220 | 10560 | mono |  |  |
| broke_sandstone_1 | 0.620 | 29760 | mono |  |  |
| hit_sandstone_2 | 0.220 | 10560 | mono |  |  |
| broke_sandstone_2 | 0.620 | 29760 | mono |  |  |
| hit_sandstone_3 | 0.220 | 10560 | mono |  |  |
| broke_sandstone_3 | 0.620 | 29760 | mono |  |  |
| hit_tile_1 | 0.220 | 10560 | mono |  |  |
| broke_tile_1 | 0.800 | 38400 | mono |  |  |
| hit_tile_2 | 0.220 | 10560 | mono |  |  |
| broke_tile_2 | 0.800 | 38400 | mono |  |  |
| hit_tile_3 | 0.220 | 10560 | mono |  |  |
| broke_tile_3 | 0.800 | 38400 | mono |  |  |
| hit_redearth_1 | 0.220 | 10560 | mono |  |  |
| broke_redearth_1 | 0.550 | 26400 | mono |  |  |
| hit_redearth_2 | 0.220 | 10560 | mono |  |  |
| broke_redearth_2 | 0.550 | 26400 | mono |  |  |
| hit_redearth_3 | 0.220 | 10560 | mono |  |  |
| broke_redearth_3 | 0.550 | 26400 | mono |  |  |
| hit_opal_1 | 0.260 | 12480 | mono |  |  |
| broke_opal_1 | 0.950 | 45600 | mono |  |  |
| hit_opal_2 | 0.260 | 12480 | mono |  |  |
| broke_opal_2 | 0.950 | 45600 | mono |  |  |
| hit_opal_3 | 0.260 | 12480 | mono |  |  |
| broke_opal_3 | 0.950 | 45600 | mono |  |  |
| hit_limestone_1 | 0.220 | 10560 | mono |  |  |
| broke_limestone_1 | 0.650 | 31200 | mono |  |  |
| hit_limestone_2 | 0.220 | 10560 | mono |  |  |
| broke_limestone_2 | 0.650 | 31200 | mono |  |  |
| hit_limestone_3 | 0.220 | 10560 | mono |  |  |
| broke_limestone_3 | 0.650 | 31200 | mono |  |  |
| hit_moss_1 | 0.220 | 10560 | mono |  |  |
| broke_moss_1 | 0.550 | 26400 | mono |  |  |
| hit_moss_2 | 0.220 | 10560 | mono |  |  |
| broke_moss_2 | 0.550 | 26400 | mono |  |  |
| hit_moss_3 | 0.220 | 10560 | mono |  |  |
| broke_moss_3 | 0.550 | 26400 | mono |  |  |
| hit_ash_1 | 0.220 | 10560 | mono |  |  |
| broke_ash_1 | 0.600 | 28800 | mono |  |  |
| hit_ash_2 | 0.220 | 10560 | mono |  |  |
| broke_ash_2 | 0.600 | 28800 | mono |  |  |
| hit_ash_3 | 0.220 | 10560 | mono |  |  |
| broke_ash_3 | 0.600 | 28800 | mono |  |  |
| hit_gravel_1 | 0.220 | 10560 | mono |  |  |
| broke_gravel_1 | 0.700 | 33600 | mono |  |  |
| hit_gravel_2 | 0.220 | 10560 | mono |  |  |
| broke_gravel_2 | 0.700 | 33600 | mono |  |  |
| hit_gravel_3 | 0.220 | 10560 | mono |  |  |
| broke_gravel_3 | 0.700 | 33600 | mono |  |  |
| hit_brick_1 | 0.220 | 10560 | mono |  |  |
| broke_brick_1 | 0.620 | 29760 | mono |  |  |
| hit_brick_2 | 0.220 | 10560 | mono |  |  |
| broke_brick_2 | 0.620 | 29760 | mono |  |  |
| hit_brick_3 | 0.220 | 10560 | mono |  |  |
| broke_brick_3 | 0.620 | 29760 | mono |  |  |
| hit_wood_1 | 0.220 | 10560 | mono |  |  |
| broke_wood_1 | 0.700 | 33600 | mono |  |  |
| hit_wood_2 | 0.220 | 10560 | mono |  |  |
| broke_wood_2 | 0.700 | 33600 | mono |  |  |
| hit_wood_3 | 0.220 | 10560 | mono |  |  |
| broke_wood_3 | 0.700 | 33600 | mono |  |  |
| hit_gold_1 | 0.300 | 14400 | mono |  |  |
| broke_gold_1 | 1.200 | 57600 | mono |  |  |
| hit_gold_2 | 0.300 | 14400 | mono |  |  |
| broke_gold_2 | 1.200 | 57600 | mono |  |  |
| hit_gold_3 | 0.300 | 14400 | mono |  |  |
| broke_gold_3 | 1.200 | 57600 | mono |  |  |
| step_snow_1 | 0.200 | 9600 | mono |  |  |
| step_snow_2 | 0.200 | 9600 | mono |  |  |
| step_snow_3 | 0.200 | 9600 | mono |  |  |
| step_snow_4 | 0.200 | 9600 | mono |  |  |
| landed_snow | 0.420 | 20160 | mono |  |  |
| step_ice_1 | 0.200 | 9600 | mono |  |  |
| step_ice_2 | 0.200 | 9600 | mono |  |  |
| step_ice_3 | 0.200 | 9600 | mono |  |  |
| step_ice_4 | 0.200 | 9600 | mono |  |  |
| landed_ice | 0.420 | 20160 | mono |  |  |
| step_rock_1 | 0.200 | 9600 | mono |  |  |
| step_rock_2 | 0.200 | 9600 | mono |  |  |
| step_rock_3 | 0.200 | 9600 | mono |  |  |
| step_rock_4 | 0.200 | 9600 | mono |  |  |
| landed_rock | 0.420 | 20160 | mono |  |  |
| step_sand_1 | 0.200 | 9600 | mono |  |  |
| step_sand_2 | 0.200 | 9600 | mono |  |  |
| step_sand_3 | 0.200 | 9600 | mono |  |  |
| step_sand_4 | 0.200 | 9600 | mono |  |  |
| landed_sand | 0.420 | 20160 | mono |  |  |
| step_gravel_1 | 0.200 | 9600 | mono |  |  |
| step_gravel_2 | 0.200 | 9600 | mono |  |  |
| step_gravel_3 | 0.200 | 9600 | mono |  |  |
| step_gravel_4 | 0.200 | 9600 | mono |  |  |
| landed_gravel | 0.420 | 20160 | mono |  |  |
| step_moss_1 | 0.200 | 9600 | mono |  |  |
| step_moss_2 | 0.200 | 9600 | mono |  |  |
| step_moss_3 | 0.200 | 9600 | mono |  |  |
| step_moss_4 | 0.200 | 9600 | mono |  |  |
| landed_moss | 0.420 | 20160 | mono |  |  |
| step_tile_1 | 0.200 | 9600 | mono |  |  |
| step_tile_2 | 0.200 | 9600 | mono |  |  |
| step_tile_3 | 0.200 | 9600 | mono |  |  |
| step_tile_4 | 0.200 | 9600 | mono |  |  |
| landed_tile | 0.420 | 20160 | mono |  |  |
| step_wood_1 | 0.200 | 9600 | mono |  |  |
| step_wood_2 | 0.200 | 9600 | mono |  |  |
| step_wood_3 | 0.200 | 9600 | mono |  |  |
| step_wood_4 | 0.200 | 9600 | mono |  |  |
| landed_wood | 0.420 | 20160 | mono |  |  |
| step_wet_1 | 0.200 | 9600 | mono |  |  |
| step_wet_2 | 0.200 | 9600 | mono |  |  |
| step_wet_3 | 0.200 | 9600 | mono |  |  |
| step_wet_4 | 0.200 | 9600 | mono |  |  |
| landed_wet | 0.420 | 20160 | mono |  |  |
| step_leaves_1 | 0.200 | 9600 | mono |  |  |
| step_leaves_2 | 0.200 | 9600 | mono |  |  |
| step_leaves_3 | 0.200 | 9600 | mono |  |  |
| step_leaves_4 | 0.200 | 9600 | mono |  |  |
| landed_leaves | 0.420 | 20160 | mono |  |  |
| wind_chime_1 | 2.600 | 124800 | mono |  |  |
| wind_chime_2 | 2.600 | 124800 | mono |  |  |
| wind_chime_3 | 2.600 | 124800 | mono |  |  |
| carp_flap_1 | 0.850 | 40800 | mono |  |  |
| carp_flap_2 | 0.850 | 40800 | mono |  |  |
| carp_flap_3 | 0.850 | 40800 | mono |  |  |
| cloth_flap_1 | 0.650 | 31200 | mono |  |  |
| cloth_flap_2 | 0.650 | 31200 | mono |  |  |
| pinwheel | 1.450 | 69600 | mono |  |  |
| lift_wheel | 1.400 | 67200 | mono |  |  |
| boat_rocks_1 | 1.400 | 67200 | mono |  |  |
| boat_rocks_2 | 1.400 | 67200 | mono |  |  |
| scale_tips | 1.100 | 52800 | mono |  |  |
| festival_drum | 1.800 | 86400 | mono |  |  |
| windmill_loop | 8.000 | 384000 | mono | 48000 | 336000 |
| spring_loop | 7.000 | 336000 | mono | 48000 | 288000 |
| deer_scarer | 1.900 | 91200 | mono |  |  |
| bamboo_knocks_1 | 1.400 | 67200 | mono |  |  |
| bamboo_knocks_2 | 1.400 | 67200 | mono |  |  |
| bamboo_knocks_3 | 1.400 | 67200 | mono |  |  |
| shrine_bell | 1.500 | 72000 | mono |  |  |
| wish_plaques_1 | 0.800 | 38400 | mono |  |  |
| wish_plaques_2 | 0.800 | 38400 | mono |  |  |
| well_bucket | 2.200 | 105600 | mono |  |  |
| umbrella_opens | 0.500 | 24000 | mono |  |  |
| paper_cranes_1 | 0.950 | 45600 | mono |  |  |
| paper_cranes_2 | 0.950 | 45600 | mono |  |  |
| mushroom_glows | 1.800 | 86400 | mono |  |  |
| waterfall_loop | 9.000 | 432000 | mono | 48000 | 384000 |
| rain_drips_loop | 11.000 | 528000 | mono | 48000 | 480000 |
| ice_chimes_1 | 2.200 | 105600 | mono |  |  |
| ice_chimes_2 | 2.200 | 105600 | mono |  |  |
| ice_chimes_3 | 2.200 | 105600 | mono |  |  |
| ice_sings_1 | 2.400 | 115200 | mono |  |  |
| ice_sings_2 | 2.400 | 115200 | mono |  |  |
| ice_sings_3 | 2.400 | 115200 | mono |  |  |
| lava_blob_1 | 0.600 | 28800 | mono |  |  |
| lava_blob_2 | 0.600 | 28800 | mono |  |  |
| lava_blob_3 | 0.600 | 28800 | mono |  |  |
| weather_cups | 1.600 | 76800 | mono |  |  |
| aurora | 5.500 | 264000 | mono |  |  |
| lava_loop | 10.000 | 480000 | mono | 48000 | 432000 |
| fire_loop | 9.000 | 432000 | mono | 48000 | 384000 |
| fountain_loop | 8.000 | 384000 | mono | 48000 | 336000 |
| sand_fall_loop | 7.000 | 336000 | mono | 48000 | 288000 |
| lamp_catches | 0.900 | 43200 | mono |  |  |
| tea_poured | 2.200 | 105600 | mono |  |  |
| camel_grumbles | 1.200 | 57600 | mono |  |  |
| brass_star_1 | 1.800 | 86400 | mono |  |  |
| brass_star_2 | 1.800 | 86400 | mono |  |  |
| windpump | 2.000 | 96000 | mono |  |  |
| tank_drip_1 | 1.000 | 48000 | mono |  |  |
| tank_drip_2 | 1.000 | 48000 | mono |  |  |
| tank_drip_3 | 1.000 | 48000 | mono |  |  |
| gourds_knock_1 | 1.200 | 57600 | mono |  |  |
| gourds_knock_2 | 1.200 | 57600 | mono |  |  |
| seed_pods_1 | 0.900 | 43200 | mono |  |  |
| seed_pods_2 | 0.900 | 43200 | mono |  |  |
| tyre_swing | 1.900 | 91200 | mono |  |  |
| elephant_rumbles | 1.900 | 91200 | mono |  |  |
| truck_ticks | 1.500 | 72000 | mono |  |  |
| billy_boils | 1.500 | 72000 | mono |  |  |
| opal_shimmers | 2.000 | 96000 | mono |  |  |
| buoy_bell_1 | 2.800 | 134400 | mono |  |  |
| buoy_bell_2 | 2.800 | 134400 | mono |  |  |
| harp_brushed | 2.800 | 134400 | mono |  |  |
| bagpipe_sighs | 1.800 | 86400 | mono |  |  |
| shell_bunting_1 | 1.100 | 52800 | mono |  |  |
| shell_bunting_2 | 1.100 | 52800 | mono |  |  |
| glass_floats_1 | 0.900 | 43200 | mono |  |  |
| glass_floats_2 | 0.900 | 43200 | mono |  |  |
| clam_opens | 1.800 | 86400 | mono |  |  |
| chest_opens | 2.200 | 105600 | mono |  |  |
| ship_wheel | 1.300 | 62400 | mono |  |  |
| lighthouse_horn | 4.000 | 192000 | mono |  |  |
| sheep_bleats_1 | 1.200 | 57600 | mono |  |  |
| sheep_bleats_2 | 1.200 | 57600 | mono |  |  |
| highland_cow | 2.000 | 96000 | mono |  |  |
| whale_song_1 | 5.000 | 240000 | mono |  |  |
| whale_song_2 | 5.000 | 240000 | mono |  |  |
| bubbles_rise_1 | 1.000 | 48000 | mono |  |  |
| bubbles_rise_2 | 1.000 | 48000 | mono |  |  |
| bubbles_rise_3 | 1.000 | 48000 | mono |  |  |
| kelp_loop | 10.000 | 480000 | mono | 48000 | 432000 |
| shards_chime_1 | 2.200 | 105600 | mono |  |  |
| shards_chime_2 | 2.200 | 105600 | mono |  |  |
| shards_chime_3 | 2.200 | 105600 | mono |  |  |
| candle_lit | 1.600 | 76800 | mono |  |  |
| gold_mote_1 | 1.400 | 67200 | mono |  |  |
| gold_mote_2 | 1.400 | 67200 | mono |  |  |
| gold_mote_3 | 1.400 | 67200 | mono |  |  |
| pillar_mended | 4.200 | 201600 | stereo |  |  |
| gold_fall_loop | 10.000 | 480000 | mono | 48000 | 432000 |
| mobile_turns | 3.000 | 144000 | mono |  |  |
| toy_train | 2.400 | 115200 | mono |  |  |
| toy_ball | 1.400 | 67200 | mono |  |  |
| blocks_tumble | 1.000 | 48000 | mono |  |  |
| star_lamp | 2.000 | 96000 | mono |  |  |
| gate_1 | 4.000 | 192000 | stereo |  |  |
| gate_2 | 4.000 | 192000 | stereo |  |  |
| gate_3 | 4.000 | 192000 | stereo |  |  |
| gate_4 | 4.000 | 192000 | stereo |  |  |
| gate_5 | 4.000 | 192000 | stereo |  |  |
| room_entered | 2.400 | 115200 | mono |  |  |
| room_solved | 3.000 | 144000 | stereo |  |  |
| thunder_far_1 | 6.500 | 312000 | stereo |  |  |
| wind_gust_1 | 2.600 | 124800 | mono |  |  |
| thunder_far_2 | 6.500 | 312000 | stereo |  |  |
| wind_gust_2 | 2.600 | 124800 | mono |  |  |
| thunder_far_3 | 6.500 | 312000 | stereo |  |  |
| wind_gust_3 | 2.600 | 124800 | mono |  |  |
| thunder_near_1 | 5.500 | 264000 | stereo |  |  |
| snow_slides_1 | 1.700 | 81600 | mono |  |  |
| icicle_falls_1 | 1.000 | 48000 | mono |  |  |
| leaves_kicked_1 | 0.800 | 38400 | mono |  |  |
| thunder_near_2 | 5.500 | 264000 | stereo |  |  |
| snow_slides_2 | 1.700 | 81600 | mono |  |  |
| icicle_falls_2 | 1.000 | 48000 | mono |  |  |
| leaves_kicked_2 | 0.800 | 38400 | mono |  |  |
| falling_star | 2.800 | 134400 | stereo |  |  |
| rainbow | 4.600 | 220799 | stereo |  |  |
| lamps_lit | 3.200 | 153600 | stereo |  |  |
| temple_bell | 6.500 | 312000 | stereo |  |  |
| work_lanterns_1 | 0.700 | 33600 | mono |  |  |
| work_lanterns_2 | 0.700 | 33600 | mono |  |  |
| work_workshop_1 | 0.700 | 33600 | mono |  |  |
| work_workshop_2 | 0.700 | 33600 | mono |  |  |
| work_lift_1 | 0.700 | 33600 | mono |  |  |
| work_lift_2 | 0.700 | 33600 | mono |  |  |
| work_teahouse_1 | 0.700 | 33600 | mono |  |  |
| work_teahouse_2 | 0.700 | 33600 | mono |  |  |
| work_bathhouse_1 | 1.000 | 48000 | mono |  |  |
| work_bathhouse_2 | 1.000 | 48000 | mono |  |  |
| work_forge_1 | 0.800 | 38400 | mono |  |  |
| work_forge_2 | 0.800 | 38400 | mono |  |  |
| work_stampoffice_1 | 0.700 | 33600 | mono |  |  |
| work_stampoffice_2 | 0.700 | 33600 | mono |  |  |
| work_assayoffice_1 | 0.700 | 33600 | mono |  |  |
| work_assayoffice_2 | 0.700 | 33600 | mono |  |  |
| work_storehouse_1 | 0.700 | 33600 | mono |  |  |
| work_storehouse_2 | 0.700 | 33600 | mono |  |  |
| work_carpenter_1 | 0.700 | 33600 | mono |  |  |
| work_carpenter_2 | 0.700 | 33600 | mono |  |  |
| work_toolmaker_1 | 0.700 | 33600 | mono |  |  |
| work_toolmaker_2 | 0.700 | 33600 | mono |  |  |
| work_herbgarden_1 | 1.400 | 67200 | mono |  |  |
| work_herbgarden_2 | 1.400 | 67200 | mono |  |  |
| work_observatory_1 | 0.700 | 33600 | mono |  |  |
| work_observatory_2 | 0.700 | 33600 | mono |  |  |
| work_glassworks_1 | 1.600 | 76800 | mono |  |  |
| work_glassworks_2 | 1.600 | 76800 | mono |  |  |
| work_pottery_1 | 1.300 | 62400 | mono |  |  |
| work_pottery_2 | 1.300 | 62400 | mono |  |  |
| work_windmill_1 | 0.700 | 33600 | mono |  |  |
| work_windmill_2 | 0.700 | 33600 | mono |  |  |
| work_fishmarket_1 | 0.700 | 33600 | mono |  |  |
| work_fishmarket_2 | 0.700 | 33600 | mono |  |  |
| work_boathouse_1 | 0.800 | 38400 | mono |  |  |
| work_boathouse_2 | 0.800 | 38400 | mono |  |  |
| work_pagoda_1 | 2.200 | 105600 | mono |  |  |
| work_pagoda_2 | 2.200 | 105600 | mono |  |  |
| work_festivalhall_1 | 1.000 | 48000 | mono |  |  |
| work_festivalhall_2 | 1.000 | 48000 | mono |  |  |
| work_shrine_1 | 0.900 | 43200 | mono |  |  |
| work_shrine_2 | 0.900 | 43200 | mono |  |  |
<!-- end -->
