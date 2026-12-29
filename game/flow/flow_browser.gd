class_name FlowBrowser
extends RefCounted
## What differs in the browser version. Its page is tools/web/shell.html, which starts the game
## with `--touch` on phones and tablets and then draws a gamepad over the picture.

const INTERFACE_SCALE: StringName = &"setting.interface.scale"
const TOUCH: String = "--touch"


static func begin() -> void:
	fit_settings(TOUCH in OS.get_cmdline_user_args())
	Events.app.flow_changed.connect(_tell_page)
	(Services.other(&"flow") as FlowService).add_child(FlowBrowserSaves.new())


## Only a click may open fullscreen in a browser, and a phone needs larger text. These are
## defaults, so what the player chose still counts.
static func fit_settings(touch: bool) -> void:
	var settings: ContentRegistry = Content.registry(&"settings")
	(settings.get_def(FlowSettings.WINDOW_MODE) as SettingDef).default = "windowed"
	if touch:
		var scale: SettingDef = settings.get_def(INTERFACE_SCALE) as SettingDef
		scale.default = scale.maximum


## The page shows its buttons for moving and fighting only during play.
static func _tell_page(_from: StringName, to: StringName) -> void:
	var playing: bool = to == GameFlow.STATE_NAMES[GameFlow.State.PLAYING]
	JavaScriptBridge.eval("window.escapePlaying?.(%s)" % ("true" if playing else "false"))
