extends ScenarioTest
## The player claims a building, works on it and sleeps in it, through input like a person.

const DOOR: Vector2 = Vector2(-80.0, 112.0)

var _box: HideoutSandbox = null
var _home: Hideout = null


func before_each() -> void:
	await open_sandbox("hideout")
	_box = sandbox as HideoutSandbox
	_home = _box.hideout()


func after_each() -> void:
	GameClock.reset()
	super()


func _inventory() -> InventoryComponent:
	return InventoryComponent.of(bot.player)


func _find(type: String) -> Node2D:
	return _box.find_children("*", type, true, false)[0] as Node2D


func _barricade_near(at: Vector2) -> HideoutBarricade:
	var best: HideoutBarricade = null
	for place: HideoutBarricade in _system().barricades(_home.area.id):
		if (
			best == null
			or place.global_position.distance_to(at) < best.global_position.distance_to(at)
		):
			best = place
	return best


func _system() -> HideoutSystem:
	return HideoutSystem.current(get_tree())


func test_the_map_puts_a_barricade_at_every_way_in_and_none_inside() -> void:
	var places: Array[HideoutBarricade] = _system().barricades(_home.area.id)
	assert_eq(places.size(), 4, "two doors and two windows, not the door between the rooms")
	assert_eq(_home.night_entrances().size(), 2, "doors only")


func test_claiming_needs_an_empty_building_with_shut_doors() -> void:
	watch_signals(Events.hideout)
	var squatter: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", Vector2(144, 0), Layers.Level.STREET, &"", true
	)
	await bot.frames(2)
	assert_eq(_home.claim_problem(), &"hideout.claim.not_clear")
	squatter.free()
	var door: MapDoor = _barricade_near(DOOR).host as MapDoor
	door.open()
	assert_eq(_home.claim_problem(), &"hideout.claim.doors_open")
	door.close()
	assert_false(_home.is_in_group(Hideout.HOME_GROUP))
	var board: Interactable = _home.get_node("Board") as Interactable
	assert_true(await bot.go_to(board.global_position, 14.0))
	await bot.frames(2)
	await bot.hold(&"interact", board.hold_seconds + 0.1)
	assert_true(_home.state.is_claimed)
	assert_true(_home.is_in_group(Hideout.HOME_GROUP))
	assert_signal_emitted_with_parameters(Events.hideout, "claimed", [_home.area.id])


func test_boards_are_built_repaired_and_taken_down_by_hand() -> void:
	var place: HideoutBarricade = _barricade_near(DOOR)
	var tuning: TuningTable = Content.tuning(&"hideout")
	var wood: int = _inventory().count_of(HideoutBarricade.MATERIAL_ITEM)
	assert_true(await bot.go_to(DOOR + Vector2(14, -26), 4.0))
	await bot.frames(2)
	await bot.hold(&"interact", tuning.number("barricade.build_seconds") + 0.1)
	assert_true(place.is_built)
	wood -= tuning.integer("barricade.cost")
	assert_eq(_inventory().count_of(HideoutBarricade.MATERIAL_ITEM), wood)
	assert_eq(_home.night_entrances().has(place), true)

	var door: MapDoor = place.host as MapDoor
	assert_false(door.interactable.can_interact(bot.player), "boards hold the door shut")
	var health: HealthComponent = HealthComponent.of(place)
	health.apply_damage(DamageInfo.create(health.max_health * 0.5, DamageInfo.ACID))
	HealthComponent.of(door).apply_damage(DamageInfo.create(1000.0, DamageInfo.ACID))
	assert_false(door.is_broken, "the boards take the harm")
	await bot.frames(2)
	assert_true(await bot.use(place))
	assert_almost_eq(
		health.health, health.max_health * 0.5 + tuning.number("barricade.repair_health"), 0.1
	)
	assert_eq(_inventory().count_of(HideoutBarricade.MATERIAL_ITEM), wood - 1)
	assert_true(await bot.use(place))
	assert_false(place.is_built, "sound boards come down")
	await bot.frames(2)
	assert_true(door.interactable.can_interact(bot.player))


func test_sleep_is_refused_while_enemies_are_near() -> void:
	var bed: HideoutBed = _find("HideoutBed") as HideoutBed
	assert_eq(bed.problem(), &"hideout.bed.not_claimed")
	Debug.execute("hideout claim")
	assert_eq(bed.problem(), &"")
	assert_true(await bot.go_to_node(bed, 30.0))
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", bed.global_position + Vector2(0, -120), Layers.Level.STREET
	)
	await bot.frames(2)
	assert_eq(bed.problem(), &"hideout.bed.too_near")
	var hour: float = GameClock.hour()
	await bot.hold(&"interact", 1.2)
	assert_false(bed.is_sleeping)
	assert_eq(GameClock.hour(), hour, "no time has passed")
	husk.free()
	watch_signals(Events.hideout)
	assert_true(await bot.use(bed))
	assert_true(await bot.wait_until(func() -> bool: return not bed.is_sleeping, 10.0))
	assert_almost_eq(
		GameClock.hour(), Content.tuning(&"hideout").number("sleep.evening_hour"), 0.01
	)
	assert_signal_emitted_with_parameters(Events.hideout, "slept", [_home.area.id, 9.0])
	assert_eq(_system().last_slept, _home.area.id)


func test_a_siege_wakes_the_sleeper() -> void:
	Debug.execute("hideout claim")
	GameClock.set_time(1, 21.0)
	var bed: HideoutBed = _find("HideoutBed") as HideoutBed
	var alarm: Callable = func(_from: StringName, to: StringName) -> void:
		if to == GameClock.NIGHT:
			Events.hideout.siege_started.emit(_home.area.id)
	Events.world.phase_changed.connect(alarm)
	assert_true(await bot.use(bed))
	assert_true(await bot.wait_until(func() -> bool: return not bed.is_sleeping, 10.0))
	Events.world.phase_changed.disconnect(alarm)
	assert_almost_eq(GameClock.hour(), 23.0, 0.01)
	assert_eq(_system().last_slept, &"", "that was no rest")
	Events.hideout.siege_ended.emit(_home.area.id)


func test_noise_and_kills_near_home_raise_heat_by_day_only() -> void:
	Debug.execute("hideout claim")
	var before: float = _home.state.heat
	NoiseEmitter.of(bot.player).emit_noise(&"noise.gunshot")
	assert_gt(_home.state.heat, before)
	before = _home.state.heat
	GameClock.set_time(1, 23.5)
	NoiseEmitter.of(bot.player).emit_noise(&"noise.gunshot")
	assert_eq(_home.state.heat, before)
	GameClock.advance_to_hour(6.0)
	assert_almost_eq(
		_home.state.heat, before * Content.tuning(&"hideout").number("heat.left_after_night"), 0.1
	)


func test_a_save_brings_everything_back() -> void:
	Debug.execute("hideout claim")
	Debug.execute("hideout fuel 7")
	Debug.execute("hideout on")
	Debug.execute("hideout board")
	await bot.frames(2)
	assert_true(Services.save.save_game(&"test"))
	Debug.execute("hideout off")
	_home.state.set_heat(80.0)
	_barricade_near(DOOR).load_state({"built": false, "health": 0.0})
	assert_true(Services.save.load_game(&"test"))
	await bot.frames(2)
	assert_true(_home.state.is_claimed)
	assert_true(_home.state.power.is_powered())
	assert_almost_eq(_home.state.power.fuel_l, 7.0, 0.1)
	assert_lt(_home.state.heat, 20.0)
	assert_true(_barricade_near(DOOR).is_built)
