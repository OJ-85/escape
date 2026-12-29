#!/usr/bin/env bash
# Walks through every region and into growing crowds, and fails when frames, memory or the number
# of things drawn got clearly worse than recorded in expected.json.
#   tools/benchmark/nightly.sh             compare
#   tools/benchmark/nightly.sh --update    record the results of this machine as the expectation
set -uo pipefail
if [[ -z "${DISPLAY:-}" ]]; then
	exec xvfb-run -a -s "-screen 0 1920x1080x24" "$0" "$@"
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/../ci/lib.sh"
export GODOT_TIMEOUT=900
status=0
rm -rf "$BUILD"/home/benchmark_*

# Alone, because anything beside it would show up in the times. With a fixed frame rate Godot
# never waits, so the time between two frames is the work in them.
godot_strict benchmark_times --headless --path . --fixed-fps 60 -- --benchmark || status=1

# The software driver of a machine without graphics cannot switch V-Sync off.
without_vsync() { # log
	grep -v "Could not set V-Sync mode" "$1"
}

# Counting what is drawn needs a picture, but no speed.
runs=()
for region in content/regions/*.json; do
	name="$(basename "$region" .json)"
	LOG_FILTER=without_vsync godot_strict "benchmark_draws_$name" --path . --fixed-fps 60 --audio-driver Dummy \
		--rendering-driver opengl3 --resolution 1920x1080 -- "--benchmark=$name,draws" >/dev/null &
	runs+=($!)
done
for run in "${runs[@]}"; do
	wait "$run" || status=1
done
mapfile -t results < <(find "$BUILD"/home/benchmark_* -name 'benchmark_*.json' | sort)
python3 "$here/compare.py" "$@" "${results[@]}" || status=1
exit $status
