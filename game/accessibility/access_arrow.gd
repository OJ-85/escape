class_name AccessArrow
extends Control
## An arrow that points along a direction of the world.

var direction: Vector2 = Vector2.RIGHT:
	set(value):
		if not direction.is_equal_approx(value):
			direction = value
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var middle: Vector2 = size / 2.0
	var reach: float = minf(size.x, size.y) * 0.46
	var side: Vector2 = direction.orthogonal() * reach * 0.62
	var points: PackedVector2Array = [
		middle + direction * reach,
		middle - direction * reach * 0.7 + side,
		middle - direction * reach * 0.3,
		middle - direction * reach * 0.7 - side,
	]
	draw_colored_polygon(points, get_theme_color(&"accent", &"Palette"))
