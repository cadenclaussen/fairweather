#!/bin/sh
# One picture of the wild animals, a row for each and a column for each move, into godot/shots/animals.jpg.
# animal_shots.sh bear,fox [stand front back walk trot run eat sit up wash scratch lie crouch roar face]
# A number after a move is a moment of the stride: run0 to run5.
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
/Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 400x300 --screen "$S" --audio-driver Dummy --disable-vsync -s scripts/animal_stage.gd -- shots "$@" > shots/animals_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 100 ]; do sleep 0.5; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 50 s"
grep -iE "error|at:|SCRIPT" shots/animals_log.txt | grep -vE "cleanup|resources still|clear \(" | head -20
