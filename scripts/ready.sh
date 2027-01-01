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
# Xcode Cloud drops some pushes without a word, above all those that come less than seven minutes after another. So the same
# files are sent as a new commit until it has taken one. It goes before the branch, since GitHub then looks for the answer.
parent=$(git ls-remote -q origin "refs/heads/mac/$number" | cut -f1)
[ -z "$parent" ] || git fetch -q origin "$parent"
taken=0
for try in {1..10}; do
  parent=$(git commit-tree "$head^{tree}" -p "${parent:-origin/main}" -m "chore: the files of pull request $number, for xcode cloud")
  git push -q origin "$parent:refs/heads/mac/$number"
  sleep $((70 + RANDOM % 20))
  taken=$(gh api "$repo/commits/$parent/status" --jq '[.statuses[] | select(.context == "OJBTokens | Reserve")] | length') || taken=0
  [ "$taken" = 0 ] || break
  echo "Xcode Cloud has not taken number $try"
done
git push -q origin "$head:refs/heads/$branch"
# "Ready" is what makes GitHub ask for the answer, so one that is ready already is made a draft first. The paths under ccr/ are
# only found in sessions from Claude, where `gh pr ready` may be refused.
[ "$draft" = true ] || gh pr ready "$number" --undo >/dev/null 2>&1 || gh api -X POST "$repo/pulls/$number/ccr/convert_to_draft" >/dev/null
# GitHub needs a moment between the push and "ready".
sleep 10
gh pr ready "$number" >/dev/null 2>&1 || gh api -X POST "$repo/pulls/$number/ccr/ready_for_review" >/dev/null
[ "$taken" = 0 ] && echo "${head:0:8} is ready, and a Mac at GitHub builds it" || echo "${head:0:8} is ready, and with Xcode Cloud"
