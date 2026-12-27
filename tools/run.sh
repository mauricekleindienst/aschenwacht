#!/bin/bash
# Runs a test scene and stops at the first script error: tools/run.sh <scene> [args]. LIMIT = seconds.
s=$1; shift; cd "$(dirname "$0")/.."
f=$(mktemp); timeout -s SEGV -k 10 ${LIMIT:-60} godot $GFX res://tests/$s.tscn -- "$@" >$f 2>&1 & p=$!
while kill -0 $p 2>/dev/null; do if grep -qE 'SCRIPT ERROR|Parse Error' $f; then sleep 1; kill $p; fi; sleep 0.3; done
wait $p 2>/dev/null; c=$?
grep -vE '^Godot|^$|leaked|resources still|OpenGL|^   at|ObjectDB|Vulkan' $f | head -${LINES_MAX:-60}
# passed only with a clean end, the closing "ok" and no reported fault
bad=0; [ $c = 0 ] || { echo "Ende mit Code $c"; bad=1; }
# whoever takes too long gets a signal at which the engine writes down the line of script it was in
[ $c = 124 ] && { echo "FEHLER: Zeit abgelaufen nach ${LIMIT:-60} s (haengt der Test?)"; sed -n '/^GDScript backtrace/,/END OF GDSCRIPT/p' $f; }
grep -qE '^[A-Z]+ ok' $f || { echo "FEHLER: Der Test ist nicht bis zum Ende gelaufen"; bad=1; }
grep -qE 'FEHLER|SCRIPT ERROR|Parse Error' $f && bad=1
# faults of the engine count too: a drawing without points, a missing file; broken save codes are part of the rules
n=$(grep -E '^ERROR: (Condition|Index|Parameter|Failed|Can|Triang)' $f | grep -vc 'b64_decode'); [ $n = 0 ] || { echo "FEHLER: $n Meldungen der Maschine"; bad=1; }
rm -f $f; exit $bad
