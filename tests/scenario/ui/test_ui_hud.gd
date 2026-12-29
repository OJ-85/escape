extends ScenarioTest
## The display during play.


func after_each() -> void:
	UiService.current().use_keyboard()
	for id: StringName in [UiLayer.SCALE, UiSubtitles.ENABLED, UiInteractPrompt.SETTING]:
		Settings.reset_to_default(id)
	super.after_each()


func _hud(type_name: String) -> Control:
	for layer: Node in sandbox.get_children():
		if layer is UiHudShell:
			return layer.find_child(type_name, true, false) as Control
	return null


func test_status_tag_shows_when_hurt_and_fades() -> void:
	await open_sandbox("ui/ui")
	var tag: UiStatusTag = _hud("UiStatusTag") as UiStatusTag
	await seconds(0.5)
	assert_eq(tag.modulate.a, 0.0, "nothing to tell yet")
	Debug.execute("hurt 20")
	await seconds(0.5)
	assert_eq(tag.modulate.a, 1.0)
	assert_lt(tag.model.health, 1.0)
	await seconds(6.0)
	assert_eq(tag.modulate.a, 0.0)


func test_prompt_follows_the_target_and_the_device() -> void:
	await open_sandbox("ui/ui")
	var prompt: UiInteractPrompt = _hud("UiInteractPrompt") as UiInteractPrompt
	assert_true(prompt.visible)
	var target: Vector2 = prompt.target.get_global_transform_with_canvas().origin
	var centre: Vector2 = prompt.get_global_rect().get_center()
	assert_almost_eq(centre.x, target.x, 2.0)
	assert_lt(centre.y, target.y)
	Settings.set_value(UiLayer.SCALE, 1.4)
	await seconds(0.1)
	centre = prompt.get_global_rect().get_center()
	assert_almost_eq(centre.x, target.x, 2.0, "at every interface size")
	Settings.set_value(UiInteractPrompt.SETTING, false)
	await seconds(0.1)
	assert_false(prompt.visible)


func test_holding_the_lever_shows_a_toast_and_a_subtitle() -> void:
	await open_sandbox("ui/ui")
	var toasts: Control = _hud("UiToasts")
	var subtitles: Control = _hud("UiSubtitles")
	await hold(&"interact", 0.3)
	assert_eq(toasts.get_child_count(), 0, "not held long enough")
	await seconds(0.1)
	await hold(&"interact", 0.8)
	assert_eq(toasts.get_child_count(), 1)
	assert_eq(subtitles.get_child_count(), 1)
	Debug.execute("toast ui.sandbox.toast")
	assert_eq(toasts.get_child_count(), 1, "the same message counts up")
	for number: int in 6:
		Events.ui.toast_requested.emit(StringName("ui.missing_%d" % number), {})
	assert_eq(toasts.get_child_count(), Content.tuning(&"ui").integer("toasts.max"))
	await seconds(6.0)
	assert_eq(toasts.get_child_count(), 0)
	assert_eq(subtitles.get_child_count(), 0)


func test_subtitles_can_be_turned_off() -> void:
	await open_sandbox("ui/ui")
	Settings.set_value(UiSubtitles.ENABLED, false)
	Debug.execute("subtitle ui.sandbox.speaker ui.sandbox.subtitle")
	assert_eq(_hud("UiSubtitles").get_child_count(), 0)
