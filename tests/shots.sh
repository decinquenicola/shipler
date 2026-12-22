#!/bin/bash
# Schermate dei punti di vista indicati: shots.sh cartella vista1,vista2 [qualita']
G="${GODOT:-godot}"; cd "$(dirname "$0")/.."
"$G" --path . --resolution 1920x1080 --windowed -- --tour "$1" --only "$2" ${3:+--quality $3} 2>&1 | grep -vE "^$|PagedAllocator|never freed|Leaked|at: ~|Godot Engine|leaked|ObjectDB|still in use"
