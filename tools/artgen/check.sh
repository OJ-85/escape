#!/usr/bin/env bash
# Part of `make validate`: the committed art must be exactly what the generator makes.
# Drawing everything keeps every core busy, so a result that passed is remembered until the
# generator or the art changes.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
stamp=".tools/artgen/.checked"
state="$(find tools/artgen assets/generated/sprites assets/manifest/art.json docs/style/sheet.png \
	-type f -not -name '*.pyc' -print0 | sort -z | xargs -0 sha256sum | sha256sum)"

if [[ -f "$stamp" && "$(<"$stamp")" == "$state" ]]; then
	echo "Art: unchanged since it last passed"
	exit 0
fi
tools/artgen/run.sh --check
echo "$state" >"$stamp"
