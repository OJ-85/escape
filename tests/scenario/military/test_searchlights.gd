extends ScenarioTest
## A searchlight grid can be crossed by timing, and not by running through it.

const GOAL_X: float = 700.0
## How far ahead of its middle a beam is dangerous, in degrees: half its cone and a little more.
const EDGE_DEGREES: float = 19.0
const LANE_Y: float = 96.0


func _lights() -> Array[HumanMachine]:
	return sandbox.get(&"lights") as Array[HumanMachine]


func _was_seen() -> bool:
	return _lights().any(
		func(light: HumanMachine) -> bool: return light.alert == HumanMachine.Alert.CERTAIN
	)


## Whether a beam is on a place, or will be within the next moment.
func _is_dangerous(at: Vector2) -> bool:
	for light: HumanMachine in _lights():
		var gap: float = light.global_position.distance_to(at)
		if gap > Units.m(light.def.sight_range_m + 1.0):
			continue
		if not SightQuery.is_clear(light, light.global_position, at, Layers.Level.STREET):
			continue
		var off: float = angle_difference(
			light.global_rotation, light.global_position.angle_to_point(at)
		)
		if absf(rad_to_deg(off)) < EDGE_DEGREES:
			return true
	return false


func _cross(is_careful: bool, time_limit: float) -> bool:
	for _frame: int in roundi(time_limit * 60.0):
		var here: Vector2 = sandbox.player.global_position
		if here.x >= GOAL_X or _was_seen():
			break
		var direction: Vector2 = Vector2(1.0, clampf((LANE_Y - here.y) / 40.0, -1.0, 1.0))
		if is_careful:
			var ahead: Vector2 = here + Vector2(Units.m(1.6), 0)
			if _is_dangerous(here):
				direction = Vector2.LEFT if _is_dangerous(ahead) else Vector2.RIGHT
			elif _is_dangerous(ahead):
				direction = Vector2.ZERO
		bot.steer(direction.limit_length())
		await bot.frames(1)
	bot.steer(Vector2.ZERO)
	return sandbox.player.global_position.x >= GOAL_X and not _was_seen()


func test_a_patient_player_gets_across_unseen() -> void:
	await open_sandbox("buffer/lights")
	await seconds(1.0)
	assert_true(await _cross(true, 90.0), "at x %d" % sandbox.player.global_position.x)
	var crew: Array[Node] = get_tree().get_nodes_in_group(HumanSystem.UNITS)
	for node: Node in crew:
		if node is Human:
			assert_ne((node as Human).state, Human.State.FIGHT)


func test_a_player_who_just_walks_on_is_seen() -> void:
	await open_sandbox("buffer/lights")
	HealthComponent.of(sandbox.player).invulnerable = true
	await seconds(1.0)
	assert_false(await _cross(false, 90.0))
	assert_true(_was_seen())
