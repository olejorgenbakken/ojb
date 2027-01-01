#!/bin/bash
# Only on the branch of the sketch of issue 650. Takes the pictures of the sheet for a muscle in a
# simulator it makes itself. All the training in them is made up.
set -euo pipefail
cd "$(dirname "$0")"
app=build/xcode/Build/Products/Debug-iphonesimulator/Stabel.app
id=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
out=$PWD/build/sketch
mkdir -p "$out"

runtime=$(xcrun simctl list runtimes -j |
  python3 -c 'import json,sys
all=[r for r in json.load(sys.stdin)["runtimes"] if r["isAvailable"] and r["platform"]=="iOS"]
print(max(all,key=lambda r:[int(x) for x in r["version"].split(".")])["identifier"])')
phone=
for name in "iPhone 18" "iPhone 17" "iPhone 16"; do
  if phone=$(xcrun simctl create Sketch "$name" "$runtime" 2>/dev/null); then break; fi
done
[ -n "$phone" ] || { xcrun simctl list devicetypes; exit 1; }
echo "$name, $runtime"
xcrun simctl bootstatus "$phone" -b
xcrun simctl status_bar "$phone" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --wifiBars 3 --cellularBars 4
xcrun simctl install "$phone" "$app"

shot() {
  local name=$1
  shift
  xcrun simctl launch --terminate-running-process "$phone" "$id" -quiet YES -tab training "$@" >/dev/null
  sleep "${WAIT:-12}"
  xcrun simctl io "$phone" screenshot "$out/$name.png" 2>/dev/null
  echo "$name"
}
# An example would fill the empty log. Nothing is saved with that one either.
of() {
  case $1 in
    ready) echo "-example YES -state ready" ;;
    resting) echo "-example YES -state resting -nearer 34" ;;
    hurting) echo "-example YES -state pain -hurt YES" ;;
    finished) echo "-example YES -state done" ;;
    empty) echo "-new YES -muscle Chest" ;;
  esac
}
largest="-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL"

# The first start is slow.
WAIT=30 shot warm $(of ready) -sketch new
rm "$out/warm.png"
for mode in light dark; do
  xcrun simctl ui "$phone" appearance $mode
  for state in ready resting hurting empty; do
    for sketch in old new; do shot "$sketch-$state-$mode" $(of $state) -sketch $sketch; done
  done
  shot "old-ready-$mode-large" $(of ready) -sketch old -large YES
  for state in ready resting hurting empty; do
    shot "new-$state-$mode-large" $(of $state) -sketch new -large YES
  done
done
xcrun simctl ui "$phone" appearance light
for state in ready resting hurting empty; do
  shot "new-$state-largest" $(of $state) -sketch new $largest
  shot "new-$state-largest-end" $(of $state) -sketch new $largest -end YES
done
shot new-done-light $(of finished) -sketch new
shot old-ready-largest $(of ready) -sketch old $largest
xcrun simctl ui "$phone" appearance dark
shot new-resting-largest-dark $(of resting) -sketch new $largest
