cd /tmp/claude-0/s/717211567707/scratchpad/transitions
for n in "$@"; do rm -rf raw/$n; nice build/release/Preview film $n raw/$n width=201 height=437 fine=1 every=${E:-3}; done
