class_name FlowSettings
extends Node
## Repairs settings at start, writes changes to disk, and applies the window settings.

const WINDOW_MODE: StringName = &"setting.video.window_mode"
const MONITOR: StringName = &"setting.video.monitor"
const VSYNC: StringName = &"setting.video.vsync"
const FRAME_LIMIT: StringName = &"setting.video.frame_limit"
const RESOLUTION: StringName = &"setting.video.resolution"
## The world is laid out for this many lines, whatever the screen has.
const LINES: int = 1080
const WINDOW_MODES: Dictionary[StringName, DisplayServer.WindowMode] = {
	&"windowed": DisplayServer.WINDOW_MODE_WINDOWED,
	&"fullscreen": DisplayServer.WINDOW_MODE_FULLSCREEN,
	&"exclusive": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
}

var _timer: Timer = Timer.new()


func _ready() -> void:
	_timer.one_shot = true
	_timer.timeout.connect(save_now)
	add_child(_timer)


## Not part of `_ready`, so tests and sandboxes leave the window and the player's file alone.
func begin() -> void:
	if OS.has_feature("web"):
		FlowBrowser.begin()
	FlowMachine.begin()
	repair()
	# Without a choice the system decides where the window opens.
	if monitor() > 0:
		_apply(MONITOR)
	_apply(WINDOW_MODE)
	_apply(VSYNC)
	_apply(FRAME_LIMIT)
	_apply(RESOLUTION)
	get_window().size_changed.connect(_apply.bind(RESOLUTION))
	Events.app.setting_changed.connect(_on_setting_changed)


## Resets every value that a hand edit or an older version left unusable.
func repair() -> void:
	for def: ContentDef in Content.registry(&"settings").all():
		if not is_valid(def as SettingDef, Settings.value(def.id)):
			Settings.reset_to_default(def.id)


static func is_valid(def: SettingDef, value: Variant) -> bool:
	match def.type:
		&"toggle":
			return value is bool
		&"range":
			if not (value is float or value is int):
				return false
			return (value as float) >= def.minimum and (value as float) <= def.maximum
		&"choice":
			if not (value is String or value is StringName):
				return false
			return StringName(value as String) in def.options
	return false


func save_now() -> void:
	_timer.stop()
	if Settings.save_file() != OK:
		Events.ui.toast_requested.emit(&"flow.settings.failed", {})


## Dragging a slider changes a setting many times, so wait until it rests.
func _on_setting_changed(id: StringName, _value: Variant) -> void:
	_timer.start(Content.tuning(&"flow").number("settings.save_delay_seconds"))
	_apply(id)


func _apply(id: StringName) -> void:
	match id:
		WINDOW_MODE:
			var mode: DisplayServer.WindowMode = WINDOW_MODES[StringName(
				Settings.value(id) as String
			)]
			if DisplayServer.window_get_mode() != mode:
				DisplayServer.window_set_mode(mode)
		MONITOR:
			var screen: int = screen_for(monitor(), DisplayServer.get_screen_count())
			if DisplayServer.window_get_current_screen() != screen:
				DisplayServer.window_set_current_screen(screen)
		VSYNC:
			var vsync: DisplayServer.VSyncMode = (
				DisplayServer.VSYNC_ENABLED if Settings.is_on(id) else DisplayServer.VSYNC_DISABLED
			)
			if DisplayServer.window_get_vsync_mode() != vsync:
				DisplayServer.window_set_vsync_mode(vsync)
		FRAME_LIMIT:
			Engine.max_fps = frame_limit()
		RESOLUTION:
			draw_with_lines(get_window(), (Settings.value(id) as String).to_int())


## The number of the chosen monitor, from 1. 0 means the main one.
static func monitor() -> int:
	return (Settings.value(MONITOR) as String).to_int()


## A monitor that is no longer plugged in must not take the window with it.
static func screen_for(number: int, screens: int) -> int:
	if number < 1 or number > screens:
		return DisplayServer.get_primary_screen()
	return number - 1


## 0 means no limit.
static func frame_limit() -> int:
	return (Settings.value(FRAME_LIMIT) as String).to_int()


## Draws the picture with fewer lines than the window has and stretches it. The game shows as
## much of the world as before. 0 means as many lines as the window has.
static func draw_with_lines(window: Window, lines: int) -> void:
	var is_smaller: bool = lines > 0 and lines < window.size.y
	var mode: Window.ContentScaleMode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var height: int = LINES
	if is_smaller:
		mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		height = lines
	window.content_scale_mode = mode
	window.content_scale_size = Vector2i(roundi(height * 16.0 / 9.0), height)
	window.content_scale_factor = float(height) / LINES
