# Puppets

The miner, the companion, Elara and Finn: drawn as shapes and posed by code for the exact moment of each frame. The package needs only `GameCore`. It has no Metal in it, so it builds and runs its tests on Linux too.

## Use

Each character has an `update` for every drawn frame and a `draw(into:)` that fills a `Mesh` you keep.

```swift
var miner = Miner(), minerMesh = Mesh()
miner.update(dt, position: drawnPosition, player: game.player, input: input,
             pack: game.progress.pack, capacity: game.progress.packCapacity, digging: game.digTarget(input),
             friend: finn?.position, events: eventsSinceLastFrame)
miner.draw(into: &minerMesh)
```

- **Triangles.** `mesh.vertices` and `mesh.indices` (32-bit), back to front, in the game's tiles with y down. Move each vertex by `offset * lineThickness`. `Puppet.lineThickness` suits a view about 8 tiles wide.
- **Colours.** `ink` is an `Ink` raw value, and `Ink.hex` gives its sRGB colour. Values from 64 up give off light, so draw them at full strength in the dark.
- **Light.** Put the lantern's light at `miner.lamp` with strength `miner.lampBrightness`.
- **Also read** `miner.fade` (opacity after being hurt), `miner.pickTip` (where chips fly from) and `footfalls` (dust and footsteps).
- **Order.** Draw Elara first, then the miner. Pass Finn to the miner's `draw(into:with:)` instead of drawing him: he stands in front of her with her arm round him, so that his face shows.
- **Tools and water.** `update` also takes `water` (the row of the surface when her mouth is under it, from `World.waterLine`), `hasBell` for the helmet, and `mirrorHeat`. The grapple line, its hook and her bubbles are part of her mesh, so it can reach 7 tiles from her.
- **Sitting.** Set `miner.sits` or `companion.sits` for a scene. `position` is then the middle of the seat. Their feet are bare and hang about 0.25 tiles below it and 0.25 tiles in front, and they can still wave and cheer. The pickaxe is put aside.
- Call `miner.cheer()` for buying a tool or mending the village.

### Elara

Make `Elara(sleepingAt:)` for each hidden Elara near the screen, at the middle of her tile's floor. Update her with the miner's position and `miner.basketRim`. On `.found(.elara)` call `found()` and keep her: she hops over, is petted, and jumps into the basket. When `isInBasket` turns true, set `miner.carriesElara = true` and drop her. The miner carries her until the surface. Use `Elara(sittingAt:)` for the village.

### Finn

Make `Finn(at:)` at the middle of the floor of his tile once the nursery opens. On `.found(.finn)` call `found()`. The game takes the find out of the world then, so keep him for as long as the room exists. Pass `friend: finn.position` to the miner so that she turns to him for the hug. If she walks on, the hug waits until she stops and he has caught up. His bear is part of his mesh.

After the hug he comes along. `Miner.take(_:)` makes her kneel with her back to him, and he climbs on; `carriesFinn = true` puts him there at once, which `Cast` does for a game that goes on later. A cloth holds him, so she leaves the basket and never swings the pickaxe past her shoulder. `Cast.update(points:)` takes a place in tiles for him to point at, and `finnsMouth` is where to put his words. It is nil whenever he can't be heard: he ducks under the cloth as soon as she is hurt, faints, has no light or flies with the rocket, and looks out again a moment after all is well. On long quiet stretches he falls asleep. The `hug` and `back` scenes show all this, and `RideTests` checks it.

### The companion

For the scene after the ending. The companion carries Finn on their shoulders, holding his feet. Make `Companion(facing:)` and pass the position to stand at on every frame, with `friend:` set to the miner's position. Move that position to make them walk: the steps follow it, so the feet never slide. A calm pace is up to about 1.5 tiles a second. Both of them wave on `wave()`. This Finn is part of the companion's mesh, so do not draw another. They stand about 1.35 tiles tall together. The `family` scene in PuppetPreview shows it all.

### The villagers

A `Townsperson` is the keeper of a building, who comes back when it is mended, or a `Neighbour`. Four neighbours are there from the start and teach how the game goes round; the others come as more is mended. They all work, stroll and wave when the miner stops near. Keep one `VillagerCast`:

```swift
villagers.update(dt, game, position: drawnPosition, reach: reach)
let figures = villagers.figures        // draw after the buildings, before Elara and the miner
```

- **Words.** Keep one `TownTalk` for each saved game. `notice(_:_:)` tells it what happened, `words(from:_:)` gives what somebody says next, and `thanks(_:)` what they say when they come home: first what the player needs to know now, then the news, then what to aim for, then something of their own. The lessons and aims are in `TownTalk.swift`, the news in `TownLines.swift`, their own words in `VillagerLines.swift` and `NeighbourLines.swift`. Prompts are about buttons, and people about why. Nobody uses a name for the miner. `villagers.neighbour(of:)` finds whom to talk to, `speak(_:for:)` moves their mouth, and the bubble goes at `speechPoint`. The note on a broken door is `repair.lines.note`.
- **Digging.** They move aside when the ground beneath them is dug away, and go indoors if there is none left nearby.
- **Colours.** The villagers added nine `Ink` cases, from indigo to umber2, after pine2.
- **Change them** in `VillagerLook.swift` (who they are), `VillagerWork.swift` (how they work) and `VillagerTools.swift` (what they work with). For the neighbours these are `Townsperson.swift`, `NeighbourWork.swift` and `NeighbourTools.swift`.

```sh
swift run -c release VillagerPreview OUT 60 street visit forge
python3 Tools/villagers.py film OUT film.mp4 visit forge
```

## Check

```sh
swift test
swift run -c release PuppetPreview OUT 60 finn elara     # writes every frame's triangles; no names means all scenes
python3 Tools/preview.py sheet OUT sheet.png finn:0.5,2,4.4
python3 Tools/preview.py film OUT film.mp4 elara finn
```

The scenes play the real rules. `Tools/preview.py` needs numpy, skia-python and ffmpeg.

## Hands and limbs

`Limb` in `Limbs.swift` is an arm or a leg from its root over a joint to its end. `mesh.limb` draws it with a firm root, a clear elbow or knee that folds on the inside, and a taper to the end. `cloth(from:to:cap:point:width:)` is a sleeve or a trouser leg on it.

`Hand` in `Hands.swift` has five shapes: `relaxed`, `open`, `flat`, `grip` and `point`. Blend them with `mixed`, then `draw(_:at:way:side:size:_:)` puts one at the end of an arm. Size 1.08 suits the miner, 1.2 the companion and 0.8 Finn.

Hands follow their goals through `Swing` (round the shoulder, at the speed of an arm) or `Follower` (a point with some weight). `limbsNeverFlail` and `armsNeverFlail` check that no hand or foot jumps between frames and no elbow or knee bends backward.
