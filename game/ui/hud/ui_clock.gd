class_name UiClock
extends Control
## The day and the time, with the sun on its way across a line that ends at dusk, or the moon on
## one that ends at dawn. Warns while there is time left to get home.

const SETTING: StringName = &"setting.interface.clock"
const BOX: Vector2 = Vector2(236.0, 40.0)
const LINE_LEFT: float = 156.0
const LINE_WIDTH: float = 64.0
const SUN: float = 7.0
const RISE: float = 12.0


static func text() -> String:
	return Localization.text(&"ui.clock", {"day": GameClock.day(), "time": time_text()})


static func time_text() -> String:
	var minutes: int = floori(GameClock.hour() * 60.0)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Hours of light left, or 0 when it is dusk or night.
static func light_left() -> float:
	if GameClock.phase() in [GameClock.DUSK, GameClock.NIGHT]:
		return 0.0
	return _dusk_hour() - GameClock.hour()


static func _dusk_hour() -> float:
	return Content.tuning(&"clock").number(GameClock.PHASE_KEYS[GameClock.DUSK])


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = BOX
	Events.world.hour_passed.connect(_on_hour_passed)


func _process(_delta: float) -> void:
	visible = Settings.is_on(SETTING)
	queue_redraw()


func _on_hour_passed(_day: int, hour: int) -> void:
	var hours: int = Content.tuning(&"ui").integer("clock.warn_hours")
	if hour == roundi(_dusk_hour()) - hours:
		Events.ui.toast_requested.emit(&"ui.clock.warning", {"hours": hours})


func _draw() -> void:
	var font: Font = get_theme_font(&"font", UiKit.CAPTION)
	var letters: int = get_theme_font_size(&"font_size", UiKit.CAPTION)
	var is_light: bool = light_left() > 0.0
	var is_late: bool = light_left() <= Content.tuning(&"ui").number("clock.warn_hours")
	var ink: Color = _colour(&"accent" if is_late else &"text")
	var at: Vector2 = Vector2(14.0, (size.y + font.get_ascent(letters)) / 2.0 - 2.0)
	var full := is_late or Settings.is_on(UiContrast.SETTING)
	if full:
		draw_style_box(get_theme_stylebox(&"panel", &"HudPanel"), Rect2(Vector2.ZERO, size))
		if is_late and is_light:
			draw_rect(Rect2(0, 2, 4, size.y - 4), ink)
			draw_rect(Rect2(7, 2, 2, size.y - 4), ink)
	else:
		draw_string_outline(
			font, at, text(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 5, _colour(&"backdrop")
		)
	draw_string(font, at, text(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, ink)
	var ground: float = size.y - 11.0
	var from: Vector2 = Vector2(LINE_LEFT, ground)
	if not full:
		draw_line(from, from + Vector2(LINE_WIDTH, 0), _colour(&"backdrop"), 3.5, true)
	draw_line(from, from + Vector2(LINE_WIDTH, 0.0), _colour(&"muted"), 1.5, true)
	var way: float = _way()
	var disc: Vector2 = from + Vector2(LINE_WIDTH * way, -RISE * sin(way * PI) - 2.0)
	if is_light:
		draw_circle(disc, SUN + 2., _colour(&"backdrop"))
		draw_circle(disc, SUN, _colour(&"accent"), true, -1.0, true)
	else:
		draw_arc(disc, SUN - 1.0, 0.0, TAU, 24, _colour(&"steel"), 2.0, true)


## How far the sun or the moon has come, from 0 to 1.
func _way() -> float:
	var tuning: TuningTable = Content.tuning(&"clock")
	var dawn: float = tuning.number(GameClock.PHASE_KEYS[GameClock.DAWN])
	var light_hours: float = _dusk_hour() - dawn
	if light_left() > 0.0:
		return (GameClock.hour() - dawn) / light_hours
	return fposmod(GameClock.hour() - _dusk_hour(), 24.0) / (24.0 - light_hours)


func _colour(id: StringName) -> Color:
	return get_theme_color(id, &"Palette")
