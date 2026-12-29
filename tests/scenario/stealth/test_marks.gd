extends StealthScenario
## When a creature that notices the player has a mark over it.


func after_each() -> void:
	Settings.reset_to_default(StealthMarks.SETTING)
	RunMode.current().set_mode(RunMode.STANDARD)
	super()


## How strong the mark of a husk is that is about to be sure of the player.
func _mark() -> float:
	var husk: Infected = await add(&"enemy.husk", Vector2(3, 0), 180.0) as Infected
	var found: Array[Node] = get_tree().root.find_children("*", "StealthMarks", true, false)
	InfectedSystem.current(get_tree()).set_physics_process(false)
	for _frame: int in 30:
		husk.perception.target = sandbox.player
		husk.perception.awareness = 0.6
		await wait_physics_frames(1)
	return (found[0] as StealthMarks).strength_of(husk)


func test_somebody_who_stands_gets_no_marks() -> void:
	await open_sandbox("stealth/gate")
	assert_eq(await _mark(), 0.0)


func test_marks_show_while_crouching() -> void:
	await open_sandbox("stealth/gate")
	Input.action_press(&"crouch")
	assert_gt(await _mark(), 0.0)


func test_marks_show_on_story_and_when_the_player_wants_them(
	way: String = use_parameters(["story", "always"])
) -> void:
	await open_sandbox("stealth/gate")
	if way == "story":
		RunMode.current().set_mode(&"story")
	else:
		Settings.set_value(StealthMarks.SETTING, StealthMarks.ALWAYS)
	assert_gt(await _mark(), 0.0)
