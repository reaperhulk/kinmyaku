# Kinmyaku sound

All music and effects are calculated by the scripts in `scripts/`. There are no samples or recordings, so there is nothing to license.

    pip install -r scripts/requirements.txt    # ffmpeg must also be installed
    python scripts/build.py                    # everything, about 2 minutes on 4 cores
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

The seven music loops have the same length, tempo (64 beats a minute) and chords, so any mix of them stays in time and in key. Start all seven players at the same `AVAudioTime`, keep them running, and only change their volumes.

| Where | Village | Its layer |
| --- | --- | --- |
| Village | 1.0 | 0 |
| Inside a layer | 0 to 0.5 | 1.0 |

Fades of 2 to 4 seconds suit the tempo. All seven are at -20 LUFS. `music_seam` is for the hall of gold and counts as a layer.

In the hall, start `reached_seam` first and bring `music_seam` in under it over about 4 seconds.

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
<!-- end -->
