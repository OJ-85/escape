extends GutTest
## A bot takes the Air route in the real regions: every step of the preparations, the night at
## Tanner Field, and the flight, up to the ending. It is carried from place to place, because the
## tests of each region walk its ground. The work in the night is shorter than in the game.

const Autopilot: GDScript = preload("res://tests/unit/air/air_autopilot.gd")
const FOLDER: String = "user://test_air_route"
const SLOT: StringName = &"slot_1"
const ROUTE: StringName = &"route.air"
const PILOT: StringName = &"npc.air.pilot"

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _usual_scene: String = ""
var _usual_params: Dictionary = {}
var _bot: Bot = null
var _quests: QuestLog = null
var _escape: EscapeSystem = null


func before_each() -> void:
	QuestDef.fixed_place = 0
	# People appear only out of sight, but the bot arrives from nowhere.
	Content.tuning(&"npc").override("unseen_m", 0.0)
	Content.tuning(&"air").override("defence.work_seconds", 14.0)
	Content.tuning(&"air").override("defence.spool_seconds", 2.0)
	Content.tuning(&"air").override("defence.wave.first_s", 2.0)
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	var play: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	_usual_scene = play.resource_path
	_usual_params = play.params
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)


func after_each() -> void:
	QuestDef.fixed_place = -1
	Content.tuning(&"npc").clear_overrides()
	Content.tuning(&"air").clear_overrides()
	Bot.let_go()
	_flow.autosave.stop()
	var opened: Node = get_tree().current_scene
	if opened != null:
		opened.free()
	get_tree().current_scene = _test_scene
	GameFlow.force(GameFlow.State.BOOT)
	var play: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	play.resource_path = _usual_scene
	play.params = _usual_params
	_empty_folder()
	_saves.reset()
	_saves.folder = _usual_folder
	RegionService.current().reset()
	GameClock.reset()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


# --- What the bot can do


## With `with_plan` the route is already chosen on the board.
func _open(region: StringName, with_plan: bool = true) -> void:
	RegionPlay.play_instead(region)
	await _flow.new_game(SLOT, 3)
	Bot.let_go()
	_bot = Bot.new(get_tree())
	HealthComponent.of(_bot.player).invulnerable = true
	_quests = QuestLog.current(get_tree())
	_escape = EscapeSystem.current(get_tree())
	if with_plan:
		_quests.set_flag(&"main.air_lead")
		_escape.refresh()
		assert_true(_escape.choose(ROUTE))
	await _bot.seconds(0.6)


func _marker(type: StringName, key: String, value: StringName) -> MapMarker:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(type):
			if marker.text(key, "") == String(value):
				return marker
	fail_test("no %s with %s=%s" % [type, key, value])
	return null


func _put(at: Vector2, level: Layers.Level) -> void:
	WorldStreamer.current(get_tree()).load_now(at)
	_bot.player.call(&"place", at + Vector2(0, 4), level)
	await _bot.frames(5)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	# People take their places about twice a second.
	await _bot.seconds(1.2)


## Uses a thing from a side where there is room to stand.
func _use_near(thing: Node2D, level: Layers.Level, hold: float) -> bool:
	for offset: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var at: Vector2 = thing.global_position + offset * Units.m(0.9)
		_bot.player.call(&"place", at, level)
		await _bot.frames(5)
		if await _bot.use(thing, hold + 1.5):
			return true
	return false


## `near` is the marker that brings the place into the world.
func _use(place_id: StringName, near: StringName) -> void:
	var marker: MapMarker = _marker(&"marker", "id", near)
	await _put(marker.global_position(), marker.level)
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		var place: StoryPlace = node as StoryPlace
		if place.place_id == place_id:
			var used: bool = await _use_near(place, marker.level, place.hold_seconds)
			assert_true(used, "used %s" % place_id)
			await _finish_talk([])
			return
	fail_test("%s is not loaded" % place_id)


## Gives the wanted answers where they are offered, and otherwise the last one.
func _finish_talk(wanted: Array[String]) -> void:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	for _step: int in 800:
		if not stage.is_open():
			break
		var choices: Array = stage.screen.runner.choices
		if stage.screen.is_revealed() and not choices.is_empty():
			var pick: int = choices.size() - 1
			for index: int in choices.size():
				if (choices[index] as Dictionary)["text_key"] in wanted:
					pick = index
			stage.screen.answer(pick)
		else:
			stage.screen.proceed()
		await _bot.frames(2)
	assert_false(stage.is_open(), "the conversation ends")
	await _bot.seconds(0.6)


func _give(item: StringName, count: int) -> void:
	InventoryComponent.of(_bot.player).give(ItemStack.create(item, count))


func _has(item: StringName) -> int:
	return InventoryComponent.of(_bot.player).count_of(item)


## At a bench, without walking home to it.
func _filter_fuel() -> void:
	var system: CraftingSystem = CraftingSystem.current(get_tree())
	var bench: CraftingStation = system.station_of(&"test_bench", &"workbench")
	var recipe: RecipeDef = (
		Content.registry(&"recipes").get_def(&"recipe.aviation_fuel") as RecipeDef
	)
	for _can: int in 4:
		assert_true(bench.offers(recipe))
		assert_true(InventoryComponent.of(_bot.player).spend(&"item.fouled_fuel", 1))
		bench.add(recipe)
	bench.advance(60.0)
	assert_true(bench.collect(InventoryComponent.of(_bot.player)))


