#!/bin/bash
# Builds the sketch and opens it in the booted simulator: run.sh phone|watch
# What follows is passed to the app, such as: run.sh phone -tab training
set -euo pipefail
cd "$(dirname "$0")"
kind=${1:?phone or watch}
shift
case $kind in
phone)
  sdk=iphonesimulator target=arm64-apple-ios27.0-simulator device=iPhone
  extra='<key>UILaunchScreen</key><dict/><key>UIDeviceFamily</key><array><integer>1</integer></array>'
  ;;
watch)
  sdk=watchsimulator target=arm64-apple-watchos27.0-simulator device='Apple Watch'
  extra='<key>WKApplication</key><true/><key>WKWatchOnly</key><true/><key>UIDeviceFamily</key><array><integer>4</integer></array>'
  ;;
*)
  echo "phone or watch, not $kind" >&2
  exit 1
  ;;
esac
id=party.lmfaole.progress.sketch.$kind
app=build/$kind/Progress.app
rm -rf "$app"
mkdir -p "$app"
xcrun -sdk $sdk swiftc -swift-version 6 -default-isolation MainActor -target $target -O -parse-as-library shared/*.swift "$kind"/*.swift -o "$app/Progress"
cp ../../packages/tokens/apple/Sources/OJBTokens/InstrumentSans.ttf body/{body.bin,bones.txt,muscles.bin,muscles.txt} stills/*.png "$app/"
cat >"$app/Info.plist" <<PLIST
<?xml version="1.0"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>$id</string><key>CFBundleExecutable</key><string>Progress</string><key>CFBundleName</key><string>Progress</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>1</string><key>CFBundleVersion</key><string>1</string><key>MinimumOSVersion</key><string>27.0</string>$extra</dict></plist>
PLIST
codesign -s - --force "$app" 2>/dev/null
udid=$(xcrun simctl list devices booted | grep "$device" | grep -oE '[0-9A-F-]{36}' | head -1)
[ -n "$udid" ] || { echo "No booted $device simulator" >&2; exit 1; }
xcrun simctl install "$udid" "$app"
xcrun simctl launch --terminate-running-process "$udid" "$id" "$@"
open -a DeviceHub
