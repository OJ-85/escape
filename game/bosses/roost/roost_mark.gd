class_name RoostMark
extends Node2D
## The shadow on the ground where the alpha comes down. Red and with a cross
## as soon as the place is fixed.

const SOFT: Color = Color(0.02, 0.02, 0.03, 0.35)
const WARNING: Color = Color(0.85, 0.2, 0.15, 0.85)

var radius: float = 40.0
var is_set: bool = false:
	set(value):
		is_set = value
		queue_redraw()


func _init() -> void:
	add_child(LevelBody.new())
	add_to_group(Groups.ENTITY)
	z_index = -11


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, SOFT)
	draw_arc(
		Vector2.ZERO, radius, 0.0, TAU, 40, WARNING if is_set else Color(WARNING, 0.35), 2.0, true
	)
	if is_set:
		for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
			var arm: Vector2 = corner.normalized() * radius
			draw_line(arm * 0.45, arm, WARNING, 2.0, true)
			draw_line(-arm * 0.45, -arm, WARNING, 2.0, true)
