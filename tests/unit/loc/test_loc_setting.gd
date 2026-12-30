extends GutTest
## The language setting: when it is offered, what it offers and what it does.

const FOLDER: String = "res://tests/unit/loc/fixtures/ru"


func after_each() -> void:
	Settings.reset_to_default(LanguageService.SETTING)
	Localization.use(Localization.SOURCE_LOCALE)
	GameFlow.force(GameFlow.State.BOOT)


func _def() -> UiSettingDef:
	return Content.registry(&"settings").get_def(LanguageService.SETTING) as UiSettingDef


func test_there_is_nothing_to_choose_without_a_translation() -> void:
	GameFlow.force(GameFlow.State.MENU)
	assert_eq(_def().is_offered(1), Localization.languages().size() > 1)


func test_it_is_offered_in_the_main_menu_only() -> void:
	Localization.add_language("ru", FOLDER)
	GameFlow.force(GameFlow.State.MENU)
	assert_true(_def().is_offered(1))
	GameFlow.force(GameFlow.State.PLAYING)
	assert_false(_def().is_offered(1))


func test_a_language_has_its_own_name() -> void:
	Localization.add_language("ru", FOLDER)
	var offered: Array[StringName] = _def().offered_options(1, "auto")
	assert_eq(offered.slice(0, 2), [&"auto", &"en"] as Array[StringName])
	assert_has(offered, &"ru")
	assert_has(UiSettingRow.option_keys(_def(), offered), &"Русский")


func test_choosing_a_language_changes_the_texts_at_once() -> void:
	Localization.add_language("ru", FOLDER)
	Settings.set_value(LanguageService.SETTING, "ru")
	assert_eq(tr(&"ui.on"), "Вкл.")
	Settings.set_value(LanguageService.SETTING, "en")
	assert_eq(tr(&"ui.on"), "On")


func test_a_language_that_is_gone_becomes_the_computers() -> void:
	Settings.set_value(LanguageService.SETTING, "xx")
	assert_eq(TranslationServer.get_locale(), Localization.closest(OS.get_locale()))
