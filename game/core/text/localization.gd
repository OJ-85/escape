extends Node
## Autoload `Localization`: loads every CSV in content/text, one file per feature.
## Godot compiles `<feature>.csv` into `<feature>.<locale>.translation` on import.
##
## A translation is a folder, `content/text/<locale>/`, with the same files and a
## `language.json`. Only the language in use is loaded. See docs/contracts/content.md.

const ROOT: String = "res://content/text"
const SOURCE_LOCALE: String = "en"
const LANGUAGE_FILE: String = "language.json"
## `{days|day|days}` in a text: the word that fits the number `days`.
const WORD_FORMS: String = "\\{(\\w+)\\|([^{}]*)\\}"

var _source: Array[Translation] = []
## Locale to folder.
var _folders: Dictionary[String, String] = {}
var _in_use: Array[Translation] = []
var _word_forms: RegEx = RegEx.create_from_string(WORD_FORMS)
## Fonts that got others to stand in for missing letters.
var _changed_fonts: Array[Font] = []


func _init() -> void:
	_source = _load_folder(ROOT)
	for locale: String in DirAccess.get_directories_at(ROOT):
		add_language(locale, ROOT.path_join(locale))


func _ready() -> void:
	use(SOURCE_LOCALE)


func has_key(key: StringName) -> bool:
	for translation: Translation in _source:
		if translation.get_message(key) != &"":
			return true
	return false


## Translated text with {named} values filled in.
func text(key: StringName, params: Dictionary = {}) -> String:
	var found: String = String(TranslationServer.translate(key))
	if found.contains("|"):
		found = _choose_words(found, params)
	return found.format(params)


# --- Languages


## Every language the game can be shown in. English is first.
func languages() -> Array[String]:
	var result: Array[String] = [SOURCE_LOCALE]
	var others: Array[String] = _folders.keys()
	others.sort()
	result.append_array(others)
	return result


## The name of a language in that language.
func language_name(locale: String) -> String:
	return "English" if locale == SOURCE_LOCALE else _facts(locale)["name"] as String


func add_language(locale: String, folder: String) -> void:
	if FileAccess.file_exists(folder.path_join(LANGUAGE_FILE)):
		_folders[locale] = folder


## The offered language closest to what the computer asks for, such as "pt_BR" for "pt_PT".
func closest(wanted: String) -> String:
	var best: String = SOURCE_LOCALE
	var best_score: int = 0
	for locale: String in languages():
		var score: int = TranslationServer.compare_locales(wanted, locale)
		if score > best_score:
			best = locale
			best_score = score
	return best


## Shows the game in a language. What it does not translate stays English.
func use(locale: String) -> void:
	for translation: Translation in _in_use:
		TranslationServer.remove_translation(translation)
	_in_use.clear()
	for font: Font in _changed_fonts:
		font.fallbacks = []
	_changed_fonts.clear()
	if _folders.has(locale):
		_in_use = _load_folder(_folders[locale])
		_add_fonts(_facts(locale).get("fonts", {}) as Dictionary)
	TranslationServer.set_locale(locale)


func _facts(locale: String) -> Dictionary:
	var path: String = _folders[locale].path_join(LANGUAGE_FILE)
	return JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary


func _load_folder(folder: String) -> Array[Translation]:
	var result: Array[Translation] = []
	for file: String in ResourceLoader.list_directory(folder):
		if file.get_extension() != "translation":
			continue
		var translation: Translation = load(folder.path_join(file)) as Translation
		TranslationServer.add_translation(translation)
		result.append(translation)
	return result


## The game's own fonts have Latin letters only. Others stand in where a letter is missing.
func _add_fonts(stand_ins: Dictionary) -> void:
	for id: String in stand_ins:
		var font: Font = Assets.font(StringName(id))
		var others: Array[Font] = []
		for other: String in stand_ins[id] as Array:
			others.append(Assets.font(StringName(other)))
		font.fallbacks = others
		_changed_fonts.append(font)


func _choose_words(found: String, params: Dictionary) -> String:
	var matches: Array[RegExMatch] = _word_forms.search_all(found)
	matches.reverse()
	for each: RegExMatch in matches:
		if not params.has(each.get_string(1)):
			continue
		var number: int = str(params[each.get_string(1)]).to_int()
		var word: String = _word_for(number, each.get_string(2).split("|"))
		found = found.substr(0, each.get_start()) + word + found.substr(each.get_end())
	return found


## The engine knows the rules of every language, but only gives them to a translation.
func _word_for(number: int, forms: PackedStringArray) -> String:
	var rules: Translation = Translation.new()
	rules.locale = TranslationServer.get_locale()
	rules.add_plural_message(&"word", forms)
	return String(rules.get_plural_message(&"word", &"word", absi(number)))
