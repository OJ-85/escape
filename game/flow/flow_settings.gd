class_name FlowSettings
extends Node
## Repairs settings at start, writes changes to disk, and applies the window settings.

const WINDOW_MODE: StringName = &"setting.video.window_mode"
const VSYNC: StringName = &"setting.video.vsync"
const FRAME_LIMIT: StringName = &"setting.video.frame_limit"
const RESOLUTION: StringName = &"setting.video.resolution"
## More lines than this are left out when the player wants it.
const FEWER_LINES: int = 1080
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
	repair()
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
		VSYNC:
			var vsync: DisplayServer.VSyncMode = (
				DisplayServer.VSYNC_ENABLED if Settings.is_on(id) else DisplayServer.VSYNC_DISABLED
			)
			if DisplayServer.window_get_vsync_mode() != vsync:
				DisplayServer.window_set_vsync_mode(vsync)
		FRAME_LIMIT:
			Engine.max_fps = frame_limit()
		RESOLUTION:
			get_window().content_scale_mode = scale_mode_for(get_window().size.y)


## 0 means no limit.
static func frame_limit() -> int:
	return (Settings.value(FRAME_LIMIT) as String).to_int()


## Draws the picture at its own size and stretches it, if that is fewer lines than the window has.
static func scale_mode_for(lines: int) -> Window.ContentScaleMode:
	if Settings.value(RESOLUTION) as String != "native" and lines > FEWER_LINES:
		return Window.CONTENT_SCALE_MODE_VIEWPORT
	return Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
