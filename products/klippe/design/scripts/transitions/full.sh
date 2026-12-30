cd /tmp/claude-0/s/717211567707/scratchpad/transitions
P=build/release/Preview
for n in "$@"; do rm -rf raw/$n; nice $P film $n raw/$n fine=2; done > out/full-$1.log 2>&1
