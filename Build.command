#!/bin/zsh
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
out="${1:-$PWD/dist}"
app="$out/MoliYu.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
mkdir -p "$app/Contents/Resources/Voices"
cp Voices/*.wav "$app/Contents/Resources/Voices/"
cp Dialogue/{台词,English}.json "$app/Contents/Resources/"
cp -R Resources/*.lproj "$app/Contents/Resources/"
cp Artwork/{Jasmine.png,Ritual.png,Body.png,Gestures.png,Activities.png,Season.png,Parts.png,Wish.png,Dragon.icns} Artwork/{Star,Rose,Pearl,Moth,Plum,Peach,Swan,Amber}{1,2,3}.png "$app/Contents/Resources/"
swiftc -O -whole-module-optimization -swift-version 5 Source/*.swift -o "$app/Contents/MacOS/Jasmine"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
echo "$app"
