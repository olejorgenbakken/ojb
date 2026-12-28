#!/bin/bash
# shots.sh phone|watch <sheet.png> [launch options]
# Installs the Debug build and puts one screen on one sheet. Phone: light, dark, largest text.
# Watch: normal and largest text. Takes the turn on the shared simulators and gives it back.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
products=$(git rev-parse --show-toplevel)/products/progress/build/xcode/Build/Products
[ $# -ge 2 ] || { sed -n 2,4p "$0"; exit 2; }
kind=$1 sheet=$2; shift 2
case $kind in
  phone) device="Shared iPhone" app=$products/Debug-iphonesimulator/Progress.app wait=8 text=XXXL ;;
  watch) device="Shared Watch" app=$products/Debug-watchsimulator/Training.app wait=12 text=XL ;; # the largest watchOS offers
  *) echo "First word is phone or watch, not $kind" >&2; exit 2 ;;
esac
[ -d "$app" ] || { echo "Not built: $app" >&2; exit 1; }
id=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
largest="-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibility$text"

# The example log would fill the empty one, and the first launch would never show.
example="-example YES"
case " $* " in *" -new YES "*) example= ;; esac

turn=/tmp/shared-simulators
mkdir $turn 2>/dev/null || { echo "Taken by $(cat $turn/who 2>/dev/null)" >&2; exit 1; }
git branch --show-current > $turn/who
before=
restore() {
  [ -z "$before" ] || xcrun simctl ui "$device" appearance "$before" || true
  rm -f /tmp/shared-simulators/{who,1.png,2.png,3.png}
  rmdir /tmp/shared-simulators
}
trap restore EXIT

rm -f "$sheet"
xcrun simctl install "$device" "$app"
shot() {
  local name=$1; shift
  xcrun simctl launch --terminate-running-process "$device" "$id" $example -quiet YES "$@" >/dev/null
  sleep "${WAIT:-$wait}"
  xcrun simctl io "$device" screenshot $turn/$name.png 2>/dev/null
}
if [ "$kind" = phone ]; then
  before=$(xcrun simctl ui "$device" appearance)
  xcrun simctl ui "$device" appearance light
  shot 1 "$@"
  shot 3 "$@" $largest
  xcrun simctl ui "$device" appearance dark
  shot 2 "$@"
else
  shot 1 "$@"
  shot 2 "$@" $largest
fi
xcrun swift "$here/sheet.swift" "$sheet" $turn/*.png
echo "$sheet"
