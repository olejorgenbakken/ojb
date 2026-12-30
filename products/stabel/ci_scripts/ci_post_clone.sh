#!/bin/bash
cd "$(dirname "$0")/.." || exit
start=$SECONDS
ran() {
  "$@" 2>&1 | sed $'s/\x1b\[[0-9;]*m//g' >/tmp/one.txt
  local code=${PIPESTATUS[0]}
  echo "[$code] $((SECONDS - start)) s: $*"
  [ $code = 0 ] && grep -aE 'Test run with|^Ready|Shaders:' /tmp/one.txt || grep -aE 'error:|^- |Not ready|failed' /tmp/one.txt | sort -u | head -40
  # Where the compiler itself stopped.
  [ $code = 0 ] || { grep -aB8 'Broken module found' /tmp/one.txt; grep -aE 'LLVM ERROR|^[0-9]+\.[[:space:]]' /tmp/one.txt; } | cut -c1-300 | awk '!seen[$0]++' | head -16
  [ $code = 0 ] || [ -n "$(grep -aE 'error:|^- ' /tmp/one.txt)" ] || tail -15 /tmp/one.txt
}
{
  ran xcrun swift build --target World --package-path ../klippe
  ran xcrun swift build --target World --scratch-path /tmp/plain -Xswiftc -gnone --package-path ../klippe
} >/tmp/said.txt
LC_ALL=C sed "s|$(cd ../.. && pwd)/||g" /tmp/said.txt | LC_ALL=C tr -d '\r"\\' | LC_ALL=C sed 's/[^ -~]//g; /^ *$/d; s/.*/#error("&")/' | head -90 >>phone/App.swift
touch ci_scripts/failed
exit 0
