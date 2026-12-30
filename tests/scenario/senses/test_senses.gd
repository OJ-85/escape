extends ScenarioTest
## Sight, torch and visibility as they work together in the street sandbox.

const SETTLE: float = 0.4


func _open(hour: float) -> void:
	await open_sandbox("senses/street")
	GameClock.set_time(1, hour)
	await seconds(SETTLE)


func _dummy(dummy_name: String) -> Node2D:
	return sandbox.world.find_child(dummy_name, true, false) as Node2D


func _shown(dummy_name: String) -> bool:
	return _dummy(dummy_name).modulate.a > 0.5


func test_creatures_show_only_in_sight() -> void:
	await _open(12.0)
	assert_true(_shown("InSight"))
	assert_false(_shown("BehindPillar"), "a wall hides it")
	assert_false(_shown("BehindPlayer"), "it is outside the cone")

	sandbox.player.rotation = PI
	await seconds(SETTLE)
	assert_true(_shown("BehindPlayer"), "turning round shows it")
	assert_false(_shown("InSight"))


func test_the_torch_shows_creatures_and_gives_the_player_away() -> void:
	await _open(0.0)
	var senses: SensesSystem = SensesSystem.current(get_tree())
	sandbox.player.look_at(_dummy("InSight").global_position)
	await seconds(SETTLE)
	assert_false(_shown("InSight"), "too dark")
	assert_true(_shown("UnderUv"), "a lamp shows it from afar")
	var hidden: float = senses.visibility

	Debug.execute("give torch")
	await press(&"torch")
	await seconds(SETTLE)
	assert_true(_shown("InSight"))
	assert_gt(LightSensor.of(_dummy("InSight")).exposure, 0.5)
	assert_gt(senses.visibility, hidden + 0.3, "the carrier is easier to see")

	await press(&"torch")
	await seconds(SETTLE)
	assert_false(_shown("InSight"))


func test_a_shot_in_the_dark_shows_who_is_there() -> void:
	await _open(0.0)
	sandbox.player.look_at(_dummy("InSight").global_position)
	await seconds(SETTLE)
	assert_false(_shown("InSight"))
	var muzzle: Vector2 = sandbox.player.global_position + sandbox.player.global_transform.x * 24.0
	Events.fx.effect_requested.emit(&"fx.weapons.muzzle", muzzle, Layers.Level.STREET, {})
	assert_true(_shown("InSight"))
	assert_false(_shown("BehindPillar"), "the light does not reach behind a wall")
	await seconds(SETTLE)
	assert_false(_shown("InSight"), "for a moment only")


func test_a_creature_that_appears_out_of_sight_never_flashes() -> void:
	await _open(12.0)
	var late: SensesDummy = SensesDummy.new()
	sandbox.world.spawn(late, Vector2(-200, 0), Layers.Level.STREET)
	await wait_process_frames(1)
	assert_eq(late.modulate.a, 0.0)


func test_fog_shortens_sight_and_modifiers_scale_visibility() -> void:
	await _open(12.0)
	var senses: SensesSystem = SensesSystem.current(get_tree())
	var clear_range: float = senses.field.full_range
	var plain: float = senses.visibility
	senses.set_visibility_modifier(&"crouch", 0.5)
	await seconds(0.1)
	assert_almost_eq(senses.visibility, plain * 0.5, 0.01)
	senses.set_visibility_modifier(&"crouch", 1.0)
	Debug.execute("weather 1 0")
	await seconds(0.1)
	assert_almost_eq(senses.field.full_range, clear_range * 0.35, 0.1)


func test_other_sandboxes_keep_their_plain_look() -> void:
	await open_sandbox("example_feature")
	assert_false(LightingSystem.current(get_tree()).presented)
	assert_lt(LightSensor.of(sandbox.player).exposure, 0.5, "but light is measured")


func test_a_crowd_shows_only_in_sight_too() -> void:
	await _open(12.0)
	var ahead: Array[SensesDummy] = []
	var behind: Array[SensesDummy] = []
	for index: int in SensesSystem.CROWD * 2:
		var dummy: SensesDummy = SensesDummy.new()
		var place: String = "InSight" if index % 3 == 0 else "BehindPlayer"
		sandbox.world.spawn(dummy, _dummy(place).position, Layers.Level.STREET)
		(ahead if index % 3 == 0 else behind).append(dummy)
	await seconds(SETTLE)
	assert_true(ahead.all(func(each: SensesDummy) -> bool: return each.modulate.a == 1.0))
	assert_true(behind.all(func(each: SensesDummy) -> bool: return each.modulate.a == 0.0))
	sandbox.player.rotation = PI
	await seconds(SETTLE)
	assert_true(ahead.all(func(each: SensesDummy) -> bool: return each.modulate.a == 0.0))
	assert_true(behind.all(func(each: SensesDummy) -> bool: return each.modulate.a == 1.0))
