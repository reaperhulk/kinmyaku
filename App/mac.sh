#!/bin/zsh
# Builds the game for this Mac and opens it, to try out how it plays.
#   App/mac.sh              the game, with saved games of its own in ~/Library/Application Support/Kinmyaku
#   App/mac.sh -seed 7      a fresh mountain that is never saved, or any other argument that App/README.md names
set -e -u -o pipefail
cd ${0:A:h}
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
kind=play flags=()
[[ $# == 0 ]] || { kind=try; flags=("SWIFT_ACTIVE_COMPILATION_CONDITIONS=SLOTS MEASURE") }
out=${PWD:h}/.build/mac/$kind log=${PWD:h}/.build/mac/build-$kind.log
mkdir -p ${log:h}

echo "Building"
xcodebuild -project Kinmyaku.xcodeproj -scheme Kinmyaku -configuration Release -destination "platform=macOS,arch=arm64,variant=Mac Catalyst" \
  -derivedDataPath $out $flags build > $log 2>&1 \
  || { grep -E "error:" $log | sort -u | head -20; echo "The build failed. All of it is in $log"; exit 1 }
app=$out/Build/Products/Release-maccatalyst/Kinmyaku.app
echo "Opening $app"
if [[ $# == 0 ]]; then open $app; else open -n $app --args "$@"; fi
