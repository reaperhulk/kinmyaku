# Performance

Results of `-measure 1` (see App/README.md), newest first. All from optimized builds. Times are milliseconds a frame, as
median / slowest 5 %. A frame at 120 a second has 8.3 ms, and the processor and the graphics chip each have all of it.

What the simulator cannot say: its graphics times are not those of a phone, and it counts no graphics memory. "Pictures" is
what the renderer's textures take without compression; a phone with an A15 or later keeps the coloured ones in half of that.
"Footprint" is without them on the simulator, and with them on a phone.

## The late frames of play, 26 December 2026

`App/phone.sh lab`: milliseconds a frame with the graphics chip at full speed, on a large phone. At 120 a second there are 8.3. A gap is
a build that was not measured there.

| Scene | 25 December | With all the new places | With clean cave openings too |
|---|---|---|---|
| Festival in the snow | 1.59 | 1.67 | 1.67 |
| Honeycomb | 2.68 | 2.75 | 2.75 |
| Cedar Roots | 2.05 | 2.29 | 2.33 |
| Fire and Ice | 2.06 | 2.03 | 2.06 |
| Rose City | 2.18 | 1.83 | 1.87 |
| Red Earth | 2.38 | 2.56 | 2.57 |
| Edge of the Sea | 2.34 | 2.27 | 2.27 |
| The Seam | 2.23 | 2.50 | 2.52 |
| Ending | 1.18 | 1.25 | 1.25 |
| Credits | 2.28 | 2.47 | 2.48 |

`App/phone.sh soak`: how many of about 7,100 frames came late, for each minute of play by itself.

| Build | Late frames in each minute |
|---|---|
| 25 December | 10, 23, 15, 12 |
| Nothing over the world | 1, 2, 4, 4, 4, 2 |
| With the wide display, before this work | 153, 292, 355, 359, 245 |
| The display is laid out once | 33, 66, 96, 62, 64 |
| Bars and hearts are plain layers | 41, 72 |
| A card is drawn as one picture | 41, 51, 65, 67, 68 |
| No animation in the display at all | 7, 14, 11 |
| Only the card that comes or goes is animated | 5, 26, 37 |
| Finds and achievements rise and fade, without a spring | 7, 15, 14 |
| The same with the first tools | 6, 7, 6, 20, 19 |
| Finn on her back and a cracker every five seconds | 9, 14, 22, 23, 49 |
| Fourteen minutes: two of story, then play through every layer twice | 10, 7, 4, 8, 17, 12, 36, 54, 5, 14, 13, 16, 31, 15 |
| Edge of the Sea and the Seam, labels of finds move | 49, 9 |
| The same, the labels only appear | 20 |
| The same, and only gold lands with a flourish | 17, 11 |
| The same through every layer | **6, 9, 8, 7, 9, 7** |
| Bell Hall | minutes 2 and 3: 8, 11 |
| Tide Cave, walking beside its moving water | 0, 0 |
| Finn's Door, the hall and his room | 14 |

- An animation that was attached to the whole display moved everything in it whenever a card came or went. While it ran, about every third
  frame came after 12.5 ms and not after 8.3, though neither the processor nor the graphics chip was busy. So an animation belongs to
  the one thing that moves, and nothing during play springs.
- Drawing the bars and cards in another way did not help. Both stayed, because they look the same.
- The Edge of the Sea had most of the late frames, because there is something to pick up all the time and the labels over her head moved. Now
  they only appear and go, except for gold. Moving them by themselves and not with `withAnimation` did not help.
- Fourteen minutes did not warm the phone, and all memory stayed under 720 MB.
- Any change of the display can cost one frame of 16.8 ms, such as a percent less in the lamp. That is one every few seconds.

Pictures of the scenery, in megabytes by the calculation of `BudgetTests`, which allows 100: hot spring and Bell Hall 58, climbing
kiln and Tide Cave 57, Finn's room 56, the layers 69 to 84, the Seam and the broken village 93. The festival takes 102 in the larger check
with `REPORT=1`. Near a door the phone keeps what lies behind it as well, so that nobody waits there: up to 153 in the Tide Cave.

### An hour later

`-soak 1 -scenes 0` in the village and with `-leg 5` at the Edge of the Sea, before and after the last five lines of "Trades", on the same phone.
The main thread is the median of the place in ms, instructions and cycles are millions a frame over the whole minute.

| | Village before | after, three runs | Edge of the Sea before | after |
|---|---|---|---|---|
| Main thread | 2.59 | 1.96, 2.07, 2.04 | 1.79 | 1.60 |
| Instructions | 12.5 | 10.5, 10.5, 10.5 | 11.8 | 10.6 |
| Cycles | 4.8 | 4.3, 4.0, 3.9 | 4.9 | 4.2 |
| Late frames in the minute | 6 | 7, 8, 8 | 17 | 15 |

The Time Profiler before the changes, share of the main thread with everything a function calls:

