# The app

Open `Kinmyaku.xcodeproj` in Xcode 27. The simulator needs no signing. For a phone, put your team id in
`Local.xcconfig` as `Signing.xcconfig` explains.

Debug builds show a small readout and take `-seed 7`, which starts a fresh mountain that is never saved.

## Measuring on a phone

Plug in an iPhone that has been used with Xcode before, unlock it, and run:

```sh
App/phone.sh
```

It builds a release version that can measure, installs it, and runs two things. Results are printed and kept in
`.build/phone/results`. Saved games on the phone stay as they are.

- `-measure 1` draws the heaviest scenes at the sizes of the 18 Pro Max and the open Duo, about two minutes.
- `-soak 10` plays by itself for ten minutes: the village, then every layer and the Seam, with the real display, sound and
  lift. Once a minute it prints the time between frames, missed frames, the time of the main thread and of the graphics chip,
  memory, heat and battery. At the end it lists every place and the longest waits.

`App/phone.sh measure` and `App/phone.sh soak 3` run only one of them. The phone has to stay unlocked with the game in front.

Both also work in the simulator, as arguments of a debug build or of one made with
`SWIFT_ACTIVE_COMPILATION_CONDITIONS=MEASURE`. A frame at 120 a second has 8.3 ms. Aim for under 5 ms of graphics on the
phone; the simulator's graphics time is not real, and it shows only 60 frames a second.
