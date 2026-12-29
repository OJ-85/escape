class_name Flotsam
extends CharacterBody2D
## Something heavy that drifts with the water: a trunk, a crate, half a jetty. It stops a boat
## that runs into it, costs it hull like a bank does, and is shoved aside, so it never closes
## a way for good.

const SHADE: Color = Color(0.72, 0.76, 0.78)

## Movement of the water, in world units per second.
var current: Vector2 = Vector2.ZERO

var _shove: Vector2 = Vector2.ZERO
var _spin: float = 0.0


## `sprite` is an asset ID and `radius_m` how much room it takes. `spin` is in radians a second.
static func create(sprite: StringName, radius_m: float, spin: float) -> Flotsam:
	var thing: Flotsam = Flotsam.new()
	thing.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	thing.add_to_group(Groups.ENTITY)
	thing._spin = spin
	var body: LevelBody = LevelBody.new()
	body.category = Layers.Category.LOW
	body.collides_with = [Layers.Category.SOLID, Layers.Category.LOW]
	thing.add_child(body)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(radius_m)
	shape.shape = circle
	thing.add_child(shape)
	var picture: Sprite2D = Assets.sprite(sprite)
	picture.modulate = SHADE
	thing.add_child(picture)
	return thing


## A boat ran into it at this velocity. It goes on ahead and out to the side that it is on, or the
## boat would push it down the river.
func shove(velocity_of_boat: Vector2, from: Vector2) -> void:
	var side: Vector2 = velocity_of_boat.orthogonal()
	if side.dot(global_position - from) < 0.0:
		side = -side
	_shove = velocity_of_boat * 0.8 + side * 0.8


func _physics_process(delta: float) -> void:
	_shove *= exp(-0.8 * delta)
	rotation += _spin * delta
	velocity = current + _shove
	move_and_slide()
