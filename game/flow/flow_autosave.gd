class_name FlowAutosave
extends Node
## Saves the run at the moments listed in content/tuning/flow.json, whenever the player sleeps,
## every few minutes, and soon after something was achieved. The last two wait until nothing is
## after the player. Does nothing in sandboxes, because they are not a run.

## The player is dead, so there is nothing worth saving.
var suspended: bool = false
## The slot still holds another run. It goes once this one is safely saved.
var replaces_run: bool = false

var _slot: StringName = &""
var _play: Node = null
## Saves asked for in this frame, so that several reasons at once save only once.
var _due: Dictionary[StringName, bool] = {}
var _until_save: float = 0.0
var _since_save: float = 0.0
var _was_home: bool = false


func _ready() -> void:
	Events.world.phase_changed.connect(_on_phase_changed)
	Events.world.day_started.connect(_on_day_started)
	Events.hideout.slept.connect(_on_slept)
	Events.hideout.claimed.connect(func(_id: StringName) -> void: save_soon())
	Events.progress.objective_changed.connect(
		func(_quest: StringName, _objective: StringName) -> void: save_soon()
	)
	Events.progress.quest_changed.connect(
		func(_quest: StringName, _state: StringName) -> void: save_soon()
	)
	DenEvents.bus().den_cleared.connect(func(_den: StringName) -> void: save_soon())


func begin(slot: StringName, play: Node) -> void:
	_slot = slot
	_play = play
	suspended = false
	replaces_run = false
	_due.clear()
	_until_save = _tuning().number("autosave.every_seconds")
	_since_save = 0.0
	_was_home = is_home()


func _process(delta: float) -> void:
	if not is_running() or GameFlow.state != GameFlow.State.PLAYING:
		return
	_since_save += delta
	_until_save -= delta
	if _until_save > 0.0:
		return
	# Looks again soon while somebody hunts the player, or when nothing could be written.
	_until_save = _tuning().number("autosave.look_again_seconds")
	if is_calm() and not suspended:
		var id: StringName = SaveFiles.autosave_of(_slot)
		var result: Error = await (Services.save as SaveFiles).save_over_frames(id)
		if result != ERR_SKIP:
			_after_save(id, result == OK)


func _physics_process(_delta: float) -> void:
	if not is_running() or Engine.get_physics_frames() % 30 != 0:
		return
	if is_home() != _was_home:
		_was_home = not _was_home
		if _was_home:
			save_soon()


## Something was achieved that nobody wants to do twice. Several at once save only once.
func save_soon() -> void:
	var rest: float = _tuning().number("autosave.least_seconds") - _since_save
	_until_save = minf(_until_save, maxf(_tuning().number("autosave.soon_seconds"), rest))


## Nothing is after the player, and they are not in the middle of a conversation or a trip.
func is_calm() -> bool:
	var player: PlayerController = _player()
	if player == null or not player.has_control():
		return false
	var audio: AudioWorld = AudioWorld.current(get_tree())
	return audio == null or not audio.is_hunted()


## Whether the player is in a hideout of theirs.
func is_home() -> bool:
	var player: PlayerController = _player()
	var hideouts: HideoutSystem = HideoutSystem.current(get_tree())
	if player == null or hideouts == null:
		return false
	return hideouts.home_at(player.global_position, LevelBody.level_of(player)) != null


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as PlayerController


func stop() -> void:
	_play = null
	_due.clear()


## True from the moment a run is in play until it is left.
func is_running() -> bool:
	return is_instance_valid(_play)


## Writes the autosave. Returns false when there is nothing to save or it could not be written.
func save_now() -> bool:
	return _save(SaveFiles.autosave_of(_slot))


func _on_phase_changed(_from: StringName, to: StringName) -> void:
	if (_tuning().table("autosave.at_phase").get(String(to), false)) as bool:
		_save_after_this_frame(SaveFiles.autosave_of(_slot))


func _on_day_started(day: int) -> void:
	if day > 1 and (day - 1) % _tuning().integer("keepsake.every_days") == 0:
		_save_after_this_frame(SaveFiles.keepsake_of(_slot, day))


## Sleep is the save point that the player chooses.
func _on_slept(_hideout_id: StringName, _hours: float) -> void:
	_save_after_this_frame(_slot)


## Waits, so that everyone has reacted to the event before the state is captured.
func _save_after_this_frame(id: StringName) -> void:
	if not is_running():
		return
	if _due.is_empty():
		_save_due.call_deferred()
	_due[id] = true


func _save_due() -> void:
	for id: StringName in _due:
		_save(id)
	_due.clear()


func _save(id: StringName) -> bool:
	if suspended or not is_running():
		return false
	return _after_save(id, Services.save.save_game(id))


func _after_save(id: StringName, written: bool) -> bool:
	if not written:
		Events.ui.toast_requested.emit(&"flow.save.failed", {})
		return false
	if id == SaveFiles.autosave_of(_slot):
		_since_save = 0.0
		_until_save = _tuning().number("autosave.every_seconds")
	if replaces_run:
		replaces_run = false
		(Services.save as SaveFiles).delete_run(_slot, id)
	if SaveFiles.kind_of(id) == SaveInfo.KEEPSAKE:
		(Services.save as SaveFiles).trim_keepsakes(_slot, _tuning().integer("keepsake.keep"))
	return true


func _tuning() -> TuningTable:
	return Content.tuning(&"flow")
