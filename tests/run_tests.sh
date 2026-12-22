#!/bin/bash
# Lancia gli scenari in 6 processi paralleli
G="${GODOT:-godot}"; cd "$(dirname "$0")/.."; T=$(mktemp -d); N=6; r=0
for k in $(seq 0 $((N-1))); do "$G" --headless --path . -s tests/run_tests.gd -- $k $N $1 > "$T/$k" 2>&1 & p[$k]=$!; done
for k in $(seq 0 $((N-1))); do wait ${p[$k]} || r=1; tail -n +3 "$T/$k"; done; rm -r "$T"; exit $r
