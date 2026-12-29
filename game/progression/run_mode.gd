class_name RunMode
extends Node
## The difficulty of the run and whether its deadline counts. Chosen before a new game and
## saved with the run. `RunMode.current()`.

const SERVICE: StringName = &"run_mode"
const SECTION: StringName = &"run_mode"
const STANDARD: StringName = &"standard"
## The switch of the deadline, in the tuning of the escape feature.
const DEADLINE: String = "escape.cauterize.enabled"
## In the order in which they are offered.
const MODES: Array[StringName] = [&"story", &"standard", &"harsh", &"one_life"]

## For the run being played.
var id: StringName = STANDARD
## The state is never burned, so there is all the time in the world.
var has_open_clock: bool = false
## For the next new game.
var next_id: StringName = STANDARD
var next_open_clock: bool = false


static func current() -> RunMode:
	return Services.other(SERVICE) as RunMode


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)
	Events.app.new_game_started.connect(
		func(_seed: int) -> void: set_mode(next_id, next_open_clock)
	)
	Events.app.flow_changed.connect(_on_flow_changed)


func set_mode(mode: StringName, open_clock: bool = false) -> void:
	id = mode if mode in MODES else STANDARD
	has_open_clock = open_clock
	var factors: Dictionary = (_values()["tuning"] as Dictionary).duplicate()
	if open_clock:
		factors[DEADLINE] = 0.0
	RunRules.current().set_factors(SERVICE, factors)


## Whether the first death ends the run.
func is_one_life() -> bool:
	return _values().get("one_life", false) as bool


## Whether a death is saved at once, so that leaving the game does not undo it.
func keeps_death() -> bool:
	return _values().get("keeps_death", false) as bool


## Factor on all damage to the player.
func damage_taken() -> float:
	return _values()["damage_taken"] as float


func save_state() -> Dictionary:
	return {"mode": String(id), "open_clock": has_open_clock}


func load_state(state: Dictionary) -> void:
	set_mode(StringName(state["mode"] as String), state["open_clock"] as bool)


func _values() -> Dictionary:
	return ProgressionSystem.tuning().table("modes.%s" % id)


## An older save has no such section, and must not inherit the mode of another run.
func _on_flow_changed(from: StringName, _to: StringName) -> void:
	if from == GameFlow.STATE_NAMES[GameFlow.State.MENU]:
		set_mode(STANDARD)
