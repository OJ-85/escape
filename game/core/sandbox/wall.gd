class_name SandboxWall
extends StaticBody2D
## A plain wall for sandboxes. Real walls come from map blueprints.

@export var size: Vector2 = Vector2(32.0, 32.0)

@onready var _shape: CollisionShape2D = $Shape
@onready var _visual: Polygon2D = $Visual
@onready var _occluder: LightOccluder2D = $Occluder


func _ready() -> void:
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = size
	_shape.shape = rectangle
	var half: Vector2 = size / 2.0
	var corners: PackedVector2Array = [
		-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)
	]
	_visual.polygon = corners
	var occluder: OccluderPolygon2D = OccluderPolygon2D.new()
	occluder.polygon = corners
	_occluder.occluder = occluder
	LevelBody.follow(self, _apply_level)


func _apply_level(level: Layers.Level) -> void:
	_occluder.occluder_light_mask = Layers.light_bit(level)
