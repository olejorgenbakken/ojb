#!/bin/bash
# Builds the app and opens it in the booted simulator: run.sh phone|training|food|watch
# The last one is both apps for Apple Watch.
# What follows is passed to the app, such as: run.sh phone -tab training
# SIMULATOR is the name or id of one simulator, when more than one is booted.
set -euo pipefail
cd "$(dirname "$0")"
kind=${1:?phone, training, food or watch}
shift
if [ "$kind" = watch ]; then
  ./run.sh food
  exec ./run.sh training "$@"
fi
case $kind in
phone) name=Progress sdk=iphonesimulator device=iPhone ;;
training) name=Training sdk=watchsimulator device='Apple Watch' ;;
food) name=Food sdk=watchsimulator device='Apple Watch' ;;
*)
  echo "phone, training, food or watch, not $kind" >&2
  exit 1
  ;;
esac
device=${SIMULATOR:-$device}
udid=$(xcrun simctl list devices booted | grep -F "$device" | grep -oE '[0-9A-F-]{36}' | head -1) || true
[ -n "$udid" ] || { echo "No booted $device simulator" >&2; exit 1; }
[ "$kind" = food ] || ./fits.sh
xcodebuild -project Progress.xcodeproj -scheme $name -configuration Debug -destination "id=$udid" -derivedDataPath build/xcode -quiet build
app=build/xcode/Build/Products/Debug-$sdk/$name.app
xcrun simctl install "$udid" "$app"
xcrun simctl launch --terminate-running-process "$udid" "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" "$@"
open -a DeviceHub
