#!/bin/bash
# Prove di gioco con comandi simulati, in parallelo e senza grafica: playtest.sh [prova ...]
# GODOT=percorso di Godot (se non e' nel PATH); EXE=percorso per provare l'eseguibile esportato
cd "$(dirname "$0")/.."; T=$(mktemp -d); r=0
[ $# = 0 ] && set -- ride stairs doors tamper access fall cards
run() { if [ -n "$EXE" ]; then "$EXE" "$@"; else "${GODOT:-godot}" --path . "$@"; fi; }
for n in "$@"; do (timeout 50 bash -c "$(declare -f run); run --headless --fixed-fps 60 -- --playtest $n --quality 0" > "$T/$n" 2>&1) & done; wait
for n in "$@"; do echo "== $n"; grep -E "  ok  |FAIL|PROVA|^        |SCRIPT|at: .*res://" "$T/$n"; grep -q "PROVA $n: OK" "$T/$n" || r=1; done; rm -r "$T"; exit $r
