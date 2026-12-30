#!/usr/bin/env bash
# Sends build/steam to the private branch named in steam.json, with Valve's steamcmd.
#   tools/release/steam/upload.sh <steam account>             a rehearsal, nothing is uploaded
#   tools/release/steam/upload.sh <steam account> --upload    the real thing
# steamcmd asks for the password and the Steam Guard code itself. They are never stored here.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
account="${1:-}"
mode=preview
[[ "${2:-}" == --upload ]] && mode=upload
if [[ -z "$account" || "$account" == --* ]]; then
	echo "Usage: tools/release/steam/upload.sh <steam account> [--upload]" >&2
	exit 2
fi
script="$(PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tools/release/steam/upload_files.py" "$ROOT/build/steam" "$mode")"
steamcmd="${STEAMCMD:-steamcmd}"
if ! command -v "$steamcmd" >/dev/null; then
	echo "steamcmd is missing. Install it, or set STEAMCMD to its path." >&2
	exit 1
fi
"$steamcmd" +login "$account" +run_app_build "$script" +quit
