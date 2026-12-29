class_name DeepChoirRing
extends Node2D
## The crescendo of the Deep Choir: a ring of sound that runs outward along the floor. It strikes
## everybody once as it passes, unless stone stands between them and the singer.

const WIDTH: float = 6.0
const POINTS: int = 72
const COLOUR: Color = Color(0.84, 0.81, 0.73)

var radius: float = 0.0

var _singer: DeepChoirBehaviour = null
var _speed: float = 0.0
var _reach: float = 0.0
var _struck: Array[Node2D] = []


func setup(singer: DeepChoirBehaviour) -> void:
	_singer = singer
	_speed = Units.m(singer.body.def.param("ring_speed_mps"))
	_reach = Units.m(singer.body.def.param("ring_reach_m"))
	z_index = Layers.z_for(LevelBody.level_of(singer.body)) - 1
	# The player has to see it come, also in the dark.
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_singer.body) or _singer.body.state == Infected.State.DEAD:
		queue_free()
		return
	radius += _speed * delta
	var level: Layers.Level = LevelBody.level_of(_singer.body)
	for target: Node2D in _singer.body.system.targets():
		if _struck.has(target) or LevelBody.level_of(target) != level:
			continue
		if global_position.distance_to(target.global_position) > radius:
			continue
		# Passed is passed: whoever was behind stone may step out again.
		_struck.append(target)
		if _is_open_to(target.global_position):
			_singer.struck_by_ring(target)
	if radius >= _reach:
		queue_free()
	queue_redraw()


func _is_open_to(point: Vector2) -> bool:
	var level: Layers.Level = LevelBody.level_of(_singer.body)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position, point, Layers.bit(Layers.Category.SOLID, level)
	)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _draw() -> void:
	var fade: float = 1.0 - radius / _reach
	for echo: int in 3:
		var at: float = radius - echo * WIDTH * 2.6
		if at > 0.0:
			var colour: Color = Color(COLOUR, (0.2 + 0.45 * fade) / (echo + 1.0))
			draw_arc(Vector2.ZERO, at, 0.0, TAU, POINTS, colour, WIDTH / (echo + 1.0), true)
