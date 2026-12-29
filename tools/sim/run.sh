#!/usr/bin/env bash
# Plays many game days headless and writes one CSV row for each.
#   tools/sim/run.sh [--days=100] [--seed=1] [--skill=0.5] [--models=a,b] [--sandbox=name] [--out=file.csv]
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
mkdir -p "$BUILD/sim"
seed=1 out=""
for argument in "$@"; do
	case "$argument" in
	--seed=*) seed="${argument#--seed=}" ;;
	--out=*) out="$(realpath -m "${argument#--out=}")" ;;
	esac
done
GODOT_TIMEOUT="${GODOT_TIMEOUT:-1800}" godot_strict "sim-$seed" --headless --path . --fixed-fps 60 \
	res://tools/sim/sim_runner.tscn -- "$@" "--out=${out:-$BUILD/sim/seed_$seed.csv}"
