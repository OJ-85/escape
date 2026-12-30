#!/usr/bin/env bash
# Plays Act 1 from a new game to its end, headless, and writes one CSV row for each day.
#   tools/playthrough/run.sh [--seed=1] [--skill=0.6] [--mode=standard] [--out=file.csv]
# Several may run side by side with different seeds or difficulties.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
mkdir -p "$BUILD/playthrough"
seed=1 out="" run="" rest=()
for argument in "$@"; do
	case "$argument" in
	--seed=*) seed="${argument#--seed=}" ;;
	--out=*) out="$(realpath -m "${argument#--out=}")" ;;
	--mode=*) [[ "$argument" == --mode=standard ]] || run="${argument#--mode=}_"; rest+=("$argument") ;;
	*) rest+=("$argument") ;;
	esac
done
GODOT_TIMEOUT="${GODOT_TIMEOUT:-1500}" godot_strict "playthrough-$run$seed" --headless --path . --fixed-fps 60 \
	res://tools/playthrough/playthrough.tscn -- "--seed=$seed" "${rest[@]}" \
	"--out=${out:-$BUILD/playthrough/${run}seed_$seed.csv}"
