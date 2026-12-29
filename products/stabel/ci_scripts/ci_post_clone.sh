#!/bin/bash
# The trial: runs what an upload runs, and then says how it went.
if [ -z "${TRIAL:-}" ]; then
  start=$SECONDS
  TRIAL=1 CI_XCODEBUILD_ACTION=archive CI_BRANCH=main CI_XCODE_SCHEME=Stabel "$0" >/tmp/trial.txt 2>&1
  code=$?
  cd "$(dirname "$0")/.." || exit
  said=$(LC_ALL=C grep -aE 'error:|^- |^Ready|Test run with|Not ready|nothing under|only comes' /tmp/trial.txt | LC_ALL=C tr -d '\r"\\' | LC_ALL=C sed 's/[^ -~]//g' | tail -14)
  while IFS= read -r line; do printf '#error("%s")\n' "$line"; done <<<"exit $code after $((SECONDS - start)) s
$said" >>phone/App.swift
  touch ci_scripts/failed
  exit 0
fi
# Xcode Cloud runs this before it builds Stabel. It tests Stabel, and tests and builds Backrow, whichever is changed.
# A red one stops the build. Only one such folder in the repo is recognised, so both are here.
set -uo pipefail
cd "$(dirname "$0")/.." || exit
# A build for the simulator is only a test. Anything else is an upload, so it ends red at once when something is wrong, and
# does all that stabel.yml does before it signs. The scheme says which app it is.
if [ "${CI_XCODEBUILD_ACTION:-}" != build ]; then
  set -e
  [ "${CI_BRANCH:-}" = main ] || { echo "An upload only comes from main." && exit 1; }
  case ${CI_XCODE_SCHEME:-} in
  Stabel) app=stabel notes=store/notes.md tests=(core .) ;;
  Backrow) app=backrow notes=../backrow/ios/store/notes.md tests=(../subscriptions/core) ;;
  *) echo "The scheme is Stabel or Backrow." && exit 1 ;;
  esac
  awk '/^## /{ on = $0 == "## Next" } on && /^- /{ found = 1 } END { exit !found }' "$notes" ||
    { echo "There is nothing under Next in $notes." && exit 1; }
  for one in "${tests[@]}" ../../packages/tokens/apple; do
    xcrun swift test --package-path "$one"
  done
  ./release.sh archive $app
  exit
fi
log=$(mktemp) || exit
(
  set -e
  git fetch -q --depth 1 origin main
  # When git cannot tell, it is changed. All that is under `paths` in swift.yml and subscriptions-core.yml must fit here.
  changed() { ! git diff --quiet FETCH_HEAD HEAD -- "$@"; }
  backrow=no
  if changed :/products/backrow :/products/subscriptions/core :/packages/tokens :/products/stabel/release.sh \
    :/products/stabel/ci_scripts :/.github/workflows; then
    backrow=yes
  fi
  if [ $backrow = no ] || changed :/products/stabel :/packages/tokens :/.github/workflows; then
    xcrun swift test --package-path core -Xswiftc -O
    xcrun swift test --package-path .
    xcrun swift test --package-path ../../packages/tokens/apple
  fi
  if [ $backrow = yes ]; then
    xcrun swift test --package-path ../subscriptions/core
    ./release.sh preview backrow
  fi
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
