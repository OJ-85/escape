class_name UiGround
extends Node
## Paint on the existing warnings. They still own their visibility, level,
## duration and collision geometry. No searching for enemies on a frame tick.

const INK := Color("ffedc9")
const SHADE := Color("141414e6")


func _ready() -> void:
	var world := get_parent() as WorldRoot
	for i: int in Layers.LEVEL_COUNT:
		var level := world.level_container(i as Layers.Level)
		level.child_entered_tree.connect(_watch)
		for node: Node in level.get_children():
			_watch(node)


func _watch(node: Node) -> void:
	if node is RoostMark:
		if (node as RoostMark).material == null:
			var paint := CanvasItemMaterial.new()
			paint.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			(node as RoostMark).material = paint
		_bind(node)
	elif node is Infected or node is Gavel:
		if not node.child_entered_tree.is_connected(_bind):
			node.child_entered_tree.connect(_bind)
		for child: Node in node.get_children():
			_bind(child)


func _bind(node: Node) -> void:
	var mark := node as Node2D
	if not (mark is RoostMark or mark is ChargeMark or mark is GavelMark):
		return
	var extra := _print_on.bind(mark)
	if not mark.draw.is_connected(extra):
		mark.draw.connect(extra)
		mark.queue_redraw()


func _print_on(mark: Node2D) -> void:
	if mark is ChargeMark:
		var lane := mark as ChargeMark
		if not lane.is_shown():
			return
		var body := lane.get_parent() as Infected
		var mind := body.behaviour as InfectedTypeBehaviour
		var locked := mind != null and mind.is_aim_fixed()
		charge(mark, lane.length(), Units.m(body.def.radius_m), locked)
	elif mark is RoostMark:
		var bird := mark as RoostMark
		rim(mark, Vector2.ZERO, bird.radius, true, bird.is_set)
	elif mark is GavelMark:
		var machine := mark as GavelMark
		var radius := Units.m(Content.tuning(&"gavel").number("dive.radius_m"))
		rim(mark, Vector2.ZERO, radius, false, true)
		var reach := radius * (1. - machine.share)
		if reach > 6.:
			mark.draw_arc(Vector2.ZERO, reach, 0, TAU, 48, INK, 2., true)


## The route stays open at both ends while tracking. Teeth at the far
## end and the second rail appear at the instant the direction locks.
static func charge(canvas: CanvasItem, length: float, half: float, locked: bool) -> void:
	if length <= 2.:
		return
	for side: int in [-1, 1]:
		var start := Vector2(0, side * (half + 2.))
		stroke(canvas, [start, start + Vector2(length, 0)], locked)
	if locked and length >= 12.:
		var at := Vector2(length, 0)
		stroke(canvas, [at + Vector2(-10, -half), at, at + Vector2(-10, half)], true)


## The claws close on the diagonals. A machine falls on square sights.
static func rim(canvas: CanvasItem, at: Vector2, radius: float, claws: bool, locked: bool) -> void:
	for i: int in 4:
		var dir := Vector2.from_angle(PI * .5 * i + (PI * .25 if claws else 0.))
		var wing := dir.orthogonal() * minf(8., radius * .2)
		var edge := at + dir * radius
		if claws:
			stroke(canvas, [edge + wing, edge - dir * (13. if locked else 8.), edge - wing], true)
		else:
			stroke(
				canvas,
				[edge + wing - dir * 8., edge + wing, edge - wing, edge - wing - dir * 8.],
				locked
			)
		if locked:
			stroke(canvas, [edge + dir * 3., edge + dir * 9.], true)


static func jump(canvas: CanvasItem, at: Vector2, heading: Vector2, share: float) -> void:
	var dir := heading.normalized()
	var wing := dir.orthogonal() * 8.
	var span := 15. + 8. * (1. - share)
	for side: int in [-1, 1]:
		var foot := at + side * dir * span
		stroke(canvas, [foot - wing, foot + wing], true)
	var tip := at + dir * 5.
	stroke(canvas, [tip - dir * 8. + wing, tip, tip - dir * 8. - wing], true)


static func stroke(canvas: CanvasItem, points: PackedVector2Array, locked: bool) -> void:
	canvas.draw_polyline(points, SHADE, 4., true)
	canvas.draw_polyline(points, INK if locked else Color(INK, .66), 2. if locked else 1.25, true)
