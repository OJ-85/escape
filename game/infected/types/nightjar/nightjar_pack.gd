class_name NightjarPack
extends RefCounted
## What a pack of Nightjars shares: its prey, who may strike, and what it is afraid of.

var members: Array[Infected] = []
## Where the light was that drove it off.
var danger: Vector2 = Vector2.ZERO

var _prey: Node2D = null
var _spotted_at: float = -INF
var _afraid_until: float = -INF
var _def: EnemyDef = null


## The nearest pack with room, or a new one.
static func join(body: Infected) -> NightjarPack:
	var best: NightjarPack = null
	var best_distance: float = Units.m(body.def.param("join_m"))
	for node: Node in body.get_tree().get_nodes_in_group(Groups.INFECTED):
		var other: Infected = node as Infected
		if other == null or other == body or not other.behaviour is NightjarBehaviour:
			continue
		var pack: NightjarPack = (other.behaviour as NightjarBehaviour).pack
		var distance: float = other.global_position.distance_to(body.global_position)
		if pack == null or distance >= best_distance:
			continue
		if pack.size() < roundi(body.def.param("pack_max")):
			best = pack
			best_distance = distance
	if best == null:
		best = NightjarPack.new()
		best._def = body.def
	best.members.append(body)
	return best


## Game time in seconds, which also stops while the game is paused.
static func now() -> float:
	return float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second


func size() -> int:
	for index: int in range(members.size() - 1, -1, -1):
		if not is_instance_valid(members[index]) or members[index].state == Infected.State.DEAD:
			members.remove_at(index)
	return members.size()


## The prey, or null when the pack hunts nobody.
func prey() -> Node2D:
	if not is_instance_valid(_prey) or not _prey.is_inside_tree():
		_prey = null
	elif HealthComponent.of(_prey) != null and HealthComponent.of(_prey).is_dead():
		_prey = null
	elif now() - _spotted_at > _def.memory_seconds:
		_prey = null
	return _prey


func is_afraid() -> bool:
	return now() < _afraid_until


## One of them knows where somebody is, so all of them do. Returns whether that is news.
func spot(target: Node2D) -> bool:
	var is_news: bool = prey() == null
	_prey = target
	_spotted_at = now()
	return is_news


## Ultraviolet light ends a hunt for a while.
func break_off(at: Vector2) -> void:
	danger = at
	_afraid_until = now() + _def.param("afraid_seconds")


## At most a few strike at the same time, so that there is a way out.
func may_strike(body: Infected) -> bool:
	var striking: int = 0
	for member: Infected in members:
		if is_instance_valid(member) and member != body:
			striking += int(member.state == Infected.State.ATTACK)
	return striking < roundi(_def.param("strikers"))


## Where this member waits for its turn: the first in front, the others around the prey.
func station(body: Infected, around: Vector2) -> Vector2:
	var middle: Vector2 = Vector2.ZERO
	var count: int = maxi(size(), 1)
	for member: Infected in members:
		middle += member.global_position / count
	var angle: float = around.angle_to_point(middle)
	angle += TAU * members.find(body) / count
	return around + Vector2.from_angle(angle) * Units.m(_def.param("circle_m"))
