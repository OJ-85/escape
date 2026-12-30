class_name UiSettingDef
extends SettingDef
## A setting with its place on the page. Lower numbers come first, and equal ones by ID.
## What it does is said by the text `<name_key>.about`, if there is one.

var order: int = 100
## The options after the first are the monitors "1", "2" and so on. Only those that are there are
## offered, and with a single one the setting is not shown.
var per_screen: bool = false
## The options after the first are the languages of the game. Only offered when there is a choice,
## and only in the main menu, because during a run much on the screen is already written.
var per_language: bool = false


func is_offered(screens: int) -> bool:
	if per_language:
		return Localization.languages().size() > 1 and GameFlow.state == GameFlow.State.MENU
	return not per_screen or screens > 1


## An unplugged monitor that was chosen stays in the list, so the choice does not lie.
func offered_options(screens: int, chosen: String) -> Array[StringName]:
	if per_language:
		var languages: Array[StringName] = options.duplicate()
		for locale: String in Localization.languages():
			if StringName(locale) not in languages:
				languages.append(StringName(locale))
		return languages
	if not per_screen:
		return options
	return options.filter(
		func(option: StringName) -> bool:
			return String(option).to_int() <= screens or String(option) == chosen
	)


## A language is called by its own name, so that everybody finds theirs.
func option_key(option: StringName) -> StringName:
	if per_language and option not in options:
		return StringName(Localization.language_name(String(option)))
	return StringName("%s.%s" % [name_key, option])


func about_key() -> StringName:
	return StringName(name_key + ".about")


func has_about() -> bool:
	return Localization.text(about_key()) != String(about_key())
