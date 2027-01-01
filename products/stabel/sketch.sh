#!/bin/bash
# Only on the sketch branch. All sessions and amounts are made up.
set -euo pipefail
cd "$(dirname "$0")"
if [ "${1:-}" = pick ]; then
  # The newest system here that an ordinary iPhone can have. Some systems are for one model only.
  read -r runtime type name < <(xcrun simctl list runtimes -j | python3 -c '
import json, re, sys
found = []
for r in json.load(sys.stdin)["runtimes"]:
    phones = {d["name"]: d["identifier"] for d in r.get("supportedDeviceTypes", [])}
    print(r["name"], r["identifier"], r["isAvailable"], ", ".join(phones), file=sys.stderr)
    if not r["isAvailable"] or "iOS" not in r["identifier"]:
        continue
    for name, kind in phones.items():
        if match := re.fullmatch(r"iPhone (\d+)( Pro)?", name):
            version = [int(x) for x in r["version"].split(".")]
            found.append((version, int(match[1]), not match[2], r["identifier"], kind, name))
print(*max(found)[3:])')
  echo "$name, $runtime"
  mkdir -p build
  xcrun simctl create Sketch "$type" "$runtime" >build/phone
  exit
fi
app=build/xcode/Build/Products/Debug-iphonesimulator/Stabel.app
id=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
out=$PWD/build/sketch
mkdir -p "$out"

phone=$(cat build/phone)
xcrun simctl bootstatus "$phone" -b >/dev/null
xcrun simctl status_bar "$phone" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --wifiBars 3 --cellularBars 4
xcrun simctl install "$phone" "$app"

shot() {
  local name=$1 tab=$2
  shift 2
  xcrun simctl launch --terminate-running-process "$phone" "$id" -quiet YES -example YES \
    -tab "$tab" -sketch "$name" "$@" >/dev/null
  sleep "${WAIT:-10}"
  xcrun simctl io "$phone" screenshot "$out/$name-$mode.png"
  echo "$name"
}
mode=light
WAIT=30 shot warm training
rm "$out/warm-light.png"
for mode in light dark largest; do
  case $mode in
    light|dark) xcrun simctl ui "$phone" appearance "$mode" ;;
    largest)
      xcrun simctl ui "$phone" appearance light
      set -- -UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL -zoom YES
      ;;
  esac
  for version in today A B; do
    WAIT=16 shot "food-$version" food "$@"
    WAIT=16 shot "week-$version" training -muscle Chest "$@"
    if [ "$mode" = largest ]; then shot "ask-$version" training "$@"; fi
    if [ "$version" != today ]; then
      if [ "$mode" = largest ] || [ "$mode-$version" = dark-B ]; then
        shot "chosen-$version" training "$@"
      fi
      WAIT=16 shot "off-$version" food "$@"
    fi
  done
done
