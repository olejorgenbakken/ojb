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
xcrun simctl bootstatus "$phone" -b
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
  WAIT=20 shot 524today -tab plan
  for version in today A B; do
    shot "593$version" -tab food -show salmon
    if [ "$version" = B ]; then
      shot 508B -tab plan
    else
      shot "508$version" -tab training -end 0.23
    fi
  done
  shot 508settings -tab plan
done
if [ "${1:-}" = phone ]; then exit; fi
xcrun simctl shutdown "$phone"
phone=$(xcrun simctl list devices available -j | python3 -c '
import sys,json
print(max((k,d["udid"]) for k,ds in json.load(sys.stdin)["devices"].items() if "iOS-" in k for d in ds if "iPad Pro" in d["name"] and "13-inch" in d["name"])[1])')
xcrun simctl bootstatus "$phone" -b
xcrun simctl install "$phone" "$app"
for mode in light dark; do
  xcrun simctl ui "$phone" appearance "$mode"
  WAIT=22 shot 671A -tab plan
  WAIT=22 shot 671B -tab training
done
