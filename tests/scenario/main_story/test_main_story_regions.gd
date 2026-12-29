extends GutTest
## A bot plays the story in the real regions that are in the game, through the real flow. It is
## carried from place to place, because the tests of each region walk its streets.

const FOLDER: String = "user://test_main_story"
const SLOT: StringName = &"slot_1"
const RUN_SEED: int = 3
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


# --- What the bot can do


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


func _call_wren(wanted: Array[String] = []) -> void:
	var marker: MapMarker = null if is_failing() else _marker(&"marker", "radio", WREN)
	if marker == null:
		return
	await _put(marker)
	for node: Node in get_tree().current_scene.find_children("*", "NpcRadioSet", true, false):
		var radio: Node2D = node as Node2D
		if radio.global_position.distance_to(marker.global_position()) < 8.0:
			assert_true(await _use_near(radio, marker, 0.0), "the radio answers")
			await _say(wanted)
			return
	fail_test("the radio is not loaded")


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


func _expect(quest: String, stage: String) -> void:
	if not is_failing():
		assert_eq(_quests.stage_of(StringName("quest.main." + quest)), StringName(stage), quest)


## Nobody armed may see the player where the story makes them stand still.
func _expect_unseen(where: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		assert_lt((node as HumanUnit).senses.awareness, 1.0, "%s: %s" % [where, node.name])


# --- The regions


func test_from_brennock_to_the_way_out() -> void:
	await _open(&"region.brennock")
	await _brennock()
	await _cross(&"crossing.brennock_stacks", &"region.stacks")
	await _stacks()
	await _cross(&"crossing.stacks_coldwater", &"region.coldwater")
	await _coldwater()
	await _cross(&"crossing.coldwater_buffer", &"region.buffer")
	await _buffer()


## Goes through a gate that the story has opened, as the player would.
func _cross(crossing: StringName, region: StringName) -> void:
	if is_failing():
		return
	assert_true(RegionService.current().is_open(crossing), "%s is open" % crossing)
	assert_true(await RegionService.current().travel(crossing), "travelled by %s" % crossing)
	assert_eq(RegionService.current().region_id, region)
	_settle_in()
	await _bot.seconds(0.6)


func _brennock() -> void:
	# Arriving is enough to begin. Nobody has to hand the player this quest.
	assert_eq(_quests.state_of(&"quest.main.terminal"), QuestLog.ACTIVE)
	await _put(_marker(&"marker", "id", &"brennock.terminal.hall"))
	await _talk(&"npc.main.osei")
	_expect("rooftops", "way")
	await _talk(&"npc.main.tran")
	await _use(&"brennock.crash.recorder")
	_expect("date", "play")
	await _call_wren(["main.wren_date.b_c1", "main.wren_date.knew_c1"])
	await _talk(&"npc.main.osei", ["main.osei_date.a_c1"])
	_expect("ways", "ask")
	await _talk(&"npc.main.sayre")
	await _talk(&"npc.main.tran")
	_expect("ways", "proof")
	await _talk(&"npc.main.osei")
	await _use(&"brennock.tunnel.switch")


func _coldwater() -> void:
	if is_failing():
		return
	assert_eq(_quests.state_of(&"quest.main.air_coldwater_in"), QuestLog.COMPLETED, "Wren calls")
	# The worst case: helping the Holdouts has made the Choir an enemy.
	Factions.current(get_tree()).change(&"faction.choir", -80)
	await _talk(&"npc.main.lindqvist")
	_expect("choir", "hall")
	assert_false(Factions.current(get_tree()).is_hostile(&"faction.choir"), "the ribbon helps")
	await _talk(&"npc.main.aurel", ["main.aurel_first.solvay_c2"])
	_expect_unseen("Aurel")
	_expect("doctor", "talk")
	await _talk(&"npc.main.solvay")
	_expect_unseen("Solvay")
	await _use(&"coldwater.solvay.notes")
	await _talk(&"npc.main.solvay", ["main.solvay_tape.a_c1"])
	assert_eq(EscapeSystem.current(get_tree()).clock.delay_days(), 7)
	await _call_wren()
	_expect("road", "gate")
	await _use(&"coldwater.crossing.gate")


func _buffer() -> void:
	if is_failing():
		return
	assert_eq(_quests.state_of(&"quest.main.air_buffer_in"), QuestLog.COMPLETED, "Wren calls")
	await _talk(&"npc.main.hale")
	_expect_unseen("Hale")
	_expect("line", "reyes")
	await _talk(&"npc.main.reyes", ["main.reyes_first.b_c1"])
	_expect_unseen("Reyes")
	_expect("wren", "meet")
	await _talk(&"npc.main.wren", ["main.wren_face.why_c1"])
	_expect_unseen("Wren")
	_expect("wren", "beacon")
	await _use(&"buffer.relay.beacon")
	_expect_unseen("the beacon")
	assert_eq(EscapeSystem.current(get_tree()).clock.delay_days(), 10)
	_expect("way_out", "plan")
	await _call_wren(["main.wren.hub_c1"])


func _stacks() -> void:
	assert_eq(_quests.state_of(&"quest.main.air_stacks_in"), QuestLog.COMPLETED, "Wren calls")
	await _put(_marker(&"marker", "id", &"stacks.dock.hall"))
	_expect("toll", "brandt")
	await _talk(&"npc.main.brandt")
	_expect("toll", "pay")
	InventoryComponent.of(_bot.player).give(ItemStack.create(&"item.fuel", 3))
	await _talk(&"npc.main.brandt")
	_expect("toll", "hear")
	await _talk(&"npc.main.brandt")
	_expect("campus", "search")
	await _use(&"stacks.campus.archive")
	_expect_unseen("the archive")
	await _use(&"stacks.campus.lab")
	_expect_unseen("the laboratory")
	_expect("campus", "call")
	await _talk(&"npc.main.kowal")
	_expect("fuel", "drain")
	await _use(&"stacks.yard.fuel")
	assert_eq(EscapeSystem.current(get_tree()).clock.delay_days(), 4)
	await _talk(&"npc.main.kowal")
	await _call_wren(["main.wren_count.ew_c2"])
	_expect("north", "wheel")
	await _talk(&"npc.main.brandt")
	await _use(&"stacks.crossing.gate")
