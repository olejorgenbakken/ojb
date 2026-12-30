# try.sh <film>...: builds and films
export PATH=/tmp/claude-0/s/717211567707/scratchpad/swift/usr/bin:$PATH
cd /tmp/claude-0/s/717211567707/scratchpad/transitions/look
nice swift build -c release 2>&1 | grep -E "error|omplete" | head -20
bash films.sh "$@"
