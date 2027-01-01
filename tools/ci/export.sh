#!/usr/bin/env bash
# Builds a release export into build/<platform>/ and checks that it is usable.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

case "${1:-}" in
linux) preset="Linux" out="build/linux/escape.x86_64" ;;
windows) preset="Windows" out="build/windows/escape.exe" ;;
web) preset="Web" out="build/web/index.html" ;;
*)
	echo "Usage: tools/ci/export.sh linux|windows|web" >&2
	exit 2
	;;
esac

tools/get_godot.sh --templates
rm -rf "$(dirname "$out")"
mkdir -p "$(dirname "$out")"
godot_strict "export-$1" --headless --path . --export-release "$preset" "$out"
[[ -s "$out" ]] || { echo "Export produced no file at $out" >&2; exit 1; }

if [[ "$1" == web ]]; then
	python3 tools/artpaint/web_scenery.py "${out%.*}.pck"
fi

# The export converts what it packs, so look at the packed locations and not at the project's.
# Runs in an empty folder, where nothing but the pack can be loaded.
mkdir -p "$BUILD/empty"
(cd "$BUILD/empty" && godot_strict "pack-$1" --headless --main-pack "$ROOT/${out%.*}.pck" -s "$ROOT/tools/ci/check_pack.gd")
grep -q 'PACK OK' "$BUILD/pack-$1.log"

if [[ "$1" == web ]]; then
	python3 tools/web/pack.py "$(dirname "$out")"
fi

if [[ "$1" == linux ]]; then
	# The build must start, reach its first screen and quit cleanly.
	log="$BUILD/smoke-linux.log"
	timeout 120 xvfb-run -a "$out" --rendering-driver opengl3 --audio-driver Dummy -- --smoke-test >"$log" 2>&1 || {
		cat "$log"
		echo "The Linux build did not start cleanly" >&2
		exit 1
	}
	cat "$log"
	grep -q 'SMOKE TEST OK' "$log"
	! grep -qE 'ERROR:' "$log"
fi
ls -la "$(dirname "$out")"
