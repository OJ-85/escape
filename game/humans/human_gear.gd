class_name HumanGear
extends Node2D
## What a person wears on the head and shoulders, drawn so that each type has its own outline
## from above. Moves with the head.

var kind: StringName = &""


func _ready() -> void:
	# The head it hangs on is a picture at art scale.
	scale = Vector2.ONE / Units.ART_SCALE


func _draw() -> void:
	match kind:
		&"scavenger":
			_cap(Color(0.42, 0.24, 0.16))
		&"gunman":
			_cap(Color(0.2, 0.26, 0.2))
			draw_line(Vector2(-5, -7), Vector2(-5, 7), Color(0.55, 0.2, 0.15), 3.0)

		&"trooper":
			_helmet()
		&"acolyte":
			_hood()


## A pointed hood that hangs down the back, with a pale stripe of bloom.
func _hood() -> void:
	var cloth: Color = Color(0.36, 0.3, 0.42)
	var outline: PackedVector2Array = [
		Vector2(5, -4),
		Vector2(6.5, 0),
		Vector2(5, 4),
		Vector2(-3, 7),
		Vector2(-14, 0),
		Vector2(-3, -7)
	]
	draw_colored_polygon(outline, cloth.darkened(0.6))
	draw_set_transform(Vector2(0.4, 0.0), 0.0, Vector2.ONE * 0.84)
	draw_colored_polygon(outline, cloth)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(-10, 0), Vector2(5, 0), Color(0.8, 0.82, 0.66), 1.6)


## A round helmet with a visor, and ear protection on both sides.
func _helmet() -> void:
	var shell: Color = Color(0.3, 0.35, 0.42)
	for side: float in [-1.0, 1.0]:
		draw_circle(Vector2(0.0, side * 6.0), 2.2, shell.darkened(0.6))
	draw_circle(Vector2.ZERO, 6.8, shell.darkened(0.6))
	draw_circle(Vector2.ZERO, 6.0, shell)
	draw_arc(Vector2.ZERO, 5.0, -1.0, 1.0, 16, Color(0.75, 0.85, 0.9), 2.2)
	draw_line(Vector2(-5.0, 0.0), Vector2(1.0, 0.0), shell.lightened(0.25), 1.4)


## A knitted cap with a turned-up brim.
func _cap(colour: Color) -> void:
	draw_circle(Vector2.ZERO, 5.6, colour.darkened(0.6))
	draw_circle(Vector2.ZERO, 4.9, colour)
	draw_arc(Vector2.ZERO, 4.4, 0.0, TAU, 20, colour.lightened(0.2), 1.0)
