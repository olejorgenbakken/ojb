#!/bin/bash
# ready.sh <number>: sends a pull request for Stabel or Backrow to Xcode Cloud, and marks it ready. Run it on the branch, and again
# after a later change to the app. Read the whole diff first: Xcode Cloud runs it inside the Apple account.
set -euo pipefail
number=${1:-}
repo=repos/olejorgenbakken/ojb
stop() {
  echo "$1" >&2
  exit 1
}
[[ $number =~ ^[0-9]+$ ]] || stop "Say the number of the pull request."
read -r from branch draft < <(gh api "$repo/pulls/$number" --jq '"\(.head.repo.full_name) \(.head.ref) \(.draft)"')
[ "$from" = olejorgenbakken/ojb ] || stop "Pull request $number is not from this repo."
[ "$(git branch --show-current)" = "$branch" ] || stop "Pull request $number is on $branch."
git diff --quiet HEAD || stop "There are changes that are not committed."
git fetch -q origin main
git merge -q --no-edit origin/main || { git merge --abort; stop "There is a conflict with main."; }
# What was read, also when something is committed during the wait below.
head=$(git rev-parse HEAD)
git diff --quiet "origin/main...$head" -- products/stabel products/backrow products/subscriptions/core packages/tokens &&
  stop "It changes neither Stabel nor Backrow. Mark it ready as before."
# Xcode Cloud drops a push that comes less than about seven minutes after the last one it took, and says nothing.
while :; do
  git fetch -q origin 'refs/heads/mac/*:refs/remotes/origin/mac/*'
  last=$(git for-each-ref --sort=-committerdate --count=1 --format='%(committerdate:unix)' refs/remotes/origin/mac)
  wait=$((${last:-0} + 480 - $(date +%s)))
  [ $wait -gt 0 ] || break
  # Two that wait do not send at the same time.
  wait=$((wait + RANDOM % 60))
  echo "Another one was sent to Xcode Cloud. Waiting $wait seconds."
  sleep $wait
done
# The same files as a new commit, so that its date is when it was sent, and a dropped one can be sent again.
# It goes first, since GitHub looks for it when the other one arrives.
parent=$(git rev-parse -q --verify "origin/mac/$number") || parent=origin/main
one=$(git commit-tree "$head^{tree}" -p "$parent" -m "chore: the files of pull request $number, for xcode cloud")
git push -q origin "$one:refs/heads/mac/$number"
git push -q origin "$head:refs/heads/$branch"
# "Ready" is what makes GitHub ask for the answer, so one that is ready already is made a draft first.
[ "$draft" = true ] || gh api -X POST "$repo/pulls/$number/ccr/convert_to_draft" >/dev/null
# GitHub needs a moment between the push and "ready".
sleep 10
gh api -X POST "$repo/pulls/$number/ccr/ready_for_review" >/dev/null
echo "${head:0:8} is ready, and with Xcode Cloud"
