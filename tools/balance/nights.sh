#!/usr/bin/env bash
# Plays nights at home in the real regions, one process for each, and prints how many are survived.
#   tools/balance/nights.sh [--modes="story standard harsh"] [--nights="act1_early ..."] [--seeds="1 2 3"]
#                           [--skill=0.6] [--jobs=4] [--out=file.csv]
# The nights and what the defender has are in content/balance/nights.json. A night takes one to
# three minutes, so 54 of them take about half an hour on four cores.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
modes="story standard harsh" seeds="1 2 3" skill=0.6 jobs="$(nproc)" out="$BUILD/balance/nights.csv"
nights="$(python3 -c 'import json; print(*json.load(open("content/balance/nights.json")))')"
for argument in "$@"; do
	name="${argument%%=*}" value="${argument#*=}"
	case "$name" in
	--modes) modes="$value" ;;
	--nights) nights="$value" ;;
	--seeds) seeds="$value" ;;
	--skill) skill="$value" ;;
	--jobs) jobs="$value" ;;
	--out) out="$value" ;;
	*) echo "Unknown option $argument" >&2 && exit 2 ;;
	esac
done
mkdir -p "$(dirname "$out")" "$BUILD/balance/logs"
rm -f "$BUILD"/balance/logs/*
play() { # night mode seed skill
	local name="$1_$2_$3" home
	home="$(mktemp -d)"
	XDG_DATA_HOME="$home" timeout 420 "$GODOT" --headless --path . --fixed-fps 60 \
		res://tools/balance/night_probe.tscn -- "--night=$1" "--mode=$2" "--seed=$3" "--skill=$4" \
		>"$BUILD/balance/logs/$name.log" 2>&1
	rm -rf "$home"
	grep '^NIGHT,' "$BUILD/balance/logs/$name.log" | cut -d, -f2- || echo "$name gave no result" >&2
}
export -f play
{
	echo "night,mode,seed,skill,damage_taken,budget,units,survived,kills,least_health,damage,medicine_left,hour,hurt_by"
	for seed in $seeds; do for night in $nights; do for mode in $modes; do
		echo "$night $mode $seed $skill"
	done; done; done | xargs -P "$jobs" -L 1 bash -c 'play "$@"' _
} >"$out"
python3 tools/balance/summary.py nights "$out"
