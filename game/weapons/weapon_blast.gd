class_name WeaponBlast
extends RefCounted
## Damage to everybody around a place on one level, friend or foe. Walls protect.

const MOST_TARGETS: int = 64


## `damage` holds "type", "amount" and maybe "stagger" and "knockback_m". `edge` is the share that
## is left at the edge. The thrower is kept in `meta.thrower` and not as the source, because
## whoever is hit cannot tell where it came from.
static func hurt(
	near: Node2D,
	at: Vector2,
	level: Layers.Level,
	radius_m: float,
	damage: Dictionary,
	edge: float,
	thrower: Node
) -> void:
	# Instant fire blasts carry their own radius. Continuous fire ticks only carry an amount.
	if damage.has("radius_m") and damage["type"] == DamageInfo.FIRE:
		HazardPatch.flash(near, at, level, radius_m)
	for box: Hurtbox in _boxes(near, at, level, Units.m(radius_m)):
		var target: Node = Components.entity_of(box)
		var type: StringName = StringName(damage["type"] as String)
		# Ultraviolet light harms nobody but the infected.
		if type == DamageInfo.UV and not target.is_in_group(Groups.INFECTED):
			continue
		var distance: float = at.distance_to(box.global_position) / Units.m(radius_m)
		var share: float = lerpf(1.0, edge, clampf(distance, 0.0, 1.0))
		var info: DamageInfo = DamageInfo.create((damage["amount"] as float) * share, type)
		info.level = level
		info.position = box.global_position
		info.direction = at.direction_to(box.global_position)
		info.stagger = (damage.get("stagger", 0.0) as float) * share
		info.knockback = (damage.get("knockback_m", 0.0) as float) * share
		if is_instance_valid(thrower):
			info.meta[&"thrower"] = thrower
		box.receive(info)


## One hurtbox of each entity that is in reach and not behind a wall.
static func _boxes(near: Node2D, at: Vector2, level: Layers.Level, radius: float) -> Array[Hurtbox]:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, at)
	query.collision_mask = Layers.bit(Layers.Category.HURTBOX, level)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Dictionary[Node, Hurtbox] = {}
	var space: PhysicsDirectSpaceState2D = near.get_world_2d().direct_space_state
	for overlap: Dictionary in space.intersect_shape(query, MOST_TARGETS):
		var box: Hurtbox = overlap["collider"] as Hurtbox
		if box == null or found.has(Components.entity_of(box)):
			continue
		var wall: Dictionary = WeaponFlight.wall_between(near, at, box.global_position, level)
		var target: Node = Components.entity_of(box)
		# A door is a wall itself.
		if wall.is_empty() or Components.entity_of(wall["collider"] as Node) == target:
			found[target] = box
	return found.values()
