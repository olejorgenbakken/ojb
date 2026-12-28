#!/usr/bin/env bash
# Takes new pictures for the website when the app has changed in main, and publishes them there.
#   ./nightly.sh install   runs it every night on this Mac
#   ./nightly.sh           runs it now
set -euo pipefail

name=app.stabel.website
state="$HOME/Library/Application Support/Stabel website"
# A clone of its own, so no session's branch or unfinished work is touched.
clone="$state/repository"
log="$HOME/Library/Logs/Stabel website.log"
agent="$HOME/Library/LaunchAgents/$name.plist"
captured=refs/stabel/captured
screenshots=products/stabel/web/src/screenshots

install() {
  mkdir -p "$state" "$(dirname "$agent")"
  [ -d "$clone" ] || git clone "$(git -C "$(dirname "$0")" remote get-url origin)" "$clone"
  cat >"$agent" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$name</string>
  <key>ProgramArguments</key>
  <array><string>$clone/products/stabel/web/nightly.sh</string></array>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict>
  <key>StartCalendarInterval</key>
  <dict><key>Hour</key><integer>3</integer><key>Minute</key><integer>30</integer></dict>
  <key>StandardOutPath</key><string>$log</string>
  <key>StandardErrorPath</key><string>$log</string>
</dict>
</plist>
PLIST
  launchctl bootout "gui/$UID/$name" 2>/dev/null || true
  launchctl bootstrap "gui/$UID" "$agent"
  echo "Runs at 03:30, or when the Mac wakes. The log is $log"
}

report() {
  local status=$?
  [ "$status" = 0 ] || osascript -e \
    'display notification "See Stabel website.log in Console." with title "Stabel website pictures were not updated"'
}

# The network is often a moment behind when the Mac wakes.
fetch() {
  local attempt
  for attempt in 1 2 3 4 5; do
    ! git fetch --quiet origin main || return 0
    [ "$attempt" = 5 ] || sleep 30
  done
  return 1
}

app_changed() {
  git rev-parse --quiet --verify "$captured" >/dev/null || return 0
  ! git diff --quiet "$captured" HEAD -- products/stabel ':!products/stabel/web' \
    ':!products/stabel/store' ':!products/stabel/*.md' ||
    ! git diff --quiet "$captured" HEAD -- products/stabel/web/capture-screenshots.sh \
      products/stabel/web/frame.swift
}

publish() {
  git add --all "$screenshots"
  ! git diff --cached --quiet || return 0
  git commit --quiet -m "chore(stabel): update website screenshots" \
    -m "Co-authored-by: Copilot App <223556219+Copilot@users.noreply.github.com>"
  local attempt
  for attempt in 1 2 3; do
    ! git push --quiet origin HEAD:main || return 0
    fetch
    git rebase --quiet origin/main || { git rebase --abort; return 1; }
  done
  return 1
}

run() {
  trap report EXIT
  date
  cd "$clone"
  fetch
  git checkout --quiet --force --detach origin/main
  if ! app_changed; then
    echo "The app has not changed since the last pictures."
    return
  fi
  local taken
  taken="$(git rev-parse HEAD)"
  caffeinate -i products/stabel/web/capture-screenshots.sh
  publish
  git update-ref "$captured" "$taken"
}

# Read in full before it runs, since the checkout replaces this file.
case "${1:-run}" in
  install) install ;;
  run) run ;;
  *) echo "Usage: $0 [install]" >&2; exit 1 ;;
esac; exit
