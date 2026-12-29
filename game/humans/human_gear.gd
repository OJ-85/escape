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


## A knitted cap with a turned-up brim.
func _cap(colour: Color) -> void:
	draw_circle(Vector2.ZERO, 5.6, colour.darkened(0.6))
	draw_circle(Vector2.ZERO, 4.9, colour)
	draw_arc(Vector2.ZERO, 4.4, 0.0, TAU, 20, colour.lightened(0.2), 1.0)
