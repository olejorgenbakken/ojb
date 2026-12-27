#!/bin/bash
# Builds the sketch and opens it in the booted simulator: run.sh phone|training|food|watch
# The last one is both apps for Apple Watch.
# What follows is passed to the app, such as: run.sh phone -tab training
set -euo pipefail
cd "$(dirname "$0")"
kind=${1:?phone, training, food or watch}
shift
if [ "$kind" = watch ]; then
  ./run.sh food
  exec ./run.sh training "$@"
fi
swift=(shared/*.swift core/Sources/Training/*.swift) files=()
body=(body/{body.bin,bones.txt,muscles.bin,muscles.txt,swell.bin} stills/*.png)
case $kind in
phone)
  name=Progress swift+=(phone/*.swift) files+=("${body[@]}" library/exercises.json)
  sdk=iphonesimulator target=arm64-apple-ios27.0-simulator device=iPhone
  extra='<key>NSLocationWhenInUseUsageDescription</key><string>Chooses the place that is near. It stays on the device.</string><key>UILaunchScreen</key><dict/><key>UIDeviceFamily</key><array><integer>1</integer></array>'
  ;;
training | food)
  name=Training swift+=(watch/training/*.swift) files+=("${body[@]}" library/exercises.json)
  files+=(reps/{network,set}.bin)
  [ "$kind" = training ] || name=Food swift=(shared/{Icons,Look,Shown}.swift watch/food/*.swift) files=(stills/muscle-*.png)
  sdk=watchsimulator target=arm64-apple-watchos27.0-simulator device='Apple Watch'
  extra='<key>WKApplication</key><true/><key>WKWatchOnly</key><true/><key>UIDeviceFamily</key><array><integer>4</integer></array>'
  [ "$kind" = food ] || extra+='<key>NSMotionUsageDescription</key><string>Counts repetitions from how the wrist moves. It stays on the watch.</string><key>NSHealthUpdateUsageDescription</key><string>Keeps counting with the wrist down. Nothing is saved in Health.</string><key>NSHealthShareUsageDescription</key><string>Nothing is read from Health.</string><key>WKBackgroundModes</key><array><string>workout-processing</string></array>'
  ;;
*)
  echo "phone, training, food or watch, not $kind" >&2
  exit 1
  ;;
esac
# Nothing is built with a body that goes through its equipment. Only checked again after a change.
if [ "$kind" != food ] && [ -n "$(find shared/{Body,Machine,MachineMoves,Moves}.swift body/{fit.swift,body.bin} -newer build/fits 2>/dev/null || echo new)" ]; then
  bash body/fit.sh
  mkdir -p build && touch build/fits
fi
id=party.lmfaole.progress.sketch.$kind
app=build/$kind/$name.app
rm -rf "$app"
mkdir -p "$app"
allow=()
if [ "$kind" = training ]; then
  # A simulator reads what the app is allowed from the program and not from the signature.
  echo "<?xml version='1.0'?><plist version='1.0'><dict><key>application-identifier</key><string>$id</string><key>com.apple.developer.healthkit</key><true/></dict></plist>" >"build/$kind/allow.plist"
  for part in -sectcreate __TEXT __entitlements "build/$kind/allow.plist"; do allow+=(-Xlinker "$part"); done
fi
xcrun -sdk $sdk swiftc -swift-version 6 -default-isolation MainActor -target $target -O -D DEBUG -parse-as-library "${swift[@]}" ${allow[@]+"${allow[@]}"} -o "$app/$name"
cp "${files[@]}" "$app/"
icon=
if [ -f "watch/icons/$kind.png" ]; then
  set=build/$kind/Icons.xcassets/AppIcon.appiconset
  mkdir -p "$set"
  cp "watch/icons/$kind.png" "$set/icon.png"
  echo '{"images":[{"filename":"icon.png","idiom":"universal","platform":"watchos","size":"1024x1024"}],"info":{"author":"xcode","version":1}}' >"$set/Contents.json"
  xcrun actool "build/$kind/Icons.xcassets" --compile "$app" --platform watchsimulator --minimum-deployment-target 27.0 --app-icon AppIcon --output-partial-info-plist "build/$kind/icon.plist" >/dev/null
  icon='<key>CFBundleIcons</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconName</key><string>AppIcon</string></dict></dict><key>CFBundleIconName</key><string>AppIcon</string>'
fi
cat >"$app/Info.plist" <<PLIST
<?xml version="1.0"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>$id</string><key>CFBundleExecutable</key><string>$name</string><key>CFBundleName</key><string>$name</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>1</string><key>CFBundleVersion</key><string>1</string><key>MinimumOSVersion</key><string>27.0</string>$icon$extra</dict></plist>
PLIST
codesign -s - --force "$app" 2>/dev/null
udid=$(xcrun simctl list devices booted | grep "${SIMULATOR:-$device}" | grep -oE '[0-9A-F-]{36}' | head -1)
[ -n "$udid" ] || { echo "No booted ${SIMULATOR:-$device} simulator" >&2; exit 1; }
xcrun simctl install "$udid" "$app"
xcrun simctl launch --terminate-running-process "$udid" "$id" "$@"
open -a DeviceHub
