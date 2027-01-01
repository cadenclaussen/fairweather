#!/bin/sh
# Pictures of Day 3 into godot/shots/three_*.png, in a window on the laptop's own screen: three_shots.sh fog
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
rm -f "shots/three_$1"_*.png
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy ${FPS:+--fixed-fps $FPS} -s scripts/three_shots.gd -- shots "$@" > "shots/three_log_$1.txt" 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 110 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 110 s"
grep -iE "error|at:|RATE|note" "shots/three_log_$1.txt" | grep -v "leaked\|still in use\|never freed\|_free_rids\|cleanup\|ShaderRD\|resource.cpp" | head -20
