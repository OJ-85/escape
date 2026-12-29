class_name ForemanRing
extends Node2D
## The warning on the ground before the Foreman slams it: a ring at the reach of the blow, and a
## disc that has filled it when the blow comes.

const COLOUR: Color = Color(1.0, 0.55, 0.15, 0.85)
const FLAT_Z: int = -11

var _reach: float = 0.0
var _share: float = 0.0


func setup(reach: float, level: Layers.Level) -> void:
	_reach = reach
	z_index = FLAT_Z
	light_mask = Layers.light_bit(level)


## How far the wind-up is, from 0 to 1. At 0 there is nothing to see.
func show_share(share: float) -> void:
	if share != _share:
		_share = share
		queue_redraw()


func _draw() -> void:
	if _share <= 0.0:
		return
	draw_circle(Vector2.ZERO, _reach * _share, Color(COLOUR, 0.16))
	draw_arc(Vector2.ZERO, _reach, 0.0, TAU, 48, COLOUR, 2.0)
