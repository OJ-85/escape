extends GutTest

var stack: PostStack = null


func before_each() -> void:
	GameClock.reset()
	stack = PostStack.new()
	add_child_autofree(stack)


func after_each() -> void:
	GameClock.reset()
	Settings.reset_to_default(&"setting.video.film_grain")


func test_each_phase_has_its_own_grade() -> void:
	GameClock.set_time(1, 12.0)
	assert_almost_eq(stack.grade().vignette, PostGrade.tuned(&"day").vignette, 0.001)
	GameClock.set_time(1, 23.0)
	assert_almost_eq(stack.grade().vignette, PostGrade.tuned(&"night").vignette, 0.001)


func test_the_look_never_jumps_through_a_day() -> void:
	GameClock.set_time(1, 0.0)
	var before: float = stack.grade().vignette
	for step: int in range(1, 24 * 12 + 1):
		GameClock.set_time(1, fposmod(step / 12.0, 24.0))
		var now: float = stack.grade().vignette
		assert_lt(absf(now - before), 0.06, "at %.2f" % GameClock.hour())
		before = now


func test_tint_mixes_and_clears() -> void:
	stack.forced_grade = &"day"
	stack.set_tint(&"den", 0.5)
	var day: float = PostGrade.tuned(&"day").saturation
	var den: float = PostGrade.tuned(&"den").saturation
	assert_almost_eq(stack.grade().saturation, (day + den) / 2.0, 0.001)
	stack.set_tint(&"den", 0.0)
	assert_almost_eq(stack.grade().saturation, day, 0.001)


func test_unknown_tint_is_an_error() -> void:
	stack.set_tint(&"purple", 1.0)
	assert_push_error("purple")


func test_only_the_players_pain_pulses() -> void:
	var body: Node2D = Node2D.new()
	add_child_autofree(body)
	var info: DamageInfo = DamageInfo.new()
	info.amount = 20.0
	Events.combat.entity_damaged.emit(body, info)
	assert_eq(stack.hurt_amount(), 0.0)
	body.add_to_group(Groups.PLAYER)
	Events.combat.entity_damaged.emit(body, info)
	assert_gt(stack.hurt_amount(), 0.0)


func test_grain_setting_turns_grain_off() -> void:
	Settings.set_value(&"setting.video.film_grain", 0.0)
	stack.refresh()
	var cover: ColorRect = stack.get_child(0) as ColorRect
	assert_eq((cover.material as ShaderMaterial).get_shader_parameter(&"grain") as float, 0.0)


func test_each_region_has_a_tone_that_leaves_the_brightness_alone() -> void:
	stack.forced_grade = &"day"
	var plain: PostGrade = stack.grade()
	var seen: Array[Vector3] = []
	for content: ContentDef in Content.registry(&"regions").all():
		stack.region = content.id
		var toned: PostGrade = stack.grade()
		assert_eq(toned.exposure, plain.exposure)
		for pair: Array in [[toned.shadows, plain.shadows], [toned.highlights, plain.highlights]]:
			var weights: Vector3 = Vector3(0.21, 0.72, 0.07)
			var change: float = (
				(pair[0] as Vector3).dot(weights) / (pair[1] as Vector3).dot(weights)
			)
			assert_between(change, 0.97, 1.03, String(content.id))
		assert_does_not_have(seen, toned.highlights, "%s looks like another" % content.id)
		seen.append(toned.highlights)


func test_the_brightness_setting_reaches_the_picture() -> void:
	Settings.set_value(PostStack.BRIGHTNESS, 1.4)
	stack.refresh()
	var cover: ColorRect = stack.get_child(0) as ColorRect
	var shown: float = (cover.material as ShaderMaterial).get_shader_parameter(&"brightness")
	Settings.reset_to_default(PostStack.BRIGHTNESS)
	assert_almost_eq(shown, 1.4, 0.001)
