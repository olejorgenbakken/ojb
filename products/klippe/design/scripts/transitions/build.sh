export PATH=/tmp/claude-0/s/717211567707/scratchpad/swift/usr/bin:$PATH
cd /tmp/claude-0/s/717211567707/scratchpad/transitions/game && nice swift build -c release --product Preview --scratch-path /tmp/claude-0/s/717211567707/scratchpad/transitions/build 2>&1 | grep -E "error|Compiling|Build|warning: unre" | tail -${1:-20}
