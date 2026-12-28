#!/bin/sh
# Makes the animals: make.sh FOLDER [name ...]. FOLDER holds the free models listed in assets/CREDITS.md. PYTHON must have numpy, and scikit-image for the bears.
cd "$(dirname "$0")/../.." || exit 1
F=$1; shift
P=${PYTHON:-python3}
N=${*:-$($P -c "import sys; sys.path.insert(0, 'tools/animals'); import make, birds; print(*make.A, *birds.B)")}
for n in $N; do w=make; grep -q "^    \"$n\": dict(src" tools/animals/birds.py && w=birds; $P tools/animals/$w.py "$F" "$n" > "$F/$n.log" 2>&1 & done; wait
for n in $N; do tail -1 "$F/$n.log"; done
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s tools/animals/build.gd -- "$F/out" $N 2>&1 | grep -E "saved|rror"
