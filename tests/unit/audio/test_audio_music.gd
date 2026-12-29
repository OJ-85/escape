extends GutTest
## Layers and suites fade at the tuned speed.

var _music: AudioMusic = null
var _tuning: TuningTable = Content.tuning(&"audio")


func before_each() -> void:
	_music = AudioMusic.new()
	add_child_autofree(_music)
	# The tests step the music themselves.
	_music.set_process(false)


func _run(seconds: float) -> void:
	for _frame: int in roundi(seconds * 60.0):
		_music._process(1.0 / 60.0)


func test_layers_fade() -> void:
	_music.set_layer(&"chase", 1.0)
	_run(_tuning.number("music.rise_seconds") / 2.0)
	assert_almost_eq(_music.level(&"chase"), 0.5, 0.02)
	_run(_tuning.number("music.rise_seconds"))
	assert_eq(_music.level(&"chase"), 1.0)
	_music.set_layer(&"chase", 0.0)
	_run(_tuning.number("music.fall_seconds") + 0.1)
	assert_eq(_music.level(&"chase"), 0.0)


func test_a_suite_plays_four_layers_in_step() -> void:
	_music.set_suite(&"music.millrace")
	assert_eq(_music.get_child_count(), 4)
	var lengths: Dictionary[float, bool] = {}
	for player: AudioStreamPlayer in _music.get_children():
		assert_true(player.playing)
		lengths[snappedf(player.stream.get_length(), 0.0001)] = true
	assert_eq(lengths.size(), 1, "all layers are equally long")


func test_the_old_suite_fades_under_the_new_one() -> void:
	_music.set_suite(&"music.millrace")
	_run(5.0)
	_music.set_suite(&"")
	_run(1.0)
	assert_eq(_music.playing_suites(), [&"music.millrace"] as Array[StringName])
	_run(5.0)
	assert_eq(_music.playing_suites().size(), 0)


func test_an_unknown_layer_is_reported() -> void:
	_music.set_layer(&"disco", 1.0)
	assert_push_error("disco")


func test_the_layers_of_every_suite_are_equally_long() -> void:
	var suites: Array[StringName] = [&"title", &"den", &"way_out", &"ending"]
	suites += [&"den_mother", &"roost_alpha", &"foreman", &"deep_choir", &"gavel"]
	suites += [&"millrace", &"brennock", &"stacks", &"coldwater", &"buffer"]
	for suite: StringName in suites:
		var lengths: Dictionary[float, bool] = {}
		for layer: StringName in AudioMusic.LAYERS:
			var id: StringName = StringName("music.%s.%s" % [suite, layer])
			if Assets.has(id):
				var stream: AudioStream = Assets.sound(id)
				assert_true(AudioSystem.is_loop(stream), id)
				lengths[snappedf(stream.get_length(), 0.0001)] = true
		assert_eq(lengths.size(), 1, suite)
