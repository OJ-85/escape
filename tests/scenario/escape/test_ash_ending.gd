extends GutTest
## The Ash ending in a real run: the deadline ends it, and a weekly save brings it back.

const FOLDER: String = "user://test_escape_saves"
const SLOT: StringName = &"slot_1"
const TIME_LIMIT_MS: int = 10000

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""


func before_each() -> void:
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.BOOT)


func after_each() -> void:
	_flow.autosave.stop()
	if get_tree().current_scene != null:
		get_tree().current_scene.free()
	get_tree().current_scene = _test_scene
	GameFlow.force(GameFlow.State.BOOT)
	_empty_folder()
	_saves.reset()
	_saves.folder = _usual_folder
	GameClock.reset()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


func _wait_until(done: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + TIME_LIMIT_MS
	while not done.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return done.call() as bool


func test_the_deadline_ends_a_run_and_a_weekly_save_brings_it_back() -> void:
	await _flow.new_game(SLOT, 5)
	EscapeSystem.current(get_tree()).delay_cauterize(&"test", 1)
	GameClock.set_time(28, 23.0)
	GameClock.advance(8.0 * 60.0)
	await get_tree().process_frame
	assert_true(_saves.has_slot(SaveFiles.keepsake_of(SLOT, 29)))
	GameClock.set_time(31, 20.0)
	GameClock.advance(60.0)
	assert_true(await _wait_until(func() -> bool: return get_tree().current_scene is EndingScreen))
	var ending: EndingScreen = get_tree().current_scene as EndingScreen
	assert_eq(ending.outcome.ending_id, EscapeSystem.ASH)
	assert_eq(ending.outcome.day, 31)
	assert_null(WorldRoot.current(get_tree()))
	ending.slides.close()
	assert_eq(ending.summary.resumable().size(), 1)
	EndingSummaryScreen.resume(ending.summary.resumable()[0].id)
	assert_true(await _wait_until(func() -> bool: return GameFlow.state == GameFlow.State.PLAYING))
	assert_eq(GameClock.day(), 29)
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	assert_eq(escape.clock.day(), 31, "the day that was won is still won")


func test_the_deadline_also_ends_the_one_life() -> void:
	await _flow.new_game(SLOT, 5)
	RunMode.current().set_mode(&"one_life")
	_flow.autosave.save_now()
	assert_gt(_saves.saves_of(SLOT).size(), 0)
	Events.progress.ending_reached.emit(EscapeSystem.ASH)
	assert_true(await _wait_until(func() -> bool: return get_tree().current_scene is EndingScreen))
	assert_eq(_saves.saves_of(SLOT).size(), 0)
	(get_tree().current_scene as EndingScreen).slides.close()
	RunMode.current().set_mode(RunMode.STANDARD)


func test_an_open_clock_never_runs_out() -> void:
	await _flow.new_game(SLOT, 5)
	RunMode.current().set_mode(RunMode.STANDARD, true)
	GameClock.set_time(60, 20.0)
	GameClock.advance(120.0)
	await get_tree().process_frame
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	RunMode.current().set_mode(RunMode.STANDARD)
