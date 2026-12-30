#!/bin/bash
# release.sh check says what App Store review would stop. Nothing is signed or uploaded.
# release.sh preview builds the app for a simulator, to download and try before a merge.
# release.sh archive builds what is uploaded, without uploading it.
# release.sh testflight and store sign and upload. Only .github/workflows/stabel.yml runs them,
# since the key is in the secrets there. Safe to run again: the build number is the time.
# A second word is the app: stabel, which is the default, backrow or klippe.
set -euo pipefail
cd "$(dirname "$0")"
root=$(cd ../.. && pwd)
to=${1:-check}
case ${2:-stabel} in
stabel) product=Stabel ;;
backrow) product=Backrow && cd ../backrow/ios ;;
klippe) product=Klippe && cd ../klippe/ios ;;
*) echo "The app is stabel, backrow or klippe." >&2 && exit 1 ;;
esac
here=${PWD#"$root/"}
bad=0
say() {
  echo "- $*"
  bad=1
}
# Stops the App Store, but not a build for testing.
later() {
  echo "- For the App Store: $*"
  case $to in check | store) bad=1 ;; esac
}
stop() {
  printf '%s\n' "$@" >&2
  exit 1
}
failed() {
  grep -E 'error:' "$2" | sort -u | head -10 >&2 || tail -40 "$2" >&2
  stop "$1 All of it is in $here/$2"
}
case $to in
check | archive | preview) ;;
testflight | store)
  [ "${GITHUB_ACTIONS:-}" = true ] || stop "Signing is only done on GitHub. Start it at" \
    "https://github.com/olejorgenbakken/ojb/actions/workflows/stabel.yml"
  for one in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 APPLE_TEAM_ID; do
    [ -n "${!one:-}" ] || stop "$one is empty. products/stabel/store/testflight.md says where it comes from."
  done
  ;;
*) stop "Use check, preview, archive, testflight or store." ;;
esac
out=build/release
rm -rf "$out"
mkdir -p "$out"
case $to-$product in check-Stabel | store-Stabel) ./fits.sh ;; esac

if [ "$to" = preview ]; then
  echo "Building for the simulator"
  xcodebuild -project "$product.xcodeproj" -scheme "$product" -configuration Debug \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath build/xcode -quiet \
    ARCHS=arm64 SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG build >"$out/build.txt" 2>&1 || failed "The build failed." "$out/build.txt"
  app=build/xcode/Build/Products/Debug-iphonesimulator/$product.app
  [ "$product" != Stabel ] || [ -d "$app/Watch/StabelWatch.app" ] || stop "The watch app is not in the iPhone app."
  [ "$product" != Backrow ] || [ -d "$app/PlugIns/Share.appex" ] || stop "The share sheet is not in the app."
  # Packed here, since GitHub drops the right to run a file.
  ditto -c -k --keepParent "$app" "$out/$product.zip"
  echo "Ready: $here/$out/$product.zip"
  exit 0
fi

sdk=$(xcrun --sdk iphoneos --show-sdk-version)
[ "${sdk%%.*}" -ge 26 ] || say "The SDK is $sdk, and Apple takes 26 or later. Update Xcode."

# `#if OWN` is what only the owner gets, such as the questions about pain. It is only in a build that
# can never leave the team, which `testFlightInternalTestingOnly` sees to below.
own=
[ "$to-$product" != testflight-Stabel ] || own=OWN
echo "Building without signing"
archive=$out/$product.xcarchive
xcodebuild -project "$product.xcodeproj" -scheme "$product" -configuration Release \
  -destination generic/platform=iOS -derivedDataPath build/xcode -quiet \
  -archivePath "$archive" CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS="\$(inherited) $own" CURRENT_PROJECT_VERSION="$(date -u +%Y%m%d%H%M)" \
  archive >"$out/build.txt" 2>&1 || failed "The build failed." "$out/build.txt"
app=$archive/Products/Applications/$product.app
watch=$app/Watch/StabelWatch.app
[ "$product" != Stabel ] || [ -d "$watch" ] || say "The watch app is not in the iPhone app."
[ "$product" != Backrow ] || [ -d "$app/PlugIns/Share.appex" ] || say "The share sheet is not in the app."
[ "$(find "$app/Watch" -maxdepth 1 -name '*.app' 2>/dev/null | wc -l)" -le 1 ] ||
  say "There is more than one watch app, and Apple takes one."

