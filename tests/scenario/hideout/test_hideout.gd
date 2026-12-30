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


## Puts one of an item into the hand and uses it, facing right.
func _place(item: StringName) -> HideoutFitting:
	bot.player.global_rotation = 0.0
	bot.aim_at(bot.player.global_position + Vector2(100, 0))
	await bot.seconds(0.4)
	Debug.execute("equip " + String(item))
	assert_eq(_inventory().held().item_id, item)
	var before: Array[Node] = get_tree().get_nodes_in_group(HideoutFitting.GROUP)
	await bot.press(&"attack_light")
	bot.stop_aiming()
	for node: Node in get_tree().get_nodes_in_group(HideoutFitting.GROUP):
		if node not in before:
			return node as HideoutFitting
	return null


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


## As in the firehouse, where a wall runs beside the door, and at the mast, where a chair stands.
func test_boards_go_up_from_the_other_side_when_one_side_is_blocked() -> void:
	var place: HideoutBarricade = _barricade_near(DOOR)
	var chair: StaticBody2D = StaticBody2D.new()
	chair.collision_layer = Layers.bit(Layers.Category.LOW, Layers.Level.STREET)
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(32, 32)
	chair.add_child(shape)
	chair.position = place.global_position + Vector2(32, -32)
	_box.add_child(chair)
	await bot.go_to(DOOR + Vector2(-10, -26), 4.0)
	await bot.frames(2)
	var work_time: float = Content.tuning(&"hideout").number("barricade.build_seconds")
	await bot.hold(&"interact", work_time + 0.1)
	assert_true(place.is_built)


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


func test_fuel_light_and_a_burning_husk() -> void:
	Debug.execute("hideout claim")
	var generator: HideoutGenerator = _find("HideoutGenerator") as HideoutGenerator
	assert_true(await bot.go_to(generator.global_position + Vector2(3, 32), 4.0))
	await bot.frames(2)
	await bot.hold(&"interact", 1.2)
	assert_almost_eq(_home.state.power.fuel_l, 5.0, 0.01, "one can")
	assert_true(await bot.go_to(generator.global_position + Vector2(-16, 32), 4.0))
	await bot.frames(2)
	await bot.press(&"interact")
	assert_true(_home.state.power.is_on)

	assert_true(await bot.go_to(Vector2(80, 64), 6.0))
	var lamp: HideoutLamp = await _place(&"item.uv_lamp") as HideoutLamp
	assert_not_null(lamp)
	assert_true(_home.state.power.feeds(lamp.load_id()))
	assert_eq(_inventory().count_of(&"item.uv_lamp"), 2, "one of three")
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", lamp.global_position + Vector2(0, -60), Layers.Level.STREET
	)
	await bot.seconds(4.0)
	assert_lt(HealthComponent.of(husk).health, husk.def.health, "it burns")
	assert_gt(husk.global_position.distance_to(lamp.global_position), 70.0, "it is driven off")
	_home.state.power.switch(false)
	await bot.frames(3)
	assert_false((lamp.get_node("Light") as WorldLight).enabled)


func test_each_trap_hurts_what_steps_on_it() -> void:
	Debug.execute("hideout claim")
	Debug.execute("hideout fuel 10")
	Debug.execute("hideout on")
	var world: WorldRoot = _box.world
	var at: Vector2 = Vector2(-300, 240)
	for name_of: String in ["spikes", "jaws", "shock", "fire"]:
		at.x += 110.0
		var id: StringName = StringName("fitting.trap_" + name_of)
		var trap: HideoutTrap = HideoutFitting.place(world, id, at, Layers.Level.STREET)
		var husk: Infected = InfectedSystem.current(get_tree()).spawn(
			&"enemy.husk", at, Layers.Level.STREET
		)
		await bot.seconds(0.5)
		var left: float = HealthComponent.of(husk).health
		var expected: float = maxf(husk.def.health - trap.def.damage, 0.0)
		assert_almost_eq(left, expected, 0.5, name_of)
		if trap.def.uses == 1:
			assert_false(trap.is_ready(), "%s is spent" % name_of)
			assert_true(trap.def.rearm_item == &"item.chemicals" or trap.rearm(bot.player))
		husk.free()


func test_traps_only_stand_at_home_and_can_be_taken_back() -> void:
	assert_null(await _place(&"item.trap_spikes"), "not claimed yet")
	Debug.execute("hideout claim")
	var trap: HideoutTrap = await _place(&"item.trap_spikes") as HideoutTrap
	assert_not_null(trap)
	var left: int = _inventory().count_of(&"item.trap_spikes")
	assert_true(await bot.use(trap))
	assert_eq(_inventory().count_of(&"item.trap_spikes"), left + 1)


