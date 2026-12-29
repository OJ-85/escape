class_name MeleeHitbox
extends Hitbox
## A swing: a sector in front of the attacker that does not reach through walls.

const ARC_POINTS: int = 8

var _shape: CollisionShape2D = CollisionShape2D.new()


func _init() -> void:
	_shape.shape = ConvexPolygonShape2D.new()
	add_child(_shape)


## `arc_degrees` can be at most 180, because the shape must stay convex.
func set_swing(reach: float, arc_degrees: float) -> void:
	(_shape.shape as ConvexPolygonShape2D).points = sector(reach, arc_degrees)


static func sector(reach: float, arc_degrees: float) -> PackedVector2Array:
	var half: float = deg_to_rad(clampf(arc_degrees, 1.0, 180.0)) / 2.0
	var points: PackedVector2Array = [Vector2.ZERO]
	for index: int in ARC_POINTS + 1:
		var angle: float = lerpf(-half, half, float(index) / ARC_POINTS)
		points.append(Vector2.from_angle(angle) * reach)
	return points


func _try_hit(hurtbox: Hurtbox) -> void:
	if _is_walled_off(hurtbox.global_position):
		return
	super(hurtbox)


func _is_walled_off(target: Vector2) -> bool:
	var walls: int = Layers.bit(Layers.Category.SOLID, LevelBody.level_of(self))
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position, target, walls
	)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()
