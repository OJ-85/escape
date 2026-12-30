class_name UiBindings
extends RefCounted
## Which key and which gamepad button triggers each action. Works directly on the InputMap,
## so everything that reads actions follows a change at once. Only changes are stored.

enum Device { KEYBOARD, GAMEPAD }

const PATH: String = "user://controls.cfg"
const FILE_SECTIONS: Dictionary[Device, String] = {
	Device.KEYBOARD: "keyboard", Device.GAMEPAD: "gamepad"
}
## The actions a player can change, in the order of the controls page.
const SECTIONS: Dictionary[StringName, Array] = {
	&"movement":
	[
		&"move_up",
		&"move_down",
		&"move_left",
		&"move_right",
		&"sprint",
		&"crouch",
		&"traverse",
		&"dodge",
	],
	&"combat": [&"attack_light", &"attack_heavy", &"block", &"shove", &"reload"],
	&"aim": [&"aim_up", &"aim_down", &"aim_left", &"aim_right"],
	&"items":
	[
		&"interact",
		&"use_tool",
		&"torch",
		&"quick_heal",
		&"hotbar_next",
		&"hotbar_previous",
		&"hotbar_1",
		&"hotbar_2",
		&"hotbar_3",
		&"hotbar_4",
	],
	&"screens": [&"inventory", &"map", &"journal", &"craft"],
}
## These always work, so a player can never lock themselves out of the menus.
const RESERVED: Array[StringName] = [&"pause", &"debug_console"]
## On a gamepad these share the button of another action, and follow when that one changes.
const SHARED: Dictionary[StringName, StringName] = {&"reload": &"interact"}
## Browsers keep some keys for themselves. Crouching forward with Ctrl and W closes the tab.
const WEB_KEYS: Dictionary[StringName, Key] = {
	&"crouch": KEY_C,
	&"dodge": KEY_Z,
	&"craft": KEY_B,
}
## The directions of the two sticks that can trade places.
const STICKS: Dictionary[StringName, StringName] = {
	&"move_up": &"aim_up",
	&"move_down": &"aim_down",
	&"move_left": &"aim_left",
	&"move_right": &"aim_right",
}
const TRIGGERS: Array[JoyAxis] = [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
const AXIS_THRESHOLD: float = 0.5


static func actions() -> Array[StringName]:
	var result: Array[StringName] = []
	for section: StringName in SECTIONS:
		result.append_array(SECTIONS[section])
	return result


static func device_of(event: InputEvent) -> Device:
	var gamepad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	return Device.GAMEPAD if gamepad else Device.KEYBOARD


## The event that triggers an action on a device now, or null.
static func event_for(action: StringName, device: Device) -> InputEvent:
	return _first(InputMap.action_get_events(action), device)


static func default_for(action: StringName, device: Device) -> InputEvent:
	if device == Device.KEYBOARD and WEB_KEYS.has(action) and OS.has_feature("web"):
		return _key(WEB_KEYS[action])
	var setting: Dictionary = ProjectSettings.get_setting("input/" + action, {})
	return _first(setting.get("events", []) as Array, device)


## Sticks stay where they are: movement needs all four directions of one stick.
static func is_fixed(action: StringName, device: Device) -> bool:
	if device == Device.GAMEPAD and SHARED.has(action):
		return true
	var motion: InputEventJoypadMotion = default_for(action, device) as InputEventJoypadMotion
	return motion != null and not motion.axis in TRIGGERS


## The binding that a raw input event stands for, or null if it cannot be one.
static func from_input(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return _key(code) if key.pressed and not key.echo and code != KEY_NONE else null
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		return _mouse(mouse.button_index) if mouse.pressed else null
	if event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event as InputEventJoypadButton
		return _button(button.button_index) if button.pressed else null
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null and motion.axis in TRIGGERS and motion.axis_value > AXIS_THRESHOLD:
		return _axis(motion.axis, 1.0)
	return null


static func is_reserved(event: InputEvent) -> bool:
	return RESERVED.any(
		func(action: StringName) -> bool: return InputMap.action_has_event(action, event)
	)


## Binds an action. If another action used that input, the two swap, and the other action is
## returned. It may be left without an input, when this action had none to give.
static func bind(action: StringName, event: InputEvent) -> StringName:
	var device: Device = device_of(event)
	var previous: InputEvent = event_for(action, device)
	var other: StringName = &""
	for candidate: StringName in actions():
		if is_fixed(candidate, device):
			continue
		if candidate != action and encode(event_for(candidate, device)) == encode(event):
			other = candidate
			_replace(other, device, previous)
	_replace(action, device, event)
	return other


static func reset() -> void:
	for action: StringName in actions():
		for device: Device in FILE_SECTIONS:
			_replace(action, device, default_for(action, device))


## Moves with the right stick and aims with the left, or back again.
static func swap_sticks(swapped: bool) -> void:
	for move: StringName in STICKS:
		var aim: StringName = STICKS[move]
		_replace(move, Device.GAMEPAD, default_for(aim if swapped else move, Device.GAMEPAD))
		_replace(aim, Device.GAMEPAD, default_for(move if swapped else aim, Device.GAMEPAD))


static func save_file(path: String = PATH) -> Error:
	var file: ConfigFile = ConfigFile.new()
	for action: StringName in actions():
		for device: Device in FILE_SECTIONS:
			var now: String = encode(event_for(action, device))
			if not is_fixed(action, device) and now != encode(default_for(action, device)):
				file.set_value(FILE_SECTIONS[device], action, now)
	return file.save(path)


## Anything unknown or damaged in the file is skipped, which leaves the default.
static func load_file(path: String = PATH) -> void:
	reset()
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return
	for action: StringName in actions():
		for device: Device in FILE_SECTIONS:
			var code: Variant = file.get_value(FILE_SECTIONS[device], action, 0)
			if not code is String or is_fixed(action, device):
				continue
			var event: InputEvent = decode(code as String)
			if code == "" or (event != null and device_of(event) == device):
				_replace(action, device, event)


## A short text such as "key:69" or "axis:5". Empty for no event.
static func encode(event: InputEvent) -> String:
	if event is InputEventKey:
		return "key:%d" % (event as InputEventKey).physical_keycode
	if event is InputEventMouseButton:
		return "mouse:%d" % (event as InputEventMouseButton).button_index
	if event is InputEventJoypadButton:
		return "button:%d" % (event as InputEventJoypadButton).button_index
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		return "axis:%d:%d" % [motion.axis, signi(roundi(motion.axis_value))]
	return ""


static func decode(code: String) -> InputEvent:
	var parts: PackedStringArray = code.split(":")
	if parts.size() < 2 or not parts[1].is_valid_int():
		return null
	var number: int = parts[1].to_int()
	match parts[0]:
		"key":
			return _key(number as Key) if number > 0 else null
		"mouse":
			return _mouse(number as MouseButton) if number in range(1, 10) else null
		"button":
			return _button(number as JoyButton) if number in range(0, JOY_BUTTON_MAX) else null
		"axis":
			return _axis(number as JoyAxis, 1.0) if number in TRIGGERS else null
	return null


static func _first(events: Array, device: Device) -> InputEvent:
	for event: InputEvent in events:
		if device_of(event) == device:
			return event
	return null


static func _replace(action: StringName, device: Device, event: InputEvent) -> void:
	for old: InputEvent in InputMap.action_get_events(action):
		if device_of(old) == device:
			InputMap.action_erase_event(action, old)
	if event != null:
		InputMap.action_add_event(action, event)
	if device == Device.GAMEPAD:
		for follower: StringName in SHARED:
			if SHARED[follower] == action:
				_replace(follower, device, event)


static func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.device = -1
	event.physical_keycode = code
	return event


static func _mouse(index: MouseButton) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.device = -1
	event.button_index = index
	return event


static func _button(index: JoyButton) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = -1
	event.button_index = index
	return event


static func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = -1
	event.axis = axis
	event.axis_value = value
	return event
