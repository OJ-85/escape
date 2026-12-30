extends GutTest
## Game flow, settings, services and the console.

const VOLUME: StringName = &"setting.audio.music"


func after_each() -> void:
	GameFlow.force(GameFlow.State.BOOT)
	Settings.reset_to_default(VOLUME)
	Settings.save_file()
	GameClock.reset()


func test_flow_allows_only_known_moves() -> void:
	assert_true(GameFlow.change_to(GameFlow.State.MENU))
	assert_false(GameFlow.change_to(GameFlow.State.PLAYING))
	assert_push_error("cannot go from menu to playing")
	assert_eq(GameFlow.state, GameFlow.State.MENU)


func test_pausing_stops_the_tree() -> void:
	GameFlow.force(GameFlow.State.PLAYING)
	GameFlow.change_to(GameFlow.State.PAUSED)
	assert_true(get_tree().paused)
	GameFlow.change_to(GameFlow.State.PLAYING)
	assert_false(get_tree().paused)


func test_settings_are_remembered() -> void:
	assert_eq(Settings.number(VOLUME), 1.0)
	watch_signals(Events.app)
	Settings.set_value(VOLUME, 0.4)
	assert_signal_emitted_with_parameters(Events.app, "setting_changed", [VOLUME, 0.4])
	assert_eq(Settings.save_file(), OK)
	Settings.set_value(VOLUME, 0.9)
	Settings.load_file()
	assert_eq(Settings.number(VOLUME), 0.4)


func test_services_have_working_stubs() -> void:
	assert_eq(Services.audio.play_at(&"sfx.x", Vector2.ZERO, Layers.Level.STREET), 0)
	assert_eq(Services.platform.store_name(), &"none")


func test_console_commands() -> void:
	assert_string_contains(Debug.execute("help"), "timescale <x>")
	assert_eq(Debug.execute("time 23"), "Day 1, 23:00, night")
	assert_string_contains(Debug.execute("sandbox"), "core/room")
	assert_string_contains(Debug.execute("nonsense"), "Unknown command")
	assert_string_contains(Debug.execute("overlay"), "state")


func test_every_audio_bus_exists() -> void:
	for bus: StringName in [
		&"Music", &"Ambience", &"Sfx", &"World", &"WorldMuffled", &"Ui", &"Voice"
	]:
		assert_ne(AudioServer.get_bus_index(bus), -1, bus)


func test_item_stacks_round_trip() -> void:
	var stack: ItemStack = ItemStack.create(&"item.x", 3, {"durability": 0.5})
	var data: Dictionary = JSON.parse_string(JSON.stringify(stack.to_dict()))
	var copy: ItemStack = ItemStack.from_dict(data)
	assert_eq(copy.count, 3)
	assert_true(copy.can_merge(stack))
	assert_false(copy.can_merge(ItemStack.create(&"item.x")))


func test_without_a_store_its_services_have_safe_answers() -> void:
	assert_eq(Services.platform.user_id(), "")
	assert_eq(Services.platform.gamepad_name(0), Input.get_joy_name(0))
	assert_false(Services.platform.open_keyboard(Rect2(0, 0, 100, 40)))
