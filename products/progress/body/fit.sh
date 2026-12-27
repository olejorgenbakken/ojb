#!/bin/bash
# Checks that nobody goes through the equipment: fit.sh [names]
set -e
cd "$(dirname "$0")/.."
app=body/build/Fit.app/Contents
mkdir -p $app/MacOS $app/Resources
cp -f body/{body.bin,bones.txt,muscles.bin,muscles.txt,swell.bin} $app/Resources/
swiftc -O -swift-version 5 -default-isolation MainActor -parse-as-library shared/{Body,Kits,Machine,MachineMoves,Moves,Patterns*}.swift body/fit.swift -o $app/MacOS/Fit
if [ "$1" = -library ]; then
  # Every movement the rules find for the library, many at a time. The ones without a fault are
  # written down, and only those reach an exercise: see library/build.mjs.
  found=$(mktemp)
  { node library/moves.mjs; echo; } | tr '\n' '\0' |
    xargs -0 -n 4 -P "$(sysctl -n hw.ncpu)" $app/MacOS/Fit >"$found" || true
  grep -v 'of the height' "$found" | grep -v '^ok' || true
  sed -n 's/^ok  *//p' "$found" | node library/moves.mjs -checked
  rm "$found"
else
  $app/MacOS/Fit "$@"
fi
