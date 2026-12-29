#!/usr/bin/env bash
# Plays Act 1 on several seeds side by side and fails if one of them gets stuck.
# Nothing hurts the bot here: a lost fight says something about balance, not about dead ends.
#   tools/playthrough/nightly.sh [seed...]      seeds 1 2 3 if none are given
set -uo pipefail
here="$(dirname "${BASH_SOURCE[0]}")"
source "$here/../ci/lib.sh"
[[ $# -gt 0 ]] || set -- 1 2 3
runs=()
for seed in "$@"; do
	"$here/run.sh" "--seed=$seed" --unhurt=yes >/dev/null 2>&1 &
	runs+=($!)
done
status=0
for run in "${runs[@]}"; do
	wait "$run" || status=1
done
for seed in "$@"; do
	echo "seed $seed: $(tail -n 1 "$BUILD/playthrough-$seed.log")"
done
exit $status
