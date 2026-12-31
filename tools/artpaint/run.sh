#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../.." && pwd)"
venv="$root/.tools/artpaint"
if ! cmp -s "$here/requirements.txt" "$venv/.requirements"; then
    python3 -m venv "$venv"
    "$venv/bin/pip" install --quiet --disable-pip-version-check -r "$here/requirements.txt"
    cp "$here/requirements.txt" "$venv/.requirements"
fi
export PYTHONPATH="$root/tools/artgen:$here" PYTHONDONTWRITEBYTECODE=1 OPENBLAS_NUM_THREADS=1
exec "$venv/bin/python" "$here/paint.py" "$@"
