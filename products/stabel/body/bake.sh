#!/bin/bash
# Builds the body from its sources, then takes the still pictures of it.
set -euo pipefail
cd "$(dirname "$0")"
node bake.mjs
bash fit.sh
app=build/Viewer.app/Contents
mkdir -p "$app/MacOS" "$app/Resources" ../stills
cp body.bin bones.txt muscles.bin muscles.txt swell.bin "$app/Resources/"
swiftc -enable-bare-slash-regex -swift-version 5 -default-isolation MainActor -parse-as-library ../core/Sources/Training/*.swift ../brand/Stabel.swift ../shared/{Body,Clothes,Finish,Kits,Machine,MachineMoves,Moves,Patterns*,Fine,Focus,Marks,Platform,Snore,Space,Theatre}.swift grain.swift things.swift view.swift -o "$app/MacOS/Viewer"
"$app/MacOS/Viewer"
bash pictures.sh all
