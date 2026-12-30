class_name FlowBrowser
extends RefCounted
## What differs in the browser version. Its page is tools/web/shell.html, which starts the game
## with `--touch` on phones and tablets and then draws a gamepad over the picture.

const INTERFACE_SCALE: StringName = &"setting.interface.scale"
const TOUCH: String = "--touch"


static func begin() -> void:
	fit_settings(TOUCH in OS.get_cmdline_user_args())
	UiService.is_touch = TOUCH in OS.get_cmdline_user_args()
	if UiService.is_touch:
		UiService.current().use_gamepad(0)
		(Services.other(&"flow") as FlowService).add_child(FlowBrowserBack.new())
		(Engine.get_main_loop() as SceneTree).root.size_changed.connect(_ask_for_covers)
		_ask_for_covers()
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
	if UiService.is_touch:
		_ask_for_covers()


## The page knows how large its buttons are on this screen.
static func _ask_for_covers() -> void:
	keep_clear(str(JavaScriptBridge.eval("window.escapeCovers?.() ?? ''")))


## `covers` holds shares of the screen: the height of the row along the top, then the width and
## the height of the buttons in the lower right, and the same for the lower left.
static func keep_clear(covers: String) -> void:
	var shares: PackedFloat64Array = covers.split_floats(" ", false)
	if shares.size() == 5:
		UiSafeArea.cover(shares[0], Vector2(shares[1], shares[2]), Vector2(shares[3], shares[4]))
