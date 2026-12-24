#!/bin/sh
# Pictures of the ration bar and of sharing it, one a second, into godot/shots/ration_*.png, in a window on the laptop's own screen
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy -s scripts/ration_shots.gd -- shots > shots/ration_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 90 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 90 s"
tail -n +4 shots/ration_log.txt | head -c 3000
