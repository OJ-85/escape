extends GutTest
## A bot takes the River route in the real Stacks: from the board through all six steps to the
## ending, in a storm and in a blackout. It is carried from place to place.

const FOLDER: String = "user://test_river"
const SLOT: StringName = &"slot_1"
const RUN_SEED: int = 3
const TIME_LIMIT_MS: int = 20000
const ROUTE: StringName = &"route.river"
const BRANDT: StringName = &"npc.main.brandt"
const MAGDA: StringName = &"npc.main.kowal"
const TAM: StringName = &"npc.stacks.tam"
const BOAT: StringName = &"stacks.dock.boat"

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _usual_scene: String = ""
var _usual_params: Dictionary = {}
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
	var play: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	_usual_scene = play.resource_path
	_usual_params = play.params
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)


func after_each() -> void:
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


func _give(item: StringName, count: int) -> void:
	InventoryComponent.of(_bot.player).give(ItemStack.create(item, count))


func _expect(quest: String, stage: String) -> void:
	if not is_failing():
		assert_eq(_quests.stage_of(StringName("quest.river." + quest)), StringName(stage), quest)


func _escape() -> EscapeSystem:
	return EscapeSystem.current(get_tree())


func _need(id: StringName) -> bool:
	return _escape().is_met(ROUTE, RouteDef.find(ROUTE).need(id))


func _choose_the_river() -> void:
	await _open(&"region.stacks")
	_quests.set_flag(&"main.river_lead")
	_escape().refresh()
	assert_true(_escape().choose(ROUTE), "the river is on the board")
	await _bot.seconds(0.6)


## Sails to the ending. This is about the story, so the hull holds. What a night costs is
## measured in test_river_balance.gd.
func _sail() -> void:
	await _bot.seconds(0.5)
	assert_true(RiverRun.current(get_tree()).is_open(), "on the water")
	_expect("finale", "run")
	RiverRun.current(get_tree()).boat.health.invulnerable = true
	assert_true(await RiverPilot.new(get_tree()).follow(RiverPilot.SOUTH, 240.0), "got through")
	var deadline: int = Time.get_ticks_msec() + TIME_LIMIT_MS
	while not get_tree().current_scene is EndingScreen and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_true(get_tree().current_scene is EndingScreen, "the ending is shown")


func _slides() -> Array[StringName]:
	var ending: EndingScreen = get_tree().current_scene as EndingScreen
	var result: Array[StringName] = []
	if ending != null:
		assert_eq(ending.outcome.ending_id, &"river")
		for slide: Variant in ending.outcome.slides:
			result.append(StringName(slide["text_key"] as String))
	return result


func test_the_whole_route_in_a_storm() -> void:
	await _choose_the_river()
	_quests.set_flag(&"main.owes_brandt")
	await _talk(BRANDT, ["river.brandt_terms.a_c2"])
	_expect("seat", "trust")
	Factions.current(get_tree()).change(&"faction.ferrymen", 40)
	await _bot.seconds(0.6)
	_expect("seat", "deal")
	await _talk(BRANDT)
	assert_true(_need(&"seat"))
	assert_false(_quests.has_flag(&"main.owes_brandt"), "the favour is paid")
	await _talk(MAGDA)
	_expect("engine", "parts")
	_give(&"item.scrap", 6)
	_give(&"item.electronics", 2)
	_give(&"item.tape", 2)
	await _talk(MAGDA)
	_expect("engine", "take")
	_quests.finish_objective(&"quest.river.engine", &"take")
	await _bot.seconds(0.4)
	HeistSystem.current(get_tree()).finish(HeistSystem.WON)
	await _bot.seconds(0.4)
	_expect("engine", "fit")
	await _use(BOAT)
	assert_true(_need(&"engine"))
	await _try_the_boat()
	await _talk(TAM)
	_give(&"item.fuel", 4)
	assert_eq(_escape().pack(ROUTE), 4)
	GameClock.set_time(GameClock.day() + RiverStorms.days_until(GameClock.day()), 21.0)
	await _bot.seconds(0.6)
	assert_eq(_escape().state_of(ROUTE), EscapeSystem.READY)
	assert_true(_escape().begin(ROUTE))
	await _bot.seconds(0.6)
	_expect("finale", "night")
	GameClock.set_time(GameClock.day(), 23.0)
	await _bot.seconds(0.6)
	_expect("finale", "board")
	await _use(BOAT)
	await _sail()
	var slides: Array[StringName] = _slides()
	assert_has(slides, &"river.ending.storm")
	assert_does_not_have(slides, &"river.ending.dark")


func _try_the_boat() -> void:
	await _bot.seconds(0.6)
	_expect("trial", "board")
	await _use(BOAT)
	await _bot.seconds(0.5)
	_expect("trial", "round")
	assert_true(await RiverPilot.new(get_tree()).follow(RiverPilot.BUOYS, 60.0))
	await _bot.seconds(0.6)
	_expect("trial", "tell")
	await _talk(MAGDA)
	assert_true(_need(&"trial"))


func test_a_lost_boat_costs_the_night_and_not_the_plan() -> void:
	await _choose_the_river()
	_quests.set_flag(&"river.seat")
	_quests.set_flag(&"river.blackout")
	for part: StringName in [&"magda", &"scrap", &"electronics", &"tape", &"take", &"away", &"fit"]:
		_quests.finish_objective(&"quest.river.engine", part)
		await _bot.seconds(0.3)
	assert_true(_need(&"engine"))
	_quests.set_flag(&"river.trialled")
	await _try_the_boat_by_word()
	_escape().fill_bag(ROUTE)
	GameClock.set_time(2, 23.0)
	await _bot.seconds(0.6)
	assert_true(_escape().begin(ROUTE))
	await _bot.seconds(0.6)
	_expect("finale", "board")
	await _use(BOAT)
	await _bot.seconds(0.5)
	RiverRun.current(get_tree()).finish(RiverEvents.WRECKED)
	await _bot.seconds(2.5)
	assert_eq(_quests.state_of(&"quest.river.finale"), QuestLog.FAILED)
	assert_eq(_escape().state_of(ROUTE), EscapeSystem.CHOSEN)
	var fuel: RouteRequirement = RouteDef.find(ROUTE).need(&"fuel")
	assert_eq(_escape().packed(ROUTE, fuel), 2, "half of the fuel sank with the boat")
	_give(&"item.fuel", 2)
	assert_eq(_escape().pack(ROUTE), 2)
	assert_true(_escape().begin(ROUTE))
	await _bot.seconds(0.6)
	_expect("finale", "board")
	await _use(BOAT)
	await _sail()
	assert_has(_slides(), &"river.ending.dark")


## The trial was done before. Boarding once more is enough for its quest to see that.
func _try_the_boat_by_word() -> void:
	await _use(BOAT)
	RiverRun.current(get_tree()).finish(RiverEvents.FINISHED)
	await _bot.seconds(2.5)
	await _talk(MAGDA, ["river.kowal_trial.a_c1", "river.kowal_trial.timer_c1"])
	assert_eq(_quests.state_of(&"quest.river.lights"), QuestLog.ACTIVE)


func test_the_timer_puts_out_the_lights() -> void:
	await _open(&"region.buffer")
	assert_false(RiverRun.current(get_tree()).has_cover() and RiverStorms.days_until(1) > 0)
	_quests.start(&"quest.river.lights", true)
	await _use(&"buffer.river.winch")
	assert_eq(_quests.state_of(&"quest.river.lights"), QuestLog.COMPLETED)
	assert_true(RiverRun.current(get_tree()).has_cover())
