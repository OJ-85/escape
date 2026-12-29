class_name InfectedHazard
extends Node2D
## A round patch of ground that does something to everybody in it for a while, such as gas or
## acid. Walls and closed doors hold it back. Lives for seconds, so it is not saved.

const DRAW_ORDER: int = 12
const FADE_SECONDS: float = 1.2
const MOST_VICTIMS: int = 48

var seconds_left: float = 0.0
## Its full size.
var radius_m: float = 1.0

var _age: float = 0.0
var _until_touch: float = 0.0
var _voice: int = AudioService.NO_VOICE
var _tuning: TuningTable = Content.tuning(&"infected_types")


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())


func _physics_process(delta: float) -> void:
	_age += delta
	seconds_left -= delta
	modulate.a = clampf(seconds_left / FADE_SECONDS, 0.0, 1.0)
	if seconds_left <= 0.0:
		if _voice != AudioService.NO_VOICE:
			Services.audio.stop(_voice, FADE_SECONDS)
		queue_free()
		return
	_until_touch -= delta
	if _until_touch <= 0.0:
		var pause: float = _tuning.number("hazard.touch_seconds")
		_until_touch += pause
		for box: Hurtbox in victims():
			_touch(box, pause)


## Its reach now. It grows to full size within a moment, which leaves time to step out.
func reach_m() -> float:
	var share: float = clampf(_age / _tuning.number("hazard.grow_seconds"), 0.0, 1.0)
	return radius_m * lerpf(_tuning.number("hazard.start_share"), 1.0, share)


## One hurtbox of everybody in it.
func victims() -> Array[Hurtbox]:
	var level: Layers.Level = LevelBody.level_of(self)
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(reach_m())
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = Layers.bit(Layers.Category.HURTBOX, level)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Dictionary[Node, Hurtbox] = {}
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for overlap: Dictionary in space.intersect_shape(query, MOST_VICTIMS):
		var box: Hurtbox = overlap["collider"] as Hurtbox
		if box != null and not _is_walled_off(box, level):
			found[Components.entity_of(box)] = box
	return found.values()


## What it does to one of them, for the time since the last touch.
func _touch(_box: Hurtbox, _seconds: float) -> void:
	pass


func _add_cloud(colour: Color, count: int, size_m: float, life: float, order: int) -> void:
	var cloud: CPUParticles2D = CPUParticles2D.new()
	cloud.texture = Assets.texture(&"sprite.fx.particle_soft")
	cloud.amount = count
	cloud.lifetime = life
	cloud.lifetime_randomness = 0.4
	# Always the same cloud, so that pictures of it can be compared.
	cloud.use_fixed_seed = true
	cloud.seed = count
	cloud.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = Units.m(radius_m) * 0.8
	cloud.gravity = Vector2.ZERO
	cloud.spread = 180.0
	cloud.initial_velocity_max = Units.m(0.25)
	var size: float = Units.m(size_m) / cloud.texture.get_height()
	cloud.scale_amount_min = size * 0.6
	cloud.scale_amount_max = size * 1.3
	var ramp: Gradient = Gradient.new()
	ramp.offsets = [0.0, 0.3, 1.0]
	ramp.colors = [Color(colour, 0.0), colour, Color(colour, 0.0)]
	cloud.color_ramp = ramp
	cloud.z_index = order
	cloud.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(cloud)


func _is_walled_off(box: Hurtbox, level: Layers.Level) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position, box.global_position, Layers.bit(Layers.Category.SOLID, level)
	)
	var wall: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if wall.is_empty():
		return false
	# A door is a wall itself.
	return Components.entity_of(wall["collider"] as Node) != Components.entity_of(box)
