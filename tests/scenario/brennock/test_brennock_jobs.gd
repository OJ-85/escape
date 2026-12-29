extends GutTest
## A bot does the ten jobs of the bus terminal in the real region: it takes each one in
## conversation, does it, and is paid. It is carried from place to place, and the dens and the
## Roost, which have tests of their own, are only marked as done.

const FOLDER: String = "user://test_brennock_jobs"
const SLOT: StringName = &"slot_1"
const RUN_SEED: int = 5
const TERMINAL: String = "bus_terminal"

var bot: Bot = null

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _usual_play: Array = []
var _quests: QuestLog = null


func before_each() -> void:
	# People appear only out of sight, but the bot arrives from nowhere.
	Content.tuning(&"npc").override("unseen_m", 0.0)
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	_usual_play = [entry.resource_path, entry.params]
	RegionPlay.play_instead(&"region.brennock")
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	bot = Bot.new(get_tree())
	await _flow.new_game(SLOT, RUN_SEED)
	HealthComponent.of(bot.player).invulnerable = true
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


func _put(at: Vector2, level: Layers.Level) -> void:
	bot.player.call(&"place", at, level)
	WorldStreamer.current(get_tree()).load_now(at)
	await wait_physics_frames(3)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	await bot.seconds(0.8)


## Goes to where somebody lives. The terminal is too large to meet everybody in the middle.
func _go_to(who: String) -> void:
	for node: Node in get_tree().current_scene.find_children("*", "MapLocation", true, false):
		var place: MapLocation = node as MapLocation
		if place.location_id != StringName("location.brennock." + TERMINAL):
			continue
		for marker: MapMarker in place.markers(&"spawn"):
			if marker.text("npc", "") == "npc.brennock." + who:
				await _put(marker.global_position() + Vector2(0, Units.m(0.9)), marker.level)


func _use(thing: Node2D, level: Layers.Level, hold_time: float = 0.5) -> void:
	for offset: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		bot.player.call(&"place", thing.global_position + offset * Units.m(0.9), level)
		await wait_physics_frames(5)
		if await bot.use(thing, hold_time + 1.5):
			return
	fail_test("%s cannot be used" % thing.name)


func _use_place(id: StringName, level: Layers.Level) -> void:
	await _put(StorySpot.find(get_tree(), id).position, level)
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		var place: StoryPlace = node as StoryPlace
		if place.place_id == id:
			await _use(place, level, place.hold_seconds)
			await bot.seconds(0.6)
			return
	fail_test("%s is not there" % id)


## Speaks with somebody of the terminal and gives these answers in order, then says goodbye.
func _talk(who: String, answers: Array[String]) -> void:
	var id: StringName = StringName("npc.brennock." + who)
	var people: NpcSystem = NpcSystem.current(get_tree())
	assert_true(await bot.wait_until(func() -> bool: return people.find(id) != null, 5.0), who)
	if is_failing():
		return
	var person: Npc = people.find(id)
	await _use(person, LevelBody.level_of(person))
	var stage: DialogueStage = DialogueStage.current(get_tree())
	var left: Array[String] = answers.duplicate()
	left.append("%s.bye" % who)
	for _step: int in 600:
		if not stage.is_open():
			break
		var screen: DialogueScreen = stage.screen
		if screen.is_revealed() and not screen.runner.choices.is_empty():
			_answer(screen, left)
		else:
			screen.proceed()
		await wait_physics_frames(2)
	left.erase("%s.bye" % who)
	assert_eq(left, [] as Array[String], "every answer was offered")
	await bot.seconds(0.6)


func _answer(screen: DialogueScreen, left: Array[String]) -> void:
	for index: int in screen.runner.choices.size():
		var key: String = (screen.runner.choices[index] as Dictionary)["text_key"]
		if not left.is_empty() and key == "brennock." + left[0]:
			left.pop_front()
			screen.answer(index)
			return


func _take(job: String, who: String) -> void:
	await _go_to(who)
	await _talk(who, ["job_%s.topic" % job, "job_%s.yes" % job])
	assert_eq(_state(job), QuestLog.ACTIVE, job)


func _state(job: String) -> StringName:
	return _quests.state_of(StringName("quest.brennock.job_" + job))


func _hand_in(job: String, who: String, answers: Array[String] = []) -> void:
	await _go_to(who)
	await _talk(who, answers)
	assert_eq(_state(job), QuestLog.COMPLETED, job)


func _carried(item: String) -> int:
	return InventoryComponent.of(bot.player).count_of(StringName("item." + item))


func test_what_people_ask_for() -> void:
	await _take("shelf", "novak")
	Debug.execute("give canned_food 6")
	await _hand_in("shelf", "novak")
	assert_eq(_carried("canned_food"), 0)
	assert_eq(_carried("lockpick"), 3)
	await _take("dressings", "raman")
	Debug.execute("give bandage 4")
	Debug.execute("give splint 1")
	await _hand_in("dressings", "raman")
	await _take("parts", "pike")
	Debug.execute("give scrap 10")
	Debug.execute("give electronics 4")
	await _hand_in("parts", "pike")


func test_what_lies_in_the_city() -> void:
	await _take("ledger", "novak")
	await _use_place(&"brennock.print.ledger", Layers.Level.STREET)
	await _hand_in("ledger", "novak", ["job_ledger.read"])
	assert_true(_quests.has_flag(&"brennock.ledger_read"))
	await _talk("novak", ["novak.ask_read"])
	await _take("records", "raman")
	await _use_place(&"brennock.hospital.records", Layers.Level.STREET)
	await _hand_in("records", "raman")
	await _take("marks", "alvarado")
	for place: String in ["hotel", "print", "hospital"]:
		await _use_place(StringName("brennock.mark." + place), Layers.Level.ROOF)
	await _hand_in("marks", "alvarado")


func test_dens_and_the_roost() -> void:
	var dens: Dictionary[String, String] = {
		"hotel": "novak", "morgue": "raman", "platforms": "pike"
	}
	var names: Dictionary[String, String] = {
		"hotel": "hotel", "morgue": "hospital", "platforms": "subway"
	}
	for job: String in dens:
		await _take(job, dens[job])
		var id: StringName = StringName("den.brennock." + names[job])
		DenSystem.current(get_tree()).state_of(id).is_cleared = true
		DenEvents.bus().den_cleared.emit(id)
		await bot.seconds(0.6)
		await _hand_in(job, dens[job])
	# Whoever broke the Roost before they were asked to is paid as well.
	_quests.set_flag(RoostFight.FLAG)
	await _hand_in("roost", "alvarado", ["job_roost.topic", "job.already"])
	assert_eq(_carried("flare_gun"), 1)
