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
  WAIT=24 shot 631today -tab training -session YES -sets 2
  shot 631list -tab training -session YES -sets 2
  shot 631list-rest -tab training -session YES -sets 2 -rest YES
  shot 631A -tab training -exercise barbell-bench-press
  shot 631B -tab training -exercise barbell-bench-press
  for version in today A B; do
    shot "500$version" -tab plan -at gym
    shot "312$version" -tab plan
    shot "644$version" -tab training -session YES -sets 0 -reason Warm-up
    shot "648$version" -tab training -session YES -sets 0 -at gym
    if [ "$version" != today ]; then
      shot "644$version-first" -tab training -session YES -sets 1 -reason "First time"
      shot "644$version-more" -tab training -session YES -sets 2 -reason "+2.5 kg"
    fi
  done
done
