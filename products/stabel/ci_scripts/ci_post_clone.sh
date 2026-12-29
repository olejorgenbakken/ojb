#!/bin/sh
# Xcode Cloud runs this before it builds Stabel. It tests Stabel, and tests and builds Backrow, whichever is changed.
# A red one stops the build. Only one such folder in the repo is recognised, so both are here.
set -eu
cd "$(dirname "$0")/.."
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
