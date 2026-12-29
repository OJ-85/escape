extends GutTest
## When a fall in health makes the Den Mother call her brood.


func test_each_quarter_calls_once() -> void:
	assert_eq(DenMotherBehaviour.calls_between(1.0, 0.8, 3), 0)
	assert_eq(DenMotherBehaviour.calls_between(0.8, 0.75, 3), 1)
	assert_eq(DenMotherBehaviour.calls_between(0.75, 0.7, 3), 0, "not twice for the same mark")
	assert_eq(DenMotherBehaviour.calls_between(0.8, 0.2, 3), 3, "one great blow passes them all")


func test_no_marks_no_calls() -> void:
	assert_eq(DenMotherBehaviour.calls_between(1.0, 0.0, 0), 0)


func test_the_light_lasts_long_enough_to_be_used() -> void:
	var def: EnemyDef = Content.enemies.get_def(&"enemy.den_mother") as EnemyDef
	assert_lt(def.param("dark_factor"), 0.3)
	assert_gt(def.param("lit_factor"), 1.0)
	var lit: float = Content.tuning(&"dens").number("breaker.lit_seconds")
	assert_gt(lit, def.param("daze_s") + 4.0)


func test_nobody_kills_her_in_her_sleep() -> void:
	var never: Array = Content.tuning(&"stealth").table("takedown")["never"]
	var mother: ContentDef = Content.enemies.get_def(&"enemy.den_mother")
	assert_true(mother.tags.any(func(tag: StringName) -> bool: return String(tag) in never))
