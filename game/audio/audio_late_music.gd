class_name AudioLateMusic
extends RefCounted
## In the browser the music is a pack of its own, which arrives after the game has started, so
## that nobody waits for an hour of music before the menu. tools/web/split.py makes that pack and
## tools/web/shell.html fetches it.

const PACK: String = "/tmp/music.pck"
## Stays in the main pack, because the menu plays it at once.
const AT_ONCE: String = "music.title"

## True while music is still on its way.
static var waiting: bool = false

static var _music: AudioMusic = null
# The browser drops a callback that nothing here holds on to.
static var _callback: JavaScriptObject = null


static func begin(music: AudioMusic) -> void:
	if not OS.has_feature("web") or _callback != null:
		return
	_music = music
	waiting = true
	_callback = JavaScriptBridge.create_callback(_arrived)
	JavaScriptBridge.get_interface("window").set("escapeMusicArrived", _callback)
	# A pack from the browser's cache can be here before the game is.
	if JavaScriptBridge.eval("Boolean(window.escapeMusicHere)"):
		_arrived([])


static func is_missing(id: StringName) -> bool:
	return waiting and not String(id).begins_with(AT_ONCE)


static func _arrived(_arguments: Array) -> void:
	if not waiting:
		return
	if not ProjectSettings.load_resource_pack(PACK, false):
		push_error("The music pack cannot be read")
		return
	waiting = false
	if is_instance_valid(_music):
		_music.try_again()
