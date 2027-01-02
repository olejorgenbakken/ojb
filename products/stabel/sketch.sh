#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=build/xcode/Build/Products/Debug-iphonesimulator/Stabel.app
id=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
out=$PWD/build/sketch
mkdir -p "$out"
phone=$(xcrun simctl list devices available -j | python3 -c '
import json,sys,re
print(max((tuple(map(int,k.split("iOS-")[1].split("-"))),int(m[1]),d["udid"]) for k,devices in json.load(sys.stdin)["devices"].items() if "iOS-" in k for d in devices if (m:=re.fullmatch(r"iPhone (\d+)( Pro)?",d["name"])))[2])')
xcrun simctl bootstatus "$phone" -b >/dev/null
xcrun simctl status_bar "$phone" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4
xcrun simctl install "$phone" "$app"
shot() {
  local name=$1
  shift
  xcrun simctl launch --terminate-running-process "$phone" "$id" -quiet YES -example YES -drawing "$name" "$@"
  sleep "${WAIT:-12}"
  xcrun simctl io "$phone" screenshot "$out/$name-$mode.png"
}
for mode in light dark; do
  xcrun simctl ui "$phone" appearance "$mode"
  for version in today A B; do
    WAIT=18 shot "651$version" -tab training -library all -sources YES
    shot "653$version" -tab plan
    shot "524$version" -tab plan
    shot "499$version" -tab food -add YES
    shot "592$version" -tab food -add YES
    if [ "$version" != today ]; then
      shot "524$version-day" -tab plan -chosen YES
    fi
  done
  shot 653start -tab plan
done
watch=$(xcrun simctl list devices available -j | python3 -c '
import sys,json
print(max((k,d["udid"]) for k,ds in json.load(sys.stdin)["devices"].items() if "watchOS-" in k for d in ds if "46mm" in d["name"])[1])')
watchapp=$app/Watch/StabelWatch.app
xcrun simctl bootstatus "$watch" -b >/dev/null
xcrun simctl install "$watch" "$watchapp"
for variant in today A B; do
  top=5
  if [ "$variant" = B ]; then top=6; fi
  xcrun simctl launch --terminate-running-process "$watch" "$(plutil -extract CFBundleIdentifier raw "$watchapp/Info.plist")" -example YES -quiet YES -drawing "617$variant" -top "$top"
  sleep 18
  xcrun simctl io "$watch" screenshot "$out/617$variant.png"
done
