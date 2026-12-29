extends GutTest
## Plays the whole flow through the real screens: boot, menu, play, death, ending.

const FOLDER: String = "user://test_flow_saves"
const SLOT: StringName = &"slot_1"
const TIME_LIMIT: float = 10.0

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _toasts: Array[StringName] = []


func before_each() -> void:
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	_toasts.clear()
	Events.ui.toast_requested.connect(_on_toast)
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.BOOT)


func after_each() -> void:
	Events.ui.toast_requested.disconnect(_on_toast)
	_flow.autosave.stop()
	var opened: Node = get_tree().current_scene
	if opened != null:
		opened.free()
	get_tree().current_scene = _test_scene
	GameFlow.force(GameFlow.State.BOOT)
	_empty_folder()
	_saves.reset()
	_saves.folder = _usual_folder
	GameClock.reset()


func _on_toast(key: StringName, _params: Dictionary) -> void:
	_toasts.append(key)


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


## Counts frames itself, because GUT's own waiting stops while the game is paused.
func _reach(state: GameFlow.State) -> bool:
	# Real time, because the world loads on another thread. Headless frames take almost none, so
	# counting them gives up too early on a busy machine.
	var deadline: int = Time.get_ticks_msec() + roundi(TIME_LIMIT * 1000.0)
	while GameFlow.state != state and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	for _frame: int in 3:
		await get_tree().process_frame
	return GameFlow.state == state


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


func test_from_boot_to_ending_and_back() -> void:
	var states: Array[StringName] = []
	var note: Callable = func(_from: StringName, to: StringName) -> void: states.append(to)
	Events.app.flow_changed.connect(note)
	await _flow.open_menu()
	assert_null(WorldRoot.current(get_tree()))
	await _flow.new_game(SLOT, 5)
	assert_eq(Rng.run_seed, 5)
	assert_eq(get_tree().get_node_count_in_group(Groups.PLAYER), 1)
	Events.progress.ending_reached.emit(&"ash")
	assert_true(await _reach(GameFlow.State.ENDING))
	assert_null(WorldRoot.current(get_tree()))
	await _flow.open_menu()
	Events.app.flow_changed.disconnect(note)
	assert_eq(states, [&"menu", &"loading", &"playing", &"ending", &"menu"] as Array[StringName])
	assert_true(_flow.can_continue(), "the run can be taken up again before its end")


func test_a_run_continues_where_it_was_left() -> void:
	await _flow.new_game(SLOT, 5)
	_player().global_position = Vector2(100, 50)
	var drawn: int = Rng.stream(&"test").randi()
	GameClock.set_time(3, 14.0)
	var inventory: InventoryComponent = InventoryComponent.of(_player())
	inventory.give(ItemStack.create(&"item.scrap", 7))
	ItemPickup.spawn(
		WorldRoot.current(get_tree()),
		ItemStack.create(&"item.cloth", 2),
		Vector2(200, 100),
		Layers.Level.STREET
	)
	await _flow.open_menu()
	await _flow.new_game(&"slot_2", 6)
	assert_eq(InventoryComponent.of(_player()).count_of(&"item.scrap"), 0, "runs do not mix")
	assert_eq(get_tree().root.find_children("*", "ItemPickup", true, false).size(), 0)
	await _flow.open_menu()
	await _flow.load_save(SaveFiles.autosave_of(SLOT))
	assert_eq(_flow.current_slot, SLOT)
	assert_almost_eq(_player().global_position, Vector2(100, 50), Vector2(0.1, 0.1))
	assert_almost_eq(GameClock.total_minutes(), 2 * 1440.0 + 480.0, 1.0)
	assert_eq(InventoryComponent.of(_player()).count_of(&"item.scrap"), 7)
	assert_eq(get_tree().root.find_children("*", "ItemPickup", true, false).size(), 1)
	assert_eq(Rng.run_seed, 5)
	assert_ne(Rng.stream(&"test").randi(), drawn, "the stream goes on instead of repeating")


