#!/bin/sh
# Plays the open day a little, closes it, opens it again and goes on. No window. About half a minute.
cd "$(dirname "$0")/.." || exit 1
G="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
for part in first second; do
	perl -e 'alarm 100; exec @ARGV' "$G" --headless --path . --fixed-fps 60 -s scripts/open_save_check.gd -- $part || exit 1
done
