#!/bin/sh
# Takes pictures of the open day into shots/open_*.png and prints the frame rate, in a window on the laptop's own screen.
# "spots" takes the places instead (scripts/spot_shots.gd), and place names after it only those.
# "door" films the cabin door (scripts/door_shots.gd), and "door in" from inside.
# "climb" films the tower's ladder (scripts/climb_shots.gd): up, or "climb break", "climb over" and "climb down".
# "ice" films him climbing the frozen waterfall (scripts/ice_shots.gd): on, up, over, top, down, and "side" from beside him.
# "take" films him taking the ice pick, or "take knife" and "take peaches" (scripts/take_shots.gd).
# "bridge" films him mending the rope bridge (scripts/bridge_shots.gd): from, to and step in seconds; "side" and "side post" from beside him.
# "bottle" films the scenes with Ines's sample bottle (scripts/sample_shots.gd): give, fill or bring, or "tell" (he tells her about the graves), then from, to and step in seconds; "side", "fur".
# "sit" films him on the bench beside the crewman (scripts/bench_shots.gd): from, to and step in seconds; "side", "front", "near", "dawn", "fur", "end", "left", "told".
# "names" films him at the graves (scripts/name_shots.gd): grave1 to grave3, then from, to and step in seconds; "side", "last", "foot", "back", "fur".
# "stove" films him lighting the stove (scripts/stove_shots.gd), "stove late" from the match on.
# "wade" films him in the hot spring (scripts/wade_shots.gd): in, deep, soak, out, high, turn, and "side" from beside him.
#   "wade rate" prints how long a frame takes there.
# "skin" films him taking the bear's fur (scripts/skin_shots.gd): walk, cut, pull, throw; "left" if the bear lies on its other side.
# "signal" films him lighting a signal fire (scripts/signal_shots.gd): 1 to 3, then from, to and step in seconds; "side", "fur". "signal 1 burn 60 300"
#   shows it after so many seconds ("wide", "far", "dusk", "night"), "signal flare" the lookouts' flare.
# "lights" films the night of Day 5 from his bed (scripts/lights_shots.gd): from, to and step in seconds; "close", "round", "rate", "bed", "fur", "told".
# "meal" films the peaches shared at the fire (scripts/meal_shots.gd): from, to and step in seconds; "side", "ines", "tomas", "own", "fur"; "meal talk fur" a talk.
# "fire" takes Ines and Tomas at the fire (scripts/fireside_shots.gd): by "day", "dusk" or "night", "film" and "rate".
# Name views (VIEWS in scripts/open_shots.gd) to take only those. "noon" is the middle of the day.
cd "$(dirname "$0")/.." || exit 1
S=$(tools/laptop_screen.sh) || { echo "no laptop screen"; exit 1; }
G=/Applications/Godot.app/Contents/MacOS/Godot
E=$($G --headless --path . --import 2>&1 | grep -E 'ERROR|Parse' | head)
[ -n "$E" ] && { echo "$E"; exit 1; }
T=open_shots; [ "$1" = spots ] && { T=spot_shots; shift; }; [ "$1" = door ] && { T=door_shots; shift; }; [ "$1" = climb ] && { T=climb_shots; shift; }; [ "$1" = ice ] && { T=ice_shots; shift; }; [ "$1" = fire ] && { T=fireside_shots; shift; }; [ "$1" = take ] && { T=take_shots; shift; }; [ "$1" = wade ] && { T=wade_shots; shift; [ "$1" = rate ] && T=spring_rate; }; [ "$1" = stove ] && { T=stove_shots; shift; }; [ "$1" = bridge ] && { T=bridge_shots; shift; }; [ "$1" = bottle ] && { T=sample_shots; shift; }; [ "$1" = names ] && { T=name_shots; shift; }; [ "$1" = sit ] && { T=bench_shots; shift; }; [ "$1" = signal ] && { T=signal_shots; F="--fixed-fps 30"; shift; }; [ "$1" = radio ] && { T=radio_shots; F="--fixed-fps 30"; shift; [ "$1" = model ] && T=radio_model_shots; }; [ "$1" = lights ] && { T=lights_shots; F="--fixed-fps 30"; shift; [ "$1" = rate ] && F=; }; [ "$1" = meal ] && { T=meal_shots; F="--fixed-fps 30"; shift; }; [ "$1" = old ] && { T=old_shots; F="--fixed-fps 30"; shift; }; [ "$1" = skin ] && { T=skin_shots; F="--fixed-fps 30"; shift; [ "$1" = rate ] && F=; }
$G --path . $F --windowed --resolution 1600x900 --screen "$S" --disable-vsync --audio-driver Dummy -s scripts/$T.gd -- shots "$@" > shots/open_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); grep -q "SHADER ERROR\|SCRIPT ERROR" shots/open_log.txt && { kill $P; grep -A2 "SHADER ERROR\|SCRIPT ERROR" shots/open_log.txt | head -20; exit 1; }; done
kill $P 2>/dev/null && echo "stopped after 60 s"
tail -n +3 shots/open_log.txt | head -c 3000
