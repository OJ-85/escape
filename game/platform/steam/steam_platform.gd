class_name SteamPlatform
extends PlatformService
## Steam, reached through the GodotSteam library. See docs/features/steam.md.
##
## The library is only in builds for Steam. It is found by name, so nothing here needs it to
## compile, and without it, or without a running Steam, everything answers as if there were no
## store.

const LIBRARY: StringName = &"Steam"
const APP_ID: String = "app_id"
## For trying a build that was not started by Steam: `-- --steam-app=480`.
const APP_ARGUMENT: String = "--steam-app="
const INIT_OK: int = 0
## Set by SteamOS on a Steam Deck, also for games that know nothing of Steam.
const DECK_VARIABLE: String = "SteamDeck"
## Everything that is called on the library. The test of a Steam build looks for each of them.
const METHODS: Array[StringName] = [
	&"steamInitEx",
	&"run_callbacks",
	&"steamShutdown",
	&"getSteamID",
	&"isSteamRunningOnSteamDeck",
	&"getAchievement",
	&"setAchievement",
	&"storeStats",
	&"setRichPresence",
	&"clearRichPresence",
	&"inputInit",
	&"getControllerForGamepadIndex",
	&"getInputTypeForHandle",
	&"showFloatingGamepadTextInput",
]
const SIGNALS: Array[StringName] = [&"overlay_toggled"]
## Names that `UiService.family_of` understands, by Steam's number for the kind of gamepad.
const GAMEPADS: Dictionary[int, String] = {
	5: "PS4 Controller",
	8: "Nintendo",
	9: "Nintendo",
	10: "Nintendo",
	12: "PS3 Controller",
	13: "PS5 Controller",
	14: "SteamDeck",
}
## The single-line kind of the floating keyboard.
const KEYBOARD_ONE_LINE: int = 0

## Null when there is no Steam. Untyped calls, because the class only exists in Steam builds.
var _steam: Object = null
## Unlocks and changes since the last time Steam was told to keep them.
var _is_dirty: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var id: int = app_id(OS.get_cmdline_user_args())
	if id > 0 and Engine.has_singleton(LIBRARY):
		begin(Engine.get_singleton(LIBRARY), id)


func _process(_delta: float) -> void:
	if _steam == null:
		return
	_steam.call(&"run_callbacks")
	if _is_dirty:
		# Steam shows the unlock only once it has been stored.
		_is_dirty = not (_steam.call(&"storeStats") as bool)


func _exit_tree() -> void:
	end()


## The number Steam gave the game. 0 in every build that is not for Steam.
static func app_id(arguments: PackedStringArray) -> int:
	for argument: String in arguments:
		if argument.begins_with(APP_ARGUMENT):
			return argument.trim_prefix(APP_ARGUMENT).to_int()
	return int(Content.tuning(&"steam").number(APP_ID))


## Connects to Steam. False when that failed, and then the game goes on without it.
func begin(library: Object, id: int) -> bool:
	var answer: Dictionary = library.call(&"steamInitEx", id, false)
	if answer.get("status", -1) as int != INIT_OK:
		print("Playing without Steam: %s" % answer.get("verbal", "no answer"))
		return false
	_steam = library
	_steam.call(&"inputInit", false)
	_steam.connect(&"overlay_toggled", _on_overlay_toggled)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	print("Connected to Steam")
	return true


func end() -> void:
	if _steam == null:
		return
	if _is_dirty:
		_steam.call(&"storeStats")
	_steam.call(&"clearRichPresence")
	_steam.disconnect(&"overlay_toggled", _on_overlay_toggled)
	if is_inside_tree():
		get_viewport().gui_focus_changed.disconnect(_on_focus_changed)
	_steam.call(&"steamShutdown")
	_steam = null
	_is_dirty = false


# --- PlatformService


func store_name() -> StringName:
	return &"steam" if _steam != null else &"none"


func unlock_achievement(id: StringName) -> void:
	if _steam == null:
		return
	var api_name: String = AchievementDef.api_name(id)
	var known: Dictionary = _steam.call(&"getAchievement", api_name)
	if not known.get("ret", false) as bool:
		print("Steam does not know the achievement %s" % api_name)
	elif not known.get("achieved", false) as bool:
		_steam.call(&"setAchievement", api_name)
		_is_dirty = true


func set_presence(text_key: StringName, params: Dictionary = {}) -> void:
	if _steam == null:
		return
	if text_key == &"":
		_steam.call(&"clearRichPresence")
		return
	for key: String in params:
		var value: Variant = params[key]
		# A text key becomes the name of a text at Steam, which friends read in their language.
		var text: String = token(value as StringName) if value is StringName else str(value)
		_steam.call(&"setRichPresence", key, text)
	_steam.call(&"setRichPresence", "steam_display", "#" + token(text_key))


func is_handheld() -> bool:
	if _steam != null and _steam.call(&"isSteamRunningOnSteamDeck") as bool:
		return true
	return OS.get_environment(DECK_VARIABLE) == "1"


func user_id() -> String:
	return str(_steam.call(&"getSteamID")) if _steam != null else ""


func gamepad_name(joy: int) -> String:
	var usual: String = super(joy)
	var info: Dictionary = Input.get_joy_info(joy)
	if _steam == null or not info.has("steam_input_index"):
		return usual
	return name_behind(info["steam_input_index"] as int, usual)


func open_keyboard(field: Rect2) -> bool:
	if _steam == null:
		return false
	var at: Rect2i = Rect2i(field)
	return (
		_steam.call(
			&"showFloatingGamepadTextInput",
			KEYBOARD_ONE_LINE,
			at.position.x,
			at.position.y,
			at.size.x,
			at.size.y
		)
		as bool
	)


# --- Helpers


## How Steam names a text of ours: letters, digits and underscores only.
static func token(text_key: StringName) -> String:
	return String(text_key).replace(".", "_")


## The gamepad that Steam Input shows to the game as an Xbox one.
func name_behind(slot: int, usual: String) -> String:
	var handle: int = _steam.call(&"getControllerForGamepadIndex", slot)
	if handle == 0:
		return usual
	return GAMEPADS.get(_steam.call(&"getInputTypeForHandle", handle) as int, usual)


## Nobody should die behind the overlay. Newer libraries also send who opened it.
func _on_overlay_toggled(
	active: bool, _by_user: Variant = null, _app: Variant = null, _process_id: Variant = null
) -> void:
	if active and GameFlow.state == GameFlow.State.PLAYING:
		UiService.tap(&"pause")


## Without a keyboard, a field to type into would be a dead end.
func _on_focus_changed(control: Control) -> void:
	if control is LineEdit and is_handheld() and UiService.current().is_gamepad():
		var place: Transform2D = control.get_viewport().get_screen_transform()
		var area: Rect2 = Rect2(Vector2.ZERO, control.size)
		open_keyboard(place * control.get_global_transform_with_canvas() * area)
