#!/bin/sh
# Pictures of the marks that show where sounds come from, into godot/shots/marks_*.png, without a window
cd "$(dirname "$0")/.." || exit 1
rm -f shots/marks_*.png
tools/godot_quiet.sh --path . --resolution 1600x900 --fixed-fps 30 -s scripts/marks_shots.gd -- shots > shots/marks_log.txt 2>&1 & P=$!
i=0; while kill -0 $P 2>/dev/null && [ $i -lt 90 ]; do sleep 1; i=$((i+1)); done
kill $P 2>/dev/null && echo "stopped after 90 s"
grep -iE "error|at:" shots/marks_log.txt | grep -v "leaked\|still in use\|never freed\|_free_rids\|cleanup\|ShaderRD\|resource.cpp" | head -20
