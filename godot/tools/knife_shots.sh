#!/bin/sh
# Films the knife into godot/shots/knife_*.png, in a window on the laptop's own screen.
# knife_shots.sh draw | slash | meet | deep | bite | kill | dark: one move, frame by frame. rate: the frame rate with and without the knife.
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
rm -f "shots/knife_$1"_*.png
F="--fixed-fps 60"; [ "$1" = rate ] && F=""
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1280x720 --screen "$S" --audio-driver Dummy $F -s scripts/knife_shots.gd -- shots "$1" > "shots/knife_log_$1.txt" 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 60 s"
grep -iE "error|at:|RATE" "shots/knife_log_$1.txt" | grep -vE "cleanup|resources still|clear \(" | head -20
