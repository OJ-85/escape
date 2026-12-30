class_name AirFlightHud
extends Control
## The instruments during the flight, what Lou says, and the page after a crash.

signal again

const BAR: Vector2 = Vector2(300.0, 10.0)
const EDGE: int = 48
const HINT_SECONDS: float = 14.0

var _hull: ProgressBar = null
var _seen: ProgressBar = null
var _seen_label: Label = null
var _flares: Label = null
var _distance: Label = null
var _says: Label = UiKit.label("", UiKit.STRONG)
var _says_left: float = 0.0
var _hints: HBoxContainer = UiKit.row(36)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var frame: MarginContainer = UiKit.margins(EDGE, EDGE)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	var left: VBoxContainer = UiKit.column(6)
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.add_child(left)
	left.add_child(UiKit.label("air.flight.hull", UiKit.CAPTION))
	_hull = _bar(&"accent")
	left.add_child(_hull)
	_seen_label = UiKit.label("air.flight.seen", UiKit.CAPTION)
	left.add_child(_seen_label)
	_seen = _bar(&"danger")
	left.add_child(_seen)
	_flares = UiKit.plain_label("")
	left.add_child(_flares)
	_distance = UiKit.plain_label("", UiKit.HEADING)
	_distance.size_flags_horizontal = Control.SIZE_SHRINK_END
	_distance.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.add_child(_distance)
	var bottom: VBoxContainer = UiKit.column(18)
	bottom.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.size_flags_vertical = Control.SIZE_SHRINK_END
	frame.add_child(bottom)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_says)
	_hints.alignment = BoxContainer.ALIGNMENT_CENTER
	_hints.add_child(UiPrompt.create(&"move_right", &"air.flight.steer"))
	_hints.add_child(UiPrompt.create(&"interact", &"air.flight.flare"))
	bottom.add_child(_hints)


func say(text_key: StringName) -> void:
	_says.text = text_key
	_says_left = NpcRadio.reading_seconds(text_key)


func refresh(flight: AirFlight, delta: float) -> void:
	_hull.value = flight.hull / flight.hull_max
	_seen.value = flight.exposure
	_seen_label.modulate = Color(1.6, 0.7, 0.6) if flight.is_certain() else Color.WHITE
	AccessStripes.mark(_seen, flight.is_certain())
	_flares.text = "%s  %d" % [tr("air.flight.flares"), flight.flares_left]
	var left: float = flight.course.line - flight.at.x
	_distance.text = tr("air.flight.beyond")
	if left > 0.0:
		_distance.text = "%s  %d m" % [tr("air.flight.line"), roundi(left / 10.0) * 10]
	_says_left -= delta
	if _says_left <= 0.0:
		_says.text = ""
	_hints.visible = flight.seconds < HINT_SECONDS


## Only after a crash that does not end the run.
func show_down() -> void:
	for child: Node in get_children():
		(child as Control).hide()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.022, 0.025, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var middle: CenterContainer = CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var page: VBoxContainer = UiKit.column(28)
	page.custom_minimum_size.x = 720.0
	middle.add_child(page)
	page.add_child(UiKit.label("air.flight.down.title", UiKit.TITLE))
	var text: Label = UiKit.label("air.flight.down.text")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(text)
	var button: Button = UiKit.button("air.flight.down.again", again.emit)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	page.add_child(button)
	button.grab_focus.call_deferred()


func _bar(colour: StringName) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = BAR
	for part: Array in [[&"fill", colour], [&"background", &"line"]]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = get_theme_color(part[1] as StringName, &"Palette")
		bar.add_theme_stylebox_override(part[0] as StringName, box)
	return bar
