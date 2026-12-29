class_name MeleePlayerInput
extends Node
## Turns the player's input actions into orders for the MeleeAttacker.

const KEY: StringName = &"melee_player_input"

## Turned off while a gun or throwable uses the same buttons, or a menu is open.
@export var enabled: bool = true:
	set = _set_enabled

## The light attack button does something else now, such as using the item in the hand.
var light_attack_taken: bool = false

@onready var _melee: MeleeAttacker = MeleeAttacker.of(self)
@onready var _player: Node = Components.entity_of(self)


static func of(node: Node) -> MeleePlayerInput:
	return Components.find(node, KEY) as MeleePlayerInput


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _ready() -> void:
	_melee.moveset = MeleeMoveset.tuned(_starting_moveset())
	if _player.has_signal(&"dodged"):
		_player.connect(&"dodged", func(_direction: Vector2) -> void: _melee.cancel())


# Polled instead of handled as events, because the test bot presses actions directly.
func _physics_process(_delta: float) -> void:
	if not enabled:
		return
	if _player.has_method(&"has_control") and not (_player.call(&"has_control") as bool):
		_let_go()
		return
	_melee.aim_limb = CombatDamage.LEGS if Input.is_action_pressed(&"crouch") else &""
	_melee.set_blocking(Input.is_action_pressed(&"block"))
	if Input.is_action_just_pressed(&"attack_light") and not light_attack_taken:
		_melee.attack_light()
	if Input.is_action_just_pressed(&"shove"):
		_melee.shove()
	if Input.is_action_just_pressed(&"attack_heavy"):
		_melee.begin_heavy()
	if not Input.is_action_pressed(&"attack_heavy"):
		_melee.release_heavy()


func _starting_moveset() -> StringName:
	return StringName(CombatDamage.tuning().table("player")["moveset"] as String)


func _set_enabled(value: bool) -> void:
	enabled = value
	if not enabled and _melee != null:
		_let_go()


func _let_go() -> void:
	_melee.set_blocking(false)
	_melee.release_heavy()
