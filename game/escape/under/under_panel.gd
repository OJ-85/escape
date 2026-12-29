class_name UnderPanel
extends PanelContainer
## In the top left corner in the gallery: the lamps of this section, the clean air that is left,
## the charges, and how far behind the roof is once it comes down.

const MARGIN: float = 40.0
## Below the quest tracker, which names the next charge.
const TOP: float = 130.0
const BAR_SIZE: Vector2 = Vector2(150.0, 10.0)
const NEAR_M: float = 8.0

var _lamps: ProgressBar = null
var _air: ProgressBar = null
var _charges: Label = null
var _roof: Label = null
var _rows: Dictionary[StringName, Control] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"HudPanel"
	position = Vector2(MARGIN, TOP)
	var column: VBoxContainer = UiKit.column(8)
	add_child(column)
	_lamps = _bar()
	_air = _bar()
	_charges = UiKit.plain_label("", UiKit.CAPTION)
	_roof = UiKit.plain_label("", UiKit.CAPTION)
	_add_row(column, &"lamps", _lamps)
	_add_row(column, &"air", _air)
	_add_row(column, &"charges", _charges)
	_add_row(column, &"roof", _roof)
	_process(0.0)


func _process(_delta: float) -> void:
	var system: UnderSystem = UnderSystem.current(get_tree())
	visible = system != null and system.is_open() and system.is_underway()
	if not visible:
		return
	var is_running: bool = system.is_collapsing()
	var section: StringName = system.section_now()
	_rows[&"lamps"].visible = not is_running and section != &""
	_rows[&"air"].visible = not is_running and (system.is_in_bad_air() or system.air_share() < 1.0)
	_rows[&"charges"].visible = not is_running
	_rows[&"roof"].visible = is_running
	if section != &"":
		_show(_lamps, system.current_left.share(section))
	_show(_air, system.air_share())
	_charges.text = str(system.charges_left())
	if is_running and system.player_body() != null:
		var lead: float = maxf(system.collapse.lead_m(system.player_body().global_position), 0.0)
		_roof.text = Localization.text(&"under.panel.metres").format({"metres": roundi(lead)})
		var colour: StringName = &"danger" if lead < NEAR_M else &"accent"
		_roof.add_theme_color_override(&"font_color", get_theme_color(colour, &"Palette"))


func _show(bar: ProgressBar, share: float) -> void:
	bar.value = share
	var low: float = Content.tuning(&"under").number("lamps.flicker_below")
	var fill: StyleBoxFlat = bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	fill.bg_color = get_theme_color(&"danger" if share < low else &"accent", &"Palette")


func _add_row(column: VBoxContainer, id: StringName, value: Control) -> void:
	var row: HBoxContainer = UiKit.row(14)
	var title: Label = UiKit.label("under.panel.%s" % id, UiKit.CAPTION)
	title.custom_minimum_size.x = 110.0
	row.add_child(title)
	row.add_child(value)
	column.add_child(row)
	_rows[id] = row


func _bar() -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.custom_minimum_size = BAR_SIZE
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override(&"fill", StyleBoxFlat.new())
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	bar.add_theme_stylebox_override(&"background", back)
	return bar
