#!/bin/bash
# Controllo veloce: tutti gli script si compilano?
G="${GODOT:-godot}"; cd "$(dirname "$0")/.."
timeout 30 "$G" --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error|at: GDScript" ; o="$(timeout 20 "$G" --headless --path . -s tests/check.gd 2>&1 | grep -E "ERROR|at: GDS|COMPILA")"
echo "$o"; grep -q "COMPILA: OK" <<< "$o"      # esce con errore se qualcosa non si compila
