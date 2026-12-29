class_name EscapeBoardLayer
extends UiLayer
## Opens the escape board and pauses the game meanwhile. A world system.

const GROUP: StringName = &"escape_board_layer"
const LAYER: int = 46

var screen: EscapeBoardScreen = null

## Waits for the buttons to be let go, so that closing does nothing in the game.
var _resuming: bool = false


static func current(tree: SceneTree) -> EscapeBoardLayer:
	return tree.get_first_node_in_group(GROUP) as EscapeBoardLayer


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	Events.app.flow_changed.connect(_on_flow_changed)


func _process(_delta: float) -> void:
	if not _resuming:
		return
	for action: StringName in [&"ui_accept", &"ui_cancel", &"pause", &"interact"]:
		if Input.is_action_pressed(action):
			return
	_resuming = false
	GameFlow.change_to(GameFlow.State.PLAYING)


func is_open() -> bool:
	return screen != null


func open() -> void:
	if is_open() or GameFlow.state != GameFlow.State.PLAYING:
		return
	GameFlow.change_to(GameFlow.State.PAUSED)
	EscapeSystem.current(get_tree()).refresh()
	screen = EscapeBoardScreen.new()
	screen.closed.connect(_on_closed)
	root.add_child(screen)
	EscapeEvents.bus().board_opened.emit()


func _on_closed() -> void:
	screen = null
	_resuming = true


## The flow moved on without this screen, for example to the main menu.
func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if GameFlow.state == GameFlow.State.PAUSED:
		return
	_resuming = false
	if is_open():
		screen.closed.disconnect(_on_closed)
		screen.close()
		screen = null
