extends Control
## Overlay `noise`: how far each noise carries. Infected inside a circle can hear it.

const SECONDS: float = 1.0
const COLOURS: Array[Color] = [Color.SLATE_BLUE, Color.ORANGE, Color.SKY_BLUE]

var _noises: Dictionary[NoiseEvent, float] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.senses.noise_emitted.connect(func(noise: NoiseEvent) -> void: _noises[noise] = SECONDS)


func _process(delta: float) -> void:
	for noise: NoiseEvent in _noises.keys():
		_noises[noise] -= delta
		if _noises[noise] <= 0.0:
			_noises.erase(noise)
	queue_redraw()


func _draw() -> void:
	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var font: Font = get_theme_default_font()
	for noise: NoiseEvent in _noises:
		var at: Vector2 = to_screen * noise.position
		var colour: Color = Color(COLOURS[noise.level], _noises[noise] / SECONDS)
		draw_arc(at, Units.m(noise.radius_m) * to_screen.get_scale().x, 0, TAU, 64, colour, 2.0)
		var label: String = "%s %.1f m" % [noise.id, noise.radius_m]
		draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, colour)
