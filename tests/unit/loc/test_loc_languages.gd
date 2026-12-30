extends GutTest
## Choosing a language, words that follow a number, and letters from other fonts.

const FOLDER: String = "res://tests/unit/loc/fixtures/ru"
const DAYS: StringName = &"flow.ending.days"


func before_all() -> void:
	Localization.add_language("ru", FOLDER)


func after_each() -> void:
	Localization.use(Localization.SOURCE_LOCALE)


func test_a_language_replaces_the_english_text() -> void:
	assert_true("ru" in Localization.languages())
	assert_eq(Localization.languages()[0], "en")
	assert_eq(Localization.language_name("ru"), "Русский")
	Localization.use("ru")
	assert_eq(Localization.text(&"ui.on"), "Вкл.")
	assert_eq(tr(&"ui.on"), "Вкл.")
	Localization.use("en")
	assert_eq(Localization.text(&"ui.on"), "On")


func test_what_is_not_translated_stays_english() -> void:
	var english: String = Localization.text(&"ui.off")
	Localization.use("ru")
	assert_eq(Localization.text(&"ui.off"), english)


func test_words_follow_the_number() -> void:
	Localization.use("ru")
	var words: Dictionary[int, String] = {1: "день", 3: "дня", 5: "дней", 11: "дней", 21: "день"}
	for days: int in words:
		assert_eq(Localization.text(DAYS, {"days": days}), "%d %s в Колдере" % [days, words[days]])


func test_a_number_as_text_works_too() -> void:
	Localization.use("ru")
	assert_eq(Localization.text(DAYS, {"days": "2"}), "2 дня в Колдере")


func test_fonts_stand_in_only_while_the_language_is_used() -> void:
	var body: Font = Assets.font(&"font.ui.body")
	Localization.use("ru")
	assert_eq(body.fallbacks, [Assets.font(&"font.worldmap.hand")] as Array[Font])
	Localization.use("en")
	assert_true(body.fallbacks.is_empty())


func test_the_computers_language_is_matched() -> void:
	assert_eq(Localization.closest("ru_RU"), "ru")
	assert_eq(Localization.closest("en_GB"), "en")
	assert_eq(Localization.closest("fi_FI"), "en", "not offered")
