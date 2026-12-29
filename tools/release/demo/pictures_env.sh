# Sourced by the scripts that draw pictures. Sets PICTURES to a Python with Pillow, which the rest of the project does not need.
# shellcheck shell=bash
venv="$ROOT/.tools/store_kit"
if [[ ! -x "$venv/bin/python" ]]; then
	python3 -m venv "$venv"
	"$venv/bin/pip" install --quiet --disable-pip-version-check -r "$ROOT/tools/release/demo/requirements.txt"
fi
PICTURES="$venv/bin/python"
