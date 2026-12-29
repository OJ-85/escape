extends ScenarioTest
## The map in a region, used with real key, mouse and gamepad events.

var _service: WorldMapService = null
var _toasts: Array[StringName] = []


func before_each() -> void:
	_service = WorldMapService.current()
	_toasts.clear()
	Events.ui.toast_requested.connect(_on_toast)


func after_each() -> void:
	Events.ui.toast_requested.disconnect(_on_toast)
	UiService.current().use_keyboard()
	GameFlow.force(GameFlow.State.BOOT)
	super.after_each()
	_service.reset()


func _on_toast(text_key: StringName, _params: Dictionary) -> void:
	_toasts.append(text_key)


## Mouse events carry positions on the canvas, and arrive in those of the window.
func _send(event: InputEvent) -> void:
	if event is InputEventMouse:
		event = event.xformed_by(get_viewport().get_final_transform())
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await wait_process_frames(2)


func _key(key: Key, letter: String = "") -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.unicode = letter.unicode_at(0) if letter != "" else 0
		event.pressed = down
		await _send(event)


func _button(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		await _send(event)


func _mouse(button: MouseButton, at: Vector2) -> void:
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.position = at
		event.global_position = at
		event.pressed = down
		await _send(event)


func _screen() -> WorldMapScreen:
	return _layer().screen


func _layer() -> WorldMapLayer:
	return get_tree().root.find_children("*", "WorldMapLayer", true, false)[0] as WorldMapLayer


func _open_map() -> void:
	await open_sandbox("worldmap")
	await _key(KEY_M)
	await wait_process_frames(2)


func test_walking_explores_the_map() -> void:
	await open_sandbox("worldmap")
	var record: WorldMapRecord = _service.record()
	assert_true(record.is_explored(_service.player_cell()))
	assert_true(record.visited.has(&"location.worldgen.cabin"), "the start is a visited place")
	var far: Vector2i = _service.plan.place(&"location.worldgen.depot").area().get_center()
	assert_false(record.is_explored(far))
	_service.player.call(&"place", _service.plan.cell_to_world(far), Layers.Level.STREET)
	await seconds(1.0)
	assert_true(record.is_explored(far))
	assert_true(record.visited.has(&"location.worldgen.depot"))


func test_a_roof_shows_more_than_the_street() -> void:
	await open_sandbox("worldmap")
	var street: float = _service.record().explored_share(_service.plan.def.inner())
	_service.player.call(&"place", _service.player.global_position, Layers.Level.ROOF)
	_service.look_around()
	assert_gt(_service.record().explored_share(_service.plan.def.inner()), street * 2.0)


func test_the_map_key_opens_and_closes() -> void:
	await _open_map()
	assert_not_null(_screen())
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	await _key(KEY_M)
	await wait_process_frames(2)
	assert_null(_screen())
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)


func test_a_note_is_typed_changed_and_removed() -> void:
	await _open_map()
	var record: WorldMapRecord = _service.record()
	var spot: Vector2 = _screen().view.centre
	await _key(KEY_ENTER)
	_screen().note_panel.words.grab_focus()
	_screen().note_panel.words.edit()
	# M is also the key of the map, and must be a letter here.
	for letter: String in ["m", "a", "p"]:
		await _key(OS.find_keycode_from_string(letter.to_upper()), letter)
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	assert_not_null(_screen(), "typing does not close the map")
	assert_eq(record.notes, [{"cell": spot, "stamp": &"danger", "text": "map"}])

	await _key(KEY_ENTER)
	assert_eq(_screen().note_panel.words.text, "map")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	assert_eq(record.notes, [{"cell": spot, "stamp": &"loot", "text": "map"}])

	await _key(KEY_ENTER)
	for _step: int in WorldMapRecord.STAMPS.size():
		await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	assert_eq(record.notes, [])
	assert_null(_screen().note_panel)


func test_going_back_closes_the_note_first() -> void:
	await _open_map()
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	assert_null(_screen().note_panel)
	assert_eq(_service.record().notes.size(), 0)
	await _key(KEY_ESCAPE)
	assert_null(_screen())


func test_the_mouse_zooms_drags_and_picks_the_spot() -> void:
	await _open_map()
	var view: WorldMapView = _screen().view
	var at: Vector2 = view.get_global_rect().get_center() + Vector2(90, 40)
	var cell: Vector2 = view.to_cell(at - view.global_position)
	var zoom: float = view.zoom
	await _mouse(MOUSE_BUTTON_WHEEL_UP, at)
	assert_gt(view.zoom, zoom)
	assert_almost_eq(view.to_cell(at - view.global_position), cell, Vector2.ONE * 0.5)

	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.pressed = true
	await _send(click)
	var before: Vector2 = view.centre
	for _step: int in 3:
		var move: InputEventMouseMotion = InputEventMouseMotion.new()
		move.position = at + Vector2(-20, -20) * (_step + 1)
		move.relative = Vector2(-20, -20)
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		await _send(move)
	click = click.duplicate()
	click.pressed = false
	await _send(click)
	assert_gt(view.centre.y, before.y)
	assert_null(_screen().note_panel, "a drag is not a click")

	cell = view.to_cell(at - view.global_position)
	await _mouse(MOUSE_BUTTON_LEFT, at)
	assert_not_null(_screen().note_panel)
	assert_almost_eq(view.target, cell, Vector2.ONE * 0.5)


func test_a_gamepad_reaches_everything_from_the_pause_menu() -> void:
	await open_sandbox("worldmap")
	await _button(JOY_BUTTON_START)
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	await _button(JOY_BUTTON_A)
	var pause: UiPauseMenu = get_tree().root.find_children("*", "UiPauseMenu", true, false)[0]
	var map: WorldMapScreen = pause.screen.top() as WorldMapScreen
	assert_not_null(map)
	var centre: Vector2 = map.view.centre
	var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	await _send(stick)
	await wait_process_frames(10)
	stick = stick.duplicate()
	stick.axis_value = 0.0
	await _send(stick)
	assert_gt(map.view.centre.x, centre.x)
	var zoom: float = map.view.zoom
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	assert_gt(map.view.zoom, zoom)
	await _button(JOY_BUTTON_A)
	assert_false(map.note_panel.words.visible)
	await _button(JOY_BUTTON_DPAD_DOWN)
	await _button(JOY_BUTTON_A)
	assert_eq(_service.record().notes.size(), 1)
	assert_eq(_service.record().notes[0]["stamp"], &"loot")
	await _button(JOY_BUTTON_B)
	assert_true(pause.is_open(), "back in the pause menu")


func test_a_place_without_a_map_says_so() -> void:
	await open_sandbox("ui/ui")
	await _key(KEY_M)
	assert_eq(_toasts, [&"worldmap.no_map"] as Array[StringName])
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)


func test_maps_are_part_of_the_save() -> void:
	await open_sandbox("worldmap")
	_service.record().add_note(Vector2(50, 50), &"safe", "Bed")
	Services.save.save_game(&"map_test")
	_service.reset()
	assert_eq(_service.record().notes.size(), 0)
	Services.save.load_game(&"map_test")
	assert_eq(_service.record().notes.size(), 1)
	assert_true(_service.record().visited.has(&"location.worldgen.cabin"))