| Village | Share | Edge of the Sea | Share |
|---|---|---|---|
| `Cast.update` | 50 % | `Cast.update` | 38 % |
| `Villager.draw` | 21 % | `Miner.draw` | 22 % |
| `Scenery.picture` | 21 % | `Renderer.draw` | 20 % |
| `Miner.draw` | 20 % | `Renderer.encode` | 17 % |
| `Renderer.draw` | 19 % | `Scenery.picture` | 12 % |
| `Renderer.encode` | 16 % | `Miner.drawHair` | 11 % |
| `Mesh.stroke` | 11 % | `CreaturePuppet.drawHermitCrab` | 9 % |
| `Miner.drawHair` | 11 % | `Mesh.stroke` | 8 % |
| `Stage.add` | 9 % | `GroundMap.init` | 5 % |
| `Villager.drawArm` | 7 % | `Renderer.upload` of the ground | 4 % |

Now and then the display stayed one frame behind for a quarter to half a second, so that 8 to 26 frames in a row took 17 ms, though the main
thread needs 2. It came 4 times in 18 minutes. After any late frame one picture too many stayed queued, and each new one then waited
about 6 ms for the screen. The game now leaves out one picture when that happens (`PictureQueue`).

### After noon

Ten minutes of play through every layer with that fix: 47 late frames, never five in a row, and a wait for the screen of 0.02 ms in every
minute. It stepped in 14 times. The phone stayed cool and memory levelled off at 633 MB.

The same minutes with less work for each picture: a creature that stands still is drawn 60 times a second and moved 120 times, the places of
a figure are worked out once and not for each point, and the kept list of what is in the mountain spares the scenery most of its searching.
Median of three runs each, in turns.

| | Village before | after | Edge of the Sea before | after |
|---|---|---|---|---|
| Main thread | 1.86 | 1.69 | 1.50 | 1.28 |
| Slowest 5 % | 2.60 | 2.42 | 2.34 | 2.11 |
| Instructions | 10.3 | 9.5 | 10.5 | 9.7 |
| Cycles | 4.1 | 3.9 | 4.2 | 3.9 |
| Late frames in the minute | 3 | 2 | 8 | 8 |

Not measured on the phone yet: scenery that never moves by itself is worked out once, names are compared by number, and the usual corner of an
outline needs no square root. Rules, scenery and figures together take 8 % fewer instructions in the village for it, and hardly any less in the
caves.

### Trades

What was tried for speed or for looks, what it was expected to cost, and what it did.

| Change | Expected | Measured | Does it show? | Decision |
|---|---|---|---|---|
| Sky behind the openings of the caves, still or moving | nothing that matters | at most 0.02 ms | yes, that is the point | on for every phone |
| Clean lines along the openings | under 0.05 ms | 0.01 to 0.04 ms | yes, and the line does not shimmer | on for every phone |
| Labels of finds appear at once, and only gold lands with its rays | half of the late frames deep down | 46 late frames at the Edge of the Sea became 12 | a little | on for every phone |
| The map of the ground goes to the graphics chip only when it changed | 4 % of the main thread | with the next one 2 to 5 % fewer cycles and instructions | no | on for every phone |
| Sound levels are worked out 30 times a second and not 120 | 1 to 3 % of the main thread | see the line above | should not be heard | on for every phone |
| Labels of finds move again, as plain layers that the system moves | no more late frames than without movement | Edge of the Sea 12 without, 10 and 10 with | yes, as before the change below, but the last label goes at once | on for every phone |
| The last label floats away too | nothing | 9 and 10 late frames in a row in two runs of three, none in three runs without it. Perhaps not the cause, see below | a little | not kept |
| Villagers who stand still are drawn in turns at 120 pictures a second, hair, lines and rows worked out once | a third less in the village, 10 to 15 % below | 22 % less in the village, 11 % at the Edge of the Sea | no | on for every phone |
| Finds and achievements fade in without a spring | no late frames from them | 37 late frames a minute became 14 | hardly | on for every phone |

## Less work for the graphics chip, 25 December 2026

The same `App/phone.sh lab` as below on the same phone, after these changes. The pictures of `-stills 1` stayed the same but for steps of
one or two in 255.

- The map has a border of air and rock, so one question to it answers what four did. Lamplight and rock need a third less.
- Rock far from any lamp, foam in the dark and walls behind an opening are not worked out.
- Figures that do not fade are drawn without blending.
- The dark of the ending's night is in the inks of the sky, not in two sheets over the whole screen.
- Fibres, spots and borders of the paper are drawn once for each size of the screen. That takes 15 MB, or 23 MB on the open Duo.

