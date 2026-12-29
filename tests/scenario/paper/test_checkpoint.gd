extends ScenarioTest
## The last step at the real Checkpoint 9: a bot answers for Robin Aldous, waits in the line
## with its back to the lieutenant, takes the blood test and walks out.

const ROUTE: StringName = &"route.paper"
const RIGHT: Array[String] = ["paper.mott.name_2", "paper.mott.firm_1", "paper.mott.day_3"]
const WRONG: Array[String] = ["paper.mott.name_1", "paper.mott.firm_2", "paper.mott.day_1"]

var quests: QuestLog = null
var escape: EscapeSystem = null
var disguise: PaperDisguise = null
var shift: PaperCheckpoint = null


func before_each() -> void:
	await open_sandbox("escape/paper")
	quests = QuestLog.current(get_tree())
	escape = EscapeSystem.current(get_tree())
	disguise = PaperDisguise.current(get_tree())
	shift = PaperCheckpoint.current(get_tree())
	HealthComponent.of(sandbox.player).invulnerable = true


func _cell(x: int, y: int) -> Vector2:
	return (sandbox as PaperSandbox).checkpoint.cell_to_world(Vector2i(x, y))


func _set_out() -> void:
	Debug.execute("paper")
	await seconds(0.8)
	assert_eq(shift.stage(), &"dress")
	Debug.execute("disguise on")
	await seconds(0.8)
	assert_eq(shift.stage(), &"gate")
	assert_true(shift.is_open())


func _talk(who: StringName, wanted: Array[String]) -> void:
	assert_true(await bot.use(shift.cast[who], 25.0), "reached %s" % who)
	await _say(wanted)


func _say(wanted: Array[String]) -> void:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	var left: Array[String] = wanted.duplicate()
	for _step: int in 400:
		if not stage.is_open():
			break
		var choices: Array = stage.screen.runner.choices
		if stage.screen.is_revealed() and not choices.is_empty():
			var pick: int = choices.size() - 1
			for index: int in choices.size():
				if (choices[index] as Dictionary)["text_key"] == (left + [""])[0]:
					left.pop_front()
					pick = index
					break
			stage.screen.answer(pick)
		else:
			stage.screen.proceed()
		await get_tree().process_frame
	assert_eq(left, [] as Array[String], "every wanted answer was offered")
	await seconds(0.4)


## Through the gap in the fence to the end of the line, and faces the fence in the north.
func _join_line() -> void:
	assert_true(await bot.go_to(_cell(22, 33), 16.0, 25.0), "at the gap")
	assert_true(await bot.go_to(shift.own_place(), 10.0, 25.0), "in the line")
	_look_north()


func _look_north() -> void:
	bot.aim_at(sandbox.player.global_position + Vector2(0, -400))


## Moves up whenever somebody was called.
func _wait_for_call() -> void:
	for _step: int in 240:
		if shift.stage() != &"line" or disguise.is_blown():
			break
		if sandbox.player.global_position.distance_to(shift.own_place()) > 20.0:
			await bot.go_to(shift.own_place(), 8.0, 6.0)
		_look_north()
		await seconds(0.5)
	bot.stop_aiming()


func _reach_the_tent() -> void:
	await _set_out()
	await _talk(PaperCheckpoint.MOTT, RIGHT)
	assert_eq(shift.stage(), &"line")
	await _join_line()
	await _wait_for_call()
	assert_eq(shift.stage(), &"blood")


func test_a_bot_walks_out_as_robin_aldous() -> void:
	watch_signals(Events.progress)
	await _set_out()
	await _talk(PaperCheckpoint.MOTT, RIGHT)
	assert_lt(disguise.suspicion, 0.3, "every answer was right")
	assert_eq(AudioWorld.current(get_tree()).suite(), PaperCheckpoint.SUITE)
	await _join_line()
	Debug.execute("give blood_sample")
	await _talk(PaperCheckpoint.NELL, ["paper.nell.give_clean"])
	assert_true(quests.has_flag(PaperCheckpoint.GAVE_SAMPLE))
	await _wait_for_call()
	assert_eq(shift.stage(), &"blood")
	assert_false(quests.has_flag(PaperCheckpoint.NELL_HELD))
	await _talk(PaperCheckpoint.ILVES, ["paper.ilves.arm"])
	assert_eq(shift.stage(), &"out")
	assert_true(await bot.go_to(_cell(22, 33), 16.0, 30.0))
	await bot.go_to(_cell(34, 40), 32.0, 30.0)
	await wait_physics_frames(20)
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"paper"])
	var pages: Array = EscapeOutcome.last.slides.map(
		func(slide: EndingSlide) -> StringName: return slide.text_key
	)
	assert_has(pages, &"ending.paper.nell_out")
	assert_does_not_have(pages, &"ending.paper.nell_held")


func test_a_vial_passes_for_the_player_and_nell_is_held_without_it() -> void:
	Debug.execute("viral 40")
	Debug.execute("give blood_sample")
	await _reach_the_tent()
	assert_true(quests.has_flag(PaperCheckpoint.NELL_HELD))
	await _talk(PaperCheckpoint.ILVES, ["paper.ilves.swap"])
	assert_eq(shift.stage(), &"out")
	assert_eq(InventoryComponent.of(sandbox.player).count_of(PaperBlood.SAMPLE), 0)


func test_the_own_arm_gives_an_infected_player_away_and_they_can_try_again() -> void:
	Debug.execute("give blood_sample")
	await _reach_the_tent()
	Debug.execute("viral 40")
	await _talk(PaperCheckpoint.ILVES, ["paper.ilves.arm"])
	assert_true(disguise.is_blown())
	assert_eq(quests.state_of(PaperCheckpoint.QUEST), QuestLog.FAILED)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY, "everything is still packed")
	assert_false(disguise.is_worn())
	disguise.reset()
	assert_true(escape.begin(ROUTE))
	await seconds(0.8)
	assert_eq(shift.stage(), &"dress")


func test_three_wrong_answers_are_too_many() -> void:
	await _set_out()
	await _talk(PaperCheckpoint.MOTT, WRONG)
	assert_true(disguise.is_blown())
	assert_eq(shift.stage(), &"")


func test_nobody_shows_papers_at_night() -> void:
	GameClock.set_time(1, 23.5)
	await _set_out()
	await _talk(PaperCheckpoint.MOTT, [])
	assert_eq(shift.stage(), &"gate")


func test_the_lieutenant_knows_the_face_but_not_the_back() -> void:
	await _set_out()
	var drost: Npc = shift.cast[PaperCheckpoint.DROST]
	sandbox.player.call(&"place", drost.global_position + Vector2(-90, 0), Layers.Level.STREET)
	drost.global_rotation = PI
	sandbox.player.global_rotation = 0.0
	assert_true(shift.sees_face(sandbox.player))
	sandbox.player.global_rotation = PI
	assert_false(shift.sees_face(sandbox.player))
	sandbox.player.global_rotation = 0.0
	drost.global_rotation = 0.0
	assert_false(shift.sees_face(sandbox.player), "nobody has eyes in the back")


func test_reyes_can_keep_the_lieutenant_away() -> void:
	quests.set_flag(&"main.reyes_looks_away")
	await _set_out()
	assert_false(shift.cast.has(PaperCheckpoint.DROST))


func test_a_letter_from_sayre_can_do_the_same() -> void:
	quests.set_flag(&"strand.sayre_turned")
	await _set_out()
	assert_false(shift.cast.has(PaperCheckpoint.DROST))
