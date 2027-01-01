class_name SkillFork
extends HBoxContainer
## Both choices lead back to the same track. Experience opens the next pair,
## even if the player leaves this one undecided.

const STAMP := 76.0
const SPACE := 80.0

var tree: StringName
var level: int
var unlocked: bool
var taken := -1
var _last: bool


func _init(branch: StringName, number: int, available: bool, last: bool) -> void:
	tree = branch
	level = number
	unlocked = available
	_last = last
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 0)
	resized.connect(queue_redraw)


func pair(a: Button, b: Button) -> void:
	add_child(a)
	var marker := UiKit.plain_label(str(level), UiKit.STRONG)
	marker.custom_minimum_size.x = SPACE
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	marker.size_flags_vertical = Control.SIZE_FILL
	add_child(marker)
	add_child(b)


func _draw() -> void:
	if get_child_count() < 3:
		return
	var edge := get_theme_color(&"line", &"Palette")
	var lit := get_theme_color(&"accent", &"Palette")
	var track := get_theme_color(&"steel", &"Palette") if unlocked else edge
	var centre := size * .5
	var ink := get_theme_color(&"panel", &"Palette")
	var top := Vector2(centre.x, 0)
	var foot := Vector2(centre.x, size.y)
	var fork := top + Vector2(0, 12)
	var join := foot - Vector2(0, 12)
	draw_line(top, fork, track, 4)
	if not _last:
		draw_line(join, foot, track, 4)
	for side: int in 2:
		# A hidden tab can draw before its buttons receive their final rects.
		var sign_x := -1.0 if side == 0 else 1.0
		var point := Vector2(centre.x + sign_x * (size.x + SPACE) * .25, STAMP * .5 + 14)
		var tint := lit if taken == side else (edge if taken >= 0 else track)
		var out := Vector2(point.x, fork.y)
		var back := Vector2(centre.x + sign_x * 32, point.y)
		var path := PackedVector2Array([fork, out, point, back, Vector2(back.x, join.y), join])
		if tree == ProgressionSystem.WITS:
			path = PackedVector2Array([fork, point, back + Vector2(0, 30), join])
		elif tree == ProgressionSystem.AGILITY:
			var arc := Curve2D.new()
			arc.add_point(fork, Vector2.ZERO, out - fork)
			arc.add_point(point, (out - point) * .8)
			arc.add_point(back, Vector2.ZERO, Vector2(0, join.y - back.y))
			arc.add_point(join, Vector2(back.x - join.x, 0))
			path = arc.get_baked_points()
		draw_polyline(path, tint, 5 if taken == side else 3, true)
		if taken == side:
			var mark := point + Vector2(-30 * sign_x, -24)
			draw_circle(mark, 14, ink)
			draw_polyline(
				PackedVector2Array(
					[mark + Vector2(-7, 0), mark + Vector2(-2, 6), mark + Vector2(8, -7)]
				),
				lit,
				4,
				true
			)
	draw_circle(centre, 23, ink)
	draw_arc(centre, 22, 0, TAU, 32, lit if taken >= 0 else track, 3, true)