| Scene | Frame before | Frame | Lamplight | Rock | Parts | Figures | Water | Wear |
|---|---|---|---|---|---|---|---|---|
| Pro Max, festival in the snow | 2.51 | 1.59 | 0.08 | 0.61 | 0.49 | -0.02 | -0.03 | 0.34 |
| Pro Max, honeycomb | 3.88 | 2.68 | 0.42 | 1.11 | 0.55 | 0.01 | 0.26 | 0.39 |
| Pro Max, cave in cedarRoots | 2.91 | 2.05 | 0.21 | 1.03 | 0.42 | 0.01 | -0.00 | 0.38 |
| Pro Max, cave in fireAndIce | 2.85 | 2.06 | 0.22 | 0.92 | 0.50 | 0.01 | 0.00 | 0.39 |
| Pro Max, cave in roseCity | 2.98 | 2.18 | 0.24 | 1.05 | 0.47 | 0.00 | -0.00 | 0.38 |
| Pro Max, cave in redEarth | 3.37 | 2.38 | 0.26 | 1.08 | 0.41 | -0.00 | 0.23 | 0.38 |
| Pro Max, cave in edgeOfTheSea | 3.31 | 2.34 | 0.19 | 1.05 | 0.47 | -0.01 | 0.24 | 0.38 |
| Pro Max, the Seam | 3.16 | 2.23 | 0.27 | 0.97 | 0.56 | -0.01 | -0.02 | 0.37 |
| Pro Max, ending 14.0 | 1.89 | 1.18 | 0.03 | 0.39 | 0.37 | -0.00 | -0.01 | 0.38 |
| Pro Max, credits 30.0 | 3.02 | 2.28 | 0.31 | 1.17 | 0.39 | 0.00 | -0.00 | 0.38 |
| Duo open, festival in the snow | 3.76 | 2.44 | 0.11 | 0.92 | 0.78 | 0.01 | -0.01 | 0.57 |
| Duo open, honeycomb | 5.65 | 3.91 | 0.51 | 1.64 | 0.80 | -0.01 | 0.38 | 0.58 |
| Duo open, cave in cedarRoots | 4.39 | 3.11 | 0.28 | 1.60 | 0.62 | 0.00 | -0.01 | 0.59 |
| Duo open, cave in fireAndIce | 4.26 | 3.11 | 0.28 | 1.46 | 0.75 | -0.01 | -0.03 | 0.55 |
| Duo open, cave in roseCity | 4.38 | 3.21 | 0.31 | 1.56 | 0.74 | -0.00 | -0.01 | 0.57 |
| Duo open, cave in redEarth | 4.99 | 3.50 | 0.30 | 1.61 | 0.55 | -0.01 | 0.32 | 0.57 |
| Duo open, cave in edgeOfTheSea | 4.99 | 3.55 | 0.26 | 1.60 | 0.68 | -0.00 | 0.38 | 0.58 |
| Duo open, the Seam | 5.60 | 3.40 | 0.43 | 1.50 | 0.87 | -0.01 | -0.02 | 0.55 |
| Duo open, ending 14.0 | 4.17 | 1.92 | 0.04 | 0.51 | 0.76 | -0.01 | -0.01 | 0.57 |
| Duo open, credits 30.0 | 6.05 | 3.53 | 0.47 | 1.75 | 0.68 | -0.01 | -0.02 | 0.57 |

## Room to spare on a phone, 25 December 2026

`App/phone.sh lab` draws each scene again and again without a rest, so that the graphics chip runs at full speed. This is what a frame
really takes there, in milliseconds, on an iPhone 18 Pro Max, and what it takes less when one layer is left out. At 120 frames a second
there are 8.3. The longer times in the baseline below are the same work on a chip that takes its time. The last three rows were
measured when it had begun to slow down a little.

| Scene | Frame | Lamplight | Rock | Parts | Figures | Water | Wear |
|---|---|---|---|---|---|---|---|
| Pro Max, festival in the snow | 2.51 | 0.15 | 0.84 | 0.73 | 0.35 | 0.01 | 0.51 |
| Pro Max, honeycomb | 3.88 | 0.75 | 1.52 | 0.68 | 0.13 | 0.32 | 0.48 |
| Pro Max, cave in cedarRoots | 2.91 | 0.37 | 1.40 | 0.50 | 0.10 | -0.00 | 0.49 |
| Pro Max, cave in fireAndIce | 2.85 | 0.38 | 1.22 | 0.59 | 0.13 | -0.00 | 0.50 |
| Pro Max, cave in roseCity | 2.98 | 0.43 | 1.32 | 0.59 | 0.10 | -0.01 | 0.48 |
| Pro Max, cave in redEarth | 3.37 | 0.46 | 1.46 | 0.47 | 0.06 | 0.30 | 0.48 |
| Pro Max, cave in edgeOfTheSea | 3.31 | 0.32 | 1.47 | 0.62 | 0.12 | 0.33 | 0.49 |
| Pro Max, the Seam | 3.16 | 0.52 | 1.36 | 0.67 | 0.09 | -0.00 | 0.49 |
| Pro Max, ending 14.0 | 1.89 | 0.05 | 0.50 | 0.82 | -0.00 | -0.00 | 0.49 |
| Pro Max, credits 30.0 | 3.02 | 0.55 | 1.43 | 0.48 | 0.01 | -0.01 | 0.49 |
| Duo open, festival in the snow | 3.76 | 0.17 | 1.28 | 1.02 | 0.53 | -0.00 | 0.75 |
| Duo open, honeycomb | 5.65 | 0.91 | 2.39 | 0.99 | 0.09 | 0.50 | 0.72 |
| Duo open, cave in cedarRoots | 4.39 | 0.48 | 2.21 | 0.84 | 0.07 | -0.01 | 0.74 |
| Duo open, cave in fireAndIce | 4.26 | 0.52 | 1.92 | 0.92 | 0.16 | -0.00 | 0.75 |
| Duo open, cave in roseCity | 4.38 | 0.54 | 2.06 | 0.93 | 0.09 | -0.00 | 0.75 |
| Duo open, cave in redEarth | 4.99 | 0.55 | 2.29 | 0.80 | 0.10 | 0.49 | 0.74 |
| Duo open, cave in edgeOfTheSea | 4.99 | 0.44 | 2.27 | 0.99 | 0.14 | 0.50 | 0.64 |
| Duo open, the Seam | 5.60 | 0.57 | 2.15 | 0.80 | -0.56 | -0.69 | 0.35 |
| Duo open, ending 14.0 | 4.17 | -0.02 | 0.83 | 2.12 | -0.05 | -0.04 | 1.00 |
| Duo open, credits 30.0 | 6.05 | 0.97 | 2.62 | 1.09 | -0.05 | -0.06 | 1.00 |

