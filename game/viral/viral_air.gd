class_name ViralAir
extends Node2D
## A place where the air carries Pallor, such as a den. Breathing it without a respirator raises
## the Viral Load. For the gas of a burst infected use GasCloud.
##
## Put it below an entity to give it that height level.

const GROUP: StringName = &"viral_air"
const HAZE: Color = Color(0.86, 0.84, 0.74)

static var _soft: GradientTexture2D = null

## The whole width and height in metres. A rectangle unless it is round.
@export var size_m: Vector2 = Vector2(6.0, 6.0)
@export var is_round: bool = false
@export var points_per_second: float = 0.5
@export var level: Layers.Level = Layers.Level.STREET


## Points per second at a place. Areas that overlap do not add up.
static func strength_at(tree: SceneTree, point: Vector2, on_level: Layers.Level) -> float:
	var strongest: float = 0.0
	for node: Node in tree.get_nodes_in_group(GROUP):
		var air: ViralAir = node as ViralAir
		if air.covers(point, on_level):
			strongest = maxf(strongest, air.points_per_second)
	return strongest


func _ready() -> void:
	add_to_group(GROUP)
	z_index = 20
	LevelBody.follow(self, _apply_level)
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.gradient = Gradient.new()
		_soft.gradient.set_color(0, Color.WHITE)
		_soft.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))


func covers(point: Vector2, on_level: Layers.Level) -> bool:
	if on_level != level:
		return false
	var share: Vector2 = to_local(point) / (Units.m(1.0) * size_m / 2.0)
	return share.length() <= 1.0 if is_round else maxf(absf(share.x), absf(share.y)) <= 1.0


func _draw() -> void:
	var size: Vector2 = size_m * Units.m(1.0)
	var haze: Color = Color(HAZE, ViralLoad.tuning().number("air.haze"))
	if not is_round:
		draw_rect(Rect2(-size / 2.0, size), Color(haze, haze.a * 0.35))
	# A few soft blobs off the middle look less like a lamp than one big one.
	for index: int in 5:
		var offset: Vector2 = Vector2.from_angle(index * 2.4) * size * 0.05 * index
		var blob: Vector2 = size * (1.0 - 0.12 * index)
		draw_texture_rect(_soft, Rect2(offset - blob / 2.0, blob), false, Color(haze, haze.a / 2.0))


func _apply_level(new_level: Layers.Level) -> void:
	if LevelBody.of(self) != null:
		level = new_level
	light_mask = Layers.light_bit(level)
