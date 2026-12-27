#!/bin/bash
# Builds the app and opens it in the booted simulator: run.sh phone|training
# What follows is passed to the app, such as: run.sh phone -tab training
# SIMULATOR is the name or id of one simulator, when more than one is booted.
set -euo pipefail
cd "$(dirname "$0")"
kind=${1:?phone or training}
shift
case $kind in
phone) name=Progress sdk=iphonesimulator device=iPhone ;;
training) name=Training sdk=watchsimulator device='Apple Watch' ;;
*)
  echo "phone or training, not $kind" >&2
  exit 1
  ;;
esac
device=${SIMULATOR:-$device}
udid=$(xcrun simctl list devices booted | grep -F "$device" | grep -oE '[0-9A-F-]{36}' | head -1) || true
[ -n "$udid" ] || { echo "No booted $device simulator" >&2; exit 1; }
./fits.sh
xcodebuild -project Progress.xcodeproj -scheme $name -configuration Debug -destination "id=$udid" -derivedDataPath build/xcode -quiet build
app=build/xcode/Build/Products/Debug-$sdk/$name.app
xcrun simctl install "$udid" "$app"
xcrun simctl launch --terminate-running-process "$udid" "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" "$@"
open -a DeviceHub
