class_name UiGlyph
extends Control
## Draws the key or gamepad button of an action, for the device in use. Drawn by code, so it
## is sharp at every size and needs no images.

const THEME_TYPE: StringName = &"Glyph"
## Where the engine cannot tell what the player's keyboard layout prints on a key.
const NO_LAYOUT: Array[String] = ["headless", "web"]
const PADDING: float = 11.0
const LINE: float = 2.0
const FILL_ALPHA: float = 0.12
const KEY_NAMES: Dictionary[Key, String] = {
	KEY_QUOTELEFT: "`",
	KEY_ESCAPE: "Esc",
	KEY_PAGEUP: "PgUp",
	KEY_PAGEDOWN: "PgDn",
	KEY_INSERT: "Ins",
	KEY_DELETE: "Del",
	KEY_BACKSPACE: "Bksp",
	KEY_CAPSLOCK: "Caps",
	KEY_COMMA: ",",
	KEY_PERIOD: ".",
	KEY_SLASH: "/",
	KEY_BACKSLASH: "\\",
	KEY_SEMICOLON: ";",
	KEY_APOSTROPHE: "'",
	KEY_BRACKETLEFT: "[",
	KEY_BRACKETRIGHT: "]",
	KEY_MINUS: "-",
	KEY_EQUAL: "=",
	KEY_LEFT: "←",
	KEY_RIGHT: "→",
	KEY_UP: "↑",
	KEY_DOWN: "↓",
}
## Labels by position: bottom, right, left, top. PlayStation has shapes instead.
const DECK := &"deck"
const FACE_LETTERS: Dictionary[StringName, String] = {
	UiService.XBOX: "ABXY", UiService.NINTENDO: "BAYX", DECK: "ABXY"
}
## Text keys of the PlayStation shapes, in the same order.
const SHAPES: Array[StringName] = [
	&"ui.button.cross", &"ui.button.circle", &"ui.button.square", &"ui.button.triangle"
]
## Left shoulder, right shoulder, left trigger, right trigger.
const SHOULDERS: Dictionary[StringName, Array] = {
	DECK: ["L1", "R1", "L2", "R2"],
	UiService.XBOX: ["LB", "RB", "LT", "RT"],
	UiService.PLAYSTATION: ["L1", "R1", "L2", "R2"],
	UiService.NINTENDO: ["L", "R", "ZL", "ZR"],
}

var action: StringName = &"":
	set(value):
		action = value
		_update()
## Set to draw one device's binding whatever is in use, as the controls page does.
var fixed_device: int = -1:
	set(value):
		fixed_device = value
		_update()

var _event: InputEvent = null
var _family: StringName = UiService.XBOX


static func create(for_action: StringName, device: int = -1) -> UiGlyph:
	var glyph: UiGlyph = UiGlyph.new()
	glyph.fixed_device = device
	glyph.action = for_action
	return glyph


## The label of a key in the player's own keyboard layout.
static func key_name(event: InputEventKey) -> String:
	var code: Key = event.keycode
	if code == KEY_NONE:
		code = event.physical_keycode
		if not DisplayServer.get_name() in NO_LAYOUT:
			code = DisplayServer.keyboard_get_keycode_from_physical(code)
	return KEY_NAMES.get(code, OS.get_keycode_string(code)) as String


## The name of an action's key or button on the device in use, for a sentence. Where only a
## drawing will do, it is the name of the action.
static func name_of(for_action: StringName) -> String:
	var service: UiService = UiService.current()
	var event: InputEvent = UiBindings.event_for(for_action, service.device)
	if event is InputEventKey:
		return key_name(event as InputEventKey)
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null and button.button_index <= JOY_BUTTON_Y:
		var family: StringName = service.glyph_family()
		if family == UiService.PLAYSTATION:
			return Localization.text(SHAPES[button.button_index])
		return FACE_LETTERS[family][button.button_index]
	return Localization.text(StringName("ui.action." + for_action))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _ready() -> void:
	UiService.current().input_changed.connect(_update)
	_update()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_update()


## On a touch screen a glyph that stands alone in a menu, as beside the tabs, can be tapped.
func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		UiService.tap(action)


## True when the action has nothing bound on this device.
func is_unbound() -> bool:
	return _event == null


func _update() -> void:
	if not is_node_ready():
		return
	var device: int = fixed_device if fixed_device >= 0 else int(UiService.current().device)
	_event = null
	if InputMap.has_action(action):
		_event = UiBindings.event_for(action, device as UiBindings.Device)
	var service := UiService.current()
	_family = service.glyph_family()
	# Steam Input can report the built-in controls as a generic Xbox pad.
	if (
		_family == UiService.XBOX
		and Settings.value(UiService.GLYPHS) == "auto"
		and Services.platform.is_handheld()
	):
		var device_name := Services.platform.gamepad_name(service.joy).to_lower()
		if device_name.is_empty() or "steam" in device_name:
			_family = DECK
	var can_tap: bool = UiService.is_touch and fixed_device < 0 and not get_parent() is UiPrompt
	mouse_filter = Control.MOUSE_FILTER_STOP if can_tap else Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(_width(), _height())
	update_minimum_size()
	queue_redraw()


