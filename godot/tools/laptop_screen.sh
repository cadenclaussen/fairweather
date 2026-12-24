#!/bin/sh
# Prints the number of the laptop's own screen, for Godot's --screen, so that picture runs stay off the main monitor.
#   Godot --path . --windowed --screen $(tools/laptop_screen.sh) --audio-driver Dummy -s tests/shots.gd -- folder
# With the lid shut there is no such screen: it prints nothing and fails, and no window should be opened without asking.
osascript -l JavaScript -e '
ObjC.import("AppKit"); ObjC.import("CoreGraphics")
const all = $.NSScreen.screens
let found = -1
for (let i = 0; i < all.count; i++)
	if ($.CGDisplayIsBuiltin(all.objectAtIndex(i).deviceDescription.objectForKey("NSScreenNumber").intValue)) found = i
found' | grep -E '^[0-9]+$'
