class_name ReplayService
extends Node
## What makes another run worth it: New Game Plus, what the run has counted so far, and the runs
## that are over. `ReplayService.current()`. See docs/features/replay.md.

const SERVICE: StringName = &"replay"
const SECTION: StringName = &"replay"

## For the run being played: its step of New Game Plus, or 0.
var plus: int = 0
var stats: ReplayStats = ReplayStats.new()
var archive: ReplayArchive = ReplayArchive.new()
## The run whose skills the next new game starts with, or null.
var next_carry: ReplayRun = null
## The run that has just ended, for the last page. Null before that.
var finished: ReplayRun = null


static func current() -> ReplayService:
	return Services.other(SERVICE) as ReplayService


func _ready() -> void:
	add_child(stats)
	archive.load_file()
	Services.save.register_section(SECTION, save_state, load_state)
	Events.app.new_game_started.connect(func(_seed: int) -> void: _start_run())
	Events.app.flow_changed.connect(_on_flow_changed)
	Events.progress.ending_reached.connect(_on_ending_reached)


func set_plus(step: int) -> void:
	plus = maxi(step, 0)
	RunRules.current().set_factors(SERVICE, factors_of(plus))


## What a step of New Game Plus does to tuning values. The last one in the file goes on for good.
static func factors_of(step: int) -> Dictionary:
	if step <= 0:
		return {}
	var tuning: TuningTable = Content.tuning(&"replay")
	return tuning.table("plus.%d" % mini(step, tuning.integer("plus.last")))


## The run being played, as it stands.
func snapshot() -> ReplayRun:
	var run: ReplayRun = ReplayRun.new()
	var mode: RunMode = RunMode.current()
	run.day = GameClock.day()
	run.run_seed = Rng.run_seed
	run.mode = mode.id
	run.has_open_clock = mode.has_open_clock
	run.plus = plus
	run.playtime_seconds = (Services.save as SaveFiles).playtime_seconds
	run.counts = stats.counts.duplicate()
	run.metres = stats.metres
	run.is_whole = stats.is_whole
	var skills: ProgressionSystem = ProgressionSystem.current(get_tree())
	if skills != null:
		# Through text, as a file would, so that a run is the same before and after it is stored.
		var state: Dictionary = JSON.parse_string(JSON.stringify(skills.save_state()))
		run.experience = state["experience"]
		run.perks = state["perks"]
		run.counts[ReplayStats.SEARCHED] = (state["searched"] as Array).size()
	return run


static func is_in_run() -> bool:
	return (Services.other(&"flow") as FlowService).current_slot != &""


func save_state() -> Dictionary:
	return {"plus": plus, "stats": stats.save_state()}


func load_state(state: Dictionary) -> void:
	finished = null
	set_plus(int(state["plus"] as float))
	stats.load_state(state["stats"] as Dictionary)


func _start_run() -> void:
	finished = null
	stats.start(true)
	set_plus(next_carry.plus + 1 if next_carry != null else 0)
	if next_carry != null:
		_hand_over(next_carry)
	next_carry = null


## As if the new run had been saved with these skills, so they count before the first door opens.
## What was searched and made does not come along: it is a new world to learn from.
func _hand_over(from: ReplayRun) -> void:
	var skills: Dictionary = {
		"experience": from.experience.duplicate(), "perks": from.perks.duplicate(), "searched": []
	}
	(Services.save as SaveFiles).edit_loaded(
		func(_records: Dictionary, waiting: Dictionary) -> void:
			waiting[ProgressionSystem.SECTION] = skills
	)


## A save from before this feature has no such section, and must not inherit that of another run.
func _on_flow_changed(from: StringName, _to: StringName) -> void:
	if from == GameFlow.STATE_NAMES[GameFlow.State.MENU]:
		finished = null
		set_plus(0)
		stats.start(false)


## The skills go with the world, which is still there at this moment.
func _on_ending_reached(ending_id: StringName) -> void:
	var def: EndingDef = EndingDef.find(ending_id)
	if finished != null or not is_in_run() or def == null or not def.is_way_out():
		return
	finished = snapshot()
	finished.ending = def.short_id()
	archive.add(finished)
