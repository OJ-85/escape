extends GutTest
## A run in a region, through the real flow and saves: start, streets, crossing and return.

const FOLDER: String = "user://test_worldgen"
const SLOT: StringName = &"slot_1"
const TOWN: StringName = &"region.sandbox.town"
const FIELD: StringName = &"region.sandbox.field"
const BRIDGE: StringName = &"crossing.sandbox_bridge"
const RUN_SEED: int = 5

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
	var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	_usual_play = [entry.resource_path, entry.params]
	RegionPlay.play_instead(TOWN)
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	_bot = Bot.new(get_tree())
	await _flow.new_game(SLOT, RUN_SEED)


func after_each() -> void:
	Bot.let_go()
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
	RegionService.current().reset()
	GameClock.reset()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


func _play() -> RegionPlay:
	return RegionPlay.current(get_tree())


func _cell_of_player() -> Vector2i:
	return _play().plan.world_to_cell(_play().player.global_position)


func _go_to_bridge() -> RegionCrossing:
	_play().player.call(&"place", _play().plan.cell_to_world(_play().plan.crossing_cell(BRIDGE)), 1)
	WorldStreamer.current(get_tree()).load_now(_play().player.global_position)
	await _bot.frames(5)
	return get_tree().current_scene.find_children("*", "RegionCrossing", true, false)[0]


## Loading them in the street would stop the game for a moment.
func test_what_a_region_needs_is_loaded_before_play() -> void:
	var stock: RegionStock = _play().stock
	var missing: Array[String] = []
	for location: MapLocation in _play().find_children("*", "MapLocation", true, false):
		for part: MapPart in location.parts:
			for id: String in part.prop_assets:
				if not stock.holds(id):
					missing.append(id)
			for marker: Dictionary in part.markers:
				var enemy: String = (marker["props"] as Dictionary).get("enemy", "")
				if (
					enemy != ""
					and not stock.holds(
						(Content.enemies.get_def(StringName(enemy)) as EnemyDef).scene
					)
				):
					missing.append(enemy)
	assert_eq(missing, [] as Array[String])


func test_a_run_starts_in_the_start_location() -> void:
	assert_eq(RegionService.current().region_id, TOWN)
	assert_eq(_cell_of_player(), _play().plan.start_cell())
	assert_eq(_play().crowd.population.total(0), 40)


func test_a_crossing_opens_once_and_leads_both_ways() -> void:
	RegionDef.find(FIELD).crossings[0]["open"] = false
	var layout: Dictionary = _play().plan.to_dict()
	watch_signals(Events.ui)
	var crossing: RegionCrossing = await _go_to_bridge()
	await _bot.use(crossing, 10.0)
	assert_eq(RegionService.current().region_id, TOWN)
	assert_signal_emitted_with_parameters(
		Events.ui, "toast_requested", [&"worldgen.crossing.closed", {}]
	)

	RegionService.current().open_crossing(BRIDGE)
	(crossing.get_node("Interactable") as Interactable).interact(_play().player)
	await _bot.wait_until(func() -> bool: return _is_playing_in(FIELD), 20.0)
	assert_true(_is_playing_in(FIELD))
	assert_eq(_cell_of_player(), _play().plan.crossing_cell(BRIDGE), "arrives at the other end")

	await RegionService.current().travel(BRIDGE)
	assert_true(_is_playing_in(TOWN), "it is still open from this side")
	assert_eq(_cell_of_player(), _play().plan.crossing_cell(BRIDGE))
	assert_eq_deep(_play().plan.to_dict(), layout)
	RegionDef.find(FIELD).crossings[0]["open"] = true


func _is_playing_in(region_id: StringName) -> bool:
	return (
		GameFlow.state == GameFlow.State.PLAYING
		and _play() != null
		and _play().plan != null
		and _play().plan.def.id == region_id
	)


func test_dropped_things_stay_in_their_region() -> void:
	var inventory: InventoryComponent = InventoryComponent.of(_play().player)
	inventory.give(ItemStack.create(&"item.scrap", 3))
	for grid: ItemGrid in inventory.grids():
		for index: int in grid.size():
			if grid.at(index) != null and grid.at(index).item_id == &"item.scrap":
				inventory.drop(grid, index)
	await _bot.frames(5)
	assert_eq(_pickups(), 1)
	await RegionService.current().travel(BRIDGE)
	await _bot.frames(5)
	assert_eq(_pickups(), 0)
	await RegionService.current().travel(BRIDGE)
	await _bot.frames(5)
	assert_eq(_pickups(), 1)


