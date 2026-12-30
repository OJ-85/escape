extends GutTest
## The defaults that change in the browser version.

const SCALE: StringName = FlowBrowser.INTERFACE_SCALE
const WINDOW: StringName = FlowSettings.WINDOW_MODE

var _before: Dictionary[StringName, Variant] = {}


func before_each() -> void:
	for id: StringName in [SCALE, WINDOW]:
		_before[id] = _def(id).default


func after_each() -> void:
	for id: StringName in _before:
		_def(id).default = _before[id]


func _def(id: StringName) -> SettingDef:
	return Content.registry(&"settings").get_def(id) as SettingDef


func test_a_browser_does_not_ask_for_fullscreen_at_the_start() -> void:
	FlowBrowser.fit_settings(false)
	assert_eq(Settings.value(WINDOW), "windowed")
	assert_eq(Settings.number(SCALE), _before[SCALE], "a computer keeps the text size")


func test_a_phone_gets_the_largest_text_that_the_setting_allows() -> void:
	FlowBrowser.fit_settings(true)
	assert_eq(Settings.number(SCALE), _def(SCALE).maximum)
	assert_true(FlowSettings.is_valid(_def(SCALE), Settings.value(SCALE)))


func test_the_keys_of_the_browser_do_not_clash() -> void:
	var used: Array[String] = []
	for action: StringName in UiBindings.actions():
		var event: InputEvent = UiBindings.default_for(action, UiBindings.Device.KEYBOARD)
		if not UiBindings.WEB_KEYS.has(action):
			used.append(UiBindings.encode(event))
	for action: StringName in UiBindings.WEB_KEYS:
		assert_does_not_have(used, "key:%d" % UiBindings.WEB_KEYS[action], action)


func test_the_display_keeps_clear_of_the_buttons_of_the_page() -> void:
	FlowBrowser.keep_clear("0.1 0.3 0.5 0.2 0.15")
	assert_almost_eq(UiSafeArea.top, 0.1, 0.001)
	assert_almost_eq(UiSafeArea.corner, Vector2(0.3, 0.5), Vector2(0.001, 0.001))
	assert_almost_eq(UiSafeArea.left_corner, Vector2(0.2, 0.15), Vector2(0.001, 0.001))
	FlowBrowser.keep_clear("")
	assert_almost_eq(UiSafeArea.top, 0.1, 0.001, "an old page says nothing")
	UiSafeArea.cover(0.0, Vector2.ZERO)
