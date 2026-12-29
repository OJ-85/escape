extends GutTest
## Death in a real run, with its saves: across regions, through a save, and with one life.

const FOLDER: String = "user://test_progression"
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
	RunMode.current().next_id = RunMode.STANDARD
	RunMode.current().set_mode(RunMode.STANDARD)
	GameClock.reset()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


func _play() -> RegionPlay:
	return RegionPlay.current(get_tree())


func _is_playing_in(region_id: StringName) -> bool:
	return (
		GameFlow.state == GameFlow.State.PLAYING
		and _play() != null
		and _play().plan != null
		and _play().plan.def.id == region_id
	)


func _packs() -> int:
	return get_tree().get_node_count_in_group(LostBackpack.GROUP)


func _notes(region_id: StringName) -> int:
	return WorldMapService.current().record_of(RegionDef.find(region_id)).notes.size()


## Dies and waits for the screen, whose first button has the focus.
func _die() -> Button:
	HealthComponent.of(_play().player).apply_damage(DamageInfo.create(10000.0, &"blunt"))
	assert_true(
		await _bot.wait_until(func() -> bool: return GameFlow.state == GameFlow.State.PAUSED, 8.0)
	)
	await get_tree().process_frame
	return get_viewport().gui_get_focus_owner() as Button


func test_waking_in_another_region_and_going_back_for_the_backpack() -> void:
	var start: Vector2 = _play().player.global_position
	await RegionService.current().travel(BRIDGE)
	assert_true(_is_playing_in(FIELD))
	InventoryComponent.of(_play().player).give(ItemStack.create(&"item.scrap", 7))
	(await _die()).pressed.emit()
	assert_true(await _bot.wait_until(func() -> bool: return _is_playing_in(TOWN), 20.0))
	assert_lt(_play().player.global_position.distance_to(start), 40.0, "where the run began")
	assert_eq(GameClock.phase(), GameClock.DAWN)
	assert_false(HealthComponent.of(_play().player).is_dead())
	await _bot.frames(5)
	assert_eq(_packs(), 0, "it lies in the other region")
	assert_eq(_notes(FIELD), 1, "the map shows where")
	await RegionService.current().travel(BRIDGE)
	await _bot.frames(5)
	assert_eq(_packs(), 1)
	var pack: Node = get_tree().get_first_node_in_group(LostBackpack.GROUP)
	(pack.get_node("Interactable") as Interactable).interact(_play().player)
	assert_eq(InventoryComponent.of(_play().player).count_of(&"item.scrap"), 7)
	assert_eq(_notes(FIELD), 0)


func test_a_far_backpack_is_lost_with_the_next_death() -> void:
	await RegionService.current().travel(BRIDGE)
	InventoryComponent.of(_play().player).give(ItemStack.create(&"item.scrap", 7))
	(await _die()).pressed.emit()
	assert_true(await _bot.wait_until(func() -> bool: return _is_playing_in(TOWN), 20.0))
	(await _die()).pressed.emit()
	assert_true(
		await _bot.wait_until(func() -> bool: return GameFlow.state == GameFlow.State.PLAYING, 8.0)
	)
	assert_eq(_notes(FIELD), 0)
	await RegionService.current().travel(BRIDGE)
	await _bot.frames(5)
	assert_eq(_packs(), 0)


func test_the_morning_after_is_saved_with_the_backpack() -> void:
	InventoryComponent.of(_play().player).give(ItemStack.create(&"item.scrap", 7))
	(await _die()).pressed.emit()
	await _bot.frames(5)
	await _flow.load_newest()
	assert_eq(GameClock.phase(), GameClock.DAWN)
	await _bot.frames(5)
	assert_eq(_packs(), 1)
	assert_eq(InventoryComponent.of(_play().player).count_of(&"item.scrap"), 0)


