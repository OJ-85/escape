class_name QuestJournalLayer
extends UiLayer
## Opens the journal on the `journal` action and pauses the game meanwhile. A world system.
## A gamepad has no button for it and uses the page in the pause menu.

const LAYER: int = 46

var screen: QuestJournalScreen = null

## Waits for the buttons to be let go, so that closing does nothing in the game.
var _resuming: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	Events.app.flow_changed.connect(_on_flow_changed)


func _process(_delta: float) -> void:
	if _resuming:
		for action: StringName in [&"ui_accept", &"ui_cancel", &"pause", &"journal"]:
			if Input.is_action_pressed(action):
				return
		_resuming = false
		GameFlow.change_to(GameFlow.State.PLAYING)
	elif Input.is_action_just_pressed(&"journal"):
		open()


func is_open() -> bool:
	return screen != null


func open() -> void:
	if is_open() or GameFlow.state != GameFlow.State.PLAYING:
		return
	GameFlow.change_to(GameFlow.State.PAUSED)
	screen = QuestJournalScreen.new()
	screen.closed.connect(_on_closed)
	root.add_child(screen)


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
