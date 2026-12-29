extends GutTest
## Settings are repaired at start and written without being asked.

const VOLUME: StringName = &"setting.audio.music"
const WINDOW: StringName = &"setting.video.window_mode"

var _keeper: FlowSettings = null


func before_each() -> void:
	_keeper = FlowSettings.new()
	add_child_autofree(_keeper)


func after_each() -> void:
	Content.tuning(&"flow").clear_overrides()
	Settings.reset_to_default(VOLUME)
	Settings.reset_to_default(WINDOW)
	Settings.reset_to_default(FlowSettings.FRAME_LIMIT)
	Settings.reset_to_default(FlowSettings.RESOLUTION)
	Engine.max_fps = 0
	Settings.save_file()


func test_unusable_values_become_defaults() -> void:
	Settings.set_value(VOLUME, 7.0)
	Settings.set_value(WINDOW, "hologram")
	_keeper.repair()
	assert_eq(Settings.number(VOLUME), 1.0)
	assert_eq(Settings.value(WINDOW), "fullscreen")


func test_usable_values_stay() -> void:
	Settings.set_value(VOLUME, 0.3)
	Settings.set_value(WINDOW, &"windowed")
	_keeper.repair()
	assert_eq(Settings.number(VOLUME), 0.3)
	assert_eq(Settings.value(WINDOW), &"windowed")


func test_every_default_is_valid() -> void:
	for def: ContentDef in Content.registry(&"settings").all():
		var setting: SettingDef = def as SettingDef
		assert_true(FlowSettings.is_valid(setting, setting.default), def.id)


func test_a_choice_has_a_text_for_every_option() -> void:
	for def: ContentDef in Content.registry(&"settings").all():
		for option: StringName in (def as SettingDef).options:
			var key: StringName = StringName("%s.%s" % [(def as SettingDef).name_key, option])
			assert_true(Localization.has_key(key), key)


func test_a_change_reaches_the_disk_by_itself() -> void:
	Content.tuning(&"flow").override("settings.save_delay_seconds", 0.05)
	_keeper.begin()
	Settings.set_value(VOLUME, 0.6)
	await wait_seconds(0.3)
	var file: ConfigFile = ConfigFile.new()
	assert_eq(file.load(Settings.PATH), OK)
	assert_eq(file.get_value(Settings.SECTION, VOLUME), 0.6)


func test_the_frame_rate_limit_is_applied_at_once() -> void:
	_keeper.begin()
	assert_eq(Engine.max_fps, 0)
	Settings.set_value(FlowSettings.FRAME_LIMIT, "40")
	assert_eq(Engine.max_fps, 40)
	Settings.set_value(FlowSettings.FRAME_LIMIT, "none")
	assert_eq(Engine.max_fps, 0)


func test_fewer_lines_show_as_much_of_the_world() -> void:
	var window: Window = Window.new()
	autofree(window)
	window.size = Vector2i(1920, 1080)
	FlowSettings.draw_with_lines(window, 720)
	assert_eq(window.content_scale_mode, Window.CONTENT_SCALE_MODE_VIEWPORT)
	assert_eq(window.content_scale_size, Vector2i(1280, 720))
	assert_almost_eq(window.content_scale_factor * 1080.0, 720.0, 0.01)
	for lines: int in [0, 1080, 1440]:
		FlowSettings.draw_with_lines(window, lines)
		assert_eq(window.content_scale_mode, Window.CONTENT_SCALE_MODE_CANVAS_ITEMS)
		assert_eq(window.content_scale_size, Vector2i(1920, 1080), "%d lines" % lines)


func test_a_monitor_that_is_gone_means_the_main_one() -> void:
	var main: int = DisplayServer.get_primary_screen()
	assert_eq(FlowSettings.screen_for(0, 3), main)
	assert_eq(FlowSettings.screen_for(3, 3), 2)
	assert_eq(FlowSettings.screen_for(3, 2), main)


func test_only_monitors_that_are_there_are_offered() -> void:
	var def: UiSettingDef = Content.registry(&"settings").get_def(FlowSettings.MONITOR)
	assert_false(def.is_offered(1))
	assert_true(def.is_offered(2))
	assert_eq(def.offered_options(2, "primary"), [&"primary", &"1", &"2"] as Array[StringName])
	assert_has(def.offered_options(2, "3"), &"3", "the choice stays readable")
