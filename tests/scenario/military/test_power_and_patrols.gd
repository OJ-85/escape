extends ScenarioTest
## Cutting the power of a post, and the drones that come looking.

const PLACE: StringName = &"location.buffer.yard"


func _system() -> MilitarySystem:
	return MilitarySystem.current(get_tree())


func _add(id: StringName, at: Vector2, save_id: StringName = &"") -> HumanMachine:
	return (
		HumanSystem.current(get_tree()).spawn(id, at, Layers.Level.STREET, save_id) as HumanMachine
	)


func test_a_cut_post_is_dark_until_dawn() -> void:
	await open_sandbox("humans/yard")
	GameClock.set_time(1, 23.0)
	var turret: HumanMachine = _add(&"enemy.fca_turret", Vector2(300, 0), &"buffer.yard.street.1_1")
	var other: HumanMachine = _add(
		&"enemy.fca_turret", Vector2(300, 90), &"buffer.yards.street.1_1"
	)
	await seconds(0.3)
	assert_true(turret.is_powered)
	_system().cut(PLACE)
	assert_false(turret.is_powered)
	assert_true(other.is_powered, "only its own location")
	assert_true(StoryRules.is_met({"if": "post_dark", "location": String(PLACE)}))
	var late: HumanMachine = _add(&"enemy.fca_turret", Vector2(300, -90), &"buffer.yard.street.2_2")
	await seconds(0.5)
	assert_false(late.is_powered, "also one that comes into play later")
	var saved: Dictionary = _system().save_state()
	GameClock.advance_to_hour(8.0)
	assert_true(turret.is_powered and late.is_powered)
	_system().load_state(JSON.parse_string(JSON.stringify(saved)) as Dictionary)
	assert_false(_system().is_live(PLACE), "a save remembers it")


func test_a_patrol_flies_past_and_goes_home() -> void:
	await open_sandbox("humans/yard")
	await bot.navigation_settled()
	sandbox.player.global_position = Vector2.ZERO
	sandbox.world.add_child(MilitaryPatrols.new())
	var patrols: MilitaryPatrols = sandbox.find_children("*", "MilitaryPatrols", true, false)[0]
	Content.tuning(&"military").override("patrol.from_m", 16.0)
	Content.tuning(&"military").override("patrol.gone_m", 14.0)
	var drone: HumanUnit = patrols.send()
	Content.tuning(&"military").clear_overrides()
	assert_not_null(drone)
	assert_gt(drone.global_position.length(), Units.m(9.0), "from out of reach")
	var nearest: Array[float] = [INF]
	var passes: Callable = func() -> bool:
		nearest[0] = minf(nearest[0], drone.global_position.length())
		return nearest[0] < Units.m(8.0)
	assert_true(await bot.wait_until(passes, 20.0))


func test_nobody_patrols_when_the_authority_is_no_enemy() -> void:
	await open_sandbox("humans/yard")
	var patrols: MilitaryPatrols = MilitaryPatrols.new()
	sandbox.world.add_child(patrols)
	Factions.current(get_tree()).change(&"faction.fca", 60)
	assert_null(patrols.send())
