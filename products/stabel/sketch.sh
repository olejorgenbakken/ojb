#!/bin/bash
# Only on the branch of the pictures of issue 739. Takes them of the app as it is and as it was, in a
# simulator it makes itself.
set -euo pipefail
cd "$(dirname "$0")"
out=$PWD/build/sketch
mkdir -p "$out"
read -r runtime type < <(xcrun simctl list runtimes -j | python3 -c '
import json, re, sys
found = []
for r in json.load(sys.stdin)["runtimes"]:
    if not r["isAvailable"] or "iOS" not in r["identifier"]:
        continue
    for d in r.get("supportedDeviceTypes", []):
        if match := re.fullmatch(r"iPhone (\d+)( Pro)?", d["name"]):
            version = [int(x) for x in r["version"].split(".")]
            found.append((version, int(match[1]), bool(match[2]), r["identifier"], d["identifier"]))
print(*max(found)[3:])')
phone=$(xcrun simctl create Sketch "$type" "$runtime")
xcrun simctl bootstatus "$phone" -b >/dev/null
xcrun simctl status_bar "$phone" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --wifiBars 3 --cellularBars 4

status=0
take() {
  xcodebuild -project Stabel.xcodeproj -scheme Stabel -configuration Debug \
    -destination "platform=iOS Simulator,id=$phone" -derivedDataPath build/xcode \
    -parallel-testing-enabled NO -resultBundlePath "build/$1.xcresult" \
    -only-testing:SketchTests/SketchTests/testCard \
    -quiet ARCHS=arm64 SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG test || status=$?
  xcrun xcresulttool export attachments --path "build/$1.xcresult" --output-path "build/$1-images"
  python3 - "$1" <<'PY'
import json, pathlib, re, shutil, sys
images = pathlib.Path('build') / (sys.argv[1] + '-images')
for test in json.loads((images / 'manifest.json').read_text()):
    for item in test['attachments']:
        if match := re.match(r'sketch_([a-z0-9-]+)', item['suggestedHumanReadableName']):
            shutil.copy(images / item['exportedFileName'], f'build/sketch/{sys.argv[1]}-{match[1]}.png')
PY
}
both() {
  for look in light dark; do
    xcrun simctl ui "$phone" appearance "$look"
    take "$1-$look"
  done
}
both after
git fetch -q --depth 1 origin "$BEFORE"
git checkout -q "$BEFORE" -- phone/Pages.swift
both before
exit "$status"
