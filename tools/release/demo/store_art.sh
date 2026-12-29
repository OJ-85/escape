#!/usr/bin/env bash
# Puts the store kit together in build/store from what capture/film.sh made, and checks it.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../ci/lib.sh"
here="$ROOT/tools/release/demo"
source "$here/pictures_env.sh"
shots="$BUILD/capture"
out="$BUILD/store"
mkdir -p "$shots/fonts" "$out/screenshots"
touch "$out/.gdignore"
godot_strict store-fonts --headless --path . -s "$here/capture/export_fonts.gd" -- "$shots/fonts"
"$PICTURES" "$here/store_art.py" make "$shots/key_wide.png" "$shots/key_tall.png" "$shots/fonts" "$out"
number=1
for shot in plaza_fight rain_torch petrol_bomb roof_run home_camera church_talk escape_board den_mother town_dusk; do
	cp "$shots/$shot.png" "$out/screenshots/$(printf %02d "$number")_$shot.png"
	number=$((number + 1))
done
"$PICTURES" "$here/store_art.py" check "$out"
