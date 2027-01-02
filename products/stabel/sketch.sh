#!/bin/bash
# Only on the branch of the pictures of issues 640 and 740. Takes them of the watch app as it was and as
# it is, in simulators it makes itself, with made-up data.
set -euo pipefail
cd "$(dirname "$0")"
out=$PWD/build/sketch
mkdir -p "$out"

watch() {
  read -r runtime type < <(xcrun simctl list runtimes -j | SIZE=$1 python3 -c '
import json, os, sys
found = []
for r in json.load(sys.stdin)["runtimes"]:
    if not r["isAvailable"] or "watchOS" not in r["identifier"]:
        continue
    for d in r.get("supportedDeviceTypes", []):
        if os.environ["SIZE"] in d["name"]:
            version = [int(x) for x in r["version"].split(".")]
            found.append((version, d["identifier"], r["identifier"]))
version, type, runtime = max(found)
print(runtime, type)')
  xcrun simctl create "Sketch $1" "$type" "$runtime"
}
small=$(watch 40mm)
large=$(watch 49mm)
for device in "$small" "$large"; do xcrun simctl bootstatus "$device" -b >/dev/null; done

take() {
  xcodebuild -project Stabel.xcodeproj -scheme StabelWatch -configuration Debug \
    -destination 'generic/platform=watchOS Simulator' -derivedDataPath build/xcode \
    -quiet ARCHS=arm64 SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG CODE_SIGNING_ALLOWED=NO build
  app=$(find build/xcode/Build/Products/Debug-watchsimulator -maxdepth 1 -name '*.app' | head -1)
  bundle=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
  for pair in "40 $small" "49 $large"; do
    read -r size device <<<"$pair"
    xcrun simctl install "$device" "$app"
    for text in normal largest; do
      extra=()
      [ "$text" = largest ] &&
        extra=(-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXL)
      for exercise in barbell-curl cable-rope-overhead-triceps-extension; do
        xcrun simctl terminate "$device" "$bundle" >/dev/null 2>&1 || true
        xcrun simctl launch "$device" "$bundle" -example YES -quiet YES -show session \
          -first "$exercise" -counted 3 ${extra[@]+"${extra[@]}"} >/dev/null
        sleep 20
        xcrun simctl io "$device" screenshot "$out/$1-$size-$text-${exercise%%-*}.png" >/dev/null
      done
    done
  done
}
take after
git fetch -q --depth 1 origin "$BEFORE"
git checkout -q "$BEFORE" -- watch/stabel/App.swift core/Sources/Training/Felt.swift
take before
