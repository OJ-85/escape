class_name WeaponAimView
extends Node2D
## Two faint lines that show how far a shot may stray while a gun is aimed.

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
	if _hands.weapon == null:
		return
	var spread: float = deg_to_rad(_hands.weapon.def.spread_degrees) * _hands.spread_scale()
	for side: float in [-1.0, 1.0]:
		var direction: Vector2 = Vector2.from_angle(spread * side)
		draw_polyline_colors(
			[direction * Units.m(START_M), direction * Units.m(START_M + LENGTH_M)],
			[COLOUR, Color(COLOUR, 0.0)],
			1.0,
			true
		)
