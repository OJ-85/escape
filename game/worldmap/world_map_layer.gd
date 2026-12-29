class_name WorldMapLayer
extends UiLayer
## Unfolds the map on `map` while the game is playing. A world system.

const LAYER: int = 46

var screen: WorldMapScreen = null

## Waits for the buttons to be let go, so that "back" does not also dodge in the game.
var _is_resuming: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	Events.app.flow_changed.connect(_on_flow_changed)


func _process(_delta: float) -> void:
	if _is_resuming:
		var held: Callable = func(action: StringName) -> bool:
			return Input.is_action_pressed(action)
		if not [&"ui_cancel", &"pause", &"map"].any(held):
			_is_resuming = false
			GameFlow.change_to(GameFlow.State.PLAYING)
	elif Input.is_action_just_pressed(&"map"):
		open()


func open() -> void:
	if screen != null or GameFlow.state != GameFlow.State.PLAYING:
		return
	if WorldMapService.current().plan == null:
		Events.ui.toast_requested.emit(&"worldmap.no_map", {})
		return
	GameFlow.change_to(GameFlow.State.PAUSED)
	screen = WorldMapScreen.new()
	screen.closed.connect(_on_closed)
	root.add_child(screen)


func _on_closed() -> void:
	screen = null
	_is_resuming = true


func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if GameFlow.state == GameFlow.State.PAUSED:
		return
	_is_resuming = false
	if screen != null:
		screen.closed.disconnect(_on_closed)
		screen.close()
		screen = null
