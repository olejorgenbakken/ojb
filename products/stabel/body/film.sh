#!/bin/bash
# Films movements one after the other, in the same room as the apps show them, without a
# simulator: film.sh "Squat" "Bench press"
# build/film.mp4 is the film. build/film.png has a row for each movement, from the moment it is
# asked for and every 0.2 seconds after.
# film.sh -wear "tee shorts" "Waving" films it dressed.
set -euo pipefail
cd "$(dirname "$0")"
app=build/Film.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp -f body.bin bones.txt muscles.bin muscles.txt swell.bin "$app/Resources/"
swiftc -O -enable-bare-slash-regex -swift-version 5 -default-isolation MainActor -parse-as-library ../core/Sources/Training/*.swift ../brand/Stabel.swift ../shared/{Body,Clothes,Finish,Kits,Machine,MachineMoves,Moves,Patterns*,Fine,Focus,Marks,Platform,Snore,Space,Theatre}.swift film.swift -o "$app/MacOS/Film"
"$app/MacOS/Film" "$@"
