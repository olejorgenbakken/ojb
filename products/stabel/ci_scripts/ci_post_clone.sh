#!/bin/bash
# Xcode Cloud runs this before it builds Stabel. It tests Stabel, and tests and builds Backrow, whichever is changed.
# A red one stops the build. Only one such folder in the repo is recognised, so both are here.
set -uo pipefail
cd "$(dirname "$0")/.." || exit
log=$(mktemp) || exit
(
  set -e
  cd ../backrow/ios
  id=$(xcrun simctl list devices available | awk '/^-- /{on=/^-- iOS 27/} on && /iPhone/' | grep -oE '[0-9A-F-]{36}' | head -1) || true
  [ -n "$id" ] || { echo "error: UI no iPhone with iOS 27"; exit 1; }
  echo "error: UI device $(xcrun simctl list devices available | grep "$id")"
  xcrun simctl boot "$id" || true
  xcodebuild build -quiet -project ../../stabel/Stabel.xcodeproj -scheme Stabel -destination "id=$id" -derivedDataPath /tmp/stabel \
    CODE_SIGNING_ALLOWED=NO 2>&1 | grep -a 'error:' | head -5 | sed 's/error:/error: UI stabel build/' || true
  built=$(find /tmp/stabel/Build/Products -maxdepth 2 -name '*.app' -path '*iphonesimulator*' | head -1)
  echo "error: UI stabel app $built"
  xcrun simctl install "$id" "$built" || echo "error: UI stabel not installed"
  perl -e 'alarm shift; exec @ARGV' 1500 xcodebuild test -project Backrow.xcodeproj -scheme UITests -destination "id=$id" \
    -skip-testing:UITests/SearchTests/testPad -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 360 || true
  pad=$(xcrun simctl list devices available | awk '/^-- /{on=/^-- iOS 27/} on && /iPad/' | grep -oE '[0-9A-F-]{36}' | head -1) || true
  [ -z "$pad" ] || perl -e 'alarm shift; exec @ARGV' 600 xcodebuild test -project Backrow.xcodeproj -scheme UITests -destination "id=$pad" \
    -only-testing:UITests/SearchTests/testPad || true
  echo "error: UI done"
  exit 1
) 2>&1 | tee "$log"
code=$?
[ $code != 0 ] || exit 0
# The check at GitHub would only say that this failed. It shows what does not compile, so the errors are put in the app.
export LC_ALL=C
errors=$(grep -aE 'error:|✘' "$log" | sed "s|$(cd ../.. && pwd)/||g" | tr '"\\' "''" | tr -d '\r' |
  awk '!seen[$0]++' | head -120)
[ -n "$errors" ] && [ -f phone/App.swift ] || exit $code
# ci_post_xcodebuild.sh makes it red also if the app compiles.
touch ci_scripts/failed || exit $code
{ echo && sed 's/.*/#error("&")/' <<<"$errors"; } >>phone/App.swift || exit $code
