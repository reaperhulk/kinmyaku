# The app

Open `Kinmyaku.xcodeproj` in Xcode 27. The simulator needs no signing. For a phone, put your team id in
`Local.xcconfig` as `Signing.xcconfig` explains.

Debug builds show a small readout and take `-seed 7`, which starts a fresh mountain that is never saved. `-page settings`
opens a page at once (village, pack, lift, pause, map, stamps, achievements, settings, help or slots), and `-lesson climb` shows a prompt.

There are three saved games to choose from, on the title and in the pause. The last line of `Signing.xcconfig` turns them on.
Without it the game plays the first one and never mentions the others.

## Measuring on a phone

Plug in an iPhone that has been used with Xcode before, unlock it, and run:

```sh
App/phone.sh
```

It builds everything first and then waits for the phone to be unlocked, once. The game keeps the screen on while it measures,
and at the end the normal version is installed and opened. Results are printed and kept in `.build/phone/results`, and the game
writes them to a file on the phone as well. Measuring never touches a saved game, and a copy of the saves goes to
`.build/phone/saves` first. One run does two things:

- `-measure 1` draws the heaviest scenes at the sizes of the 18 Pro Max and the open Duo, about two minutes.
- `-soak 14` plays by itself for fourteen minutes: the opening, the ending and the credits, then the village, every layer and
  the Seam, once in the snow and once in the evening, with the real display, sound and lift. Once a minute it prints the time between frames, missed frames, the time of the main thread and of the graphics chip,
  memory, heat and battery. At the end it lists every place and the longest waits.

`App/phone.sh measure` and `App/phone.sh soak 5` run only one of them, and `App/phone.sh play` only installs the normal game.
The game has to stay in front.

To work on the shaders:

- `App/phone.sh lab` times whole frames with the graphics chip at full speed, and then without one layer at a time. The game stays
  open and awake, so the next version can be measured without another unlock. In the simulator, `-lab 1` does the same.
- `-stills 1`, in a version built with `SWIFT_ACTIVE_COMPILATION_CONDITIONS=MEASURE`, keeps pictures of 64 places, skies and moments
  of the story, which are the same each time. `App/compare.swift` holds those of two versions against each other, pixel by pixel.

Both also work in the simulator, as arguments of a debug build or of one made with
`SWIFT_ACTIVE_COMPILATION_CONDITIONS=MEASURE`. A frame at 120 a second has 8.3 ms. Aim for under 5 ms of graphics on the
phone; the simulator's graphics time is not real, and it shows only 60 frames a second.
