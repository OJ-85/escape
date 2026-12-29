extends ScenarioTest
## A bot takes the sample route from the board to its ending, and the board and the ending
## screen work with real input.

const ROUTE: StringName = &"route.samples.culvert"
const FINALE: StringName = &"quest.samples.escape_finale"

var escape: EscapeSystem = null


func before_each() -> void:
	await open_sandbox("escape")
	escape = EscapeSystem.current(get_tree())
	await seconds(0.5)


func _thing(node_name: String) -> Node2D:
	return sandbox.world.find_child(node_name, true, false) as Node2D


func _board() -> EscapeBoardLayer:
	return EscapeBoardLayer.current(get_tree())


func _open_board() -> EscapeBoardScreen:
	assert_true(await bot.use(_thing("EscapeBoard")), "reached the board")
	await _frames(3)
	assert_true(_board().is_open())
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	return _board().screen


## GUT's own waiting stops while the game is paused.
func _frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().process_frame


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(3)


func _close_board() -> void:
	await _tap(&"ui_cancel")
	assert_false(_board().is_open())
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)


func _prepare() -> void:
	for node: Node in sandbox.find_children("*", "ItemPickup", true, false):
		assert_true(await bot.use(node as Node2D))
	var board: EscapeBoardScreen = await _open_board()
	assert_eq(board.shown, ROUTE)
	# The card has the focus. Accepting it goes to the first action, and that chooses the plan.
	await _tap(&"ui_accept")
	await _tap(&"ui_accept")
	assert_eq(escape.chosen, ROUTE)
	assert_has(board.actions(), &"Pack")
	board.act(&"Pack")
	await _frames(2)
	assert_eq(escape.packed(ROUTE, RouteDef.find(ROUTE).need(&"tape")), 2)
	await _close_board()
	assert_true(await bot.use(_thing("Survey")))
	assert_true(await bot.use(_thing("Radio")))
	await seconds(0.5)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY)
	assert_eq(escape.clock.day(), 42)


func _set_out() -> void:
	var board: EscapeBoardScreen = await _open_board()
	board.act(&"Begin")
	await _frames(2)
	var question: UiConfirm = board.top() as UiConfirm
	assert_not_null(question, "it asks first")
	# The safe answer has the focus, and the other one is above it.
	await _tap(&"ui_up")
	await _tap(&"ui_accept")
	assert_false(_board().is_open())
	await _frames(3)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.UNDERWAY)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	assert_eq(QuestLog.current(get_tree()).stage_of(FINALE), &"grate")


func test_from_the_board_to_the_ending() -> void:
	await _prepare()
	await _set_out()
	assert_true(await bot.use(_thing("Grate")))
	await seconds(1.5)
	assert_eq(QuestLog.current(get_tree()).stage_of(FINALE), &"crawl")
	watch_signals(Events.progress)
	assert_true(await bot.use(_thing("Hatch")))
	await _frames(20)
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"samples.culvert"])
	var ending: EndingScreen = (sandbox as EscapeSandbox).ending as EndingScreen
	assert_not_null(ending)
	var outcome: EscapeOutcome = ending.outcome
	assert_eq(outcome.survivors, [&"npc.samples.mae"] as Array[StringName])
	assert_eq(outcome.cauterize, CauterizeClock.DELAYED)
	assert_false(outcome.is_carrier)
	var pages: Array[StringName] = []
	while ending.slides != null and pages.size() < 20:
		var page: StringName = ending.slides.current_slide().text_key
		if pages.is_empty() or pages.back() != page:
			pages.append(page)
		await _tap(&"ui_accept")
	assert_eq(
		pages,
		(
			[
				&"ending.samples.culvert.out",
				&"ending.samples.culvert.mae",
				&"ending.epilogue.one",
				&"ending.epilogue.delayed",
				&"ending.epilogue.clean",
				&"ending.last.clean_together.delayed",
			]
			as Array[StringName]
		)
	)
	assert_not_null(ending.summary)
	assert_eq((get_viewport().gui_get_focus_owner() as Button).text, "escape.ending.menu")


func test_a_failed_last_step_goes_back_to_the_board() -> void:
	escape.choose(ROUTE)
	escape.fill_bag(ROUTE)
	for flag: StringName in [&"samples.escape.survey", &"samples.escape.lookout"]:
		QuestLog.current(get_tree()).set_flag(flag)
	assert_true(escape.begin(ROUTE))
	GameClock.advance(7.0 * 60.0)
	await seconds(0.5)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY)
	await _set_out()


func test_the_epilogue_can_be_skipped() -> void:
	Events.progress.ending_reached.emit(EscapeSystem.ASH)
	await _frames(3)
	var ending: EndingScreen = (sandbox as EscapeSandbox).ending as EndingScreen
	assert_not_null(ending.slides)
	await _tap(&"ui_cancel")
	assert_null(ending.slides)
	assert_not_null(ending.summary)


func test_a_board_in_a_hideout_waits_until_it_is_claimed() -> void:
	var board: EscapeBoard = _thing("EscapeBoard") as EscapeBoard
	board.needs_home = true
	var spot: Interactable = board.get_node("Interactable") as Interactable
	assert_false(spot.can_interact(bot.player))
	var home: HideoutState = HideoutSystem.current(get_tree()).state_of(&"hideout.test")
	home.is_claimed = true
	home.bounds = Rect2(-200, -200, 400, 400)
	assert_true(spot.can_interact(bot.player))
