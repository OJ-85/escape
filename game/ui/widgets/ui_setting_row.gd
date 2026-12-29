class_name UiSettingRow
extends RefCounted
## Builds the line for one setting from its definition.

const SLIDER_WIDTH: float = 236.0
const VALUE_WIDTH: float = 68.0
const ON: StringName = &"ui.on"
const OFF: StringName = &"ui.off"


static func create(def: SettingDef) -> UiRow:
	var controls: Array[Control] = []
	match def.type:
		&"range":
			controls = _range(def)
		&"choice":
			var options: Array[StringName] = def.options
			if def is UiSettingDef:
				options = (def as UiSettingDef).offered_options(
					DisplayServer.get_screen_count(), str(Settings.value(def.id))
				)
			controls = [_choice(def, options, option_keys(def, options))]
		_:
			controls = [_choice(def, [false, true], [OFF, ON])]
	return UiRow.create(def.name_key, controls)


## The text keys of a choice: `<name_key>.<option>`.
static func option_keys(def: SettingDef, options: Array[StringName]) -> Array[StringName]:
	var keys: Array[StringName] = []
	for option: StringName in options:
		keys.append(StringName("%s.%s" % [def.name_key, option]))
	return keys


static func _choice(def: SettingDef, values: Array, keys: Array[StringName]) -> UiChoice:
	# Stored settings hold plain strings, so options are compared as strings.
	var plain: Array = values.map(
		func(value: Variant) -> Variant: return String(value) if value is StringName else value
	)
	var choice: UiChoice = UiChoice.create(plain, keys, Settings.value(def.id))
	choice.chosen.connect(func(value: Variant) -> void: Settings.set_value(def.id, value))
	_follow(choice, def.id, choice.show_value)
	return choice


static func _range(def: SettingDef) -> Array[Control]:
	var slider: HSlider = HSlider.new()
	slider.custom_minimum_size.x = SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_FILL
	slider.min_value = def.minimum
	slider.max_value = def.maximum
	slider.step = def.step
	slider.value = Settings.number(def.id)
	UiKit.focus_on_hover(slider)
	var number: Label = UiKit.plain_label(percent(slider.value), UiKit.STRONG)
	number.custom_minimum_size.x = VALUE_WIDTH
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(
		func(value: float) -> void:
			number.text = percent(value)
			Settings.set_value(def.id, value)
	)
	_follow(slider, def.id, slider.set_value)
	return [slider, number]


## Ranges are shares of normal, so they read as percentages.
static func percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


## Keeps a control right when the setting changes elsewhere, such as by a reset.
static func _follow(control: Control, id: StringName, show: Callable) -> void:
	var update: Callable = func(changed: StringName, value: Variant) -> void:
		if changed == id:
			show.call(value)
	control.tree_entered.connect(
		func() -> void:
			if not Events.app.setting_changed.is_connected(update):
				Events.app.setting_changed.connect(update)
	)
	control.tree_exiting.connect(func() -> void: Events.app.setting_changed.disconnect(update))
