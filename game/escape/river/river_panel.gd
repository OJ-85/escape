class_name RiverPanel
extends PanelContainer
## In the top left corner while the player is on the water: the hull, the engine and how much
## of the way is left. A second bar shows how much of the engine the shore has heard.

const BAR_SIZE: Vector2 = Vector2(150.0, 10.0)
const SHORE_SIZE: Vector2 = Vector2(90.0, 10.0)
const YARDS_IN_A_METRE: float = 1.09361

var _bar: ProgressBar = null
var _shore: ProgressBar = null
var _shore_name: Label = null
var _gear: Label = null
var _way: Label = null
var _fill: StyleBoxFlat = StyleBoxFlat.new()
var _shore_fill: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"HudPanel"
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	add_child(row)
	row.add_child(UiKit.label("river.panel.hull", UiKit.CAPTION))
	_bar = _add_bar(row, BAR_SIZE, _fill)
	_shore_name = UiKit.label("river.panel.shore", UiKit.CAPTION)
	row.add_child(_shore_name)
	_shore = _add_bar(row, SHORE_SIZE, _shore_fill)
	_gear = _word(row, 130.0)
	_way = _word(row, 110.0)
	_process(0.0)


func _process(_delta: float) -> void:
	var run: RiverRun = RiverRun.current(get_tree())
	visible = run != null and run.is_open() and is_instance_valid(run.boat)
	if not visible:
		return
	var hull: HealthComponent = run.boat.health
	_bar.max_value = hull.max_health
	_bar.value = hull.health
	var is_low: bool = hull.health < hull.max_health * 0.35
	_fill.bg_color = get_theme_color(&"danger" if is_low else &"accent", &"Palette")
	AccessStripes.mark(_bar, is_low)
	_show_shore(run)
	var gear: StringName = BoatMotor.GEAR_NAMES[run.boat.motor.gear]
	_gear.text = Localization.text(StringName("river.panel.%s" % gear))
	_way.text = _way_left(run)


func _show_shore(run: RiverRun) -> void:
	# In the backwater nobody listens.
	_shore.visible = not run.is_harmless()
	_shore_name.visible = _shore.visible
	_shore.value = run.alarm.level
	var colour: StringName = &"danger" if run.alarm.is_raised else &"accent"
	_shore_fill.bg_color = get_theme_color(colour, &"Palette")
	AccessStripes.mark(_shore, run.alarm.is_raised)


func _add_bar(row: HBoxContainer, bar_size: Vector2, fill: StyleBoxFlat) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.custom_minimum_size = bar_size
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override(&"fill", fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	bar.add_theme_stylebox_override(&"background", back)
	row.add_child(bar)
	return bar


## Yards to the end of the river, or how many buoys are left.
func _way_left(run: RiverRun) -> String:
	var last: MapMarker = run.course.gates.back()
	if last.props.has("radius_m"):
		return Localization.text(&"river.panel.buoys", {"count": run.course.gates_left()})
	var left: float = Units.to_metres(last.global_position().x - run.boat.global_position.x)
	var way: Dictionary = {"yards": _tens(left * YARDS_IN_A_METRE), "metres": _tens(left)}
	return Localization.text(&"river.panel.metres", way)


func _tens(length: float) -> int:
	return maxi(roundi(length / 10.0) * 10, 0)


func _word(row: HBoxContainer, width: float) -> Label:
	var word: Label = UiKit.plain_label("", UiKit.CAPTION)
	word.custom_minimum_size.x = width
	row.add_child(word)
	return word
