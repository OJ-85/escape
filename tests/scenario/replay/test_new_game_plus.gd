extends EndingsFlowTest
## From a finished run into the next one, with real saves.

const ARCHIVE: String = "user://test_replay_runs.save"
const PERK: StringName = &"perk.keen_eye"

var _service: ReplayService = null
var _usual_archive: String = ""


func before_each() -> void:
	super()
	_service = ReplayService.current()
	_usual_archive = _service.archive.path
	_service.archive.path = ARCHIVE
	SaveFile.delete(ARCHIVE)
	_service.archive.load_file()


func after_each() -> void:
	super()
	SaveFile.delete(ARCHIVE)
	_service.archive.path = _usual_archive
	_service.archive.load_file()
	_service.next_carry = null
	_service.finished = null
	_service.set_plus(0)
	_service.stats.start(false)
	RunMode.current().next_id = RunMode.STANDARD
	RunMode.current().next_open_clock = false
	RunMode.current().set_mode(RunMode.STANDARD)
	UiRun.next_seed = UiRun.ANY_SEED


func _skills() -> ProgressionSystem:
	return ProgressionSystem.current(get_tree())


func _finish(ending: StringName) -> void:
	Events.progress.ending_reached.emit(ending)
	await wait_process_frames(5)
	await _flow.open_menu()


func _escape_with_a_perk() -> void:
	await _flow.new_game(SLOT, 5)
	_skills().add_experience(ProgressionSystem.WITS, 200.0)
	assert_true(_skills().take_perk(PERK))
	await _finish(&"under")


func test_a_finished_save_starts_a_new_game_plus() -> void:
	await _flow.new_game(SLOT, 5)
	_skills().add_experience(ProgressionSystem.WITS, 200.0)
	assert_true(_skills().take_perk(PERK))
	assert_true(_flow.autosave.save_now())
	# The run is opened from its file and ends, and the record is read again as after a restart.
	await _flow.open_menu()
	await _flow.continue_game()
	await _finish(&"under")
	_service.archive.load_file()
	var from: ReplayRun = _service.archive.escapes()[0]
	assert_eq(from.perks, [String(PERK)])
	_service.next_carry = from
	await _flow.new_game(SLOT, 6)
	assert_eq(_service.plus, 1)
	assert_true(_skills().has_perk(PERK))
	assert_eq(_skills().experience_in(ProgressionSystem.WITS), 200.0)
	assert_null(_service.next_carry, "only for one new game")
	assert_gt(RunRules.current().factor_of("director.budget.per_day"), 1.0)
	# It is all in the save.
	await _flow.open_menu()
	assert_true(_flow.can_continue())
	await _flow.continue_game()
	assert_eq(_service.plus, 1)
	assert_true(_skills().has_perk(PERK))
	assert_gt(RunRules.current().factor_of("director.budget.per_day"), 1.0)
	await _finish(&"river")
	assert_eq(_service.archive.best_plus(&"river", &"standard"), 1)
	_service.next_carry = _service.archive.escapes()[0]
	await _flow.new_game(SLOT, 7)
	assert_eq(_service.plus, 2, "one step more each time")


func test_a_plain_new_game_starts_from_nothing() -> void:
	await _escape_with_a_perk()
	await _flow.new_game(SLOT, 6)
	assert_eq(_service.plus, 0)
	assert_false(_skills().has_perk(PERK))
	# Two that New Game Plus raises and that Standard itself leaves alone.
	for path: String in ["director.budget.first_night", "director.waves.first_night"]:
		assert_eq(RunRules.current().factor_of(path), 1.0, path)


func test_the_numbers_of_a_run_go_with_its_save() -> void:
	await _flow.new_game(SLOT, 5)
	var player: Node2D = StoryRule.player()
	Events.items.crafted.emit(player, ItemStack.create(&"item.bandage"))
	Events.progress.quest_changed.emit(&"quest.any", QuestLog.COMPLETED)
	assert_true(_flow.autosave.save_now())
	await _flow.open_menu()
	_service.stats.counts[ReplayStats.CRAFTED] = 40
	await _flow.continue_game()
	var run: ReplayRun = _service.snapshot()
	assert_eq(run.count(ReplayStats.CRAFTED), 1)
	assert_eq(run.count(ReplayStats.QUESTS), 1)
	assert_true(run.is_whole)


func test_only_endings_that_count_are_kept() -> void:
	await _flow.new_game(SLOT, 5)
	await _finish(&"act1")
	assert_eq(_service.archive.runs().size(), 0)
	await _flow.new_game(SLOT, 5)
	await _finish(&"ash")
	assert_eq(_service.archive.runs().size(), 1)
	assert_eq(_service.archive.escapes().size(), 0, "nobody got out")


func test_the_menu_sets_the_run_up() -> void:
	await _escape_with_a_perk()
	var menu: UiMainMenu = get_tree().current_scene as UiMainMenu
	var setup: UiRunSetupScreen = UiRunSetupScreen.create(SLOT)
	menu.screen.push(setup)
	await wait_process_frames(2)
	var plus: ReplayPlusOptions = _child(setup, ReplayPlusOptions) as ReplayPlusOptions
	var seeds: ReplaySeedOptions = _child(setup, ReplaySeedOptions) as ReplaySeedOptions
	assert_true(plus.visible)
	(plus.find_children("*", "Button", true, false)[0] as UiChoice).pressed.emit()
	assert_not_null(_service.next_carry)
	seeds.use(ReplayCode.text_of(77, &"harsh", true))
	assert_eq(RunMode.current().next_id, &"harsh")
	UiRun.new_game(SLOT)
	await wait_until(func() -> bool: return GameFlow.state == GameFlow.State.PLAYING, 20.0)
	assert_eq(Rng.run_seed, 77)
	assert_eq(RunMode.current().id, &"harsh")
	assert_true(RunMode.current().has_open_clock)
	assert_eq(_service.plus, 1)
	assert_eq(_service.snapshot().code(), ReplayCode.text_of(77, &"harsh", true))
	assert_eq(UiRun.next_seed, UiRun.ANY_SEED, "only for one new game")


func test_a_code_can_be_typed_with_the_letters_on_the_screen() -> void:
	var screen: ReplaySeedScreen = ReplaySeedScreen.create("")
	add_child_autofree(screen)
	var code: String = ReplayCode.text_of(77, &"harsh", true)
	for letter: String in code.replace("-", ""):
		screen.type(letter)
	assert_eq(screen.words.text, code)
	screen.delete_last()
	assert_eq(screen.words.text, code.left(-1))


func _child(screen: UiScreen, type: GDScript) -> Node:
	for node: Node in screen.find_children("*", "VBoxContainer", true, false):
		if node.get_script() == type:
			return node
	return null
