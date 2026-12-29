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


## The prompt is close to the thing it is about, and hides neither it nor the player.
func _covers_nothing(prompt: UiInteractPrompt) -> bool:
	var target: Vector2 = prompt.target.get_global_transform_with_canvas().origin
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var box: Rect2 = prompt.get_global_rect()
	var near: Vector2 = target.clamp(box.position, box.end)
	return (
		not box.has_point(target)
		and not box.has_point(player.get_global_transform_with_canvas().origin)
		and near.distance_to(target) < 80.0
	)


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
	assert_true(_covers_nothing(prompt))
	Settings.set_value(UiLayer.SCALE, 1.4)
	await seconds(0.1)
	assert_true(_covers_nothing(prompt), "at every interface size")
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


func test_the_display_leaves_while_paused_and_messages_stay() -> void:
	await open_sandbox("ui/ui")
	assert_true(_hud("UiStatusTag").is_visible_in_tree())
	var before: GameFlow.State = GameFlow.state
	GameFlow.force(GameFlow.State.PLAYING)
	GameFlow.change_to(GameFlow.State.PAUSED)
	assert_false(_hud("UiStatusTag").is_visible_in_tree())
	assert_true(_hud("UiToasts").is_visible_in_tree())
	GameFlow.change_to(GameFlow.State.PLAYING)
	GameFlow.force(before)
	assert_true(_hud("UiStatusTag").is_visible_in_tree())


func test_the_corners_never_cover_the_bar_in_the_middle() -> void:
	await open_sandbox("ui/ui")
	var shell: UiHudShell = null
	for layer: Node in sandbox.get_children():
		shell = layer as UiHudShell if layer is UiHudShell else shell
	Settings.set_value(UiLayer.SCALE, 1.4)
	for id: String in ["left", "centre", "right"]:
		var block: Control = Control.new()
		block.custom_minimum_size = Vector2(600.0, 60.0)
		shell.areas[id].add_child(block)
	await seconds(0.1)
	var centre: Rect2 = shell.areas["centre"].get_rect()
	assert_gt(centre.size.y, 0.0)
	for id: String in ["left", "right"]:
		assert_false(shell.areas[id].get_rect().intersects(centre), id)


func test_the_clock_warns_before_dusk() -> void:
	await open_sandbox("ui/ui")
	watch_signals(Events.ui)
	var dusk: int = roundi(Content.tuning(&"clock").number(GameClock.PHASE_KEYS[GameClock.DUSK]))
	var hours: int = Content.tuning(&"ui").integer("clock.warn_hours")
	Events.world.hour_passed.emit(1, dusk - hours - 1)
	assert_signal_not_emitted(Events.ui, "toast_requested")
	Events.world.hour_passed.emit(1, dusk - hours)
	assert_signal_emitted_with_parameters(
		Events.ui, "toast_requested", [&"ui.clock.warning", {"hours": hours}]
	)
