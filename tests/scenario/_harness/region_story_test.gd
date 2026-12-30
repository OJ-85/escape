class_name RegionStoryTest
extends GutTest
## Base of tests in which a bot plays a story in the real regions, through the real flow. It is
## carried from place to place, because the tests of each region walk its streets.

const FOLDER: String = "user://test_region_story"
const SLOT: StringName = &"slot_1"
const RUN_SEED: int = 3

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _usual_scene: String = ""
var _usual_params: Dictionary = {}
var _bot: Bot = null
var _quests: QuestLog = null


func before_each() -> void:
	# The tests know where things are, so they are where they were first.
	QuestDef.fixed_place = 0
	# People appear only out of sight, but the bot arrives from nowhere.
	Content.tuning(&"npc").override("unseen_m", 0.0)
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


func _open(region: StringName) -> void:
	RegionPlay.play_instead(region)
	await _flow.new_game(SLOT, RUN_SEED)
	_settle_in()
	await _bot.seconds(0.6)


## Travelling opens a new world, so the bot has to find its feet each time.
func _settle_in() -> void:
	Bot.let_go()
	_bot = Bot.new(get_tree())
	HealthComponent.of(_bot.player).invulnerable = true
	_quests = QuestLog.current(get_tree())


## The first marker of the open region that has this value under this key.
func _marker(type: StringName, key: String, value: StringName) -> MapMarker:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(type):
			if marker.text(key, "") == String(value):
				return marker
	fail_test("no %s with %s=%s" % [type, key, value])
	return null


func _put(marker: MapMarker) -> void:
	# A step aside, since nobody comes home to a spot that the player stands on.
	var at: Vector2 = marker.global_position() + Vector2(0, 4)
	WorldStreamer.current(get_tree()).load_now(at)
	_bot.player.call(&"place", at, marker.level)
	await _bot.frames(5)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	# People take their places about twice a second.
	await _bot.seconds(1.2)


## Uses a thing from a side where there is room to stand.
func _use_near(thing: Node2D, marker: MapMarker, hold: float) -> bool:
	for offset: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var at: Vector2 = thing.global_position + offset * Units.m(0.9)
		_bot.player.call(&"place", at, marker.level)
		await _bot.frames(5)
		if await _bot.use(thing, hold + 1.5):
			return true
	return false


func _talk(npc_id: StringName, wanted: Array[String] = []) -> void:
	var home: MapMarker = null if is_failing() else _marker(&"spawn", "npc", npc_id)
	if home == null:
		return
	await _put(home)
	var person: Npc = NpcSystem.current(get_tree()).find(npc_id)
	assert_not_null(person, "%s is at home" % npc_id)
	if person != null:
		assert_true(await _use_near(person, home, 0.0), "reached %s" % npc_id)
		await _say(wanted)


func _use(place_id: StringName) -> void:
	var marker: MapMarker = null if is_failing() else _marker(&"marker", "id", place_id)
	if marker == null:
		return
	await _put(marker)
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		var place: StoryPlace = node as StoryPlace
		if place.place_id == place_id:
			assert_true(await _use_near(place, marker, place.hold_seconds), "used %s" % place_id)
			await _say([])
			return
	fail_test("%s is not loaded" % place_id)


## Gives the wanted answers where they are offered, and otherwise the last one.
func _say(wanted: Array[String]) -> void:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	var left: Array[String] = wanted.duplicate()
	for _step: int in 800:
		if not stage.is_open():
			break
		var choices: Array = stage.screen.runner.choices
		if stage.screen.is_revealed() and not choices.is_empty():
			var pick: int = choices.size() - 1
			for index: int in choices.size():
				var key: String = (choices[index] as Dictionary)["text_key"]
				if key in left:
					left.erase(key)
					pick = index
					break
			stage.screen.answer(pick)
		else:
			stage.screen.proceed()
		await _bot.frames(2)
	assert_false(stage.is_open(), "the conversation ends")
	assert_eq(left, [] as Array[String], "every wanted answer was offered")
	await _bot.seconds(0.6)


## Goes through a gate that the story has opened, as the player would.
func _cross(crossing: StringName, region: StringName) -> void:
	if is_failing():
		return
	assert_true(RegionService.current().is_open(crossing), "%s is open" % crossing)
	assert_true(await RegionService.current().travel(crossing), "travelled by %s" % crossing)
	assert_eq(RegionService.current().region_id, region)
	_settle_in()
	await _bot.seconds(0.6)
