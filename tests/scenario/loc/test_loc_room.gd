extends ScenarioTest
## Every screen has room for longer texts. Opens the scenes of all golden pictures in a made-up
## language with longer words, where each text is also the longest of its kind, and looks for
## texts that are cut off or in the way. A new screen only needs its golden picture.
## With LOC_LANGUAGE=ru in the environment it looks at that translation instead.

const ROOT: String = "res://tests/golden"
## The screen of a Steam Deck, the narrowest shape that the game supports.
const SIZE: Vector2i = Vector2i(1280, 800)
const LAYOUT: Vector2i = Vector2i(1728, 1080)
## The roll moves out of the picture, which is what it is for.
const MOVES_OUT: Array[String] = ["endings/credits"]
const FRAMES: int = 20

var _host: SubViewport = null


func after_each() -> void:
	if is_instance_valid(_host):
		_host.free()
	if TranslationServer.get_locale() == LocPseudo.LOCALE:
		LocPseudo.stop()
	Localization.use(Localization.SOURCE_LOCALE)
	Settings.reset_to_default(&"setting.interface.scale")
	Settings.reset_to_default(&"setting.interface.clock")
	GameFlow.force(GameFlow.State.PLAYING)
	UiService.current().use_keyboard()
	super.after_each()


func test_longer_texts_fit(feature: String = use_parameters(_features())) -> void:
	var language: String = OS.get_environment("LOC_LANGUAGE")
	if language == "":
		LocPseudo.start(true)
	else:
		assert_has(Localization.languages(), language)
		Localization.use(language)
	for file: String in DirAccess.get_files_at(ROOT.path_join(feature)):
		var case: String = "%s/%s" % [feature, file.get_basename()]
		if file.get_extension() == "json" and case not in MOVES_OUT:
			assert_eq("\n".join(await _problems(case)), "", case)
	pass_test(feature)


func test_what_does_not_fit_is_found() -> void:
	_open_host()
	var short: Label = UiKit.plain_label("Short")
	var cut: Label = UiKit.plain_label("Much too long for its place")
	cut.clip_text = true
	cut.size.x = 60.0
	cut.position.y = 100.0
	var outside: Label = UiKit.plain_label("Outside")
	outside.position = Vector2(LAYOUT.x - 20.0, 200.0)
	var under: Label = UiKit.plain_label("Below")
	under.position.y = 300.0
	var over: Label = UiKit.plain_label("Above")
	over.position = Vector2(10.0, 305.0)
	for label: Label in [short, cut, outside, under, over]:
		_host.add_child(label)
	await wait_process_frames(2)
	var found: PackedStringArray = LocRoom.check(_host, Rect2(Vector2.ZERO, LAYOUT))
	assert_eq(found.size(), 3, "\n".join(found))
	assert_string_contains(found[0], "is cut off")
	assert_string_contains(found[1], "reaches out of the picture")
	assert_string_contains(found[2], 'lies on "Above"')


func _features() -> Array:
	return Array(DirAccess.get_directories_at(ROOT)).filter(
		func(feature: String) -> bool: return not feature.begins_with("_")
	)


func _open_host() -> void:
	_host = SubViewport.new()
	_host.size = SIZE
	_host.size_2d_override = LAYOUT
	_host.size_2d_override_stretch = true
	get_tree().root.add_child(_host)


func _problems(case: String) -> PackedStringArray:
	var spec: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(ROOT.path_join(case + ".json"))
	)
	Services.save.reset()
	GameFlow.force(GameFlow.State.PLAYING)
	UiService.current().use_keyboard()
	seed(1)
	Settings.set_value(&"setting.interface.clock", spec.get("clock", false))
	Settings.set_value(&"setting.interface.scale", spec.get("scale", 1.0))
	_open_host()
	var scene: Node = (load(spec["scene"] as String) as PackedScene).instantiate()
	_host.add_child(scene)
	if scene.has_method(&"golden_setup"):
		scene.call(&"golden_setup", spec.get("params", {}))
	await wait_process_frames(maxi(spec.get("frames", 10) as int, FRAMES))
	var found: PackedStringArray = LocRoom.check(_host, Rect2(Vector2.ZERO, LAYOUT))
	_host.free()
	get_tree().paused = false
	return found
