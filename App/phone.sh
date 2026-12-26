#!/bin/zsh
# Puts the game on the iPhone that is plugged in, and measures it. Results are kept in .build/phone/results.
#   App/phone.sh            the heaviest scenes, the story and fourteen minutes in all of play, and then leaves the game ready to play
#   App/phone.sh measure    only the heaviest scenes, about two minutes
#   App/phone.sh soak 5     only the story and the play, for so many minutes
# EXTRA="-scenes 0" App/phone.sh soak 5 leaves out the story, EXTRA="-bare 1" the display over the world, and EXTRA="-tools 0"
#   begins with the first tools
#   App/phone.sh lab        what each layer costs with the graphics chip at full speed, about four minutes. The game then stays
#                           open and awake, so that the next version can be measured without unlocking the phone again
#   App/phone.sh play       only puts the game on the phone and opens it
# Everything is built and copied first. Then the phone has to be unlocked once, and the game keeps it awake.
# Saved games stay, and a copy of them is kept in .build/phone/saves.
set -e -u -o pipefail
self=${0:A}
cd ${self:h}
app=com.reaperhulk.kinmyaku what=${1:-all} minutes=${2:-14} out=${self:h:h}/.build/phone
[[ $what == (all|measure|soak|lab|play) && $minutes == <1-> ]] || { sed -n '2,12s/^# *//p' $self; exit 2 }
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

# build <play|measure>: each has a folder of its own, so that changing between them does not build everything again.
build() {
  echo "Building the version to $1"
  local flags=(); [[ $1 == play ]] || flags=(SWIFT_ACTIVE_COMPILATION_CONDITIONS=MEASURE)
  xcodebuild -project Kinmyaku.xcodeproj -scheme Kinmyaku -configuration Release -destination "id=$phone" -derivedDataPath $out/$1 \
    -allowProvisioningUpdates $flags build > $out/build-$1.log 2>&1 \
    || { grep -E "error:" $out/build-$1.log | sort -u | head; echo "The build failed. All of it is in $out/build-$1.log"; exit 1 }
}
install() {
  echo "Installing the version to $1"
  xcrun devicectl device install app --device $phone $out/$1/Build/Products/Release-iphoneos/Kinmyaku.app > $out/install.log 2>&1 \
    || { tail -5 $out/install.log; echo "Could not install. Is the phone on the cable, and was it unlocked since it started?"; exit 1 }
}
keepSaves() {
  local folder=$out/saves/$(date +%Y-%m-%d-%H%M%S) name
  mkdir -p $folder
  for name in kinmyaku.save kinmyaku.previous.save kinmyaku.unreadable.save; do
    xcrun devicectl device copy from --device $phone --domain-type appDataContainer --domain-identifier $app \
      --source "Library/Application Support/$name" --destination $folder/$name > /dev/null 2>&1 || true
  done
  rmdir $folder 2> /dev/null && echo "No saved game on the phone yet" || echo "Saved games copied to $folder"
}
isLocked() { ! xcrun devicectl device info lockState --device $phone 2>&1 | grep -q "passcodeRequired: false" }
unlocked() {
  isLocked || return 0
  echo "WAITING: unlock the phone. The game opens by itself."
  while isLocked; do sleep 2; done
}
# Shows what the game says itself. The file also has what the system logs about it, which begins with the date.
run() {
  local file=$out/results/$(date +%Y-%m-%d-%H%M)-$1.txt; shift
  unlocked
  echo "Running. Leave the game in front."
  xcrun devicectl device process launch --console --terminate-existing --device $phone \
    --environment-variables '{"OS_ACTIVITY_DT_MODE":"enable"}' -- $app "$@" 2>&1 \
    | tee $file | grep --line-buffered -vE "^([0-9]|objc)" || true
  # The game writes the same to a file on the phone. That one may go on after the cable or the console let go.
  if ! grep -q "$last" $file; then
    xcrun devicectl device copy from --device $phone --domain-type appDataContainer --domain-identifier $app \
      --source Library/Caches/results.txt --destination ${file%.txt}-phone.txt > /dev/null 2>&1 && echo "What the phone wrote down is in ${file%.txt}-phone.txt"
  fi
  grep -q "$last" $file || { echo "It did not get to the end. The phone has to stay unlocked with the game in front."; exit 1 }
  echo "Kept in $file"
}

# The console would end the game when it lets go, so this one is asked for its results.
lab() {
  local file=$out/results/$(date +%Y-%m-%d-%H%M%S)-lab.txt
  unlocked
  echo "Running. Leave the game in front."
  xcrun devicectl device process launch --terminate-existing --device $phone -- $app -lab 1 -stay 1 > /dev/null
  for _ in {1..120}; do
    sleep 5
    xcrun devicectl device copy from --device $phone --domain-type appDataContainer --domain-identifier $app \
      --source Library/Caches/results.txt --destination $file > /dev/null 2>&1 || continue
    if grep -q "lab finished" $file; then cat $file; echo "Kept in $file"; return; fi
  done
  echo "It did not get to the end. The phone has to stay unlocked with the game in front."; exit 1
}

echo "For real numbers, turn off Low Power Mode and take the phone out of its case."
[[ $what == play ]] || build measure
[[ $what == (all|play) ]] && build play
keepSaves
if [[ $what != play ]]; then
  install measure
  case $what in
    measure) last="measurement finished" run measure -measure 1 ;;
    soak) last="soak finished" run soak -soak $minutes ${=EXTRA:-} ;;
    lab) lab ;;
    all) last="soak finished" run all -measure 1 -soak $minutes ;;
  esac
fi
if [[ $what == (all|play) ]]; then
  install play
  unlocked
  xcrun devicectl device process launch --terminate-existing --device $phone $app > /dev/null
  echo "The game is open on the phone, ready to play."
fi
