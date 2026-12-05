#!/bin/sh
# Lance un test smoke headless : scripts/smoke.sh <nom> (fichier res://tests/smoke/<nom>.gd).
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/../game" || exit 1
"$GODOT" --headless --import >/dev/null 2>&1
OUT=$("$GODOT" --headless --fixed-fps 60 -s "res://tests/smoke/$1.gd" 2>&1)
CODE=$?
echo "$OUT"
if echo "$OUT" | grep -q "SCRIPT ERROR"; then
	echo "Erreur de script détectée"
	exit 1
fi
exit $CODE
