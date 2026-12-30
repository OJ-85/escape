class_name AccessStripes
extends Control
## Dark stripes over the filled part of a bar. They say the same as a bar that turns red, for
## players who cannot tell the colours apart: a boss that is closed, health that is low.

const STEP: float = 11.0
const WIDTH: float = 3.5
const NODE_NAME: NodePath = ^"AccessStripes"

var _bar: Range = null


## Puts stripes on a bar or takes them off. Cheap enough for every frame.
static func mark(bar: Range, is_on: bool) -> void:
	var stripes: AccessStripes = bar.get_node_or_null(NODE_NAME) as AccessStripes
	if stripes == null:
		if not is_on:
			return
		stripes = AccessStripes.new()
		stripes.name = String(NODE_NAME)
		stripes._bar = bar
		bar.add_child(stripes)
		stripes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bar.value_changed.connect(func(_value: float) -> void: stripes.queue_redraw())
	stripes.visible = is_on


## For things that draw their bar themselves.
static func draw_on(canvas: CanvasItem, area: Rect2, ink: Color) -> void:
	var rise: float = area.size.y
	var at: float = -rise + STEP * 0.5
	while at < area.size.x:
		# Both ends are cut where the stripe leaves the area.
		var from: float = maxf(at, 0.0)
		var to: float = minf(at + rise, area.size.x)
		if to > from:
			canvas.draw_line(
				area.position + Vector2(from, rise - (from - at)),
				area.position + Vector2(to, rise - (to - at)),
				ink,
				WIDTH
			)
		at += STEP


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _draw() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, size * Vector2(_bar.ratio, 1.0))
	draw_on(self, area, get_theme_color(&"backdrop", &"Palette"))