## Baseline on a phone, 25 December 2026

`App/phone.sh` on an iPhone 18 Pro Max with iOS 27.3, plugged in. The Duo rows are drawn by the same phone at the size of the
open Duo, so they are not results of a Duo.

- The title is there 0.62 s after launch.
- A real 120 frames a second. In 14 minutes of scenes and play, 181 of about 100,800 updates of the screen came without a new
  frame (0.2 %). The longest wait was 42 ms. Most of them are in the lift and on the way home, while places load.
- The heat stayed nominal all the time. Use of the battery is not known, because the phone was charging.
- Footprint in play 361 to 484 MB with all pictures, of which the graphics chip holds 182 to 290 MB. The highest, 625 MB, was in
  the scenes below, which keep a second renderer.

| In play | Frames | Missed | Main thread, ms: middle / slowest 1% / slowest | Graphics, ms: middle / slowest 1% |
|---|---|---|---|---|
| Opening | 2807 | 1 | 1.39 / 2.28 / 6.14 | 6.11 / 6.63 |
| Ending | 2696 | 7 | 1.63 / 2.42 / 17.24 | 6.03 / 6.58 |
| Credits | 14265 | 16 | 2.45 / 4.23 / 9.74 | 5.88 / 6.44 |
| Village in the snow | 5500 | 2 | 2.67 / 5.69 / 9.90 | 6.14 / 6.61 |
| Village in the evening | 5165 | 2 | 2.61 / 5.65 / 8.24 | 5.89 / 6.31 |
| Cedar Roots | 11347 | 9 | 1.55 / 5.40 / 11.85 | 6.01 / 6.43 |
| Fire and Ice | 11774 | 24 | 1.57 / 3.10 / 26.32 | 6.02 / 6.43 |
| Rose City | 11799 | 7 | 1.69 / 5.56 / 7.06 | 6.00 / 6.44 |
| Red Earth | 11763 | 33 | 1.72 / 5.62 / 12.69 | 5.96 / 6.43 |
| Edge of the Sea | 11772 | 26 | 1.52 / 5.73 / 23.11 | 6.01 / 6.41 |
| The Seam | 11747 | 54 | 1.39 / 5.77 / 15.87 | 6.06 / 6.52 |

The heaviest scenes, in milliseconds as median / slowest 5 %:

