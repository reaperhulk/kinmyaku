# Performance

Results of `-measure 1` (see App/README.md), newest first. All from optimized builds. Times are milliseconds a frame, as
median / slowest 5 %. A frame at 120 a second has 8.3 ms, and the processor and the graphics chip each have all of it.

What the simulator cannot say: its graphics times are not those of a phone, and it counts no graphics memory. "Pictures" is
what the renderer's textures take without compression; a phone with an A15 or later keeps the coloured ones in half of that.
"Footprint" is without them on the simulator, and with them on a phone.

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
