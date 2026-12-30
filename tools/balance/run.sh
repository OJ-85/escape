#!/usr/bin/env bash
# Plays hundreds of whole runs on every difficulty as numbers, in a few seconds, and compares
# them with the bands in content/balance/targets.json.
#   tools/balance/run.sh [--runs=400] [--out=file.csv]
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
arguments=()
for argument in "$@"; do
	case "$argument" in
	--out=*) arguments+=("--out=$(realpath -m "${argument#--out=}")") ;;
	*) arguments+=("$argument") ;;
	esac
done
GODOT_TIMEOUT="${GODOT_TIMEOUT:-60}" godot_strict balance --headless --path . \
	res://tools/balance/balance_runner.tscn -- "${arguments[@]}"
