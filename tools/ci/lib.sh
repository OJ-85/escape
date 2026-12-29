# Shared by the scripts in tools/ci. Source it; do not run it.
# shellcheck shell=bash
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
GODOT="${GODOT:-$ROOT/.tools/godot/godot}"
PATH="$ROOT/.tools/venv/bin:$PATH"
BUILD="$ROOT/build"
mkdir -p "$BUILD"
export ROOT GODOT PATH BUILD

if [[ ! -x "$GODOT" ]]; then
	echo "Godot is missing at $GODOT. Run 'make setup' first." >&2
	exit 1
fi

# Runs Godot, shows its output, and fails on a bad exit code or on any engine or
# script error or warning in the log. Godot often exits 0 after a script error.
# user:// points into build/home, so tests never touch real saves or each other's.
godot_strict() { # log_name args...
	local log="$BUILD/$1.log" status=0
	shift
	XDG_DATA_HOME="$BUILD/home/$(basename "$log" .log)" timeout "${GODOT_TIMEOUT:-600}" "$GODOT" "$@" >"$log" 2>&1 || status=$?
	# Drops the editor's coloured progress lines, which bury the useful output.
	grep -vE $'^(\\x1b|\\[ *[0-9]+%)' "$log" || true
	if [[ $status -ne 0 ]]; then
		echo "Godot exited with status $status" >&2
		return 1
	fi
	if "${LOG_FILTER:-cat}" "$log" | grep -E '^[[:space:]]*(SCRIPT |USER |SHADER )?(ERROR|WARNING):|Parse Error' >"$log.problems"; then
		echo "Errors or warnings above must be fixed ($(wc -l <"$log.problems") found)." >&2
		return 1
	fi
}

# GUT judges errors raised inside a test, where some are expected. This leaves what it
# cannot see: errors at start-up, scripts that do not compile and errors on the way out.
outside_tests() { # log
	awk '/^res:\/\/tests\// { inside = 1 } /Run Summary/ { inside = 0 } !inside || /Parse Error/' "$1"
}

# The project's own GDScript files, without vendored addons.
own_scripts() {
	find game tools tests -name '*.gd' -not -path '*/.*' | sort
}
