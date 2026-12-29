extends Control
## Overlay `infected`: state, awareness, detail and sight cone of every infected.

const DETAIL_COLOURS: Array[Color] = [Color.GREEN, Color.YELLOW, Color.GRAY]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var font: Font = get_theme_default_font()
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.def == null:
			continue
		var at: Vector2 = to_screen * infected.global_position
		if not get_rect().grow(100.0).has_point(at):
			continue
		var colour: Color = DETAIL_COLOURS[infected.detail]
		var reach: float = Units.m(infected.def.sight_range_m) * to_screen.get_scale().x
		var half: float = deg_to_rad(infected.def.sight_angle_deg) / 2.0
		for side: float in [-half, half]:
			var edge: Vector2 = Vector2.from_angle(infected.global_rotation + side) * reach
			draw_line(at, at + edge, Color(colour, 0.3))
		var label: String = (
			"%s %d%%"
			% [
				String(Infected.State.find_key(infected.state)).to_lower(),
				roundi(infected.perception.awareness * 100.0),
			]
		)
		draw_string(font, at + Vector2(12, -12), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, colour)
