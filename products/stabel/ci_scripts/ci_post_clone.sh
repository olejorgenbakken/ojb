#!/bin/sh
# Xcode Cloud runs this before it builds, when GitHub finds no Mac. A red test stops the build.
set -eu
cd "$(dirname "$0")/.."
xcrun swift test --package-path core -Xswiftc -O
xcrun swift test --package-path .
xcrun swift test --package-path ../../packages/tokens/apple
