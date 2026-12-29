class_name FlowAutosave
extends Node
## Saves the run at the moments listed in content/tuning/flow.json, and whenever the player
## sleeps. Does nothing in sandboxes, because they are not a run.

## The player is dead, so there is nothing worth saving.
var suspended: bool = false

var _slot: StringName = &""
var _play: Node = null
## Saves asked for in this frame, so that several reasons at once save only once.
var _due: Dictionary[StringName, bool] = {}


func _ready() -> void:
	Events.world.phase_changed.connect(_on_phase_changed)
	Events.world.day_started.connect(_on_day_started)
	Events.hideout.slept.connect(_on_slept)


func begin(slot: StringName, play: Node) -> void:
	_slot = slot
	_play = play
	suspended = false
	_due.clear()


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
	if not Services.save.save_game(id):
		Events.ui.toast_requested.emit(&"flow.save.failed", {})
		return false
	if SaveFiles.kind_of(id) == SaveInfo.KEEPSAKE:
		(Services.save as SaveFiles).trim_keepsakes(_slot, _tuning().integer("keepsake.keep"))
	return true


func _tuning() -> TuningTable:
	return Content.tuning(&"flow")
