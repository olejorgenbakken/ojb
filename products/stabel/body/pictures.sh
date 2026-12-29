#!/bin/bash
# Takes a small picture of every movement the library uses and stills/ does not have:
# pictures.sh [all]. Without all, it takes only the missing ones.
set -euo pipefail
cd "$(dirname "$0")"
app=build/Viewer.app/Contents
mkdir -p "$app/MacOS" "$app/Resources" ../moves
cp -f body.bin bones.txt muscles.bin muscles.txt swell.bin "$app/Resources/"
swiftc -O -swift-version 5 -default-isolation MainActor -parse-as-library ../core/Sources/Training/*.swift ../brand/Stabel.swift ../shared/{Body,Clothes,Kits,Machine,MachineMoves,Moves,Patterns*,Ring,Snore,Space,Theatre}.swift view.swift -o "$app/MacOS/Viewer"
if [ "${1:-}" = all ]; then rm -f ../moves/*.heic; fi
node ../library/pictures.mjs | tr '\n' '\0' |
  xargs -0 -r -n 60 -P 8 "$app/MacOS/Viewer"