func test_a_loaded_run_does_not_keep_later_changes() -> void:
	await _flow.new_game(SLOT, 5)
	_flow.autosave.save_now()
	InventoryComponent.of(_player()).give(ItemStack.create(&"item.scrap", 7))
	await _flow.load_newest()
	assert_eq(InventoryComponent.of(_player()).count_of(&"item.scrap"), 0)


func test_death_is_not_saved_and_the_screen_leads_back_to_play() -> void:
	await _flow.new_game(SLOT, 5)
	var health: HealthComponent = HealthComponent.of(_player())
	health.apply_damage(DamageInfo.create(10000.0, &"blunt"))
	assert_true(await _reach(GameFlow.State.PAUSED), "the death screen opens")
	assert_false(_flow.autosave.save_now(), "death is not saved")
	var focused: Button = get_viewport().gui_get_focus_owner() as Button
	assert_eq(focused.text, "progression.death.wake")
	focused.pressed.emit()
	assert_true(await _reach(GameFlow.State.PLAYING))
	assert_false(HealthComponent.of(_player()).is_dead())


func test_a_respawn_prevents_the_death_screen() -> void:
	await _flow.new_game(SLOT, 5)
	Events.player.died.emit(null)
	Events.player.respawned.emit(_player())
	await wait_seconds(Content.tuning(&"flow").number("death.screen_delay_seconds") + 0.5)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	assert_true(_flow.autosave.save_now())


func test_saves_happen_at_dusk_after_sleep_and_every_week() -> void:
	await _flow.new_game(SLOT, 5)
	# The first map starts after dusk, so begin the day here.
	GameClock.set_time(1, 12.0)
	await wait_process_frames(2)
	_saves.delete_run(SLOT)
	GameClock.advance_to_hour(20.5)
	await wait_process_frames(2)
	assert_eq(_saves.slots().size(), 0)
	GameClock.advance_to_hour(21.0)
	await wait_process_frames(2)
	assert_almost_eq(_saves.info(SaveFiles.autosave_of(SLOT)).hour, 21.0, 0.1)
	Events.hideout.slept.emit(&"hideout.test", 8.0)
	await wait_process_frames(2)
	assert_eq(_saves.info(SLOT).kind, SaveInfo.MANUAL)
	GameClock.set_time(7, 23.0)
	GameClock.advance_to_hour(7.0)
	await wait_process_frames(2)
	assert_eq(_saves.info(SaveFiles.keepsake_of(SLOT, 8)).day, 8)


func test_a_damaged_save_leaves_the_menu_open() -> void:
	await _flow.open_menu()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(FOLDER.path_join("slot_1.save"), FileAccess.WRITE)
	file.store_string("not a save")
	file.close()
	watch_signals(_flow)
	await _flow.load_save(SLOT)
	assert_signal_emitted_with_parameters(_flow, "load_failed", [&"flow.load.damaged"])
	assert_eq(_toasts, [&"flow.load.damaged"] as Array[StringName])
	assert_eq(GameFlow.state, GameFlow.State.MENU)


func test_a_recovered_save_is_reported() -> void:
	await _flow.new_game(SLOT, 5)
	_flow.autosave.save_now()
	await _flow.open_menu()
	var path: String = FOLDER.path_join("slot_1.auto.save")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("cut off")
	file.close()
	await _flow.continue_game()
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	assert_has(_toasts, &"flow.load.recovered")


func test_the_menus_reach_the_flow() -> void:
	await _flow.open_menu()
	assert_false(UiRun.can_continue())
	UiRun.new_game(SLOT)
	assert_true(await _reach(GameFlow.State.PLAYING))
	UiRun.open_menu()
	assert_true(await _reach(GameFlow.State.MENU))
	assert_eq(UiRun.saves_of(SLOT).size(), 1)
	UiRun.continue_game()
	assert_true(await _reach(GameFlow.State.PLAYING))


