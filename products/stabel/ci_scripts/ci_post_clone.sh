#!/bin/bash
cd "$(dirname "$0")/.." || exit
start=$SECONDS
ran() {
  "$@" 2>&1 | sed $'s/\x1b\[[0-9;]*m//g' >/tmp/one.txt
  local code=${PIPESTATUS[0]}
  echo "[$code] $((SECONDS - start)) s: $*"
  [ $code = 0 ] && grep -aE 'Test run with|^Ready|Shaders:' /tmp/one.txt || grep -aE 'error:|^- |Not ready|failed' /tmp/one.txt | sort -u | head -40
  # Where the compiler itself stopped.
  [ $code = 0 ] || grep -aE 'LLVM ERROR|note:|^[0-9]+\.[[:space:]]' /tmp/one.txt | cut -c1-300 | head -12
  [ $code = 0 ] || [ -n "$(grep -aE 'error:|^- ' /tmp/one.txt)" ] || tail -15 /tmp/one.txt
}
{
  ran ./release.sh archive klippe
  app=../klippe/ios/build/release/Klippe.xcarchive/Products/Applications/Klippe.app
  find "$app" \( -name '*.ttf' -o -name '*.json' -o -name '*.car' -o -name '*.metallib' \) -exec stat -f '%HT %z bytes %N' {} + | sed 's|.*Klippe.app/|&|; s|../klippe/ios/build/release/Klippe.xcarchive/Products/Applications/||'
  for key in UISupportedInterfaceOrientations UISupportedInterfaceOrientations~iphone UISupportedInterfaceOrientations~ipad UIDeviceFamily UIApplicationSceneManifest UILaunchScreen NSPhotoLibraryAddUsageDescription UIRequiresFullScreen; do
    echo "plist $key: $(plutil -extract "$key" json -o - "$app/Info.plist" 2>/dev/null || plutil -extract "$key" raw "$app/Info.plist" 2>/dev/null || echo none)"
  done
  xcrun assetutil --info "$app/Assets.car" | grep -cE '"Name" : "logo"' | sed 's/^/logo in Assets.car: /'
  ran xcrun swift build --package-path ../klippe
  ran xcrun swift test -c release -Xswiftc -enable-testing --package-path ../klippe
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
  for one in Renderer PlatePress; do
    sed -n '/^private let shader = """/,/^  """/p' "../klippe/Sources/Klippe/$one.swift" | sed '1d;$d' >/tmp/shader.metal
    ran xcrun swift /tmp/check.swift /tmp/shader.metal $(grep -rhoE '(systemName|systemImage|symbol): "[a-z0-9.]+"' ../klippe/Sources | sed 's/.*"\(.*\)"/\1/' | sort -u) $(sed -n '/symbols.swift. hexagon/,/[^\\]$/p' ../../.github/workflows/klippe.yml | tr -s ' \\' '\n' | grep -E '^[a-z]+(\.[a-z0-9]+)*$' | grep -v swift)
  done
} >/tmp/said.txt
LC_ALL=C sed "s|$(cd ../.. && pwd)/||g" /tmp/said.txt | LC_ALL=C tr -d '\r"\\' | LC_ALL=C sed 's/[^ -~]//g; /^ *$/d; s/.*/#error("&")/' | head -90 >>phone/App.swift
touch ci_scripts/failed
exit 0
