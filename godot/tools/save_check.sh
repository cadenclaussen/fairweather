#!/bin/sh
# Plays a little, closes the game, opens it again and continues. No window. About 40 seconds.
cd "$(dirname "$0")/.." || exit 1
G="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
for part in first second; do
	perl -e 'alarm 100; exec @ARGV' "$G" --headless --path . --fixed-fps 30 -s scripts/save_check.gd -- $part || exit 1
done
