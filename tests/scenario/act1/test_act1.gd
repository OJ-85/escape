extends GutTest
## A bot plays Act 1 from a new game to the open bridge, through the real flow, maps, people and
## radio. After the first thing that goes wrong it does no more. It is carried from place to
## place, because tests/scenario/millrace walks the streets, and the infected are removed where
## they would only make the result a matter of luck.

const FOLDER: String = "user://test_act1"
const SLOT: StringName = &"slot_1"
const RUN_SEED: int = 3
const PRUITT: StringName = &"npc.millrace.pruitt"
const BYE: Array[String] = [
	"act1.calloway.hub_c4",
	"act1.dunn.hub_c3",
	"act1.haddad.hub_c3",
	"act1.marsh.hub_c5",
	"millrace.pruitt.bye"
]

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _bot: Bot = null
var _quests: QuestLog = null


func before_each() -> void:
	# People appear only out of sight, but the bot arrives from nowhere.
	Content.tuning(&"npc").override("unseen_m", 0.0)
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	_bot = Bot.new(get_tree())
	await _flow.new_game(SLOT, RUN_SEED)
	HealthComponent.of(_bot.player).invulnerable = true
	_quests = QuestLog.current(get_tree())


func after_each() -> void:
	Content.tuning(&"npc").clear_overrides()
	Bot.let_go()
	_flow.autosave.stop()
	var opened: Node = get_tree().current_scene
	if opened != null:
		opened.free()
	get_tree().current_scene = _test_scene
	GameFlow.force(GameFlow.State.BOOT)
	_empty_folder()
	_saves.reset()
	_saves.folder = _usual_folder
	# Left alone, the story would start in the next test too.
	RegionService.current().reset()
	GameClock.reset()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


# --- What the bot can do


func _things(type: String) -> Array[Node]:
	return get_tree().current_scene.find_children("*", type, true, false)


func _location(place: String) -> MapLocation:
	for node: Node in _things("MapLocation"):
		if (node as MapLocation).location_id == StringName("location.millrace." + place):
			return node as MapLocation
	return null


func _put(at: Vector2, level: Layers.Level = Layers.Level.STREET) -> void:
	if is_failing():
		return
	WorldStreamer.current(get_tree()).load_now(at)
	_bot.player.call(&"place", at, level)
	WorldStreamer.current(get_tree()).load_now(at)
	await _bot.frames(5)
	_clear()
	# People take their places about twice a second, and so do quests that look around.
	await _bot.seconds(1.2)


func _go(place: String) -> void:
	var at: Vector2 = _location(place).markers(&"exit")[0].global_position()
	if place == "church":
		# In the hall, so that everybody in it is near enough to be there.
		at = _location(place).cell_to_world(Vector2i(26, 13))
	await _put(at)


func _clear() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))


## Stands beside a thing of a loaded place and uses it.
func _use(thing: Node2D, level: Layers.Level = Layers.Level.STREET) -> bool:
	if thing == null or is_failing():
		return false
	for offset: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		_bot.player.call(&"place", thing.global_position + offset * Units.m(0.9), level)
		await _bot.frames(5)
		if await _bot.use(thing, 1.5 + _hold(thing)):
			return true
	return false


func _hold(thing: Node2D) -> float:
	var place: StoryPlace = thing as StoryPlace
	return place.hold_seconds if place != null else 2.0


func _place(id: StringName) -> StoryPlace:
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		if (node as StoryPlace).place_id == id:
			return node as StoryPlace
	return null


func _call_wren(answers: Array[String]) -> void:
	if is_failing():
		return
	var nearest: Node2D = null
	for node: Node in _things("NpcRadioSet"):
		var radio: Node2D = node as Node2D
		if nearest == null or _far(radio) < _far(nearest):
			nearest = radio
	assert_true(await _use(nearest), "the radio answers")
	await _say(answers)


func _far(node: Node2D) -> float:
	return node.global_position.distance_to(_bot.player.global_position)


