class_name HumanMachineLook
extends Node2D
## Draws a machine, until item B15 paints it. The eye tells what it thinks: white is calm,
## amber is suspicious, red has found somebody.

const EYES: Array[Color] = [Color(0.8, 0.9, 1.0), Color(1.0, 0.7, 0.2), Color(1.0, 0.2, 0.15)]
const DARK: Color = Color(0.09, 0.1, 0.12)

@export var kind: StringName = &""

var colour: Color = Color.WHITE
var is_lit: bool = false:
	set(value):
		is_lit = value
		queue_redraw()

var _alert: int = 0
var _is_broken: bool = false
var _laser: float = 0.0
var _steadiness: float = 0.0
var _spin: float = 0.0


func _ready() -> void:
	LevelBody.follow(self, func(level: Layers.Level) -> void: light_mask = Layers.light_bit(level))


func _process(delta: float) -> void:
	if kind == &"drone" and not _is_broken:
		_spin += delta * 30.0
		queue_redraw()


func show_alert(alert: int) -> void:
	_alert = alert
	queue_redraw()


## The line of a turret's aim, which grows brighter until it fires.
func aim_at(distance: float, steadiness: float) -> void:
	if is_equal_approx(distance, _laser) and is_equal_approx(steadiness, _steadiness):
		return
	_laser = distance
	_steadiness = steadiness
	queue_redraw()


func break_down() -> void:
	_is_broken = true
	z_index = -1
	queue_redraw()


func _draw() -> void:
	match kind:
		&"turret":
			_draw_turret()
		&"searchlight":
			_draw_searchlight()
		&"drone":
			_draw_drone()
	if _is_broken:
		for index: int in 5:
			var way: Vector2 = Vector2.from_angle(index * 1.4) * (6.0 + index * 2.5)
			draw_rect(Rect2(way, Vector2(4, 3)), DARK.lightened(0.15))


func _paint() -> Color:
	return colour.darkened(0.7 if _is_broken else 0.35)


func _draw_turret() -> void:
	if not _is_broken and _laser > 0.0:
		var beam: Color = EYES[2]
		beam.a = 0.12 + 0.5 * _steadiness
		draw_line(Vector2(22, 0), Vector2(_laser, 0), beam, 1.0 + _steadiness)
	for index: int in 3:
		draw_line(Vector2.ZERO, Vector2.from_angle(index * TAU / 3.0 + 0.5) * 18.0, DARK, 5.0)
	draw_circle(Vector2.ZERO, 12.5, DARK)
	draw_circle(Vector2.ZERO, 11.0, _paint())
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(4, side * 4.0 - 1.8, 20, 3.6), DARK)
		draw_rect(Rect2(5, side * 4.0 - 0.8, 17, 1.6), _paint().lightened(0.2))
	draw_rect(Rect2(-9, -6, 13, 12), _paint().lightened(0.12))
	_draw_eye(Vector2(2, 0), 2.6)


func _draw_searchlight() -> void:
	draw_rect(Rect2(-12, -9, 14, 18), DARK)
	draw_rect(Rect2(-10.5, -7.5, 11, 15), _paint())
	draw_circle(Vector2(3, 0), 12.0, DARK)
	draw_circle(Vector2(3, 0), 10.4, _paint().lightened(0.1))
	var glass: Color = Color(0.95, 0.98, 1.0) if is_lit and not _is_broken else DARK.lightened(0.2)
	draw_arc(Vector2(3, 0), 8.6, -1.2, 1.2, 20, glass, 4.0)
	_draw_eye(Vector2(-5, 0), 2.2)


func _draw_drone() -> void:
	for corner: Vector2 in [Vector2(8, 8), Vector2(8, -8), Vector2(-8, 8), Vector2(-8, -8)]:
		draw_line(Vector2.ZERO, corner, DARK, 3.0)
		draw_circle(corner, 5.4, Color(0.7, 0.75, 0.8, 0.0 if _is_broken else 0.22))
		var blade: Vector2 = Vector2.from_angle(_spin + corner.x) * 5.0
		draw_line(corner - blade, corner + blade, DARK.lightened(0.35), 1.2)
	draw_circle(Vector2.ZERO, 6.4, DARK)
	draw_circle(Vector2.ZERO, 5.2, _paint())
	_draw_eye(Vector2(3, 0), 2.2)


func _draw_eye(at: Vector2, radius: float) -> void:
	draw_circle(at, radius + 1.0, DARK)
	if not _is_broken:
		draw_circle(at, radius, EYES[_alert])
