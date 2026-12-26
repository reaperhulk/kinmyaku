# Kinmyaku

A mining game for iPhone, built for iPhone Duo's folding screen. Dig down under a hot-spring village, sell ore for better tools, and mend the village with gold.

| Folder | Holds |
| --- | --- |
| `GameCore/` | The rules, with no graphics. `swift test` runs on Mac and Linux, and on GitHub with 1,000 random mountains after every push. |
| `Puppets/` | The characters and how they move, as triangles for any renderer. |
| `App/` | The iPhone app: Metal renderer, touch controls, folding, sound. `App/mac.sh` plays it on a Mac with the keyboard. |
| `Assets/` | Finished files that the app loads, made by the scripts below. |
| `Art/` | Scripts that draw the art. The look is described in `Art/styles/STYLE.md`. |
| `Audio/` | Scripts that make the music and effects. |

Work happens on one branch per area, merged into `main`. This repository is public, so keep private messages, photos and recordings out of it.

## Before merging into `main`

Before each push, run `./test.sh`, which is also what GitHub runs. The app's own tests run in Xcode. `InvariantTests.swift` holds the promises that must survive every change: each mountain can be finished, nothing is lost for good, there is always a way home, and old saves still load.
