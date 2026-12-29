extends GutTest
## Plays gate A12 from a new game to the ending, through the real flow, saves and input.

const FOLDER: String = "user://test_first_playable"
const SLOT: StringName = &"slot_1"
const RUN_SEED: int = 5
const SCENE: String = "res://game/world/first_playable/first_playable.tscn"
const FIT_HEALTH: float = 80.0

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _usual_play: Array = []
var _bot: Bot = null


func before_each() -> void:
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	# New runs start in Millrace, so ask for this map.
	var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	_usual_play = [entry.resource_path, entry.params]
	entry.resource_path = SCENE
	entry.params = {}
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	_bot = Bot.new(get_tree())
	await _flow.new_game(SLOT, RUN_SEED)
	# Switched off in the middle of a build, the engine never finishes the map.
	await _bot.navigation_settled()
	_set_background_navigation(false)


func after_each() -> void:
	Bot.let_go()
	_set_background_navigation(true)
	_flow.autosave.stop()
	var opened: Node = get_tree().current_scene
	if opened != null:
		opened.free()
	get_tree().current_scene = _test_scene
	GameFlow.force(GameFlow.State.BOOT)
	var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	entry.resource_path = _usual_play[0]
	entry.params = _usual_play[1]
	_empty_folder()
	_saves.reset()
	_saves.folder = _usual_folder
	GameClock.reset()


## The engine rebuilds navigation on other threads in real time, while headless frames take
## almost none. Then infected find their way a little earlier or later in every run, and no two
## fights are the same.
func _set_background_navigation(is_on: bool) -> void:
	var map: RID = get_tree().root.world_2d.navigation_map
	NavigationServer2D.map_set_use_async_iterations(map, is_on)
	for region: RID in NavigationServer2D.map_get_regions(map):
		NavigationServer2D.region_set_use_async_iterations(region, is_on)


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


func _inventory() -> InventoryComponent:
	return InventoryComponent.of(_bot.player)


func _cell(x: int, y: int) -> Vector2:
	return (Vector2(x, y) + Vector2.ONE * 0.5) * Units.PER_METRE


func _things(type: String) -> Array[Node]:
	return get_tree().current_scene.find_children("*", type, true, false)


func _container(loot: String) -> LootContainer:
	for node: Node in _things("LootContainer"):
		if String((node as LootContainer).loot()) == "loot.first_playable." + loot:
			return node as LootContainer
	return null


func _locked_door(key: String) -> MapDoor:
	for node: Node in _things("MapDoor"):
		if (node as MapDoor).marker.text("key") == key:
			return node as MapDoor
	return null


## Goes to a thing and uses it, and turns to fight what comes after the player on the way.
func _reach(thing: Node2D) -> bool:
	for _leg: int in 40:
		if not await _clear_hunters():
			return false
		if await _bot.use(thing, 1.5):
			return true
	return false


## Goes to a container, searches it, takes everything and closes the screen again.
func _loot(loot: String) -> bool:
	if not await _reach(_container(loot)):
		return false
	var screen: InventoryScreen = (
		get_tree().get_first_node_in_group(InventoryScreen.GROUP) as InventoryScreen
	)
	assert_true(screen.visible, "searching opens the inventory")
	screen.take_all()
	await _bot.press(&"inventory")
	return not get_tree().paused


## Fights whatever hunts the player, heals, and reports whether the player is still alive.
func _clear_hunters(reach_m: float = 9.0) -> bool:
	await _answer_choice()
	await _heal()
	for _round: int in 12:
		var enemy: Infected = _nearest(reach_m)
		if enemy == null:
			break
		await _bot.fight(enemy, 25.0)
		await _heal()
	return _health() > 0.0


## Uses medicine until the player is fit for the next fight, or there is none left.
func _heal() -> void:
	for _dose: int in 4:
		var bleeds: bool = CombatWounds.of(_bot.player).has(CombatWounds.BLEEDING)
		if _health() <= 0.0 or (_health() >= FIT_HEALTH and not bleeds):
			return
		await _bot.press(&"quick_heal")


## Enough bites offer a mutation, and the game waits until the player has picked one.
func _answer_choice() -> void:
	for layer: Node in _things("ViralChoiceLayer"):
		if (layer as ViralChoiceLayer).screen != null:
			for pressed: bool in [true, false]:
				var event: InputEventAction = InputEventAction.new()
				event.action = &"ui_accept"
				event.pressed = pressed
				Input.parse_input_event(event)
				await _bot.frames(5)
			assert_false(get_tree().paused, "picking a mutation lets the game go on")


func _nearest(reach_m: float) -> Infected:
	var best: Infected = null
	var best_distance: float = Units.m(reach_m)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		var distance: float = infected.global_position.distance_to(_bot.player.global_position)
		var is_hunting: bool = infected.state in [Infected.State.CHASE, Infected.State.ATTACK]
		if is_hunting and distance < best_distance:
			best = infected
			best_distance = distance
	return best


