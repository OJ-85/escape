class_name UiScreen
extends Control
## Base of every menu screen. Keeps the focus on something, so a gamepad always works, and
## lets one screen open another on top of itself.
##
## Put controls into `content`. A screen that is added with `push` hides it until it closes.

signal closed

var content: Control = Control.new()
## Announced on Events.ui when the screen opens and closes.
var screen_id: StringName = &""
## False for the main menu, which has nothing to go back to.
var can_go_back: bool = true

var _child: UiScreen = null
var _last_focus: Control = null
var _repeat_left: float = 0.0
var _tuning: TuningTable = Content.tuning(&"ui")


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(content)


func _ready() -> void:
	_build()
	if not can_go_back:
		content.add_to_group(UiPrompt.WAY_BACK)
	Events.ui.screen_opened.emit(screen_id)
	focus_something()
	_fade_in()


func _process(delta: float) -> void:
	if not is_active():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null:
		focus_something()
		return
	if focused != _last_focus:
		if is_ancestor_of(focused) and is_instance_valid(_last_focus):
			Services.audio.play_ui(UiKit.SOUND_MOVE)
		_last_focus = focused
	_repeat_navigation(delta, focused)


func _unhandled_input(event: InputEvent) -> void:
	if not is_active() or not can_go_back:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		Services.audio.play_ui(UiKit.SOUND_BACK)
		_back()


## Visible and not covered by a screen of its own.
func is_active() -> bool:
	return _child == null and is_visible_in_tree()


## The screen in front of all others, which may be this one.
func top() -> UiScreen:
	return self if _child == null else _child.top()


func focus_something() -> void:
	if not is_active():
		return
	if is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree():
		if _last_focus.focus_mode == Control.FOCUS_ALL and is_ancestor_of(_last_focus):
			_last_focus.grab_focus()
			return
	var first: Control = _first_focus()
	if first != null:
		first.grab_focus()


## Opens a screen over this one, which comes back when the other closes.
func push(screen: UiScreen) -> void:
	_child = screen
	content.visible = false
	screen.closed.connect(_on_child_closed)
	add_child(screen)


func close() -> void:
	Events.ui.screen_closed.emit(screen_id)
	closed.emit()
	queue_free()


## Short, and the screen can be used from the first moment.
func _fade_in() -> void:
	content.modulate.a = 0.0
	var fade: Tween = create_tween()
	fade.tween_property(content, ^"modulate:a", 1.0, _tuning.number("transition.seconds"))


## Fills `content`. Runs once, before the screen gets the focus.
func _build() -> void:
	pass


func _first_focus() -> Control:
	return UiKit.first_focus(content)


func _back() -> void:
	close()


## Called when a screen on top of this one has closed.
func _resumed() -> void:
	pass


func _on_child_closed() -> void:
	_child = null
	content.visible = true
	_resumed()
	focus_something()
	_fade_in()


## The engine repeats keys, but not gamepad directions, which makes long lists slow.
func _repeat_navigation(delta: float, focused: Control) -> void:
	var step: int = (
		int(Input.is_action_pressed(&"ui_down")) - int(Input.is_action_pressed(&"ui_up"))
	)
	if step == 0 or not UiService.current().is_gamepad():
		_repeat_left = _tuning.number("navigation.repeat_delay_seconds")
		return
	_repeat_left -= delta
	if _repeat_left > 0.0:
		return
	_repeat_left = _tuning.number("navigation.repeat_interval_seconds")
	var next: Control = focused.find_valid_focus_neighbor(SIDE_BOTTOM if step > 0 else SIDE_TOP)
	if next != null:
		next.grab_focus()
