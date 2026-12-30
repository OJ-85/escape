#!/usr/bin/env bash
# Plays the whole game headless, from the first morning to an ending. See docs/features/fullrun.md.
#   tests/fullrun/run.sh [--seed=1] [--route=paper|river|signal|under|air] [--mode=standard]
#     [--skill=0.6] [--unhurt=yes] [--from=build/fullrun/paper_1/stacks.save]
# Runs with different seeds or routes may play side by side.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../tools/ci/lib.sh"
seed=1 route=paper rest=()
for argument in "$@"; do
	case "$argument" in
	--seed=*) seed="${argument#--seed=}" ;;
	--route=*) route="${argument#--route=}" ;;
	--from=*) rest+=("--from=$(realpath "${argument#--from=}")") ;;
	*) rest+=("$argument") ;;
	esac
done
name="${FULLRUN_NAME:-${route}_$seed}"
kept="$BUILD/fullrun/$name"
mkdir -p "$kept"
GODOT_TIMEOUT="${GODOT_TIMEOUT:-7200}" godot_strict "fullrun-$name" --headless --path . --fixed-fps 60 \
	res://tests/fullrun/full_run.tscn -- "--seed=$seed" "--route=$route" "${rest[@]}" \
	"--checkpoints=$kept" "--out=$kept/days.csv"
