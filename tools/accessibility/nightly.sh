#!/usr/bin/env bash
# Plays Act 1 with the accessibility options turned on, group by group, and fails if a group
# keeps the test player from the end. Real presses of buttons, which decide whether holding or
# pressing once is needed, are covered by tests/scenario/accessibility.
#   tools/accessibility/nightly.sh [group...]      all groups if none are given
set -uo pipefail
here="$(dirname "${BASH_SOURCE[0]}")"
source "$here/../ci/lib.sh"
a=setting.accessibility c=setting.controls
declare -A groups=(
	[picture]="$a.high_contrast=true,setting.interface.scale=1.4,$a.flashes=0.0,$a.infection_effects=0.0,$a.screen_shake=0.0,$a.rumble=0.0,setting.combat.close_camera=false,setting.combat.hit_stop=false"
	[words]="$a.captions=true,$a.subtitle_size=large,$a.text_reveal=false"
	[hands]="$a.aim_assist=strong,$a.lock_timing=false,$c.toggle_sprint=true,$c.toggle_crouch=true,$c.toggle_block=true,$c.toggle_heavy=true,$c.toggle_interact=true,$c.swap_sticks=true"
	[slow]="$a.game_speed=50"
)
[[ $# -gt 0 ]] || set -- picture words hands slow
status=0
# At half speed the same act takes twice as many frames.
export GODOT_TIMEOUT="${GODOT_TIMEOUT:-3000}"
# Two at a time: more would slow each other down on small machines.
while [[ $# -gt 0 ]]; do
	runs=()
	for group in "${@:1:2}"; do
		PLAYTHROUGH_NAME="access-$group" "$here/../playthrough/run.sh" --unhurt=yes \
			"--settings=${groups[$group]}" >/dev/null 2>&1 &
		runs+=($!)
	done
	for run in "${runs[@]}"; do
		wait "$run" || status=1
	done
	for group in "${@:1:2}"; do
		echo "$group: $(tail -n 1 "$BUILD/playthrough-access-$group.log")"
	done
	shift $(($# > 1 ? 2 : 1))
done
exit $status
