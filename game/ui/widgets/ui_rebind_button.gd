class_name UiRebindButton
extends Button
## Shows the input of one action on one device. Pressing it waits for a new input.

signal rebound(action: StringName, other: StringName)
signal refused(reason_key: StringName)

const MINIMUM_SIZE: Vector2 = Vector2(210.0, 46.0)

var action: StringName = &""
var device: UiBindings.Device = UiBindings.Device.KEYBOARD
var capturing: bool = false

var _glyph: UiGlyph = null


static func create(for_action: StringName, for_device: UiBindings.Device) -> UiRebindButton:
	var button: UiRebindButton = UiRebindButton.new()
	button.action = for_action
	button.device = for_device
	button._glyph = UiGlyph.create(for_action, for_device)
	var centre: CenterContainer = CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.add_child(button._glyph)
	button.add_child(centre)
	if UiBindings.is_fixed(for_action, for_device):
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
	return button


func _init() -> void:
	custom_minimum_size = MINIMUM_SIZE
	pressed.connect(_set_capturing.bind(true))
	focus_exited.connect(_set_capturing.bind(false))
	visibility_changed.connect(_set_capturing.bind(false))
	UiKit.focus_on_hover(self)


## Runs before the menu sees the event, because the new input may well be "back" or "accept".
func _input(event: InputEvent) -> void:
	if not capturing:
		return
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	var binding: InputEvent = UiBindings.from_input(event)
	if binding == null:
		return
	# The other device cancels, so nobody is stuck waiting for a keyboard they do not have.
	if UiBindings.device_of(binding) != device or InputMap.action_has_event(&"pause", binding):
		_set_capturing(false)
		return
	if UiBindings.is_reserved(binding):
		refused.emit(&"ui.controls.reserved")
		return
	_set_capturing(false)
	rebound.emit(action, UiService.current().rebind(action, binding))


func _set_capturing(on: bool) -> void:
	capturing = on
	_glyph.visible = not on
	text = ""
	if on:
		var gamepad: bool = device == UiBindings.Device.GAMEPAD
		text = "ui.controls.press_button" if gamepad else "ui.controls.press_key"
