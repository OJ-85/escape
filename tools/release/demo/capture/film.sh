#!/usr/bin/env bash
# Films shots of the real game, or takes a screenshot of them, at 1920 by 1080.
#   film.sh film [shot...]      build/capture/<shot>.mp4
#   film.sh still [shot...]     build/capture/<shot>.png
# SIZE=3840x2160 makes larger ones. Without names, all in capture/shots/. Two run side by side; each needs a minute or more.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../../ci/lib.sh"
shots="$ROOT/tools/release/demo/capture/shots"
out="$BUILD/capture"
kind="${1:-}"
[[ "$kind" == film || "$kind" == still ]] || { sed -n '2,5p' "$0" >&2; exit 2; }
shift
names=("$@")
if [[ ${#names[@]} -eq 0 ]]; then
	for file in "$shots"/*.json; do names+=("$(basename "$file" .json)"); done
fi
mkdir -p "$out"
# Or the next import of the project takes these for assets.
touch "$out/.gdignore"
export LIBGL_ALWAYS_SOFTWARE=1
# The game itself always counts 60 steps a second.
FPS=30
[[ "$kind" == film ]] || FPS=60
SIZE="${SIZE:-1920x1080}"

take() { # shot
	local shot="$1" log="$BUILD/capture-$1.log" first last
	local options=("--shot=$shots/$shot.json") movie=()
	if [[ "$kind" == still ]]; then
		options+=("--still=$out/$shot.png")
		movie=(--audio-driver Dummy)
	else
		movie=(--write-movie "$out/$shot.avi")
	fi
	XDG_DATA_HOME="$BUILD/home/capture-$shot" timeout "${GODOT_TIMEOUT:-1500}" \
		xvfb-run -a -s "-screen 0 ${SIZE}x24" "$GODOT" --path . --rendering-driver opengl3 \
		--resolution "$SIZE" --fixed-fps "$FPS" "${movie[@]}" \
		res://tools/release/demo/capture/capture.tscn -- "${options[@]}" >"$log" 2>&1
	# What the engine says about leaving in the middle of a run does not matter.
	if ! grep -q 'SHOT ENDS' "$log" || sed '/SHOT ENDS/,$d' "$log" | grep -E '^(SCRIPT |USER )?ERROR:'; then
		echo "$shot FAILED, see $log"
		return 1
	fi
	grep 'player stopped' "$log"
	if [[ "$kind" == film ]]; then
		first="$(sed -n 's/^SHOT BEGINS //p' "$log")"
		last="$(sed -n 's/^SHOT ENDS //p' "$log")"
		ffmpeg -v error -y -i "$out/$shot.avi" -ss "$(bc -l <<<"$first/$FPS")" -t "$(bc -l <<<"($last-$first)/$FPS")" \
			-c:v libx264 -crf 14 -preset medium -pix_fmt yuv420p -c:a aac -b:a 256k "$out/$shot.mp4" || return 1
		rm -f "$out/$shot.avi"
	fi
	echo "$shot done"
}

status=0
for name in "${names[@]}"; do
	while [[ "$(jobs -rp | wc -l)" -ge "${JOBS:-2}" ]]; do wait -n || status=1; done
	take "$name" &
done
while [[ -n "$(jobs -rp)" ]]; do wait -n || status=1; done
exit $status
