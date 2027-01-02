#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=build/Stabel.app
mkdir -p "$app" build/sketch
cp body/{body.bin,bones.txt,muscles.bin,muscles.txt,swell.bin} stills/move-{squat,bench-press,barbell-row}.png "$app/"
xcrun --sdk appletvsimulator swiftc -target arm64-apple-tvos27.0-simulator \
  -sdk "$(xcrun --sdk appletvsimulator --show-sdk-path)" \
  -enable-bare-slash-regex -swift-version 5 -default-isolation MainActor -parse-as-library \
  core/Sources/Training/*.swift brand/swift/Stabel.swift \
  shared/{Body,Finish,Kits,Machine,MachineMoves,Moves,Patterns*,Fine,Focus,Marks,Platform,Snore,Space,Theatre}.swift \
  Television.swift -o "$app/Stabel"
plutil -create xml1 "$app/Info.plist"
plutil -insert CFBundleIdentifier -string ojb.stabel.sketch "$app/Info.plist"
plutil -insert CFBundleName -string Stabel "$app/Info.plist"
plutil -insert CFBundleExecutable -string Stabel "$app/Info.plist"
plutil -insert CFBundlePackageType -string APPL "$app/Info.plist"
plutil -insert CFBundleVersion -string 1 "$app/Info.plist"
plutil -insert UIDeviceFamily -json '[3]' "$app/Info.plist"
plutil -insert UILaunchScreen -json '{}' "$app/Info.plist"
plutil -insert UIApplicationSceneManifest -json '{"UIApplicationSupportsMultipleScenes":false}' "$app/Info.plist"
codesign --force --sign - "$app"
if ! xcrun simctl list runtimes available | grep -q tvOS; then
  xcodebuild -downloadPlatform tvOS
fi
tv=$(xcrun simctl list devices available -j | python3 -c '
import sys,json
print(max((k,d["udid"]) for k,ds in json.load(sys.stdin)["devices"].items() if "tvOS-" in k for d in ds if "Apple TV" in d["name"])[1])')
xcrun simctl bootstatus "$tv" -b
xcrun simctl install "$tv" "$app"
for variant in 722A 722B; do
  xcrun simctl launch --terminate-running-process "$tv" ojb.stabel.sketch -example YES -drawing "$variant"
  sleep 25
  xcrun simctl io "$tv" screenshot "build/sketch/$variant.png"
done
