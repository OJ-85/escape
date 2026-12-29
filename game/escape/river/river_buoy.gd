class_name RiverBuoy
extends Node2D
## A buoy of the trial trip. The next one to go round has a lamp that blinks.

const RED: Color = Color(0.86, 0.3, 0.16)
const LAMP: Color = Color(1.0, 0.8, 0.4)

var is_next: bool = false

var _time: float = 0.0


func _ready() -> void:
	# It has to be found in the dark, and nobody is around to see it.
	var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var glow: float = 0.5 + 0.5 * sin(_time * 5.0) if is_next else 0.0
	if is_next:
		draw_circle(Vector2.ZERO, 26.0 + 22.0 * glow, Color(LAMP, 0.16))
		draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 40, Color(LAMP, 0.35), 2.0)
	draw_circle(Vector2.ZERO, 15.0, RED.darkened(0.45))
	draw_circle(Vector2.ZERO, 10.0, Color(0.7, 0.68, 0.62).darkened(0.4))
	draw_circle(Vector2.ZERO, 5.0, LAMP.darkened(0.6 * (1.0 - glow)))
