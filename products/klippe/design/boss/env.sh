export PATH=/tmp/claude-0/s/717211567707/scratchpad/swift/usr/bin:$PATH
B=/tmp/claude-0/s/717211567707/scratchpad/boss; S=$B/build
cd $B/klippe
bld(){ nice swift build -j 3 -c release -Xswiftc -enable-testing --build-tests --scratch-path $S 2>&1 | grep -E "error|Compiling|Build|warning: unused" | tail -${1:-15}; }
tst(){ nice swift test -c release -Xswiftc -enable-testing --scratch-path $S --skip-build --filter "$1" 2>&1; }
