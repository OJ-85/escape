extends ScenarioTest
## The hints come when they help and go once the player has done the thing.

var system: TutorialSystem = null


func after_each() -> void:
	Settings.set_value(TutorialSystem.SETTING, true)
	super()


func _open() -> void:
	await open_sandbox("tutorial")
	system = TutorialSystem.current(get_tree())


func _shows(id: StringName, within: float = 4.0) -> bool:
	return await bot.wait_until(
		func() -> bool: return system.shown != null and system.shown.id == id, within
	)


## Night, without the sleeper, who would wake and be the more urgent matter.
func _fall_dark() -> void:
	(sandbox.world.find_child("Husk", true, false) as Node).free()
	GameClock.set_time(1, 23.8)
	await seconds(0.5)


func test_hints_follow_what_the_player_does() -> void:
	await _open()
	assert_true(await _shows(&"walk"))
	assert_eq(GameFlow.state, GameFlow.State.PLAYING, "a hint never stops the game")
	assert_true(await bot.walk_to(Vector2(-300, 0)))
	assert_true(system.is_over(&"walk"), "walking is all it asked for")
	# Nothing to say in the open.
	await seconds(3.0)
	assert_null(system.shown)
	assert_true(await bot.walk_to(Vector2(200, 0)))
	assert_true(await _shows(&"sneak"), "somebody sleeps ahead")
	await press(&"crouch")
	assert_true(system.is_over(&"sneak"))
	assert_null(system.shown)


func test_the_dark_brings_up_the_torch() -> void:
	await _open()
	system.finish(&"walk")
	await seconds(1.0)
	assert_null(system.shown)
	await _fall_dark()
	await seconds(1.0)
	assert_null(system.shown, "nothing to switch on yet")
	Debug.execute("give torch")
	assert_true(await _shows(&"torch"))
	await press(&"torch")
	assert_true(system.is_over(&"torch"))


func test_a_player_who_knows_is_not_told() -> void:
	await _open()
	Debug.execute("give torch")
	await _fall_dark()
	await press(&"torch")
	assert_true(system.is_over(&"torch"), "it was dark, and they found the button by themselves")


func test_an_ignored_hint_gives_up_and_the_setting_silences_all() -> void:
	await _open()
	assert_true(await _shows(&"walk"))
	await seconds(Content.tuning(&"tutorial").number("give_up_seconds") + 1.0)
	assert_true(system.is_over(&"walk"))
	system.reset()
	Settings.set_value(TutorialSystem.SETTING, false)
	await seconds(3.0)
	assert_null(system.shown)


func test_a_quiet_moment_is_needed_for_anything_but_the_fight() -> void:
	await _open()
	var situations: TutorialSituations = system.situations
	assert_true(situations.allows(&"calm"))
	assert_true(situations.allows(&"hunted"))
	var hideouts: HideoutSystem = HideoutSystem.current(get_tree())
	if hideouts == null:
		hideouts = HideoutSystem.new()
		sandbox.world.add_child(hideouts)
	hideouts.is_besieged = true
	assert_false(situations.allows(&"calm"))
	assert_false(situations.allows(&"hunted"))
	assert_true(situations.allows(&"any"))


func test_the_first_bite_points_to_the_journal() -> void:
	await _open()
	system.finish(&"walk")
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	MeterComponent.of(player, &"viral_load").value = 8.0
	assert_true(await _shows(&"infected"))


func test_one_look_judges_the_enemies_once() -> void:
	await _open()
	var situations: TutorialSituations = system.situations
	var husk: Infected = sandbox.world.find_child("Husk", true, false) as Infected
	husk.global_position = sandbox.player.global_position + Vector2(64, 0)
	assert_true(situations.is_near_sleeper())
	situations.begin_look()
	assert_true(situations.is_near_sleeper(), "a look gives the same answers")
	husk.perception.alert_to(sandbox.player)
	husk.set_state(Infected.State.CHASE)
	assert_false(situations.is_hunted(), "nothing changes during a look")
	situations.end_look()
	assert_true(situations.is_hunted())
