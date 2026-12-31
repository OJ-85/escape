#!/usr/bin/env bash
# Blender's wheels require CPython 3.13. The game and CI do not import them.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
here="$root/tools/artrender"
venv="$root/.tools/artrender"
if ! cmp -s "$venv/.requirements" "$here/requirements.txt"; then
    python3.13 -m venv --without-pip "$venv"
    python3 -m pip --python "$venv/bin/python" install --disable-pip-version-check -r "$here/requirements.txt"
    cp "$here/requirements.txt" "$venv/.requirements"
fi
export PYTHONPATH="$root/tools/artgen:$here" PYTHONDONTWRITEBYTECODE=1 OPENBLAS_NUM_THREADS=1
exec "$venv/bin/python" "$here/render.py" "$@"
