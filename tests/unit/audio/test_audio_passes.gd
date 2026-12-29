extends GutTest
## Calm music comes and goes, and it gives way to warnings.

const DAY_SECONDS: int = 840

var _tuning: TuningTable = Content.tuning(&"audio")


func test_most_of_a_day_is_silent() -> void:
	var passes: AudioPasses = AudioPasses.new()
	var played: int = 0
	var pieces: int = 0
	for _second: int in DAY_SECONDS:
		pieces += int(passes.advance(1.0, &"day"))
		played += int(passes.is_playing())
	assert_between(pieces, 2, 5)
	assert_lt(played, DAY_SECONDS * 0.6)


func test_every_place_knows_its_pause() -> void:
	for place: StringName in [&"dawn", &"day", &"dusk", &"night", &"den"] as Array[StringName]:
		var passes: AudioPasses = AudioPasses.new()
		assert_true(passes.advance(0.1, place), "arriving brings music")
		passes.fall_silent(place)
		assert_false(passes.advance(1.0, place))


func test_a_discovery_brings_music_but_not_right_after_a_piece() -> void:
	var passes: AudioPasses = AudioPasses.new()
	passes.fall_silent(&"day")
	passes.ask()
	assert_false(passes.advance(1.0, &"day"))
	passes.advance(_tuning.number("music.passes.rest_seconds"), &"day")
	passes.ask()
	assert_true(passes.advance(0.1, &"day"))


func test_warnings_lower_the_music() -> void:
	var duck: AudioDuck = AudioDuck.new()
	var scream: AudioSoundDef = AudioSoundDef.new()
	scream.id = &"sfx.infected.shrieker_scream"
	duck.hear(scream, 2.0)
	assert_eq(duck.advance(0.2), _tuning.number("music.duck.db"))
	for _step: int in 40:
		duck.advance(0.1)
	assert_eq(duck.advance(0.1), 0.0)


func test_small_and_far_sounds_do_not() -> void:
	var duck: AudioDuck = AudioDuck.new()
	var sound: AudioSoundDef = AudioSoundDef.new()
	sound.id = &"sfx.player.step"
	duck.hear(sound, 1.0)
	sound.id = &"sfx.infected.brute_attack"
	duck.hear(sound, 1.0, 0.95)
	assert_eq(duck.advance(0.2), 0.0)


func test_every_region_has_two_calm_pieces_that_take_turns() -> void:
	for region: String in ["millrace", "brennock", "stacks", "coldwater", "buffer"]:
		var music: AudioMusic = AudioMusic.new()
		add_child_autofree(music)
		music.set_suite(StringName("music." + region))
		var calm: AudioStreamPlayer = music.get_child(0) as AudioStreamPlayer
		var first: AudioStream = calm.stream
		music.next_piece()
		assert_eq(calm.stream, first, region)
		music.next_piece()
		assert_ne(calm.stream, first, region)
		assert_almost_eq(calm.stream.get_length(), first.get_length(), 0.0001, region)
