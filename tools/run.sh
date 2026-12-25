#!/bin/bash
# Runs a test scene and stops at the first script error: tools/run.sh <scene> [args]. LIMIT = seconds.
s=$1; shift; cd "$(dirname "$0")/.."
f=$(mktemp); timeout ${LIMIT:-60} godot $GFX res://tests/$s.tscn -- "$@" >$f 2>&1 & p=$!
while kill -0 $p 2>/dev/null; do if grep -qE 'SCRIPT ERROR|Parse Error' $f; then sleep 1; kill $p; fi; sleep 0.3; done
wait $p 2>/dev/null; c=$?
grep -vE '^Godot|^$|leaked|resources still|OpenGL|^   at|ObjectDB|Vulkan' $f | head -${LINES_MAX:-60}; rm -f $f; [ $c = 0 ] || echo "Ende mit Code $c"
