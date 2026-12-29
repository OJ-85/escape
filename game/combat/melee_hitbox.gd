class_name MeleeHitbox
extends WalledHitbox
## A swing: a sector in front of the attacker. The nearest body takes it whole, and every further
## one takes less, up to as many as the weapon gets through.

const ARC_POINTS: int = 8

var bodies: int = 99
## What is left of the blow for each further body, as a share of the one before.
var carry: float = 1.0

var _shape: CollisionShape2D = CollisionShape2D.new()


func _init() -> void:
	_shape.shape = ConvexPolygonShape2D.new()
	add_child(_shape)


## `arc_degrees` can be at most 180, because the shape must stay convex.
func set_swing(reach: float, arc_degrees: float) -> void:
	(_shape.shape as ConvexPolygonShape2D).points = sector(reach, arc_degrees)


func hits() -> int:
	return _already_hit.size()


func _physics_process(_delta: float) -> void:
	if not monitoring:
		return
	var areas: Array[Area2D] = get_overlapping_areas()
	areas.sort_custom(_is_nearer)
	for area: Area2D in areas:
		# A landed hit may end the attack.
		if _info == null:
			return
		if area is Hurtbox:
			_try_hit(area as Hurtbox)


func _try_hit(hurtbox: Hurtbox) -> void:
	if hits() >= bodies:
		return
	var whole: DamageInfo = _info
	var share: float = pow(carry, hits())
	_info = whole.copy()
	_info.amount *= share
	_info.stagger *= share
	_info.knockback *= share
	super(hurtbox)
	if _info != null:
		_info = whole


func _is_nearer(one: Area2D, other: Area2D) -> bool:
	return (
		global_position.distance_squared_to(one.global_position)
		< global_position.distance_squared_to(other.global_position)
	)


static func sector(reach: float, arc_degrees: float) -> PackedVector2Array:
	var half: float = deg_to_rad(clampf(arc_degrees, 1.0, 180.0)) / 2.0
	var points: PackedVector2Array = [Vector2.ZERO]
	for index: int in ARC_POINTS + 1:
		var angle: float = lerpf(-half, half, float(index) / ARC_POINTS)
		points.append(Vector2.from_angle(angle) * reach)
	return points
