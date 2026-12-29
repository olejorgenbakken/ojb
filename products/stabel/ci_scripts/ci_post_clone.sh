#!/bin/bash
# Xcode Cloud runs this before it builds Stabel. It tests Stabel, and tests and builds Backrow, whichever is changed.
# A red one stops the build. Only one such folder in the repo is recognised, so both are here.
set -uo pipefail
cd "$(dirname "$0")/.." || exit
log=$(mktemp) || exit
(
  set -e
  say() { printf 'error: %s\n' "$*"; }
  for one in CI_XCODEBUILD_ACTION CI_BUNDLE_ID CI_PRODUCT CI_BRANCH CI_XCODE_SCHEME CI_XCODE_PROJECT CI_WORKFLOW CI_BUILD_NUMBER CI_START_CONDITION CI_PROJECT_FILE_PATH; do
    say "$one=${!one-unset}"
  done
  say "node $(command -v node || echo none), jq $(command -v jq || echo none)"
  xcodebuild -workspace Apps.xcworkspace -list >list.txt 2>&1 || say "list failed: $(tail -3 list.txt | tr '\n' ' ')"
  say "list $(tr -s ' \n' ' ' <list.txt | tail -c 500)"
  xcodebuild -workspace Apps.xcworkspace -describeAllArchivableProducts -json >all.txt 2>all.err || say "describe failed: $(tail -3 all.err | tr '\n' ' ')"
  say "archivable $(tr -d ' \n' <all.txt | tail -c 900)"
  exit 1
) 2>&1 | tee "$log"
code=$?
[ $code != 0 ] || exit 0
# The check at GitHub would only say that this failed. It shows what does not compile, so the errors are put in the app.
export LC_ALL=C
errors=$(grep -aE 'error:|✘' "$log" | sed "s|$(cd ../.. && pwd)/||g" | tr '"\\' "''" | tr -d '\r' |
  awk '!seen[$0]++' | head -20)
[ -n "$errors" ] && [ -f phone/App.swift ] || exit $code
# ci_post_xcodebuild.sh makes it red also if the app compiles.
touch ci_scripts/failed || exit $code
{ echo && sed 's/.*/#error("&")/' <<<"$errors"; } >>phone/App.swift || exit $code
