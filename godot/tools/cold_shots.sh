#!/bin/sh
# Pictures of the cold into godot/shots/cold_*.png, in a window on the laptop's own screen
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --disable-vsync --audio-driver Dummy -s scripts/cold_shots.gd -- shots "$@" > shots/cold_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 90 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 90 s"
tail -n +4 shots/cold_log.txt | head -c 3000
