class_name CrashWatch
extends Node
## Notices when the game did not end by itself last time. A small file says that the game runs,
## and it goes when the game ends. `CrashWatch.current()`.

const SERVICE: StringName = &"crash_watch"
const MARKER: String = "user://running"

## Whether the last time ended in a crash.
var has_crashed: bool = false
## Empty when nothing is watched.
var marker: String = ""


static func current() -> CrashWatch:
	return Services.other(SERVICE) as CrashWatch


func _ready() -> void:
	# Whoever works on the game stops it in every way there is.
	if OS.has_feature("template") and DisplayServer.get_name() != "headless":
		if GameLogs.are_there():
			begin(MARKER)
	Events.ui.screen_opened.connect(_on_screen_opened)


func _exit_tree() -> void:
	end()


func begin(path: String) -> void:
	marker = path
	has_crashed = FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string("The game is running, or it crashed.\n")


func end() -> void:
	if marker != "" and FileAccess.file_exists(marker):
		DirAccess.remove_absolute(marker)
	marker = ""


## Once, on the first menu after the start.
func _on_screen_opened(screen: StringName) -> void:
	if screen != &"main_menu":
		return
	Events.ui.screen_opened.disconnect(_on_screen_opened)
	if has_crashed:
		_tell.call_deferred()


func _tell() -> void:
	var menu: UiMainMenu = get_tree().current_scene as UiMainMenu
	# Whoever starts for the first time has a question to answer there.
	if menu == null or not menu.screen.is_active():
		return
	var notice: UiConfirm = UiConfirm.create(
		&"help.crash_notice.title", &"help.crash_notice.text", &"help.open_logs"
	)
	notice.confirmed.connect(GameLogs.open.bind(GameLogs.folder()))
	menu.screen.push(notice)
