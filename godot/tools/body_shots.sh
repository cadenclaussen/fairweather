#!/bin/sh
# Films how a new game begins, and takes pictures of Tomas getting weaker and of the valley's edge, into shots/body_*.png.
# In a window on the laptop's own screen, about 40 seconds.
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
perl -e 'alarm 70; exec @ARGV' /Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1600x900 --screen "$S" --audio-driver Dummy -s scripts/body_shots.gd -- shots > shots/body_log.txt 2>&1
grep -E 'ERROR' shots/body_log.txt | head -5; ls shots/body_*.png | wc -l
