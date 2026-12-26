# Hand-made rooms

Each room is a file in `Sources/GameCore/Rooms/`. `Art/rooms/rooms.py` writes them all from the drawings in
`Art/rooms/<layer>.py`, so change those and run it. `World.placeRooms` puts them into every new mountain.

| Key | Holds |
| --- | --- |
| `name` | The same as the file's name |
| `kind` | `landmark` (the big room of a place, with its stamp), `tool` (where an ability is found), `puzzle`, `challenge`, `quiet` or `secret` |
| `layer` | 0 to 4, as in `Layer` |
| `needs` | Abilities that the prize asks for. At most one that is not found in an earlier layer |
| `pickaxe` | Lowest pickaxe level that opens the way. Left out, it is 0, 1, 1, 2, 3 from the first layer to the last |
| `stamp`, `tool` | What lies at the `*`. Without either, `*` marks a place for ore, and nothing lies there. In `rope_well`, `sun_gallery` and `drowned_burrow` one of the ten treasures does (`Treasures.swift`) |
| `rows` | One character for each tile |
| `scenery` | Parts from `Art/parts/<set>`, back to front, in the words of `parts.json` scenes. `x` and `y` are tiles from the room's top left corner |

| Character | Tile | Character | Tile |
| --- | --- | --- | --- |
| `?` | Whatever the mountain has there | `d` | Open, and a way in. Always on an edge |
| `.` | Open | `%` | A way in behind clay |
| `#` | Bedrock, which nothing digs | `*` | The prize |
| `s` `c` `t` `h` `n` `N` | Soil, clay, stone, hard, dense and ancient rock | `e` | A place where Elara may sleep |
| `O` `:` | Boulder, sand | `^` | A crack that blows steam |
| `S` | Seal, opened by the mirror lamp | `1` `2` `3` `4` `5` `g` | Copper, silver, amethyst, opal, pearl and gold, in clay |
| `~` | Water | `G` | Gold in stone |

`*` and `e` need firm ground below them. They are under water when there is water above or beside them.

## What is checked

`RoomTests` plays every room with the game's own rules.

- On every `swift test`: recordings in `Tests/GameCoreTests/Proofs` go in at a door, reach the prize and leave, with level 0 boots and
  only the abilities asked for. Puzzles have a shell of bedrock, so nobody digs round them, and water stays in its basin.
- In the long search: the recordings are made, the prize is out of reach without the ability it asks for, and from every place that anyone
  can get to there is a way out or something left to dig, with 0, 25, 50, 75 and 100% of the loose ground dug away. Large
  rooms have more states than the search looks at, and then it says that it stopped early. Running out of air ends in the village, so
  it never counts as a trap.
- The umbrella is known to the search too: it is left out of the recordings, and no gap may be crossed with it where the line is asked for.
- A room that asks for the grapple line may also be solved with spring boots and a run of well-timed wall jumps.

After changing a room, run the long search for it and commit the new recording:

    ROOMS=1 ROOM=lost_kite WRITE_PROOFS=$PWD/Tests/GameCoreTests/Proofs \
      swift test -c release -Xswiftc -enable-testing --filter RoomTests

## Large landmarks and gates

Each room with a stamp has the large landmark of its place as the centrepiece. In `Art/rooms`, `@jordan x y [scale]` places all of its
moving pieces. The art of a layer's landmarks is loaded only near the rooms that show them. The gates between layers are not in room
files: `Scenery/Gates.swift` finds natural passages for them near each border.
