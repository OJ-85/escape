class_name BoatLook
extends Node2D
## The picture of a boat: hull, wake, and whoever sits in it.

const HULL: StringName = &"sprite.stacks.boat"
const FOAM: Color = Color(0.82, 0.9, 0.92)

@export var tint: Color = Color.WHITE
## The picture is that of a barge. A launch is smaller.
@export var size_scale: float = 0.62

var _hull: Sprite2D = null
var _trail: Array[Vector3] = []
var _wake: Node2D = null
var _time: float = 0.0


func _ready() -> void:
	_hull = Assets.sprite(HULL)
	_hull.scale *= size_scale
	_hull.modulate = tint
	_wake = Node2D.new()
	# The wake lies on the water and does not turn with the boat.
	_wake.top_level = true
	_wake.z_index = -1
	_wake.draw.connect(_draw_wake)
	add_child(_wake)
	add_child(_hull)
	LevelBody.follow(self, _apply_level)


## Seats somebody. The rig stands still, or its legs would walk with the boat.
func seat(npc_id: StringName, at_m: Vector2) -> void:
	var person: NpcDef = Content.registry(&"npcs").get_def(npc_id) as NpcDef
	var rig: ArtRig = ArtRig.new()
	rig.rig_id = person.rig
	rig.modulate = person.colour
	rig.position = at_m * Units.PER_METRE
	add_child(rig)
	rig.wear(person.look)
	rig.set_process(false)


func flinch() -> void:
	_hull.modulate = tint.lightened(0.6)
	create_tween().tween_property(_hull, "modulate", tint, 0.25)


func show_way(motor: BoatMotor, velocity: Vector2) -> void:
	var stern: Vector2 = global_position - Vector2.from_angle(motor.heading) * Units.m(2.4)
	var strength: float = clampf(Units.to_metres(motor.way.length()) / 6.0, 0.0, 1.0)
	if velocity.length() > 4.0 and (_trail.is_empty() or _far_from_last(stern)):
		_trail.append(Vector3(stern.x, stern.y, _time + 1.0 + 1.6 * strength))


func _process(delta: float) -> void:
	_time += delta
	while not _trail.is_empty() and _trail[0].z <= _time:
		_trail.pop_front()
	_wake.queue_redraw()


func _far_from_last(at: Vector2) -> bool:
	return at.distance_to(Vector2(_trail.back().x, _trail.back().y)) > 10.0


## Two lines of foam that part and fade.
func _draw_wake() -> void:
	for index: int in range(1, _trail.size()):
		var from: Vector2 = Vector2(_trail[index - 1].x, _trail[index - 1].y)
		var to: Vector2 = Vector2(_trail[index].x, _trail[index].y)
		var left: float = clampf((_trail[index].z - _time) / 2.6, 0.0, 1.0)
		var side: Vector2 = from.direction_to(to).orthogonal() * (10.0 + 26.0 * (1.0 - left))
		var foam: Color = Color(FOAM, 0.4 * left)
		_wake.draw_line(from + side, to + side, foam, 3.0)
		_wake.draw_line(from - side, to - side, foam, 3.0)
		_wake.draw_circle(from, 7.0 * left, Color(FOAM, 0.16 * left))


func _apply_level(level: Layers.Level) -> void:
	_hull.light_mask = Layers.light_bit(level)
	_wake.light_mask = Layers.light_bit(level)
