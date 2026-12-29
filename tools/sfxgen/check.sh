#!/usr/bin/env bash
# Records music fades and loops offline and looks for clicks.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../ci/lib.sh"

out="$BUILD/fades"
rm -rf "$out"
mkdir -p "$out/project"
# The movie writer also saves a picture for every frame, as large as the project says. A copy
# of the project file with a tiny picture, beside links to the real folders, is far faster.
for item in .godot addons assets content game tools; do ln -s "$ROOT/$item" "$out/project/$item"; done
sed -E 's/^(window\/size\/viewport_(width|height))=.*/\1=64/' project.godot >"$out/project/project.godot"

# A lower frame rate would make the volume steps coarser than in the game, so it stays at 60.
XDG_DATA_HOME="$BUILD/home/fades" LIBGL_ALWAYS_SOFTWARE=1 timeout 120 \
	xvfb-run -a -s "-screen 0 64x64x24" "$GODOT" --path "$out/project" --rendering-driver opengl3 \
	--resolution 64x64 --write-movie "$out/fades.avi" --fixed-fps 60 --quit-after 1280 \
	res://tools/sfxgen/render_fades.tscn >"$out/log.txt" 2>&1
status=$?
rm -rf "$out/project"
if [[ $status -ne 0 ]] || grep -qE 'ERROR:' "$out/log.txt"; then
	cat "$out/log.txt"
	exit 1
fi
python3 tools/sfxgen/analyse_fades.py "$out/fades.avi"
