class_name LanguageService
extends Node
## Shows the game in the language of the setting. "auto" is the language of the computer, or
## English if the game is not translated into it.

const SETTING: StringName = &"setting.interface.language"
const AUTO: String = "auto"
## Letters for the names of all languages, so that the list can be read in each of them.
const NAME_FONTS: String = "font.loc.names"
const LIST_FONTS: Array[StringName] = [&"font.ui.body", &"font.ui.strong"]


func _ready() -> void:
	Events.app.setting_changed.connect(_on_setting_changed)
	apply()


func apply() -> void:
	var chosen: String = str(Settings.value(SETTING))
	if chosen not in Localization.languages():
		chosen = Localization.closest(OS.get_locale())
	if chosen != TranslationServer.get_locale():
		Localization.use(chosen)
	_add_name_fonts()


func _add_name_fonts() -> void:
	for id: StringName in LIST_FONTS:
		var font: Font = Assets.font(id)
		var others: Array[Font] = font.fallbacks
		for name_font: StringName in Assets.ids(NAME_FONTS):
			if Assets.font(name_font) not in others:
				others.append(Assets.font(name_font))
		font.fallbacks = others


func _on_setting_changed(id: StringName, _value: Variant) -> void:
	if id == SETTING:
		apply()
