#!/bin/sh
# Takes the test pictures and measures the frame rate, in a window on the laptop's own screen
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
G=/Applications/Godot.app/Contents/MacOS/Godot
E=$($G --headless --path . --import 2>&1 | grep -E 'ERROR|Parse' | head)
[ -n "$E" ] && { echo "$E"; exit 1; }
$G --path . --windowed --resolution 1600x900 --screen "$S" --disable-vsync --audio-driver Dummy -s scripts/shots.gd -- shots "$@" > shots/log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 70 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 70 s"
tail -n +4 shots/log.txt | head -c 3000