func test_from_the_street_a_door_is_opened_and_not_boarded_up() -> void:
	Debug.execute("hideout claim")
	Debug.execute("give wood 8")
	var place: HideoutBarricade = _barricade_near(DOOR)
	var inside: Vector2 = DOOR.direction_to(_home.global_position)
	var interactable: Interactable = place.get_node("Interactable") as Interactable
	bot.player.global_position = place.global_position - inside * Units.m(1.0)
	assert_false(interactable.can_interact(bot.player), "outside")
	bot.player.global_position = place.global_position + inside * Units.m(1.0)
	assert_true(interactable.can_interact(bot.player), "inside")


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


func test_a_rest_by_day_ends_when_the_player_is_well() -> void:
	var bed: HideoutBed = _find("HideoutBed") as HideoutBed
	Debug.execute("hideout claim")
	var health: HealthComponent = HealthComponent.of(bot.player)
	health.apply_damage(DamageInfo.create(40.0, DamageInfo.BLUNT))
	var began: float = GameClock.total_minutes()
	watch_signals(Events.hideout)
	assert_true(await bot.go_to_node(bed, 30.0))
	assert_true(await bot.use(bed))
	assert_true(await bot.wait_until(func() -> bool: return not bed.is_sleeping, 10.0))
	assert_eq(health.health, health.max_health)
	assert_between(GameClock.total_minutes() - began, 180.0, 300.0, "not the whole day")
	assert_signal_emitted(Events.hideout, "slept", "the run is saved")


func test_a_siege_wakes_the_sleeper() -> void:
	Debug.execute("hideout claim")
	GameClock.set_time(1, 21.0)
	var bed: HideoutBed = _find("HideoutBed") as HideoutBed
	var alarm: Callable = func(_from: StringName, to: StringName) -> void:
		if to == GameClock.NIGHT:
			Events.hideout.siege_started.emit(_home.area.id)
	Events.world.phase_changed.connect(alarm)
	watch_signals(Events.hideout)
	assert_true(await bot.use(bed))
	assert_true(await bot.wait_until(func() -> bool: return not bed.is_sleeping, 10.0))
	Events.world.phase_changed.disconnect(alarm)
	assert_almost_eq(GameClock.hour(), 23.0, 0.01)
	assert_signal_not_emitted(Events.hideout, "slept", "that was no rest")
	assert_eq(_system().last_slept, _home.area.id, "but a death leads back to this bed")
	Events.hideout.siege_ended.emit(_home.area.id)


func _is_awake(bed: HideoutBed) -> bool:
	return await bot.wait_until(func() -> bool: return not bed.is_sleeping, 20.0)


## Sleep used to jump over the waves, which then counted as missed and never came.
func test_no_wave_is_slept_through() -> void:
	Debug.execute("hideout claim")
	var director: NightDirector = (
		(load("res://game/director/night_director.tscn") as PackedScene).instantiate()
	)
	sandbox.add_child(director)
	GameClock.set_time(3, 23.0)
	var plan: NightPlan = NightPlan.new()
	plan.conditions = NightConditions.create(3, &"", 0.0, 0.0)
	for minute: float in [100.0, 250.5]:
		plan.waves.append({"minute": minute, "units": {"night_spawn.husk": 2}, "done": false})
	director.begin_night(plan)
	var bed: HideoutBed = _find("HideoutBed") as HideoutBed
	assert_true(await bot.go_to_node(bed, 30.0))
	for wave: Dictionary in plan.waves:
		assert_eq(bed.problem(), &"")
		assert_true(await bot.use(bed))
		assert_true(await _is_awake(bed))
		assert_almost_eq(director.minute(), wave["minute"] as float, 2.0, "awake as it comes")
		assert_eq(bed.problem(), &"hideout.bed.siege", "no sleep until it is beaten")
		wave["done"] = true
		director._queue.clear()
		for infected: Infected in director.living():
			infected.free()
	assert_true(await bot.use(bed))
	assert_true(await _is_awake(bed))
	assert_eq(GameClock.phase(), GameClock.DAY, "the rest of the night is quiet")


func test_a_mode_can_forbid_sleep_at_night() -> void:
	Debug.execute("hideout claim")
	var bed: HideoutBed = _find("HideoutBed") as HideoutBed
	Content.tuning(&"hideout").override("sleep.at_night", 0.0)
	assert_eq(bed.problem(), &"", "by day there is no danger")
	GameClock.set_time(3, 23.5)
	assert_eq(bed.problem(), &"hideout.bed.not_at_night")
	Content.tuning(&"hideout").clear_overrides()
	assert_eq(bed.problem(), &"")


func _stash() -> ItemGrid:
	return ItemStorage.of(_find("HideoutStash")).grid


