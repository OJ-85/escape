#!/usr/bin/env bash
# Looks at every screen in every translation and fails where a text has no room.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
status=0
for about in content/text/*/language.json; do
	[[ -e $about ]] || continue
	language="$(basename "$(dirname "$about")")"
	echo "=== $language"
	LOC_LANGUAGE="$language" FEATURE=loc tools/ci/run_all.sh scenario || status=1
done
exit $status
