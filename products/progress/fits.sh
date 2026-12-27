#!/bin/bash
# Nothing is built with a body that goes through its equipment. Only checked again after a change.
set -euo pipefail
cd "$(dirname "$0")"
if [ -n "$(find shared/{Body,Kits,Machine,MachineMoves,Moves,Patterns*}.swift body/{fit.swift,body.bin} -newer build/fits 2>/dev/null || echo new)" ]; then
  bash body/fit.sh
  mkdir -p build && touch build/fits
fi
