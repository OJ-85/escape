#!/usr/bin/env bash
# Runs the art generator in its own Python environment, which it creates on first use.
#   tools/artgen/run.sh [--out DIR] [--only TEXT] [--check] [--sheet FILE]
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
here="$root/tools/artgen"
venv="$root/.tools/artgen"

if ! cmp -s "$here/requirements.txt" "$venv/.requirements"; then
	python3 -m venv "$venv"
	"$venv/bin/pip" install --quiet --disable-pip-version-check -r "$here/requirements.txt"
	cp "$here/requirements.txt" "$venv/.requirements"
fi

cd "$root"
# One thread per process: the generator already runs one process per core.
OPENBLAS_NUM_THREADS=1 PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$here" "$venv/bin/python" -m artgen "$@"
