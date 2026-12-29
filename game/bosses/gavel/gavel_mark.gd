class_name GavelMark
extends Node2D
## The ring on the ground where Gavel is about to fall. It closes in, and at the end of it the
## blow lands. It is a projection of the machine, so it glows and shows in the dark.

const COLOUR: Color = Color(1.0, 0.25, 0.16)

var share: float = 0.0:
	set(value):
		share = value
		queue_redraw()

var _radius: float = 0.0


func _ready() -> void:
	top_level = true
	visible = false
	# Above the dim of what the player does not look at, or the warning would not be fair.
	z_as_relative = false
	z_index = SightOverlay.Z + 1
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow


func show_at(at: Vector2, radius_m: float) -> void:
	global_position = at
	_radius = Units.m(radius_m)
	share = 0.0
	visible = true


func vanish() -> void:
	visible = false


func _draw() -> void:
	var fill: Color = COLOUR
	fill.a = 0.08 + 0.16 * share
	draw_circle(Vector2.ZERO, _radius, fill)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, COLOUR, 2.0)
	draw_arc(Vector2.ZERO, maxf(_radius * (1.0 - share), 1.0), 0.0, TAU, 40, COLOUR, 1.5)
	for index: int in 4:
		var way: Vector2 = Vector2.from_angle(index * PI / 2.0)
		draw_line(way * _radius * 0.85, way * _radius * 1.2, COLOUR, 2.0)
