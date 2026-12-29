class_name ViralPhantom
extends Node2D
## A figure that is not there. It has no body, no hurtbox and no group that anything looks for,
## so it cannot touch, block or be hit. It fades when the player comes close or waits.

const VISUAL: PackedScene = preload("res://game/art/rig/husk_rig.tscn")
const GROUP: StringName = &"viral_phantoms"

var _age: float = 0.0
var _shown: float = 0.0
var _is_leaving: bool = false
var _level: Layers.Level = Layers.Level.STREET
var _tuning: TuningTable = ViralLoad.tuning()


static func create(on_level: Layers.Level) -> ViralPhantom:
	var phantom: ViralPhantom = ViralPhantom.new()
	phantom._level = on_level
	return phantom


func _ready() -> void:
	add_to_group(GROUP)
	z_index = Layers.z_for(_level)
	z_as_relative = false
	modulate.a = 0.0
	var visual: Node2D = VISUAL.instantiate() as Node2D
	add_child(visual)
	for part: Node in visual.find_children("*", "CanvasItem", true, false):
		(part as CanvasItem).light_mask = Layers.light_bit(_level)


func _physics_process(delta: float) -> void:
	_age += delta
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null or _age >= _tuning.number("visions.phantom_seconds"):
		_is_leaving = true
	else:
		var away: float = Units.to_metres(global_position.distance_to(player.global_position))
		if away < _tuning.number("visions.phantom_vanish_m"):
			_is_leaving = true
		if LevelBody.level_of(player) != _level:
			_is_leaving = true
		_drift(player, delta)
	var target: float = 0.0
	if not _is_leaving and _is_in_sight():
		target = _tuning.number("visions.phantom_opacity")
	_shown = move_toward(_shown, target, delta / _tuning.number("visions.phantom_fade_seconds"))
	modulate.a = _shown
	if _is_leaving and _shown <= 0.0:
		queue_free()


## Turns towards the player and comes a little closer, until something is in the way.
func _drift(player: Node2D, delta: float) -> void:
	var direction: Vector2 = global_position.direction_to(player.global_position)
	global_rotation = direction.angle()
	var step: Vector2 = direction * Units.m(_tuning.number("visions.phantom_walk_mps")) * delta
	if ViralVisions.is_open_ground(self, global_position + step, _level):
		global_position += step


## Hidden outside the player's sight like every creature, or it would give itself away.
func _is_in_sight() -> bool:
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if senses == null:
		return true
	return senses.field.sees(senses, global_position, _level, 1.0)
