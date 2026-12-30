extends GutTest
## Every letter of every language is in the font that shows it. Without this, a missing one is an
## empty box that only a reader of that language would notice.

const FONTS: Array[StringName] = [
	&"font.ui.body", &"font.ui.strong", &"font.ui.heading", &"font.worldmap.hand"
]


func after_all() -> void:
	Localization.use(Localization.SOURCE_LOCALE)


func test_every_letter_has_a_font() -> void:
	for locale: String in Localization.languages():
		Localization.use(locale)
		var letters: Dictionary[int, bool] = _letters(locale)
		assert_gt(letters.size(), 50, "%s has texts" % locale)
		for id: StringName in FONTS:
			assert_eq(_missing(Assets.font(id), letters), "", "%s in %s" % [id, locale])


func test_the_name_of_every_language_can_be_read_in_english() -> void:
	Localization.use(Localization.SOURCE_LOCALE)
	var service: LanguageService = autofree(LanguageService.new())
	service._add_name_fonts()
	for locale: String in Localization.languages():
		var letters: Dictionary[int, bool] = {}
		_collect(Localization.language_name(locale), letters)
		for id: StringName in LanguageService.LIST_FONTS:
			assert_eq(_missing(Assets.font(id), letters), "", "%s in %s" % [locale, id])


func _letters(locale: String) -> Dictionary[int, bool]:
	var found: Dictionary[int, bool] = {}
	var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
	for translation: Translation in translations:
		for text: String in translation.get_translated_message_list():
			_collect(text, found)
	return found


func _collect(text: String, found: Dictionary[int, bool]) -> void:
	for at: int in text.length():
		var code: int = text.unicode_at(at)
		if code > 32:
			found[code] = true


func _missing(font: Font, letters: Dictionary[int, bool]) -> String:
	var missing: String = ""
	for code: int in letters:
		if not font.has_char(code):
			missing += String.chr(code)
	return missing
