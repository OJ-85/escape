#!/usr/bin/env bash
# Runs the bot outside the test suite.
#   tools/bot/run.sh play  <scenario.json>                    headless, as fast as possible
#   tools/bot/run.sh watch <scenario.json>                    in a window, at normal speed
#   tools/bot/run.sh probe <sandbox> [frames] [median_ms]     measures frames with rendering
set -euo pipefail
usage() {
	grep '^#  ' "${BASH_SOURCE[0]}" >&2
	exit 2
}
[[ $# -ge 2 ]] || usage
mode="$1" subject="$2"
[[ ! -f "$subject" ]] || subject="$(realpath "$subject")"
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"
scene=res://tools/bot/play.tscn

# Godot keeps running with an empty scene when a script does not compile, so there is a limit.
GODOT_TIMEOUT="${GODOT_TIMEOUT:-300}"

case "$mode" in
play) godot_strict "bot-$(basename "$subject" .json)" --headless --path . --fixed-fps 60 "$scene" -- "--scenario=$subject" ;;
watch) "$GODOT" --path . "$scene" -- "--scenario=$subject" ;;
probe)
	display=()
	[[ -n "${DISPLAY:-}" ]] || display=(xvfb-run -a -s "-screen 0 1920x1080x24")
	limit=()
	[[ -z "${4:-}" ]] || limit=("--median-ms=$4")
	timeout "$GODOT_TIMEOUT" "${display[@]}" "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy \
		--disable-vsync --fixed-fps 60 --resolution 1920x1080 "$scene" -- \
		"--probe=$subject" "--frames=${3:-300}" "${limit[@]}"
	;;
*) usage ;;
esac
