#!/usr/bin/env bash
# Renders every golden case under a virtual display and compares it with its baseline.
#   tests/golden/_harness/run.sh [feature]      GOLDEN_UPDATE=1 accepts the new images
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../../tools/ci/lib.sh"

# One run over all cases does not fit in the time limit, so they are split into parts, and the
# limit holds for each. In CI every part has a machine of its own, which sets GOLDEN_PART to
# "2/4" for the second of four. Without it the parts run here, one after the other: side by
# side they slow each other down, and then the checks of drawing time fail.
# When a part comes near the limit, raise the number here and in .github/workflows/ci.yml.
PARTS=4

export LIBGL_ALWAYS_SOFTWARE=1
rm -rf "$BUILD/golden"
mkdir -p "$BUILD/golden"
args=()
if [[ -n "${1:-}" ]]; then
	args+=("--feature=$1")
	PARTS=1
	GOLDEN_PART=""
fi
[[ -z "${GOLDEN_UPDATE:-}" ]] || args+=("--update")

# Godot keeps running with an empty scene when the runner itself does not compile.
godot_strict golden-check --headless --path . --check-only \
	-s res://tests/golden/_harness/golden_runner.gd || exit 1

run_part() { # number, from 1
	local log="$BUILD/golden_part_$1.log" status=0 start=$SECONDS
	XDG_DATA_HOME="$BUILD/home/golden" timeout "${GODOT_TIMEOUT:-600}" xvfb-run -a -s "-screen 0 640x360x24" \
		"$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 320x180 \
		res://tests/golden/_harness/golden_runner.tscn -- "--part=$1" "--parts=$PARTS" "${args[@]}" \
		>"$log" 2>&1 || status=$?
	cat "$log"
	echo "Part $1 of $PARTS took $((SECONDS - start))s and ended with status $status"
	if grep -qE '(SCRIPT |SHADER |USER )?ERROR:' "$log"; then
		echo "Errors above must be fixed." >&2
		return 1
	fi
	return $status
}

if [[ -n "${GOLDEN_PART:-}" ]]; then
	# A part without a machine would be left out, and nobody would notice.
	for ((part = 1; part <= PARTS; part++)); do
		if ! grep -qF "golden_part: $part/$PARTS" .github/workflows/ci.yml; then
			echo "No machine in .github/workflows/ci.yml runs part $part/$PARTS." >&2
			exit 1
		fi
	done
	if [[ ! "$GOLDEN_PART" =~ ^[1-9][0-9]*/$PARTS$ ]]; then
		echo "GOLDEN_PART is $GOLDEN_PART, but there are $PARTS parts." >&2
		exit 1
	fi
	run_part "${GOLDEN_PART%/*}"
	exit
fi

failed=0
for ((part = 1; part <= PARTS; part++)); do
	run_part "$part" || failed=1
done
exit $failed
