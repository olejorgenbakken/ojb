#!/bin/bash
# screens.sh <before> <after> <folder>: takes the same screens of two commits, and keeps those that
# differ, with comment.md that shows them. .github/workflows/stabel-screens.yml puts it on the pull
# request. Both are built and seen at the same time, since pages change with the day.
set -euo pipefail
cd "$(dirname "$0")"
[ "${GITHUB_ACTIONS:-}" = true ] ||
  { echo "It makes simulators, so it only runs on GitHub. shots.sh is for the shared ones." >&2; exit 1; }
# HEAD is another commit in the folder they are built in.
before=$(git rev-parse --verify "$1^{commit}")
after=$(git rev-parse --verify "$2^{commit}")
mkdir -p "$3"
out=$(cd "$3" && pwd)
work=$(mktemp -d)

# What features.json has, and pages that are not on the website.
screens() {
  jq -r '.[] | select(.device == "iphone") | [.name] + .launch | @tsv' features.json
  printf '%s\t' plan -tab training; echo
  printf '%s\t' library -tab training -library all; echo
  printf '%s\t' changes -tab today -changes YES; echo
  printf '%s\t' today-end -tab today -end YES; echo
  printf '%s\t' food-end -tab food -end YES; echo
  printf '%s\t' recovery-end -tab recovery -resting none -pose Waving -outfit gym -end YES; echo
  printf '%s\t' shown-end -tab today -shown YES -end YES; echo
}

# One folder for both, so the second only builds what differs.
git worktree add --quiet --detach "$work/source" "$before"
build() {
  git -C "$work/source" checkout --quiet "$1"
  xcodebuild -project "$work/source/products/stabel/Stabel.xcodeproj" -scheme Stabel \
    -configuration Debug -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$work/build" -quiet ARCHS=arm64 build >"$work/build.txt" 2>&1 ||
    { grep -E 'error:' "$work/build.txt" | sort -u | head -10 >&2; echo "$2 does not build." >&2; exit 1; }
  ditto "$work/build/Build/Products/Debug-iphonesimulator/Stabel.app" "$work/$2.app"
}
echo "Building before"
build "$before" before
echo "Building after"
build "$after" after
xcrun swiftc -O differ.swift -o "$work/differ"

# The example follows the clock. In this time zone it is always about nine, as in the status bar.
hours=$(((9 - 10#$(date -u +%H) + 36) % 24 - 12))
export SIMCTL_CHILD_TZ
SIMCTL_CHILD_TZ="Etc/GMT$(printf '%+d' $((-hours)))"
app=$(plutil -extract CFBundleIdentifier raw "$work/after.app/Info.plist")
start() {
  # Bash turns this off inside $( ).
  set -e
  local id
  id=$(xcrun simctl create "Stabel $1" "iPhone 18 Pro")
  xcrun simctl bootstatus "$id" -b >/dev/null
  # The body stands still with Reduce Motion. It is read when the simulator starts.
  xcrun simctl spawn "$id" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
  xcrun simctl shutdown "$id"
  xcrun simctl bootstatus "$id" -b >/dev/null
  xcrun simctl status_bar "$id" override --time 9:41 --batteryState charged --batteryLevel 100
  xcrun simctl install "$id" "$work/$1.app"
  echo "$id"
}
echo "Starting the simulators"
old=$(start before)
new=$(start after)

shoot() {
  xcrun simctl io "$old" screenshot "$work/before.png" 2>/dev/null
  xcrun simctl io "$new" screenshot "$work/after.png" 2>/dev/null
}
# Opens a page in both, and waits until neither changes.
take() {
  local id tries
  for id in "$old" "$new"; do
    xcrun simctl launch --terminate-running-process "$id" "$app" -example YES -quiet YES \
      -AppleLanguages "(en)" -AppleLocale en_GB "$@" >/dev/null || exit 1
  done
  sleep 6
  shoot
  for ((tries = 0; tries < 12; tries++)); do
    mv "$work/before.png" "$work/before-last.png"
    mv "$work/after.png" "$work/after-last.png"
    sleep 1
    shoot
    ! { cmp -s "$work/before.png" "$work/before-last.png" &&
      cmp -s "$work/after.png" "$work/after-last.png"; } || return 0
  done
  return 1
}

mkdir -p "$out/before" "$out/after"
count=0 changed=() moving=()
while IFS=$'\t' read -r -a one <&3; do
  name=${one[0]}
  count=$((count + 1))
  echo "$name"
  # Taken once more before it is called a change, since a page can be late.
  for try in 1 2; do
    if ! take "${one[@]:1}"; then
      [ "$try" = 1 ] || moving+=("$name")
      continue
    fi
    differs=0
    "$work/differ" "$work/before.png" "$work/after.png" || differs=$?
    case $differs in
    0) break ;;
    1) ;;
    *) exit 1 ;;
    esac
    [ "$try" = 2 ] || continue
    changed+=("$name")
    for side in before after; do
      sips --resampleWidth 600 "$work/$side.png" --out "$out/$side/$name.png" >/dev/null
    done
  done
done 3< <(screens)

{
  if [ ${#changed[@]} = 0 ]; then
    echo "**No screen changed**, of $count."
  else
    echo "**${#changed[@]} of $count screens changed**"
    for name in "${changed[@]}"; do
      printf '\n#### %s\n\n| Before | After |\n| --- | --- |\n' "$name"
      printf '| <img width="300" alt="%s before" src="IMAGES/before/%s.png?raw=true"> ' "$name" "$name"
      printf '| <img width="300" alt="%s after" src="IMAGES/after/%s.png?raw=true"> |\n' "$name" "$name"
    done
  fi
  [ ${#moving[@]} = 0 ] || printf '\nNot compared, since they did not stand still: %s\n' "${moving[*]}"
  printf '\nLight mode on iPhone, with example data and Reduce Motion. The watch, dark mode, large text and motion are not checked.\n'
} >"$out/comment.md"
cat "$out/comment.md"
