#!/usr/bin/env bash
# Fetches the pinned GodotSteam library into .tools/godotsteam, verified by checksum.
# The repository does not hold it: it contains Valve's steam_api, and only Steam builds need it.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
VERSION=""
SHA256=""
URL=""
DEST="$ROOT/.tools/godotsteam"

if [[ -z "$SHA256" ]]; then
	echo "No release of GodotSteam is pinned yet. See docs/store/steam_upload.md." >&2
	exit 1
fi

if [[ "$(cat "$DEST/.sha256" 2>/dev/null)" != "$SHA256" ]]; then
	tmp="$(mktemp -d)"
	trap 'rm -rf "$tmp"' EXIT
	echo "Downloading GodotSteam $VERSION"
	curl -fL --retry 4 --retry-delay 2 --silent --show-error -o "$tmp/library.zip" "$URL"
	echo "$SHA256  $tmp/library.zip" | sha256sum --check --quiet
	rm -rf "$DEST"
	mkdir -p "$DEST"
	unzip -qo "$tmp/library.zip" -d "$DEST"
	echo "$SHA256" > "$DEST/.sha256"
fi
