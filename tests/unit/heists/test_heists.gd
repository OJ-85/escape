extends GutTest
## The rules of the heists, without a world.

const GEARBOX: StringName = &"heist.river.gearbox"


func _new() -> HeistSystem:
	return autofree(HeistSystem.new()) as HeistSystem


func test_every_heist_sends_somebody_before_it_can_be_over() -> void:
	for one: ContentDef in Content.registry(HeistDef.KIND).all():
		var def: HeistDef = one as HeistDef
		assert_lt(def.waves[0]["after_s"] as float, def.least_seconds, String(def.id))
		assert_ne(def.waves[0].get("text_key", ""), "", "%s says what is going on" % def.id)


func test_a_result_is_kept() -> void:
	var system: HeistSystem = _new()
	assert_eq(system.state_of(GEARBOX), &"")
	system.running = HeistDef.find(GEARBOX)
	assert_eq(system.state_of(GEARBOX), HeistSystem.RUNNING)
	system.finish(HeistSystem.LOST)
	assert_eq(system.state_of(GEARBOX), HeistSystem.LOST)
	assert_null(system.running)


func test_a_heist_goes_on_after_loading() -> void:
	var system: HeistSystem = _new()
	system.running = HeistDef.find(GEARBOX)
	var other: HeistSystem = _new()
	var text: String = JSON.stringify(system.save_state())
	other.load_state(JSON.parse_string(text) as Dictionary)
	assert_eq(other.state_of(GEARBOX), HeistSystem.RUNNING)


func test_something_heavy_slows_the_player_only_while_it_runs() -> void:
	var system: HeistSystem = _new()
	assert_eq(system._carry(), 1.0)
	system.running = HeistDef.find(GEARBOX)
	assert_lt(system._carry(), 1.0)
