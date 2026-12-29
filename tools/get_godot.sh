#!/usr/bin/env bash
# Installs the pinned Godot build into .tools/godot, verified by checksum.
#   tools/get_godot.sh              engine only (67 MB download)
#   tools/get_godot.sh --templates  engine plus Linux, Windows and web export templates (1.3 GB download)
set -euo pipefail

VERSION="4.8"
CHANNEL="stable"
ENGINE_SHA512="3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b"
TEMPLATES_SHA512="1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"

# Names the set that is unpacked below, so an older install without the web templates is renewed.
TEMPLATES_WANTED="$TEMPLATES_SHA512 web"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/.tools/godot"
BASE_URL="https://github.com/godotengine/godot/releases/download/$VERSION-$CHANNEL"
# "._sc_" beside the binary makes Godot self-contained, so templates and editor
# settings stay inside .tools instead of the user's home directory.
TEMPLATE_DIR="$DEST/editor_data/export_templates/$VERSION.$CHANNEL"
STAMP="$DEST/.version"

if [[ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]]; then
	echo "get_godot.sh supports Linux x86_64 only. Install Godot $VERSION-$CHANNEL yourself and set GODOT=/path/to/godot." >&2
	exit 1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fetch() { # name sha512
	echo "Downloading $1"
	curl -fL --retry 4 --retry-delay 2 --silent --show-error -o "$TMP/$1" "$BASE_URL/$1"
	echo "$2  $TMP/$1" | sha512sum --check --quiet
}

if [[ ! -x "$DEST/godot" || "$(cat "$STAMP" 2>/dev/null)" != "$ENGINE_SHA512" ]]; then
	name="Godot_v$VERSION-${CHANNEL}_linux.x86_64"
	fetch "$name.zip" "$ENGINE_SHA512"
	unzip -qo "$TMP/$name.zip" -d "$TMP"
	mkdir -p "$DEST"
	mv "$TMP/$name" "$DEST/godot"
	chmod +x "$DEST/godot"
	touch "$DEST/._sc_"
	echo "$ENGINE_SHA512" > "$STAMP"
fi

if [[ "${1:-}" == "--templates" && "$(cat "$TEMPLATE_DIR/.sha512" 2>/dev/null)" != "$TEMPLATES_WANTED" ]]; then
	name="Godot_v$VERSION-${CHANNEL}_export_templates.tpz"
	fetch "$name" "$TEMPLATES_SHA512"
	mkdir -p "$TEMPLATE_DIR"
	unzip -qoj "$TMP/$name" \
		templates/version.txt \
		templates/linux_debug.x86_64 templates/linux_release.x86_64 \
		templates/windows_debug_x86_64.exe templates/windows_release_x86_64.exe \
		templates/web_nothreads_debug.zip templates/web_nothreads_release.zip \
		-d "$TEMPLATE_DIR"
	echo "$TEMPLATES_WANTED" > "$TEMPLATE_DIR/.sha512"
fi

echo "Godot $("$DEST/godot" --headless --version) is ready in .tools/godot"