func _pickups() -> int:
	return get_tree().current_scene.find_children("*", "ItemPickup", true, false).size()


func test_continuing_opens_the_same_region_at_the_same_place() -> void:
	await RegionService.current().travel(BRIDGE)
	var home: Vector2 = _play().plan.cell_to_world(_play().plan.start_cell())
	_play().player.call(&"place", home, 1)
	await _flow.open_menu()
	await _flow.continue_game()
	assert_true(_is_playing_in(FIELD))
	assert_almost_eq(_play().player.global_position, home, Vector2.ONE)


func test_infected_come_and_go_out_of_sight() -> void:
	GameClock.set_time(1, 0.5)
	var crowd: RegionCrowd = _play().crowd
	var nearest: float = INF
	var most: int = 0
	var health: HealthComponent = HealthComponent.of(_play().player)
	health.invulnerable = true
	var seen: Dictionary[int, bool] = {}
	for place: RegionPlace in _play().plan.places:
		_play().player.call(
			&"place", _play().plan.cell_to_world(place.cell + place.info().exits[0]), 1
		)
		for infected: Infected in _roaming():
			seen[infected.get_instance_id()] = true
		for _check: int in 6:
			await _bot.frames(10)
			for infected: Infected in _roaming():
				if not seen.has(infected.get_instance_id()):
					seen[infected.get_instance_id()] = true
					nearest = minf(
						nearest,
						infected.global_position.distance_to(_play().player.global_position)
					)
			most = maxi(most, crowd.live_count())
		assert_eq(crowd.population.total(0), 40, "nobody is lost or doubled")
	assert_gt(most, 2)
	assert_gt(Units.to_metres(nearest), 17.0, "outside the picture")
	_play().player.call(&"place", Vector2(-100000, 0), 1)
	await _bot.frames(60)
	assert_eq(crowd.live_count(), 0)


## Those of the crowd have no save ID, unlike those that maps place.
func _roaming() -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if (node as Infected).save_id() == &"":
			result.append(node as Infected)
	return result


func test_a_killed_infected_stays_dead_and_a_live_one_stays_alive() -> void:
	GameClock.set_time(1, 0.5)
	HealthComponent.of(_play().player).invulnerable = true
	var crowd: RegionCrowd = _play().crowd
	for place: RegionPlace in _play().plan.places:
		_play().player.call(
			&"place", _play().plan.cell_to_world(place.cell + place.info().exits[0]), 1
		)
		await _bot.frames(60)
		if crowd.live_count() >= 2:
			break
	assert_gt(crowd.live_count(), 1)
	var before: int = crowd.population.total(0) + crowd.population.total(1)
	var health: HealthComponent = HealthComponent.of(_roaming()[0])
	health.apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	await _bot.frames(40)
	var live: int = crowd.live_count()
	assert_eq(crowd.population.total(0) + crowd.population.total(1), before - 1)
	await _flow.open_menu()
	await _flow.continue_game()
	crowd = _play().crowd
	assert_eq(crowd.population.total(0) + crowd.population.total(1), before - 1)
	assert_eq(crowd.live_count(), live)


## An update redraws the town while a run is saved in it.
func test_a_saved_run_moves_to_a_new_layout() -> void:
	var def: RegionDef = RegionDef.find(TOWN)
	var place: RegionPlace = _play().plan.places[3]
	var id: StringName = place.location_id
	var spot: Vector2i = place.info().exits[0]
	_play().player.call(&"place", _play().plan.cell_to_world(place.cell + spot), 1)
	await _bot.frames(5)
	await _flow.open_menu()
	def.layout = 2
	var usual: Array[Dictionary] = def.landmarks.duplicate(true)
	for landmark: Dictionary in def.landmarks:
		landmark.erase("zone")
	def.landmarks.reverse()
	watch_signals(Events.ui)
	var events: RegionEvents = Events.domain(&"regions") as RegionEvents
	watch_signals(events)
	await _flow.continue_game()
	assert_true(_is_playing_in(TOWN))
	assert_signal_emitted_with_parameters(Events.ui, "toast_requested", [&"worldgen.moved", {}])
	var now: RegionPlace = _play().plan.place(id)
	if now != null:
		assert_eq(_cell_of_player() - now.cell, spot, "at the same door")
	assert_true(_play().fill.is_walkable(_cell_of_player()))
	var layout: Dictionary = _play().plan.to_dict()
	await _flow.open_menu()
	await _flow.continue_game()
	assert_eq_deep(_play().plan.to_dict(), layout)
	assert_signal_emit_count(events, "region_moved", 1, "it moves only once")
	def.layout = 1
	def.landmarks = usual
