class_name AccessLongPress
extends Node
## Lets one press stand for holding the interact button until a long action is done, such as
## boarding up a window. Another press stops it, and so does walking out of reach. A `player`.

const SETTING: StringName = &"setting.controls.toggle_interact"
const ACTION: StringName = &"interact"

var _interactor: Interactor = null
## What the button is held for, or null.
var _target: Interactable = null


func _ready() -> void:
	_interactor = Interactor.of(Components.entity_of(self))


func _exit_tree() -> void:
	let_go()


## Letting go of the key ends the action for the engine, so it is pressed again at once.
func _input(event: InputEvent) -> void:
	if is_holding() and event.is_action_released(ACTION):
		Input.action_press(ACTION)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(ACTION):
		return
	if is_holding():
		let_go()
	elif Settings.is_on(SETTING) and _is_long(_interactor.target):
		_target = _interactor.target


func _physics_process(_delta: float) -> void:
	if not is_holding():
		return
	if not is_instance_valid(_target) or _interactor.target != _target:
		let_go()
	elif _interactor.hold_progress >= 1.0:
		let_go()


func is_holding() -> bool:
	return _target != null


func let_go() -> void:
	if is_holding():
		_target = null
		Input.action_release(ACTION)


static func _is_long(target: Interactable) -> bool:
	return is_instance_valid(target) and target.hold_seconds > 0.0
