extends ScenarioTest
## Captions on the display, for sounds around the player.

const NOTICE: StringName = &"sfx.infected.husk_notice"

var _captions: AccessCaptions = null


func after_each() -> void:
	Settings.reset_to_default(AccessCaptions.SETTING)
	super.after_each()


func _open(is_on: bool = true) -> void:
	Settings.set_value(AccessCaptions.SETTING, is_on)
	await open_sandbox("player/course")
	_captions = AccessCaptions.new()
	add_child_autofree(_captions)


func _play(sound: StringName, away_m: Vector2, level: Layers.Level = Layers.Level.STREET) -> void:
	var at: Vector2 = sandbox.player.global_position + away_m * Units.PER_METRE
	Services.audio.play_at(sound, at, level)
	await wait_process_frames(2)


func test_nothing_is_written_while_the_setting_is_off() -> void:
	await _open(false)
	await _play(NOTICE, Vector2(4, 0))
	assert_eq(_captions.lines().size(), 0)


func test_a_sound_is_described_and_pointed_at() -> void:
	await _open()
	await _play(NOTICE, Vector2(0, 4))
	assert_eq(_captions.lines(), PackedStringArray(["Husk is alerted"]))
	var caption: AccessCaptions.Caption = _captions.get_child(0) as AccessCaptions.Caption
	assert_almost_eq(caption.arrow.direction, Vector2.DOWN, Vector2(0.01, 0.01))
	await seconds(5.0)
	assert_eq(_captions.lines().size(), 0, "gone after a while")


func test_the_same_sound_again_is_one_line() -> void:
	await _open()
	await _play(NOTICE, Vector2(0, 4))
	await _play(NOTICE, Vector2(4, 0))
	assert_eq(_captions.lines().size(), 1)


func test_another_level_and_a_long_way_are_named() -> void:
	await _open()
	await _play(NOTICE, Vector2(4, 0), Layers.Level.ROOF)
	assert_eq(_captions.lines()[0], "Husk is alerted, above you")
	var reach: float = (Services.audio as AudioSystem).def_of(NOTICE).reach_m
	await _play(NOTICE, Vector2(reach * 0.8, 0))
	assert_eq(_captions.lines()[1], "Husk is alerted, far off")
	await _play(NOTICE, Vector2(reach * 1.2, 0))
	assert_eq(_captions.lines().size(), 2, "out of hearing")


func test_the_players_own_doing_is_left_out() -> void:
	await _open()
	await _play(&"sfx.weapon.pistol", Vector2.ZERO)
	assert_eq(_captions.lines().size(), 0)
	await _play(&"sfx.weapon.pistol", Vector2(6, 0))
	assert_eq(_captions.lines().size(), 1)


func test_a_warning_is_never_pushed_out_by_something_harmless() -> void:
	await _open()
	var most: int = Content.tuning(&"accessibility").integer("captions.max_lines")
	for sound: String in ["husk", "brute", "spitter", "crawler", "lurker", "bloater"]:
		await _play(StringName("sfx.infected.%s_notice" % sound), Vector2(4, 0))
	assert_eq(_captions.lines().size(), most)
	await _play(&"sfx.world.glass", Vector2(4, 0))
	assert_does_not_have(Array(_captions.lines()), "Glass breaks")


func test_an_endless_sound_is_told_once() -> void:
	await _open()
	await _play(&"sfx.world.generator", Vector2(3, 0))
	await seconds(1.0)
	assert_eq(_captions.lines(), PackedStringArray(["A generator runs"]))
	await seconds(4.0)
	assert_eq(_captions.lines().size(), 0)
