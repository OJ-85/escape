extends GutTest
## The game's side of Steam, against a stand-in for it.

var _steam: FakeSteam = null
var _platform: SteamPlatform = null


func before_each() -> void:
	_steam = FakeSteam.new()
	_steam.knows_all()
	_platform = SteamPlatform.new()
	add_child_autofree(_platform)


func after_each() -> void:
	_platform.end()
	_steam.free()


func test_the_stand_in_has_everything_that_the_game_calls() -> void:
	for method: StringName in SteamPlatform.METHODS:
		assert_true(_steam.has_method(method), method)
	for its_signal: StringName in SteamPlatform.SIGNALS:
		assert_true(_steam.has_signal(its_signal), its_signal)


func test_nothing_is_called_that_is_not_in_the_list() -> void:
	var source: String = FileAccess.get_file_as_string(
		"res://game/platform/steam/steam_platform.gd"
	)
	var calls: RegEx = RegEx.create_from_string('(?:_steam|library)\\.call\\(\\s*&"(\\w+)"')
	for found: RegExMatch in calls.search_all(source):
		assert_has(SteamPlatform.METHODS, StringName(found.get_string(1)))


func test_the_game_in_this_repository_has_no_steam() -> void:
	assert_eq(SteamPlatform.app_id([]), 0)
	assert_eq(SteamPlatform.app_id(["--steam-app=480"]), 480)
	assert_true(Services.platform is SteamPlatform)
	assert_eq(Services.platform.store_name(), &"none")


func test_without_steam_every_call_is_harmless() -> void:
	_platform.unlock_achievement(&"achievement.first_night")
	_platform.set_presence(&"presence.menu")
	assert_eq(_platform.user_id(), "")
	assert_false(_platform.open_keyboard(Rect2()))
	assert_eq(_platform.gamepad_name(0), Input.get_joy_name(0))


func test_the_game_goes_on_when_steam_does_not_run() -> void:
	_steam.status = 2
	assert_false(_platform.begin(_steam, 480))
	assert_eq(_platform.store_name(), &"none")
	_platform.unlock_achievement(&"achievement.first_night")
	assert_eq(_steam.unlocked(), [])


func test_an_achievement_is_unlocked_and_stored_once() -> void:
	assert_true(_platform.begin(_steam, 480))
	assert_eq(_platform.store_name(), &"steam")
	assert_eq(_steam.app, 480)
	_steam.refusals = 1
	_platform.unlock_achievement(&"achievement.first_night")
	assert_eq(_steam.unlocked(), ["FIRST_NIGHT"])
	await wait_process_frames(4)
	assert_eq(_steam.stored, 1, "tried again after Steam refused")
	_platform.unlock_achievement(&"achievement.first_night")
	await wait_process_frames(2)
	assert_eq(_steam.stored, 1, "nothing new to store")
	assert_gt(_steam.ticks, 0)


func test_an_achievement_that_steam_does_not_know_is_left_out() -> void:
	_steam.achievements.clear()
	_platform.begin(_steam, 480)
	_platform.unlock_achievement(&"achievement.first_night")
	assert_eq(_steam.unlocked(), [])


func test_friends_read_the_presence_in_their_own_language() -> void:
	_platform.begin(_steam, 480)
	_platform.set_presence(&"presence.day", {"day": 4, "region": &"worldgen.region.millrace"})
	assert_eq(
		_steam.presence,
		{"day": "4", "region": "worldgen_region_millrace", "steam_display": "#presence_day"}
	)
	_platform.set_presence(&"")
	assert_eq(_steam.presence, {})


func test_the_gamepad_behind_steam_input_keeps_its_buttons() -> void:
	_steam.kinds = {0: 13, 1: 3, 2: 10}
	_platform.begin(_steam, 480)
	assert_eq(UiService.family_of(_platform.name_behind(0, "Xbox")), UiService.PLAYSTATION)
	assert_eq(UiService.family_of(_platform.name_behind(1, "Xbox")), UiService.XBOX)
	assert_eq(UiService.family_of(_platform.name_behind(2, "Xbox")), UiService.NINTENDO)
	assert_eq(_platform.name_behind(3, "Xbox"), "Xbox", "no such gamepad")


func test_a_steam_deck_is_known() -> void:
	_steam.is_deck = true
	assert_false(_platform.is_handheld())
	_platform.begin(_steam, 480)
	assert_true(_platform.is_handheld())


func test_the_keyboard_opens_beside_the_field() -> void:
	_platform.begin(_steam, 480)
	assert_true(_platform.open_keyboard(Rect2(10.6, 20, 300, 40)))
	assert_eq(_steam.field, Rect2i(10, 20, 300, 40))


func test_leaving_says_goodbye_to_steam() -> void:
	_platform.begin(_steam, 480)
	_platform.set_presence(&"presence.menu")
	_platform.end()
	assert_false(_steam.is_running)
	assert_eq(_steam.presence, {})


func test_a_field_on_a_steam_deck_opens_the_keyboard() -> void:
	var words: LineEdit = LineEdit.new()
	words.size = Vector2(300, 40)
	add_child_autofree(words)
	_platform.begin(_steam, 480)
	words.grab_focus()
	assert_eq(_steam.field, Rect2i(), "a computer has a keyboard of its own")
	words.release_focus()
	_steam.is_deck = true
	UiService.current().use_gamepad(0)
	words.grab_focus()
	assert_gt(_steam.field.size.x, 0)
	UiService.current().use_keyboard()
