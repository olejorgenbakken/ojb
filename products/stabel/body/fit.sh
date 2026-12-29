#!/bin/bash
# Checks that nobody goes through the equipment: fit.sh [names]
# fit.sh -library checks every movement the library asks for.
# fit.sh -changes checks that no arm or leg goes through the body between two exercises.
set -e
cd "$(dirname "$0")/.."
# On Linux the same files are built with Swift from Docker, with body/linux/ in place of Apple's
# frameworks. What comes out needs no Docker to run.
if [ "$(uname)" = Linux ]; then
  app=body/build/Fit
  mkdir -p $app/MacOS
  cp -f body/{body.bin,bones.txt,muscles.bin,muscles.txt,swell.bin} $app/MacOS/
  cores=$(nproc)
  swiftc() { bash body/linux/swiftc.sh "$@"; }
else
  app=body/build/Fit.app/Contents
  mkdir -p $app/MacOS $app/Resources
  cp -f body/{body.bin,bones.txt,muscles.bin,muscles.txt,swell.bin} $app/Resources/
  cores=$(sysctl -n hw.ncpu)
fi
if [ "$1" = -changes ]; then
  # Every pair, with this Theatre.swift: changes <file>
  changes() {
    swiftc -O -wmo -swift-version 5 -default-isolation MainActor -parse-as-library -D CHANGES brand/Stabel.swift shared/{Body,Clothes,Finish,Kits,Machine,MachineMoves,Moves,Patterns*,Fine,Focus,Marks,Platform,Snore,Space}.swift phone/Resting.swift "$1" body/fit.swift -o $app/MacOS/Changes &&
      seq 0 $((cores - 1)) | xargs -I @ -P "$cores" $app/MacOS/Changes @ "$cores"
  }
  found=$(changes shared/Theatre.swift)
  # The same without the arms opening. It has to find faults, or the check sees nothing.
  sed 's/let swing = .*/let swing: Float = 0/' shared/Theatre.swift >body/build/Theatre.swift
  control=$(changes body/build/Theatre.swift)
  grep '^FAIL' <<<"$found" || true
  faults=$(grep -c '^FAIL' <<<"$found" || true)
  seen=$(grep -c '^FAIL' <<<"$control" || true)
  echo "$faults of $(wc -l <<<"$found" | tr -d ' ') changes go through the body, and $seen without the arms opening"
  [ "$seen" -gt 0 ] || echo "FAIL the check finds nothing when it should"
  [ "$faults" = 0 ] && [ "$seen" -gt 0 ]
  exit
fi
swiftc -O -swift-version 5 -default-isolation MainActor -parse-as-library shared/{Body,Fine,Finish,Kits,Machine,MachineMoves,Moves,Patterns*}.swift phone/Resting.swift body/fit.swift -o $app/MacOS/Fit
if [ "$1" = -library ]; then
  # Every movement the rules find for the library, many at a time. The ones without a fault are
  # written down, and only those reach an exercise: see library/build.mjs.
  found=$(mktemp)
  { node library/moves.mjs; echo; } | tr '\n' '\0' |
    xargs -0 -n 4 -P "$cores" $app/MacOS/Fit >"$found" || true
  grep -v 'of the height' "$found" | grep -v '^ok' || true
  sed -n 's/^ok  *//p' "$found" | node library/moves.mjs -checked
  rm "$found"
else
  $app/MacOS/Fit "$@"
fi
