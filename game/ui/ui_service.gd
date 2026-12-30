class_name UiService
extends Node
## Knows which device the player is using and keeps the player's key bindings.
## Everything that shows a button prompt listens to `input_changed`.

## Another device is in use, or a binding or the glyph style changed.
signal input_changed

const GLYPHS: StringName = &"setting.interface.glyphs"
const SWAP_STICKS: StringName = &"setting.controls.swap_sticks"
const AUTO: StringName = &"auto"
const XBOX: StringName = &"xbox"
const PLAYSTATION: StringName = &"playstation"
const NINTENDO: StringName = &"nintendo"
const PLAYSTATION_NAMES: Array[String] = ["ps3", "ps4", "ps5", "playstation", "dualsense", "sony"]
const NINTENDO_NAMES: Array[String] = ["nintendo", "switch", "joy-con"]
## A mouse that is only nudged does not take over from a gamepad.
const MOUSE_THRESHOLD: float = 4.0

## The page of the browser version draws a gamepad over the picture. A tap reaches the game as a
## mouse, but the player holds no mouse, so it counts as that gamepad.
static var is_touch: bool = false

var device: UiBindings.Device = UiBindings.Device.KEYBOARD
## The gamepad used last, for vibration.
var joy: int = 0

var _family: StringName = XBOX


static func current() -> UiService:
	return Services.other(&"ui") as UiService


## Gamepad button labels for a gamepad's name, as the driver reports it.
static func family_of(joy_name: String) -> StringName:
	var lower: String = joy_name.to_lower()
	for part: String in PLAYSTATION_NAMES:
		if lower.contains(part):
			return PLAYSTATION
	for part: String in NINTENDO_NAMES:
		if lower.contains(part):
			return NINTENDO
	return XBOX


## Presses and lets go of an action, for a finger on something that names it.
static func tap(action: StringName) -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiBindings.load_file()
	UiBindings.swap_sticks(Settings.is_on(SWAP_STICKS))
	Events.app.setting_changed.connect(_on_setting_changed)
	UiContrast.apply(Settings.is_on(UiContrast.SETTING))


func _input(event: InputEvent) -> void:
	if is_touch and event is InputEventMouse:
		return
	if event is InputEventJoypadButton:
		use_gamepad(event.device)
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > UiBindings.AXIS_THRESHOLD:
			use_gamepad(event.device)
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() > MOUSE_THRESHOLD:
			use_keyboard()
	elif event is InputEventKey or event is InputEventMouseButton:
		use_keyboard()


func is_gamepad() -> bool:
	return device == UiBindings.Device.GAMEPAD


## The style of gamepad glyphs: the player's choice, or what is connected.
func glyph_family() -> StringName:
	var chosen: StringName = StringName(Settings.value(GLYPHS) as String)
	return _family if chosen == AUTO else chosen


func use_keyboard() -> void:
	_use(UiBindings.Device.KEYBOARD, _family)


func use_gamepad(from_joy: int) -> void:
	joy = from_joy
	_use(UiBindings.Device.GAMEPAD, family_of(Services.platform.gamepad_name(joy)))


## Binds and stores. Returns the action that lost this input, as UiBindings.bind does.
func rebind(action: StringName, event: InputEvent) -> StringName:
	var other: StringName = UiBindings.bind(action, event)
	_store()
	return other


func reset_bindings() -> void:
	UiBindings.reset()
	UiBindings.swap_sticks(Settings.is_on(SWAP_STICKS))
	_store()


func _store() -> void:
	if UiBindings.save_file() != OK:
		push_warning("The controls could not be saved")
	input_changed.emit()


func _use(new_device: UiBindings.Device, family: StringName) -> void:
	if new_device == device and family == _family:
		return
	device = new_device
	_family = family
	input_changed.emit()


func _on_setting_changed(id: StringName, _value: Variant) -> void:
	if id == GLYPHS:
		input_changed.emit()
	elif id == SWAP_STICKS:
		UiBindings.swap_sticks(Settings.is_on(id))
		input_changed.emit()
	elif id == UiContrast.SETTING:
		UiContrast.apply(Settings.is_on(id))
