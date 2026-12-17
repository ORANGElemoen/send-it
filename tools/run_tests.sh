#!/usr/bin/env bash
# Runs every headless suite in tests/ and reports which passed.
# Usage: tools/run_tests.sh [godot-binary] [name-filter]
#   tools/run_tests.sh                      all suites with `godot` on PATH
#   tools/run_tests.sh godot combat         only suites whose name contains "combat"
# A suite passes when it prints a line containing "PASSED". Run `godot --headless --import --path .`
# once first. The full run takes several minutes (smoke_test alone is ~3 min).
GODOT="${1:-godot}"
FILTER="${2:-}"
cd "$(dirname "$0")/.." || exit 1
failed=()
count=0
for t in tests/*_test.gd; do
	name="$(basename "$t" .gd)"
	[[ -n "$FILTER" && "$name" != *"$FILTER"* ]] && continue
	count=$((count + 1))
	if "$GODOT" --headless --path . --script "res://$t" 2>&1 | grep -q "PASSED"; then
		echo "PASS  $name"
	else
		echo "FAIL  $name"
		failed+=("$name")
	fi
done
echo "$((count - ${#failed[@]})) of $count suites passed"
[[ ${#failed[@]} -eq 0 ]]
