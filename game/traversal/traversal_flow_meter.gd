class_name TraversalFlowMeter
extends Control
## Three chevrons above the status tag, one for each tier of Flow, and the time left for the
## next move. Hidden without Flow.

const BOX: Vector2 = Vector2(132.0, 34.0)
const PLACE: Vector2 = Vector2(40.0, -172.0)
const CHEVRON: float = 26.0
const LEAN: float = 9.0

var _flow: TraversalFlow = null
var _opacity: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = BOX
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE)
	position += PLACE
	modulate.a = 0.0


func _process(delta: float) -> void:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	var traversal: TraversalComponent = TraversalComponent.of(player) if player != null else null
	_flow = traversal.flow if traversal != null else null
	var wanted: float = 1.0 if _flow != null and _flow.points > 0.0 else 0.0
	_opacity = move_toward(_opacity, wanted, delta * 6.0)
	modulate.a = _opacity
	if _opacity > 0.0:
		queue_redraw()


func _draw() -> void:
	if _flow == null:
		return
	var accent: Color = get_theme_color(&"accent", &"Palette")
	var backdrop: Color = Color(get_theme_color(&"backdrop", &"Palette"), 0.7)
	for index: int in 3:
		var left: float = index * (CHEVRON + 10.0)
		var shape: PackedVector2Array = [
			Vector2(left, 0.0),
			Vector2(left + CHEVRON - LEAN, 0.0),
			Vector2(left + CHEVRON, 11.0),
			Vector2(left + CHEVRON - LEAN, 22.0),
			Vector2(left, 22.0),
			Vector2(left + LEAN, 11.0),
		]
		draw_colored_polygon(shape, accent if index < _flow.tier else backdrop)
	var width: float = CHEVRON * 3.0 + 20.0
	draw_rect(Rect2(0.0, 28.0, width, 3.0), backdrop)
	draw_rect(Rect2(0.0, 28.0, width * _flow.time_left(), 3.0), accent)
