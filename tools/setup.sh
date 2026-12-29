#!/usr/bin/env bash
# Prepares a fresh clone: engine, Python tools, virtual display, asset import.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

tools/get_godot.sh

if ! cmp -s tools/requirements.txt .tools/venv/.requirements; then
	python3 -m venv .tools/venv
	.tools/venv/bin/pip install --quiet --disable-pip-version-check -r tools/requirements.txt
	cp tools/requirements.txt .tools/venv/.requirements
fi

# Golden screenshots need a virtual display and software OpenGL.
if ! command -v xvfb-run >/dev/null || ! ldconfig -p | grep -q libGLX_mesa; then
	sudo=""
	[[ "$(id -u)" == 0 ]] || sudo="sudo"
	$sudo apt-get update -qq
	$sudo apt-get install -y -qq xvfb xauth libgl1-mesa-dri libglx-mesa0 >/dev/null
fi

tools/ci/run_all.sh import
