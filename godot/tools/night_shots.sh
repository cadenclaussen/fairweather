#!/bin/sh
# Pictures of the light across the lake and of sleeping (night_shots.sh light or sleep: only one of them) into godot/shots/night_*.png, in a window on the laptop's own screen
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy -s scripts/night_shots.gd -- shots "$@" > "shots/night_log$1.txt" 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 110 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 110 s"
tail -n +4 "shots/night_log$1.txt" | head -c 3000
