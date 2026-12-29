#!/usr/bin/env bash
# Takes a picture of every feature in features.json on the shared simulators, and puts it in Apple's
# product bezel for the website. Nothing is replaced unless every picture succeeded.
set -euo pipefail
cd "$(dirname "$0")/.."

screenshots=web/src/screenshots
# Apple's licence does not allow the bezels themselves in a repository, so they stay on this Mac.
bezels="$HOME/Library/Application Support/Stabel website/bezels"
iphone_bezel="$bezels/iPhone 18 Pro - Black - Portrait.png"
watch_bezel="$bezels/Apple Watch S11 - 46mm - Aluminum Silver + Sport Band Neon Yellow.png"
turn=/tmp/shared-simulators
turn_name="Stabel website screenshots (pid $$)"

work="$(mktemp -d)"
has_turn=
appearance=
iphone=
clean_up() {
  if [ -n "$has_turn" ]; then
    [ -z "$iphone" ] || xcrun simctl status_bar "$iphone" clear || true
    [ -z "$appearance" ] || xcrun simctl ui "$iphone" appearance "$appearance" || true
    rm -r "$turn"
  fi
  rm -rf "$work"
}
trap clean_up EXIT

fail() {
  echo "$1" >&2
  exit 1
}

# hdiutil shows the licence and asks. Without a terminal it stops here.
fetch_bezel() {
  [ ! -f "$1" ] || return 0
  local image="$work/$2.dmg" volume="$work/$2"
  mkdir -p "$bezels" "$volume"
  curl -fsSL -o "$image" "https://devimages-cdn.apple.com/design/resources/download/$2.dmg"
  hdiutil attach -nobrowse -readonly -mountpoint "$volume" "$image" ||
    fail "Run this script once in a terminal to read and accept Apple's bezel licence."
  find "$volume/PNG" -name "$(basename "$1")" -exec cp {} "$bezels/" \;
  hdiutil detach -quiet "$volume"
  [ -f "$1" ] || fail "Apple's download no longer has $(basename "$1")"
}

simulator() {
  local line
  line="$(xcrun simctl list devices available | grep -F "$1 (")" || fail "There is no simulator named $1"
  local udid
  udid="$(grep -oE '[A-F0-9-]{36}' <<<"$line" | head -1)"
  xcrun simctl bootstatus "$udid" -b >/dev/null
  echo "$udid"
}

# The example follows the clock. In this time zone it is always about nine, as in the status bar.
hours=$(((9 - 10#$(date -u +%H) + 36) % 24 - 12))
export SIMCTL_CHILD_TZ
SIMCTL_CHILD_TZ="Etc/GMT$(printf '%+d' $((-hours)))"

capture() {
  local device="$1" app="$2" wait="$3" picture="$4"
  shift 4
  local pid
  # The website is in English, and weights are in kilograms.
  pid="$(xcrun simctl launch --terminate-running-process "$device" "$app" \
    -example YES -quiet YES -AppleLanguages "(en)" -AppleLocale en_GB "$@" | sed 's/.*: //')"
  sleep "$wait"
  kill -0 "$pid" 2>/dev/null || fail "Stabel closed while showing $(basename "$picture" .png)"
  xcrun simctl io "$device" screenshot --mask=alpha "$picture" 2>/dev/null
}

capture_features() {
  local kind="$1" suffix="$2" feature
  shift 2
  while IFS= read -r feature; do
    local launch=()
    while IFS= read -r argument; do launch+=("$argument"); done < <(jq -r '.launch[]' <<<"$feature")
    capture "$@" "$work/$kind/$(jq -r .name <<<"$feature")$suffix.png" "${launch[@]}" </dev/null
  done < <(jq -c --arg device "$kind" '.[] | select(.device == $device)' features.json)
}

fetch_bezel "$iphone_bezel" Bezel-iPhone-18
fetch_bezel "$watch_bezel" Bezel-Apple-Watch-Series-11-2025

./fits.sh
xcodebuild -project Stabel.xcodeproj -scheme Stabel -configuration Debug SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/xcode -quiet build
xcodebuild -project Stabel.xcodeproj -scheme StabelWatch -configuration Debug SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG \
  -destination 'generic/platform=watchOS Simulator' -derivedDataPath build/xcode -quiet build

for ((tries = 0; ; tries++)); do
  ! mkdir "$turn" 2>/dev/null || break
  [ "$tries" -lt 720 ] || fail "The simulators were busy for an hour: $(cat "$turn/who")"
  sleep 5
done
has_turn=yes
echo "$turn_name" >"$turn/who"

iphone="$(simulator 'Shared iPhone')"
watch="$(simulator 'Shared Watch')"
products=build/xcode/Build/Products
xcrun simctl install "$iphone" "$products/Debug-iphonesimulator/Stabel.app"
xcrun simctl install "$watch" "$products/Debug-watchsimulator/StabelWatch.app"
iphone_app="$(plutil -extract CFBundleIdentifier raw "$products/Debug-iphonesimulator/Stabel.app/Info.plist")"
watch_app="$(plutil -extract CFBundleIdentifier raw "$products/Debug-watchsimulator/StabelWatch.app/Info.plist")"

mkdir "$work/iphone" "$work/watch" "$work/framed"
appearance="$(xcrun simctl ui "$iphone" appearance)"
xcrun simctl status_bar "$iphone" override --time 9:41 --dataNetwork wifi --wifiMode active \
  --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
xcrun simctl ui "$iphone" appearance light
capture_features iphone "" "$iphone" "$iphone_app" 8
xcrun simctl ui "$iphone" appearance dark
capture_features iphone -dark "$iphone" "$iphone_app" 8
capture_features watch "" "$watch" "$watch_app" 20

# A launch option the app no longer knows leaves it on the tab, and two pictures become the same.
same="$(cd "$work" && md5 -r iphone/* watch/* | sort | awk '$1 == last { print name, $2 } { last = $1; name = $2 }')"
[ -z "$same" ] || fail "These show the same screen, so a launch option in features.json is wrong: $same"

xcrun swift web/frame.swift "$iphone_bezel" 900 "$work/framed" "$work"/iphone/*.png
xcrun swift web/frame.swift "$watch_bezel" 560 "$work/framed" "$work"/watch/*.png
rm -rf "$screenshots"
mv "$work/framed" "$screenshots"
echo "Saved the pictures in $screenshots"
