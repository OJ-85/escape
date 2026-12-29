#!/usr/bin/env bash
# Plays the demo from a new game to its end, out of the exported pack. Build it first.
#   tools/release/demo/bot.sh [--unhurt=yes] [seed...]      seeds 1 2 3 if none are given
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../ci/lib.sh"
pack="$BUILD/demo/test.pck"
[[ -s "$pack" ]] || { echo "Run tools/release/demo/build.sh first." >&2; exit 1; }
seeds=() options=()
for argument in "$@"; do
	case "$argument" in
	--*) options+=("$argument") ;;
	*) seeds+=("$argument") ;;
	esac
done
[[ ${#seeds[@]} -gt 0 ]] || seeds=(1 2 3)
mkdir -p "$BUILD/empty" "$BUILD/demo/bot"
# In an empty folder, so that nothing but the pack can be loaded.
cd "$BUILD/empty" || exit 1
runs=()
for seed in "${seeds[@]}"; do
	GODOT_TIMEOUT="${GODOT_TIMEOUT:-1500}" godot_strict "demo-bot-$seed" --headless --main-pack "$pack" \
		--fixed-fps 60 res://tools/release/demo/demo_playthrough.tscn -- "--seed=$seed" \
		"--out=$BUILD/demo/bot/seed_$seed.csv" "${options[@]}" >/dev/null 2>&1 &
	runs+=($!)
done
status=0
for run in "${runs[@]}"; do
	wait "$run" || status=1
done
for seed in "${seeds[@]}"; do
	echo "seed $seed: $(grep -E '^(PASSED|FAILED)' "$BUILD/demo-bot-$seed.log" || echo 'no result')"
	cat "$BUILD/demo-bot-$seed.log.problems" 2>/dev/null
done
exit $status
