#!/usr/bin/env bash
# Plays every route on several seeds, a few runs at a time, and fails if one of them gets stuck.
# Nothing hurts the bot here: a lost fight says something about balance, not about dead ends.
#   tests/fullrun/all.sh [seed...]      seeds 1 to 5 if none are given, which takes some hours
# RUNS sets how many play at once, one for each processor if it is not given.
set -uo pipefail
here="$(dirname "${BASH_SOURCE[0]}")"
source "$here/../../tools/ci/lib.sh"
[[ $# -gt 0 ]] || set -- 1 2 3 4 5
names=()
for seed in "$@"; do
	for route in paper river signal under air; do
		names+=("${route}_$seed")
	done
done
export here
printf '%s\n' "${names[@]}" | xargs -P "${RUNS:-$(nproc)}" -I{} bash -c '
	"$here/run.sh" "--route=${1%_*}" "--seed=${1#*_}" --unhurt=yes >/dev/null 2>&1' _ {}
status=$?
for name in "${names[@]}"; do
	echo "$name: $(tail -n 1 "$BUILD/fullrun-$name.log")"
done
exit $((status != 0))
