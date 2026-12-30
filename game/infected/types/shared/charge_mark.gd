class_name ChargeMark
extends Node2D
## The warning before a charge: a strip on the ground along the way it will take, as far as the
## first wall. Dust runs down it while the charger still turns with its prey. Once the direction
## is fixed it goes red, its edges double and its arrows fill: the moment to step aside.

const AIMING: Color = Color(0.78, 0.68, 0.5, 0.5)
const FIXED: Color = Color(0.9, 0.22, 0.15, 0.85)
const FLAT_Z: int = -11
const STEP_M: float = 0.7
## Seconds between two puffs behind a charger that runs.
const PUFF_S: float = 0.09

var _body: Infected = null
var _share: float = 0.0
var _length: float = 0.0
var _clock: float = 0.0
var _until_puff: float = 0.0


## Puts one on a charger. Loading a save sets it up a second time, so an old one goes.
static func put_on(body: Infected) -> void:
	for old: Node in body.find_children("*", "ChargeMark", false, false):
		old.queue_free()
	var mark: ChargeMark = ChargeMark.new()
	mark._body = body
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mark.material = glow
	mark.z_index = FLAT_Z
	body.add_child(mark)


func is_shown() -> bool:
	return _share > 0.0


## In world units.
func length() -> float:
	return _length


func _physics_process(delta: float) -> void:
	var mind: InfectedTypeBehaviour = _body.behaviour as InfectedTypeBehaviour
	var share: float = mind.special_share() if mind != null else 0.0
	_clock += delta
	_until_puff -= delta
	if mind != null and mind.is_special_running() and _until_puff <= 0.0:
		_until_puff = PUFF_S
		_puff()
	if share > 0.0:
		_length = _free_way()
	if share > 0.0 or _share > 0.0:
		_share = share
		queue_redraw()


func _puff() -> void:
	var level: Layers.Level = LevelBody.level_of(_body)
	Events.fx.effect_requested.emit(&"fx.dust", _body.global_position, level, {})


## How far it can run before something stops it.
func _free_way() -> float:
	var reach: float = Units.m(_body.def.param("charge_distance_m"))
	var from: Vector2 = _body.global_position
	var mask: int = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW], LevelBody.level_of(_body)
	)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, from + Vector2.from_angle(_body.global_rotation) * reach, mask
	)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return reach if hit.is_empty() else from.distance_to(hit["position"] as Vector2)


func _draw() -> void:
	if _share <= 0.0:
		return
	var mind: InfectedTypeBehaviour = _body.behaviour as InfectedTypeBehaviour
	var is_fixed: bool = mind.is_aim_fixed()
	var colour: Color = FIXED if is_fixed else AIMING
	var half: float = Units.m(_body.def.radius_m)
	var strip: Rect2 = Rect2(0.0, -half, _length, half * 2.0)
	draw_rect(strip, Color(colour, 0.1 + 0.12 * _share))
	for side: float in [-half, half]:
		draw_line(Vector2(0.0, side), Vector2(_length, side), colour, 1.5)
		if is_fixed:
			draw_line(Vector2(0.0, side * 0.8), Vector2(_length, side * 0.8), colour, 1.5)
	# Arrows that run ahead tell its direction even where the strip leaves the screen.
	var step: float = Units.m(STEP_M)
	var at: float = fposmod(_clock * Units.m(3.0), step)
	while at < _length:
		var tip: Vector2 = Vector2(at, 0.0)
		var back: float = minf(at, half * 0.6)
		if is_fixed and back > 1.0:
			var tail: Vector2 = Vector2(at - back, half * 0.55)
			draw_colored_polygon([tip, tail, Vector2(tail.x, -tail.y)], Color(colour, 0.5))
		for side: float in [-0.7, 0.7]:
			draw_line(tip, Vector2(at - back, half * side), Color(colour, colour.a * 0.7), 2.0)
		at += step
