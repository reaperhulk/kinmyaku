# Performance

Results of `-measure 1` (see App/README.md), newest first. All from optimized builds. Times are milliseconds a frame, as
median / slowest 5 %. A frame at 120 a second has 8.3 ms, and the processor and the graphics chip each have all of it.

What the simulator cannot say: its graphics times are not those of a phone, and it counts no graphics memory. "Pictures" is
what the renderer's textures take without compression; a phone with an A15 or later keeps the coloured ones in half of that.
"Footprint" is without them on the simulator, and with them on a phone.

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
