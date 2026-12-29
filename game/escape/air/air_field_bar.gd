class_name AirFieldBar
extends VBoxContainer
## At the top of the screen during the night at Tanner Field: how far the work is, what is left of
## the helicopter, and what stops the work.

const WIDTH: float = 420.0
const TOP: float = 40.0

var _title: Label = null
var _work: ProgressBar = null
var _hull: ProgressBar = null
var _hint: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -WIDTH / 2.0
	offset_right = WIDTH / 2.0
	offset_top = TOP
	_title = _add_label("air.field.work")
	_work = _add_bar(&"accent", 10.0)
	_add_label("air.field.hull")
	_hull = _add_bar(&"danger", 6.0)
	_hint = _add_label("")
	_process(0.0)


func _process(_delta: float) -> void:
	var field: AirField = AirField.current(get_tree())
	visible = field != null and field.defence != null
	if not visible:
		return
	var night: AirDefence = field.defence
	var is_spooling: bool = night.phase != AirDefence.Phase.WORK
	_title.text = "air.field.spool" if is_spooling else "air.field.work"
	_work.value = night.spool_share() if is_spooling else night.work_share()
	_hull.value = night.hull_share()
	_hint.text = ""
	if not night.has_power:
		_hint.text = "air.field.dark"
	elif not field.is_player_near():
		_hint.text = "air.field.away"


func _add_label(key: String) -> Label:
	var label: Label = UiKit.label(key, UiKit.CAPTION)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label


func _add_bar(colour: StringName, height: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(WIDTH, height)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = get_theme_color(colour, &"Palette")
	bar.add_theme_stylebox_override(&"fill", fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	bar.add_theme_stylebox_override(&"background", back)
	add_child(bar)
	return bar
