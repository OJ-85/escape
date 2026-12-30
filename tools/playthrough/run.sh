#!/usr/bin/env bash
# Plays Act 1 from a new game to its end, headless, and writes one CSV row for each day.
#   tools/playthrough/run.sh [--seed=1] [--skill=0.6] [--mode=standard] [--out=file.csv]
#     [--settings=setting.a=true,setting.b=0.5]
# Two of them may run side by side with different seeds, or with a different PLAYTHROUGH_NAME.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
mkdir -p "$BUILD/playthrough"
seed=1 out="" rest=()
for argument in "$@"; do
	case "$argument" in
	--seed=*) seed="${argument#--seed=}" ;;
	--out=*) out="$(realpath -m "${argument#--out=}")" ;;
	*) rest+=("$argument") ;;
	esac
done
name="${PLAYTHROUGH_NAME:-$seed}"
GODOT_TIMEOUT="${GODOT_TIMEOUT:-1500}" godot_strict "playthrough-$name" --headless --path . --fixed-fps 60 \
	res://tools/playthrough/playthrough.tscn -- "--seed=$seed" "${rest[@]}" \
	"--out=${out:-$BUILD/playthrough/seed_$name.csv}"
