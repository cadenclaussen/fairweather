#!/bin/sh
# Pictures of the cut fuel line and the radio call (call_shots.sh cut or radio: only one of them) into godot/shots/call_*.png, in a window on the laptop's own screen
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy -s scripts/call_shots.gd -- shots "$@" > "shots/call_log$1.txt" 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 110 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 110 s"
tail -n +4 "shots/call_log$1.txt" | head -c 3000
