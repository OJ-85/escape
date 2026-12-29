extends ScenarioTest
## The player throws things at what they aim at, on the same level and between levels.

const TOLERANCE_M: float = 0.35


func _hands() -> WeaponHands:
	return WeaponHands.of(sandbox.player)


func _inventory() -> InventoryComponent:
	return InventoryComponent.of(sandbox.player)


func _health(entity_name: String) -> HealthComponent:
	return HealthComponent.of(sandbox.world.find_child(entity_name, true, false))


func _lost(entity_name: String) -> float:
	return _health(entity_name).max_health - _health(entity_name).health


func _open_range() -> void:
	await open_sandbox("weapons/range")
	_inventory().hotbar.clear()
	_inventory().backpack.clear()


## Raises something towards a place, tilting the stick so far that it should get there.
func _aim(item: String, at: Vector2) -> void:
	Debug.execute("equip %s" % item)
	bot.aim_at(at)
	Input.action_press(&"block")
	await seconds(0.4)
	var offset: Vector2 = at - sandbox.player.global_position
	var wanted: float = offset.length() / Units.m(_hands().throwable.range_m)
	# The dead zone bends the scale, so find the tilt that gives the wanted length.
	for step: int in 100:
		var tilt: Vector2 = offset.normalized() * (step + 1) / 100.0
		_steer(&"aim_right", &"aim_left", tilt.x)
		_steer(&"aim_down", &"aim_up", tilt.y)
		var reach: float = (
			Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down").length()
		)
		if reach >= wanted:
			break
	await seconds(0.3)


func _thrown() -> WeaponThrown:
	var found: Array[Node] = sandbox.world.find_children("*", "WeaponThrown", true, false)
	return found[0] as WeaponThrown if not found.is_empty() else null


## Throws and returns where it came down, as [position, level].
func _throw() -> Array:
	await press(&"attack_light")
	var thrown: WeaponThrown = _thrown()
	assert_not_null(thrown)
	var last: Array = []
	for _frame: int in 600:
		if not is_instance_valid(thrown) or thrown.is_queued_for_deletion():
			break
		last = [thrown.global_position, LevelBody.level_of(thrown)]
		await wait_physics_frames(1)
	return last


func _assert_near(landed: Vector2, wanted: Vector2, what: String) -> void:
	assert_lt(Units.to_metres(landed.distance_to(wanted)), TOLERANCE_M, what)


func test_every_throwable_lands_where_the_player_aims(
	item: String = use_parameters(
		["bottle", "firecrackers", "petrol_bomb", "pipe_bomb", "uv_flare", "flare_gun"]
	)
) -> void:
	await _open_range()
	sandbox.player.global_position = Vector2(-240, -200)
	for metres: float in [3.0, 7.0, 12.0]:
		var target: Vector2 = Vector2(-240, -200) + Vector2.from_angle(-0.3) * Units.m(metres)
		await _aim(item, target)
		Debug.execute("rounds")
		var aimed: Vector2 = _hands().aim_point()
		_assert_near(aimed, target, "%s aims %d m away" % [item, metres])
		var landed: Array = await _throw()
		_assert_near(landed[0] as Vector2, aimed, "%s lands %d m away" % [item, metres])


func test_the_line_shows_where_it_lands() -> void:
	await _open_range()
	sandbox.player.global_position = Vector2(-200, 120)
	await _aim("firecrackers", Vector2(0, 120))
	assert_true(_hands().preview.is_blocked, "the wall is in the way")
	var shown: Vector2 = _hands().preview.position
	var landed: Array = await _throw()
	_assert_near(landed[0] as Vector2, shown, "stopped by the wall")
	assert_lt(shown.x, -108.0)


func test_a_throw_uses_one_and_needs_aim() -> void:
	await _open_range()
	Debug.execute("give bottle 3")
	Debug.execute("equip bottle")
	Input.action_release(&"block")
	await press(&"attack_light")
	assert_null(_thrown(), "nothing is thrown without aiming")
	await seconds(0.6)
	Input.action_press(&"block")
	await seconds(0.2)
	var before: int = _inventory().count_of(&"item.bottle")
	await press(&"attack_light")
	assert_not_null(_thrown())
	assert_eq(_inventory().count_of(&"item.bottle"), before - 1)


