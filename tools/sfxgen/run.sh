#!/usr/bin/env bash
# Regenerates the sounds and music. Needs Python 3.12 and ffmpeg with libvorbis.
# NumPy goes into an environment of its own, because the checks do not need it.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
venv=.tools/sfxgen
if [[ ! -x "$venv/bin/python" ]]; then
	python3 -m venv "$venv"
	"$venv/bin/pip" install --quiet -r tools/sfxgen/requirements.txt
fi
"$venv/bin/python" tools/sfxgen/generate.py "$@"
