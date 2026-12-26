# Formats

How new art, figures, rooms, scenes, sounds and screens fit into the game. Positions are in tiles: x to the right, y
**down**, and y = 0 is the ground line of the village. A character's place is the middle of the ground under its feet. The
mountain is 40 tiles wide. Each of the 5 layers has 60 rows, and the Seam is the 8 rows below them.

Work on a branch of your own that starts from `main`. Add new files rather than editing shared ones. If you need a
change in a shared file, keep it to a line or two and say so when you ask for a merge. `SceneName`, `Cast`, `Scenery`,
`Dressing` and `GameSession` are the ones where branches meet.

**Every view has a budget** for parts, batches, overdraw and picture memory. `PERFORMANCE.md` says what it is, and the tests check it.

**Before every push, run `./test.sh` and see it pass.** It runs exactly what GitHub runs: every package, on 1,000 mountains.
A plain `swift test` tries only 120 mountains, so passing that is not enough. Merge `main` first, so that you have its fixes.
When a test fails, fix the cause; do not loosen a limit without saying so when you ask for a merge.

## Scenery parts
- Draw with `part()` and `place()` from `Art/world/parts.py`: 168 px a tile, `fill` and `line` pictures, an optional glow, and a
  description of the motion. Export to `Art/parts/<Set>/`, then run `Art/world/pack.py`, which writes `Assets/World/Parts/<Set>/`.
- One set is loaded for each place. 1,000 rows of its picture cost 6 MB of memory on a phone, and `pack.py` says how many rows each has.
  Things that every layer needs belong in `Extras`, which has room to spare. `COMMON` and `EXTRA` in `pack.py` move parts by name.
- Small things that belong to one layer go into its second set (`More...`), which has room. `LAYERS` in `pack.py` moves parts named
  `rock_LAYER_...` and `stash_LAYER...` and the scenes `life_LAYER` there, where LAYER is cedar, ice, rose, red or sea.
- A new set needs one line in `SceneName` (`PartSheet.swift`) and one in `SETS` in `Art/preview/preview.py`, in the same order.
- Decoration in caves: add a line to the layer's `CaveStyle` in `Dressing.swift` with the part names, spot, width, height, chance and most.
- The nine skies are in `Assets/World/skies.json` and `Sky.swift`. `SkyState(at:)` picks one from the clock and the season, and
  `Scenery.skyName` says which there is. `VillageStreet.swift` adds what only some skies bring.
- Parts of the village carry `repair` (a `Repair` name) and `mended`. Without them a part always shows.

## Jointed figures
- People and animals with limbs are Swift, in `Puppets/Sources/Puppets/`: `update(dt, ...)`, then `draw(into: &mesh)`. Flat inks come from
  `Ink`; 430 drawing units make a tile (`Puppet.unitsPerTile`). Up to about 6,000 triangles for a person and 2,000 for a small animal.
- Keep the struct `Sendable`, use no app frameworks, and make motion the same at 60 and 120 frames a second.
- `Cast` decides who is on screen and draws the farthest first. Add your figure there, and only while it is in view.
- A creature that affects play needs rules in `GameCore` with tests. The figure only reads them.

## Hand-made rooms
- One JSON file for each room in `GameCore/Sources/GameCore/Rooms/`: name, layer, `needs` (abilities), lowest pickaxe level, `rows` with one
  character a tile (`?` leaves the mountain as it is), doors, slots for finds, vents, water, and `scenery` in the words of parts.json scenes.
- Rooms never hold ore that the game needs, never cover a lift landing (columns 0 to 4) or the shrine's ground (columns 9 and 10), and
  always have a way out without tools beyond those they ask for.

## Scenes that play by themselves
- They live in the `Story/` package. A player for each scene gives a view, points per tile, ground map, lamps, scenery picture and figures for
  every frame, with sounds to start and a veil. It ends on the game's own view, and can always be skipped.
- `StoryPlayer(.opening, game, scenery, sheets: sheets)`: load `player.sets`, call `update` for each drawn frame and start the cues it returns,
  then draw `player.frame(playAreaSize)`. `skip()` and `close()` return cues too. Drop the player once `isFinished`.
- Lay `frame.veil` of paper over the picture. While `frame.message` is set, the words of `App/Private/message.txt` go there, in points
  from the corner of the play area. That file is ignored by git. Without it the scroll is blank.
- `StoryMoment` is for what happens while play goes on: the first time in a layer, and finding Elara. It changes the camera, adds one lamp and a few parts.
- To film a scene: `StoryDump` in `Story/` writes the frames, `Art/story/film.py` draws them and `Art/story/sound.py` adds the sounds.
- The great bowl is drawn by `SeamHall.swift` from an age in seconds, with the times in `Finale`.

## Sounds
- `Audio/README.md` lists every file, its event and its loop points. `SoundTable.swift` joins events to names. A missing file is silent.
- `SceneSounds.swift` in `Scenery` says what each part of the scenery sounds like, by the part's name. To give a new part a sound, add it
  to `voices` there. Loops grow louder as she comes near. Single sounds come now and then, and `light` ones also when she brushes past.
- `SkyMoments.swift` in `Scenery` shows lightning, falling stars and the rainbow after the rain, and brings their sounds.
- `Repair.stroke` in `VillagerWork.swift` says when each trade makes its sound.

## Screens
- New SwiftUI views go in `App/Kinmyaku/Screens/`, with their pictures in `Assets/Screens/`. Xcode picks up new files in both by itself.
- Views take plain values and closures, not `GameSession`, so that they can be previewed.
- Screens must work at 440 x 956 (18 Pro Max), 466 x 678 (Duo shut, with 84 kept free on the right for the camera and 34 at the bottom),
  669 x 951 and 951 x 669 (Duo open), and half open, when only the part below or beside the fold is theirs (`ScreenLayout.controlArea`).
- Text uses the system's text styles, so that it grows with the reader's setting. Touch targets are at least 44 points.

## Seeing it without a Mac
`SceneDump` in `Puppets/` writes one moment of the game, and `Art/preview/preview.py` draws it with the app's own shader code. The top of
each file says how to use it. It needs Swift, clang and GLM, and takes about a minute.

## Names
Only Finn and Elara have names in the game. The miner has none.
