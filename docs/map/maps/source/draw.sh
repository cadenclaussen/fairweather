#!/bin/bash
# Draws the maps used by the map options on the map page, from the terrain code in ../../index.html.
# Wren's paper map also goes into the game. It needs land.js: godot/tools/map_land.gd.
# Usage: ./draw.sh            all of them (about a minute)
#        ./draw.sh night      only one style
cd "$(dirname "$0")" || exit 1
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
TMP=$(mktemp -d)
# the rivers are carried on past the edge, because some maps fill the whole screen
sed -n '/^\/\/TERRAIN/,/^\/\/END/p' ../../index.html | sed -e 's/WEST=\[\[-20,590\]/WEST=[[-500,690],[-20,590]/' -e 's/\[1220,750\]\]/[1220,750],[1700,800]]/' > terrain.js
one() { # name style (paper is drawn by paper.html) x y w h scale jpg|png
	local w=$(node -p "Math.round($5*$7)") h=$(node -p "Math.round($6*$7)")
	local page="draw.html#$2,"; [ "$2" = paper ] && page="paper.html#"
	"$CHROME" --headless=new --disable-gpu --hide-scrollbars --user-data-dir="$TMP/$1" --default-background-color=00000000 --force-device-scale-factor=1 --window-size=$w,$h --screenshot="$TMP/$1.png" "file://$PWD/$page$3,$4,$5,$6,$7" >/dev/null 2>&1
	if [ "$8" = png ]; then cp "$TMP/$1.png" "../$1.png"; else sips -s format jpeg -s formatOptions 78 "$TMP/$1.png" --out "../$1.jpg" >/dev/null; fi
	echo "$1 done"
}
SHEET="0 0 1200 1040 1.25" WIDE="-325 0 1850 1040 1" NEAR="440 655 240 240 3"
for s in paper known sketch print amber real night snow lines; do
	[ -n "$1" ] && [ "$1" != $s ] && continue
	case $s in real|night|snow|lines) big=$WIDE;; *) big=$SHEET;; esac
	[ $s = lines ] && ext=png || ext=jpg
	one ${s}_big $s $big $ext &
	one ${s}_small $s $NEAR $ext &
	wait
done
# the map in the game: a margin of 40 units round the valley
[ -z "$1" -o "$1" = paper ] && one paper_game paper -40 -40 1280 1120 2.5 jpg && mv ../paper_game.jpg ../../../../godot/assets/made/map.jpg
rm -rf "$TMP"