func _field() -> AirField:
	return AirField.current(get_tree())


## Up to the moment the generator lights the field.
func _start_the_night() -> void:
	Debug.execute("air begin")
	await _bot.seconds(0.3)
	assert_eq(_quests.stage_of(AirField.FINALE), &"arrive")
	await _put_at_plane()
	assert_eq(_quests.stage_of(AirField.FINALE), &"fit")
	await _use(&"air.helicopter.fit", &"coldwater.tanner.plane")
	assert_eq(_quests.stage_of(AirField.FINALE), &"dusk")
	await _use(&"air.cot.rest", &"coldwater.tanner.hangar")
	assert_eq(GameClock.phase(), &"dusk")
	assert_eq(_quests.stage_of(AirField.FINALE), &"hold")
	await _put_at_plane()
	assert_not_null(_field().defence)


func _put_at_plane() -> void:
	var plane: MapMarker = _marker(&"marker", "id", &"coldwater.tanner.plane")
	await _put(plane.global_position(), plane.level)


# --- The tests


func test_the_valley_gives_the_pilot_the_fuel_and_the_lights() -> void:
	await _open(&"region.coldwater")
	await _use(&"air.helicopter.look", &"coldwater.tanner.plane")
	assert_true(_quests.has_flag(&"air.looked"))
	_give(&"item.suppressant", 2)
	var tower: MapMarker = _marker(&"marker", "id", &"coldwater.fire_tower.foot")
	await _put(tower.global_position(), tower.level)
	var pilot: Npc = NpcSystem.current(get_tree()).find(PILOT)
	assert_not_null(pilot, "Lou is at the tower")
	assert_true(await _use_near(pilot, tower.level, 0.0))
	await _finish_talk(["air.pilot.first_c1", "air.pilot.need_c1"])
	assert_true(_quests.has_flag(&"air.pilot"))
	assert_eq(_has(&"item.suppressant"), 0)
	await _use(&"air.tank.pump", &"coldwater.tanner.plane")
	assert_eq(_has(&"item.fouled_fuel"), 4)
	_give(&"item.cloth", 4)
	_filter_fuel()
	assert_eq(_has(&"item.aviation_fuel"), 4)
	_give(&"item.electronics", 2)
	await _bot.seconds(0.3)
	await _use(&"air.generator.mend", &"coldwater.tanner.plane")
	assert_true(_quests.has_flag(&"air.lights"))
	assert_true(_field().has_light())


func test_brennock_has_the_rotor_blade() -> void:
	await _open(&"region.brennock")
	_quests.set_flag(&"air.looked")
	await _bot.seconds(0.3)
	await _use(&"brennock.crash.rotor", &"brennock.crash.rotor")
	assert_eq(_has(&"item.rotor_blade"), 1)


func test_the_buffer_has_the_instruments() -> void:
	await _open(&"region.buffer")
	_quests.set_flag(&"air.looked")
	await _bot.seconds(0.3)
	await _use(&"buffer.drone_shed.log", &"buffer.drone_shed.log")
	HeistSystem.current(get_tree()).finish(HeistSystem.WON)
	await _bot.seconds(0.4)
	assert_eq(_has(&"item.avionics"), 1)


func test_the_night_and_the_flight_lead_to_the_ending() -> void:
	await _open(&"region.coldwater", false)
	await _start_the_night()
	var restarts: int = 0
	for _step: int in 600:
		if _quests.stage_of(AirField.FINALE) != &"hold":
			break
		if _field().defence != null and not _field().defence.has_power:
			restarts += 1
			_field().restart_power()
		await _bot.frames(6)
	assert_eq(restarts, 3)
	assert_eq(_quests.stage_of(AirField.FINALE), &"board")
	await _use(&"air.helicopter.board", &"coldwater.tanner.plane")
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	var flight: AirFlightLayer = _field().flight
	assert_not_null(flight)
	if flight == null:
		return
	var pilot: Autopilot = Autopilot.new() as Autopilot
	flight.autopilot = pilot.steer
	for _step: int in 60 * 120:
		if get_tree().current_scene is EndingScreen:
			break
		await get_tree().physics_frame
	var ending: EndingScreen = get_tree().current_scene as EndingScreen
	assert_not_null(ending, "the ending is shown")
	if ending != null:
		assert_eq(ending.outcome.ending_id, &"air")
		assert_true(PILOT in ending.outcome.survivors)


func test_a_lost_helicopter_can_be_tried_again() -> void:
	await _open(&"region.coldwater", false)
	await _start_the_night()
	Content.tuning(&"air").override("defence.work_seconds", 1000.0)
	var night: AirDefence = _field().defence
	assert_true(
		await _bot.wait_until(func() -> bool: return night.hull < night.hull_max(), 60.0),
		"what comes out of the dark tears at the helicopter"
	)
	_field().defence.damage(1000.0)
	await _bot.seconds(0.5)
	assert_eq(_quests.stage_of(AirField.FINALE), &"")
	assert_null(_field().defence)
	assert_eq(_escape.state_of(ROUTE), &"ready")
	assert_true(_escape.begin(ROUTE))
	await _bot.seconds(0.3)
	assert_eq(_quests.stage_of(AirField.FINALE), &"fit", "it is there already")
