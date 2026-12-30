# test.sh [filter]: builds all tests and runs them
T=/tmp/claude-0/s/717211567707/scratchpad/transitions
timeout 900 bash $T/pbuild.sh build -c release -Xswiftc -enable-testing --build-tests > $T/tb.log 2>&1 || { grep -E "error" $T/tb.log | sort -u | head -20; exit 1; }
export PATH=/tmp/claude-0/s/717211567707/scratchpad/swift/usr/bin:$PATH
cd /tmp/claude-0/s/717211567707/scratchpad/passage-tree/products/klippe
for f in ${@:-DrivingTests SkyTests TonesTests WorldTests}; do
nice timeout 1200 $T/pbuild/release/KlippePackageTests.xctest --testing-library swift-testing --filter $f > $T/t-$f.log 2>&1; grep -E "✘|run with" $T/t-$f.log | cut -c1-260 | sort -u | tail -45
done
