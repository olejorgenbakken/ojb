#!/bin/bash
# try-klippe.sh <commit>: tries a commit of Klippe on a Mac at Xcode Cloud, for the sessions, which have none. Archives for iPhone and
# iPad without a signature, builds for Mac, runs the tests, compiles the shaders and looks for the symbols. Uploads nothing.
# The check is always red there, since the answers come out as errors. [0] before a line means that it went well. Read
# the whole diff first: Xcode Cloud runs it inside the Apple account.
set -euo pipefail
commit=$(git rev-parse --verify "${1:?Say the commit.}^{commit}")
repo=repos/olejorgenbakken/ojb
place=$(mktemp -d)
trap 'git worktree remove --force "$place" 2>/dev/null || true' EXIT
git worktree add -q --detach "$place" "$commit"
# Xcode Cloud runs this in place of what it runs for the others.
cat >"$place/products/stabel/ci_scripts/ci_post_clone.sh" <<'TRIAL'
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
TRIAL
bash -n "$place/products/stabel/ci_scripts/ci_post_clone.sh"
git -C "$place" add -A
files=$(git -C "$place" write-tree)
parent=$(git ls-remote -q origin refs/heads/mac/klippe | cut -f1)
[ -z "$parent" ] || git fetch -q origin "$parent"
# It drops some pushes without a word, so the same files are sent until it has taken one.
for _ in {1..10}; do
  parent=$(git commit-tree "$files" -p "${parent:-origin/main}" -m "test: klippe at ${commit:0:8}, compiled and not uploaded")
  git push -q origin "$parent:refs/heads/mac/klippe"
  sleep 75
  [ "$(gh api "$repo/commits/$parent/statuses" --jq length)" = 0 ] || break
done
check="$repo/commits/$parent/check-runs"
for _ in {1..180}; do
  [ "$(gh api "$check" --jq '.check_runs[0].status')" != completed ] || break
  sleep 20
done
gh api "$check" --jq '.check_runs[0].output.text' | sed 's/<[^>]*>/\n/g' |
  grep -vE '^\s*$|phone/App.swift|stripping|Details|Warnings|Package.swift:175' | sort -u
