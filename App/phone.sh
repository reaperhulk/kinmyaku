#!/bin/zsh
# Measures the game on the iPhone that is plugged in, and keeps the results in .build/phone/results.
#   App/phone.sh            the heaviest scenes, then ten minutes of play
#   App/phone.sh measure    only the scenes, about two minutes
#   App/phone.sh soak 10    only the play, for so many minutes
# The app on the phone is replaced by one that can measure. It plays the same, and saved games stay.
set -e -u -o pipefail
self=${0:A}
cd ${self:h}
app=com.reaperhulk.kinmyaku what=${1:-all} minutes=${2:-10} out=${self:h:h}/.build/phone
[[ $what == (all|measure|soak) && $minutes == <1-> ]] || { sed -n '2,6s/^# *//p' $self; exit 2 }
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
mkdir -p $out/results

xcrun devicectl list devices --json-output $out/devices.json > /dev/null
phone=$(python3 - $out/devices.json <<'P'
import json, sys
def fits(d):
    c, h = d["connectionProperties"], d["hardwareProperties"]
    return h.get("reality") == "physical" and h.get("platform") == "iOS" and c.get("pairingState") == "paired"
phones = [d for d in json.load(open(sys.argv[1]))["result"]["devices"] if fits(d)]
# One on the cable first, then one that is connected over the air.
rank = lambda d: (d["connectionProperties"].get("transportType") != "wired", d["connectionProperties"].get("tunnelState") != "connected")
print(min(phones, key=rank)["hardwareProperties"]["udid"] if phones else "")
P
)
rm $out/devices.json
[[ -n $phone ]] || { echo "No iPhone found. Plug it in, unlock it, and tap Trust if it asks."; exit 1 }

echo "Building"
xcodebuild -project Kinmyaku.xcodeproj -scheme Kinmyaku -configuration Release -destination "id=$phone" -derivedDataPath $out/build \
  -allowProvisioningUpdates SWIFT_ACTIVE_COMPILATION_CONDITIONS=MEASURE build > $out/build.log 2>&1 \
  || { grep -E "error:" $out/build.log | sort -u | head; echo "The build failed. All of it is in $out/build.log"; exit 1 }
echo "Installing"
xcrun devicectl device install app --device $phone $out/build/Build/Products/Release-iphoneos/Kinmyaku.app > $out/install.log 2>&1 \
  || { tail -5 $out/install.log; echo "Could not install. Is the phone unlocked and on the cable?"; exit 1 }

run() {
  local file=$out/results/$(date +%Y-%m-%d-%H%M)-$1.txt; shift
  xcrun devicectl device process launch --console --terminate-existing --device $phone $app "$@" 2>&1 | grep -vE "^(objc|[0-9:]+ +(Acquired|Enabling))" | tee $file || true
  grep -q finished $file || { echo "It did not get to the end. The phone has to stay unlocked with the game in front."; exit 1 }
  echo "Kept in $file"
}
echo "Leave the phone unlocked, with the game in front. For real numbers, turn off Low Power Mode and take it out of its case."
[[ $what == soak ]] || run measure -measure 1
[[ $what == measure ]] || run soak -soak $minutes
