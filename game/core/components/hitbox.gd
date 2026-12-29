class_name Hitbox
extends Area2D
## The dangerous part of an attack. Hits each entity on its level once per activation.

signal landed(hurtbox: Hurtbox, info: DamageInfo)

@export var team: StringName = &""
## When false, entities of the same team are not hit.
@export var friendly_fire: bool = false

var _info: DamageInfo = null
var _already_hit: Array[Node] = []


func _ready() -> void:
	monitorable = false
	monitoring = false
	collision_layer = 0
	set_physics_process(false)
	LevelBody.follow(self, _apply_level)


## Starts a swing. The physics server needs one step to find overlaps, so keep an attack
## active for at least three physics frames.
func activate(info: DamageInfo) -> void:
	_info = info
	_already_hit.clear()
	set_deferred(&"monitoring", true)
	set_physics_process(true)


func deactivate() -> void:
	_info = null
	set_deferred(&"monitoring", false)
	set_physics_process(false)


func is_active() -> bool:
	return _info != null


func _physics_process(_delta: float) -> void:
	if not monitoring:
		return
	for area: Area2D in get_overlapping_areas():
		# A landed hit may end the attack.
		if _info == null:
			return
		if area is Hurtbox:
			_try_hit(area as Hurtbox)


func _try_hit(hurtbox: Hurtbox) -> void:
	var target: Node = Components.entity_of(hurtbox)
	if target == Components.entity_of(self) or target in _already_hit:
		return
	if not friendly_fire and team != &"" and team == hurtbox.team:
		return
	var info: DamageInfo = _info.copy()
	info.team = team
	info.level = LevelBody.level_of(self)
	info.position = hurtbox.global_position
	if info.direction == Vector2.ZERO:
		info.direction = global_position.direction_to(hurtbox.global_position)
	if hurtbox.receive(info):
		_already_hit.append(target)
		landed.emit(hurtbox, info)


func _apply_level(level: Layers.Level) -> void:
	collision_mask = Layers.bit(Layers.Category.HURTBOX, level)
