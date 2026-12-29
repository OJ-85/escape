#!/usr/bin/env bash
# Films every shot of the trailer and cuts it: build/store/trailer.mp4.
#   trailer.sh           films first, which takes long
#   trailer.sh --cut     cuts what is in build/capture already
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../../ci/lib.sh"
here="$ROOT/tools/release/demo/capture"
source "$here/../pictures_env.sh"
mkdir -p "$BUILD/capture/fonts" "$BUILD/store"
touch "$BUILD/store/.gdignore"
if [[ "${1:-}" != --cut ]]; then
	mapfile -t shots < <(python3 -c 'import json, sys; print("\n".join(sorted({clip["shot"] for clip in json.load(open(sys.argv[1]))["clips"]})))' "$here/trailer.json")
	"$here/film.sh" film "${shots[@]}"
fi
godot_strict trailer-fonts --headless --path . -s "$here/export_fonts.gd" -- "$BUILD/capture/fonts"
PYTHONDONTWRITEBYTECODE=1 "$PICTURES" "$here/trailer.py" "$BUILD/capture" "$BUILD/capture/fonts" "$BUILD/store/trailer.mp4"
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,sample_rate -show_entries format=duration,bit_rate \
	-of default=noprint_wrappers=1 "$BUILD/store/trailer.mp4"