func _height() -> float:
	return get_theme_constant(&"height", THEME_TYPE)


func _width() -> float:
	var height: float = _height()
	if _event is InputEventKey:
		return maxf(height, _text_width(key_name(_event as InputEventKey)) + PADDING * 2.0)
	if _event is InputEventMouseButton:
		return height * 0.8
	if _shoulder_label() != "":
		return height * 1.25
	return height


func _text_width(text: String) -> float:
	var font: Font = get_theme_font(&"font", THEME_TYPE)
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x


func _font_size() -> int:
	return get_theme_font_size(&"font_size", THEME_TYPE)


func _shoulder_label() -> String:
	var labels: Array = SHOULDERS[_family]
	if _event is InputEventJoypadButton:
		match (_event as InputEventJoypadButton).button_index:
			JOY_BUTTON_LEFT_SHOULDER:
				return labels[0] as String
			JOY_BUTTON_RIGHT_SHOULDER:
				return labels[1] as String
	elif _event is InputEventJoypadMotion:
		match (_event as InputEventJoypadMotion).axis:
			JOY_AXIS_TRIGGER_LEFT:
				return labels[2] as String
			JOY_AXIS_TRIGGER_RIGHT:
				return labels[3] as String
	return ""


# --- Drawing


func _draw() -> void:
	var ink: Color = get_theme_color(&"text", &"Palette")
	var area: Rect2 = Rect2(Vector2.ZERO, size).grow(-LINE)
	if _event is InputEventKey:
		_draw_plate(area, 5, ink)
		_draw_text(key_name(_event as InputEventKey), ink)
	elif _event is InputEventMouseButton:
		_draw_mouse((_event as InputEventMouseButton).button_index, ink)
	elif _shoulder_label() != "":
		_draw_plate(area, 9, ink)
		_draw_text(_shoulder_label(), ink)
	elif _event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = _event as InputEventJoypadMotion
		_draw_stick(motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y], false, ink)
	elif _event is InputEventJoypadButton:
		_draw_button((_event as InputEventJoypadButton).button_index, ink)
	else:
		_draw_text("-", get_theme_color(&"muted", &"Palette"))


func _draw_button(button: JoyButton, ink: Color) -> void:
	match button:
		JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y:
			var surface := ink
			if not Settings.is_on(UiContrast.SETTING):
				if _family == UiService.XBOX:
					surface = [Color("9bc47c"), Color("ee9380"), Color("89bbdd"), Color("f6d280")][button]
				elif _family == DECK:
					surface = Color("98c7de")
			_draw_disc(surface)
			if _family == UiService.PLAYSTATION:
				_draw_shape(button, ink)
			else:
				_draw_text(FACE_LETTERS[_family][button], ink)
		JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK:
			_draw_stick(button == JOY_BUTTON_LEFT_STICK, true, ink)
		JOY_BUTTON_DPAD_UP:
			_draw_dpad(Vector2.UP, ink)
		JOY_BUTTON_DPAD_DOWN:
			_draw_dpad(Vector2.DOWN, ink)
		JOY_BUTTON_DPAD_LEFT:
			_draw_dpad(Vector2.LEFT, ink)
		JOY_BUTTON_DPAD_RIGHT:
			_draw_dpad(Vector2.RIGHT, ink)
		JOY_BUTTON_START, JOY_BUTTON_BACK:
			_draw_menu_button(button == JOY_BUTTON_START, ink)
		_:
			_draw_disc(ink)
			_draw_text(str(button), ink)


func _draw_plate(area: Rect2, radius: int, ink: Color) -> void:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	var cap := not _event is InputEventMouseButton
	plate.bg_color = Color("21282a") if cap else Color(ink, FILL_ALPHA)
	if cap and Settings.is_on(UiContrast.SETTING):
		plate.bg_color = Color.BLACK
	plate.border_color = ink
	plate.set_border_width_all(int(LINE))
	if cap:
		plate.border_width_bottom = 4
		plate.border_color = ink
	plate.set_corner_radius_all(radius)
	draw_style_box(plate, area)


func _draw_disc(ink: Color) -> void:
	var radius: float = size.y / 2.0 - LINE
	draw_circle(size / 2.0, radius, Color("101214"), true, -1., true)
	if not Settings.is_on(UiContrast.SETTING):
		draw_arc(size / 2., radius - 2., .3, PI - .3, 18, Color(ink, .55), 2., true)
		if _family == DECK:
			draw_arc(size / 2., radius - 3., -2.1, -1.04, 12, ink, 2., true)
	draw_circle(size / 2.0, radius, ink, false, LINE, true)


func _draw_text(text: String, ink: Color) -> void:
	var font: Font = get_theme_font(&"font", THEME_TYPE)
	var height: float = font.get_ascent(_font_size()) - font.get_descent(_font_size())
	var at: Vector2 = Vector2((size.x - _text_width(text)) / 2.0, (size.y + height) / 2.0)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(), ink)