func _health() -> float:
	return HealthComponent.of(_bot.player).health


func test_the_whole_room_from_start_to_finish() -> void:
	assert_eq(GameClock.phase(), GameClock.DUSK)
	assert_true(await _loot("bedside"), "bedside crate")
	assert_eq(_inventory().held().item_id, &"item.baseball_bat", "a weapon goes into the hand")
	InventoryComponent.of(_bot.player).give(ItemStack.create(&"item.torch"))
	await _bot.press(&"torch")
	assert_true(TorchLight.of(_bot.player).enabled)

	assert_false(_locked_door("item.gate_key").use(_bot.player), "the gate is locked")
	var goals: Array[String] = ["garage", "office"]
	for goal: String in goals:
		var arrived: bool = false
		for _attempt: int in 6:
			assert_true(await _clear_hunters(), "alive on the way to the %s" % goal)
			var door: MapDoor = _locked_door("item.shop_key")
			if goal == "office" and door.is_locked:
				await _reach(door)
			arrived = await _loot(goal)
			if arrived:
				break
		assert_true(arrived, goal)
	assert_eq(_inventory().count_of(&"item.gate_key"), 1)

	watch_signals(Events.progress)
	for _attempt: int in 6:
		if not await _clear_hunters():
			fail_test("died on the way to the gate")
			return
		if _locked_door("item.gate_key").is_locked:
			await _reach(_locked_door("item.gate_key"))
		else:
			await _bot.go_to(_cell(46, 15), 8.0, 30.0)
		if GameFlow.state == GameFlow.State.ENDING:
			break
	await _bot.frames(10)
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [FirstPlayable.ENDING])
	assert_eq(GameFlow.state, GameFlow.State.ENDING)


func test_a_saved_room_comes_back_as_it_was_left() -> void:
	assert_true(await _loot("bedside"))
	var living: int = get_tree().get_node_count_in_group(Groups.INFECTED)
	var victim: Infected = get_tree().get_first_node_in_group(Groups.INFECTED) as Infected
	HealthComponent.of(victim).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	var door: MapDoor = _things("MapDoor")[0] as MapDoor
	var door_id: StringName = door.marker.save_id
	door.open()
	var at: Vector2 = _bot.player.global_position
	await _flow.open_menu()
	await _flow.continue_game()
	assert_almost_eq(_bot.player.global_position, at, Vector2.ONE)
	assert_eq(_inventory().count_of(&"item.bandage"), 2)
	assert_true(_container("bedside").is_opened)
	assert_true(ItemStorage.of(_container("bedside")).grid.is_empty())
	assert_eq(get_tree().get_node_count_in_group(Groups.INFECTED), living - 1)
	for node: Node in _things("MapDoor"):
		if (node as MapDoor).marker.save_id == door_id:
			assert_true((node as MapDoor).is_open)


## The night wakes the sleeper for every attack. Between them the bed skips time as ever.
func test_the_bed_leads_through_the_night_and_saves() -> void:
	var bed: HideoutBed = _things("HideoutBed")[0] as HideoutBed
	var director: NightDirector = NightDirector.current(get_tree())
	var waves: Array[int] = []
	NightDirector.events().wave_released.connect(
		func(index: int, _units: int) -> void: waves.append(index)
	)
	var is_awake: Callable = func() -> bool: return not bed.is_sleeping
	var is_quiet: Callable = func() -> bool:
		for infected: Infected in director.living():
			HealthComponent.of(infected).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
		return bed.problem() == &""
	for _attempt: int in 12:
		assert_true(await _bot.wait_until(is_quiet, 60.0), "it gets quiet: %s" % bed.problem())
		await _bot.use(bed)
		assert_true(await _bot.wait_until(is_awake, 10.0))
		if GameClock.phase() == GameClock.DAY:
			break
	await _bot.frames(5)
	assert_gt(waves.size(), 0, "somebody came")
	assert_eq(GameClock.phase(), GameClock.DAY)
	assert_eq(_saves.info(SLOT).kind, SaveInfo.MANUAL)


func test_the_roof_can_be_reached() -> void:
	_bot.player.call(&"place", _cell(17, 23), Layers.Level.STREET)
	await _bot.frames(5)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	assert_true(await _bot.use(_things("MapLink")[0] as Node2D))
	var is_up: Callable = func() -> bool:
		return LevelBody.level_of(_bot.player) == Layers.Level.ROOF
	assert_true(await _bot.wait_until(is_up, 2.0), "climbing takes a moment")
	assert_true(await _loot("roof"))
	assert_gt(_inventory().count_of(&"item.fire_axe"), 0)
