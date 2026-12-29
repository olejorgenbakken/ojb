#!/bin/bash
# ready.sh <number>: sends a pull request for Stabel to Xcode Cloud, and marks it ready. Run it on the branch, and again
# after a later change to the app. Read the whole diff first: Xcode Cloud runs it inside the Apple account.
set -euo pipefail
number=${1:?The number of the pull request}
repo=repos/olejorgenbakken/ojb
stop() {
  echo "$1" >&2
  exit 1
}
branch=$(gh api "$repo/pulls/$number" --jq .head.ref)
[ "$(git branch --show-current)" = "$branch" ] || stop "Pull request $number is on $branch."
git diff --quiet HEAD || stop "There are changes that are not committed."
git fetch -q origin main
git merge -q --no-edit origin/main || { git merge --abort; stop "There is a conflict with main."; }
git diff --name-only origin/main...HEAD | grep -qE '^(products/stabel|packages/tokens)/' ||
  stop "It does not change Stabel. Mark it ready as before."
git push -q origin "HEAD:refs/heads/$branch"
git push -q origin "HEAD:refs/heads/mac/$number"
# GitHub needs a moment between the push and "ready".
sleep 10
gh api -X POST "$repo/pulls/$number/ccr/ready_for_review" >/dev/null
echo "$(git rev-parse --short HEAD) is ready, and with Xcode Cloud"
