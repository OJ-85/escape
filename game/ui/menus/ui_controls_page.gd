class_name UiControlsPage
extends VBoxContainer
## Every action with its key and its gamepad button. Pressing one waits for a new input.

const GAP: int = 12

var _message: Label = null


## `rows` already holds the ordinary settings of the category, `defs`, which stay on top.
static func create(rows: VBoxContainer, defs: Array[SettingDef] = []) -> UiControlsPage:
	var page: UiControlsPage = UiControlsPage.new()
	for index: int in defs.size():
		var about: StringName = (defs[index] as UiSettingDef).about_key()
		(rows.get_child(index) as UiRow).focused.connect(func() -> void: page._say(about))
	page._fill(rows)
	return page


func _fill(rows: VBoxContainer) -> void:
	add_theme_constant_override(&"separation", GAP)
	for section: StringName in UiBindings.SECTIONS:
		rows.add_child(_section_heading(section, rows.get_child_count() == 0))
		for action: StringName in UiBindings.SECTIONS[section]:
			var buttons: Array[Control] = []
			for device: UiBindings.Device in UiBindings.FILE_SECTIONS:
				buttons.append(_rebind_button(action, device))
			var row: UiRow = UiRow.create(StringName("ui.action." + action), buttons)
			row.focused.connect(func() -> void: _say(&"ui.controls.hint"))
			rows.add_child(row)
	var reset: Button = UiKit.button("ui.controls.reset", _reset)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rows.add_child(reset)
	var list: ScrollContainer = UiPageScreen.scroll_list(rows)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(list)
	_message = UiKit.plain_label("", UiKit.STRONG)
	add_child(_message)
	_say(&"ui.controls.hint")


func _section_heading(section: StringName, with_columns: bool) -> Control:
	var line: HBoxContainer = UiKit.row(UiRow.GAP)
	var title: Label = UiKit.label("ui.controls." + section, UiKit.SECTION)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	if with_columns:
		for key: String in ["ui.controls.keyboard", "ui.controls.gamepad"]:
			var column: Label = UiKit.label(key, UiKit.CAPTION)
			column.custom_minimum_size.x = UiRebindButton.MINIMUM_SIZE.x
			column.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			line.add_child(column)
	var inset: MarginContainer = MarginContainer.new()
	inset.add_theme_constant_override(&"margin_right", 20)
	inset.add_theme_constant_override(&"margin_top", 0 if with_columns else GAP)
	inset.add_child(line)
	return inset


func _rebind_button(action: StringName, device: UiBindings.Device) -> UiRebindButton:
	var button: UiRebindButton = UiRebindButton.create(action, device)
	button.rebound.connect(_on_rebound)
	button.refused.connect(_say)
	return button


func _reset() -> void:
	UiService.current().reset_bindings()
	_say(&"ui.controls.was_reset")


func _on_rebound(action: StringName, other: StringName) -> void:
	var params: Dictionary = {"action": _name_of(action), "other": _name_of(other)}
	if other == &"":
		_say(&"ui.controls.changed", params)
		return
	var unbound: bool = false
	for device: UiBindings.Device in UiBindings.FILE_SECTIONS:
		var had_one: bool = UiBindings.default_for(other, device) != null
		if had_one and UiBindings.event_for(other, device) == null:
			unbound = true
	_say(&"ui.controls.lost" if unbound else &"ui.controls.swapped", params)


func _name_of(action: StringName) -> String:
	return Localization.text(StringName("ui.action." + action)) if action != &"" else ""


func _say(key: StringName, params: Dictionary = {}) -> void:
	_message.text = Localization.text(key, params)
