#!/usr/bin/env bash
# Makes the achievements table, the badges, the presence texts and the cloud settings for Steamworks.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../ci/lib.sh"
source "$ROOT/tools/release/demo/pictures_env.sh"
out="$BUILD/steam/kit"
rm -rf "$out"
mkdir -p "$out"
touch "$BUILD/steam/.gdignore"
PYTHONDONTWRITEBYTECODE=1 "$PICTURES" "$ROOT/tools/release/steam/kit.py" "$out"
