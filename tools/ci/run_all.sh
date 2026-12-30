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

# Not `find | grep -q`: grep leaves at the first line, and once the list is longer than
# find's buffer, find dies of the closed pipe and pipefail reports that there are no tests.
has_tests() { # dir
	[[ -n "$(find "$1" -name 'test_*.gd' -print -quit 2>/dev/null)" ]]
}

run_gut() { # kind extra_args...
	local kind="$1" dir="tests/$1${FEATURE:+/$FEATURE}"
	shift
	if ! has_tests "$dir"; then
		echo "No $kind tests in $dir"
		[[ -n "$FEATURE" ]]
		return
	fi
	run_gut_dirs "$kind" "res://$dir" "$@"
}

run_gut_dirs() { # log_name comma_separated_dirs extra_args...
	local name="$1" dirs="$2"
	shift 2
	LOG_FILTER=outside_tests godot_strict "$name" --headless --path . "$@" -s res://addons/gut/gut_cmdln.gd \
		-gconfig=res://tests/gutconfig.json -gdir="$dirs" -gprefix="${GUT_PREFIX:-test_}" \
		-gjunit_xml_file="res://build/$name.xml" || return 1
	# GUT exits 0 when a test script fails to load, so make sure tests really ran.
	grep -qE '^Passing Tests +[1-9]' "$BUILD/$name.log"
}

# Several runs side by side, because one does not fit in the time limit. The folders that lay
# out a whole region 200 times take by far the longest, so they are dealt out first.
UNIT_RUNS=4
stage_unit() {
	if [[ -n "$FEATURE" ]]; then
		run_gut unit
		return
	fi
	if compgen -G 'tests/unit/test_*.gd' >/dev/null; then
		echo "Move the tests in tests/unit/ into a folder of their feature, or they do not run." >&2
		return 1
	fi
	local folders=() dirs=() pids=() failed=0 index run
	mapfile -t folders < <(
		for folder in tests/unit/*/; do
			has_tests "$folder" || continue
			compgen -G "${folder}test_*region*.gd" >/dev/null && echo "0 ${folder%/}" || echo "1 ${folder%/}"
		done | sort | cut -d' ' -f2
	)
	[[ ${#folders[@]} -gt 0 ]] || return 1
	for index in "${!folders[@]}"; do
		run=$((index % UNIT_RUNS))
		dirs[run]="${dirs[run]:+${dirs[run]},}res://${folders[index]}"
	done
	for run in "${!dirs[@]}"; do
		(
			start=$SECONDS status=0
			run_gut_dirs "unit_$run" "${dirs[run]}" || status=1
			echo "Run $run took $((SECONDS - start))s: ${dirs[run]//res:\/\/tests\/unit\//}"
			exit $status
		) >"$BUILD/unit_$run.out" 2>&1 &
		pids[run]=$!
	done
	for run in "${!pids[@]}"; do
		wait "${pids[run]}" || failed=1
		cat "$BUILD/unit_$run.out"
	done
	return $failed
}

# A fixed frame rate makes headless scenarios run faster than real time and
# gives the same result on every machine.
# Several runs side by side, because one does not fit in the time limit. In CI every part has a
# machine of its own, which sets SCENARIO_PART to "1/2" for the first of two. Without it the
# parts run here, one after the other. tools/ci/scenario_parts.py deals out the folders and
# holds the number of machines.
stage_scenario() {
	if [[ -n "$FEATURE" ]]; then
		run_gut scenario --fixed-fps 60 || return 1
		run_timed "tests/scenario/$FEATURE"
		return
	fi
	if compgen -G 'tests/scenario/test_*.gd' >/dev/null; then
		echo "Move the tests in tests/scenario/ into a folder of their feature, or they do not run." >&2
		return 1
	fi
	local failed=0 part parts
	rm -f "$BUILD"/scenario_part_*
	parts="${SCENARIO_PART:-$(python3 tools/ci/scenario_parts.py machines | tr -d '[]",')}"
	[[ -n "$parts" ]] || return 1
	for part in $parts; do
		run_scenario_part "$part" || failed=1
		# Once, whatever the number of machines.
		[[ "$part" != 1/* ]] || run_timed tests/scenario || failed=1
	done
	return $failed
}

# Tests that measure real time are in files called timed_*.gd. They run alone and after the
# others, because anything beside them would count as slowness of the game.
run_timed() { # dir
	[[ -n "$(find "$1" -name 'timed_*.gd' -print -quit 2>/dev/null)" ]] || return 0
	GUT_PREFIX=timed_ run_gut_dirs scenario_timed "res://$1" --fixed-fps 60
}

run_scenario_part() { # part, such as 1/2
	local dealt runs=() pids=() failed=0 run name
	dealt="$(python3 tools/ci/scenario_parts.py deal "$1")" || return 1
	mapfile -t runs <<<"$dealt"
	for run in "${!runs[@]}"; do
		[[ -n "${runs[run]}" ]] || continue
		name="scenario_part_${1%/*}_$run"
		(
			start=$SECONDS status=0
			run_gut_dirs "$name" "${runs[run]}" --fixed-fps 60 || status=1
			echo "Run $run of part $1 took $((SECONDS - start))s: ${runs[run]//res:\/\/tests\/scenario\//}"
			exit $status
		) >"$BUILD/$name.out" 2>&1 &
		pids[run]="$!"
	done
	[[ ${#pids[@]} -gt 0 ]] || return 1
	for run in "${!pids[@]}"; do
		wait "${pids[run]}" || failed=1
		cat "$BUILD/scenario_part_${1%/*}_$run.out"
	done
	return $failed
}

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
