class_name InfectedVisual
extends Node2D
## Draws an infected as a plain silhouette until real art exists. A definition can name a
## scene in its `visual` field instead. If the root of that scene has a method
## `show_state(state: Infected.State)`, it is called on every change of state.

const BLOOD: Color = Color(0.32, 0.07, 0.06)

var _colour: Color = Color.WHITE
var _radius: float = 1.0
var _state: Infected.State = Infected.State.IDLE


func _init(def: EnemyDef) -> void:
	_colour = def.colour
	_radius = Units.m(def.radius_m)


func _ready() -> void:
	LevelBody.follow(self, func(level: Layers.Level) -> void: light_mask = Layers.light_bit(level))


func show_state(state: Infected.State) -> void:
	_state = state
	# The dead lie below everything that still moves.
	z_index = -1 if state == Infected.State.DEAD else 0
	queue_redraw()


func _draw() -> void:
	var skin: Color = _colour
	var cloth: Color = _colour.darkened(0.55)
	if _state == Infected.State.DEAD:
		draw_circle(Vector2(-_radius * 0.3, 0.0), _radius * 1.5, BLOOD)
		skin = _colour.darkened(0.4)
	elif _state == Infected.State.DORMANT:
		skin = _colour.darkened(0.25)
	for side: float in [-1.0, 1.0]:
		var shoulder: Vector2 = Vector2(0.0, side * _radius * 0.85)
		draw_line(shoulder, _hand(side), skin, _radius * 0.35)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.6, 1.0))
	draw_circle(Vector2.ZERO, _radius, cloth)
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(_radius * 0.2, 0.0), _radius * 0.5, skin)


## Reaching arms tell at a glance that it is after someone.
func _hand(side: float) -> Vector2:
	match _state:
		Infected.State.CHASE:
			return Vector2(_radius * 1.5, side * _radius * 0.6)
		Infected.State.ATTACK:
			return Vector2(_radius * 2.0, side * _radius * 0.2)
		Infected.State.STAGGER, Infected.State.DEAD:
			return Vector2(-_radius * 0.9, side * _radius * 1.3)
		Infected.State.DORMANT:
			return Vector2(_radius * 0.3, side * _radius * 0.4)
	return Vector2(_radius * 0.7, side * _radius)
