#!/usr/bin/env bash
# Puts true screens from an iPhone in the frame, with the words, for the App Store. The screens are in
# products/klippe/build/store/screens, 1320 x 2868, and are named as below. Needs Playwright with Chromium.
set -euo pipefail
cd "$(dirname "$0")"
screens=$PWD/../../../build/store/screens
out=$PWD/../../../build/store/pictures

words=(
  "1-leap|Leap for the next rock"
  "2-fall|Fall, and lose a part"
  "3-workshop|Build it again, better"
  "4-choice|Read the signs, pick a way"
  "5-night|The road at your own hour"
)

for one in "${words[@]}"; do
  screen=$screens/${one%%|*}.png
  [ -f "$screen" ] || { echo "Missing: $screen" >&2; exit 1; }
  size=$(file -b "$screen" | grep -oE '[0-9]+ x [0-9]+' | head -1)
  [ "$size" = "1320 x 2868" ] || { echo "$screen is $size, and Apple needs 1320 x 2868" >&2; exit 1; }
done

mkdir -p "$out"
for one in "${words[@]}"; do
  name=${one%%|*}
  text=${one#*|}
  npx playwright screenshot --viewport-size=1320,2868 --wait-for-timeout=500 \
    "file://$PWD/frame.html?words=${text// /%20}&screen=file://$screens/$name.png" "$out/$name.png"
done
