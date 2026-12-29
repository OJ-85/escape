class_name UiSettingDef
extends SettingDef
## A setting with its place on the page. Lower numbers come first, and equal ones by ID.
## What it does is said by the text `<name_key>.about`, if there is one.

var order: int = 100
## The options after the first are the monitors "1", "2" and so on. Only those that are there are
## offered, and with a single one the setting is not shown.
var per_screen: bool = false


func is_offered(screens: int) -> bool:
	return not per_screen or screens > 1


## An unplugged monitor that was chosen stays in the list, so the choice does not lie.
func offered_options(screens: int, chosen: String) -> Array[StringName]:
	if not per_screen:
		return options
	return options.filter(
		func(option: StringName) -> bool:
			return String(option).to_int() <= screens or String(option) == chosen
	)


func about_key() -> StringName:
	return StringName(name_key + ".about")


func has_about() -> bool:
	return Localization.text(about_key()) != String(about_key())
