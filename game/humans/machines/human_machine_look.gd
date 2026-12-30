class_name HumanMachineLook
extends Node2D
## Draws a machine: its picture, and what changes on it. The eye tells what it thinks: white is
## calm, amber with a ring is suspicious, red with two rings has found somebody.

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
var _pictures: Dictionary[StringName, Texture2D] = {}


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


func _draw_turret() -> void:
	if not _is_broken and _laser > 0.0:
		var beam: Color = EYES[2]
		beam.a = 0.12 + 0.5 * _steadiness
		draw_line(Vector2(22, 0), Vector2(_laser, 0), beam, 1.0 + _steadiness)
	_draw_picture(&"sprite.machines.turret_base")
	_draw_picture(&"sprite.machines.turret_gun")
	_draw_eye(Vector2(6, 0), 2.4)


func _draw_searchlight() -> void:
	_draw_picture(&"sprite.machines.searchlight")
	if is_lit and not _is_broken:
		draw_arc(Vector2(2, 0), 7.8, -1.1, 1.1, 20, Color(0.95, 0.98, 1.0), 2.6)
	_draw_eye(Vector2(-5, 0), 2.2)


func _draw_drone() -> void:
	for corner: Vector2 in [Vector2(8, 8), Vector2(8, -8), Vector2(-8, 8), Vector2(-8, -8)]:
		draw_circle(corner, 4.6, Color(0.7, 0.75, 0.8, 0.0 if _is_broken else 0.18))
		var blade: Vector2 = Vector2.from_angle(_spin + corner.x) * 4.4
		draw_line(corner - blade, corner + blade, DARK.lightened(0.35), 1.2)
	_draw_picture(&"sprite.machines.drone")
	_draw_eye(Vector2(3, 0), 2.0)


func _draw_picture(id: StringName) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Units.ART_SCALE)
	# Drawing keeps no hold on the texture, and a released one shows as a white box.
	_pictures[id] = Assets.texture(id)
	draw_texture(_pictures[id], -Assets.pivot(id), colour.darkened(0.55 if _is_broken else 0.0))
	draw_set_transform(Vector2.ZERO)


func _draw_eye(at: Vector2, radius: float) -> void:
	draw_circle(at, radius + 1.0, DARK)
	if not _is_broken:
		draw_circle(at, radius, EYES[_alert])
		for ring: int in _alert:
			draw_arc(at, radius + 3.0 + ring * 3.0, 0.0, TAU, 20, EYES[_alert], 1.4, true)
