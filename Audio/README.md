# Kinmyaku sound

All music and effects are calculated by the scripts in `scripts/`. There are no samples or recordings, so there is nothing to license.

    pip install -r scripts/requirements.txt    # ffmpeg must also be installed
    python scripts/build.py                    # everything, about 6 minutes on 4 cores
    python scripts/build.py cat_purr_loop      # only the named sounds
    python scripts/check.py                    # loop joins, levels, event coverage
    python scripts/pack.py                     # out/app-sounds.zip, AAC loops and WAV effects for the app
    python scripts/preview.py                  # out/preview*.m4a, for listening

Output goes to `out/`, which git ignores:

- `out/wav/<name>.wav`: 48 kHz, 24-bit masters
- `out/aac/<name>.m4a`: AAC of the same sound
- `out/sounds.json`: the table below, for code to read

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
| `music_low_lamp`, `music_danger` (32 beats) | Tension, played on top of a layer's music |

- The five village pieces share their chords, so fade between them at any moment, about 4 seconds. They get louder on purpose, from -23 to -19 LUFS.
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
| ambient_village | 76.000 | 3648000 | stereo | 48000 | 3600000 |
| ambient_layer1_cedar_roots | 69.000 | 3312000 | stereo | 48000 | 3264000 |
| ambient_layer2_fire_and_ice | 81.000 | 3888000 | stereo | 48000 | 3840000 |
| ambient_layer3_rose_city | 73.000 | 3504000 | stereo | 48000 | 3456000 |
| ambient_layer4_red_earth | 75.000 | 3600000 | stereo | 48000 | 3552000 |
| ambient_layer5_edge_of_the_sea | 85.000 | 4080000 | stereo | 48000 | 4032000 |
| ambient_seam | 79.000 | 3792000 | stereo | 48000 | 3744000 |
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
| lift_ride | 2.400 | 115200 | mono |  |  |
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
<!-- end -->
