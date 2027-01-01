class_name WeaponAimView
extends Node2D
## Two faint lines that show how far a shot may stray while a gun is aimed, or the way of what is
## thrown and the ground it will cover.

const COLOUR: Color = Color(0.93, 0.87, 0.74, 0.35)
const START_M: float = 1.0
const LENGTH_M: float = 5.0
const DRAW_ORDER: int = 40

var _hands: WeaponHands = null


func _init(hands: WeaponHands) -> void:
	_hands = hands
	z_index = DRAW_ORDER
	var unlit: CanvasItemMaterial = CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unlit


func _process(_delta: float) -> void:
	visible = _hands.is_aiming
	if visible:
		queue_redraw()


func _draw() -> void:
	if _hands.preview != null:
		_draw_throw()
		return
	if _hands.weapon == null:
		return
	var spread: float = deg_to_rad(_hands.weapon.def.spread_degrees) * _hands.spread_scale()
	for side: float in [-1.0, 1.0]:
		var direction: Vector2 = Vector2.from_angle(spread * side)
		var notch := direction * Units.m(START_M + LENGTH_M * .6)
		var outside := direction.rotated(PI * .5 * side) * 7.
		UiGround.stroke(self, [notch - direction * 9., notch, notch + outside], false)
		draw_polyline_colors(
			[direction * Units.m(START_M), direction * Units.m(START_M + LENGTH_M)],
			[COLOUR, Color(COLOUR, 0.0)],
			1.0,
			true
		)


func _draw_throw() -> void:
	var points: PackedVector2Array = []
	for point: Vector2 in _hands.preview.path:
		points.append(to_local(point))
	# Only every other piece, so that it reads as a path and not as a beam.
	for index: int in range(4, points.size() - 2, 4):
		draw_line(points[index], points[index + 2], COLOUR, 1.5, true)
	var end: Vector2 = to_local(_hands.preview.position)
	draw_circle(end, 4., UiGround.SHADE)
	draw_circle(end, 2., UiGround.INK)
	var def: ThrowableDef = _hands.throwable
	var cover: float = def.blast.get("radius_m", def.zone.get("radius_m", 0.0)) as float
	if cover > 0.0:
		draw_circle(end, Units.m(cover), COLOUR, false, 1.0, true)
		UiGround.rim(self, end, Units.m(cover), false, false)
