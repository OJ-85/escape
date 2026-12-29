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