## Dying at home used to be the cheapest way through a night.
func test_a_home_that_falls_at_night_pays_for_it() -> void:
	Debug.execute("hideout claim")
	Debug.execute("hideout board")
	var broken: HideoutBarricade = _system().barricades(_home.area.id)[0]
	HealthComponent.of(broken).apply_damage(DamageInfo.create(9999.0, DamageInfo.ACID))
	assert_false(broken.is_built)
	var lamp: HideoutLamp = (
		HideoutFitting.place(_box.world, &"fitting.uv_lamp", Vector2(-150, 60), Layers.Level.STREET)
		as HideoutLamp
	)
	_stash().clear()
	_stash().add(ItemStack.create(&"item.canned_food", 20))
	_stash().add(ItemStack.create(&"item.scrap", 20))
	_stash().add(ItemStack.create(&"item.blueprint_gunsmith", 1))
	var bat: ItemStack = ItemStack.create(&"item.baseball_bat", 1)
	_inventory().hotbar.clear()
	_inventory().hotbar.add(bat)
	GameClock.set_time(3, 23.5)
	Debug.execute("die")
	Debug.execute("wake")
	await bot.frames(3)
	var food: int = _stash().count_of(&"item.canned_food")
	assert_between(food, 11, 16, "a quarter to two fifths, and a little chance")
	assert_eq(_stash().count_of(&"item.scrap"), 20)
	assert_eq(_stash().count_of(&"item.blueprint_gunsmith"), 1)
	assert_false(broken.is_built, "broken boards stay broken")
	assert_true(lamp.is_broken)
	assert_false(lamp.switch(true))
	_inventory().give(ItemStack.create(&"item.scrap", 2))
	assert_true(lamp.mend(bot.player))
	var weapon: WeaponStack = WeaponStack.of(_inventory().hotbar.at(0))
	assert_almost_eq(weapon.condition(), 0.85, 0.001)
	var health: HealthComponent = HealthComponent.of(bot.player)
	assert_almost_eq(health.health, health.max_health * 0.75, 0.5)


func test_dying_by_day_leaves_the_home_alone() -> void:
	Debug.execute("hideout claim")
	_stash().clear()
	_stash().add(ItemStack.create(&"item.canned_food", 20))
	GameClock.set_time(3, 12.0)
	Debug.execute("die")
	assert_false(DeathSystem.current(get_tree()).is_home_lost())
	Debug.execute("wake")
	assert_eq(_stash().count_of(&"item.canned_food"), 20)


func test_story_keeps_the_mild_rules_of_death() -> void:
	RunMode.current().set_mode(&"story")
	Debug.execute("hideout claim")
	_stash().clear()
	_stash().add(ItemStack.create(&"item.canned_food", 20))
	GameClock.set_time(3, 23.5)
	Debug.execute("die")
	Debug.execute("wake")
	var health: HealthComponent = HealthComponent.of(bot.player)
	assert_almost_eq(health.health, health.max_health * 1.0, 0.5)
	assert_eq(_stash().count_of(&"item.canned_food"), 20)
	RunMode.current().set_mode(RunMode.STANDARD)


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
	Debug.execute("fit uv_lamp")
	await bot.frames(2)
	assert_true(Services.save.save_game(&"test"))
	Debug.execute("hideout off")
	_home.state.set_heat(80.0)
	_barricade_near(DOOR).load_state({"built": false, "health": 0.0})
	(_find("HideoutLamp") as HideoutLamp).switch(false)
	assert_true(Services.save.load_game(&"test"))
	await bot.frames(2)
	assert_true(_home.state.is_claimed)
	assert_true(_home.state.power.is_powered())
	assert_almost_eq(_home.state.power.fuel_l, 7.0, 0.1)
	assert_lt(_home.state.heat, 20.0)
	assert_true(_barricade_near(DOOR).is_built)
	var lamp: HideoutLamp = _find("HideoutLamp") as HideoutLamp
	assert_true(_home.state.power.feeds(lamp.load_id()))


## Boards that wanted a repair could only be repaired. Without wood they locked the player in.
func test_damaged_boards_come_down_without_wood() -> void:
	var place: HideoutBarricade = _barricade_near(DOOR)
	var tuning: TuningTable = Content.tuning(&"hideout")
	assert_true(await bot.go_to(DOOR + Vector2(14, -26), 4.0))
	await bot.frames(2)
	await bot.hold(&"interact", tuning.number("barricade.build_seconds") + 0.1)
	assert_true(place.is_built)
	var health: HealthComponent = HealthComponent.of(place)
	health.apply_damage(DamageInfo.create(health.max_health * 0.5, DamageInfo.ACID))
	var wood: StringName = HideoutBarricade.MATERIAL_ITEM
	_inventory().spend(wood, _inventory().count_of(wood))
	await bot.frames(2)
	var board: Interactable = place.get_node("Interactable") as Interactable
	assert_eq(board.prompt_key, &"hideout.barricade.remove")
	assert_true(await bot.use(place))
	assert_false(place.is_built)
	assert_between(_inventory().count_of(wood), 1, tuning.integer("barricade.returned"))
