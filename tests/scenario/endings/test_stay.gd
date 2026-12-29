extends EndingsFlowTest
## The hidden ending in a real run: full of Pallor, and at home with the Choir.

const FRAMES: int = 3000


func _wait_for_ending() -> EndingScreen:
	for _frame: int in FRAMES:
		if get_tree().current_scene is EndingScreen:
			break
		_put_off_mutations()
		await get_tree().physics_frame
	return get_tree().current_scene as EndingScreen


## The choice of a mutation pauses the game, and time has to pass.
func _put_off_mutations() -> void:
	for node: Node in get_tree().root.find_children("*", "ViralChoiceLayer", true, false):
		var choice: ViralChoiceLayer = node as ViralChoiceLayer
		if choice.screen != null and not choice.screen.is_queued_for_deletion():
			choice.screen.close()


func test_whoever_is_lost_among_friends_stays() -> void:
	await _flow.new_game(SLOT, 5)
	Factions.current(get_tree()).change(&"faction.choir", 100)
	QuestLog.current(get_tree()).set_flag(&"main.choir_rite")
	MeterComponent.of(StoryRule.player(), MeterComponent.VIRAL_LOAD).value = 100.0
	var ending: EndingScreen = await _wait_for_ending()
	assert_not_null(ending)
	assert_eq(ending.outcome.ending_id, &"stay")
	var keys: Array = ending.outcome.slides.map(
		func(slide: EndingSlide) -> StringName: return slide.text_key
	)
	assert_eq(keys[0], &"ending.stay.full")
	assert_has(keys, &"ending.stay.rite")
	assert_does_not_have(keys, &"ending.stay.called", "nobody is there to look for the player")
	assert_eq(keys.back(), &"ending.stay.after")
	assert_does_not_have(keys, &"ending.epilogue.alone", "it is no escape")
	ending.slides.close()
	assert_not_null(ending.summary)
	assert_eq(ending.summary.resumable().size(), 0, "nobody comes back from this")
