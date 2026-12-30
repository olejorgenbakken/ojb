#!/bin/bash
# A trial for Klippe. It says how it went in the check, and always ends red.
cd "$(dirname "$0")/.." || exit
start=$SECONDS
ran() {
  "$@" 2>&1 | sed $'s/\x1b\[[0-9;]*m//g' >/tmp/one.txt
  local code=${PIPESTATUS[0]}
  echo "[$code] $((SECONDS - start)) s: $*"
  [ $code = 0 ] && grep -aE 'Test run with|^Ready|Shaders:' /tmp/one.txt || grep -aE 'error:|^- |Not ready|failed' /tmp/one.txt | sort -u | head -40
  [ $code = 0 ] || [ -n "$(grep -aE 'error:|^- ' /tmp/one.txt)" ] || tail -15 /tmp/one.txt
}
{
  ran ./release.sh archive klippe
  app=../klippe/ios/build/release/Klippe.xcarchive/Products/Applications/Klippe.app
  find "$app" \( -name '*.ttf' -o -name '*.car' -o -name '*.metallib' \) -exec stat -f '%HT %z bytes %N' {} + | sed 's|.*Klippe.app/|&|; s|../klippe/ios/build/release/Klippe.xcarchive/Products/Applications/||'
  for key in UISupportedInterfaceOrientations UISupportedInterfaceOrientations~iphone UISupportedInterfaceOrientations~ipad UIDeviceFamily UIApplicationSceneManifest UILaunchScreen NSPhotoLibraryAddUsageDescription UIRequiresFullScreen; do
    echo "plist $key: $(plutil -extract "$key" json -o - "$app/Info.plist" 2>/dev/null || plutil -extract "$key" raw "$app/Info.plist" 2>/dev/null || echo none)"
  done
  xcrun assetutil --info "$app/Assets.car" | grep -cE '"Name" : "logo"' | sed 's/^/logo in Assets.car: /'
  ran xcrun swift build --package-path ../klippe
  ran xcrun swift test -c release -Xswiftc -enable-testing --package-path ../klippe
  sed -n '/^private let shader = """/,/^  """/p' ../klippe/Sources/Klippe/Renderer.swift | sed '1d;$d' >/tmp/shader.metal
  cat >/tmp/check.swift <<'SWIFT'
import AppKit
import Metal
let source = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
let missing = CommandLine.arguments.dropFirst(2).filter { NSImage(systemSymbolName: $0, accessibilityDescription: nil) == nil }
print("Shaders: symbols missing", missing)
guard let device = MTLCreateSystemDefaultDevice() else { print("Shaders: this machine has no Metal"); exit(0) }
do { print("Shaders:", try device.makeLibrary(source: source, options: nil).functionNames.sorted()) }
catch { print("error: shader \(error.localizedDescription)"); exit(1) }
SWIFT
  ran xcrun swift /tmp/check.swift /tmp/shader.metal $(grep -rhoE '(systemName|systemImage|symbol): "[a-z0-9.]+"' ../klippe/Sources | sed 's/.*"\(.*\)"/\1/' | sort -u) $(sed -n '/symbols.swift. hexagon/,/[^\\]$/p' ../../.github/workflows/klippe.yml | tr -s ' \\' '\n' | grep -E '^[a-z]+(\.[a-z0-9]+)*$' | grep -v swift)
} >/tmp/said.txt
LC_ALL=C sed "s|$(cd ../.. && pwd)/||g" /tmp/said.txt | LC_ALL=C tr -d '\r"\\' | LC_ALL=C sed 's/[^ -~]//g; /^ *$/d; s/.*/#error("&")/' | head -90 >>phone/App.swift
touch ci_scripts/failed
exit 0
# Xcode Cloud runs this before it builds Stabel. It tests Stabel, and tests and builds Backrow, whichever is changed.
# A red one stops the build. Only one such folder in the repo is recognised, so both are here.
set -uo pipefail
cd "$(dirname "$0")/.." || exit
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
    # Linux has run nearly all of these. The rest give the same answer until something they read is changed.
    if changed :/products/stabel/core :/products/stabel/library :/products/stabel/reps :/products/stabel/ci_scripts :/.github/workflows; then
      xcrun swift test --package-path core -Xswiftc -O
    fi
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
