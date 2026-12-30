class_name AccessPowerSign
extends Node2D
## The signs on a switch: a line while it is on, a ring while it is off. Beside its lamp, whose
## colour alone would not tell everybody.

const REACH: float = 5.0
const BACK: Color = Color(0.03, 0.03, 0.035, 0.85)

var colour: Color = Color.WHITE:
	set(value):
		if colour != value:
			colour = value
			queue_redraw()
var is_on: bool = false:
	set(value):
		if is_on != value:
			is_on = value
			queue_redraw()


func _init() -> void:
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow


func _draw() -> void:
	draw_circle(Vector2.ZERO, REACH + 3.0, BACK, true, -1.0, true)
	if is_on:
		draw_line(Vector2(0.0, -REACH), Vector2(0.0, REACH), colour, 2.5, true)
	else:
		draw_arc(Vector2.ZERO, REACH - 1.0, 0.0, TAU, 20, colour, 2.0, true)