| Scene | Processor | Graphics | Sent to finished | Million cycles | Without rest | Footprint, MB | Pictures, MB |
|---|---|---|---|---|---|---|---|
| Pro Max, festival in the snow | 2.04 / 3.45 | 6.21 / 6.95 | 6.95 / 7.86 | 4.3 | 0.36 | 561 | 167 |
| Pro Max, honeycomb | 1.09 / 1.76 | 5.64 / 6.34 | 6.32 / 6.97 | 2.6 | 0.34 | 511 | 117 |
| Pro Max, cave in cedarRoots | 0.96 / 1.63 | 5.38 / 6.03 | 6.07 / 6.73 | 2.6 | 0.31 | 496 | 120 |
| Pro Max, cave in fireAndIce | 1.14 / 2.03 | 5.32 / 5.98 | 5.96 / 6.61 | 2.6 | 0.33 | 525 | 145 |
| Pro Max, cave in roseCity | 1.24 / 1.49 | 5.97 / 6.23 | 6.62 / 6.88 | 1.8 | 0.28 | 518 | 142 |
| Pro Max, cave in redEarth | 1.46 / 1.65 | 5.92 / 6.28 | 6.51 / 6.98 | 1.8 | 0.29 | 532 | 156 |
| Pro Max, cave in edgeOfTheSea | 1.03 / 1.46 | 5.72 / 6.01 | 6.34 / 6.76 | 1.8 | 0.29 | 505 | 129 |
| Pro Max, the Seam | 1.14 / 1.30 | 5.92 / 6.03 | 6.60 / 6.78 | 1.5 | 0.26 | 538 | 162 |
| Pro Max, night of the ending | 1.44 / 1.65 | – | 2.79 / 6.74 | – | – | 567 | 186 |
| Duo open, festival in the snow | 3.50 / 4.23 | 6.54 / 6.79 | 7.36 / 7.61 | 4.1 | 0.42 | 560 | 176 |
| Duo open, honeycomb | 1.47 / 1.68 | 5.60 / 6.54 | 6.36 / 7.33 | 1.8 | 0.29 | 513 | 125 |
| Duo open, cave in cedarRoots | 1.49 / 1.78 | 5.51 / 6.87 | 6.24 / 7.66 | 1.9 | 0.27 | 512 | 128 |
| Duo open, cave in fireAndIce | 1.90 / 2.28 | 6.16 / 6.67 | 6.85 / 7.47 | 2.3 | 0.31 | 536 | 153 |
| Duo open, cave in roseCity | 1.53 / 1.76 | 5.66 / 6.13 | 6.32 / 6.85 | 1.9 | 0.31 | 533 | 150 |
| Duo open, cave in redEarth | 1.52 / 1.81 | 6.03 / 7.01 | 6.71 / 7.78 | 1.9 | 0.26 | 560 | 165 |
| Duo open, cave in edgeOfTheSea | 1.43 / 1.63 | 5.58 / 6.64 | 6.33 / 7.42 | 1.8 | 0.32 | 521 | 138 |
| Duo open, the Seam | 1.14 / 1.31 | 5.71 / 6.06 | 6.46 / 6.71 | 1.5 | 0.26 | 555 | 170 |
| Duo open, night of the ending | 1.47 / 1.74 | – | 3.94 / 5.24 | – | – | 585 | 194 |
| Duo open, on its side, festival in the snow | 3.72 / 4.67 | 6.56 / 6.93 | 7.37 / 7.75 | 4.7 | 0.46 | 560 | 176 |
| Duo open, on its side, honeycomb | 1.39 / 1.62 | 5.60 / 6.61 | 6.38 / 7.40 | 1.8 | 0.27 | 513 | 125 |
| Duo open, on its side, cave in cedarRoots | 1.49 / 1.71 | 5.94 / 6.61 | 6.66 / 7.37 | 1.8 | 0.29 | 517 | 128 |
| Duo open, on its side, cave in fireAndIce | 1.55 / 1.88 | 5.58 / 6.33 | 6.21 / 7.12 | 2.2 | 0.32 | 546 | 153 |
| Duo open, on its side, cave in roseCity | 0.74 / 0.99 | 6.00 / 6.14 | 6.67 / 6.87 | 2.3 | 0.34 | 543 | 150 |
| Duo open, on its side, cave in redEarth | 1.02 / 1.78 | 6.01 / 6.58 | 6.71 / 7.44 | 2.1 | 0.27 | 549 | 165 |
| Duo open, on its side, cave in edgeOfTheSea | 1.48 / 1.87 | 5.97 / 6.63 | 6.60 / 7.44 | 2.1 | 0.29 | 528 | 138 |
| Duo open, on its side, the Seam | 1.01 / 1.21 | 5.77 / 6.57 | 6.50 / 7.31 | 1.4 | 0.22 | 552 | 171 |
| Duo open, on its side, night of the ending | 0.64 / 0.92 | – | 3.68 / 3.97 | – | – | 586 | 194 |

The open Duo has half as many pixels again, and still takes the same time. So the system runs the graphics chip only as fast as
120 frames need, as it does with the processor. Its milliseconds do not say how much room is left, and hardly fall when work is
saved. What falls is the power it takes.

## Playing by itself, 25 December 2026

`-soak` on the 18 Pro Max simulator, which shows 60 frames a second. Before is six minutes, after is ten:

| | Before | After |
|---|---|---|
| Late frames in a minute | 104 | 5.5 |
| Main thread, slowest 1% of a minute, ms | 18 to 27 | 5.5 to 6.7 |
| Longest wait for a frame, ms | 405 | 78 |

- Starting a sound held up the main thread for about 10 ms, because the player was stopped first. All sound work now has a
  queue of its own, and a new effect takes the place of the old one without a stop.
- With one heart left the village is loaded, so that waking up there does not hold up the picture.
- The run also crashed once: water that poured over her on the way up made a splash with a speed below zero.
- The memory of the app stays at 81 to 82 MB from the third minute to the tenth.

## Parts cut close to their ink, 25 December 2026

Each part is cut into up to four pieces without its empty paper, and the pieces of a set are packed tightly. Before / after on
the 18 Pro Max, without compression:

| Place | Pictures of parts, MB | All pictures, MB |
|---|---|---|
| Festival in the snow | 288 / 142 | 434 / 288 |
| Honeycomb | 106 / 56 | 251 / 201 |
| Cave in Cedar Roots | 121 / 62 | 266 / 207 |
| Cave in Fire and Ice | 179 / 102 | 324 / 248 |
| Cave in Rose City | 168 / 97 | 314 / 243 |
| Cave in Red Earth | 222 / 123 | 367 / 269 |
| Cave in Edge of the Sea | 136 / 78 | 282 / 224 |
| The Seam | 229 / 134 | 374 / 280 |
| Night of the ending | 303 / 177 | 448 / 322 |

The work for a frame is the same as before. 144 pictures from before and after, of the whole mountain, every sky and every
scene of the story, show no gaps along the cuts. Only the edges of parts differ, by the way they are smoothed.

Asking what the scenery sounds like, five times a second, takes 0.10 ms in the festival and 0.01 to 0.05 ms below it.

## Only the grounds nearby, 25 December 2026

