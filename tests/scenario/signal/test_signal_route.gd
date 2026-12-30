extends GutTest
## A bot takes the Signal route in the real Brennock, from the lead on the board to the ending.
## It is carried from place to place. The siege is a quiet one here, because
## test_signal_siege.gd plays it.

const FOLDER: String = "user://test_signal"
const ROUTE: StringName = &"route.signal"
const MAST: StringName = &"quest.signal.mast"
const WREN: StringName = &"npc.act1.wren"

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _usual_scene: String = ""
var _usual_params: Dictionary = {}
var _bot: Bot = null
var _quests: QuestLog = null


func before_each() -> void:
	QuestDef.fixed_place = 0
	for key: String in ["broadcast.reel_minutes", "broadcast.spare_minutes"]:
		Content.tuning(&"signal").override(key, 12.0)
	Content.tuning(&"signal").override("siege.maximum", 0.0)
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	var play: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	_usual_scene = play.resource_path
	_usual_params = play.params
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)


func after_each() -> void:
	QuestDef.fixed_place = -1
	Content.tuning(&"signal").clear_overrides()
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
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	_saves.reset()
	_saves.folder = _usual_folder
	RegionService.current().reset()
	GameClock.reset()


func _marker(key: String, value: StringName) -> MapMarker:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(&"marker"):
			if marker.text(key, "") == String(value) and (key != "radio" or _is_at_mast(marker)):
				return marker
	fail_test("no marker with %s=%s" % [key, value])
	return null


## Wren can be called from several places.
func _is_at_mast(marker: MapMarker) -> bool:
	return marker.location.location_id == SignalMast.LOCATION


func _put(marker: MapMarker) -> void:
	var at: Vector2 = marker.global_position()
	WorldStreamer.current(get_tree()).load_now(at)
	_bot.player.call(&"place", at, marker.level)
	await _bot.frames(5)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	await _bot.seconds(1.2)


## Uses the nearest thing of a kind at a marker, from a side where there is room to stand.
func _use_at(marker: MapMarker, type: String) -> void:
	if is_failing():
		return
	await _put(marker)
	var best: Node2D = null
	for node: Node in get_tree().current_scene.find_children("*", type, true, false):
		var thing: Node2D = node as Node2D
		var distance: float = thing.global_position.distance_to(marker.global_position())
		if distance < 80.0 and (best == null or distance < _far(best, marker)):
			best = thing
	assert_not_null(best, "%s is there" % type)
	for offset: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var at: Vector2 = best.global_position + offset * Units.m(0.9)
		_bot.player.call(&"place", at, marker.level)
		await _bot.frames(5)
		if await _bot.use(best, 2.0):
			await _say()
			return
	fail_test("could not use %s at %s" % [type, marker.text("id", "the radio")])


func _far(thing: Node2D, marker: MapMarker) -> float:
	return thing.global_position.distance_to(marker.global_position())


func _use_place(place: StringName) -> void:
	await _use_at(_marker("id", place), "StoryPlace")


func _call_wren() -> void:
	await _use_at(_marker("radio", WREN), "NpcRadioSet")


## Always gives the first answer.
func _say() -> void:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	for _step: int in 800:
		# The last one of the route ends the run, and the world with it.
		if not is_instance_valid(stage):
			return
		if not stage.is_open():
			break
		if stage.screen.is_revealed() and not stage.screen.runner.choices.is_empty():
			stage.screen.answer(0)
		else:
			stage.screen.proceed()
		await _bot.frames(2)
	assert_false(stage.is_open(), "the conversation ends")
	await _bot.seconds(0.6)


func _give(item: StringName, count: int) -> void:
	InventoryComponent.of(_bot.player).give(ItemStack.create(item, count))
	await _bot.seconds(0.6)


func test_from_the_lead_to_the_ending() -> void:
	RegionPlay.play_instead(&"region.brennock")
	await _flow.new_game(&"slot_1", 3)
	_bot = Bot.new(get_tree())
	HealthComponent.of(_bot.player).invulnerable = true
	_quests = QuestLog.current(get_tree())
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	_quests.set_flag(&"act1.signal_lead")
	_quests.set_flag(&"act1.wren_trust")
	await _bot.seconds(0.6)
	escape.choose(ROUTE)
	await _bot.seconds(0.6)
	await _prepare()
	for item: StringName in [
		&"item.evidence_orders", &"item.evidence_ledger", &"item.evidence_tape"
	]:
		await _give(item, 1)
	escape.fill_bag(ROUTE)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY, "everything on the board is done")
	if is_failing():
		return
	await _last_night(escape)


func _prepare() -> void:
	assert_eq(_quests.stage_of(MAST), &"look", "choosing the route starts the work")
	await _use_place(&"brennock.mast.transmitter")
	assert_eq(_quests.stage_of(MAST), &"valve")
	await _use_place(&"brennock.hospital.xray")
	HeistSystem.current(get_tree()).finish(HeistSystem.WON)
	await _bot.seconds(0.4)
	await _give(&"item.electronics", 4)
	assert_eq(_quests.stage_of(MAST), &"fit")
	await _use_place(&"brennock.mast.transmitter")
	assert_eq(_quests.stage_of(MAST), &"fuel")
	await _give(&"item.fuel", 2)
	await _use_place(&"brennock.mast.generator")
	assert_eq(_quests.stage_of(MAST), &"feed")
	await _use_place(&"brennock.mast.top")
	assert_eq(_quests.stage_of(MAST), &"wren")
	await _call_wren()
	assert_eq(_quests.state_of(MAST), QuestLog.COMPLETED)


func _last_night(escape: EscapeSystem) -> void:
	# The world is gone once the ending has begun.
	var clock: CauterizeClock = escape.clock
	GameClock.advance_to_hour(5.0)
	assert_true(escape.begin(ROUTE))
	await _put(_marker("id", &"brennock.mast.transmitter"))
	var system: SignalSystem = SignalSystem.current(get_tree())
	system.mast.home().power.add_fuel(10.0)
	system.mast.home().power.switch(true)
	var transmitter: SignalTransmitter = SignalTransmitter.current(get_tree())
	assert_true(await _bot.use(transmitter, 5.0), "goes on the air")
	for _step: int in 400:
		if not system.is_siege() or is_failing():
			break
		if not system.broadcast.is_feed_up:
			await _use_at(_marker("id", &"brennock.mast.top"), "SignalFeed")
			await _put(_marker("id", &"brennock.mast.transmitter"))
		elif transmitter.task() != SignalTransmitter.Task.NONE:
			await _bot.use(transmitter, 5.0)
		await _bot.seconds(0.5)
	assert_eq(_quests.stage_of(SignalSystem.FINALE), &"answer", "the corridor is open")
	watch_signals(Events.progress)
	await _call_wren()
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"signal"])
	assert_eq(clock.fate(), CauterizeClock.STOPPED)
	var pages: Array[StringName] = []
	for slide: EndingSlide in EscapeOutcome.last.slides:
		pages.append(slide.text_key)
	assert_has(pages, &"ending.signal.heard")
	assert_has(pages, &"ending.signal.count", "no list from Osei, so a number")
	assert_does_not_have(pages, &"ending.signal.reyes", "who was never asked")
