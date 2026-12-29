class_name StealthCrouch
extends Node
## Crouching: slower, quieter and harder to see. Attached through the `player` slot, so only
## somebody who has this can hide from others by more than darkness.

signal changed(is_sneaking: bool)

const KEY: StringName = &"stealth_crouch"
const VISIBILITY: StringName = &"stealth.crouch"

var is_sneaking: bool = false

var _player: PlayerController = null
var _tuning: TuningTable = Content.tuning(&"stealth")


static func of(node: Node) -> StealthCrouch:
	return Components.find(node, KEY) as StealthCrouch


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _ready() -> void:
	_player = Components.entity_of(self) as PlayerController
	if _player != null:
		_player.speed_modifiers.append(_speed_factor)


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var wanted: bool = (
		Input.is_action_pressed(&"crouch")
		and _player.has_control()
		and _player.motor.gait != PlayerMotor.Gait.DODGE
	)
	if wanted != is_sneaking:
		_set_sneaking(wanted)
	# The senses are those of the current world, which changes when the player travels.
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if senses != null:
		senses.set_visibility_modifier(
			VISIBILITY, _tuning.number("crouch.visibility") if is_sneaking else 1.0
		)


func _set_sneaking(value: bool) -> void:
	is_sneaking = value
	# A factor and not a value, because perks scale the same number.
	var quiet: float = _tuning.number("crouch.noise")
	NoiseEmitter.of(_player).radius_scale *= quiet if value else 1.0 / quiet
	changed.emit(value)


func _speed_factor() -> float:
	return _tuning.number("crouch.speed") if is_sneaking else 1.0
