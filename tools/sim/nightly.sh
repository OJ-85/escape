#!/usr/bin/env bash
# The nightly balance simulation: 100 days on each of three seeds, side by side.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
pids=() status=0
for seed in 1 2 3; do
	tools/sim/run.sh --days=100 "--seed=$seed" &
	pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
exit $status
