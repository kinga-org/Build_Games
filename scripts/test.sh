#!/bin/sh
# Lance les tests unitaires headless. Argument optionnel : filtre sur le nom de fichier.
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/../game" || exit 1
"$GODOT" --headless --import >/dev/null 2>&1
OUT=$("$GODOT" --headless -s res://tests/run_tests.gd -- "$@" 2>&1)
CODE=$?
echo "$OUT"
if echo "$OUT" | grep -q "SCRIPT ERROR"; then
	echo "Erreur de script détectée"
	exit 1
fi
exit $CODE
