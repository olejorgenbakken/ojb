#!/bin/bash
# Checks what App Store review stops, then signs and uploads. Uploading is asked about first.
# release.sh check stops after the checks. Safe to run again: the build number is the time.
set -euo pipefail
cd "$(dirname "$0")"
bad=0
say() {
  echo "- $*"
  bad=1
}
stop() {
  printf '%s\n' "$@" >&2
  exit 1
}
out=build/release
rm -rf "$out"
mkdir -p "$out"
./fits.sh

sdk=$(xcrun --sdk iphoneos --show-sdk-version)
[ "${sdk%%.*}" -ge 26 ] || say "The SDK is $sdk, and Apple takes 26 or later. Update Xcode."

echo "Building without signing"
xcodebuild -project Progress.xcodeproj -scheme Progress -configuration Release \
  -destination generic/platform=iOS -derivedDataPath build/xcode -quiet \
  CODE_SIGNING_ALLOWED=NO build >"$out/build.txt" 2>&1 || {
  grep -E 'error:' "$out/build.txt" | head -5 >&2 || true
  stop "The build failed. All of it is in products/progress/$out/build.txt"
}
app=build/xcode/Build/Products/Release-iphoneos/Progress.app
watch=$app/Watch/Training.app
[ -d "$watch" ] || say "The watch app is not in the iPhone app."
[ "$(find "$app/Watch" -maxdepth 1 -name '*.app' 2>/dev/null | wc -l)" -le 1 ] ||
  say "There is more than one watch app, and Apple takes one."

value() { plutil -extract "$2" raw "$1/Info.plist" 2>/dev/null || true; }
# What is asked for has to be used, and what is used has to be explained.
explained() {
  local app=$1 framework=$2 key=$3 name
  name=$(basename "$app" .app)
  if otool -L "$app/$name" | grep -q "/$framework.framework/"; then
    [ -n "$(value "$app" "$key")" ] || say "$name uses $framework without $key."
  else
    [ -z "$(value "$app" "$key")" ] || say "$name has $key, but does not use $framework yet."
  fi
}
for one in "$app" "$watch"; do
  [ -d "$one" ] || continue
  name=$(basename "$one" .app)
  explained "$one" HealthKit NSHealthShareUsageDescription
  explained "$one" HealthKit NSHealthUpdateUsageDescription
  explained "$one" CoreLocation NSLocationWhenInUseUsageDescription
  explained "$one" CoreMotion NSMotionUsageDescription
  [ -f "$one/PrivacyInfo.xcprivacy" ] || say "$name has no privacy manifest."
  [ -f "$one/Assets.car" ] || say "$name has no icon."
  [ "$(value "$one" ITSAppUsesNonExemptEncryption)" = false ] || say "$name does not answer about encryption."
done
# Widgets and complications have to carry the same version as the app around them.
while read -r one; do
  name=$(basename "$one" .appex)
  [ -f "$one/PrivacyInfo.xcprivacy" ] || say "$name has no privacy manifest."
  for key in CFBundleShortVersionString CFBundleVersion; do
    [ "$(value "$one" "$key")" = "$(value "$app" "$key")" ] || say "$name has another $key than the app."
  done
done < <(find "$app" -name '*.appex' -type d)
# The camera is reached through more than one framework.
if [ -n "$(value "$app" NSCameraUsageDescription)" ] &&
  ! otool -L "$app/Progress" | grep -qE '/(AVFoundation|VisionKit)\.framework/'; then
  say "Progress has NSCameraUsageDescription, but does not use the camera yet."
fi
[ -f "$app/privacy.md" ] || say "The privacy text is not in the app."

part() { awk -v want="## $1" '/^## / { on = ($0 == want); next } on' store/listing.md | sed '/^$/d'; }
fits() {
  local text
  text=$(part "$1")
  [ -n "$text" ] || { say "$1 is empty in store/listing.md."; return; }
  [ "$(printf %s "$text" | wc -m)" -le "$2" ] || say "$1 is longer than $2 characters."
}
fits Name 30
fits Subtitle 30
fits "Promotional text" 170
fits Keywords 100
fits Description 4000
for page in "Support URL" "Privacy policy URL"; do
  url=$(part "$page")
  if [ -z "$url" ]; then
    say "$page is empty in store/listing.md."
  elif ! curl -fsSL --max-time 20 -o /dev/null "$url"; then
    say "$page does not answer: $url"
  fi
done

[ "$bad" = 0 ] || stop "Not ready. Nothing is uploaded."
echo "Ready"
[ "${1:-}" != check ] || exit 0

# shellcheck disable=SC1091
[ ! -f ../../.env.local ] || . ../../.env.local
[ -n "${APPLE_TEAM_ID:-}" ] || stop "No APPLE_TEAM_ID in .env.local." \
  "It is at https://developer.apple.com/account under Membership details."
build=$(date -u +%Y%m%d%H%M)
read -rp "Upload build $build to App Store Connect? Type yes: " answer
[ "$answer" = yes ] || stop "Nothing is uploaded."

echo "Signing"
xcodebuild -project Progress.xcodeproj -scheme Progress -configuration Release \
  -destination generic/platform=iOS -derivedDataPath build/xcode -quiet \
  -archivePath "$out/Progress.xcarchive" -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$APPLE_TEAM_ID" CURRENT_PROJECT_VERSION="$build" \
  archive >"$out/archive.txt" 2>&1 || {
  grep -E 'error:' "$out/archive.txt" | head -5 >&2 || true
  stop "Signing failed. Sign in under Xcode, Settings, Accounts, and run this again."
}
plutil -create xml1 "$out/options.plist"
plutil -insert method -string app-store-connect "$out/options.plist"
plutil -insert destination -string upload "$out/options.plist"
plutil -insert teamID -string "$APPLE_TEAM_ID" "$out/options.plist"
echo "Uploading"
xcodebuild -exportArchive -archivePath "$out/Progress.xcarchive" -exportPath "$out" \
  -exportOptionsPlist "$out/options.plist" -allowProvisioningUpdates \
  >"$out/upload.txt" 2>&1 || {
  grep -E 'error:' "$out/upload.txt" | head -5 >&2 || true
  stop "The upload failed. The app has to exist first: https://appstoreconnect.apple.com/apps"
}
echo "Build $build is uploaded. Apple needs some minutes before it is in TestFlight."
open https://appstoreconnect.apple.com/apps
