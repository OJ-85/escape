class_name LocPseudo
extends RefCounted
## A made-up language that shows which screens have no room for a longer text: English with
## accents, in brackets, and longer by about as much as the longest translations are.
## Made from the CSV files, so it only exists in the project and not in a build.

const LOCALE: String = "en_XA"
const ACCENTS: Dictionary[String, String] = {
	"a": "á",
	"e": "ë",
	"i": "î",
	"o": "ö",
	"u": "ü",
	"c": "ç",
	"n": "ñ",
	"s": "š",
	"z": "ž",
	"A": "Å",
	"E": "É",
	"I": "Ï",
	"O": "Ø",
	"U": "Û",
	"C": "Č",
	"N": "Ñ",
	"S": "Š",
	"Z": "Ž",
}
## Added letters are words of this, so that lines can still break.
const FILLER: String = " lorem ipsum dolor sit amet consectetur"
## Values and markup stay as they are.
const KEPT: String = "\\{[^{}]*\\}|\\[[^\\[\\]]*\\]"
## Up to so many letters, a translation is longer by so large a share. Short words grow most.
const GROWTH: Array[Vector2] = [
	Vector2(5, 1.0), Vector2(12, 0.7), Vector2(25, 0.5), Vector2(60, 0.4), Vector2(INF, 0.3)
]

const ITEM_TEXTS: Array[String] = ["items", "weapons", "arsenal"]
const PER_FEATURE: Array[String] = ["summary", "offer", "work"]

static var _made: Translation = null


## With `longest`, every text is replaced by the longest of its kind, such as the longest name
## of an item, so one picture of a screen stands for all that it may ever show.
static func start(longest: bool = false) -> void:
	_made = _make(longest)
	TranslationServer.add_translation(_made)
	TranslationServer.set_locale(LOCALE)


static func stop() -> void:
	TranslationServer.remove_translation(_made)
	Localization.use(Localization.SOURCE_LOCALE)


static func text_of(english: String) -> String:
	if english.strip_edges() == "":
		return english
	var kept: RegEx = RegEx.create_from_string(KEPT)
	var result: String = ""
	var from: int = 0
	for each: RegExMatch in kept.search_all(english):
		result += _accented(english.substr(from, each.get_start() - from)) + each.get_string()
		from = each.get_end()
	result += _accented(english.substr(from))
	return "«%s%s»" % [result, _filler(kept.sub(english, "", true).length())]


static func _accented(plain: String) -> String:
	var result: String = ""
	for letter: String in plain:
		result += ACCENTS.get(letter, letter)
	return result


static func _filler(length: int) -> String:
	for step: Vector2 in GROWTH:
		if length <= step.x:
			var wanted: int = ceili(length * step.y)
			# A short word becomes one longer word, as in German.
			if length <= 12 and wanted > 0:
				return FILLER.replace(" ", "").left(wanted)
			return FILLER.repeat(ceili(float(wanted) / FILLER.length())).left(wanted)
	return ""


static func _make(longest: bool) -> Translation:
	var made: Translation = Translation.new()
	made.locale = LOCALE
	var texts: Dictionary[String, String] = _english()
	var longest_of: Dictionary[String, String] = {}
	for key: String in texts:
		if texts[key].length() > longest_of.get(kind_of(key), "").length():
			longest_of[kind_of(key)] = texts[key]
	for key: String in texts:
		made.add_message(key, text_of(longest_of[kind_of(key)] if longest else texts[key]))
	return made


## Texts of one kind are shown in the same place: `items.torch.name` and `items.rope.name`, or
## the numbered lines of conversations.
static func kind_of(key: String) -> String:
	var parts: PackedStringArray = key.split(".")
	var last: String = parts[-1]
	var is_item: bool = parts[0] in ITEM_TEXTS or parts[1] == "item"
	if is_item and last in ["name", "desc"]:
		return "item." + last
	if parts[0] in ["ui", "graphics", "loot"]:
		return key
	if last.contains("_") and last.rstrip("0123456789") != last:
		return "line"
	return parts[0] + "." + last if last in PER_FEATURE else key


static func _english() -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	for file: String in DirAccess.get_files_at(Localization.ROOT):
		if file.get_extension() != "csv":
			continue
		var table: FileAccess = FileAccess.open(Localization.ROOT.path_join(file), FileAccess.READ)
		table.get_csv_line()
		while not table.eof_reached():
			var row: PackedStringArray = table.get_csv_line()
			if row.size() >= 2:
				result[row[0]] = row[1].c_unescape()
	return result
