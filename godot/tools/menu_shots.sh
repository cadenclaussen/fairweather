#!/bin/sh
# Pictures of the title, Esc and settings screens into godot/shots/menu_*.png, in a window on the laptop's own screen
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy -s scripts/menu_shots.gd -- shots > shots/menu_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 70 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 70 s"
tail -n +4 shots/menu_log.txt | head -c 3000
