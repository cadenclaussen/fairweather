#!/bin/sh
# Pictures of the lake and the lookouts' camp into godot/shots/crossing_*.png, in a window on the laptop's own screen.
# crossing_shots.sh lake | camp | edges: the places. men | fall: a picture every 2 seconds of that scene. scarf: three every second. slide: four every second. rate: the frame rate.
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
rm -f "shots/crossing_$1"_*.png
F=""; [ "$1" = scarf ] && F="--fixed-fps 30"; [ "$1" = slide ] && F="--fixed-fps 60"
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy $F -s scripts/crossing_shots.gd -- shots "$@" > "shots/crossing_log_$1.txt" 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 60 s"
grep -iE "error|at:|RATE" "shots/crossing_log_$1.txt" | head -20
