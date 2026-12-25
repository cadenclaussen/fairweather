#!/bin/sh
# Pictures of the bear in the practice scene, into godot/shots/bear_*.jpg, in a window on the laptop's own screen.
# bear_shots.sh [look warn swipe bite charge slam cuts dead]
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 960x600 --screen "$S" --audio-driver Dummy --disable-vsync --fixed-fps 60 -s scripts/bear_shots.gd -- shots "$@" > shots/bear_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 100 ]; do sleep 0.5; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 50 s"
grep -iE "error|at:|SCRIPT" shots/bear_log.txt | grep -vE "cleanup|resources still|clear \(" | head -20
