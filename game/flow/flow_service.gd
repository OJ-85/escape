class_name FlowService
extends Node
## Moves the game between menu, loading, play and ending. See docs/features/flow.md.
## Reach it with `Services.other(&"flow") as FlowService`.
##
## The screens come from the `scenes` slot: main_menu, loading, play, death and ending.
## Exactly one of menu, play and ending is the tree's current scene.

signal loading_progressed(ratio: float)
## The save was not opened and nothing else has changed.
signal load_failed(text_key: StringName)

const SMOKE_TEST: String = "--smoke-test"
const SMOKE_SLOT: StringName = &"smoke_test"
const PROBLEM_KEYS: Dictionary[SaveFiles.Problem, StringName] = {
	SaveFiles.Problem.MISSING: &"flow.load.missing",
	SaveFiles.Problem.DAMAGED: &"flow.load.damaged",
	SaveFiles.Problem.NEWER: &"flow.load.newer",
}

## The run being played, or empty.
var current_slot: StringName = &""
var autosave: FlowAutosave = FlowAutosave.new()
var settings: FlowSettings = FlowSettings.new()
## While the first menu after launch opens. Questions for new players belong there.
var is_starting: bool = false

var _saves: SaveFiles = null
var _busy: bool = false
var _loading_screen: Node = null
var _recovered: bool = false
var _dead: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_saves = Services.save as SaveFiles
	_saves.recovered.connect(func(_slot: StringName) -> void: _recovered = true)
	add_child(autosave)
	add_child(settings)
	Events.progress.ending_reached.connect(_on_ending_reached)
	Events.player.died.connect(_on_player_died)
	Events.player.respawned.connect(_on_player_respawned)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit:
		quit_game()


## Called once by the first scene.
func start(arguments: PackedStringArray) -> void:
	get_tree().auto_accept_quit = false
	settings.begin()
	if SMOKE_TEST in arguments:
		await new_game(SMOKE_SLOT)
	else:
		is_starting = true
		await open_menu()
		is_starting = false


# --- What menus call


## The same text always gives the same seed. A plain number is used as it is.
static func seed_from_text(text: String) -> int:
	var trimmed: String = text.strip_edges()
	if trimmed.is_valid_int():
		return trimmed.to_int()
	return trimmed.sha256_buffer().decode_u32(0)


static func random_seed() -> int:
	return randi()


## Starts a run and replaces whatever was in the slot.
func new_game(slot: StringName, run_seed: int = random_seed()) -> void:
	if not await _begin_loading():
		return
	_saves.reset()
	Rng.seed_run(run_seed)
	GameClock.reset()
	Events.app.new_game_started.emit(run_seed)
	if await _open_world(slot):
		# The old run goes only when the new one is written, so nobody ends up with neither.
		autosave.replaces_run = true
		autosave.save_now()


## Opens any save, including autosaves and keepsakes. Play goes on in the slot it belongs to.
func load_save(id: StringName) -> void:
	var problem: SaveFiles.Problem = _saves.problem_with(id)
	if problem != SaveFiles.Problem.NONE:
		load_failed.emit(PROBLEM_KEYS[problem])
		Events.ui.toast_requested.emit(PROBLEM_KEYS[problem], {})
		return
	if not await _begin_loading():
		return
	_recovered = false
	if not _saves.load_game(id):
		await _abandon_loading(PROBLEM_KEYS[SaveFiles.Problem.DAMAGED])
		return
	if await _open_world(SaveFiles.run_of(id)) and _recovered:
		Events.ui.toast_requested.emit(&"flow.load.recovered", {})


## Closes the world and opens it again as it is now, without a file. For moving to another
## region when the save could not be written.
func reopen() -> bool:
	# Through text, as a file would, so that everyone finds the types they expect.
	var data: Dictionary = JSON.parse_string(JSON.stringify(_saves.capture()))
	var slot: StringName = current_slot
	if not await _begin_loading():
		return false
	_saves.restore(data)
	_saves.loaded.emit(SaveFiles.autosave_of(slot))
	return await _open_world(slot)


func can_continue() -> bool:
	return _saves.latest() != null


## Opens the newest save of all runs.
func continue_game() -> void:
	var save: SaveInfo = _saves.latest()
	if save != null:
		await load_save(save.id)


## Opens the newest save of the run being played, such as after death.
func load_newest() -> void:
	for save: SaveInfo in _saves.saves_of(current_slot):
		if not save.damaged:
			await load_save(save.id)
			return


## Saves the run before the player leaves it. False when that failed and leaving would lose
## something. After a death there is nothing to save.
func save_before_leaving() -> bool:
	return autosave.suspended or not autosave.is_running() or autosave.save_now()


