# commit.sh <message file> <files>
cd /tmp/claude-0/s/717211567707/scratchpad/passage-tree; m="$1"; shift
{ cat "$m"; printf '\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01Y4CEwYYKYt4xX9wQeza9QZ\n'; } > "$m.full"
git add -- "$@" && git commit -q -F "$m.full" -- "$@" 2>&1 | tail -15; git log --oneline | head -1
