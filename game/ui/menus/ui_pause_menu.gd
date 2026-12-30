class_name UiPauseMenu
extends UiLayer
## Opens on `pause` while the game is playing. Lives in the world, so it exists exactly when
## there is something to pause.

const LAYER: int = 50
const PAUSE_ON_LEAVING: StringName = &"setting.gameplay.pause_unfocused"

var screen: UiPauseScreen = null

## Waits for the buttons to be let go, so that "back" does not also dodge in the game.
var _resuming: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super._ready()
	# Creates the service, which puts the player's own key bindings in place.
	UiService.current()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	Events.app.flow_changed.connect(_on_flow_changed)


func _process(_delta: float) -> void:
	if _resuming:
		if not _any_held([&"ui_accept", &"ui_cancel", &"pause"]):
			_resuming = false
			GameFlow.change_to(GameFlow.State.PLAYING)
	elif Input.is_action_just_pressed(&"pause"):
		open()


## Somebody who switches to another window must not die there unseen.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Settings.is_on(PAUSE_ON_LEAVING):
		open()


func is_open() -> bool:
	return screen != null


func open() -> void:
	if is_open() or GameFlow.state != GameFlow.State.PLAYING:
		return
	GameFlow.change_to(GameFlow.State.PAUSED)
	screen = UiPauseScreen.new()
	screen.closed.connect(_on_closed)
	root.add_child(screen)


func _any_held(actions: Array[StringName]) -> bool:
	return actions.any(func(action: StringName) -> bool: return Input.is_action_pressed(action))


func _on_closed() -> void:
	screen = null
	_resuming = true


## The flow moved on without this menu, for example to the main menu.
func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if GameFlow.state == GameFlow.State.PAUSED:
		return
	_resuming = false
	if is_open():
		screen.closed.disconnect(_on_closed)
		screen.close()
		screen = null


## A gamepad that runs out of battery must not get the player killed.
func _on_joy_connection_changed(_joy: int, connected: bool) -> void:
	if not connected and UiService.current().is_gamepad():
		open()
