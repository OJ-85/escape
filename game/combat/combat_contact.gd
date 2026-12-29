class_name CombatContact
extends Node
## Gives the infected a body that the player cannot walk through. Part of the player. Those in
## touch are pushed apart, and each one in the way costs speed, so nobody strolls through a horde.
## This is a push and not a wall: a way back always stays open, and a dodge slips through.

const MOST: int = 16

## Those that touch the player now.
var touching: Array[Infected] = []

var _player: PlayerController = null
var _slowdown: float = 1.0
var _shape: CircleShape2D = CircleShape2D.new()
var _radius: float = 0.0


func _ready() -> void:
	_player = Components.entity_of(self) as PlayerController
	if _player == null:
		set_physics_process(false)
		return
	_radius = ((_player.get_node("Shape") as CollisionShape2D).shape as CircleShape2D).radius
	_shape.radius = Units.m(_number("feel_m"))
	CombatBody.add_speed_modifier(_player, func() -> float: return _slowdown)


func _physics_process(delta: float) -> void:
	touching.clear()
	_slowdown = 1.0
	var is_free: bool = _player.has_control() and _player.motor.gait != PlayerMotor.Gait.DODGE
	if is_free:
		for infected: Infected in _near():
			_meet(infected, delta)
		_slowdown = maxf(_slowdown, _number("slowest"))
	# On top of whoever it wrestles with, or nobody sees what the player does.
	var visual: CanvasItem = _player.get_node("Visual") as CanvasItem
	visual.z_index = 0 if touching.is_empty() else 1


func _meet(infected: Infected, delta: float) -> void:
	var away: Vector2 = infected.global_position - _player.global_position
	var room: float = _radius + Units.m(infected.def.radius_m)
	var overlap: float = room - away.length()
	if overlap <= -Units.m(_number("reach_m")):
		return
	touching.append(infected)
	var side: Vector2 = away.normalized() if away != Vector2.ZERO else Vector2.RIGHT
	var wish: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if wish.dot(side) > _number("ahead") * wish.length() and wish != Vector2.ZERO:
		_slowdown *= _number("slowdown")
	if overlap <= 0.0:
		return
	var step: float = minf(overlap, Units.m(_number("push_mps")) * delta)
	# Whoever sleeps is not pushed around, and would otherwise lock the player in a corridor.
	if infected.state == Infected.State.DORMANT:
		return
	var weight: float = CombatDamage.tuning().number("bodies.%s.weight" % infected.def.body)
	var given: float = 1.0 / (1.0 + weight)
	infected.move_and_collide(side * step * given)
	_player.move_and_collide(-side * step * (1.0 - given))


func _near() -> Array[Infected]:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _shape
	query.transform = Transform2D(0.0, _player.global_position)
	query.collision_mask = Layers.bit(Layers.Category.NPC, LevelBody.level_of(_player))
	var result: Array[Infected] = []
	for hit: Dictionary in _player.get_world_2d().direct_space_state.intersect_shape(query, MOST):
		var infected: Infected = hit["collider"] as Infected
		if infected == null or infected.def == null or infected.state == Infected.State.DEAD:
			continue
		# One that nothing can reach, such as a lurker on its ceiling, is not in the way.
		var is_solid: bool = infected.behaviour == null or infected.behaviour.is_in_the_way()
		if is_solid and (infected.get_node("Hurtbox") as Hurtbox).enabled:
			result.append(infected)
	return result


func _number(key: String) -> float:
	return CombatDamage.tuning().number("contact." + key)
