# The app

Open `Kinmyaku.xcodeproj` in Xcode 27. The simulator needs no signing. For a phone, put your team id in
`Local.xcconfig` as `Signing.xcconfig` explains.

Debug builds show a small readout and take `-seed 7`, which starts a fresh mountain that is never saved.

## Measuring frame time

`-measure 1` draws the heaviest scenes at the sizes of the 18 Pro Max and the open Duo, prints the time each frame
took and quits. It is left out of normal release builds, so make a special one:

```sh
xcodebuild -scheme Kinmyaku -configuration Release -destination 'id=<phone>' -derivedDataPath build \
  -allowProvisioningUpdates SWIFT_ACTIVE_COMPILATION_CONDITIONS=MEASURE build
xcrun devicectl device install app --device <phone> build/Build/Products/Release-iphoneos/Kinmyaku.app
xcrun devicectl device process launch --console --device <phone> com.reaperhulk.kinmyaku -measure 1
```

A frame at 120 a second has 8.3 ms. Aim for under 5 ms of graphics on the phone; the simulator's graphics time is
not real.