func test_two_presses_start_one_game() -> void:
	await _flow.open_menu()
	_flow.new_game(SLOT, 5)
	_flow.new_game(&"slot_2", 6)
	assert_true(await _reach(GameFlow.State.PLAYING))
	assert_eq(_flow.current_slot, SLOT)
	assert_false(_saves.has_slot(SaveFiles.autosave_of(&"slot_2")))


func test_sandboxes_are_never_saved() -> void:
	await _flow.new_game(SLOT, 5)
	_saves.delete_run(SLOT)
	get_tree().current_scene.free()
	assert_false(_flow.autosave.save_now())
	assert_eq(_saves.slots().size(), 0)


func test_console_commands() -> void:
	assert_string_contains(Debug.execute("newgame 2 abc"), "slot 2")
	assert_true(await _reach(GameFlow.State.PLAYING))
	assert_string_contains(Debug.execute("saves"), "slot_2.auto: day 1")
	assert_eq(Debug.execute("autosave"), "Saved")
	Debug.execute("menu")
	assert_true(await _reach(GameFlow.State.MENU))


func test_the_first_menu_asks_for_the_brightness_once() -> void:
	DirAccess.remove_absolute(UiBrightnessScreen.ANSWERED)
	_flow.is_starting = true
	await _flow.open_menu()
	_flow.is_starting = false
	var menu: Node = get_tree().current_scene
	var asked: Array[Node] = menu.find_children("*", "UiBrightnessScreen", true, false)
	assert_eq(asked.size(), 1)
	(asked[0] as UiBrightnessScreen).close()
	assert_false(UiBrightnessScreen.is_due())
	DirAccess.remove_absolute(UiBrightnessScreen.ANSWERED)


func test_a_new_game_keeps_the_old_run_until_it_is_saved() -> void:
	await _flow.new_game(SLOT, 5)
	GameClock.set_time(4, 12.0)
	Events.hideout.slept.emit(&"hideout.test", 8.0)
	await wait_process_frames(2)
	await _flow.open_menu()
	# A file where the folder should be, so nothing can be written.
	_saves.folder = FOLDER.path_join("slot_1.save")
	UiRun.new_game(SLOT)
	assert_true(await _reach(GameFlow.State.PLAYING))
	assert_has(_toasts, &"flow.save.failed")
	_saves.folder = FOLDER
	assert_eq(_saves.latest().day, 4, "the old run is still there")
	assert_true(_flow.autosave.save_now())
	assert_eq(_saves.saves_of(SLOT).size(), 1, "and goes when the new one is written")
	assert_eq(_saves.latest().day, 1)


func test_play_is_saved_every_few_minutes_and_after_a_success() -> void:
	await _flow.new_game(SLOT, 5)
	GameClock.set_time(1, 10.0)
	await wait_process_frames(2)
	_flow.autosave.save_now()
	_saves.delete_run(SLOT)
	var every: float = Content.tuning(&"flow").number("autosave.every_seconds")
	_flow.autosave._process(every - 1.0)
	assert_eq(_saves.slots().size(), 0)
	_player().call(&"set_control_lock", &"test", true)
	_flow.autosave._process(2.0)
	assert_eq(_saves.slots().size(), 0, "not in the middle of something")
	_player().call(&"set_control_lock", &"test", false)
	_flow.autosave._process(4.0)
	await wait_process_frames(4)
	assert_eq(_saves.slots().size(), 1)
	_saves.delete_run(SLOT)
	Events.progress.objective_changed.emit(&"quest.test", &"test")
	_flow.autosave._process(15.0)
	assert_eq(_saves.slots().size(), 0, "not twice in a row")
	_flow.autosave._process(6.0)
	await wait_process_frames(4)
	assert_eq(_saves.slots().size(), 1)
