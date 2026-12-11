#!/bin/bash
# One-off pictures in the browser renderer: tools/run/shot.sh OUT_DIR [game flags...]   (run from the repo root)
OUT=${1:?out dir}; shift; mkdir -p "$OUT"
timeout ${T:-900} xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution ${RES:-1600x900} -- "$@" --shots="$OUT" > "$OUT/log.txt" 2>&1
grep -E "SCRIPT ERROR|ERROR: .*shader|Parse Error|Island ground|Cliff rocks|Terrace walls|Shore map|Frame time" "$OUT/log.txt" | cut -c1-260 | head -${LINES_MAX:-24}
