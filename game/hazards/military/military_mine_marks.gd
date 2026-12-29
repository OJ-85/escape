class_name MilitaryMineMarks
extends Control
## Marks every mine near the player, on the display and not in the world, so that neither
## darkness nor what lies behind the player hides one. The triangle has an outline of its own,
## for players who cannot tell the colours apart. The nearest mine also ticks.

const OUTLINE: Color = Color(0.05, 0.05, 0.06, 0.85)
const AMBER: Color = Color(1.0, 0.7, 0.2)

var _until_tick: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	_until_tick -= delta
	queue_redraw()
	var nearest_m: float = INF
	for mine: MilitaryMine in _mines():
		nearest_m = minf(nearest_m, _distance_m(mine))
	if _until_tick > 0.0 or MilitaryMineRules.mark_strength(nearest_m) <= 0.0:
		return
	_until_tick = MilitaryMineRules.tick_seconds(nearest_m)
	Services.audio.play_ui(&"sfx.military.mine_tick")


## How clearly a mine is shown now, from 0 to 1. For tests.
func strength_of(mine: MilitaryMine) -> float:
	return MilitaryMineRules.mark_strength(_distance_m(mine)) if mine in _mines() else 0.0


func _draw() -> void:
	var to_local: Transform2D = (
		get_global_transform_with_canvas().affine_inverse() * get_viewport().get_canvas_transform()
	)
	var trigger: float = Units.m(Content.tuning(&"military").number("mine.trigger_m"))
	for mine: MilitaryMine in _mines():
		var strength: float = MilitaryMineRules.mark_strength(_distance_m(mine))
		if strength <= 0.0:
			continue
		var at: Vector2 = to_local * mine.global_position
		var rim: float = trigger * to_local.get_scale().x
		var is_live: bool = mine.state == MilitaryMine.State.TRIGGERED
		var pulse: float = 1.0 if is_live else 0.75 + 0.25 * sin(_time * 5.0)
		draw_arc(at, rim, 0.0, TAU, 24, Color(OUTLINE, OUTLINE.a * strength), 4.0, true)
		draw_arc(at, rim, 0.0, TAU, 24, Color(AMBER, strength * pulse), 1.5, true)
		_draw_triangle(at, rim * 0.62, strength)


func _draw_triangle(at: Vector2, half: float, strength: float) -> void:
	var corners: PackedVector2Array = [
		at + Vector2(0.0, -half), at + Vector2(half, half * 0.75), at + Vector2(-half, half * 0.75)
	]
	draw_colored_polygon(corners, Color(AMBER, strength))
	var ink: Color = Color(OUTLINE, strength)
	corners.append(corners[0])
	draw_polyline(corners, ink, 1.5, true)
	draw_line(at + Vector2(0.0, -half * 0.4), at + Vector2(0.0, half * 0.25), ink, 1.8)
	draw_circle(at + Vector2(0.0, half * 0.52), 1.1, ink)


## Those on the player's own level.
func _mines() -> Array[MilitaryMine]:
	var result: Array[MilitaryMine] = []
	var player: Node2D = _player()
	if player == null:
		return result
	for node: Node in get_tree().get_nodes_in_group(MilitaryMine.GROUP):
		var mine: MilitaryMine = node as MilitaryMine
		if mine.state != MilitaryMine.State.GONE and mine.level() == LevelBody.level_of(player):
			result.append(mine)
	return result


func _distance_m(mine: MilitaryMine) -> float:
	return Units.to_metres(mine.global_position.distance_to(_player().global_position))


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
