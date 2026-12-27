#!/bin/bash
# Checks that nobody goes through the equipment: fit.sh [names]
set -e
cd "$(dirname "$0")/.."
app=body/build/Fit.app/Contents
mkdir -p $app/MacOS $app/Resources
cp -f body/{body.bin,bones.txt,muscles.bin,muscles.txt,swell.bin} $app/Resources/
swiftc -O -swift-version 5 -parse-as-library shared/{Body,Kits,Machine,MachineMoves,Moves,Patterns*}.swift body/fit.swift -o $app/MacOS/Fit
$app/MacOS/Fit "$@"
