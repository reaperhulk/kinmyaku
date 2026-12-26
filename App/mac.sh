#!/bin/zsh
# Builds the game for this Mac and opens it, to try out how it plays.
#   App/mac.sh              the game, with saved games of its own in ~/Library/Application Support/Kinmyaku
#   App/mac.sh -seed 7      a fresh mountain that is never saved, or any other argument that App/README.md names
set -e -u -o pipefail
cd ${0:A:h}
# The Xcode that DEVELOPER_DIR names, or the selected one, or else one in Applications.
if [[ -z ${DEVELOPER_DIR:-} ]]; then
  for found in "$(xcode-select -p 2>/dev/null || true)" /Applications/Xcode*.app/Contents/Developer(N); do
    [[ -x $found/usr/bin/xcodebuild ]] && { export DEVELOPER_DIR=$found; break }
  done
fi
[[ -x ${DEVELOPER_DIR:-}/usr/bin/xcodebuild ]] || {
  echo "There is no Xcode at ${DEVELOPER_DIR:-the selected place or in /Applications}, and building the game needs it."
  echo "If it is somewhere else, choose it with: sudo xcode-select -s /path/to/Xcode.app"
  exit 1
}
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