The array of ground pictures has 24 slots instead of one for each of the 47 materials, and `MaterialInks.slot` says where a
picture is. The ground map knows every material that the shader can find in it. A frame waits for any that are missing, so it
never shows a wrong ground. In play they are loaded in the background well before. Tests check that no place on 12
mountains and no moment of a story needs more than 24, and read back what is in the slots after jumping about.

| | Before | After |
|---|---|---|
| Ground pictures, without compression, MB | 251 | 128 |
| All pictures, festival in the snow, MB | 557 | 434 |
| All pictures, caves, MB | 389 to 490 | 266 to 367 |
| Title after, seconds, middle of 5 starts | 2.31 | 2.18 |

The work for a frame has not changed. Eight places on the Pro Max are the same to the last bit, except for the crumbs that
fly at random in the honeycomb. The lift now loads the place it goes to while it is dark, and "Go home" while it asks.
After a faint the last picture stays until the village is complete.

## Only the used rows, and grounds from a table, 25 December 2026

Before / after on the 18 Pro Max. The pictures are counted without compression, as on the simulator.

| Place | Pictures of parts, MB | All pictures, MB | Million instructions | Million cycles |
|---|---|---|---|---|
| Festival in the snow | 381 / 288 | 649 / 557 | 10.1 / 9.7 | 6.8 / 6.4 |
| Honeycomb | 201 / 106 | 469 / 374 | 8.0 / 5.0 | 4.9 / 3.5 |
| Cave in Cedar Roots | 201 / 121 | 469 / 389 | 6.0 / 4.7 | 4.1 / 3.6 |
| Cave in Fire and Ice | 313 / 179 | 581 / 447 | 8.3 / 6.3 | 5.1 / 4.6 |
| Cave in Rose City | 290 / 168 | 559 / 437 | 6.7 / 4.5 | 4.3 / 3.6 |
| Cave in Red Earth | 313 / 222 | 581 / 490 | 7.3 / 4.8 | 4.5 / 3.7 |
| Cave in Edge of the Sea | 179 / 136 | 447 / 405 | 7.6 / 4.4 | 4.8 / 3.7 |
| The Seam | 313 / 229 | 581 / 497 | 5.3 / 4.0 | 3.7 / 3.4 |

150 frames into each place the picture is the same as before, apart from new animals, ores and rooms. The festival, where nothing
is new, differs by at most one step of colour on the Pro Max.

## Faster figures, 25 December 2026

The same picture to the last bit, checked with a sum over 350 million corners. Before / after, on the same simulators:

| Screen | Place | Million instructions | Million cycles | Allocated, KB | Processor, ms | Without rest, ms |
|---|---|---|---|---|---|---|
| Pro Max | Festival in the snow | 25.3 / 10.1 | 7.7 / 6.8 | 7760 / 719 | 4.65 / 3.85 | 0.60 |
| Pro Max | Honeycomb | 9.8 / 8.0 | 6.0 / 4.9 | 1088 / 432 | 3.62 / 2.96 | 0.53 |
| Pro Max | Cave in Cedar Roots | 8.0 / 6.0 | 4.9 / 4.1 | 1185 / 369 | 3.03 / 2.74 | 0.39 |
| Pro Max | Cave in Fire and Ice | 12.4 / 8.3 | 6.8 / 5.1 | 3268 / 515 | 3.78 / 2.91 | 0.53 |
| Pro Max | Cave in Rose City | 7.9 / 6.7 | 5.0 / 4.3 | 689 / 285 | 3.04 / 2.92 | 0.45 |
| Pro Max | Cave in Red Earth | 9.2 / 7.3 | 5.3 / 4.5 | 1240 / 342 | 3.22 / 3.01 | 0.50 |
| Pro Max | Cave in Edge of the Sea | 9.9 / 7.6 | 5.5 / 4.8 | 1318 / 376 | 3.14 / 3.15 | 0.47 |
| Pro Max | The Seam | 6.5 / 5.3 | 4.2 / 3.7 | 689 / 284 | 2.96 / 2.63 | 0.35 |
| Duo open | Festival in the snow | 31.3 / 12.3 | 9.9 / 7.8 | 11315 / 952 | 5.58 / 4.47 | 0.74 |
| Duo open | Honeycomb | 10.2 / 8.2 | 6.2 / 5.1 | 1090 / 434 | 4.03 / 3.51 | 0.53 |
| Duo open | Cave in Cedar Roots | 9.1 / 6.5 | 5.7 / 4.4 | 1783 / 397 | 3.70 / 2.84 | 0.41 |
| Duo open | Cave in Fire and Ice | 12.9 / 8.6 | 7.3 / 5.3 | 3269 / 547 | 4.40 / 3.34 | 0.54 |
| Duo open | Cave in Rose City | 9.9 / 7.6 | 6.1 / 4.9 | 815 / 375 | 3.70 / 3.19 | 0.46 |
| Duo open | Cave in Red Earth | 9.8 / 7.7 | 6.1 / 4.9 | 1285 / 366 | 3.85 / 3.22 | 0.46 |
| Duo open | Cave in Edge of the Sea | 10.3 / 7.8 | 6.6 / 4.9 | 1318 / 378 | 3.78 / 3.26 | 0.47 |
| Duo open | The Seam | 6.8 / 5.5 | 4.6 / 3.8 | 703 / 298 | 3.10 / 2.66 | 0.36 |
| Duo open, on its side | Festival in the snow | 36.4 / 14.4 | 11.4 / 8.7 | 14070 / 1124 | 5.95 / 4.95 | 0.86 |
| Duo open, on its side | Honeycomb | 8.4 / 7.2 | 5.2 / 4.6 | 796 / 389 | 3.53 / 3.33 | 0.45 |
| Duo open, on its side | Cave in Cedar Roots | 8.8 / 6.2 | 5.3 / 4.3 | 1385 / 399 | 3.38 / 2.88 | 0.41 |
| Duo open, on its side | Cave in Fire and Ice | 11.4 / 7.7 | 6.8 / 5.0 | 1973 / 498 | 4.02 / 3.22 | 0.47 |
| Duo open, on its side | Cave in Rose City | 11.2 / 7.9 | 6.8 / 5.0 | 1762 / 452 | 4.05 / 3.29 | 0.47 |
| Duo open, on its side | Cave in Red Earth | 9.4 / 7.1 | 5.8 / 4.7 | 1286 / 366 | 3.65 / 2.99 | 0.45 |
| Duo open, on its side | Cave in Edge of the Sea | 9.7 / 7.2 | 6.3 / 4.6 | 1319 / 377 | 3.73 / 2.78 | 0.46 |
| Duo open, on its side | The Seam | 6.1 / 4.9 | 4.0 / 3.5 | 678 / 280 | 2.62 / 2.38 | 0.31 |