func test_a_bottle_hits_whoever_it_is_aimed_at() -> void:
	await _open_range()
	await _aim("bottle", Vector2(-100, 0))
	await _throw()
	assert_almost_eq(_lost("Near"), 6.0, 0.1)
	assert_eq(_lost("Behind"), 0.0)
	await seconds(0.5)
	await _aim("bottle", Vector2.ZERO)
	await _throw()
	assert_almost_eq(_lost("Near"), 6.0, 0.1, "a longer throw goes over the first head")
	assert_almost_eq(_lost("Behind"), 6.0, 0.1)


func test_a_pipe_bomb_hurts_all_around_but_not_behind_walls() -> void:
	await _open_range()
	sandbox.player.global_position = Vector2(-300, 60)
	# Lies between the wall and the two dummies in front.
	await _aim("pipe_bomb", Vector2(-120, 60))
	await _throw()
	await seconds(0.1)
	assert_gt(_lost("Near"), 0.0)
	assert_eq(_lost("Upstairs"), 0.0)
	var own: HealthComponent = HealthComponent.of(sandbox.player)
	assert_eq(own.health, own.max_health, "out of reach")
	sandbox.player.global_position = Vector2(-260, 120)
	await _aim("pipe_bomb", Vector2(-140, 120))
	await _throw()
	await seconds(0.1)
	assert_eq(_lost("Hidden"), 0.0)


func test_petrol_burns_for_a_while_and_then_goes_out() -> void:
	await _open_range()
	await _aim("petrol_bomb", Vector2(-100, 0))
	await _throw()
	await seconds(1.0)
	assert_gt(_lost("Near"), 15.0)
	assert_eq(sandbox.world.find_children("*", "WeaponZone", true, false).size(), 1)
	await seconds(9.0)
	assert_eq(sandbox.world.find_children("*", "WeaponZone", true, false).size(), 0)


func test_violet_light_burns_only_the_infected() -> void:
	await _open_range()
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", Vector2(-60, -40), Layers.Level.STREET
	)
	await _aim("uv_flare", Vector2(-80, 20))
	await _throw()
	await seconds(1.0)
	assert_lt(HealthComponent.of(husk).health, 60.0)
	assert_eq(_lost("Behind"), 0.0)


func test_firecrackers_lure_the_infected() -> void:
	await _open_range()
	GameClock.set_time(1, 23.5)
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", Vector2(500, -300), Layers.Level.STREET
	)
	var target: Vector2 = Vector2(100, -300)
	sandbox.player.global_position = Vector2(-240, -300)
	await _aim("firecrackers", target)
	await _throw()
	await seconds(0.7)
	assert_eq(husk.state, Infected.State.INVESTIGATE)


# --- Between height levels


func _cell(x: int, y: int) -> Vector2:
	var location: MapLocation = get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation
	return location.cell_to_world(Vector2i(x, y))


func _throw_between(
	from: Vector2, on: Layers.Level, to: Vector2, expected: Layers.Level, what: String
) -> void:
	(sandbox.player as PlayerController).place(from, on)
	await seconds(0.3)
	await _aim("firecrackers", to)
	var landed: Array = await _throw()
	_assert_near(landed[0] as Vector2, to, what)
	assert_eq(landed[1], expected, what)


func test_throws_reach_other_height_levels() -> void:
	await open_sandbox("world/pump_house")
	var street: Layers.Level = Layers.Level.STREET
	var roof: Layers.Level = Layers.Level.ROOF
	await _throw_between(_cell(9, 12), street, _cell(9, 5), roof, "up to the roof")
	await _throw_between(_cell(5, 9), street, _cell(6, 6), roof, "up from close by")
	await _throw_between(_cell(11, 5), roof, _cell(17, 4), street, "down to the street")
	await _throw_between(_cell(9, 5), roof, _cell(15, 4), street, "down from further back")
	await _throw_between(_cell(5, 5), roof, _cell(12, 5), roof, "across the roof")
	await _throw_between(_cell(9, 7), street, _cell(5, 5), street, "inside, under the roof")
	await _throw_between(_cell(2, 12), street, _cell(12, 12), street, "along the street")
