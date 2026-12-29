extends Node
## Autoload `Localization`: loads every CSV in content/text, one file per feature.
## Godot compiles `<feature>.csv` into `<feature>.<locale>.translation` on import.

const ROOT: String = "res://content/text"
const SOURCE_LOCALE: String = "en"

var _source: Array[Translation] = []


func _init() -> void:
	for file: String in ResourceLoader.list_directory(ROOT):
		if file.get_extension() != "translation":
			continue
		var translation: Translation = load(ROOT.path_join(file)) as Translation
		TranslationServer.add_translation(translation)
		if translation.locale == SOURCE_LOCALE:
			_source.append(translation)


func has_key(key: StringName) -> bool:
	for translation: Translation in _source:
		if translation.get_message(key) != &"":
			return true
	return false


## Translated text with {named} values filled in.
func text(key: StringName, params: Dictionary = {}) -> String:
	return String(TranslationServer.translate(key)).format(params)
