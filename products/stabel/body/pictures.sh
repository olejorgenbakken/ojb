#!/bin/bash
# Takes a small picture of every movement the library uses and stills/ does not have:
# pictures.sh [all]. Without all, it takes only the missing ones. With it, the equipment alone too.
set -euo pipefail
cd "$(dirname "$0")"
app=build/Viewer.app/Contents
mkdir -p "$app/MacOS" "$app/Resources" ../moves ../phone/kit
cp -f body.bin bones.txt muscles.bin muscles.txt swell.bin "$app/Resources/"
swiftc -O -enable-bare-slash-regex -swift-version 5 -default-isolation MainActor -parse-as-library ../core/Sources/Training/*.swift ../brand/Stabel.swift ../shared/{Body,Clothes,Finish,Kits,Machine,MachineMoves,Moves,Patterns*,Fine,Focus,Marks,Platform,Snore,Space,Theatre}.swift grain.swift things.swift view.swift -o "$app/MacOS/Viewer"
if [ "${1:-}" = all ]; then
  rm -f ../moves/*.heic
  "$app/MacOS/Viewer" -kit
fi
node ../library/pictures.mjs | tr '\n' '\0' |
  xargs -0 -r -n 60 -P 8 "$app/MacOS/Viewer"
