extends GutTest
## Seeds typed by the player, and texts that code puts together from numbers.


func test_a_seed_can_be_a_number_or_words() -> void:
	assert_eq(FlowService.seed_from_text(" 1234 "), 1234)
	var words: int = FlowService.seed_from_text("last train out")
	assert_eq(FlowService.seed_from_text("last train out"), words)
	assert_ne(FlowService.seed_from_text("last train in"), words)


func test_every_piece_of_advice_exists() -> void:
	for number: int in range(1, Content.tuning(&"flow").integer("loading.advice_count") + 1):
		assert_true(Localization.has_key(StringName("flow.advice.%d" % number)), str(number))


func test_every_load_problem_has_a_text() -> void:
	for problem: SaveFiles.Problem in SaveFiles.Problem.values():
		if problem != SaveFiles.Problem.NONE:
			assert_true(Localization.has_key(FlowService.PROBLEM_KEYS[problem]))