func _talk(npc_id: StringName, answers: Array[String] = []) -> void:
	if is_failing():
		return
	var people: NpcSystem = NpcSystem.current(get_tree())
	await _bot.wait_until(func() -> bool: return people.find(npc_id) != null, 5.0)
	var person: Npc = people.find(npc_id)
	if person == null:
		fail_test("%s is not here" % npc_id)
		return
	assert_true(await _use(person, LevelBody.level_of(person)), "reached %s" % npc_id)
	await _say(answers)


## Gives the answers in order. Where none is wanted any more, it says goodbye.
func _say(answers: Array[String]) -> void:
	if is_failing():
		return
	var stage: DialogueStage = DialogueStage.current(get_tree())
	var left: Array[String] = answers.duplicate()
	for _step: int in 600:
		if not stage.is_open():
			break
		var screen: DialogueScreen = stage.screen
		if screen.is_revealed() and not screen.runner.choices.is_empty():
			var index: int = _pick(screen.runner.choices, left)
			if index < 0:
				fail_test("no way on from %s" % [screen.runner.choices])
				return
			screen.answer(index)
		else:
			screen.proceed()
		await _bot.frames(2)
	assert_eq(left, [] as Array[String], "every answer was offered")
	await _bot.seconds(0.6)


func _pick(choices: Array, left: Array[String]) -> int:
	for index: int in choices.size():
		var key: String = (choices[index] as Dictionary)["text_key"]
		if not left.is_empty() and key == left[0]:
			left.pop_front()
			return index
	for index: int in choices.size():
		var key: String = (choices[index] as Dictionary)["text_key"]
		if key in BYE:
			return index
	return -1


func _expect(quest: String, stage: String) -> void:
	if is_failing():
		return
	await _bot.seconds(0.6)
	var id: StringName = StringName("quest.act1." + quest)
	assert_eq(_quests.state_of(id), QuestLog.ACTIVE, quest)
	assert_eq(_quests.stage_of(id), StringName(stage), quest)


func _expect_done(quest: String) -> void:
	if is_failing():
		return
	await _bot.seconds(0.6)
	assert_eq(_quests.state_of(StringName("quest.act1." + quest)), QuestLog.COMPLETED, quest)


func _claim(place: String) -> void:
	if is_failing():
		return
	await _go(place)
	for node: Node in _things("Hideout"):
		var home: Hideout = node as Hideout
		if home.area.location == _location(place):
			# The board to claim it hangs on a wall, away from the middle of the building.
			var board: Vector2 = _location(place).markers(&"hideout")[0].global_position()
			await _put(board + Vector2(0, Units.m(1)))
			await _bot.use(home, 10.0)
			assert_true(home.state.is_claimed, "claimed the " + place)


func _clear_den(id: StringName) -> void:
	if is_failing():
		return
	DenSystem.current(get_tree()).state_of(id).is_cleared = true
	DenEvents.bus().den_cleared.emit(id)
	await _bot.seconds(0.6)


func _wait_for_day(day: int) -> void:
	if is_failing():
		return
	while GameClock.day() < day:
		GameClock.advance(60.0)
		await _bot.frames(2)
		_clear()
	await _bot.seconds(0.6)


# --- The act


func test_a_bot_plays_act_one_from_start_to_finish() -> void:
	watch_signals(Events.progress)
	await _first_day()
	await _church_and_tower()
	await _jobs()
	await _gym_and_bridge()
	await _bot.frames(10)
	assert_signal_not_emitted(Events.progress, "ending_reached")
	assert_eq(GameFlow.state, GameFlow.State.PLAYING, "the run goes on in Brennock")


func _first_day() -> void:
	await _expect("band", "answer")
	await _bot.seconds(4.0)
	assert_false(NpcRadio.current(get_tree()).history.is_empty(), "the radio calls first")
	_clear()
	await _call_wren(
		[
			"act1.wren_first.a_c1",
			"act1.wren_first.more_c3",
			"act1.wren_first.out_c1",
			"act1.wren_first.where_c1"
		]
	)
	await _expect("band", "torch")
	InventoryComponent.of(_bot.player).give(ItemStack.create(&"item.torch"))
	await _expect("band", "walk")
	await _go("firehouse")
	await _expect_done("band")
	await _expect("engine_house", "claim")
	await _claim("firehouse")
	await _expect("engine_house", "night")
	await _wait_for_day(2)
	await _expect_done("engine_house")