func _draw_shape(button: JoyButton, ink: Color) -> void:
	var centre: Vector2 = size / 2.0
	var reach: float = size.y * 0.19
	match button:
		JOY_BUTTON_A:
			draw_line(
				centre - Vector2(reach, reach), centre + Vector2(reach, reach), ink, LINE, true
			)
			draw_line(
				centre + Vector2(-reach, reach), centre + Vector2(reach, -reach), ink, LINE, true
			)
		JOY_BUTTON_B:
			draw_circle(centre, reach * 1.1, ink, false, LINE, true)
		JOY_BUTTON_X:
			var corner: Vector2 = centre - Vector2(reach, reach)
			draw_rect(Rect2(corner, Vector2.ONE * reach * 2.0), ink, false, LINE, true)
		JOY_BUTTON_Y:
			var top: Vector2 = centre + Vector2(0.0, -reach * 1.25)
			var side: Vector2 = Vector2(reach * 1.2, reach * 0.8)
			var left: Vector2 = centre + Vector2(-side.x, side.y)
			draw_polyline([top, centre + side, left, top], ink, LINE, true)


## A stick that is tilted has arrows around it. One that is pressed is filled.
func _draw_stick(left: bool, pressed: bool, ink: Color) -> void:
	var centre: Vector2 = size / 2.0
	var radius: float = size.y * 0.33
	var letter: Color = ink
	if pressed:
		draw_circle(centre, size.y / 2.0 - LINE, ink, false, LINE, true)
		draw_circle(centre, radius, ink, true, -1.0, true)
		letter = get_theme_color(&"backdrop", &"Palette")
	else:
		draw_circle(centre, radius, ink, false, LINE, true)
		for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var tip: Vector2 = centre + side * size.y * 0.5
			var base: Vector2 = centre + side * size.y * 0.4
			var wing: Vector2 = side.orthogonal() * size.y * 0.1
			draw_colored_polygon([tip, base + wing, base - wing], ink)
	_draw_text("L" if left else "R", letter)


func _draw_dpad(direction: Vector2, ink: Color) -> void:
	var centre: Vector2 = size / 2.0
	var arm: float = size.y * 0.27
	var half: float = arm / 2.0
	for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var at: Vector2 = centre + side * arm - Vector2(half, half)
		var plate: Rect2 = Rect2(at, Vector2(arm, arm)).grow(-1.0)
		draw_rect(plate, ink if side == direction else Color(ink, 0.3))


func _draw_menu_button(start: bool, ink: Color) -> void:
	_draw_disc(ink)
	var centre: Vector2 = size / 2.0
	var reach: float = size.y * 0.17
	if start:
		for line: int in [-1, 0, 1]:
			var y: float = centre.y + line * reach * 0.8
			draw_line(Vector2(centre.x - reach, y), Vector2(centre.x + reach, y), ink, LINE)
	else:
		var pane: Vector2 = Vector2(reach * 1.4, reach * 1.2)
		draw_rect(Rect2(centre - pane * 0.75, pane), ink, false, LINE)
		draw_rect(Rect2(centre - pane * 0.2, pane), ink, true)


func _draw_mouse(button: MouseButton, ink: Color) -> void:
	var body: Rect2 = Rect2(Vector2.ZERO, size).grow(-LINE)
	var middle: float = body.position.y + body.size.y * 0.42
	var half: Vector2 = Vector2(body.size.x / 2.0, body.size.y * 0.42)
	if button == MOUSE_BUTTON_LEFT or button == MOUSE_BUTTON_RIGHT:
		var lit: StyleBoxFlat = StyleBoxFlat.new()
		lit.bg_color = ink
		var at: Vector2 = body.position
		if button == MOUSE_BUTTON_LEFT:
			lit.corner_radius_top_left = int(half.x)
		else:
			lit.corner_radius_top_right = int(half.x)
			at.x += half.x
		draw_style_box(lit, Rect2(at, half))
	_draw_plate(body, int(half.x), ink)
	draw_line(Vector2(body.position.x, middle), Vector2(body.end.x, middle), ink, LINE)
	var centre: Vector2 = Vector2(size.x / 2.0, body.position.y + half.y * 0.55)
	var reach: float = size.x * 0.14
	match button:
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
			pass
		MOUSE_BUTTON_MIDDLE:
			draw_rect(Rect2(centre - Vector2(reach / 2.0, reach), Vector2(reach, reach * 2.0)), ink)
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			var way: float = -1.0 if button == MOUSE_BUTTON_WHEEL_UP else 1.0
			var tip: Vector2 = centre + Vector2(0.0, reach * 1.2 * way)
			var base: Vector2 = centre - Vector2(0.0, reach * 0.8 * way)
			var wing: Vector2 = Vector2(reach * 1.3, 0.0)
			draw_colored_polygon([tip, base + wing, base - wing], ink)
		_:
			var font: Font = get_theme_font(&"font", THEME_TYPE)
			var at: Vector2 = Vector2(0.0, body.end.y - body.size.y * 0.14)
			draw_string(font, at, str(button), HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, ink)