func test_one_life_deletes_the_run() -> void:
	RunMode.current().next_id = &"one_life"
	await _flow.new_game(SLOT, RUN_SEED)
	assert_true(RunMode.current().is_one_life())
	_flow.autosave.save_now()
	assert_false(_saves.saves_of(SLOT).is_empty())
	var button: Button = await _die()
	assert_eq(_saves.saves_of(SLOT).size(), 0)
	assert_eq(button.text, "progression.death.menu", "there is no waking up")
	button.pressed.emit()
	assert_true(
		await _bot.wait_until(func() -> bool: return GameFlow.state == GameFlow.State.MENU, 8.0)
	)
	assert_eq(_saves.saves_of(SLOT).size(), 0, "leaving does not save it again")
	assert_false(_flow.can_continue())


## With storage that refuses every write, the player used to stand in the wrong region, off any
## map, where nothing is loaded.
func test_waking_in_another_region_works_with_a_full_disk() -> void:
	await RegionService.current().travel(BRIDGE)
	InventoryComponent.of(_play().player).give(ItemStack.create(&"item.scrap", 7))
	# A folder in the place of the new file makes every write fail.
	var block: String = _saves.folder.path_join(SaveFiles.autosave_of(SLOT) + ".save.new")
	DirAccess.make_dir_recursive_absolute(block)
	assert_false(_flow.autosave.save_now(), "nothing can be written")
	(await _die()).pressed.emit()
	assert_true(await _bot.wait_until(func() -> bool: return _is_playing_in(TOWN), 20.0))
	DirAccess.remove_absolute(block)
	assert_eq(RegionService.current().region_id, TOWN)
	assert_true(_is_on_a_map(), "the ground under the bed is there")
	assert_false(HealthComponent.of(_play().player).is_dead())
	assert_eq(GameClock.phase(), GameClock.DAWN)
	assert_eq(InventoryComponent.of(_play().player).count_of(&"item.scrap"), 0)
	assert_eq(_notes(FIELD), 1, "the backpack waits in the other region")
	assert_true(_flow.autosave.save_now(), "and the run goes on as usual")


func _is_on_a_map() -> bool:
	var at: Vector2 = _play().player.global_position
	return get_tree().get_nodes_in_group(MapLocation.GROUP).any(
		func(node: Node) -> bool: return (node as MapLocation).bounds().has_point(at)
	)


func test_the_last_save_can_be_loaded_after_a_death() -> void:
	InventoryComponent.of(_play().player).give(ItemStack.create(&"item.scrap", 7))
	_flow.autosave.save_now()
	var day: int = GameClock.day()
	var button: Button = (await _die()).find_next_valid_focus() as Button
	assert_eq(button.text, "progression.death.load")
	button.pressed.emit()
	assert_true(
		await _bot.wait_until(func() -> bool: return GameFlow.state == GameFlow.State.PLAYING, 20.0)
	)
	assert_eq(GameClock.day(), day)
	assert_false(HealthComponent.of(_play().player).is_dead())
	assert_eq(InventoryComponent.of(_play().player).count_of(&"item.scrap"), 7)


func test_harsh_keeps_a_death_that_the_player_quits_on() -> void:
	RunMode.current().next_id = &"harsh"
	await _flow.new_game(SLOT, RUN_SEED)
	InventoryComponent.of(_play().player).give(ItemStack.create(&"item.scrap", 7))
	_saves.save_game(SLOT)
	_flow.autosave.save_now()
	var day: int = GameClock.day()
	var button: Button = (await _die()).find_next_valid_focus() as Button
	assert_eq(button.text, "progression.death.menu", "the last save is not offered")
	button.pressed.emit()
	assert_true(
		await _bot.wait_until(func() -> bool: return GameFlow.state == GameFlow.State.MENU, 8.0)
	)
	await _bot.frames(10)
	for id: StringName in [SLOT, SaveFiles.autosave_of(SLOT)]:
		await _flow.load_save(id)
		await _bot.frames(5)
		assert_eq(GameClock.day(), day + 1, "%s goes on at the next dawn" % id)
		assert_eq(GameClock.phase(), GameClock.DAWN)
		assert_false(HealthComponent.of(_play().player).is_dead())
		assert_eq(InventoryComponent.of(_play().player).count_of(&"item.scrap"), 0)
		assert_eq(_packs(), 1)
		await _flow.open_menu()
