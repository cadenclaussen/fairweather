#!/bin/sh
# Pictures of the morning of Day 2 into godot/shots/snare_*.png, in a window on the laptop's own screen.
# snare_shots.sh props: the things themselves. hold: his hand on the hare from close by. teach, set, take or eat: a picture every 2 seconds of that scene.
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
rm -f "shots/snare_$1"_*.png
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy -s scripts/snare_shots.gd -- shots "$@" > "shots/snare_log$1.txt" 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 100 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 100 s"
tail -n +4 "shots/snare_log$1.txt" | head -c 3000
