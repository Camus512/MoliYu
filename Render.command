#!/bin/zsh
set -eu
cd "$(dirname "$0")"
dest="${1:-$PWD/preview}"
mkdir -p "$dest"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
swiftc -swift-version 5 -O Source/{Language,Design,Wardrobe,Glow,Rig,Zones}.swift Media/main.swift -o "$stage/Studio"
for file in Artwork/*.png;do ln -s "$PWD/$file" "$stage/${file:t}";done
"$stage/Studio" "$dest" "${@:2}"
