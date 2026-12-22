#!/bin/bash
# Prove di gioco con comandi simulati, in parallelo e senza grafica: playtest.sh [prova ...]
# GODOT=percorso di Godot (se non e' nel PATH); EXE=percorso per provare l'eseguibile esportato
cd "$(dirname "$0")/.."; T=$(mktemp -d); r=0
mkdir "$T/dati"; export APPDATA="$(cygpath -w "$T/dati" 2>/dev/null || echo "$T/dati")"   # mai i salvataggi veri
[ $# = 0 ] && set -- ride stairs doors tamper access fall cards reach t_ride t_stairs t_doors t_tamper t_access t_fall t_launch t_save t_reach
[ -n "$EXE" ] || bash tests/check.sh || exit 1      # inutile aspettare se il codice non si compila
run() { if [ -n "$EXE" ]; then "$EXE" "$@"; else "${GODOT:-godot}" --path . "$@"; fi; }
for n in "$@"; do L=""; [ "${n#t_}" != "$n" ] && L="--level torre"; export L; (timeout 55 bash -c "$(declare -f run); run --headless --fixed-fps 60 -- --playtest $n --quality 0 $L" > "$T/$n" 2>&1) & done; wait
for n in "$@"; do echo "== $n"; grep -E "  ok  |FAIL|PROVA|^        |SCRIPT|at: .*res://" "$T/$n"; grep -q "PROVA $n: OK" "$T/$n" || r=1; done; rm -r "$T"; exit $r
