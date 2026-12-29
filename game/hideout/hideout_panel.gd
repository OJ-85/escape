class_name HideoutPanel
extends PanelContainer
## The state of the hideout in the top left corner, while the player is at home.

const MARGIN: float = 40.0
const BAR_SIZE: Vector2 = Vector2(150.0, 10.0)

var _heat: ProgressBar = null
var _load: ProgressBar = null
var _fuel: ProgressBar = null
var _load_text: Label = null
var _fuel_text: Label = null
var _heat_text: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"HudPanel"
	position = Vector2(MARGIN, MARGIN)
	visible = false
	var rows: GridContainer = GridContainer.new()
	rows.columns = 3
	rows.add_theme_constant_override(&"h_separation", 14)
	rows.add_theme_constant_override(&"v_separation", 6)
	add_child(rows)
	_heat = _bar(rows, "hideout.panel.heat", &"danger")
	_heat_text = rows.get_child(-1) as Label
	_load = _bar(rows, "hideout.panel.load", &"steel")
	_load_text = rows.get_child(-1) as Label
	_fuel = _bar(rows, "hideout.panel.fuel", &"accent")
	_fuel_text = rows.get_child(-1) as Label


func _process(_delta: float) -> void:
	var home: HideoutState = _home()
	visible = home != null
	if home == null:
		return
	var power: HideoutPower = home.power
	_heat.value = home.heat / HideoutState.HEAT_MAX
	_heat_text.text = str(floori(home.heat))
	_load.value = power.load_w() / power.capacity_w() if power.is_powered() else 0.0
	_load_text.text = (
		Localization.text(&"hideout.panel.watts", {"watts": roundi(power.load_w())})
		if power.is_powered()
		else Localization.text(&"hideout.panel.off")
	)
	_fuel.value = power.fuel_l / power.tank_l()
	_fuel_text.text = Localization.text(
		&"hideout.panel.hours", {"hours": "%.1f" % power.hours_left()}
	)


func _home() -> HideoutState:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var system: HideoutSystem = HideoutSystem.current(get_tree())
	if player == null or system == null:
		return null
	var margin: float = Content.tuning(&"hideout").number("home_margin_m")
	return system.home_at(player.global_position, LevelBody.level_of(player), margin)


func _bar(rows: GridContainer, text_key: String, colour: StringName) -> ProgressBar:
	rows.add_child(UiKit.label(text_key, UiKit.CAPTION))
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.custom_minimum_size = BAR_SIZE
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = get_theme_color(colour, &"Palette")
	bar.add_theme_stylebox_override(&"fill", fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	bar.add_theme_stylebox_override(&"background", back)
	rows.add_child(bar)
	var number: Label = UiKit.plain_label("", UiKit.CAPTION)
	number.custom_minimum_size.x = 70.0
	rows.add_child(number)
	return bar