value() { plutil -extract "$2" raw "$1/Info.plist" 2>/dev/null || true; }
# What is asked for has to be used, and what is used has to be explained.
explained() {
  local app=$1 framework=$2 key=$3 name
  name=$(basename "$app" .app)
  if grep -q "/$framework.framework/" <<<"$(otool -L "$app/$name")"; then
    [ -n "$(value "$app" "$key")" ] || say "$name uses $framework without $key."
  else
    [ -z "$(value "$app" "$key")" ] || later "$name has $key, but does not use $framework yet."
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
  # Apple asks an extension for a manifest only when it uses an API that has to be explained.
  if grep -qE 'NSUserDefaults|_(f|l)?stat(fs)?$|mach_absolute_time' <<<"$(nm -u "$one/$name")"; then
    [ -f "$one/PrivacyInfo.xcprivacy" ] || say "$name has no privacy manifest."
  fi
  # Apple takes one name after the identifier of the app around it, without a period.
  id=$(value "$one" CFBundleIdentifier)
  around=$(value "${one%/PlugIns/*}" CFBundleIdentifier)
  [[ $id == "$around".* && ${id#"$around".} != *.* ]] ||
    say "$name has the identifier $id. It has to be $around and one name more."
  for key in CFBundleShortVersionString CFBundleVersion; do
    [ "$(value "$one" "$key")" = "$(value "$app" "$key")" ] || say "$name has another $key than the app."
  done
done < <(find "$app" -name '*.appex' -type d)
# The camera is reached through more than one framework.
if [ -n "$(value "$app" NSCameraUsageDescription)" ] &&
  ! grep -qE '/(AVFoundation|VisionKit)\.framework/' <<<"$(otool -L "$app/$product")"; then
  later "$product has NSCameraUsageDescription, but does not use the camera yet."
fi
[ "$product" = Klippe ] || [ -f "$app/privacy.md" ] || say "The privacy text is not in the app."

if [ "$product" = Stabel ]; then
  for one in "$app/Stabel" "$watch/StabelWatch"; do
    [ -f "$one" ] || { say "$one is missing."; continue; }
    if LC_ALL=C grep -aqF "Stabel cannot examine or treat pain" "$one"; then has=OWN; else has=; fi
    [ "$has" = "$own" ] || say "$(basename "$one") has ${has:-none} of what only the owner gets, and is to have ${own:-none}."
  done
fi

part() { awk -v want="## $1" '/^## / { on = ($0 == want); next } on' store/listing.md | sed '/^$/d'; }
fits() {
  local text
  text=$(part "$1")
  [ -n "$text" ] || { later "$1 is empty in store/listing.md."; return; }
  [ "$(printf %s "$text" | wc -m)" -le "$2" ] || later "$1 is longer than $2 characters."
}
if [ -f store/listing.md ]; then
  fits Name 30
  fits Subtitle 30
  fits "Promotional text" 170
  fits Keywords 100
  fits Description 4000
  for page in "Marketing URL" "Support URL" "Privacy policy URL"; do
    url=$(part "$page")
    if [ -z "$url" ]; then
      later "$page is empty in store/listing.md."
    elif ! curl -fsSL --max-time 20 -o /dev/null "$url"; then
      later "$page does not answer: $url"
    fi
  done
else
  later "There is no $here/store/listing.md."
fi

[ "$bad" = 0 ] || stop "Not ready. Nothing is uploaded."
echo "Ready"
[ "$to" != check ] || exit 0

# An archive without a signature has no entitlements, and the export takes them from it. Signing
# the archive itself would make a new development certificate on every clean machine.
xcodebuild -project "$product.xcodeproj" -alltargets -configuration Release -showBuildSettings -json \
  2>/dev/null >"$out/settings.json"
while read -r one; do
  rights=$(jq -r --arg name "$(basename "$one")" 'first(.[].buildSettings
    | select(.FULL_PRODUCT_NAME == $name) | .CODE_SIGN_ENTITLEMENTS) // empty' "$out/settings.json")
  codesign --force --sign - --generate-entitlement-der ${rights:+--entitlements "$rights"} "$one"
done < <(find "$app" -type d \( -name '*.app' -o -name '*.appex' -o -name '*.framework' \) | sort -r)
[ "$to" != archive ] || exit 0

key=$(mktemp)
trap 'rm -f "$key"' EXIT
printf '%s\n' "$ASC_KEY_P8" >"$key"
plutil -create xml1 "$out/options.plist"
plutil -insert method -string app-store-connect "$out/options.plist"
plutil -insert destination -string upload "$out/options.plist"
plutil -insert signingStyle -string automatic "$out/options.plist"
plutil -insert teamID -string "$APPLE_TEAM_ID" "$out/options.plist"
# Without a finished listing, the build can never reach anyone outside the team.
[ "$to" = store ] || plutil -insert testFlightInternalTestingOnly -bool true "$out/options.plist"
echo "Signing and uploading"
upload() {
  xcodebuild -exportArchive -archivePath "$archive" -exportPath "$out" \
    -exportOptionsPlist "$out/options.plist" -allowProvisioningUpdates \
    -authenticationKeyPath "$key" -authenticationKeyID "$ASC_KEY_ID" \
    -authenticationKeyIssuerID "$ASC_ISSUER_ID" >"$out/upload.txt" 2>&1
}
# Without a profile nothing is signed, so nothing is uploaded either. When it is missing because Apple did not answer in
# time, it is asked once more, since a new Mac can take hours to get.
upload || {
  grep -q 'The request timed out' "$out/upload.txt" && grep -q 'No profiles for' "$out/upload.txt" &&
    echo "Apple did not answer in time. Once more" && upload
} || failed "Nothing is uploaded. products/stabel/store/testflight.md has what has to exist first." "$out/upload.txt"
build=$(value "$app" CFBundleVersion)
[ -n "$build" ] || stop "It is uploaded, but its number was not found, so the release notes are not sent."
echo "Build $build is uploaded. Apple needs some minutes before it is in TestFlight."
echo "build=$build" >>"$GITHUB_OUTPUT"