## Leaves the run, if there is one, after saving it.
func open_menu() -> void:
	if _busy or not GameFlow.can_change_to(GameFlow.State.MENU):
		return
	_busy = true
	autosave.save_now()
	await _show_menu()
	_busy = false


func quit_game() -> void:
	autosave.save_now()
	settings.save_now()
	get_tree().quit()


# --- Loading


func _begin_loading() -> bool:
	if _busy or not GameFlow.can_change_to(GameFlow.State.LOADING):
		return false
	_busy = true
	autosave.stop()
	GameFlow.change_to(GameFlow.State.LOADING)
	_loading_screen = _create(&"loading")
	add_child(_loading_screen)
	# The old world stores its state while it is freed, so it has to go before a load.
	await _close_scene()
	return true


func _open_world(slot: StringName) -> bool:
	var path: String = Extensions.pick(&"scenes", &"play").resource_path
	var packed: PackedScene = await _load_in_background(path)
	if packed == null:
		await _abandon_loading(&"flow.load.no_world")
		return false
	var play: Node = packed.instantiate()
	# Nothing may move or attack before the player can see it.
	play.process_mode = Node.PROCESS_MODE_DISABLED
	_open_scene(play)
	if play.has_method(&"prepare"):
		await play.call(&"prepare", _report_progress.bind(0.5, 1.0))
	current_slot = slot
	_dead = false
	play.process_mode = Node.PROCESS_MODE_INHERIT
	GameFlow.change_to(GameFlow.State.PLAYING)
	autosave.begin(slot, play)
	_close_loading_screen()
	_busy = false
	return true


func _load_in_background(path: String) -> PackedScene:
	if ResourceLoader.load_threaded_request(path) != OK:
		return null
	var progress: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.THREAD_LOAD_IN_PROGRESS
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		status = ResourceLoader.load_threaded_get_status(path, progress)
		_report_progress(progress[0] as float, 0.0, 0.5)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		return null
	return ResourceLoader.load_threaded_get(path) as PackedScene


## Loading the files is the first half of the bar and preparing the world the second.
func _report_progress(ratio: float, from: float, to: float) -> void:
	loading_progressed.emit(lerpf(from, to, clampf(ratio, 0.0, 1.0)))


func _abandon_loading(text_key: StringName) -> void:
	await _show_menu()
	_close_loading_screen()
	_busy = false
	load_failed.emit(text_key)
	Events.ui.toast_requested.emit(text_key, {})


func _close_loading_screen() -> void:
	if _loading_screen.has_method(&"close"):
		_loading_screen.call(&"close")
	else:
		_loading_screen.queue_free()
	_loading_screen = null


# --- Scenes


func _show_menu() -> void:
	autosave.stop()
	GameFlow.change_to(GameFlow.State.MENU)
	await _close_scene()
	current_slot = &""
	_saves.reset()
	_open_scene(_create(&"main_menu"))


## Often called from a button inside the scene, so the scene is freed at the end of the frame.
func _close_scene() -> void:
	var old: Node = get_tree().current_scene
	if old == null:
		return
	old.process_mode = Node.PROCESS_MODE_DISABLED
	old.queue_free()
	await old.tree_exited
	await get_tree().process_frame


func _open_scene(scene: Node) -> void:
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene


func _create(id: StringName) -> Node:
	return Extensions.pick(&"scenes", id).create() as Node


# --- The end of a run


func _on_ending_reached(ending_id: StringName) -> void:
	if _busy or not autosave.is_running():
		return
	_busy = true
	autosave.stop()
	# An ending may be chosen in a screen that pauses the game.
	if GameFlow.state == GameFlow.State.PAUSED:
		GameFlow.change_to(GameFlow.State.PLAYING)
	GameFlow.change_to(GameFlow.State.ENDING)
	await _close_scene()
	var screen: Node = _create(&"ending")
	if screen.has_method(&"ending_setup"):
		screen.call(&"ending_setup", ending_id)
	_open_scene(screen)
	_busy = false


func _on_player_died(_info: DamageInfo) -> void:
	if not autosave.is_running():
		return
	_dead = true
	# Saving now would trap the run in the moment of death.
	autosave.suspended = true
	var play: Node = get_tree().current_scene
	var delay: float = Content.tuning(&"flow").number("death.screen_delay_seconds")
	await get_tree().create_timer(delay, false).timeout
	if not _dead or not is_instance_valid(play) or GameFlow.state != GameFlow.State.PLAYING:
		return
	GameFlow.change_to(GameFlow.State.PAUSED)
	play.add_child(_create(&"death"))


func _on_player_respawned(_player: Node2D) -> void:
	_dead = false
	autosave.suspended = false
