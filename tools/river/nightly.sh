#!/usr/bin/env bash
# Sends two test pilots down the river, six nights side by side. A careful one has to arrive with
# 25 to 90 % of the hull on average, and one at full ahead all the way has to lose the boat.
#   tools/river/nightly.sh [seeds seeds]      two lists such as 1,2 3,4
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
[[ $# -gt 0 ]] || set -- 1,2 3,4
status=0 runs=()
for night in storm blackout paid; do
	for seeds in "$@"; do
		RIVER_NIGHTS="$night" RIVER_SEEDS="$seeds" LOG_FILTER=outside_tests \
			godot_strict "river_nightly_${night}_$seeds" \
			--headless --path . --fixed-fps 60 -s res://addons/gut/gut_cmdln.gd \
			-gconfig=res://tests/gutconfig.json \
			-gtest=res://tests/scenario/river/test_river_balance.gd >/dev/null 2>&1 &
		runs+=($!)
	done
done
for run in "${runs[@]}"; do wait "$run" || status=1; done
for seeds in "$@"; do grep -h "RIVER" "$BUILD"/river_nightly_*_"$seeds".log; done
exit $status
