#!/bin/sh
# Pictures of the wild animals where they live, into godot/shots/wild_*.jpg, in a window on the laptop's own screen.
# `rate` alone prints the frame rate with and without them.
# wild_shots.sh [den dens bear deer goats elk small tree birds sky fur]
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1120x700 --screen "$S" --audio-driver Dummy --disable-vsync --fixed-fps 60 -s scripts/wild_shots.gd -- shots_wild "$@" > shots/wild_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 130 ]; do sleep 0.5; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 65 s"
grep -iE "error|at:|SCRIPT" shots/wild_log.txt | grep -vE "cleanup|resources still|clear \(" | head -20
grep "^rate" shots/wild_log.txt; true
