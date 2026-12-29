#!/usr/bin/env bash
# Crosses Brennock on foot and by roof on more seeds than every check has time for.
#   tools/brennock/nightly.sh [seed...]      seeds 2 3 and 10 to 17 if none are given
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
[[ $# -gt 0 ]] || set -- 2 3 10 11 12 13 14 15 16 17
export GODOT_TIMEOUT=2400
runs=()
for part in 0 1; do
	seeds=""
	for ((index = part + 1; index <= $#; index += 2)); do seeds+="${!index} "; done
	[[ -n "$seeds" ]] || continue
	BRENNOCK_SEEDS="$seeds" LOG_FILTER=outside_tests godot_strict "brennock_nightly_$part" \
		--headless --path . --fixed-fps 60 -s res://addons/gut/gut_cmdln.gd \
		-gconfig=res://tests/gutconfig.json -gtest=res://tests/scenario/brennock/test_brennock.gd &
	runs+=($!)
done
status=0
for run in "${runs[@]}"; do
	wait "$run" || status=1
done
exit $status
