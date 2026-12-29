#!/usr/bin/env bash
# Renders every golden case under a virtual display and compares it with its baseline.
#   tests/golden/_harness/run.sh [feature]      GOLDEN_UPDATE=1 accepts the new images
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../../tools/ci/lib.sh"

export LIBGL_ALWAYS_SOFTWARE=1
rm -rf "$BUILD/golden"
mkdir -p "$BUILD/golden"
log="$BUILD/golden.log"
args=()
[[ -z "${1:-}" ]] || args+=("--feature=$1")
[[ -z "${GOLDEN_UPDATE:-}" ]] || args+=("--update")

# Godot keeps running with an empty scene when the runner itself does not compile.
godot_strict golden-check --headless --path . --check-only \
	-s res://tests/golden/_harness/golden_runner.gd || exit 1

XDG_DATA_HOME="$BUILD/home/golden" timeout "${GODOT_TIMEOUT:-600}" xvfb-run -a -s "-screen 0 640x360x24" \
	"$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 320x180 \
	res://tests/golden/_harness/golden_runner.tscn -- "${args[@]}" >"$log" 2>&1
status=$?
cat "$log"
if grep -qE '(SCRIPT |SHADER |USER )?ERROR:' "$log"; then
	echo "Errors above must be fixed." >&2
	exit 1
fi
exit $status
