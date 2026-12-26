#!/bin/sh
# Pictures of Ines into shots/ines_*.png (scripts/ines_shots.gd), in a window on the laptop's own screen. Name views to take only those.
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
G=/Applications/Godot.app/Contents/MacOS/Godot
E=$($G --headless --path . --import 2>&1 | grep -E 'ERROR|Parse' | head)
[ -n "$E" ] && { echo "$E"; exit 1; }
$G --path . --windowed --resolution 1600x900 --screen "$S" --disable-vsync --audio-driver Dummy -s scripts/ines_shots.gd -- shots "$@" > shots/ines_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); grep -q "SHADER ERROR\|SCRIPT ERROR" shots/ines_log.txt && { kill $P; grep -A2 "SHADER ERROR\|SCRIPT ERROR" shots/ines_log.txt | head -20; exit 1; }; done
kill $P 2>/dev/null && echo "stopped after 60 s"