"Without rest" is a frame up to encoding when the next one follows at once. It shows what the work takes at full speed: well under
1 ms everywhere. In the game, and in the "Processor" column, the system slows the processor down as soon as there is time to spare.
So there milliseconds hardly fall when work is saved. What falls is the power it takes. Judge changes by cycles and instructions.

- Tools, benches and necks were read from their text and cut into triangles again in every frame. Now that is done once.
- Bands along a line, which make up most of every figure, are written into one list instead of three.
- The corners of all figures go straight into the buffer for the graphics chip, without joining them first.
- Villagers are drawn into storage that is kept, and only when they are on the screen. The others live on unseen.

## Baseline, 25 December 2026

Build 1083034 with the new measurement, simulators of the 18 Pro Max and the Duo with iOS 27.3 on an M1 Max.

- From the tap on the icon to the title: 1.65 s in three recordings.
- Footprint on the title 145 MB, in the village and the caves 149 to 152 MB. The highest, at launch, 240 MB (620 MB before
  pictures were loaded a few at a time).
- Title: 20 to 27 % of one processor core. Festival village: 33 to 43 %.
- Skipping the opening holds one frame for 82 ms, skipping the ending for 59 ms.

| Screen | Place | Processor | Step | Cast | Scenery | Ground | Encoding | Sent to finished | Parts | Allocations | Pictures, MB |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Pro Max | Festival in the snow | 4.60 / 5.72 | 0.00 | 2.88 | 0.20 | 0.10 | 1.36 | 6.16 / 7.16 | 291 | 8511, 7760 KB | 649, parts 381 |
| Pro Max | Honeycomb | 3.62 / 4.96 | 0.02 | 1.31 | 0.54 | 0.66 | 0.89 | 7.70 / 10.73 | 378 | 1668, 1088 KB | 469, parts 201 |
| Pro Max | Cave in Cedar Roots | 2.93 / 4.09 | 0.02 | 1.38 | 0.23 | 0.37 | 0.84 | 7.04 / 8.81 | 85 | 1687, 1185 KB | 469, parts 201 |
| Pro Max | Cave in Fire and Ice | 3.80 / 5.37 | 0.02 | 1.71 | 0.24 | 0.46 | 1.15 | 6.61 / 8.24 | 114 | 3832, 3268 KB | 581, parts 313 |
| Pro Max | Cave in Rose City | 2.71 / 3.97 | 0.02 | 0.89 | 0.28 | 0.62 | 0.75 | 7.00 / 8.70 | 61 | 963, 689 KB | 559, parts 290 |
| Pro Max | Cave in Red Earth | 3.01 / 5.04 | 0.02 | 1.07 | 0.28 | 0.56 | 0.82 | 6.72 / 9.79 | 111 | 1801, 1240 KB | 581, parts 313 |
| Pro Max | Cave in Edge of the Sea | 3.14 / 4.81 | 0.02 | 1.22 | 0.23 | 0.60 | 0.86 | 6.36 / 8.91 | 79 | 1791, 1318 KB | 447, parts 179 |
| Pro Max | The Seam | 2.88 / 3.84 | 0.02 | 1.06 | 0.33 | 0.40 | 0.87 | 7.17 / 9.18 | 68 | 962, 689 KB | 581, parts 313 |
| Pro Max | Night of the ending | 2.70 / 3.78 | – | – | – | – | – | 5.42 / 6.25 | – | – | 649, parts 381 |
| Duo open | Festival in the snow | 5.60 / 6.11 | 0.00 | 3.48 | 0.22 | 0.09 | 1.79 | 7.00 / 9.48 | 381 | 10534, 11315 KB | 657, parts 381 |
| Duo open | Honeycomb | 3.94 / 5.04 | 0.02 | 1.69 | 0.65 | 0.66 | 0.95 | 9.19 / 13.75 | 461 | 1676, 1090 KB | 478, parts 201 |
| Duo open | Cave in Cedar Roots | 3.65 / 4.64 | 0.02 | 1.79 | 0.27 | 0.42 | 1.06 | 8.01 / 11.62 | 100 | 2221, 1783 KB | 478, parts 201 |
| Duo open | Cave in Fire and Ice | 4.31 / 5.81 | 0.02 | 2.21 | 0.28 | 0.47 | 1.19 | 7.47 / 10.33 | 131 | 3834, 3269 KB | 589, parts 313 |
| Duo open | Cave in Rose City | 3.76 / 5.16 | 0.02 | 1.58 | 0.33 | 0.66 | 0.97 | 8.01 / 11.03 | 96 | 1158, 815 KB | 567, parts 290 |
| Duo open | Cave in Red Earth | 3.82 / 4.80 | 0.02 | 1.74 | 0.38 | 0.69 | 0.97 | 8.74 / 12.49 | 129 | 1855, 1285 KB | 589, parts 313 |
| Duo open | Cave in Edge of the Sea | 3.92 / 4.94 | 0.02 | 1.75 | 0.33 | 0.77 | 0.98 | 8.38 / 12.17 | 102 | 1792, 1318 KB | 455, parts 179 |
| Duo open | The Seam | 3.12 / 3.61 | 0.02 | 1.34 | 0.38 | 0.51 | 0.95 | 8.80 / 12.37 | 82 | 964, 703 KB | 589, parts 313 |
| Duo open | Night of the ending | 2.66 / 3.86 | – | – | – | – | – | 6.56 / 8.45 | – | – | 657, parts 381 |
| Duo open, on its side | Festival in the snow | 5.75 / 6.39 | 0.00 | 3.61 | 0.21 | 0.07 | 1.83 | 7.04 / 9.68 | 427 | 13123, 14070 KB | 657, parts 381 |
| Duo open, on its side | Honeycomb | 3.49 / 4.38 | 0.02 | 1.31 | 0.67 | 0.65 | 0.85 | 9.49 / 12.92 | 441 | 988, 796 KB | 478, parts 201 |
| Duo open, on its side | Cave in Cedar Roots | 3.58 / 4.68 | 0.02 | 1.95 | 0.23 | 0.35 | 1.03 | 7.86 / 11.57 | 72 | 2147, 1385 KB | 478, parts 201 |
| Duo open, on its side | Cave in Fire and Ice | 4.07 / 5.41 | 0.02 | 2.09 | 0.27 | 0.43 | 1.10 | 7.59 / 10.65 | 127 | 3066, 1973 KB | 589, parts 313 |
| Duo open, on its side | Cave in Rose City | 3.56 / 5.32 | 0.02 | 1.56 | 0.30 | 0.45 | 0.96 | 7.68 / 11.02 | 123 | 2401, 1762 KB | 567, parts 290 |
| Duo open, on its side | Cave in Red Earth | 3.64 / 4.74 | 0.02 | 1.52 | 0.35 | 0.58 | 0.97 | 8.50 / 12.72 | 110 | 1855, 1286 KB | 589, parts 313 |
| Duo open, on its side | Cave in Edge of the Sea | 2.89 / 4.43 | 0.02 | 1.12 | 0.22 | 0.45 | 0.91 | 7.91 / 11.46 | 85 | 1793, 1319 KB | 455, parts 179 |
| Duo open, on its side | The Seam | 2.75 / 3.69 | 0.02 | 1.31 | 0.16 | 0.44 | 0.90 | 8.83 / 12.29 | 73 | 955, 678 KB | 589, parts 313 |
| Duo open, on its side | Night of the ending | 2.36 / 3.90 | – | – | – | – | – | 6.34 / 8.22 | – | – | 657, parts 381 |

The honeycomb is made for measuring: small caves and ore in every wall. Of the real caves, Fire and Ice costs the most.

The most expensive functions on the main thread, with everything they call, from the Time Profiler during play on the Pro Max.
They contain each other in part, so they do not add up.

| Festival in the snow | Share | Fire and Ice | Share |
|---|---|---|---|
| `Villager.draw` | 49 % | `Miner.draw` | 18 % |
| `Mesh.stroke` | 16 % | `CreaturePuppet.draw` | 14 % |
| `flatMap` over all figures in `Renderer.encode` | 15 % | `GroundMap.init` | 12 % |
| `Hand.draw` | 14 % | `Scenery.picture` | 9 % |
| `Miner.draw` | 7 % | `flatMap` over all figures in `Renderer.encode` | 8 % |

Most of the time in the figures goes into arrays that grow while they are filled: a fifth of the festival frame is spent on
copying memory.

The Time Profiler works from the command line with a running game:

```sh
xcrun xctrace record --template 'Time Profiler' --device <simulator or phone> --attach <process> --time-limit 10s --output game.trace
xcrun xctrace export --input game.trace --xpath '/trace-toc/run/data/table[@schema="time-profile"]'
```
