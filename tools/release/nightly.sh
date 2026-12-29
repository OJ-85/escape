#!/usr/bin/env bash
# Builds the demo and plays the packed game from a new run to its end.
set -euo pipefail
here="$(dirname "${BASH_SOURCE[0]}")/demo"
"$here/build.sh" linux >/dev/null
"$here/bot.sh" --unhurt=yes 1
