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
  for look in light dark; do
    xcrun simctl ui "$phone" appearance "$look"
    one "$1-$look"
  done
}
one() {
  xcodebuild -project Stabel.xcodeproj -scheme Stabel -configuration Debug \
    -destination "platform=iOS Simulator,id=$phone" -derivedDataPath build/xcode \
    -parallel-testing-enabled NO -resultBundlePath "build/$1.xcresult" \
    ARCHS=arm64 SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG test 2>&1 |
    grep -E 'SKETCH|error:|Test Case|\*\* |failed' || status=$?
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
take after
git checkout -q "$BEFORE" -- phone
take before
exit "$status"
