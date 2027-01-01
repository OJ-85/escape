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

var _closing := false
var _fade: Tween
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
	if screen_id in [&"opening", &"brightness"]:
		resized.connect(_fit_page)
		_fit_page()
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
			UiMotion.slide(content, _last_focus, focused)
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
	return not _closing and _child == null and is_visible_in_tree()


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
	if _closing:
		return
	_closing = true
	Events.ui.screen_closed.emit(screen_id)
	closed.emit()
	if not is_inside_tree() or not is_visible_in_tree() or UiMotion.quiet():
		queue_free()
		return
	# Release the controls on this frame. Only the picture lasts a little longer.
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade.tween_property(self, ^"modulate:a", 0., .08)
	_fade.tween_callback(queue_free)


## Short, and the screen can be used from the first moment.
func _fade_in() -> void:
	if _fade != null:
		_fade.kill()
	content.modulate.a = 1.
	content.position = Vector2.ZERO
	if UiMotion.quiet():
		return
	content.modulate.a = 0.
	_fade = create_tween()
	_fade.tween_property(
		content, ^"modulate:a", 1., minf(.16, _tuning.number("transition.seconds"))
	)
	if screen_id == &"confirm":
		var knock := create_tween()
		for offset: float in [-6., 4., -2., 0.]:
			knock.tween_property(content, ^"position:x", offset, .035)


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


## The opening page and the brightness card have fixed print widths. At large
## type, wrap the copy and shrink only the illustration, keeping its aspect.
func _fit_page() -> void:
	var width := maxf(size.x - UiPageScreen.SIDE_MARGIN * 2., 1.)
	if screen_id == &"opening":
		for node: Node in content.find_children("*", "Label", true, false):
			var line := node as Label
			if line.autowrap_mode != TextServer.AUTOWRAP_OFF:
				line.custom_minimum_size.x = minf(width, 1400.)
	elif screen_id == &"brightness":
		var card := UiBrightnessScreen.PICTURE
		var height := maxf(120., size.y - 570.)
		for node: Node in content.find_children("*", "ColorRect", true, false):
			if node is ColorRect and (node as ColorRect).material is ShaderMaterial:
				(node as Control).custom_minimum_size = (
					card * minf(1., minf(width / card.x, height / card.y))
				)
		for node: Node in content.find_children("*", "UiRow", true, false):
			(node as Control).custom_minimum_size.x = minf(card.x, width)
