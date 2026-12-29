#!/bin/sh
# Stops e-mail addresses, since the repo is public and the history cannot be taken back. Shows file and
# line, and never the address, since the log is public too.
#
# Usage: scripts/check-addresses.sh [--cached]
#        With --cached it reads what is staged, for the pre-commit hook.
# Exit:  0 none, 1 found some, 2 or more when the search itself failed
set -eu
cd "$(dirname "$0")/.."

# Not stopped: our own domains, the invented ones, and those of machines.
pattern='[\w.%+-]+@(?!(?:[\w-]+\.)*(?:example\.com|test|stabel\.app|lmfaole\.party|backrow\.(?:media|download)|users\.noreply\.github\.com|anthropic\.com)(?![\w.-]*\w))(?:[\w-]+\.)+[A-Za-z]{2,}'

# The migrations have been run and are in the history, and go when Supabase is deleted. The skills are
# copies that are not edited, with made-up people at real domains.
status=0
found=$(git grep -InP "$@" -e "$pattern" -- . \
  ':!supabase/migrations/20261227151200_home_profiles.sql' \
  ':!supabase/migrations/20261227151600_services.sql' \
  ':!.claude/skills/break-ui/SKILL.md' \
  ':!.claude/skills/unslop-ui/SKILL.md') || status=$?

case $status in
0)
  echo "An e-mail address is in:" >&2
  printf '%s\n' "$found" | cut -d: -f1,2 >&2
  echo "Use one at example.com, or ask adviser-security." >&2
  exit 1
  ;;
1) echo "No e-mail addresses" ;;
*) exit "$status" ;;
esac
