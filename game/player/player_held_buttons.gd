class_name PlayerHeldButtons
extends Node
## Lets one press of a button stand for holding it, for players who ask for that. The button
## counts as held until it is pressed again, so nothing else has to know. A `player`.

const SETTINGS: Dictionary[StringName, StringName] = {
	&"sprint": &"setting.controls.toggle_sprint",
	&"crouch": &"setting.controls.toggle_crouch",
	&"block": &"setting.controls.toggle_block",
	&"attack_heavy": &"setting.controls.toggle_heavy",
}

const HEAVY_WAIT: float = 0.4

var _held: Dictionary[StringName, bool] = {}
var _melee: MeleeAttacker = null
## How long a heavy attack is held without one being drawn back.
var _idle_for: float = 0.0


func _ready() -> void:
	_melee = MeleeAttacker.of(self)
	Events.player.died.connect(func(_info: DamageInfo) -> void: let_go_all())
	Events.app.setting_changed.connect(func(_id: StringName, _value: Variant) -> void: let_go_all())


func _exit_tree() -> void:
	let_go_all()


## Letting go of the key ends the action for the engine, so it is pressed again at once.
func _input(event: InputEvent) -> void:
	for action: StringName in _held:
		if event.is_action_released(action):
			Input.action_press(action)


func _unhandled_input(event: InputEvent) -> void:
	for action: StringName in SETTINGS:
		if event.is_action_pressed(action) and Settings.is_on(SETTINGS[action]):
			if _held.has(action):
				_let_go(action)
			else:
				_held[action] = true
				Input.action_press(action)


## A sprint ends with the run, or the next step would be one too.
func _physics_process(delta: float) -> void:
	_drop_heavy(delta)
	if not _held.has(&"sprint"):
		return
	var move: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if move.is_zero_approx():
		_let_go(&"sprint")


## A heavy blow that fell by itself, was knocked away or never came leaves nothing to hold.
## Otherwise the next press would only let go.
func _drop_heavy(delta: float) -> void:
	if not _held.has(&"attack_heavy") or _melee == null:
		_idle_for = 0.0
		return
	_idle_for = 0.0 if _melee.state == MeleeAttacker.State.CHARGE else _idle_for + delta
	if _idle_for > HEAVY_WAIT:
		_let_go(&"attack_heavy")


func is_held(action: StringName) -> bool:
	return _held.has(action)


func let_go_all() -> void:
	for action: StringName in _held.keys():
		_let_go(action)


func _let_go(action: StringName) -> void:
	_held.erase(action)
	Input.action_release(action)
