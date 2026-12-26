# Screens

Everything on screen that is not the world. The views take plain values and closures and know nothing of `GameSession`. The pictures are in `Assets/Screens` and are drawn by `Art/screens`. Open `ScreenPreviews.swift` in Xcode to see every screen with made-up numbers.

To see the same designs without Xcode, run `python3 -m http.server 8123` in the repository, then `node Art/screens/preview/shoot.js OUT 2 max/shop side/play`. The names after the scale are listed at the end of `screens.html`.

## Where each view goes

| View | Frame | Behind it |
| --- | --- | --- |
| `TitleScreen` | The whole screen. It reads the areas from the `ScreenLayout` it is given. | Nothing |
| `PlayDisplay` | `controlArea`, aligned to the top | The world |
| `TouchArt` | The whole screen, with points from `ScreenLayout` | The world |
| `PocketMap`, fold down the middle | `controlArea` inset by 12 at the sides, 190 at the top and 176 at the bottom | `ScreenArt.texture("waves")` |
| `PocketMap`, fold across | 310 wide, in the middle of `controlArea`, 146 from its top and 12 from its bottom | `ScreenArt.texture("waves")` |
| `VillageMenu`, `MapScreen`, `AchievementsScreen`, `HowToPlayScreen`, `PackPage` | `controlArea` | `ScreenArt.texture("waves")` over the whole screen, or over the control half when half open |
| `PauseScreen`, `SettingsScreen`, `LiftMenu` | `controlArea` | The world under black at 58 percent |
| `FindCard`, `Toast`, `ArrivalBanner`, `AchievementNotice`, `LessonCard` | Inside `controlArea`, under the display | The world |
| `PickupStack` | The whole screen, with the point above the miner's head and `wordArea` | The world, under the display |

`VillageState(progress)`, `AchievementsState(game)`, `PlayDisplayState(status, packWorth:)`, `MapState(world:progress:player:)` and `FindCard(find, catsLeft:)` make the values from the game's own types. Build `MapState` when the map opens. On a half-open Duo, build it again when the player enters another tile, at most four times a second.

### What things are worth

- Keep a `PickupLog`. On `.collected(ore)` call `add(ore, worth: progress.value(of: ore), at: time)`, call `expire(at: time)` on every step, and give `log.pickups` to `PickupStack`. More of the same ore joins the label that is up.
- `PlayDisplay` shows the pack below ground, and at home for as long as something is in it. With an empty pack at home it shows the purse. `openPack` opens `PackPage(state:close:)`.
- `VillageMenu` calls `rest` by itself when it opens at the shop with something in the pack, and then counts the sale out. The sale is made before the counting, so closing the menu loses nothing.
- `VillageState.ropes` adds the rope to the shop, and `buyRope` buys one.
- `VillageState.crackers` and `rocketPrice` add the later things to the shop. The rocket stands there once the festival hall is mended.
- `TreasureShelf(found:width:)` stands above the stamps. A treasure that is still lost shows only its shadow.
- `DoorCard(repair:standing:mend:)` stands at the door of a broken building, 260 points wide and at most about 160 high. `DoorCard.Standing(repair, progress, before:)` works out which of its three states it is in. Mark it with `takesRoom()`, and keep its touches from the stick.
- `ToolChange` and `VillageGoal` get every number from `Progress`, so a change of the rules needs no change here.

`HowToPlayScreen(jumpOnLeft:close:)` opens from the pause page, where `openHowToPlay` adds its button. `LessonCard("Push down to dig", sign: .dig)` is a prompt during play: keep it to one short sentence, show one at a time, and take it away once the player has done the move. `swing.png` and `swing_held.png` are the pickaxe button, 64 points across like the hook.

The prints on that page are stills of the real miner. To draw them again, run `PuppetPreview MINER 30 walk run dig wall stand` and `CreaturePreview ANIMALS 15 piglet`, then `Art/screens/lessons.py MINER ANIMALS Assets/Screens`.

## Motion

- Buttons sink 2 points and darken by 6 percent in 0.08 s. Touch controls shrink to 94 percent in 0.07 s.
- A find card slides in from the top in 0.35 s. After 0.28 s the stamp comes down from 1.6 to 1 in 0.26 s, with one heavy tap. Keep the card up for 3.2 s and show one at a time.
- On the card of a treasure, gold runs through the cracks from 0.4 s to 1.6 s (`MendedPicture.wait` and `run`). `treasure_<name>.wav` runs in time with it.
- A layer's banner stays for 2.6 s. The gold line runs out from its middle in 0.9 s.
- The gold on the repairs page takes 1.2 s to run on after each repair.
- The last heart beats every 1.2 s. The lamp pulses below 20 percent.
- With Reduce Motion on, the title, curtain, heart, lamp and stamp all keep still.

Colours are in `ScreenArt`. Headings and buttons are Reggae One, sentences and numbers are Zen Old Mincho Black. Both have an open licence, kept beside them in `Assets/Screens/Fonts`, and both grow with the reader's text size.

## App icon

`AppIcon.appiconset` holds the light, dark and tinted icons. The target needs the build setting `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`.
