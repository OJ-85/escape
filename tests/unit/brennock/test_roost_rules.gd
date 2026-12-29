extends GutTest
## When the alpha howls, and what the lair on the map needs to be fair.


func test_it_howls_once_for_every_mark_it_falls_past() -> void:
	assert_eq(RoostAlphaBehaviour.howls_between(1.0, 0.8, 3), 0)
	assert_eq(RoostAlphaBehaviour.howls_between(0.8, 0.75, 3), 1)
	assert_eq(RoostAlphaBehaviour.howls_between(0.75, 0.6, 3), 0)
	assert_eq(RoostAlphaBehaviour.howls_between(1.0, 0.2, 3), 3)


## A daze must end before the light that caused it can come back, or it never gets up.
func test_one_floodlight_cannot_hold_it() -> void:
	var alpha: EnemyDef = Content.registry(&"enemies").get_def(&"enemy.roost_alpha") as EnemyDef
	var rest: float = Content.tuning(&"brennock").number("roost_light.rest_seconds")
	assert_gt(rest, alpha.param("daze_s") + alpha.param("daze_rest_s"))
	assert_gt(alpha.param("open_factor"), alpha.param("hide_factor") * 4.0)
	assert_true(alpha.tags.has(&"boss_fight"))
	assert_true(alpha.tags.has(&"heavy"), "no takedown in its sleep")
