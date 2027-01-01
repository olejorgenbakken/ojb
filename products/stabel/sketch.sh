#!/bin/bash
# Only on the branch of the sketch of issue 650. Takes the pictures of the sheet for a muscle in a
# simulator it makes itself. All the training in them is made up.
set -euo pipefail
cd "$(dirname "$0")"
if [ "${1:-}" = pick ]; then
  # The newest system here that an ordinary iPhone can have. Some systems are for one model only.
  read -r runtime type name < <(xcrun simctl list runtimes -j | python3 -c '
import json, re, sys
found = []
for r in json.load(sys.stdin)["runtimes"]:
    phones = {d["name"]: d["identifier"] for d in r.get("supportedDeviceTypes", [])}
    print(r["name"], r["identifier"], r["isAvailable"], ", ".join(phones), file=sys.stderr)
    if not r["isAvailable"] or "iOS" not in r["identifier"]:
        continue
    for name, kind in phones.items():
        if match := re.fullmatch(r"iPhone (\d+)( Pro)?", name):
            version = [int(x) for x in r["version"].split(".")]
            found.append((version, int(match[1]), not match[2], r["identifier"], kind, name))
print(*max(found)[3:])')
  echo "$name, $runtime"
  mkdir -p build
  xcrun simctl create Sketch "$type" "$runtime" >build/phone
  exit
fi
app=build/xcode/Build/Products/Debug-iphonesimulator/Stabel.app
id=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
out=$PWD/build/sketch
mkdir -p "$out"

phone=$(cat build/phone)
xcrun simctl bootstatus "$phone" -b >/dev/null
xcrun simctl status_bar "$phone" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --wifiBars 3 --cellularBars 4
xcrun simctl install "$phone" "$app"

shot() {
  local name=$1
  shift
  # One that fails does not stop the rest.
  xcrun simctl launch --terminate-running-process "$phone" "$id" -quiet YES -tab training "$@" >/dev/null ||
    echo "$name did not start"
  sleep "${WAIT:-10}"
  xcrun simctl io "$phone" screenshot "$out/$name.png" || echo "$name has no picture"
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
rm -f "$out/warm.png"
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
