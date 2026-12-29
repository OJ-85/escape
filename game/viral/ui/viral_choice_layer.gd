class_name ViralChoiceLayer
extends UiLayer
## Lets the player pick a mutation after a threshold was crossed, at a calm moment. Holding it
## back asks again on the next day.

const LAYER: int = 44

var screen: ViralChoiceScreen = null

var _calm_for: float = 0.0
var _held_back: bool = false
## Waits for the buttons to be let go, so that the choice does not also hit someone.
var _resuming: bool = false
var _tuning: TuningTable = ViralLoad.tuning()


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	Events.world.day_started.connect(func(_day: int) -> void: _held_back = false)
	Events.combat.entity_damaged.connect(_on_entity_damaged)


func _process(delta: float) -> void:
	if _resuming:
		if not _is_any_held():
			_resuming = false
			if GameFlow.state == GameFlow.State.PAUSED:
				GameFlow.change_to(GameFlow.State.PLAYING)
		return
	if screen != null or GameFlow.state != GameFlow.State.PLAYING:
		return
	var viral: ViralLoad = _viral()
	if viral == null or _held_back or viral.pending_choice() == &"" or not _is_calm():
		_calm_for = 0.0
		return
	_calm_for += delta
	if _calm_for >= _tuning.number("choice.calm_seconds"):
		open()


func open() -> void:
	var viral: ViralLoad = _viral()
	if screen != null or viral == null or viral.pending_choice() == &"":
		return
	_calm_for = 0.0
	GameFlow.change_to(GameFlow.State.PAUSED)
	screen = ViralChoiceScreen.create(viral)
	screen.closed.connect(_on_closed)
	root.add_child(screen)


func _on_closed() -> void:
	_held_back = not screen.has_chosen
	screen = null
	_resuming = true


## Nobody hunts the player nearby, and nothing has just hurt them.
func _is_calm() -> bool:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if HealthComponent.of(player).is_dead():
		return false
	var reach: float = Units.m(_tuning.number("choice.hunter_m"))
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.global_position.distance_to(player.global_position) > reach:
			continue
		if infected.state in [Infected.State.CHASE, Infected.State.ATTACK, Infected.State.STAGGER]:
			return false
	return true


func _viral() -> ViralLoad:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	return ViralLoad.of(player) if player != null else null


func _is_any_held() -> bool:
	for action: StringName in [&"ui_accept", &"ui_cancel", &"interact", &"pause"]:
		if Input.is_action_pressed(action):
			return true
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _on_entity_damaged(entity: Node, _info: DamageInfo) -> void:
	if entity.is_in_group(Groups.PLAYER):
		_calm_for = 0.0
