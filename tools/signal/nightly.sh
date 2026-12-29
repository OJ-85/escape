#!/usr/bin/env bash
# Plays the siege of the Signal route on every difficulty, two minutes for each seed. The bot has
# to hold the mast in more than half of the nights, and on harsh in one of them.
#   tools/signal/nightly.sh [seed...]      seeds 1 2 3 if none are given
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
[[ $# -gt 0 ]] || set -- 1 2 3
export GODOT_TIMEOUT=300
modes=(story standard harsh one_life)
declare -A held
for seed in "$@"; do
	runs=()
	for mode in "${modes[@]}"; do
		SIGNAL_MODES="$mode" SIGNAL_SEED="$seed" LOG_FILTER=outside_tests \
			godot_strict "signal_nightly_${mode}_$seed" \
			--headless --path . --fixed-fps 60 -s res://addons/gut/gut_cmdln.gd \
			-gconfig=res://tests/gutconfig.json -gtest=res://tests/scenario/signal/test_signal_siege.gd \
			-gunit_test_name=test_a_defender_holds >"$BUILD/signal_nightly_${mode}_$seed.out" 2>&1 &
		runs+=($!)
	done
	for index in "${!modes[@]}"; do
		wait "${runs[index]}" && held[${modes[index]}]=$((${held[${modes[index]}]:-0} + 1))
	done
	grep -hE "budget|kills" "$BUILD"/signal_nightly_*_"$seed".log
done
status=0
for mode in "${modes[@]}"; do
	wins=${held[$mode]:-0} needed=$(($# / 2 + 1))
	[[ "$mode" == harsh ]] && needed=1
	echo "$mode: held $wins of $# nights, needs $needed"
	[[ $wins -ge $needed ]] || status=1
done
exit $status
