extends GutTest
## Mines are fair: whatever the player does, a mine shows and ticks in time to stop.

## What a person needs to see a mark and let go of the stick.
const REACTION_SECONDS: float = 0.5


func _fastest_mps() -> float:
	var player: TuningTable = Content.tuning(&"player")
	return player.number("sprint.speed_mps")


func test_a_runner_has_time_to_react_and_to_stop() -> void:
	var speed: float = _fastest_mps()
	var braking_s: float = speed / Content.tuning(&"player").number("braking_mps2")
	assert_gt(MilitaryMineRules.warning_seconds(speed), REACTION_SECONDS + braking_s)


func test_a_dodge_does_not_outrun_the_mark() -> void:
	var player: TuningTable = Content.tuning(&"player")
	var tuning: TuningTable = Content.tuning(&"military")
	var gap_m: float = tuning.number("mark.clear_m") - tuning.number("mine.trigger_m")
	assert_gt(gap_m, player.number("dodge.distance_m") * 1.5)


func test_the_mark_is_whole_before_the_mine_is_near() -> void:
	var tuning: TuningTable = Content.tuning(&"military")
	assert_eq(MilitaryMineRules.mark_strength(tuning.number("mark.clear_m")), 1.0)
	assert_eq(MilitaryMineRules.mark_strength(0.0), 1.0)
	assert_eq(MilitaryMineRules.mark_strength(tuning.number("mark.show_m") + 0.1), 0.0)
	var last: float = 0.0
	for step: int in range(70, -1, -1):
		var strength: float = MilitaryMineRules.mark_strength(step / 10.0)
		assert_gte(strength, last, "it never fades on the way in")
		last = strength


func test_ticks_come_faster_nearer() -> void:
	assert_lt(MilitaryMineRules.tick_seconds(0.5), MilitaryMineRules.tick_seconds(3.0))
	assert_lt(MilitaryMineRules.tick_seconds(3.0), MilitaryMineRules.tick_seconds(6.0))


func test_the_click_leaves_time_to_get_hurt_less() -> void:
	var tuning: TuningTable = Content.tuning(&"military")
	var run_m: float = _fastest_mps() * tuning.number("mine.fuse_seconds")
	assert_gt(run_m, tuning.table("mine.blast")["radius_m"] as float, "a sprint gets clear")
	var amount: float = tuning.table("mine.blast")["amount"]
	assert_lt(amount, 100.0, "one mine does not kill somebody healthy")
