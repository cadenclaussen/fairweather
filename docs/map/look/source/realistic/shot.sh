cd /private/tmp/claude-503/s/951096766841/scratchpad/real
one(){ rm -f r$1.png; for t in 1 2; do [ -f r$1.png ] || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --mute-audio --user-data-dir=$PWD/../chrome$1 --hide-scrollbars --window-size=1600,900 --timeout=50000 --virtual-time-budget=60000 --screenshot=$PWD/r$1.png "file://$PWD/real.html#$1" >/dev/null 2>&1; done; }
for i in "$@"; do one $i & done; wait; ls -l r*.png
