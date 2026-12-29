class_name CompanionPanel
extends VBoxContainer
## Those who are out with the player, on the left edge: a name, what they are doing, and how
## they are. Whoever is at home is not shown, unless they need help.

const MARGIN: float = 40.0
const TOP: float = 190.0
const BAR_SIZE: Vector2 = Vector2(150.0, 6.0)

var _rows: Dictionary[StringName, Row] = {}


class Row:
	extends PanelContainer
	var order: Label = null
	var bar: ProgressBar = null
	var fill: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(MARGIN, TOP)
	add_theme_constant_override(&"separation", 6)


func _process(_delta: float) -> void:
	var system: CompanionSystem = CompanionSystem.current(get_tree())
	if system == null:
		return
	for state: CompanionState in system.everybody():
		var row: Row = _rows.get(state.def.npc)
		if not _is_shown(state):
			if row != null:
				row.visible = false
			continue
		if row == null:
			row = _make_row(state)
		row.visible = true
		_fill(row, state)


func _is_shown(state: CompanionState) -> bool:
	return state.is_with_us() and (state.order != CompanionState.HOME or state.is_down())


func _fill(row: Row, state: CompanionState) -> void:
	var is_down: bool = state.is_down()
	row.order.text = (
		Localization.text(&"companions.panel.down", {"seconds": ceili(state.down_left)})
		if is_down
		else Localization.text(StringName("companions.panel." + state.order))
	)
	var most: float = state.max_health()
	var health: float = state.health if state.health >= 0.0 else most
	if state.is_present():
		health = HealthComponent.of(state.body).health
	row.bar.value = state.down_left / _down_seconds() if is_down else health / most
	var colour: StringName = &"danger" if is_down or health < most * 0.4 else &"steel"
	row.fill.bg_color = get_theme_color(colour, &"Palette")


func _down_seconds() -> float:
	return Content.tuning(&"companions").number("down.seconds")


func _make_row(state: CompanionState) -> Row:
	var row: Row = Row.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.theme_type_variation = &"HudPanel"
	var column: VBoxContainer = VBoxContainer.new()
	row.add_child(column)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 14)
	column.add_child(line)
	line.add_child(UiKit.label(String(state.def.name_key()), UiKit.CAPTION))
	row.order = UiKit.plain_label("", UiKit.CAPTION)
	row.order.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	line.add_child(row.order)
	row.bar = ProgressBar.new()
	row.bar.max_value = 1.0
	row.bar.show_percentage = false
	row.bar.custom_minimum_size = BAR_SIZE
	row.bar.add_theme_stylebox_override(&"fill", row.fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	row.bar.add_theme_stylebox_override(&"background", back)
	column.add_child(row.bar)
	add_child(row)
	_rows[state.def.npc] = row
	return row
