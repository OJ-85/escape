extends GutTest
## Companions in a real run: the call on the radio, the way into another region, and going on
## from a save.

const FOLDER: String = "user://test_companions"
const TEO: StringName = CompanionWitness.TEO
const HALL: StringName = &"quest.act1.hall"

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _usual_play: Array = []
var _bot: Bot = null


func _start(region_id: StringName) -> void:
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	_usual_play = [entry.resource_path, entry.params]
	RegionPlay.play_instead(region_id)
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	_bot = Bot.new(get_tree())
	await _flow.new_game(&"slot_1", 5)
	HealthComponent.of(_player()).invulnerable = true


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


func _player() -> Node2D:
	return RegionPlay.current(get_tree()).player


func _system() -> CompanionSystem:
	return CompanionSystem.current(get_tree())


func _is_beside() -> bool:
	var npc: Npc = _system().find(TEO)
	return npc != null and npc.global_position.distance_to(_player().global_position) < Units.m(5.0)


func test_the_call_on_the_radio_begins_the_quest() -> void:
	await _start(&"region.millrace")
	var quests: QuestLog = QuestLog.current(get_tree())
	quests.start(HALL, true)
	for stage: Dictionary in (Content.quests.get_def(HALL) as QuestDef).stages:
		for objective: Dictionary in stage["objectives"]:
			quests.finish_objective(HALL, StringName(objective["id"] as String))
		await _bot.frames(3)
	assert_eq(quests.state_of(HALL), QuestLog.COMPLETED)
	GameClock.set_time(3, 12.0)
	await _bot.seconds(2.0)
	assert_eq(quests.state_of(&"quest.companions.teo"), QuestLog.ACTIVE)


func test_a_follower_comes_along_to_the_next_region_and_back_from_a_save() -> void:
	await _start(&"region.sandbox.town")
	Debug.execute("companion companions.teo here")
	await _bot.seconds(1.0)
	assert_true(_is_beside())
	await RegionService.current().travel(&"crossing.sandbox_bridge")
	await _bot.seconds(1.5)
	assert_eq(RegionService.current().region_id, &"region.sandbox.field")
	assert_true(_is_beside(), "crossed the bridge too")
	_system().give_order(TEO, CompanionState.WAIT)
	var spot: Vector2 = _system().find(TEO).global_position
	await _flow.open_menu()
	await _flow.continue_game()
	await _bot.seconds(1.5)
	assert_eq(_system().state_of(TEO).order, CompanionState.WAIT)
	assert_almost_eq(_system().find(TEO).global_position, spot, Vector2.ONE * 16.0)
	# Left behind on the other side.
	await RegionService.current().travel(&"crossing.sandbox_bridge")
	await _bot.seconds(1.0)
	assert_null(_system().find(TEO))
	await RegionService.current().travel(&"crossing.sandbox_bridge")
	await _bot.seconds(1.0)
	assert_almost_eq(_system().find(TEO).global_position, spot, Vector2.ONE * 16.0)
