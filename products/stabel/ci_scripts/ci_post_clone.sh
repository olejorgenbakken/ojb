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
  perl -e 'alarm shift; exec @ARGV' 1500 xcodebuild test -project Backrow.xcodeproj -scheme UITests -destination "id=$id" \
    -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 240 || true
  pad=$(xcrun simctl list devices available | awk '/^-- /{on=/^-- iOS 27/} on && /iPad/' | grep -oE '[0-9A-F-]{36}' | head -1) || true
  [ -z "$pad" ] || perl -e 'alarm shift; exec @ARGV' 600 xcodebuild test -project Backrow.xcodeproj -scheme UITests -destination "id=$pad" \
    -only-testing:UITests/SearchTests/testOpen 2>&1 | sed 's/UI open/UI iPad open/' || true
  echo "error: UI done"
  exit 1
) 2>&1 | tee "$log"
code=$?
[ $code != 0 ] || exit 0
# The check at GitHub would only say that this failed. It shows what does not compile, so the errors are put in the app.
export LC_ALL=C
errors=$(grep -aE 'error:|✘' "$log" | sed "s|$(cd ../.. && pwd)/||g" | tr '"\\' "''" | tr -d '\r' |
  awk '!seen[$0]++' | head -60)
[ -n "$errors" ] && [ -f phone/App.swift ] || exit $code
# ci_post_xcodebuild.sh makes it red also if the app compiles.
touch ci_scripts/failed || exit $code
{ echo && sed 's/.*/#error("&")/' <<<"$errors"; } >>phone/App.swift || exit $code
