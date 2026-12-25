#!/bin/sh
# Pictures of the end of Day 2 into godot/shots/race_*.png, in a window on the laptop's own screen.
# race_shots.sh ice | coming | wolves | tomas. cuts: a wolf cut until it is dead, and what its wounds cost. walkers: the men on the ice from close by. circle: one wolf walking round him, from outside. rate: the frame rate with and without the wolves.
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
rm -f "shots/race_$1"_*.png
F=""; [ "$1" = scarf ] && F="--fixed-fps 30"
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy $F -s scripts/race_shots.gd -- shots "$@" > "shots/race_log_$1.txt" 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 85 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 85 s"
grep -iE "error|at:|RATE" "shots/race_log_$1.txt" | head -20
