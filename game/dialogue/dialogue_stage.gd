class_name DialogueStage
extends UiLayer
## Opens conversations and pauses the game while one runs. A world system.

const GROUP: StringName = &"dialogue_stage"
const LAYER: int = 45

var screen: DialogueScreen = null

## Who the player speaks with, or empty for a conversation that is not with anyone present.
var _npc: StringName = &""
var _dialogue: StringName = &""
## Conversations that wait for the current one, each {"dialogue", "npc"}.
var _waiting: Array[Dictionary] = []
## Waits for the buttons to be let go, so that the last answer does not also hit someone.
var _resuming: bool = false


static func current(tree: SceneTree) -> DialogueStage:
	return tree.get_first_node_in_group(GROUP) as DialogueStage


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	Events.app.flow_changed.connect(_on_flow_changed)


func _process(_delta: float) -> void:
	if _resuming:
		if not _is_any_held():
			_resuming = false
			GameFlow.change_to(GameFlow.State.PLAYING)
	elif not _waiting.is_empty() and GameFlow.state == GameFlow.State.PLAYING:
		var next: Dictionary = _waiting.pop_front()
		_begin(next["dialogue"] as StringName, next["npc"] as StringName)


func is_open() -> bool:
	return screen != null


## Starts a conversation, or lets it wait until the game is being played again.
func open(dialogue_id: StringName, npc_id: StringName = &"") -> void:
	if not Content.registry(DialogueDef.KIND).has(dialogue_id):
		push_error("There is no conversation %s" % dialogue_id)
		return
	if is_open() or GameFlow.state != GameFlow.State.PLAYING:
		_waiting.append({"dialogue": dialogue_id, "npc": npc_id})
	else:
		_begin(dialogue_id, npc_id)


func _begin(dialogue_id: StringName, npc_id: StringName) -> void:
	_dialogue = dialogue_id
	_npc = npc_id
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests != null:
		quests.refresh()
	GameFlow.change_to(GameFlow.State.PAUSED)
	StoryEvents.bus().conversation_started.emit(dialogue_id)
	var runner: DialogueRunner = DialogueRunner.new()
	runner.begin(DialogueDef.find(dialogue_id))
	if runner.is_over:
		_on_closed()
		return
	screen = DialogueScreen.create(runner)
	screen.closed.connect(_on_closed)
	root.add_child(screen)


func _on_closed() -> void:
	screen = null
	_resuming = true
	StoryEvents.bus().conversation_ended.emit(_dialogue)
	if _npc != &"":
		StoryEvents.bus().npc_talked.emit(_npc)


## The flow moved on without this screen, for example to an ending that an answer chose.
func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if GameFlow.state == GameFlow.State.PAUSED:
		return
	_resuming = false
	if is_open():
		screen.closed.disconnect(_on_closed)
		screen.close()
		screen = null


func _is_any_held() -> bool:
	for action: StringName in [&"ui_accept", &"ui_cancel", &"interact", &"pause"]:
		if Input.is_action_pressed(action):
			return true
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
