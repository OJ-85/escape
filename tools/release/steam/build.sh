#!/usr/bin/env bash
# Builds the game for Steam into build/steam/linux and build/steam/windows and tests it.
#   tools/release/steam/build.sh
# Works without the numbers from Steamworks. Such a build runs, but never connects to Steam.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../ci/lib.sh"
here="$ROOT/tools/release/steam"
out="$BUILD/steam"
# Hidden, or the import of the real project trips over a second project below it.
copy="$BUILD/.steam"
version="$(git log -1 --format=%cd --date=format:%Y.%m.%d)-$(git rev-parse --short HEAD)"
[[ -z "$(git status --porcelain)" ]] || version="$version-changed"

"$ROOT/tools/get_godot.sh" --templates
"$here/get_godotsteam.sh"
[[ -d "$ROOT/.godot/imported" ]] || { echo "Run 'make import' first." >&2; exit 1; }
rm -rf "$out/linux" "$out/windows" "$copy"
mkdir -p "$out/linux" "$out/windows" "$BUILD/empty"
touch "$out/.gdignore"
addon="$(dirname "$(find "$ROOT/.tools/godotsteam" -name '*.gdextension' | head -1)")"
PYTHONDONTWRITEBYTECODE=1 python3 "$here/stage_steam.py" "$ROOT" "$copy" "$addon" "$version"

godot_strict steam-import --headless --path "$copy" --import
godot_strict steam-linux --headless --path "$copy" --export-release Linux "$out/linux/escape.x86_64" &
linux=$!
godot_strict steam-windows --headless --path "$copy" --export-release Windows "$out/windows/escape.exe"
wait "$linux"
echo "$version" > "$out/version.txt"

for platform in linux windows; do
	(cd "$BUILD/empty" && godot_strict "steam-pack-$platform" --headless --main-pack "$out/$platform/escape.pck" -s "$ROOT/tools/ci/check_pack.gd")
	grep -q 'PACK OK' "$BUILD/steam-pack-$platform.log"
done
godot_strict steam-library --headless --path "$copy" -s "$here/check_library.gd"
grep -q 'STEAM LIBRARY OK' "$BUILD/steam-library.log"
for file in linux/libsteam_api.so windows/steam_api64.dll; do
	[[ -s "$out/$file" ]] || { echo "The build lacks $file" >&2; exit 1; }
done

# Nobody runs Steam here, so this shows that the game starts all the same.
log="$BUILD/steam-smoke.log"
XDG_DATA_HOME="$BUILD/home/steam-smoke" timeout 120 xvfb-run -a "$out/linux/escape.x86_64" \
	--rendering-driver opengl3 --audio-driver Dummy -- --smoke-test --steam-app=480 >"$log" 2>&1 || {
	cat "$log"
	echo "The build for Steam did not start cleanly" >&2
	exit 1
}
grep 'SMOKE TEST OK' "$log"
grep 'Playing without Steam' "$log"
! grep -E 'ERROR:' "$log"
rm -rf "$copy"
echo "Built $version"
du -sh "$out/linux" "$out/windows"
