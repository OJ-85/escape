class_name PhotoScreen
extends UiScreen
## The photo mode: the game stands still, and the player frames what was on the screen. Opened
## from the pause menu. See docs/features/photo.md.

const PANEL_WIDTH: float = 560.0
const EDGE: int = 40
const SHOWN: StringName = &"shown"
const HIDDEN: StringName = &"hidden"

var view: PhotoView = null

var _look: PhotoLook = PhotoLook.new()
var _panel: PanelContainer = PanelContainer.new()
var _rows: VBoxContainer = null
var _told: Label = UiKit.plain_label("", UiKit.CAPTION)
## By the text key of the row.
var _choices: Dictionary[StringName, UiChoice] = {}
var _camera: Camera2D = Camera2D.new()
var _game_camera: Camera2D = null
var _numbers: TuningTable = Content.tuning(&"photo")
var _is_dragging: bool = false
var _is_taking: bool = false


func _init() -> void:
	super()
	screen_id = &"photo"


func _build() -> void:
	content.add_child(_look)
	var ground: Control = Control.new()
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	ground.gui_input.connect(_on_ground_input)
	content.add_child(ground)
	_panel.theme_type_variation = &"HudPanel"
	_panel.custom_minimum_size.x = PANEL_WIDTH
	content.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(
		Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, EDGE
	)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var column: VBoxContainer = UiKit.column(8)
	_panel.add_child(column)
	column.add_child(UiKit.label("photo.title", UiKit.STRONG))
	_rows = UiKit.column(2)
	column.add_child(_rows)
	_fill()
	_told.visible = false
	_told.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_told)
	column.add_child(_prompts())
	_take_over()


func close() -> void:
	_show_player(true)
	if is_instance_valid(_game_camera):
		_game_camera.make_current()
	_camera.queue_free()
	super()


func _process(delta: float) -> void:
	super(delta)
	if view == null or _is_taking:
		return
	var way: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	var closer: float = Input.get_axis(&"block", &"attack_light")
	if not UiService.current().is_gamepad():
		way = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		closer = 0.0
	if way != Vector2.ZERO:
		view.pan(way * _numbers.number("pan_views_per_second") * delta)
	if closer != 0.0:
		view.zoom_by(pow(_numbers.number("zoom_per_second"), closer * delta))
	_aim()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active() or _is_taking:
		return
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		take()
	elif event.is_action_pressed(&"use_tool"):
		get_viewport().set_input_as_handled()
		_panel.visible = not _panel.visible
	else:
		super(event)


## Takes the picture without anything of the interface in it.
func take() -> void:
	if _is_taking:
		return
	_aim()
	_is_taking = true
	_panel.visible = false
	# Without a display nothing is ever drawn.
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	_told.text = PhotoAlbum.keep(picture) if picture != null else Localization.text(&"photo.failed")
	_told.visible = true
	Services.audio.play_ui(UiKit.SOUND_ACCEPT)
	_panel.visible = true
	_is_taking = false
	focus_something()


# --- The camera


## A camera of its own, so that the player's stays as it was.
func _take_over() -> void:
	_game_camera = get_viewport().get_camera_2d()
	var at: Vector2 = Vector2.ZERO
	var closeness: Vector2 = Vector2.ONE
	if _game_camera != null:
		at = _game_camera.get_screen_center_position()
		closeness = _game_camera.zoom
	view = PhotoView.create(at, get_viewport_rect().size / closeness)
	view.most_zoom = _numbers.number("most_zoom")
	_camera.ignore_rotation = false
	_camera.process_mode = Node.PROCESS_MODE_ALWAYS
	var world: WorldRoot = WorldRoot.current(get_tree())
	if world == null:
		return
	world.add_child(_camera)
	_aim()
	_camera.make_current()
	_camera.reset_smoothing()


func _aim() -> void:
	_camera.global_position = view.position()
	_camera.global_rotation = view.tilt
	_camera.zoom = Vector2.ONE * view.zoom * get_viewport_rect().size.x / view.full.x


