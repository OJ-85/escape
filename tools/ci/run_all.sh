#!/usr/bin/env bash
# The single entry point for checks, used by make and by continuous integration.
#   tools/ci/run_all.sh                  every pull request stage, in order
#   tools/ci/run_all.sh unit golden      only the named stages
#   FEATURE=player tools/ci/run_all.sh unit scenario golden   only one feature's tests
#
# Stages find their work by scanning folders, so features add files and never edit
# this script. See docs/contracts/checks.md.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
FEATURE="${FEATURE:-}"

stage_lint() {
	local files
	mapfile -t files < <(own_scripts)
	gdformat --check "${files[@]}" && gdlint "${files[@]}"
}

stage_import() {
	godot_strict import --headless --path . --import || return 1
	# Loads every script and scene, so warnings in files no test touches still fail.
	godot_strict compile --headless --path . res://tools/ci/compile_all.tscn
}

# Extra checks: tools/<tool>/check.sh and tools/validate/check_<feature>.py
stage_validate() {
	local failed=0 check
	for check in tools/*/check.sh; do
		[[ -e "$check" ]] || continue
		echo "-- $check"
		bash "$check" || failed=1
	done
	for check in tools/validate/check_*.py; do
		[[ -e "$check" ]] || continue
		echo "-- $check"
		python3 "$check" || failed=1
	done
	return $failed
}

run_gut() { # kind extra_args...
	local kind="$1" dir="tests/$1${FEATURE:+/$FEATURE}"
	shift
	if ! find "$dir" -name 'test_*.gd' 2>/dev/null | grep -q .; then
		echo "No $kind tests in $dir"
		[[ -n "$FEATURE" ]]
		return
	fi
	LOG_FILTER=outside_tests godot_strict "$kind" --headless --path . "$@" -s res://addons/gut/gut_cmdln.gd \
		-gconfig=res://tests/gutconfig.json -gdir="res://$dir" \
		-gjunit_xml_file="res://build/$kind.xml" || return 1
	# GUT exits 0 when a test script fails to load, so make sure tests really ran.
	grep -qE '^Passing Tests +[1-9]' "$BUILD/$kind.log"
}

stage_unit() { run_gut unit; }

# A fixed frame rate makes headless scenarios run faster than real time and
# gives the same result on every machine.
stage_scenario() { run_gut scenario --fixed-fps 60; }

stage_golden() { bash tests/golden/_harness/run.sh ${FEATURE:+"$FEATURE"}; }

stage_export() {
	tools/get_godot.sh --templates || return 1
	tools/ci/export.sh linux && tools/ci/export.sh windows && tools/ci/export.sh web
}

# Long jobs: tools/<tool>/nightly.sh
stage_nightly() {
	local failed=0 job
	for job in tools/*/nightly.sh; do
		[[ -e "$job" ]] || continue
		echo "-- $job"
		bash "$job" || failed=1
	done
	return $failed
}

stages=("$@")
[[ ${#stages[@]} -gt 0 ]] || stages=(lint import validate unit scenario golden)

for stage in "${stages[@]}"; do
	if ! declare -F "stage_$stage" >/dev/null; then
		echo "Unknown stage: $stage" >&2
		exit 2
	fi
done

# Lint and import run first, side by side. Every other stage needs the import, but not
# each other, so they then run side by side too. Output is shown stage by stage.
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
declare -A pids

launch() {
	local stage="$1"
	(
		start=$SECONDS verdict="pass"
		"stage_$stage" >"$OUT/$stage.log" 2>&1 || verdict="FAIL"
		printf '%-9s %s  %ss\n' "$stage" "$verdict" "$((SECONDS - start))" >"$OUT/$stage.verdict"
	) &
	pids[$stage]=$!
}

finish() {
	local stage="$1"
	wait "${pids[$stage]}"
	echo "=== $stage"
	cat "$OUT/$stage.log"
}

first=() rest=()
for stage in "${stages[@]}"; do
	case "$stage" in
	lint | import) first+=("$stage") ;;
	*) rest+=("$stage") ;;
	esac
done
for stage in "${first[@]}"; do launch "$stage"; done
for stage in "${first[@]}"; do finish "$stage"; done
for stage in "${rest[@]}"; do launch "$stage"; done
for stage in "${rest[@]}"; do finish "$stage"; done

echo "=== summary"
for stage in "${stages[@]}"; do cat "$OUT/$stage.verdict"; done
! grep -q FAIL "$OUT"/*.verdict
