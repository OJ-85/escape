class_name WeakWall
extends StaticBody2D
## A piece of thin or cracked wall. It holds against hands and tools, and gives in to a heavy
## blow such as the charge of a Brute or a pipe bomb. The hole stays, also in a save.
## On a map: `W weak_wall floor=none`, in a row of wall cells.

const RUBBLE: Color = Color(0.36, 0.33, 0.3)

## In world units.
@export var size: Vector2 = Vector2(32.0, 32.0)

var is_broken: bool = false

var _tuning: TuningTable = Content.tuning(&"infected_types")

@onready var _shape: CollisionShape2D = $Shape
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/Shape
@onready var _occluder: LightOccluder2D = $Occluder
@onready var _health: HealthComponent = $Health


func _ready() -> void:
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = size
	_shape.shape = rectangle
	_hurt_shape.shape = rectangle
	var shadow: OccluderPolygon2D = OccluderPolygon2D.new()
	shadow.cull_mode = OccluderPolygon2D.CULL_COUNTER_CLOCKWISE
	shadow.polygon = [
		-size / 2.0,
		Vector2(size.x, -size.y) / 2.0,
		size / 2.0,
		Vector2(-size.x, size.y) / 2.0,
	]
	_occluder.occluder = shadow
	_health.max_health = _tuning.number("weak_wall.health")
	_health.modifiers.append(_shrug_off)
	_health.died.connect(func(_info: DamageInfo) -> void: _break())
	LevelBody.follow(self, _apply_level)
	_refresh()


func save_state() -> Dictionary:
	return {"broken": is_broken, "health": _health.health}


func load_state(state: Dictionary) -> void:
	is_broken = state["broken"] as bool
	_health.health = state["health"] as float
	_refresh()


func _break() -> void:
	is_broken = true
	var level: Layers.Level = LevelBody.level_of(self)
	(NoiseEmitter.of(self)).emit_noise(&"noise.infected.smash")
	Events.fx.effect_requested.emit(&"fx.debris", global_position, level, {"scale": 1.5})
	_refresh()


## Light blows do nothing at all, however many there are.
func _shrug_off(info: DamageInfo) -> void:
	if info.amount < _tuning.number("weak_wall.weakest_blow"):
		info.amount = 0.0


func _refresh() -> void:
	_shape.set_deferred(&"disabled", is_broken)
	_hurt_shape.set_deferred(&"disabled", is_broken)
	_occluder.visible = not is_broken
	queue_redraw()


func _apply_level(level: Layers.Level) -> void:
	light_mask = Layers.light_bit(level)
	_occluder.occluder_light_mask = Layers.light_bit(level)


## Cracks tell it from the walls beside it, and rubble marks the hole.
func _draw() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(String((get_node("Saveable") as Saveable).save_id))
	var half: Vector2 = size / 2.0
	if is_broken:
		for _stone: int in roundi(size.x * size.y / 70.0):
			var at: Vector2 = Vector2(
				random.randf_range(-half.x, half.x), random.randf_range(-half.y, half.y)
			)
			draw_circle(at, random.randf_range(1.5, 4.0), RUBBLE.darkened(random.randf() * 0.4))
		return
	draw_rect(Rect2(-half, size), RUBBLE.lightened(0.08))
	draw_rect(Rect2(-half, size), RUBBLE.darkened(0.5), false, 2.0)
	for _crack: int in 3:
		var line: PackedVector2Array = [Vector2(random.randf_range(-half.x, half.x) * 0.8, -half.y)]
		for bend: int in 3:
			line.append(
				Vector2(
					clampf(line[-1].x + random.randf_range(-7.0, 7.0), -half.x, half.x),
					lerpf(-half.y, half.y, (bend + 1) / 3.0)
				)
			)
		draw_polyline(line, RUBBLE.darkened(0.75), 1.5)