func _church_and_tower() -> void:
	await _go("church")
	await _expect("hall", "meet")
	await _talk(PRUITT)
	await _talk(&"npc.act1.calloway")
	await _talk(&"npc.act1.dunn")
	await _expect_done("hall")
	await _go("water_tower")
	assert_true(await _use(_place(&"millrace.tower.top"), Layers.Level.ROOF), "spliced")
	await _expect("tower", "call")
	await _go("firehouse")
	await _call_wren(["act1.wren_board.a_c3", "act1.wren_board.first_c1"])
	await _expect("tower", "pin")
	var route: StringName = EscapeSystem.current(get_tree()).state_of(&"route.signal")
	assert_eq(route, EscapeSystem.KNOWN, "the first pin is on the board")
	var board: Node2D = null
	for node: Node in _things("EscapeBoard"):
		if board == null or _far(node as Node2D) < _far(board):
			board = node as Node2D
	assert_true(await _use(board), "the board opens")
	EscapeBoardLayer.current(get_tree()).screen.close()
	var is_back: Callable = func() -> bool: return GameFlow.state == GameFlow.State.PLAYING
	assert_true(await _bot.wait_until(is_back, 5.0), "the board closes")
	await _expect_done("tower")


func _jobs() -> void:
	await _go("church")
	await _talk(PRUITT, ["act1.job_food.topic", "act1.job_food.a_c1"])
	InventoryComponent.of(_bot.player).give(ItemStack.create(&"item.canned_food", 4))
	await _talk(PRUITT)
	await _expect_done("job_food")
	await _talk(&"npc.act1.haddad", ["act1.job_clinic.topic", "act1.job_clinic.a_c1"])
	await _clear_den(&"den.millrace.clinic")
	await _talk(&"npc.act1.haddad")
	await _expect_done("job_clinic")
	await _talk(&"npc.act1.dunn", ["act1.job_shop.topic", "act1.job_shop.a_c1"])
	await _claim("radio_shop")
	await _go("church")
	await _talk(&"npc.act1.dunn")
	await _expect_done("job_shop")
	# Calloway talks of the key first, because that is what the story waits for.
	await _expect("gym", "trail")
	await _talk(&"npc.act1.calloway", ["act1.calloway_key.a_c1"])
	await _expect("gym", "roof")
	await _talk(&"npc.act1.calloway", ["act1.job_letters.topic", "act1.job_letters.a_c1"])
	await _go("station")
	assert_true(await _use(_place(&"millrace.station.bag")), "found the bag")
	await _go("church")
	await _talk(&"npc.act1.calloway")
	await _expect_done("job_letters")
	assert_gt(Factions.current(get_tree()).reputation(&"faction.holdouts"), 30)


func _gym_and_bridge() -> void:
	await _go("school")
	await _put(_place_on_roof(), Layers.Level.ROOF)
	await _talk(&"npc.act1.marsh", ["act1.marsh.hub_c1", "act1.marsh.hub_c2"])
	await _expect("gym", "den")
	# The fight itself belongs to the tests of the dens.
	await _clear_den(&"den.millrace.school")
	await _expect_done("gym")
	assert_eq(InventoryComponent.of(_bot.player).count_of(&"item.bridge_key"), 1)
	await _expect("bridge", "wait")
	await _wait_for_day(6)
	await _expect("bridge", "gate")
	for marker: MapMarker in _location("river_bridge").markers(StorySpot.MARKER):
		if marker.text("id") == "millrace.bridge.gate":
			await _put(marker.global_position() + Vector2(0, Units.m(2)))
	assert_true(await _use(_place(&"millrace.bridge.gate")), "the gate opens")
	var is_open: Callable = func() -> bool:
		return RegionService.current().is_open(&"crossing.millrace_brennock")
	# The messages of five days wait in a row, because the bot slept through none of them.
	assert_true(await _bot.wait_until(is_open, 150.0), "Wren says goodbye and the way is open")


func _place_on_roof() -> Vector2:
	return _location("school").cell_to_world(Vector2i(45, 22))
