#!/usr/bin/env bash
set -euo pipefail

progress_root="$(cd "$(dirname "$0")/.." && pwd)"
simulator_lock=/tmp/shared-simulators
cd "$progress_root"

booted="$(xcrun simctl list devices booted)"
booted_count="$(printf '%s\n' "$booted" | grep -cE '\([[:xdigit:]-]{36}\) \(Booted\)' || true)"
iphone_udid="$(printf '%s\n' "$booted" | grep -F 'Shared iPhone' | grep -oE '[A-F0-9-]{36}' | head -1)" || true
watch_udid="$(printf '%s\n' "$booted" | grep -F 'Shared Watch' | grep -oE '[A-F0-9-]{36}' | head -1)" || true

if [ "$booted_count" -ne 2 ] || [ -z "$iphone_udid" ] || [ -z "$watch_udid" ]; then
  echo "Expected only the booted Shared iPhone and Shared Watch; found:" >&2
  printf '%s\n' "$booted" >&2
  exit 1
fi

while [ -d "$simulator_lock" ]; do
  printf 'Shared simulator turn is held by %s\n' "$(cat "$simulator_lock/who" 2>/dev/null || echo unknown)" >&2
  sleep 5
done

./fits.sh
xcodebuild -project Progress.xcodeproj -scheme Progress -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/xcode -quiet build
xcodebuild -project Progress.xcodeproj -scheme Training -configuration Debug \
  -destination 'generic/platform=watchOS Simulator' -derivedDataPath build/xcode -quiet build

while ! mkdir "$simulator_lock" 2>/dev/null; do
  printf 'Shared simulator turn is held by %s\n' "$(cat "$simulator_lock/who" 2>/dev/null || echo unknown)" >&2
  sleep 5
done

turn_name="Progress website screenshot capture (pid $$)"
lock_owned=1
status_bar_overridden=0
appearance_overridden=0
previous_appearance=""
release_turn() {
  local exit_status=$?
  trap - EXIT

  if [ "$lock_owned" -eq 1 ]; then
    if [ "$(cat "$simulator_lock/who" 2>/dev/null || true)" = "$turn_name" ]; then
      if [ "$status_bar_overridden" -eq 1 ] &&
        ! xcrun simctl status_bar "$iphone_udid" clear; then
        echo "Failed to clear the Shared iPhone status bar override." >&2
        exit_status=1
      fi
      if [ "$appearance_overridden" -eq 1 ] &&
        ! xcrun simctl ui "$iphone_udid" appearance "$previous_appearance"; then
        echo "Failed to restore the Shared iPhone appearance." >&2
        exit_status=1
      fi
      rm -f "$simulator_lock/who"
      rmdir "$simulator_lock"
    else
      echo "Shared simulator lock changed; leaving it intact." >&2
    fi
  fi
  exit "$exit_status"
}
trap release_turn EXIT
printf '%s\n' "$turn_name" > "$simulator_lock/who"

booted="$(xcrun simctl list devices booted)"
booted_count="$(printf '%s\n' "$booted" | grep -cE '\([[:xdigit:]-]{36}\) \(Booted\)' || true)"
iphone_udid="$(printf '%s\n' "$booted" | grep -F 'Shared iPhone' | grep -oE '[A-F0-9-]{36}' | head -1)" || true
watch_udid="$(printf '%s\n' "$booted" | grep -F 'Shared Watch' | grep -oE '[A-F0-9-]{36}' | head -1)" || true

if [ "$booted_count" -ne 2 ] || [ -z "$iphone_udid" ] || [ -z "$watch_udid" ]; then
  echo "Expected only the booted Shared iPhone and Shared Watch after taking the turn; found:" >&2
  printf '%s\n' "$booted" >&2
  exit 1
fi

previous_appearance="$(xcrun simctl ui "$iphone_udid" appearance)"
iphone_app=build/xcode/Build/Products/Debug-iphonesimulator/Progress.app
watch_app=build/xcode/Build/Products/Debug-watchsimulator/Training.app
screenshots=web/public/screenshots
mkdir -p "$screenshots"

xcrun simctl install "$iphone_udid" "$iphone_app"
xcrun simctl install "$watch_udid" "$watch_app"
iphone_bundle_id="$(plutil -extract CFBundleIdentifier raw "$iphone_app/Info.plist")"
watch_bundle_id="$(plutil -extract CFBundleIdentifier raw "$watch_app/Info.plist")"

status_bar_overridden=1
xcrun simctl status_bar "$iphone_udid" override \
  --time 9:41 \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 \
  --batteryState charged \
  --batteryLevel 100

capture_phone_view() {
  local view="$1"
  local suffix="$2"
  local tab="$3"
  local wait="$4"
  shift 4
  xcrun simctl launch --terminate-running-process "$iphone_udid" "$iphone_bundle_id" \
    -example YES -quiet YES -tab "$tab" "$@" >/dev/null
  sleep "$wait"
  xcrun simctl io "$iphone_udid" screenshot "$screenshots/iphone-$view$suffix.png" >/dev/null
}

capture_phone_tab() {
  local tab="$1"
  local suffix="$2"
  shift 2
  capture_phone_view "$tab" "$suffix" "$tab" 8 "$@"
}

capture_phone_session() {
  local suffix="$1"
  capture_phone_view training "$suffix" training 8 -session
}

capture_phone_appearance() {
  local appearance="$1"
  local suffix=""
  if [ "$appearance" = dark ]; then
    suffix="-dark"
  fi
  xcrun simctl ui "$iphone_udid" appearance "$appearance"
  capture_phone_tab today "$suffix"
  capture_phone_tab food "$suffix" -show plate
  capture_phone_tab recovery "$suffix"
  capture_phone_session "$suffix"
  capture_phone_view machine "$suffix" training 8 -exercise incline-machine-chest-press
  capture_phone_view technique "$suffix" training 8 -exercise barbell-bench-press
  capture_phone_view pain "$suffix" today 8 -pain YES
  capture_phone_view goal "$suffix" training 8 -goal YES
  capture_phone_view health "$suffix" today 8 -shown YES
  capture_phone_view equipment "$suffix" training 8 -place edit
}

convert_phone_screenshot() {
  local screenshot="$1"
  sips -s format avif -s formatOptions 80 \
    "$screenshots/$screenshot.png" \
    --out "$screenshots/$screenshot.avif" >/dev/null
}

appearance_overridden=1
capture_phone_appearance light
capture_phone_appearance dark

xcrun simctl launch --terminate-running-process "$watch_udid" "$watch_bundle_id" \
  -example YES -quiet YES -show session -sets 3 -move YES >/dev/null
sleep 20
xcrun simctl io "$watch_udid" screenshot "$screenshots/watch-training.png" >/dev/null
for screenshot in \
  iphone-today iphone-today-dark \
  iphone-training iphone-training-dark \
  iphone-food iphone-food-dark \
  iphone-recovery iphone-recovery-dark \
  iphone-machine iphone-machine-dark \
  iphone-technique iphone-technique-dark \
  iphone-pain iphone-pain-dark \
  iphone-goal iphone-goal-dark \
  iphone-health iphone-health-dark \
  iphone-equipment iphone-equipment-dark
do
  convert_phone_screenshot "$screenshot"
done
printf 'Saved website screenshots in %s\n' "$screenshots"
