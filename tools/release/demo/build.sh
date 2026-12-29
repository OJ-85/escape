#!/usr/bin/env bash
# Builds the demo: the first region and nothing of the later acts.
#   tools/release/demo/build.sh [linux] [windows]      both if none is named
# Afterwards build/demo/ has one folder for each platform, and test.pck for bot.sh.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../ci/lib.sh"
here="$ROOT/tools/release/demo"
demo="$BUILD/demo"
# Hidden, or the import of the real project trips over a second project below it.
copy="$BUILD/.demo"
platforms=("$@")
[[ ${#platforms[@]} -gt 0 ]] || platforms=(linux windows)

"$ROOT/tools/get_godot.sh" --templates
[[ -d "$ROOT/.godot/imported" ]] || { echo "Run 'make import' first." >&2; exit 1; }
rm -rf "$demo" "$copy"
mkdir -p "$demo"
PYTHONDONTWRITEBYTECODE=1 python3 "$here/stage.py" "$ROOT" "$copy"

# BUILD points at the real project, so the logs are with all others.
godot_strict demo-import --headless --path "$copy" --import
exports=()
for platform in "${platforms[@]}"; do
	case "$platform" in
	linux) preset="Linux" file="escape-demo.x86_64" ;;
	windows) preset="Windows" file="escape-demo.exe" ;;
	*)
		echo "Unknown platform: $platform" >&2
		exit 2
		;;
	esac
	mkdir -p "$demo/$platform"
	godot_strict "demo-$platform" --headless --path "$copy" --export-release "$preset" "$demo/$platform/$file"
done

# The same content with the bot in it. Players do not get this one.
sed -i 's#tests/\*, tools/\*, docs/\*#docs/*#' "$copy/export_presets.cfg"
godot_strict demo-test-pack --headless --path "$copy" --export-pack "Linux" "$demo/test.pck"

mkdir -p "$BUILD/empty"
for pack in "$demo"/*/escape-demo.pck; do
	(cd "$BUILD/empty" && godot_strict demo-pack --headless --main-pack "$pack" -s "$here/check_demo_pack.gd")
	grep -q 'DEMO PACK OK' "$BUILD/demo-pack.log"
done

if [[ -d "$demo/linux" ]]; then
	log="$BUILD/demo-smoke.log"
	XDG_DATA_HOME="$BUILD/home/demo-smoke" timeout 120 xvfb-run -a "$demo/linux/escape-demo.x86_64" \
		--rendering-driver opengl3 --audio-driver Dummy -- --smoke-test >"$log" 2>&1 || {
		cat "$log"
		echo "The demo did not start cleanly" >&2
		exit 1
	}
	grep 'SMOKE TEST OK' "$log"
	! grep -E 'ERROR:' "$log"
fi
du -sh "$demo"/*/ "$demo/test.pck"
