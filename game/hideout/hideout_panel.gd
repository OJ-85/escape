class_name HideoutPanel
extends PanelContainer
## The state of the hideout in the top left corner, while the player is at home.

const BAR_SIZE: Vector2 = Vector2(150.0, 10.0)

var _powered: bool
var _heat: ProgressBar = null
var _load: ProgressBar = null
var _fuel: ProgressBar = null
var _load_text: Label = null
var _fuel_text: Label = null
var _heat_text: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"HudPanel"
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
	_display(home)


func _display(home: HideoutState) -> void:
	var power: HideoutPower = home.power
	# A cut can leave both the tank level and the zero-watt reading unchanged.
	if _powered != power.is_powered():
		_powered = power.is_powered()
		_load.queue_redraw()
		_fuel.queue_redraw()
	_heat.value = home.heat / HideoutState.HEAT_MAX
	_heat_text.text = str(floori(home.heat))
	_load.value = power.load_w() / power.capacity_w() if _powered else 0.0
	_load_text.text = (
		Localization.text(&"hideout.panel.watts", {"watts": roundi(power.load_w())})
		if _powered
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
	var caption := UiKit.label(text_key, UiKit.CAPTION)
	_print(caption)
	rows.add_child(caption)
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.draw.connect(_gauge.bind(bar))
	bar.show_percentage = false
	bar.custom_minimum_size = BAR_SIZE
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = get_theme_color(colour, &"Palette")
	bar.add_theme_stylebox_override(&"fill", fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	# High contrast lightens palette lines, which would hide the load on its track.
	back.bg_color = Color("373736")
	bar.add_theme_stylebox_override(&"background", back)
	rows.add_child(bar)
	var number: Label = UiKit.plain_label("", UiKit.CAPTION)
	_print(number)
	number.custom_minimum_size.x = 70.0
	rows.add_child(number)
	return bar


func _print(label: Label) -> void:
	label.add_theme_color_override(&"font_color", get_theme_color(&"text", &"Palette"))
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 3)


func _reserve() -> bool:
	return _powered and _fuel.value <= HideoutIndicators.RESERVE


func _gauge(bar: ProgressBar) -> void:
	var light := get_theme_color(&"text", &"Palette")
	var dark := get_theme_color(&"backdrop", &"Palette")
	var width := bar.size.x
	var height := bar.size.y
	bar.draw_rect(Rect2(Vector2.ZERO, bar.size).grow(1.), dark, false, 2.)
	if bar == _load and not _powered:
		for i: int in 10:
			var at := Vector2(width * (i + .5) / 10., height * .5)
			bar.draw_line(at + Vector2(-3, 4), at + Vector2(3, -4), light, 2., true)
		return
	for i: int in range(1, 5):
		var top := Vector2(width * i / 5., 0)
		bar.draw_line(top, top + Vector2(0, height), dark, 2.)
		bar.draw_line(top, top + Vector2(0, 4), light, 2.)
	if bar.value > 0.:
		bar.draw_rect(Rect2(maxf(0., width * bar.value - 3.), -1., 3., height + 2.), light)
	if bar == _fuel and _reserve():
		# Match the triangle on the generator itself. Keep it clear of the fill.
		var mid := Vector2(width - 13., height * .5)
		bar.draw_colored_polygon(
			[mid + Vector2(-9, 8), mid + Vector2(0, -9), mid + Vector2(9, 8)],
			get_theme_color(&"accent", &"Palette")
		)
		bar.draw_line(mid + Vector2(0, -3), mid + Vector2(0, 2), dark, 2.5)
		bar.draw_circle(mid + Vector2(0, 5), 1.3, dark)
