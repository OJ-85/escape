#!/usr/bin/env bash
# Tests the map compiler, then validates every blueprint and compares it with its scene.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
export PYTHONDONTWRITEBYTECODE=1
status=0
python3 -m unittest discover -q -s tools/mapc -p 'test_*.py' || status=1
python3 tools/mapc/mapc.py --check || status=1
exit $status