## Dragging holds on to the picture, and the wheel goes closer.
func _on_ground_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null:
		match click.button_index:
			MOUSE_BUTTON_LEFT:
				_is_dragging = click.pressed
			MOUSE_BUTTON_WHEEL_UP:
				view.zoom_by(_numbers.number("zoom_step"))
			MOUSE_BUTTON_WHEEL_DOWN:
				view.zoom_by(1.0 / _numbers.number("zoom_step"))
	elif event is InputEventMouseMotion and _is_dragging:
		view.pan(-(event as InputEventMouseMotion).relative / size)


# --- The panel


func _fill() -> void:
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	_rows.add_child(UiKit.button("photo.take", take))
	_add_choice(&"photo.look", PhotoLook.LOOKS.keys(), &"plain", _look.show_look)
	var lights: Array = range(5)
	_add_choice(
		&"photo.light", lights, 2, func(step: int) -> void: _look.show_light(light_of(step))
	)
	_rows.add_child(_zoom_row())
	_add_tilt()
	_add_choice(&"photo.frame", PhotoLook.FRAMES, &"none", _look.show_frame)
	_rows.add_child(
		_row(&"photo.edges", [false, true], [UiSettingRow.OFF, UiSettingRow.ON], _look.show_edges)
	)
	_look.show_edges(false)
	_add_choice(
		&"photo.player",
		[SHOWN, HIDDEN],
		SHOWN,
		func(how: StringName) -> void: _show_player(how == SHOWN)
	)
	_rows.add_child(UiKit.button("photo.reset", _start_over))


## Sets a row as if somebody had picked it, by the text key of the row.
func choose(key: StringName, value: Variant) -> void:
	var choice: UiChoice = _choices[key]
	choice.show_value(value)
	choice.chosen.emit(value)


func light_of(step: int) -> float:
	return _numbers.numbers("light")[step]


## The text keys are `<key>.<option>`.
func _add_choice(key: StringName, options: Array, usual: Variant, chosen: Callable) -> void:
	var keys: Array[StringName] = []
	for option: Variant in options:
		keys.append(StringName("%s.%s" % [key, option]))
	_rows.add_child(_row(key, options, keys, chosen, usual))
	chosen.call(usual)


## For whoever has neither a wheel nor triggers, such as on a phone.
func _zoom_row() -> UiRow:
	var step: float = _numbers.number("zoom_step")
	var farther: Button = UiKit.button("photo.farther", func() -> void: view.zoom_by(1.0 / step))
	var closer: Button = UiKit.button("photo.closer", func() -> void: view.zoom_by(step))
	var row: UiRow = UiRow.create(&"photo.zoom", [farther, closer])
	# The rows above and below are as near, and would win.
	farther.focus_neighbor_right = farther.get_path_to(closer)
	closer.focus_neighbor_left = closer.get_path_to(farther)
	return row


func _add_tilt() -> void:
	var step: int = _numbers.integer("tilt_step_degrees")
	var most: int = _numbers.integer("most_tilt_degrees")
	var angles: Array = range(-most, most + 1, step)
	var texts: Array[StringName] = []
	for angle: int in angles:
		texts.append(StringName("%d°" % angle))
	var turn: Callable = func(angle: int) -> void: view.turn_to(deg_to_rad(angle))
	_rows.add_child(_row(&"photo.tilt", angles, texts, turn, 0))


func _row(
	key: StringName,
	options: Array,
	keys: Array[StringName],
	chosen: Callable,
	usual: Variant = null
) -> UiRow:
	var choice: UiChoice = UiChoice.create(options, keys, usual)
	choice.chosen.connect(chosen)
	_choices[key] = choice
	return UiRow.create(key, [choice])


func _start_over() -> void:
	view.reset()
	_fill()
	# The button that was pressed is the last one again.
	(_rows.get_child(-1) as Control).grab_focus()


func _prompts() -> HFlowContainer:
	var line: HFlowContainer = HFlowContainer.new()
	line.add_theme_constant_override(&"h_separation", 28)
	line.add_child(UiPrompt.create(&"interact", &"photo.take"))
	line.add_child(UiPrompt.create(&"use_tool", &"photo.hide"))
	line.add_child(UiPrompt.create(&"ui_cancel", &"ui.prompt.back"))
	return line


## Only the figure. Its lamp still lights the picture.
func _show_player(is_shown: bool) -> void:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	if player == null:
		return
	for rig: Node in player.find_children("*", "ArtRig", true, false):
		(rig as ArtRig).visible = is_shown
