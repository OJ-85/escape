class_name TradeStage
extends UiLayer
## Opens the trading screen and pauses the game while it is there. A world system.

const GROUP: StringName = &"trade_stage"
const LAYER: int = 44

var screen: TradeScreen = null

## Waits for the conversation that led here to end.
var _waiting: StringName = &""
## Waits for the buttons to be let go, so that the last press does not also hit someone.
var _resuming: bool = false


static func current(tree: SceneTree) -> TradeStage:
	return tree.get_first_node_in_group(GROUP) as TradeStage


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
	elif _waiting != &"" and GameFlow.state == GameFlow.State.PLAYING:
		var trader_id: StringName = _waiting
		_waiting = &""
		_begin(trader_id)


func is_open() -> bool:
	return screen != null


## Trades with somebody as soon as the game is being played. They may refuse, and say why.
func open(trader_id: StringName) -> void:
	if not Content.registry(TraderDef.KIND).has(trader_id):
		push_error("There is no trader %s" % trader_id)
	elif GameFlow.state == GameFlow.State.PLAYING:
		_begin(trader_id)
	else:
		_waiting = trader_id


func _begin(trader_id: StringName) -> void:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	var desk: TradeDesk = TradeDesk.current(get_tree())
	if player == null or desk == null or is_open():
		return
	var refusal: StringName = desk.refusal(trader_id, player)
	if refusal != &"":
		Events.ui.toast_requested.emit(refusal, {})
		return
	GameFlow.change_to(GameFlow.State.PAUSED)
	screen = TradeScreen.create(
		desk.begin(trader_id, player), ceili(desk.hours_to_delivery(trader_id))
	)
	screen.closed.connect(_on_closed)
	root.add_child(screen)


func _on_closed() -> void:
	screen = null
	_resuming = true


## The flow moved on without this screen, for example because a save was loaded.
func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if GameFlow.state == GameFlow.State.PAUSED:
		return
	_resuming = false
	if GameFlow.state != GameFlow.State.PLAYING:
		_waiting = &""
	if is_open():
		screen.closed.disconnect(_on_closed)
		screen.close()
		screen = null


func _is_any_held() -> bool:
	for action: StringName in [&"ui_accept", &"ui_cancel", &"interact", &"pause"]:
		if Input.is_action_pressed(action):
			return true
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
